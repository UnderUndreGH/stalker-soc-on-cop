# Contract: shustriy.script (+ modules)

**Feature**: F2
**Files**: `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/shustriy*.script`

Описывает публичный API всех 6 файлов модуля shustriy и их инварианты вызова из диалогов / engine callbacks.

---

## Модули и их роли

| Файл                        | Роль                                                                                              | Status            |
| --------------------------- | ------------------------------------------------------------------------------------------------- | ----------------- |
| `shustriy.script`           | Тонкий фасад: precondition/action функции, вызываемые из XML-диалогов. Не содержит бизнес-логики. | ✏️ EDIT (рефактор) |
| `shustriy_config.script`    | Статичные таблицы: prices, orders_table, timers, drop_spots, category_labels.                     | ➕ NEW             |
| `shustriy_pstor.script`     | Save/load state Шустрого + Order'ов + Quest через `xr_logic.pstor_*`.                             | ➕ NEW             |
| `shustriy_dropbox.script`   | Создание `inventory_box`, спавн item внутри, метка на карте, cleanup.                             | ➕ NEW             |
| `shustriy_quest.script`     | State machine US-3 квеста, спавн quest_item, передача в `tm_*` notifications.                     | ➕ NEW             |
| `shustriy_migration.script` | Action миграции NPC (info_portion + смарт-террейн переключение).                                  | ➕ NEW             |

---

## shustriy.script (fasade)

### Precondition functions (вызываются из `<precondition>` XML)

| Function                         | Signature                         | Returns | Уcловие                                                                             |
| -------------------------------- | --------------------------------- | ------- | ----------------------------------------------------------------------------------- |
| `can_order_pistol`               | `(first_speaker, second_speaker)` | bool    | `not has_active_order("pistol") and money >= prices.pistol`                         |
| `can_order_assault`              | `(first_speaker, second_speaker)` | bool    | `not has_active_order("assault") and money >= prices.assault`                       |
| `can_order_sniper`               | `(first_speaker, second_speaker)` | bool    | `not has_active_order("sniper") and money >= prices.sniper`                         |
| `can_order_outfit`               | `(first_speaker, second_speaker)` | bool    | `not has_active_order("outfit") and money >= prices.outfit`                         |
| `can_open_freedom_dialog`        | `(first_speaker, second_speaker)` | bool    | `shustriy.state == "captured" and has_info("esc_kill_bandits_quest_kill")`          |
| `can_open_unique_quest`          | `(first_speaker, second_speaker)` | bool    | `shustriy.state == "relocated" and quest.state == "available"`                      |
| `has_any_active_order`           | `(first_speaker, second_speaker)` | bool    | `shustriy_pstor.has_any_active_order()`                                             |
| `can_complete_quest_handover`    | `(first_speaker, second_speaker)` | bool    | `quest.state == "accepted" and actor:object("quest_item_shustryi_flash_v1") ~= nil` |
| `is_quest_in_progress`           | `(first_speaker, second_speaker)` | bool    | `quest.state in {"accepted", "item_delivered"}`                                     |
| `is_quest_completed_or_declined` | `(first_speaker, second_speaker)` | bool    | `quest.state in {"weapon_received", "declined"}`                                    |

### Action functions (вызываются из `<action>` XML)

| Function                         | Signature                         | Side effects                                                                                 |
| -------------------------------- | --------------------------------- | -------------------------------------------------------------------------------------------- |
| `action_order_pistol`            | `(first_speaker, second_speaker)` | Списать деньги, создать Order("pistol"), запустить таймер                                    |
| `action_order_assault`           | `(first_speaker, second_speaker)` | Аналогично для assault                                                                       |
| `action_order_sniper`            | `(first_speaker, second_speaker)` | Аналогично для sniper                                                                        |
| `action_order_outfit`            | `(first_speaker, second_speaker)` | Аналогично для outfit                                                                        |
| `action_release_and_migrate`     | `(first_speaker, second_speaker)` | Делегирует в `shustriy_migration.release_and_migrate()`                                      |
| `action_accept_unique_quest`     | `(first_speaker, second_speaker)` | Делегирует в `shustriy_quest.accept_quest()`                                                 |
| `action_complete_quest_handover` | `(first_speaker, second_speaker)` | Делегирует в `shustriy_quest.complete_handover()`                                            |
| `action_decline_unique_quest`    | `(first_speaker, second_speaker)` | Делегирует в `shustriy_quest.decline_quest()`                                                |
| `action_remind_coordinates`      | `(first_speaker, second_speaker)` | Для каждого активного заказа: повторно `news_manager.send_tip` + `level.map_add_object_spot` |

### Engine callbacks

| Callback          | When          | Action                                                                                                                                                                  |
| ----------------- | ------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `on_game_start()` | At game start | Регистрирует callback'и, инициализирует state machine, восстанавливает CreateTimeEvent таймеры из pstor для всех pending заказов (иначе таймеры теряются при save/load) |

---

## shustriy_config.script (constants)

Экспортирует module-level `config` table (read-only):

```lua
config = {
    prices = { ... },          -- см. research.md R-11
    orders_table = { ... },    
    timers = { ... },          
    category_labels = { ... }, 
    drop_spots = {              -- см. research.md R-8
        escape = { 
            { id = "esc_drop_01", pos = {x=,y=,z=}, lvid=, gvid=, label = "у деревни Новичков" },
            { id = "esc_drop_02", pos = {...}, label = "под мостом у Сидоровича" },
        },
        garbage = { 
            { id = "gar_drop_01", ..., label = "у блокпоста бандитов" },
            { id = "gar_drop_02", ..., label = "за северным холмом" },
        },
    },
    quest_target = {            -- US-3
        item_section = "quest_item_shustryi_flash_v1",
        level = "garbage",
        pos = {x=,y=,z=},
        lvid = nil, gvid = nil,
        label = "на Свалке, у блокпоста бандитов",
    },
}
```

**Contract**: ни одна функция модуля не должна модифицировать `config`. Если нужно условное значение — экспортировать функцию `get_*(category)`.

---

## shustriy_pstor.script (persistence)

### API

| Function                                                                | Signature                 | Returns        | Description                                                            |
| ----------------------------------------------------------------------- | ------------------------- | -------------- | ---------------------------------------------------------------------- |
| `load_state(npc)`                                                       | `(npc: cse_alife_object)` | void           | Загружает pstor → module-local cache. Вызывается из object binder NPC. |
| `save_state(npc)`                                                       | `(npc: cse_alife_object)` | void           | Сохраняет module-local cache → pstor. Вызывается из object binder NPC. |
| `get_npc_state()`                                                       | `()`                      | string         | `"captured"` / `"relocated"`                                           |
| `set_npc_state(state)`                                                  | `(state: string)`         | void           | Обновить state                                                         |
| `get_order(category)`                                                   | `(category: string)`      | table or nil   | Вернуть запись Order для category, либо nil                            |
| `has_active_order(category)`                                            | `(category: string)`      | bool           | true если Order существует и status != picked_up                       |
| `has_any_active_order()`                                                | `()`                      | bool           | true если есть хоть один Order                                         |
| `get_active_orders()`                                                   | `()`                      | list of tables | Список всех Order'ов с `status ∈ {pending, ready_for_pickup}`          |
| `create_order(category, item, box_id, level, label, created, deadline)` | `(...)`                   | void           | Зарегистрировать новый Order                                           |
| `mark_order_ready(category)`                                            | `(category)`              | void           | status: pending → ready_for_pickup                                     |
| `delete_order(category)`                                                | `(category)`              | void           | Удалить Order (player looted box)                                      |
| `get_quest_state()`                                                     | `()`                      | string         | См. data-model.md Quest enum                                           |
| `set_quest_state(state)`                                                | `(state: string)`         | void           | Обновить state. Инвариантные проверки внутри.                          |
| `get_quest_deadline()`                                                  | `()`                      | number or nil  | game-time seconds deadline                                             |
| `set_quest_deadline(t)`                                                 | `(t: number)`             | void           |                                                                        |
| `dump()`                                                                | `()`                      | string         | DEV_MODE: pretty-print текущий pstor cache                             |

### Pstor packet schema

См. [pstor.contract.md](./pstor.contract.md).

### Invariants

- INV-P1: `load_state` MUST вызываться до любого get_*.
- INV-P2: `save_state` MUST вызываться после любого set_* / create_order / delete_order, иначе изменения теряются на следующий сейв.
- INV-P3: Все mutations внутренне triggеrят `save_state` через short debounce (≤200ms), чтобы избежать race conditions.

---

## shustriy_dropbox.script (delivery mechanism)

### API

| Function                                            | Signature              | Returns         | Description                                                                                                           |
| --------------------------------------------------- | ---------------------- | --------------- | --------------------------------------------------------------------------------------------------------------------- |
| `pick_drop_spot(level_name, exclude_spot_ids)`      | `(level_name: string, exclude_spot_ids: table)` | table           | Один из `shustriy_config.drop_spots[level_name]`, исключая `spot_id`-ы из `exclude_spot_ids` (чтобы две parallel-order'а не упали на один XYZ → physics Z-fighting). Fallback на `escape` pool если current_level пуст. Если оставшийся пул пуст после exclude — escalate (см. INV-D5).                         |
| `spawn_drop_box(category, item_section, drop_spot)` | `(...)`                | number (box_id) | Создаёт `inventory_box` в `drop_spot.pos`. Внутри ящика спавнит item с `parent_id = box_id`. Возвращает `box_id`.     |
| `add_map_marker(box_id, category_label)`            | `(...)`                | void            | Вызывает `level.map_add_object_spot(box_id, "primary_object", "Заказ от Шустрого: " .. category_label)`               |
| `remove_map_marker(box_id)`                         | `(...)`                | void            | Симметрично                                                                                                           |
| `on_box_use(box_id)`                                | `(box_id)`             | void            | Callback при `actor` use ящика. Маркирует Order(category).status = picked_up, удаляет marker, удаляет Order из pstor, **синхронно вызывает `release_box(box_id)`** (см. INV-D4).                              |
| `release_box(box_id)`                               | `(box_id)`             | void            | Production-mode cleanup: `alife():release(alife():object(box_id), true)`. Вызывается из `on_box_use` после empty-check. Обязателен в release-сборке (предотвращает save-bloat / level-clutter).             |
| `cleanup_empty_boxes()`                             | `()`                   | void            | DEV_MODE / on_game_start sweep: проходит по всем story_id-маркированным `shustriy_box_*`, для тех у которых inventory пуст — вызывает `release_box`. Защита от leak-ов при некорректном on_box_use raceconditions. |

### Engine integration

- Все `inventory_box` спавнятся с `story_id` шаблона `shustriy_box_<category>_<run_id>` для трекинга (если engine это позволяет).
- Callback `on_use_callback` регистрируется через `xr_motivator` или `bind_inventory_box` (см. quick-scan для точного API).

### Invariants

- INV-D1: `spawn_drop_box` атомарен: либо весь tuple (box+item+marker) создан, либо ничего (catch errors, log, retry once).
- INV-D2: `box_id` уникален в рамках сейва; reused IDs не допускаются.
- INV-D3: При `on_box_use` — если box пуст (item уже подобран ранее, например, через `take_all`), не вызывать `delete_order` повторно.
- INV-D4: После успешного `delete_order` в `on_box_use` — обязательный `release_box(box_id)` через `alife():release`. Пустые `inventory_box` в release-сборке запрещены (см. data-model.md I-O4).
- INV-D5: `pick_drop_spot(level, exclude)` фильтрует occupied spots (из `pstor.get_active_orders()` где `drop_level == level` и status ∈ {pending, ready_for_pickup}). Если результат пуст для current_level → fallback на `escape` pool с тем же exclude-filter. Если и escape pool exhausted → log error + reject order в `can_order_*` precondition (UI должен показать "Шустрый: все мои тайники сейчас заняты, забери предыдущий заказ"). См. [reviews/gemini.md](../reviews/gemini.md) F2.

---

## shustriy_quest.script (US-3 state machine)

### API

| Function                     | Signature | Returns | Description                                                                                                                                                                                                                                                                                                                                                      |
| ---------------------------- | --------- | ------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `accept_quest()`             | `()`      | void    | Переход available → accepted. Спавн `quest_item_shustryi_flash_v1` в `quest_target.pos`. ПДА-task через `tm_esc_shustryi_quest`. info `shustriy_quest_accepted`.                                                                                                                                                                                                 |
| `complete_handover()`        | `()`      | void    | Переход accepted → item_delivered. Убрать quest_item из инвентаря актора через **drop + alife():release** (см. [research.md RISK-5](../research.md#открытые-риски); `actor:remove_item` не работает на `quest_item=true`). Создать Order("unique") + spawn drop_box. info `shustriy_quest_item_delivered`. ПДА-task: "Ожидай доставку". Запустить таймер 21600s. |
| `decline_quest()`            | `()`      | void    | Переход available → declined. info `shustriy_quest_unique_declined`. (Это снимет F1+F2 invulnerable.)                                                                                                                                                                                                                                                            |
| `on_unique_delivery_ready()` | `()`      | void    | CreateTimeEvent callback. Маркирует Order("unique") как ready_for_pickup. ПДА-уведомление "забери ствол в [drop_label]".                                                                                                                                                                                                                                         |
| `on_unique_picked_up()`      | `()`      | void    | Callback от dropbox.on_box_use для Order("unique"). Переход item_delivered → weapon_received. info `shustriy_quest_unique_completed`. (Это снимет F1+F2 invulnerable.)                                                                                                                                                                                           |

### State transition guards

| From           | To              | Guard                                                       |
| -------------- | --------------- | ----------------------------------------------------------- |
| available      | accepted        | `shustriy.state == relocated`                               |
| available      | declined        | `shustriy.state == relocated`                               |
| accepted       | item_delivered  | `actor:object(quest_target.item_section) ~= nil`            |
| item_delivered | weapon_received | `Order("unique").status == ready_for_pickup AND box looted` |

Любой illegal переход → no-op + DEV_MODE error log.

---

## shustriy_migration.script (NPC relocation)

### API

| Function                | Signature | Returns | Description                                                                                                                                                                                                      |
| ----------------------- | --------- | ------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `release_and_migrate()` | `()`      | void    | 1) info `esc_shustryi_freed`. 2) pstor: shustriy.state = relocated. 3) Сигнал смарт-террейн переключения (engine-specific — quick-scan). 4) ПДА-tip: "Шустрый: спасибо, сталкер. Найду тебя в Деревне Новичков." |
| `is_migrated()`         | `()`      | bool    | `has_info("esc_shustryi_freed")`                                                                                                                                                                                 |

### Engine integration

Точный API для перемещения NPC между смарт-террейнами — quick-scan TODO. Кандидаты:

- `db.storage[npc_id].object:set_default_walk_path(...)`
- `xr_smart_terrain:assign_to_smart(npc_id, "esc_village_3")` — если есть такой API
- Через job-rotation в смарт-террейне (более safe, но требует логику в LTX)

Финальный выбор — в implement-фазе на основе live-теста.

---

## Совокупный flow (US-1 example)

```
1. Player opens dialog with Шустрый (relocated state).
2. Phrase ID 21 "пистолет (3000 RU)":
   <precondition>shustriy.can_order_pistol</precondition>  → True (нет активных pistol-заказов, есть деньги)
   <action>shustriy.action_order_pistol</action>           → 
     │
     ├─→ db.actor:give_money(-3000)
     ├─→ item = random(orders_table["pistol"])
     ├─→ drop_spot = dropbox.pick_drop_spot(level.name(), exclude_ids)
     ├─→ box_id = dropbox.spawn_drop_box("pistol", item, drop_spot)
     ├─→ dropbox.add_map_marker(box_id, "пистолет")
     ├─→ pstor.create_order("pistol", item, box_id, level.name(), drop_spot.label, game.get_game_time(), game.get_game_time()+3600)
     ├─→ news_manager.send_tip(actor, "Шустрый: заказ принят. Доставка в течение часа.", ...)
     └─→ CreateTimeEvent("nimble_order_pistol", "ready", 3600, function()
            pstor.mark_order_ready("pistol")
            news_manager.send_tip(actor, "Заказ готов. Забери в " .. drop_spot.label, ...)
            return true
         end)

3. After 3600s game time:
   - Order("pistol").status = ready_for_pickup
   - Map marker visible

4. Player walks to drop_spot, opens inventory_box:
   - on_box_use(box_id) fired
   - dropbox.remove_map_marker(box_id)
   - pstor.delete_order("pistol")
   - dropbox.release_box(box_id)
   - News tip: "Шустрый: товар получен. Будь здоров."

5. Player can re-order "pistol" again.
```
