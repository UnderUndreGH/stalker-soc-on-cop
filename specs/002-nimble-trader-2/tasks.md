---
description: "Task list for F2 (Шустрый 2.0) with agent routing and dependency graph"
---

# Tasks: Шустрый 2.0 — лор-обёртка, миграция, квест на универсальное оружие

**Input**: Design documents from `/specs/002-nimble-trader-2/`
**Prerequisites**: spec.md, plan.md, research.md, data-model.md, contracts/*, quickstart.md (all present)
**Stage tags**: `clarify/002-nimble-trader-2/v1` → `plan/002-nimble-trader-2/v1` → `tasks/002-nimble-trader-2/v1` (this doc)

**Tests**: STALKER-mod (X-Ray Lua) не имеет unit-test infrastructure. Тестирование = manual playtest (`[E2E]` tasks), записанный в [quickstart.md](./quickstart.md).

**Organization**: фазы по US-приоритету (P1 → P2 → P3), агенты подобраны под STALKER-мод:

- `[GAME]` (game-developer) — XML/LTX/character_desc/tm-конфиги, asset patches
- `[BE]` (backend-specialist) — Lua-логика (`*.script`), бизнес-логика мода
- `[DB]` (database-architect) — pstor schema (data persistence)
- `[E2E]` (test-engineer) — playtest сценарии
- `[SETUP]` — pre-flight + scaffolding
- `[DOC]` — обновление roadmap / architecture

## Format: `[ID] [AGENT] [Story?] Description`

## Path Conventions

- **STALKER mod overlay**: `mods-source/Z_SoC_1.2_Dev/gamedata/` — единственная зона записи (constitution мода §8 п.1).
- Tasks ссылаются на конкретные пути файлов в этой иерархии.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Pre-flight checks, scaffolding пустых заготовок, регистрация в `system.ltx`, quick-scan дискавери

- [X] T001 [SETUP] Pre-flight check: верифицировать F1 ассеты (`mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_lager_shustryi.ltx` exists), F0 ассеты (`character_desc_soc_escape.xml`), MO2 junction живой (`A.N.T.H.O.L.O.G.Y_2.0/mods/Z_SoC_1.2_Dev` resolves to `mods-source/Z_SoC_1.2_Dev`); abort с явным сообщением если F1 не мёрджнут в `main`
- [X] T002 [SETUP] Create F2 directory tree: убедиться что `mods-source/Z_SoC_1.2_Dev/gamedata/configs/{scripts/escape,gameplay,misc,misc/items/weapons,text/rus}` существуют; добавить отсутствующие
- [X] T003 [SETUP] Update `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_config.script`: добавить F2-флаги `DEV_F2_VERBOSE = false`, `DEV_PSTOR_DUMP_ON_SAVE = false` (отключены по дефолту, активируются вручную для отладки)
- [X] T004 [BE] Create `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/shustriy_config.script` с константами `prices`, `orders_table` (включая `unique = { "wpn_groza_unique_nimble_v1" }`), `timers` (3600 для базовых + 21600 для unique), `category_labels` (RU), placeholder секциями `drop_spots = {escape={}, garbage={}}` и `quest_target = {pos=nil, level="garbage", item_section="quest_item_shustryi_flash_v1"}` для будущего заполнения в T009 (per research.md R-11)
- [X] T005 [GAME] Extend `mods-source/Z_SoC_1.2_Dev/gamedata/configs/gameplay/dialogs_escape_nimble.xml`: добавить phrase IDs 40-42 (status check), 50-55 (unique quest accept/decline), 60-62 (handover), 70-71 (in-progress remark), 80-81 (closed remark); обновить `<next>` список в phrase id=1 per [contracts/dialogs.contract.md](./contracts/dialogs.contract.md) §1
- [X] T006 [GAME] Extend `mods-source/Z_SoC_1.2_Dev/gamedata/configs/text/rus/st_dialogs_escape_nimble.xml`: добавить русские строки для phrase IDs 40-81 (orders status + quest) И phrase IDs 0-4 freedom-диалога per [contracts/dialogs.contract.md](./contracts/dialogs.contract.md) §5
- [X] T007 [GAME] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/gameplay/dialogs_escape_nimble_freedom.xml` с полным контентом диалога освобождения (phrase 0-4) per [contracts/dialogs.contract.md](./contracts/dialogs.contract.md) §2
- [X] T008 [GAME] Update `mods-source/Z_SoC_1.2_Dev/gamedata/configs/system.ltx`: зарегистрировать `dialogs_escape_nimble_freedom` в `[dialogs] files=`; добавить story_objects записи `quest_item_shustryi_flash_story` и `shustriy_unique_dropbox_story`; (опц.) зарегистрировать `tm_esc_shustryi_quest` в `[tasks_xrs]` если требуется
- [~] T009 [GAME] Quick-scan live-game discovery: через DEV_MODE команды и `xrs_*` debug API получить: точное имя смарт-террейна Деревни Новичков (`esc_village_3` или эквивалент), waypoint paths `way_esc_village_trader_walk/look`, 4-6 координат drop-spots на Кордоне+Свалке (FR-005 — пешая доступность), координату спавна quest_item на Свалке у `gar_smart_terrain_2`, подтвердить существование `wpn_groza_nimble` в Anthology base, подтвердить API для `inventory_box` `on_use` callback; записать findings обратно в `shustriy_config.script` (T004) и `esc_village_shustryi.ltx` placeholder (T025)

**Checkpoint Phase 1**: scaffolding ready, registrations in system.ltx, конфиг знает реальные координаты

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core data persistence + reusable spawn primitives + facade refactor — должно быть готово до любой US-фичи

**CRITICAL**: Phase 3+ блокирован до Checkpoint Phase 2

- [X] T010 [DB] Implement `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/shustriy_pstor.script`: pstor schema v1 с packed-string serialization (per [contracts/pstor.contract.md](./contracts/pstor.contract.md) §5 — компактная схема ~300-500 байт); экспортировать `load_state`, `save_state`, `get_npc_state/set_npc_state`, `get_order/has_active_order/has_any_active_order/get_active_orders/create_order/mark_order_ready/delete_order`, `get_quest_state/set_quest_state/get_quest_deadline/set_quest_deadline`, `dump()` (DEV_MODE)
- [X] T011 [BE] Implement `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/shustriy_dropbox.script`: `pick_drop_spot(level_name)` (выбор из `shustriy_config.drop_spots`, fallback на `escape`), `spawn_drop_box(category, item_section, drop_spot)` (атомарный `alife():create("inventory_box", pos, ...)` + child item create с parent_id=box), `add_map_marker(box_id, label)` через `level.map_add_object_spot`, `remove_map_marker`, `on_box_use(box_id)` callback skeleton, `cleanup_empty_boxes()` (DEV_MODE) — per [contracts/shustriy.script.contract.md](./contracts/shustriy.script.contract.md) shustriy_dropbox section
- [X] T012 [BE] Refactor `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/shustriy.script`: extract существующий `orders_table`/`prices`/`wait_time` в `shustriy_config.script` (импортировать оттуда); заменить direct `alife():create(item, ..., db.actor:id())` в `finish_order` на `shustriy_dropbox.spawn_drop_box` + `pstor.create_order`; добавить `on_game_start` инициализацию pstor (load_state на esc_shustryi binder); сохранить старые `can_order_*/action_order_*` сигнатуры как тонкие фасады для последующего расширения в T013/T014
- [X] T012a [BE] Implement timer restoration: в `on_game_start()` проитерироваться по `pstor.get_active_orders()`, и для каждого pending-заказа пересоздать `CreateTimeEvent(...)`, рассчитывая оставшееся время (`deadline - game.get_game_time()`), чтобы таймеры не терялись после save/load

**Checkpoint Phase 2**: persistence + spawn + facade готовы. Phase 3+ unlocked.

---

## Phase 3: User Story 1 — Курьерская доставка (Priority: P1) 🎯 MVP

**Goal**: Заказ у Шустрого → ствол через тайник + ПДА (FR-001..FR-006), не в инвентарь автоматически

**Independent Test**: см. [quickstart.md](./quickstart.md) §1 (Scenarios A standard order, B repeat-block, C save/load)

### Implementation for User Story 1

- [X] T013 [BE] [US1] Implement `can_order_pistol/assault/sniper/outfit` preconditions в `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/shustriy.script`: первая проверка `not shustriy_pstor.has_active_order(cat)` (FR-004 block дубля), затем `db.actor:money() >= shustriy_config.prices[cat]` per [contracts/shustriy.script.contract.md](./contracts/shustriy.script.contract.md) precondition table
- [X] T014 [BE] [US1] Implement `action_order_pistol/assault/sniper/outfit` в `shustriy.script`: общий хелпер `make_order(category)` → списать деньги, выбрать `item = random(orders_table[cat])`, `drop_spot = dropbox.pick_drop_spot(level.name())`, `box_id = dropbox.spawn_drop_box(cat, item, drop_spot)`, `dropbox.add_map_marker(box_id, label)`, `pstor.create_order(cat, item, box_id, level.name(), drop_spot.label, game.get_game_time(), game.get_game_time()+timers[cat])`, `news_manager.send_tip "заказ принят"`, `CreateTimeEvent("nimble_order_"..cat, "ready", timers[cat], finish_order_callback)`
- [X] T015 [BE] [US1] Implement `has_any_active_order` precondition + `action_remind_coordinates` в `shustriy.script`: для каждого `order in pstor.get_active_orders()` отправлять `news_manager.send_tip` с шаблоном "Шустрый: твой <label> ждёт в <location>" + `level.map_add_object_spot(box_id, "primary_object", label)` повторно (FR-004 fallback)
- [X] T016 [BE] [US1] Implement timer callback `finish_order_for_category(cat)` в `shustriy.script` (вызывается из `CreateTimeEvent` в T014): `pstor.mark_order_ready(cat)`, `news_manager.send_tip "Шустрый: заказ готов. Координаты на ПДА"`, return true для cleanup time event
- [X] T017 [BE] [US1] Wire `on_box_use` callback в `shustriy_dropbox.script` через `xr_motivator.on_use_callback` или `bind_inventory_box` (точный API — confirmed by quick-scan T009): при actor opens спавненный inventory_box → определить ассоциированный category (через story_id или taggin), `pstor.delete_order(cat)`, `dropbox.remove_map_marker(box_id)`, `news_manager.send_tip "Шустрый: товар получен"`
- [~] T018 [E2E] [US1] Manual playtest per [quickstart.md](./quickstart.md) §1: Scenario A (standard pistol order → ПДА → тайник → подобрать), B (повторный pistol заказ должен скрыть ветку 21 + ветка 40 status check работает), C (save/load с активным заказом, таймер продолжается); зафиксировать sign-off в quickstart §6, mark SC-001..SC-004 ✓ если passed

**Checkpoint US-1**: P1 deliverable работает end-to-end. MVP demo-able.

---

## Phase 4: User Story 2 — Миграция Шустрого (Priority: P2)

**Goal**: После зачистки АТП + диалога "ты свободен" Шустрый переезжает в Деревню Новичков как стационарный торговец (FR-010..FR-015)

**Independent Test**: см. [quickstart.md](./quickstart.md) §2 (Scenarios A migration через freedom, B blocked без зачистки, C save/load до миграции)

### Implementation for User Story 2

- [X] T019 [GAME] [US2] Extend `mods-source/Z_SoC_1.2_Dev/gamedata/configs/creatures/character_desc_soc_escape.xml`: добавить второй `<actor_dialog>escape_nimble_freedom</actor_dialog>` к профилю `esc_shustryi` (рядом с уже существующим `escape_nimble_order` из F0) per [contracts/dialogs.contract.md](./contracts/dialogs.contract.md) §3
- [X] T020 [GAME] [US2] Verify content of `dialogs_escape_nimble_freedom.xml` (created в T007): подтвердить phrase 0-4, precondition `shustriy.can_open_freedom_dialog` на phrase 2, action `shustriy.action_release_and_migrate` на phrase 2; если T007 placeholder — заполнить per [contracts/dialogs.contract.md](./contracts/dialogs.contract.md) §2
- [X] T021 [GAME] [US2] Verify freedom dialog русские строки в `st_dialogs_escape_nimble.xml` (added в T006); подтвердить наличие `esc_nimble_freedom_0..4`, иначе дополнить
- [X] T022 [BE] [US2] Implement `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/shustriy_migration.script`: `release_and_migrate()` (1. `give_info "esc_shustryi_freed"`, 2. `shustriy_pstor.set_npc_state("relocated")`, 3. smart_terrain switch — конкретный engine API подтверждён quick-scan T009 (`db.storage[npc_id].object:set_default_walk_path` / `xr_smart_terrain.assign_to_smart` / LTX-active-cond), 4. `news_manager.send_tip "Шустрый: спасибо, сталкер. Найду тебя в Деревне"`); `is_migrated()` хелпер (`has_info("esc_shustryi_freed")`)
- [X] T023 [BE] [US2] Implement `can_open_freedom_dialog` precondition в `shustriy.script` (returns `pstor.get_npc_state() == "captured" and has_info("esc_kill_bandits_quest_kill")`) + `action_release_and_migrate` (delegates в `shustriy_migration.release_and_migrate`)
- [X] T024 [GAME] [US2] Update `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_lager_shustryi.ltx` (F1's file, расширить): переписать `invulnerable` cond во всех 5 секциях на `{+esc_shustryi_quest_unique_completed} false, {+esc_shustryi_quest_unique_declined} false, true` (OR-семантика: два info-clause + default true; см. analyze H1); добавить новый DLTX-блок `![logic@esc_lager_shustryi]` с `active = {+esc_shustryi_freed} esc_village@trader, walker@esc_lager_prisoner`; добавить pseudo-секцию `[esc_village@trader]` с `smart_terrain = <ID из T009>` per [contracts/invulnerable.contract.md](./contracts/invulnerable.contract.md) §1
- [X] T025 [GAME] [US2] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/esc_village_shustryi.ltx`: village-logic секции `[logic]/[walker@trader]/[meet@trader]` с `path_walk/path_look` waypoints (из T009), `invulnerable = {+completed} false, {+declined} false, true` (OR-семантика, full info names — см. T024), `combat_ignore_cond = always`, `trade_enable = true`, `use = self` per [contracts/invulnerable.contract.md](./contracts/invulnerable.contract.md) §2
- [~] T026 [E2E] [US2] Manual playtest per [quickstart.md](./quickstart.md) §2: Scenario A (зачистка АТП → freedom-диалог → миграция → проверка позиции в Деревне за 15 game-min), B (без зачистки phrase 2 скрыта), C (save до миграции → load → шустрый в плену); mark SC-010..SC-013 ✓

**Checkpoint US-2**: P2 deliverable работает. Миграция стабильна.

---

## Phase 5: User Story 3 — Квест на универсальное оружие (Priority: P3)

**Goal**: После миграции — диалоговая ветка квеста US-3, одношаговый: принеси флешку → сдай → получи unique-ствол через тот же тайник-канал (FR-020..FR-027)

**Independent Test**: см. [quickstart.md](./quickstart.md) §3 (Scenarios A happy path, B decline, C kill-attempts pre-completion, D EC-7 kill after handover)

### Implementation for User Story 3

- [X] T027 [GAME] [US3] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/items/weapons/mod_wpn_unique_nimble.ltx`: DLTX-секция `[wpn_groza_unique_nimble_v1]:wpn_groza_nimble` с переопределениями `inv_name = "СПЕЦЗАКАЗ Шустрого: ОЦ-14"`, `description = wpn_groza_unique_nimble_v1_desc`, `cost = 0`, `condition_shot_dec = 0.0003`, `fire_dispersion_base = 0.18`, `control_inertion_factor = 0.5` per [research.md](./research.md) R-6
- [X] T028 [GAME] [US3] Create DLTX-патч `quest_item_shustryi_flash_v1` в `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/items/devices/` (или эквивалент Anomaly): `[quest_item_shustryi_flash_v1]:device_flash` с `inv_name = "Флешка от связного"`, `description = quest_item_shustryi_flash_v1_desc`, `quest_item = true`, `cost = 0` per [research.md](./research.md) R-7
- [X] T029 [GAME] [US3] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/tm_esc_shustryi_quest.ltx`: task manifest с секциями `[esc_shustryi_quest_unique]` (title/descr/icon/condlist_0..2/target/on_init) + 2 подзадачи `_subtask_find_flash`/`_subtask_wait_delivery` per [contracts/tm_quest.contract.md](./contracts/tm_quest.contract.md) §1
- [X] T030 [GAME] [US3] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/text/rus/st_tasks_escape.xml`: русские строки заданий `esc_shustryi_quest_unique_title`, `*_descr_accepted`, `*_descr_find_flash`, `*_descr_delivered`, `*_descr_wait_delivery` + строки для items `wpn_groza_unique_nimble_v1_desc`, `quest_item_shustryi_flash_v1_desc` per [contracts/tm_quest.contract.md](./contracts/tm_quest.contract.md) §2 + [research.md](./research.md) R-6/R-7
- [X] T031 [BE] [US3] Implement `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/shustriy_quest.script`: state machine с методами `accept_quest()` (give_info "esc_shustryi_quest_accepted", `alife():create(quest_item_shustryi_flash_v1, target.pos, ...)` присваивая story_id `quest_item_shustryi_flash_story`, добавить task через `task_manager`), `complete_handover()` (handover quest_item per [research.md RISK-5](./research.md#открытые-риски): `local item = db.actor:object("quest_item_shustryi_flash_v1"); if item then db.actor:drop_item(item); alife():release(alife_object(item:id()), true) end` — drop+release, **не** `actor:remove_item` (последний блокируется engine'ом для `quest_item=true`); give_info "esc_shustryi_quest_item_delivered", create Order("unique") + spawn dropbox + CreateTimeEvent(21600s)), `decline_quest()` (give_info "esc_shustryi_quest_unique_declined"), `on_unique_delivery_ready()` (mark ready + news_tip), `on_unique_picked_up()` (set state weapon_received + give_info "esc_shustryi_quest_unique_completed") per [contracts/shustriy.script.contract.md](./contracts/shustriy.script.contract.md) shustriy_quest section
- [X] T032 [BE] [US3] Implement quest preconditions в `shustriy.script`: `can_open_unique_quest` (state==relocated && quest.state==available), `can_complete_quest_handover` (quest.state==accepted && actor:object("quest_item_shustryi_flash_v1") ~= nil), `is_quest_in_progress` (quest.state ∈ {accepted, item_delivered}), `is_quest_completed_or_declined` (quest.state ∈ {weapon_received, declined})
- [X] T033 [BE] [US3] Implement quest actions в `shustriy.script`: `action_accept_unique_quest`, `action_complete_quest_handover`, `action_decline_unique_quest` — все делегируют в `shustriy_quest.*` методы
- [X] T034 [BE] [US3] Wire unique-order delivery в `shustriy_dropbox.on_box_use`: при опустошении box с category="unique" → вызвать `shustriy_quest.on_unique_picked_up()` (помечает invulnerable снятым через info `esc_shustryi_quest_unique_completed`); таблица соответствия box_id → category уже в pstor (Order.box_id field)
- [~] T035 [E2E] [US3] Manual playtest per [quickstart.md](./quickstart.md) §3: Scenario A (полный happy path: квест → флешка → сдача → 6 game-hours → тайник → unique stvol → kill Шустрого работает), B (decline снимает защиту), C (kill попытки в state available/accepted/item_delivered = жив), D (EC-7: kill после получения unique = умирает); mark SC-020..SC-023 + EC-1, EC-7 ✓

**Checkpoint US-3**: P3 deliverable работает. F2 контент полный.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: DEV_MODE команды, итоговый smoke-test, обновление документации

- [X] T036 [BE] Implement DEV_MODE debug команды в `shustriy.script` (gated by `valera_config.DEV_F2_VERBOSE`): `valera_pstor_dump_shustriy` (вывод pstor cache в console), `valera_force_migrate_shustriy` (skip dialog → release_and_migrate), `valera_force_quest_complete_shustriy` (give_info "esc_shustryi_quest_unique_completed"), `valera_clear_all_orders` (для тест save/load); регистрация через `level.add_call` или эквивалентный engine console-hook
- [~] T037 [E2E] Cross-cutting smoke-test per [quickstart.md](./quickstart.md) §4: 10 real-time hours playthrough на single save с full happy path (4 категории + миграция + US-3 квест); проверить 0 вылетов (SC-030), все 31 SC одновременно валидны (SC-031); зафиксировать в quickstart §6 sign-off
- [X] T038 [DOC] Update `docs/roadmap.md`: F2 → ✅ complete, добавить ссылку на merge PR (когда будет), обновить timeline F0/F1/F2 секций, перенести F2 в "Завершённые фичи"
- [X] T039 [DOC] (Optional) Update `specs/main/architecture.md` и/или `specs/main/requirements.md` если data-flow / mod topology менялся (например, новый pstor schema или новые story_objects); skip если изменений нет

**Checkpoint Phase 6**: F2 ready for `/speckit.analyze` → `/speckit.review` → `/speckit.implement` gate.

---

## Dependency Graph

### Dependencies

```
T001 → T002
T002 → T003
T002 → T004
T002 → T005
T002 → T006
T002 → T007
T002 → T009
T005 + T007 → T008
T004 + T009 → T010
T004 + T009 → T011
T010 + T011 → T012
T012 → T012a
T008 + T012a → T013
T013 → T014
T014 → T015
T014 → T016
T011 → T017
T013 + T014 + T015 + T016 + T017 → T018
T018 → T019
T018 → T020
T018 → T021
T018 → T022
T018 → T023
T018 → T024
T018 → T025
T019 + T020 + T021 + T022 + T023 + T024 + T025 → T026
T026 → T027
T026 → T028
T026 → T029
T026 → T030
T026 → T031
T031 → T032
T031 → T033
T011 + T031 → T034
T027 + T028 + T029 + T030 + T032 + T033 + T034 → T035
T035 → T036
T035 → T037
T036 + T037 → T038
T038 → T039
```

### Self-Validation Checklist

- [x] Every task ID in Dependencies (T001..T039) exists in the task list above
- [x] No circular dependencies (forward-only graph через фазы)
- [x] No orphan task IDs referenced that don't exist
- [x] Fan-in uses `+` only, fan-out uses `,` only
- [x] No chained arrows on a single line

---

## Dependency Visualization

```mermaid
graph LR
    T001 --> T002
    T002 --> T003
    T002 --> T004
    T002 --> T005
    T002 --> T006
    T002 --> T007
    T002 --> T009
    T005 & T007 --> T008
    T004 & T009 --> T010
    T004 & T009 --> T011
    T010 & T011 --> T012
    T012 --> T012a
    T008 & T012a --> T013
    T013 --> T014
    T014 --> T015
    T014 --> T016
    T011 --> T017
    T013 & T014 & T015 & T016 & T017 --> T018
    T018 --> T019
    T018 --> T020
    T018 --> T021
    T018 --> T022
    T018 --> T023
    T018 --> T024
    T018 --> T025
    T019 & T020 & T021 & T022 & T023 & T024 & T025 --> T026
    T026 --> T027
    T026 --> T028
    T026 --> T029
    T026 --> T030
    T026 --> T031
    T031 --> T032
    T031 --> T033
    T011 & T031 --> T034
    T027 & T028 & T029 & T030 & T032 & T033 & T034 --> T035
    T035 --> T036
    T035 --> T037
    T036 & T037 --> T038
    T038 --> T039
```

---

## Parallel Lanes

| Lane | Agent Flow           | Tasks                                                                   | Blocked By                                        |
| ---- | -------------------- | ----------------------------------------------------------------------- | ------------------------------------------------- |
| 1    | `[SETUP]`            | T001 → T002 → T003                                                      | —                                                 |
| 2    | `[GAME]` config/XML  | T005, T006, T007 (parallel after T002) → T008 → ...continues in each US | T002                                              |
| 3    | `[GAME]` quick-scan  | T009                                                                    | T002                                              |
| 4    | `[BE]` config        | T004                                                                    | T002                                              |
| 5    | `[DB]` pstor         | T010                                                                    | T004 + T009                                       |
| 6    | `[BE]` foundational  | T011 → T012 → T012a                                                     | T010 (T011 needs T004+T009; T012 needs T010+T011) |
| 7    | `[BE]` US-1 logic    | T013 → T014 → T015 → T016 (parallel after T014), T017 (after T011)      | T008 + T012a                                      |
| 8    | `[E2E]` US-1         | T018                                                                    | T013+T014+T015+T016+T017                          |
| 9    | `[GAME]` US-2 assets | T019, T020, T021, T024, T025 (parallel after T018)                      | T018                                              |
| 10   | `[BE]` US-2 logic    | T022 → T023                                                             | T018                                              |
| 11   | `[E2E]` US-2         | T026                                                                    | T019..T025 fan-in                                 |
| 12   | `[GAME]` US-3 assets | T027, T028, T029, T030 (parallel after T026)                            | T026                                              |
| 13   | `[BE]` US-3 logic    | T031 → T032, T033 (parallel after T031), T034 (after T011+T031)         | T026                                              |
| 14   | `[E2E]` US-3         | T035                                                                    | T027..T034 fan-in                                 |
| 15   | `[BE]` polish        | T036                                                                    | T035                                              |
| 16   | `[E2E]` polish       | T037                                                                    | T035                                              |
| 17   | `[DOC]`              | T038 → T039                                                             | T036+T037                                         |

**Note**: lanes 9 и 10 (US-2 assets vs US-2 logic) — parallel; lanes 12 и 13 (US-3 assets vs US-3 logic) — parallel. Это даёт ускорение фаз 4 и 5 при наличии нескольких агентов.

---

## Agent Summary

| Agent     | Task Count | Tasks                                                                                           | Can Start After                          |
| --------- | ---------- | ----------------------------------------------------------------------------------------------- | ---------------------------------------- |
| `[SETUP]` | 3          | T001, T002, T003                                                                                | immediately                              |
| `[BE]`    | 16         | T004, T011, T012, T012a, T013, T014, T015, T016, T017, T022, T023, T031, T032, T033, T034, T036 | T002 (T004); T010+T011 (T012); see graph |
| `[GAME]`  | 14         | T005, T006, T007, T008, T009, T019, T020, T021, T024, T025, T027, T028, T029, T030              | T002; see phase gates                    |
| `[DB]`    | 1          | T010                                                                                            | T004 + T009                              |
| `[E2E]`   | 4          | T018, T026, T035, T037                                                                          | end of each phase                        |
| `[DOC]`   | 2          | T038, T039                                                                                      | T037                                     |

**Total**: 40 tasks

**Critical Path** (longest dependency chain): T001 → T002 → T009 → T010 → T011 → T012 → T012a → T013 → T014 → T015 → T018 → T022 → T023 → T026 → T031 → T033 → T034 → T035 → T036 → T038 → T039 (**21 nodes**)

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup (T001-T009)
2. Complete Phase 2: Foundational (T010-T012a) — **CRITICAL**, блочит все US
3. Complete Phase 3: User Story 1 (T013-T018)
4. **STOP and VALIDATE**: запустить новую игру, выполнить quickstart §1 sign-off
5. If pass — MVP можно демонстрировать: лор-обёртка работает, главный блокер v1.0 закрыт

### Incremental Delivery

1. Setup + Foundational → база готова
2. US-1 → MVP (лор-обёртка). Test pass → можно мерджить, F2 v0.1 deliverable.
3. US-2 → миграция. Test pass → F2 v0.2.
4. US-3 → квест. Test pass → F2 v1.0 complete (заклинается F1-защита).
5. Polish (T036-T039) → ready for `/speckit.analyze`.

### Parallel Agent Strategy (Claude Code via /orchestrate)

1. Orchestrator completes Phase 1 setup directly (T001-T003 [SETUP]).
2. После T002 — split parallel lanes:
   - `[BE]` lane: T004 → (wait T009) → T010 → T011 → T012 → T012a
   - `[GAME]` lane: T005, T006, T007 параллельно → T008 → T009
3. После T012a (Phase 2 done) — start US-1 [BE] lane: T013-T017 sequential.
4. После T018 (US-1 playtest pass) — fork on US-2:
   - `[GAME]` lane: T019, T024, T025 (parallel)
   - `[GAME]` lane: T020, T021 (parallel)
   - `[BE]` lane: T022 → T023
5. После T026 (US-2 playtest) — fork on US-3:
   - `[GAME]` lane: T027, T028, T029, T030 (4 parallel)
   - `[BE]` lane: T031 → T032, T033 (parallel) → T034
6. После T035 — параллельно T036 ([BE]) + T037 ([E2E]).
7. После T036+T037 — sequential T038 → T039 ([DOC]).

### Multi-Session Strategy (Codex / Antigravity / Gemini reviewers)

Reviewers получают весь tasks.md + spec.md + plan.md + contracts/* для `/speckit.review` пост-tasks этап.

---

## Notes

- **STALKER X-Ray-специфика**: задачи под `[BE]` пишут Lua-скрипты под Anomaly framework, не Node/Python. Coding conventions из `.github/instructions/coding/copilot-instructions.md` применимы концептуально (no console.log → use `log()`, no swallow errors, typed-структура с проверками).
- **Manual playtest = E2E**: Lua-mod не имеет unit-test infrastructure. Все sanity checks через DEV_MODE-команды (T036) и playtest scenarios (T018/T026/T035/T037).
- **Shared file isolation**: `shustriy.script` касается несколько фаз ([BE] tasks); sequential ordering в graph гарантирует, что нет одновременной правки.
- **DLTX safety**: `mod_esc_lager_shustryi.ltx` принадлежит F1 (created в F1's contract). T024 расширяет, не заменяет — semantic compatibility сохранена.
- **Quick-scan TODO closure**: T009 — единственная задача с live-game discovery. Если не сделана — Phase 2 заблокирована (T010/T011 нуждаются в правильно заполненных координатах).
- **Constitution VI gate**: после T039 → `/speckit.analyze` → `/speckit.review` ×2 → `/speckit.implement` permitted.

**Next**: `/speckit.analyze` для cross-artifact consistency check + verdict.
