# Research: Шустрый 2.0 (F2)

**Feature**: 002-nimble-trader-2
**Phase**: 0 (Outline & Research)
**Last updated**: 2026-05-18

---

## Цель

Закрыть все NEEDS CLARIFICATION из Technical Context и зафиксировать архитектурные решения с обоснованием. Каждое решение → Decision + Rationale + Alternatives considered.

---

## R-1: Механизм тайника (drop_point) в X-Ray engine

**Decision**: Тайник реализуется через стандартный класс `inventory_box` (см. Anomaly `m_physic.ltx` секции `inventory_box`/`inventory_box_w` и т.п.). Спавн через `alife():create(section, position, lvid, gvid)` без owner_id — объект создаётся как world entity. Заказанный item кладётся внутрь через item-spawn-as-child паттерн (`alife():create(item_section, ..., parent_id)`).

**Rationale**:
- `inventory_box` — нативный класс STALKER, поддерживает persistent container interface.
- Поддерживает `physic_destroyable_object` interface для сохранения позиции между сессиями.
- Уже используется в Anomaly для тайников (см. `bind_inventory_box.script` и `db.storage` patterns).
- При уничтожении актором (опустошение) ящик можно удалить или оставить (UX-выбор — оставим как часть лора "мусор Зоны").

**Alternatives considered**:
- Прямой спавн `item` в open-world без контейнера. **Rejected**: items на земле могут раствориться через A-Life cleanup (Anomaly периодически вычищает loose items). Тайник стабилен.
- Тело NPC-курьера (мёртвого) с item внутри. **Rejected**: исключено в Clarifications Q1 (опция B исключена в v1.0). Лор "тайник" чище.
- Quest-item с особым state (без визуального контейнера). **Rejected**: не вписывается в "забери руками" UX.

---

## R-2: ПДА-уведомление и метка на карте

**Decision**: 
- Уведомление: `news_manager.send_tip(db.actor, msg, nil, "trader", duration)` (синяя иконка торговца).
- Метка на карте: `level.map_add_object_spot(box_object_id, "primary_object", "Заказ от Шустрого")` — статичная метка типа `primary_object` или `secondary_task_location`. Удаляется при подборе через `level.map_remove_object_spot(box_object_id, "primary_object")`.

**Rationale**:
- `news_manager` — стандарт Anomaly, видим в `dialogs.script`, `xr_effects.script`. Уже используется в текущем `shustriy.script` (line 92, 106).
- `map_add_object_spot` — стандартный API X-Ray для меток на карте (`level.script` interface). Используется в task manager Anomaly.
- Тип метки `primary_object` — не зависит от текущего задания (квестовые метки используют `secondary_task_location`). Для не-квестовых тайников `primary_object` корректен.

**Alternatives considered**:
- Текстовое уведомление без метки на карте. **Rejected**: игрок может забыть координаты, потеря UX.
- ПДА-задание через `task_manager` для каждого заказа. **Rejected**: захламляет журнал заданий (каждый заказ = новое задание). Простой тип метки + текст в новостях достаточен.
- Глобальный `news_manager.send_task` (показывается как `task_state`). **Rejected**: предназначено для квестов, не для одноразовых тайников.

---

## R-3: Сохранение состояния заказов и квеста

**Decision**: Использовать `xr_logic.pstor_*` API на самом NPC `esc_shustryi`. Pstor хранится в save-packet привязанным к objbinder NPC, гарантированно сохраняется/загружается X-Ray engine.

Ключи (см. также [contracts/pstor.contract.md](./contracts/pstor.contract.md)):
- `nimble.version` (number) — версия packet schema, для миграций
- `nimble.state` (string) — `captured` / `relocated`
- `nimble.orders` (string, JSON-like serialized) — список активных заказов
- `nimble.quest.state` (string) — `available` / `accepted` / `item_delivered` / `weapon_received` / `declined`
- `nimble.quest.deadline` (number) — game time seconds для таймера доставки уникального ствола

**Rationale**:
- `xr_logic.pstor_*` — нативный механизм Anomaly persistence на NPC.
- Атомарно сохраняется/загружается с object binder lifecycle — нет рисков рассинхрона.
- Pstor packet versioning через ключ `nimble.version` — стандартный паттерн (видно в `xr_corpse_detection.script` и др.).

**Alternatives considered**:
- Глобальный db.storage stash → save_state. **Rejected**: рассинхрон с NPC binder при unload/online переходах.
- Отдельный JSON-файл в `bin/` или `gamedata/` (как Anomaly Game Settings). **Rejected**: ломает per-save isolation; шаринг состояния между сейвами.
- `info_portion` flags для каждого статуса. **Rejected**: не масштабируется (десятки info на каждый возможный order), захламляет save packet.

---

## R-4: Миграция NPC из АТП в Деревню Новичков

**Decision**: Двухслойный подход:

1. **Триггер** — action в диалоге `dialog_freedom_001` (новый XML файл `dialogs_escape_nimble_freedom.xml`). Action вызывает `shustriy_migration.action_release_and_migrate`, которая:
   - Ставит info_portion `esc_shustryi_freed`
   - Меняет state в pstor: `captured` → `relocated`
   - Триггерит engine-side teleport NPC в стартовую позицию Деревни Новичков (через `db.storage[npc_id].object:set_default_walk_path()` ИЛИ через `xr_smart_terrain.set_npc_job` с переключением смарт-террейна — конкретный механизм определяется quick-scan в implement-фазе).

2. **Логика после миграции** — DLTX-патч на активную схему через `on_info` (канонический X-Ray runtime-switch паттерн; `active = condlist` парсится только при bind, не пере-evaluates при изменении info — см. xr_logic.try_switch_to_another_section):
   ```ini
   ![walker@esc_lager_prisoner]
   on_info = {+esc_shustryi_freed} %=shustriy_migration.switch_to_village_logic%
   ```
   `switch_to_village_logic` — Lua effect-функция, переключающая Шустрого в смарт-террейн Деревни Новичков (точный API — quick-scan: `xr_smart_terrain.set_npc_job` vs прямой load-section). Альтернатива от gemini-review: оставить LTX без условного `active` и переключать смарт-террейн чисто из action `action_release_and_migrate` — но текущий двухслойный подход (info + on_info hook) сохраняет save-load устойчивость.

**Rationale**:
- Использует нативный X-Ray механизм смарт-террейн перехода. Это **тот же** механизм, которым Anthology переключает NPC между локациями (например, Сидорович, Бармен).
- `info_portion` гейт делает миграцию необратимой и сейв-стабильной (загрузка сейва до диалога — Шустрый снова в плену).
- Diff с существующей F1 защитой минимален (мы добавляем условие в logic-секцию, не переписываем `walker@esc_lager_prisoner`).

**Alternatives considered**:
- Удаление NPC и спавн нового через `alife():create("esc_shustryi", new_pos, ...)`. **Rejected**: ломает story_id привязки и invulnerable F1, теряются прошитые в Anthology атрибуты NPC.
- `set_npc_position(actor, new_pos)` direct teleport без смены смарт-террейна. **Rejected**: NPC останется привязан к старому смарт-террейну, поведенческие AI-схемы будут конфликтовать.
- Скрипт-таймер вместо info-портейн перехода. **Rejected**: info_portion — единственный сейв-устойчивый механизм для one-shot триггеров (см. `_g.script` в Anomaly).

**Quick-scan TODO** (на implement-фазе):
- Точное имя смарт-террейна Деревни Новичков (вероятные кандидаты: `esc_smart_terrain_3`, `esc_lager_3_jeep`, `esc_lager_3`). Проверить через `xrs_dump_smart_terrains` в DEV_MODE.
- Точные waypoint для статичной позиции (стол / лавочка / стена) — нужны `way_esc_lager_3_trader_walk` + `way_esc_lager_3_trader_look`.

---

## R-5: Расширение F1 invulnerable на квестовый info_portion

**Decision**: Перепишем условие в F1's `mod_esc_lager_shustryi.ltx`:

```ini
; Было (F1):
![walker@esc_lager_prisoner]
invulnerable = {+esc_kill_bandits_quest_kill} false, true

; Станет (F2):
![walker@esc_lager_prisoner]
invulnerable = {+esc_shustryi_quest_unique_completed} false, {+esc_shustryi_quest_unique_declined} false, true
```

То же для всех `remark@*` секций. Эффект:
- Пока **ни** quest completed **ни** declined info_portion не выдан — `invulnerable = true` (default, последняя clause).
- Когда выдан **любой** из двух — первая matching clause возвращает `false` → Шустрый смертный.

**Синтаксис condlist'а (OR-семантика)**: X-Ray парсит `{...}` блоки как AND внутри одного блока, и как OR между блоками. `{+A +B}` = A AND B (оба info выданы) — это **неправильная** семантика для F2 (взаимоисключающие пути completed/declined никогда не будут оба активны → Шустрый бессмертен навсегда). Правильная OR-семантика — две clause: `{+A} false, {+B} false, true`. См. analyze H1 (2026-05-18).

Аналогично для нового файла `esc_village_shustryi.ltx`:

```ini
[logic@esc_village_shustryi]
active = walker@trader

[walker@esc_village_shustryi]
invulnerable = {+esc_shustryi_quest_unique_completed} false, {+esc_shustryi_quest_unique_declined} false, true
path_walk = way_esc_village_trader_walk
path_look = way_esc_village_trader_look
combat_ignore_cond = always
```

**Rationale**:
- DLTX-операция `!` (override) перезаписывает `invulnerable` поле в существующих секциях, сохраняя остальные поля F1.
- F2 расширяет защиту F1 — это документировано в F1 contract (`F2 переопределит наш mod_esc_lager_shustryi.ltx своим или дополнит`).
- Симметричное условие в обеих локациях (`esc_lager_*` и `esc_village_*`) гарантирует консистентность.
- `combat_ignore_cond = always` для village-логики — Шустрый-торговец не должен ввязываться в драки.

**Alternatives considered**:
- Отдельный файл F2 поверх F1 (например, `mod_esc_lager_shustryi_f2.ltx`). **Rejected**: DLTX-порядок alphabetical, патч F2 не гарантированно применится после F1; проще переписать поле напрямую.
- Использовать F1's info_portion `esc_kill_bandits_quest_kill` как нижнюю границу. **Rejected**: тогда после зачистки АТП Шустрый смертный до начала квеста, и игрок может его убить → потеря US-3.
- Постоянный invulnerable без снятия. **Rejected**: нарушает spec EC-7 (после US-3 защита снимается).

---

## R-6: База уникального ствола (FR-027)

**Decision**: `wpn_groza_nimble` (штурмовая категория из `orders_table["assault"]`).

Уникальная секция (DLTX-патч в `mod_wpn_unique_nimble.ltx`):
```ini
[wpn_groza_unique_nimble_v1]:wpn_groza_nimble
inv_name = "СПЕЦЗАКАЗ Шустрого: ОЦ-14"
description = "wpn_groza_unique_nimble_v1_desc"
cost = 0
condition_shot_dec = 0.0003  ; ниже базового 0.0005 (медленнее износ)
fire_dispersion_base = 0.18  ; ниже базового 0.22 (точнее)
control_inertion_factor = 0.5  ; ниже базового 0.7 (меньше отдача)
```

**Rationale**:
- ОЦ-14 "Гроза" — канонный ствол ТЧ (стартовый ствол Стрелка по сюжету). Идеально якорит линию Шустрого.
- nimble-вариант уже есть в orders_table (line 14 текущего shustriy.script), не требует дополнительных ассетов.
- DLTX `:wpn_groza_nimble` (inheritance) — наследует все поля базового nimble, переопределяет только дельту.
- Лёгкий перебаланс (3 поля) — соответствует Q3=A "слегка прокачиваем".

**Alternatives considered**:
- `wpn_vintorez_nimble` (снайперская). **Rejected**: vintorez уже элитный nimble-ствол, "слегка" не получится без поломки баланса.
- `wpn_desert_eagle_nimble` (пистолет). **Rejected**: пистолет — слабая категория для unique reward, не вписывается в "наградной" ствол.
- Полностью кастомная база (`wpn_ak74m_universal`). **Rejected**: исключено в Clarifications Q3 (опция B). Q3=A фиксирует nimble + переименование.

**Quick-scan TODO**:
- Подтвердить, что `wpn_groza_nimble` существует в текущей сборке Anthology (в `mods-source` или `[ANT]`). Если нет — fallback на `wpn_fn2000_nimble` или `wpn_g36_nimble`.

---

## R-7: Квестовый предмет US-3 и точка спавна

**Decision**: Quest-item — артефакт-флешка `quest_item_shustryi_flash_v1` (DLTX-патч на базе `device_flash`/`af_thread`):
```ini
[quest_item_shustryi_flash_v1]:device_flash
inv_name = "Флешка от связного"
description = "quest_item_shustryi_flash_v1_desc"
quest_item = true        ; нельзя выкинуть/потерять
cost = 0
```

Точка спавна: **Свалка**, у одного из мини-блокпостов сталкеров (например, около `gar_smart_terrain_2`). Точная координата — quick-scan в implement-фазе.

**Rationale**:
- Свалка — соседняя локация с Кордоном (короткий переход через переход `escape → garbage`). Не требует F4 (перенос ТЧ-локаций).
- Флешка как лор — "у меня тут связной с нычки твоей просил передать, найди" — идеально вписывается в narrative Шустрого-делового.
- `quest_item = true` гарантирует, что игрок не может потерять предмет.
- DLTX inherit от `device_flash` — есть в Anomaly базе, не требует новых ассетов.

**Alternatives considered**:
- Артефакт (например, `af_medusa`). **Rejected**: артефакты ценны сами по себе, игрок может не захотеть отдавать.
- Чертёж (документ из quest_items.ltx). **Rejected**: документы используются в основных Anomaly квестах, риск коллизии секций.
- Спавн на АТП (Кордон). **Rejected**: тривиально близко после миграции, не даёт ощущения "квест".
- Спавн в Тёмной Долине / Янтаре. **Rejected**: эти локации могут быть закрыты до F4.

**Quick-scan TODO**:
- Точная координата спавна на Свалке (около `gar_smart_terrain_2` или у одного из тайников бандитов).
- Проверка, что `device_flash` существует в Anomaly base (в `items_devices.ltx` или эквиваленте).

---

## R-8: Drop point координаты для тайников

**Decision**: Динамический выбор из таблицы 3-5 предопределённых safe-spots на **локации актора в момент заказа** (Кордон / Свалка). Если актор на закрытой/недостижимой локации (Подземка, лабы) — drop по умолчанию на Кордон около Сидоровича.

Таблица safe-spots (примерные, точные координаты — quick-scan):
| Локация | Safe-spot ID | Координаты | Описание |
|---------|--------------|------------|----------|
| Кордон (esc) | `esc_drop_01` | TBD | Около деревни Новичков, у одного из домов |
| Кордон (esc) | `esc_drop_02` | TBD | Под мостом у Сидоровича |
| Свалка (gar) | `gar_drop_01` | TBD | У одного из автомобилей-блокпостов |
| Свалка (gar) | `gar_drop_02` | TBD | За холмом у северной границы |

Алгоритм выбора:
1. `current_level = level.name()` актора.
2. Найти подходящую таблицу `drop_spots[current_level]`.
3. Сформировать `exclude_set` = `spot_id`-ы из `pstor.get_active_orders()` где `drop_level == current_level` и `status ∈ {pending, ready_for_pickup}` (см. [reviews/gemini.md](./reviews/gemini.md) F2 — параллельные заказы не должны попасть на один XYZ, иначе X-Ray physics Z-fighting / explosion).
4. Случайный выбор из `drop_spots[current_level] \ exclude_set`.
5. Если результат пуст (все spots заняты на current_level) — fallback на `drop_spots["escape"]` с тем же `exclude_set`.
6. Если и escape pool exhausted — escalate: `make_order` reject'ит заказ с UX-сообщением "Шустрый: все тайники сейчас заняты, забери что есть".

**Rationale**:
- Динамический выбор предотвращает однообразие ("опять тот же тайник"), сохраняя контроль над достижимостью (FR-005).
- Locked к локации актора — соответствует FR-005 "пешая доступность".
- Fallback на Кордон гарантирует, что заказ не теряется, если игрок в лабораториях.

**Alternatives considered**:
- Один статичный drop_point на каждую категорию. **Rejected**: монотонно, нарушает иммерсию.
- Полностью случайная позиция в радиусе N от Шустрого. **Rejected**: риск попадания в недостижимое место (см. EC-6).
- Drop точно у Сидоровича всегда. **Rejected**: не соответствует мобильному характеру Шустрого ("он рассредоточил").

**Quick-scan TODO**:
- Найти 4-6 безопасных координат на Кордоне и Свалке (через `level.add_call("xrs_dump_player_pos")` в DEV_MODE).

---

## R-9: Поведение при повторном заказе (FR-004, EC-4)

**Decision**: Реализация блокировки через precondition-функции в Lua:

```lua
function can_order_pistol(first_speaker, second_speaker)
    if shustriy_pstor.has_active_order("pistol") then
        return false  -- ветка скрыта в диалоге
    end
    return db.actor:money() >= shustriy_config.prices["pistol"]
end
```

Альтернативно — отдельная ветка диалога "проверь статус заказа", которая всегда видна, если есть хотя бы один активный заказ:

```lua
function has_any_active_order(first_speaker, second_speaker)
    return shustriy_pstor.has_any_active_order()
end

function action_remind_coordinates(first_speaker, second_speaker)
    local active = shustriy_pstor.get_active_orders()
    for _, order in ipairs(active) do
        news_manager.send_tip(db.actor, 
            string.format("Шустрый: твой %s ждёт в %s. Координаты на ПДА.", 
                order.category_label, order.location_label),
            nil, "trader", 15000)
        level.map_add_object_spot(order.drop_box_id, "primary_object", order.category_label)
    end
end
```

**Rationale**:
- Precondition-based блокировка — нативный механизм диалогов X-Ray (используется уже в текущем `shustriy.script`).
- Скрытие ветки в UI — самый чистый UX (игрок не видит дисабленный пункт, чтобы не путаться).
- "Напомни координаты" — отдельная ветка, отличная от заказа, повторно посылает уведомление и метку на карте (если она была удалена).

**Alternatives considered**:
- Показать ветку как dim/disabled. **Rejected**: X-Ray dialog UI не поддерживает dim state нативно.
- Молча перезаписать заказ. **Rejected**: исключено в Clarifications Q4 (опции B/C отвергнуты).
- Параллель. **Rejected**: исключено в Clarifications Q4.

---

## R-10: Таймер доставки уникального ствола (US-3)

**Decision**: 6 игровых часов (= 21600 game-seconds). В 6 раз дольше обычных заказов (3600).

**Rationale**:
- Лор-обоснование: "уникальный заказ требует больше связей и времени".
- В реальном времени — около 5-7 минут при стандартной шкале (Anomaly speedup 1:60 → 6 ч game = 6 мин real). Не утомляет, но создаёт ощущение веса.
- Соответствует SC-020: "квест от взял до получил за не более 60 минут реального времени".
- Кратно базовому таймеру (3600) — упрощает конфигурацию.

**Alternatives considered**:
- 24 game-hours (1 game-day). **Rejected**: 20+ минут реального ожидания — фрустрация.
- 2 game-hours. **Rejected**: лор недостаточно "длинный".
- Случайный 4-8 ч. **Rejected**: вариативность не нужна для одношагового квеста.

---

## R-11: Конфигурация прайс-листа и категорий

**Decision**: Извлечь существующий `orders_table` и `prices` из `shustriy.script` в новый `shustriy_config.script`:

```lua
-- shustriy_config.script
config = {}

config.prices = {
    ["pistol"]   = 3000,
    ["assault"]  = 12000,
    ["sniper"]   = 20000,
    ["outfit"]   = 25000,
    -- unique доставляется через квест, не за деньги
}

config.orders_table = {
    ["pistol"]   = { "wpn_desert_eagle_nimble", "wpn_usp_nimble" },
    ["assault"]  = { "wpn_groza_nimble", "wpn_fn2000_nimble", "wpn_g36_nimble" },
    ["sniper"]   = { "wpn_svu_nimble", "wpn_vintorez_nimble" },
    ["outfit"]   = { "cs_heavy_outfit", "scientific_outfit", "exo_outfit" },
    ["unique"]   = { "wpn_groza_unique_nimble_v1" },
}

config.timers = {
    ["pistol"]   = 3600,
    ["assault"]  = 3600,
    ["sniper"]   = 3600,
    ["outfit"]   = 3600,
    ["unique"]   = 21600,  -- 6 game hours
}

config.category_labels = {
    ["pistol"]   = "пистолет",
    ["assault"]  = "штурмовая",
    ["sniper"]   = "снайперская",
    ["outfit"]   = "броня",
    ["unique"]   = "спецзаказ",
}
```

**Rationale**:
- Конфиг в одном месте → проще полировать прайс/таймеры без правки логики.
- `unique` категория добавлена с одним item-кандидатом — расширяемо в будущем.
- `category_labels` для ПДА-сообщений (читабельные RU-имена).

**Alternatives considered**:
- Хардкод в `shustriy.script`. **Rejected**: правка цены требует чтения логики.
- LTX-конфиг через `ini_file`. **Rejected**: избыточно для статичных таблиц.
- JSON в `gamedata`. **Rejected**: X-Ray не поддерживает JSON нативно, нужна обёртка.

---

## R-12: Совместимость с F1 (D-2)

**Decision**: F2 переписывает F1's `mod_esc_lager_shustryi.ltx` (см. R-5). Поскольку F1 в этой ветке (worktree `002-nimble-trader-2`) предполагается уже мёрджнутым в `main`, fresh check перед началом implementation:

```powershell
# Проверка на присутствие F1 ассетов
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\scripts\escape\mod_esc_lager_shustryi.ltx
# Должно быть True
```

Если F1 не мёрджнут — отметить как блокер в `/speckit.analyze`.

**Rationale**:
- F2 spec явно говорит `F2 надстраивается на F1` (см. spec.md §1 Background).
- В F1 contract есть note: "F2 переопределит наш `mod_esc_lager_shustryi.ltx` своим или дополнит".

---

## R-13: Логирование и DEV_MODE-команды

**Decision**: Все DEV_MODE-команды и логи через существующий `valera_config.DEV_MODE` (введён в F0). Список:

| Команда | Назначение |
|---------|-----------|
| `pstor_dump_shustriy` | Вывести текущий pstor Шустрого в console |
| `force_migrate_shustriy` | Принудительно вызвать миграцию (минуя диалог) |
| `force_quest_complete_shustriy` | Дать info `esc_shustryi_quest_unique_completed` (тест EC-7) |
| `clear_all_orders` | Сброс активных заказов (тест save/load) |

Все команды зарегистрированы через `level.add_call` или через debug-меню (если есть).

Логи на каждом state transition:
```lua
if valera_config.DEV_MODE then
    log(string.format("[shustriy] state: %s → %s (info=%s)", old, new, info_portion))
end
```

**Rationale**: §8 п.3 (DEV_MODE) и §8 п.7 (логи >>> предположения) constitution мода.

---

## Сводка решений

| ID | Decision | Влияние |
|----|----------|---------|
| R-1 | inventory_box для тайников | Spawn механика тайника определена |
| R-2 | news_manager + map_add_object_spot | ПДА UI определён |
| R-3 | xr_logic.pstor_* keyed storage | Save format определён |
| R-4 | Smart-terrain переход + info_portion | Миграция NPC определена |
| R-5 | Перепись F1 invulnerable на quest_completed/declined | F1↔F2 совместимость |
| R-6 | wpn_groza_unique_nimble_v1 (Гроза) | База unique ствола |
| R-7 | device_flash quest_item, спавн на Свалке | US-3 квест-item |
| R-8 | Динамический выбор drop_point из таблицы | Точки доставки |
| R-9 | Precondition-blocking + "напомни координаты" ветка | FR-004 поведение |
| R-10 | 6 game-hours для unique | US-3 таймер |
| R-11 | Вынести конфиг в shustriy_config.script | Maintainability |
| R-12 | F1 prerequisite check перед implement | Dependency check |
| R-13 | DEV_MODE-команды + state-transition logs | §8 п.3/§8 п.7 |

**Все NEEDS CLARIFICATION закрыты.** Quick-scan TODO зафиксированы (5 точек: имя смарт-террейна Деревни, waypoint'ы, координаты drop-spots, координата спавна quest-item, base ствола подтверждение). Они **не блокируют** plan-фазу — это конкретные значения, которые добываются live-проверкой в implement-фазе.

---

## Открытые риски

| ID | Риск | Митигация |
|----|------|-----------|
| RISK-1 | Смарт-террейн Деревни Новичков не имеет свободного worker-slot для Шустрого | На quick-scan проверить `xr_smart_terrain.script` для `esc_village_3` (или эквивалент). Если нет — создать кастомный смарт-террейн или добавить slot через DLTX-патч. |
| RISK-2 | Pstor packet ~2500 байт при 5 активных заказах (engine pstor key overhead ~30 байт × N keys значителен) | **Митигация принята** в [pstor.contract.md §5](./contracts/pstor.contract.md): packed-schema под едиными ключами `nimble.o` / `nimble.q` снижает до ~300-500 байт. Target в [plan.md](./plan.md) обновлён на ≤500 байт packed. |
| RISK-3 | `level.map_add_object_spot` не работает с inventory_box ID кросс-локационно | Если spot привязан к локации спавна, то при переходе игрока на другую карту метка пропадёт. Митигация: показывать метку только пока игрок на той же локации, или использовать `level.map_add_object_spot_ser` (serializable variant). |
| RISK-4 | DLTX-патч `mod_esc_lager_shustryi.ltx` (F2 override F1) не применится из-за alphabetical conflict | Quick-scan: имя файла F2-патча должно быть строго после F1 в alphabetical sort. Проверить порядок применения через DLTX-логи. |
| RISK-5 | `quest_item = true` ломает удаление из инвентаря при сдаче | API: использовать `db.actor:transfer_item` для передачи в `npc:object()`, либо `release` через event на Шустром. Quick-scan нужно. |

---

## Recommended next step

Phase 1 — генерация `data-model.md`, `contracts/`, `quickstart.md`.
