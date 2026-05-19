---
description: "Task list for F3a (HUD bars Clear Sky style) with agent routing and dependency graph"
---

# Tasks: F3a — HUD-полосы в стиле "Исполнитель желаний"

**Input**: Design documents from `/specs/003-hud-bars-csstyle/`
**Prerequisites**: spec.md, plan.md, research.md, data-model.md, contracts/*, quickstart.md (all present)
**Stage tags**: `clarify/003-hud-bars-csstyle/v1` → `plan/003-hud-bars-csstyle/v1` → `tasks/003-hud-bars-csstyle/v1` (this doc)

**Tests**: STALKER-mod (X-Ray Lua) не имеет unit-test infrastructure. Тестирование = manual playtest (`[E2E]` tasks), записанный в [quickstart.md](./quickstart.md).

**Organization**: фазы по US-приоритету (P1 → P2 → P3), агенты подобраны под STALKER-мод и UI-фичу:

- `[BE]` (backend-specialist) — Lua-логика (`*.script`), UI rendering classes, бизнес-логика мода
- `[E2E]` (test-engineer) — playtest сценарии (manual, через MO2 + новая игра)
- `[SETUP]` — pre-flight + config scaffolding + флаги
- `[PERF]` (performance-optimizer) — per-frame budget verification
- `[DOC]` — обновление roadmap / retrospective / quick-scan fill-in

**Not used in F3a**: `[GAME]` (нет XML/LTX/textures — UI целиком в Lua), `[DB]` (нет pstor — HUD stateless), `[SEC]`/`[PENTEST]` (нет security scope), `[FE]`/`[UIUX]` (не web/mobile/figma context — UI через X-Ray API), `[OPS]` (нет CI/CD — mod-deploy через MO2 junction уже работает).

## Format: `[ID] [AGENT] [Story?] Description`

## Path Conventions

- **STALKER mod overlay**: `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/` — единственная зона записи (constitution мода §8 п.1).
- F3a-файлы: 4 (3 в `gamedata/scripts/` + 0 в `configs/` — никаких XML/LTX/textures).
- Tasks ссылаются на конкретные пути файлов в этой иерархии.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Pre-flight checks, scaffolding пустых заготовок, DEV-флаги. Никаких XML/LTX/registration в `system.ltx` для F3a (HUD конструируется целиком из Lua).

- [ ] T001 [SETUP] Pre-flight check: верифицировать F0+F1+F2 ассеты (`mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_config.script` exists, `valera_protector.script` v10 присутствует, `mod_esc_lager_shustryi.ltx` exists), MO2 junction живой (`A.N.T.H.O.L.O.G.Y_2.0/mods/Z_SoC_1.2_Dev` resolves to `mods-source/Z_SoC_1.2_Dev`); abort с явным сообщением если предыдущие фичи не мёрджнуты в `main`
- [ ] T002 [SETUP] Create `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_hud_config.script` с константами: `COLOR_HP/COLOR_ARMOR/COLOR_STAMINA/COLOR_RADIATION/COLOR_BG` через `GetARGB(...)` (FR-003 примерные RGB из [contracts/ui.contract.md](./contracts/ui.contract.md) §4), `BAR_W=190`, `BAR_H=10`, `BAR_GAP=4`, `OFFSET_RIGHT=250`, `OFFSET_BOTTOM=150` (placeholder, calibration в T020), `BASE_RES_W=1920`, `BASE_RES_H=1080`, `LERP_SPEED=5.0`, `INIT_DELAY_S=2.0`, `TEXTURE_BAR="ui_inGame2_stamina_bar"` per [contracts/hud.script.contract.md](./contracts/hud.script.contract.md) §valera_hud_config
- [ ] T003 [SETUP] Create `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_hud_utils.script` skeleton: module-level table + placeholder функции `find_equipped_outfit`, `read_armor_durability`, `get_screen_size`, `compute_hud_position`, `clamp01`, `lerp_toward`, `log_verbose` (все возвращают `nil` или дефолт, заполняются в Phase 2)
- [ ] T004 [SETUP] Update `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_config.script`: добавить флаг `DEV_F3A_VERBOSE = false` (per-frame HUD log throttle; default off для предотвращения log-spam при 60Hz, см. [contracts/callbacks.contract.md](./contracts/callbacks.contract.md) §7 INV-CB8); не трогать существующие F0/F1/F2 флаги

**Checkpoint Phase 1**: scaffolding ready. Phase 2 unlocked.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Helpers для outfit-reading, resolution-adaptation, animation — used by all 4 user stories. Quick-scan для подтверждения engine API имён.

**CRITICAL**: Phase 3+ блокирован до Checkpoint Phase 2

- [ ] T005 [BE] Implement `find_equipped_outfit(actor)` + `read_armor_durability(actor)` в `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_hud_utils.script` per [contracts/hud.script.contract.md](./contracts/hud.script.contract.md) §valera_hud_utils.script "Outfit reading": slot-loop 1..14 с `IsOutfit` фильтром (research R-1, NOT зависит от `slot_active_7` в `system.ltx`), guard на `actor == nil`, `read_armor_durability` возвращает 0 при nil outfit (для FR-034 единообразного скрытия)
- [ ] T006 [BE] Implement `get_screen_size()` + `compute_hud_position(screen_w, screen_h)` в `valera_hud_utils.script` per [contracts/resolution.contract.md](./contracts/resolution.contract.md) §2: `device():width()` / `device():height()` + формула `x = screen_w - OFFSET_RIGHT; y = screen_h - OFFSET_BOTTOM`; pure function (research R-2, FR-022)
- [ ] T007 [BE] Implement `clamp01(v)` + `lerp_toward(current, target, max_delta)` в `valera_hud_utils.script` per [contracts/hud.script.contract.md](./contracts/hud.script.contract.md) §valera_hud_utils.script "Animation helpers": clamp01 двусторонний [0,1] (FR-033), lerp_toward — instant down (return target если current >= target), linear interpolation вверх с capped delta (research R-3 hybrid FR-005)
- [ ] T008 [BE] Implement `log_verbose(fmt, ...)` в `valera_hud_utils.script` per [contracts/callbacks.contract.md](./contracts/callbacks.contract.md) §7: wrapper над `printf`, двойной гейт `valera_config.DEV_MODE and valera_config.DEV_F3A_VERBOSE` (FR-042 + INV-CB8 — предотвращение log-spam при 60Гц)
- [ ] T009 [BE] Quick-scan live-game discovery (per [research.md §R-8](./research.md), QS-1..QS-7): через grep в `[ANT]/gamedata/scripts/` подтвердить (а) точное имя utility `IsOutfit` / эквивалент → корректировать T005 если другое; (б) точное имя per-frame callback (`actor_on_update` vs `on_actor_update` vs `bind_stalker_on_update`) → корректировать T014; (в) существование `CUIStatic:Animate` API → если есть, заменить manual lerp в T011/T007; (г) поведение `CUIStatic` без `SetStretchTexture` → корректировать T011 если требует stretch; (д) позиции базовых индикаторов Anomaly HP/стамины в правом нижнем углу 1920×1080 → откалибровать OFFSET_BOTTOM в T020; **(е) [review fix] верифицировать `db.actor:item_in_slot(7)` при `slot_active_7 = false` — надеть outfit, вызвать item_in_slot(7), убедиться что возвращает non-nil; если nil — fallback на `iterate_inventory` + `is_equipped` check (R-1 rejected alt); (ж) [review fix] верифицировать `CreateTimeEvent` dedup по ID "soc_hud_start" — вызвать дважды, убедиться что callback срабатывает однократно**; записать findings в quickstart.md §8 fill-in template

**Checkpoint Phase 2**: helpers готовы, API имена подтверждены. Phase 3+ unlocked.

---

## Phase 3: User Story 1 — 4-bar HUD рендер (Priority: P1) 🎯 MVP

**Goal**: Чистый 4-bar рендер в правом нижнем углу, цвета по мокапу image15, hybrid анимация (мгновенно вниз / lerp 200мс вверх), без текстовых лейблов (FR-001..FR-008, SC-001..SC-005)

**Independent Test**: см. [quickstart.md](./quickstart.md) §1 (Scenarios A базовый рендер, B реакция на параметры, C hybrid анимация, D скрытие при меню)

### Implementation for User Story 1

- [ ] T010 [BE] [US1] Refactor `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_protector.script` v10: удалить блок создания текстовых лейблов (текущие строки 104-116: `health_label`, `armor_label`, `power_label`, `radiation_label` + AttachChild вызовы для них) per FR-008 + [contracts/ui.contract.md](./contracts/ui.contract.md) §7 "Text labels — ABSENT"; сохранить файл в промежуточном (compile-clean) состоянии для последующих edits
- [ ] T011 [BE] [US1] Implement класс `Bar` в `valera_protector.script` per [contracts/hud.script.contract.md](./contracts/hud.script.contract.md) §Bar class + [contracts/ui.contract.md](./contracts/ui.contract.md) §6: `__init(parent_hud)`, `Init(name, color, max_w, height, offset_y)` создаёт `bg` (CUIStatic + COLOR_BG + alpha 180) и `fill` (CUIStatic + color) через `InitTexture(TEXTURE_BAR) + SetTextureColor + SetStretchTexture(true)`, parent:AttachChild для обоих; `UpdateValue(target, dt, just_loaded)` применяет lerp_toward / instant-down + Show(false)/Show(true) единообразно (FR-005 + FR-034 + I-B3); `Destroy()` cleanup
- [ ] T012 [BE] [US1] Implement класс `SoCHUD : CUIScriptWnd` в `valera_protector.script` per [contracts/hud.script.contract.md](./contracts/hud.script.contract.md) §SoCHUD class + data-model.md §SoCHUD: `__init` (CUIScriptWnd super), `Init(x, y, w, h)` создаёт 4 Bar children в порядке HP/Броня/Стамина/Радиация (FR-002) с правильными offset_y (BAR_H+BAR_GAP), вызывает `SetWndRect(Frect(x,y,w,h))`, инициализирует `is_first_update_after_load=true` (для T022 just_loaded detection), `last_update_time=time_global()/1000`; `Update(dt)` читает 4 значения из `db.actor` (`.health`, `.power`, `.radiation`) + `valera_hud_utils.read_armor_durability(db.actor)`, вызывает `bar:UpdateValue(target, dt, just_loaded)` для каждого; `Show(visible)` делегирует в CUIScriptWnd:Show
- [ ] T013 [BE] [US1] Implement `start_hud()` + `destroy_hud()` module-functions в `valera_protector.script` per [contracts/hud.script.contract.md](./contracts/hud.script.contract.md) §Module functions: `start_hud` вычисляет `w, h = valera_hud_utils.get_screen_size()`, `x, y = valera_hud_utils.compute_hud_position(w, h)`, `hud_w = BAR_W`, `hud_h = 4*BAR_H + 3*BAR_GAP`, instantiate `SoCHUD()`, вызывает `:Init(x, y, hud_w, hud_h)`, `get_hud():AddDialogToRender(hud_instance)`; `destroy_hud` симметрично — `get_hud():RemoveDialogToRender` + `hud_instance = nil` + `last_update_time = nil`; both идемпотентны (nil-guard, INV-S3)
- [ ] T014 [BE] [US1] Implement engine callbacks `on_game_start`, `on_actor_update`, `on_gui_show`, `on_gui_hide`, `on_actor_net_destroy` в `valera_protector.script` per [contracts/callbacks.contract.md](./contracts/callbacks.contract.md) §1-5: `on_game_start` регистрирует все 4 RegisterScriptCallback (callback имя подтверждён в T009) + `CreateTimeEvent("soc_hud_start", "soc_hud_start", INIT_DELAY_S, function() start_hud(); return true end)`; `on_actor_update` вычисляет `dt` через `(time_global()/1000) - last_update_time` (research R-5, fallback 0.016 если last_update_time nil), guard на hud_instance==nil + IsShown, делегирует в `hud_instance:Update(dt)`; `on_gui_show` → `hud_instance:Show(false)`; `on_gui_hide` → `hud_instance:Show(true)`; `on_actor_net_destroy` → `destroy_hud()`
- [ ] T015 [E2E] [US1] Manual playtest per [quickstart.md](./quickstart.md) §1: Scenario A (4 полоски видны через ≤2 сек, порядок HP/Броня/Стамина/Рад сверху вниз, нет лейблов), B (HP падает при уроне, Стамина при беге, Радиация в зоне, Броня от durability), C (hybrid анимация: мгновенно вниз / плавно вверх 200мс через DEV_F3A_VERBOSE logs), D (скрытие при инвентарь/КПК/диалог); зафиксировать sign-off в quickstart §7, mark SC-001..SC-005 ✓ если passed

**Checkpoint US-1**: P1 deliverable работает end-to-end. MVP demo-able — мокап image15 visually matched.

---

## Phase 4: User Story 2 — Slot-independent armor bar (Priority: P1)

**Goal**: Бар брони показывает реальное состояние outfit при `slot_active_7 = false` в `system.ltx` (FR-010..FR-013, SC-010..SC-012)

**Independent Test**: см. [quickstart.md](./quickstart.md) §2 (Scenarios A outfit при slot_active_7=false, B смена outfit, C разные классы outfit)

### Implementation for User Story 2

- [ ] T016 [BE] [US2] Wire `valera_hud_utils.read_armor_durability(db.actor)` для bar.armor в `SoCHUD:Update` в `valera_protector.script` per data-model.md §ActorParam mapping: заменить v10 hardcoded `db.actor:item_in_slot(7):condition()` (или его эквивалент в новом T012 коде) на helper вызов из T005; убедиться, что вызов делается **каждый кадр** (для FR-013 ≤500мс реакции при смене outfit — at 60Hz это ≤16мс, с запасом)
- [ ] T017 [BE] [US2] Verify единообразное FR-034 для bar.armor: при `read_armor_durability == 0` (т.е. `find_equipped_outfit == nil`) → `Bar:UpdateValue(0, dt, ...)` → displayed_value становится 0 → `bg:Show(false) + fill:Show(false)` per [contracts/ui.contract.md](./contracts/ui.contract.md) §6 + data-model.md I-B3; убедиться, что НЕТ "залипания" предыдущего значения durability (I-A3 + I-B3); если default Bar:UpdateValue из T011 уже это делает — задача чисто verification
- [ ] T018 [E2E] [US2] Manual playtest per [quickstart.md](./quickstart.md) §2: Scenario A (без outfit → бар скрыт; купить и надеть комбинезон → бар появляется на 100% за ≤500мс; принять удары → бар сокращается; DEV_MODE log показывает `outfit found in slot=N (slot_active_7=false)`), B (снять outfit → бар скрывается без залипания; надеть экзоскелет → бар появляется с новым значением за ≤500мс), C (повторить A для разных классов outfit: light/heavy/scientific/Долг-Свобода); mark SC-010..SC-012 ✓

**Checkpoint US-2**: P1 deliverable работает. Бар брони стабилен при любой `slot_active_*` конфигурации.

---

## Phase 5: User Story 3 — Resolution-aware positioning (Priority: P2)

**Goal**: HUD корректно работает на 16:9/16:10/21:9/4:3 — прижат к правому нижнему углу через runtime resolution detection (FR-020..FR-023, SC-020..SC-023)

**Independent Test**: см. [quickstart.md](./quickstart.md) §3 (4 запуска: 1920×1080 / 1920×1200 / 3440×1440 / 1024×768)

### Implementation for User Story 3

- [ ] T019 [BE] [US3] Wire `valera_hud_utils.get_screen_size()` + `valera_hud_utils.compute_hud_position(w, h)` в `start_hud()` в `valera_protector.script` per [contracts/resolution.contract.md](./contracts/resolution.contract.md) §2: заменить v10 hardcoded координаты `(830, 620, 190, 150)` на dynamic compute; убедиться, что `compute_hud_position` использует `screen_w - OFFSET_RIGHT` / `screen_h - OFFSET_BOTTOM` (от правого нижнего угла, FR-022 — НЕ от центра)
- [ ] T020 [BE] [US3] Calibrate `OFFSET_BOTTOM` через live-test на 1920×1080 per [contracts/resolution.contract.md](./contracts/resolution.contract.md) §6 (Quick-scan QS-3): запустить игру с DEV_MODE=true, screenshot базового Anomaly HUD счётчика патронов, измерить пиксели от нижней границы экрана до верхней границы счётчика, скорректировать `OFFSET_BOTTOM` в `valera_hud_config.script` (T002) так, чтобы наш HUD заканчивался на 5-10px выше счётчика (FR-006 "над зоной счётчика патронов"); зафиксировать финальное значение. **[review fix] Если QS-6 (T009) выявил перекрытие с базовыми HP/стамина индикаторами Anomaly в той же зоне — скорректировать OFFSET_* так, чтобы избежать визуального конфликта (FR-041, EC-8). Если перекрытие неизбежимо — задокументировать как known issue и предложить MCM-опцию в F3*.x.**
- [ ] T021 [E2E] [US3] Manual playtest per [quickstart.md](./quickstart.md) §3 Resolution matrix: 4 запуска на разрешениях 1920×1080 / 1920×1200 / 3440×1440 / 1024×768 (если 21:9 монитор недоступен — отметить DEFERRED в sign-off), screenshots каждый, сравнить позицию HUD с мокапом image15 + проверить отсутствие перекрытия счётчика патронов / мини-карты / иконок оружия; mark SC-020..SC-023 ✓

**Checkpoint US-3**: P2 deliverable работает на всех целевых разрешениях.

---

## Phase 6: User Story 4 — Edge cases & устойчивость (Priority: P3)

**Goal**: HUD стабильно работает на edge cases (load save, db.actor=nil, death, DEV_MODE off), без lua-ошибок за час геймплея (FR-030..FR-034, FR-042, SC-030..SC-032)

**Independent Test**: см. [quickstart.md](./quickstart.md) §4 (Scenarios A load save, B диалог, C 1 час без ошибок, D death, E DEV_MODE off)

### Implementation for User Story 4

- [ ] T022 [BE] [US4] Implement `just_loaded` detection в `SoCHUD:Update` в `valera_protector.script` per [contracts/callbacks.contract.md](./contracts/callbacks.contract.md) §6: на первый Update() после Init читать флаг `is_first_update_after_load`, передавать его в каждый `bar:UpdateValue(target, dt, just_loaded)`, после первого update — flip в false; в `Bar:UpdateValue` при `just_loaded == true` → `displayed_value := target` мгновенно (без lerp, I-B4); это решает FR-031 (no flash animation после load save) единообразно для всех 4 баров
- [ ] T023 [BE] [US4] Verify единообразное FR-034 для **всех 4 баров** (HP / Броня / Стамина / Радиация) в `Bar:UpdateValue` per data-model.md I-B3: при `displayed_value == 0` → `bg:Show(false) + fill:Show(false)` (никакого "нейтрального" фона); текущий v10 имеет это для HP/стамины/брони (строки 152-155), задача — убедиться, что **радиация** тоже скрывается при 0% (current v10 может всегда показывать радиацию даже при rad=0%); проверка в Bar:UpdateValue из T011 — если default уже так, задача чисто verification
- [ ] T024 [BE] [US4] Implement defensive guards в `SoCHUD:Update` + `on_actor_update` в `valera_protector.script` per data-model.md I-H8 + [contracts/callbacks.contract.md](./contracts/callbacks.contract.md) §1: `SoCHUD:Update` — `if not db.actor then return end` в начале (FR-030, EC-1); `on_actor_update` — `if not hud_instance then return end` + `if not hud_instance:IsShown() then return end` (INV-S4 — skip during 'hidden' state); опционально `if dt < 0 then dt = 0 end` (defensive против time_global wraparound)
- [ ] T025 [BE] [US4] Wire `valera_hud_utils.log_verbose(...)` (из T008) в per-frame log calls в `valera_protector.script` per FR-042 + [contracts/callbacks.contract.md](./contracts/callbacks.contract.md) §7: заменить любые прямые `printf("VALERA HUD: ...")` на `valera_hud_utils.log_verbose(...)`; убедиться, что state-transition logs (`active → hidden`, `destroy_hud`) — обычный DEV_MODE гейт (один уровень), а per-frame bar values — двойной гейт (DEV_MODE + DEV_F3A_VERBOSE)
- [ ] T026 [E2E] [US4] Manual playtest per [quickstart.md](./quickstart.md) §4: Scenario A (load save с HP=50% / Броня=75% / Рад=20% → значения корректные сразу без флэш-анимации; DEV log `instant snap (just_loaded=true)`), B (диалог Сидорович → HUD скрыт → выход → HUD восстановился), C (1 час геймплея с DEV_F3A_VERBOSE=false → grep лога: 0 совпадений `error.*valera`, `lua error`, `assert`), D (смерть → death scene → HUD скрылся; DEV log `destroy_hud`), E (DEV_MODE=false → 5 минут геймплея → grep лога: 0 совпадений `VALERA HUD`); mark SC-030..SC-032 ✓

**Checkpoint US-4**: P3 deliverable работает. HUD стабилен на всех edge cases.

---

## Phase 7: Polish & Cross-Cutting Concerns

**Purpose**: Cross-section smoke-test (F1+F2+F3a совместно), performance verification, документация финализация

- [ ] T027 [E2E] Cross-section smoke-test per [quickstart.md](./quickstart.md) §5: 5 часов реального игрового прохождения с активным F3a + F1 (NPC invulnerable) + F2 (Шустрый 2.0) — заказы у Шустрого, миграция, квест на unique, стандартный бой/торговля/выживание; проверить (а) **0 вылетов**, связанных с HUD / script callbacks (SC-040); (б) F1 + F2 acceptance criteria **продолжают выполняться** при активном F3a (SC-041 — попытка убить Сидоровича жив, Шустрый жив до квеста, и т.д.); (в) лог за 5 часов без lua-ошибок от `valera_protector` / `valera_hud_*` (расширенный SC-031); mark SC-040..SC-041 ✓
- [ ] T028 [PERF] Per-frame budget verification per [plan.md](./plan.md) §Performance Goals (research R-5 target ≤1.3ms/sec для HUD update): включить DEV_F3A_VERBOSE=true на 5 минут геймплея, measure лог-throughput → проверить, что 60Гц callback не пропускает кадры; через Anomaly debug-overlay (если есть) или внешний MSI Afterburner — confirm ≥60 FPS без просадок от F3a HUD; если 1.3ms budget exceeded → профилировать через `time_global()` маркеры в SoCHUD:Update
- [ ] T029 [DOC] Заполнить Quick-scan results в `specs/003-hud-bars-csstyle/quickstart.md` §8 fill-in template: финальные значения QS-1 (точное имя `IsOutfit` или эквивалент), QS-2 (наличие `actor_effects.get_outfit` helper), QS-3 (финальный `OFFSET_BOTTOM` после калибровки в T020), QS-4 (`CUIStatic:Animate` API наличие), QS-5 (точное имя callback из T009), QS-6 (Anomaly HUD конфликты или их отсутствие), QS-7 (`CUIStatic` без текстуры поддержка); пометить research.md decisions как "confirmed" или "corrected"
- [ ] T030 [DOC] Обновить `docs/roadmap.md` §3 Phase 3 F3a: статус → ✅ Done после успешного PR-merge в `main`; зафиксировать ссылки на финальные артефакты (spec.md / plan.md / tasks.md / retrospective.md если есть); опционально записать observation в session memory через `/learn` для будущих UI-фич (F3b/c/d/e получат полезные паттерны: slot-loop reading, resolution adapter, hybrid lerp)

---

## Dependency Graph

```text
# Phase 1 Setup (T001 — pre-flight, blocks all)
T001 → T002, T003, T004

# Phase 2 Foundational (helpers in valera_hud_utils.script + quick-scan)
T002 + T003 + T004 → T005, T006, T007, T008
T005 + T006 + T007 + T008 → T009

# Phase 3 US-1 4-bar HUD рендер (sequential в valera_protector.script)
T009 → T010
T010 → T011
T011 → T012
T012 → T013
T013 → T014
T014 → T015

# Phase 4 US-2 Slot-independent armor (depends on SoCHUD existing)
T012 → T016
T016 → T017
T017 → T018

# Phase 5 US-3 Resolution-aware (depends on start_hud existing)
T013 → T019
T019 → T020
T020 → T021

# Phase 6 US-4 Edge cases (depends on SoCHUD + Bar existing)
T012 → T022
T022 → T023
T023 → T024
T024 → T025
T025 → T026

# Phase 7 Polish (depends on all US E2E passed)
T015 + T018 + T021 + T026 → T027
T027 → T028
T027 → T029
T027 → T030
```

### Graph self-validation

- ✅ Every task ID in Dependencies exists in the task list (T001..T030)
- ✅ No circular dependencies
- ✅ No orphan task IDs
- ✅ Fan-in uses `+` only (T002+T003+T004 → ..., T005+T006+T007+T008 → T009, T015+T018+T021+T026 → T027)
- ✅ Fan-out uses `,` only (T001 → T002,T003,T004; T005..T008 → T009; T027 → T028,T029,T030)
- ✅ No chained arrows on a single line

---

## Parallel Lanes

| Lane | Agent | Tasks | Start condition |
|------|-------|-------|-----------------|
| **Lane A** | `[SETUP]` | T001 → T002, T003, T004 | immediately |
| **Lane B** | `[BE]` Foundational | T005, T006, T007, T008 (parallelizable, разные функции в одном файле — последовательно) → T009 | after T002+T003+T004 |
| **Lane C** | `[BE]` US-1 | T010 → T011 → T012 → T013 → T014 | after T009 (callback name confirmed) |
| **Lane D** | `[BE]` US-2 | T016 → T017 | after T012 (SoCHUD class exists) |
| **Lane E** | `[BE]` US-3 | T019 → T020 | after T013 (start_hud exists) |
| **Lane F** | `[BE]` US-4 | T022 → T023 → T024 → T025 | after T012 (SoCHUD + Bar exist) |
| **Lane G** | `[E2E]` | T015 → T018 → T021 → T026 → T027 | per phase deps (after T014 / T017 / T020 / T025 / all four) |
| **Lane H** | `[PERF]` | T028 | after T027 |
| **Lane I** | `[DOC]` | T029, T030 | after T027 (parallel) |

**Note**: Lanes C, D, E, F все work in `valera_protector.script` — в одном dev-stream sequential edits. С разными devs можно параллельно после T012 (D, E, F branch out).

---

## Agent Summary

| Agent | Task count | Tasks |
|-------|-----------|-------|
| `[SETUP]` | 4 | T001, T002, T003, T004 |
| `[BE]` | 18 | T005, T006, T007, T008, T009, T010, T011, T012, T013, T014, T016, T017, T019, T020, T022, T023, T024, T025 |
| `[E2E]` | 5 | T015, T018, T021, T026, T027 |
| `[PERF]` | 1 | T028 |
| `[DOC]` | 2 | T029, T030 |
| **Total** | **30** | T001..T030 |

---

## User Story Summary

| Story | Priority | Task count | Tasks |
|-------|----------|-----------|-------|
| US-1 4-bar HUD рендер (MVP) | P1 | 6 | T010, T011, T012, T013, T014, T015 |
| US-2 Slot-independent armor | P1 | 3 | T016, T017, T018 |
| US-3 Resolution-aware | P2 | 3 | T019, T020, T021 |
| US-4 Edge cases | P3 | 5 | T022, T023, T024, T025, T026 |
| **Total US tasks** | | **17** | (остальные 13 — Setup/Foundational/Polish) |

---

## Critical Path

Longest dependency chain:

```text
T001 → T002 → T005 → T009 → T010 → T011 → T012 → T013 → T014 → T015 → T016 → T017 → T018 → T019 → T020 → T021 → T022 → T023 → T024 → T025 → T026 → T027 → T028
```

**Length**: 23 tasks (если выполнять строго последовательно одним dev).

**Compression opportunity**: с двумя devs после T012 (SoCHUD класс готов), lanes D/E/F (US-2/US-3/US-4) могут идти параллельно lane C (US-1 продолжение T013-T014). E2E playtests (lane G) могут начинаться сразу после соответствующих implementation chunks. Минимальная длина при 2-3 devs ≈ 17-18 tasks (US-1 implementation остаётся blocker).

---

## Implementation Strategy

### MVP scope (highly recommended)

**MVP = US-1 only** (T001..T015 + skip US-2/3/4):

- 4-bar HUD viewable на 1920×1080 (FHD).
- Без slot-independent armor (US-2 будет показывать 0% при slot_active_7=false — известная регрессия из spec.md §0 п.1).
- Без resolution-adaptivity (US-3 — HUD может уехать на 21:9 — известно из spec.md §0 п.2).
- Без edge case полировки (US-4 — может быть флэш-анимация после load save, debug-logs в production).

**MVP-deliverable**: визуально соответствует мокапу image15 на стандартном 16:9 1920×1080. **Demo-able**.

**Когда MVP достаточно**: если customer sign-off базируется только на визуальной приёмке + есть готовность вернуться к US-2/3/4 в следующем sprint (доводка до v1.0). Constitution мода §8 п.8 ("мокапы — закон") выполнено.

### Incremental delivery

После MVP (T015 ✓):

1. **+US-2** (T016..T018, ≤1 day) → закрывает регрессию "армор=0%" — критично для v1.0 sign-off.
2. **+US-3** (T019..T021, ≤1 day если 21:9 монитор доступен) → закрывает "UI ломается на 21:9" риск из roadmap §6.
3. **+US-4** (T022..T026, ≤1 day) → полировка для production-ready.
4. **Polish** (T027..T030, ≤1 day) → cross-section + perf + docs.

**Total**: ≤5 dev-days с одним dev (включая playtests). С 2 devs параллельно lanes D/E/F = ≤3-4 days.

### Parallel agent strategy

- **Dev 1**: Lane C (US-1) → Lane G (E2E US-1) → Lane D (US-2) → Lane G (E2E US-2)
- **Dev 2** (after T012): Lane E (US-3) || Lane F (US-4) (parallel) → Lane G (E2E US-3, US-4)
- **Both** (Polish): Lane H + Lane I after Lane G T027

**Single dev sequential**: Lane A → B → C → D → E → F → G → H + I. Длина ~ critical path (23 tasks).

---

## Test Infrastructure Note

STALKER X-Ray engine не поддерживает Lua unit-тесты или automated integration tests. Все [E2E] задачи (T015, T018, T021, T026, T027) — **manual playtests** через MO2 + новая игра.

**Verification method**:

1. Чек-листы Acceptance Scenarios из spec.md US-1..US-4 (мапятся 1:1 к quickstart.md §1-4 сценариям).
2. Visual regression: screenshots на 4 разрешениях сравниваются с мокапом image15.
3. Log analysis: grep `_appdata_/logs/xray_*.log` на отсутствие lua-ошибок (SC-031, SC-032).
4. Performance: DEV-overlay FPS counter + DEV_F3A_VERBOSE log throughput для frame budget verification.

**Нет CI/CD** для STALKER mod — приёмка happens через ручной sign-off в [quickstart.md](./quickstart.md) §7.

---

## Stop here

Команда `/speckit.tasks` останавливается после генерации tasks.md.

**Next steps**:

1. `/speckit.analyze` — cross-artifact consistency check (constitution Principle VI gate, step 1 of 2).
2. `/speckit.review` × 2 — independent cross-AI review from Codex / Antigravity / Gemini / Copilot (Principle VI gate, step 2 of 2). Each writes verdict to `specs/003-hud-bars-csstyle/reviews/<provider>.md`.
3. `/speckit.implement` — execute tasks.md (blocked until step 1 PASS + step 2 ≥2 PASS reviewers).
