---
description: "Task list for F4 (Адаптация сюжета ТЧ) with agent routing and dependency graph"
---

# Tasks: F4 — Адаптация сюжета Shadow of Chernobyl

**Input**: Design documents from `/specs/004-soc-storyline-port/`
**Prerequisites**: spec.md, plan.md, research.md, data-model.md, contracts/* (6 files), quickstart.md (all present)
**Stage tags**: `spec/004-soc-storyline-port/v1` → `clarify/004-soc-storyline-port/v1` → `plan/004-soc-storyline-port/v1` → `tasks/004-soc-storyline-port/v1` (этот doc)

**Tests**: STALKER-mod (X-Ray Lua) не имеет unit-test infrastructure. Тестирование = manual playtest (`[E2E]` tasks), записанный в [quickstart.md](./quickstart.md).

**Organization**: фазы по US-priority (P1 → P2 → P3), агенты подобраны под STALKER-мод:

- `[BE]` (backend-specialist) — Lua-логика (`*.script`), shim layer, endings dispatcher, DEV-команды
- `[GAME]` (game-developer) — XML/LTX configs (DLTX patches, story_ids), asset patches
- `[E2E]` (test-engineer) — manual playtest сценарии
- `[SETUP]` — pre-flight + scaffolding + флаги
- `[PERF]` (performance-optimizer) — FPS verification
- `[DOC]` — обновление roadmap / retrospective / quick-scan fill-in

**Not used in F4**: `[DB]` (нет pstor — engine-managed state), `[FE]`/`[UIUX]` (не UI-фича), `[OPS]` (нет CI/CD), `[SEC]`/`[PENTEST]` (нет security scope), `[REFACTOR]`/`[DEBUG]` (greenfield F4, не legacy).

## Format: `[ID] [AGENT] [Story?] Description`

## Path Conventions

- **STALKER mod overlay**: `mods-source/Z_SoC_1.2_Dev/gamedata/` — единственная зона записи (constitution мода §8 п.1).
- F4 файлы: 3 Lua scripts + 1 LTX + 5 DLTX patches + 1 file edit = **9 new files, 1 edit**.

## Execution note

**Phase 3 (US-1) — integration test**. US-1 имеет только E2E task (T007) который зависит от Phase 4-8 implementation completes. Это intentional — US-1 — integration validation всего F4, не standalone implementation. **Phase 4 (US-2)** идёт параллельно/раньше Phase 3 по executable order.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Pre-flight checks, scaffolding пустых заготовок, DEV-флаги. Никаких новых scripts/LTX в Phase 1 — только prep.

- [X] T001 [SETUP] Pre-flight check per [quickstart.md §0](./quickstart.md): верифицировать F0+F1+F2+F3a baseline files (`mods-source/Z_SoC_1.2_Dev/gamedata/scripts/{valera_config,valera_protector,valera_hud_config,valera_hud_utils,shustriy}.script` + F1 DLTX `mod_esc_lager_shustryi.ltx` + F2/F3a configs); MO2 junction живой; abort с явным сообщением если предыдущие фичи не мёрджнуты в `main`
- [X] T002 [SETUP] Update `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_config.script`: добавить флаг `DEV_F4_VERBOSE = false` (mirrors F3a `DEV_F3A_VERBOSE` pattern; per-frame log throttle для F4 endings/dev cmd verbose mode); не трогать существующие F0/F1/F2/F3a флаги
- [X] T003 [SETUP] Create directory tree `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/{escape,garbage,yantar,x10}/` для DLTX patches; добавить отсутствующие папки. **No `system.ltx` edit required** (resolved Gemini-F1 / GLM-F3 2026-05-19 — story_ids loaded через DLTX `mod_system_storyids.ltx` auto-merge, не через `system.ltx` includes)

**Checkpoint Phase 1**: scaffolding ready, DEV_F4_VERBOSE флаг доступен. Phase 2 unlocked.

---

## Phase 2: Foundational (Quick-scan)

**Purpose**: Гипотезы из research.md verify через grep на реальных Anthology файлах. Без quick-scan implementation проходит на defaults — стабильно, но less optimal.

**CRITICAL**: Phase 3+ блокирован до Checkpoint Phase 2

- [X] T004 [BE] Quick-scan QS-1 + QS-2 per [research.md §R-11](./research.md): через grep в MO2-instance `[ANT]/gamedata/scripts/*.script` найти legacy ТЧ-функции (паттерны `\bgive_info\(|\bdisable_info_portion\(|\bhas_alife_info\(|\bspawn_section\(|\bmove_actor\(|\bcreate_squad\(|\bgive_money\(`) — список расширяет SHIMS table в T010; через grep в `[ANT]/gamedata/configs/gameplay/info_*.xml` найти точные имена critical path info_portion'ов — update [contracts/endings.contract.md §7](./contracts/endings.contract.md) CRITICAL_PATH_INFO table и записать findings в [quickstart.md §10](./quickstart.md) fill-in template
- [X] T005 [BE] Quick-scan QS-4 + QS-6 (extended) per [research.md §R-11](./research.md): inspect `[ANT]/gamedata/configs/levels.ltx` для 16-location status (present/merged/missing) → update [contracts/location_manifest.contract.md §1](./contracts/location_manifest.contract.md); grep `invulnerable\s*=` в `[ANT]/gamedata/configs/scripts/{escape,garbage,yantar,x10}/<npc>.ltx` для определения которые из 5 F4 NPC (Сидорович/Барин/Сахаров/Доктор/Стрелок) уже invulnerable в Anthology → skip соответствующий DLTX-patch в T015..T019; **Extended scope** (resolved Gemini-F4 / GLM-F4 2026-05-19): (а) grep `\[logic@\w+\]` в каждом NPC LTX для **exact section name verification** — если Anthology использует другое имя (e.g., `logic@esc_trader_main` вместо `logic@esc_sidorovich`), скорректировать `![logic@...]` в T015-T019 DLTX-patches на actual name; (б) grep `<actor_dialog>|<story_id>` в `[ANT]/gamedata/configs/creatures/character_desc_*.xml` для проверки **character_desc story_id consistency** — если character_desc hardcodes story_id strings, document conflicts в quickstart §10
- [X] T006 [BE] Quick-scan QS-3 + QS-5 + QS-7 + QS-8 per [research.md §R-11](./research.md): (а) grep `story_id\s*=\s*(2[0-9]{5})` в `[ANT]/gamedata/configs/` — подтвердить range `200000..299999` collision-free, иначе расширить до `300000..399999`; (б) inspect `[ANT]/gamedata/videos/` или `textures/intro/` для ending video assets `ending_wishmaster.ogm` и др. — если отсутствуют, fallback_text используется по умолчанию; (в) grep `^function xr_effects\.` для подтверждения API mechanism; (г) grep `actor_wishmaster|ending_` в `[ANT]/gamedata/scripts/` + `gameplay/info_*.xml` для Anthology endings impl — уточнить trigger_info имена в [contracts/endings.contract.md §2](./contracts/endings.contract.md) ENDINGS table

**Checkpoint Phase 2**: quick-scan findings собраны, defaults подтверждены или скорректированы. Phase 3+ unlocked.

---

## Phase 3: User Story 1 — Critical path Сидорович→ЧАЭС (Priority: P1) 🎯 MVP

**Goal**: Пройти весь главный сюжет ТЧ от точки старта до финала на ЧАЭС/Саркофаге без crashes и soft-locks (FR-001..005, SC-001..005)

**Independent Test**: см. [quickstart.md §1](./quickstart.md) — full critical path playthrough (Stage 1-5, 12-20h)

**Execution note**: US-1 — **integration validation** всего F4. Phase 3 содержит только E2E task, который зависит от Phase 4-8 implementation completion. Sequential phase order relaxed — Phase 4-8 идут раньше (фактически), Phase 3 запускается after they finish.

### Implementation for User Story 1

- [ ] T007 [E2E] [US1] Full critical path manual playthrough Сидорович→ЧАЭС→default Wishmaster ending per [quickstart.md §1](./quickstart.md) Stage 1-5 (12-20h реального геймплея): Stage 1 Кордон → **verify FR-002 starting inventory** (ПМ + 2 магазина 9x18 + бинт + аптечка + ПДА; document deviation если Anthology defaults другие — resolved GLM-F5 2026-05-19) → Сидоровича стартовый квест → invulnerable verify EC-1; Stage 2 Свалка→Агропром→Тёмная Долина→X18; Stage 3 Бар→Янтарь→X16→Радар; Stage 4 X10 Стрелок cutscene→Припять; Stage 5 ЧАЭС→Саркофаг→default Wishmaster ending → game-over; **EC-11 save-race check**: попытаться сделать manual save во время 5-сек ending timer window → verify save либо блокируется через `alife():disable_save()`, либо post-load recovery срабатывает (SC-043); verify SC-001 (≤20h), SC-002 (0 crashes), SC-003 (0 soft-locks), SC-004 (≤3 lua-warnings), SC-005 (FPS ≥30 в 5 точках), **SC-011** (≤10 fatal lua-warnings от soc_compat за полный playthrough), **SC-043** (save/load during ending → game-over в ≤15s); зафиксировать sign-off в [quickstart.md §9](./quickstart.md)

**Checkpoint US-1**: MVP integration test passed. Если provider гарантирует SC-001..SC-005 → F4 v1.0 acceptance criterion §10 release checklist closed.

---

## Phase 4: User Story 2 — soc_compat.script shim layer (Priority: P1)

**Goal**: Lua-прокладка для legacy ТЧ-функций — устраняет `attempt to call global` errors от Anthology ТЧ-портированных скриптов (FR-010..014, SC-010..012)

**Independent Test**: см. [quickstart.md §2](./quickstart.md) — 30-минутный Cordon test + log grep

### Implementation for User Story 2

- [X] T008 [BE] [US2] Create `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/soc_compat.script`: module-level `SHIMS` registry table с 5 baseline shim entries (`give_info`, `disable_info_portion`, `has_alife_info`, `give_actor`, `kill_actor`) per [contracts/soc_compat.contract.md §2.1-2.5](./contracts/soc_compat.contract.md); каждый entry с typed signature `{name, forward, strategy, source}` — strategy=`"forward"` для всех 5, source-описания на русском
- [X] T009 [BE] [US2] Implement `make_safe_shim(shim_def)` + `PENDING_QUEUE` + `flush_pending_queue` helpers в `soc_compat.script` per [contracts/soc_compat.contract.md §3-4](./contracts/soc_compat.contract.md): pcall-wrapper над `shim_def.forward`, на ошибку — log warning (DEV_MODE gate) + silent return nil; return value passed through для shim'ов с output (has_alife_info). **Pending Events Queue** (resolved Gemini-F2 HIGH 2026-05-19): если `db.actor == nil` и `shim.requires_actor == true`, buffer event в `PENDING_QUEUE`; register `actor_on_net_spawn` callback для `flush_pending_queue` replay → no silent event drops. **Double-registration guard** (resolved Gemini-F6 / GLM-F6 2026-05-19): проверка `_G[shim.name]` существования перед re-write — защищает от `g_reload_scripts` console + other-mod conflicts. Implement `on_game_start()` который iterate SHIMS table + registers callback + coverage log
- [X] T010 [BE] [US2] Extend SHIMS table в `soc_compat.script` с QS-1 findings (из T004): добавить shim entries для обнаруженных дополнительных ТЧ-функций (типичные кандидаты `spawn_section`, `move_actor`, `create_squad`, `give_money` per [contract §5](./contracts/soc_compat.contract.md)); каждая extension — typed signature + forward стратегия (resolve в Anomaly-equivalent через `db.actor:` или `alife():`)
- [ ] T011 [E2E] [US2] 30-минутный Cordon test per [quickstart.md §2 Scenarios A+B](./quickstart.md): новая игра → 30 мин геймплея (диалоги, квесты бандитов, артефакты) → grep `_appdata_/logs/xray_<user>.log` на `attempt to call global` — expect 0 matches (SC-010); verify shim coverage log shows ≥5 registered functions (SC-012). **Scope atomic — только pre-T007 verifications**; SC-011 (full playthrough ≤10 fatal warnings) verified отдельно в T007 sign-off (resolved T1 finding 2026-05-19).

**Checkpoint US-2**: shim layer работает. Phase 3 (US-1) execution unlocked для critical path.

---

## Phase 5: User Story 3 — 16 локаций доступны (Priority: P2)

**Goal**: Все 16 ТЧ-локаций доступны через `jump_to_level_f4` DEV-команду + critical path level-changers работают (FR-020..023, SC-020..021)

**Independent Test**: см. [quickstart.md §3](./quickstart.md) — sequential `jump_to_level_f4` matrix calls

### Implementation for User Story 3

- [X] T012 [BE] [US3] Create `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/soc_compat_dev.script`: module-level boilerplate (require valera_config, valera_endings stub) + comment placeholders для DEV-команд `dump_story_ids`/`dump_info_portions`/`jump_to_level_f4`/`force_ending` (extended в T013, T024, T027) + final xr_effects registration block at file bottom per [contracts/dev_commands.contract.md §5](./contracts/dev_commands.contract.md); on_game_start log "registered N DEV commands" with DEV_MODE gate
- [X] T013 [BE] [US3] Implement `jump_to_level_f4(actor, npc, params)` функцию в `soc_compat_dev.script` per [contracts/dev_commands.contract.md §3](./contracts/dev_commands.contract.md): DEV_MODE guard, params[1] validate как level_name, forward в `xr_effects.jump_to_level(actor, npc, {level_name})` если API доступен иначе fallback через `level.change_game_vertex` (QS-7 от T006 уточняет precise API); register `xr_effects.jump_to_level_f4 = jump_to_level_f4` в registration block. **Note**: для `dump_story_ids` (T027) используется LTX-parse approach (resolved Gemini-F5 / GLM-F7 2026-05-19), не 100K-iteration scan
- [ ] T014 [E2E] [US3] Full location matrix per [quickstart.md §3](./quickstart.md): 16 sequential `exec xr_effects.jump_to_level_f4 <name>` console calls для каждой локации (escape, garbage, agroprom, agroprom_underground, darkvalley, x18, bar, military, yantar, x16, radar, x10, pripyat, cnpp, military_2, sarcophagus); verify каждый jump loads без crash; count present/merged/missing per QS-4 findings (T005); mark SC-020 (≥13/16 = partial pass per FR-022 known limitations OR full 16/16 pass) + SC-021 critical path 10+ transitions check

**Checkpoint US-3**: DEV-команда работает, 16-location matrix verified.

---

## Phase 6: User Story 4 — 5 ключевых NPC story-protected (Priority: P2)

**Goal**: Сидорович/Барин/Сахаров/Доктор/Стрелок invulnerable до завершения их quests через F1 invulnerable extension pattern (Q4=A, FR-035, EC-1, EC-7, SC-030, SC-031)

**Independent Test**: см. [quickstart.md §4](./quickstart.md) — 5 NPC findable + dialog work + F1/F2 non-regress

### Implementation for User Story 4

- [X] T015 [GAME] [US4] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_sidorovich.ltx` DLTX-patch per [contracts/invulnerable_extension.contract.md §2.1](./contracts/invulnerable_extension.contract.md): `![logic@esc_sidorovich]` block с `invulnerable = {+esc_kill_bandits_quest_kill} false, true` (OR-семантика — invulnerable=true до выдачи quest_done info_portion); Russian comment explaining ТЧ-канон context; SKIP if QS-6 (T005) показал, что Сидорович уже invulnerable в Anthology — отметить в quickstart §10
- [X] T016 [GAME] [US4] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/garbage/mod_gar_barin.ltx` per [contract §2.2](./contracts/invulnerable_extension.contract.md): `![logic@gar_barin]` с `invulnerable = {+gar_barin_quest_done} false, true`; guard info name verify через QS-2 findings (T004) — если Anthology использует другое имя, скорректировать; SKIP if QS-6 показал native protection
- [X] T017 [GAME] [US4] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/yantar/mod_yan_sakharov.ltx` per [contract §2.3](./contracts/invulnerable_extension.contract.md): `![logic@yan_sakharov]` с `invulnerable = {+radar_brain_burner_killed} false, true`; SKIP if QS-6
- [X] T018 [GAME] [US4] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/yantar/mod_yan_doctor.ltx` per [contract §2.4](./contracts/invulnerable_extension.contract.md): `![logic@yan_doctor]` с `invulnerable = {+yan_doctor_quest_done} false, true`; **SKIP** если QS-6 (T005) показал, что Доктор отсутствует в Anthology порте (FR-022 known limitation)
- [X] T019 [GAME] [US4] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/x10/mod_x10_strelok.ltx` per [contract §2.5](./contracts/invulnerable_extension.contract.md): `![logic@x10_strelok]` с `invulnerable = {+x10_strelok_cutscene_triggered} false, true` (EC-7); SKIP if QS-6
- [ ] T020 [E2E] [US4] NPC verification per [quickstart.md §4](./quickstart.md): на каждой локации с F4 NPC — `exec xr_effects.dump_story_ids` показывает story_id; диалог открывается с правильной приветственной фразой + quest-веткой; попытаться застрелить NPC до квеста — verify жив; завершить quest → попытаться снова — verify mortal (либо игнор если не критично для regression); запустить F1+F2 acceptance scenarios — verify все ✓ (SC-030, SC-031, SC-091 partial)

**Checkpoint US-4**: 5 NPC protected, F1+F2 non-regress confirmed.

---

## Phase 7: User Story 5 — 7 канонических концовок (Priority: P3)

**Goal**: Все 7 ТЧ-эндингов (default Wishmaster + 4 false + Monolith + True Strelok) playable через natural flow + `force_ending` DEV-команду (Q3=B, FR-060..062, FR-070, SC-040..042)

**Independent Test**: см. [quickstart.md §5](./quickstart.md) — 7×`force_ending` calls

### Implementation for User Story 5

- [X] T021 [BE] [US5] Create `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_endings.script`: full `ENDINGS` table с 7 entries per [contracts/endings.contract.md §2](./contracts/endings.contract.md) (wishmaster_default, wishmaster_riches, wishmaster_immortality, wishmaster_insight, wishmaster_mirror, monolith, true_strelok); каждый entry имеет display_name, trigger_info, completion_info, video (optional), fallback_text (Russian), is_default flag; module-level `CRITICAL_PATH_INFO` table per §7 (Stage 1-5 info portions); guard info_portion names verify через QS-2 findings (T004)
- [X] T022 [BE] [US5] Implement `play_ending(name)` dispatcher в `valera_endings.script` per [contracts/endings.contract.md §3](./contracts/endings.contract.md): lookup ENDINGS[name], guard `db.actor` nil + missing trigger_info; give completion_info via `db.actor:give_info_portion()` **через `safe_call` pcall-wrapper** (resolved GLM-F1 2026-05-19); **call `alife():disable_save()` immediately после completion_info issuance** для блокировки save-race во время 5-сек timer window (resolved Gemini-F3 / GLM-F2 2026-05-19); news_manager.send_tip с fallback_text (20s display); CreateTimeEvent 5s delay для `db.actor:kill(db.actor)` game-over flow (FR-005)
- [X] T023 [BE] [US5] Implement `force_ending(name)` + `list_endings()` + `get_known_info_portions()` + **on_game_start recovery** в `valera_endings.script` per [contracts/endings.contract.md §4-8](./contracts/endings.contract.md): force_ending — DEV_MODE guarded, give trigger_info + call play_ending; list_endings возвращает sorted array of names; get_known_info_portions объединяет CRITICAL_PATH_INFO + ENDINGS trigger+completion → используется в dump_info_portions (T027); **on_game_start endings recovery** (resolved GLM-F2 / Gemini-F3 2026-05-19) — на load scan активных `completion_info` portions из ENDINGS table, если any active (save случился в 5-сек window до kill) → `CreateTimeEvent("valera_endings_recovery", "delay", 2.0, ...)` re-trigger `db.actor:kill()` для game-over screen; on_game_start log "loaded 7 endings"
- [X] T024 [BE] [US5] Add `xr_effects.force_ending` registration в `soc_compat_dev.script` (созданный T012): новая function `force_ending_dev(actor, npc, params)` которая DEV_MODE-guards + parses params[1] + delegate в `valera_endings.force_ending(params[1])` per [contracts/dev_commands.contract.md §4](./contracts/dev_commands.contract.md); add to registration block at file bottom
- [ ] T025 [E2E] [US5] Force-ending all 7 endings per [quickstart.md §5 Scenario A](./quickstart.md): 7 sequential `exec xr_effects.force_ending <name>` console calls (wishmaster_default → wishmaster_riches → ... → true_strelok); каждый — verify в логе `[valera_endings] played 'X' → completion_info='Y'` + fallback_text shown + 5s → game-over screen → main menu; mark SC-040 (default Wishmaster), SC-041 (Monolith), SC-042 (7/7 endings via force_ending)

**Checkpoint US-5**: 7 endings dispatcher работает, all reachable через DEV-команду.

---

## Phase 8: User Story 6 — Story IDs миграция (Priority: P3)

**Goal**: ТЧ story_id мигрированы в reserved range `200000..299999`, без коллизий с Anthology + F1/F2/F3a (FR-080..083, SC-050..051)

**Independent Test**: см. [quickstart.md §6](./quickstart.md) — `dump_story_ids` audit + save/load preservation

### Implementation for User Story 6

- [X] T026 [GAME] [US6] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/mod_system_storyids.ltx` (**filename change** resolved Gemini-F1 2026-05-19 — `mod_*` префикс необходим для DLTX auto-discovery; previous filename `soc_compat_story_ids.ltx` engine бы проигнорировал): **`![story_ids]` section** (с `!` DLTX override prefix) с ~15 entries в reserved range per [contracts/story_ids.contract.md §1](./contracts/story_ids.contract.md) — Section A (соц NPCs: soc_strelok=200000, soc_doctor=200010, soc_ghost=200020, soc_fang=200030, soc_kruglov=200040), Section B (quest items: soc_strelok_pda=200100, soc_kruglov_documents=200110, soc_x18_documents=200120, soc_x16_documents=200130, soc_decoder=200140), Section C (cutscene anchors: soc_x10_cutscene_anchor=200200, soc_sarcophagus_endings=200210, soc_cnpp_final=200220), Section D (reserved); stride 10 between entries; Russian comments; range collision-free per T006 QS-3
- [X] T027 [BE] [US6] Add `dump_story_ids(actor, npc, params)` + `dump_info_portions(actor, npc, params)` functions в `soc_compat_dev.script` (созданный T012) per [contracts/dev_commands.contract.md §1-2](./contracts/dev_commands.contract.md): **dump_story_ids** — parse `mod_system_storyids.ltx` через `ini_file()` + `ini:r_line()` для actual used IDs (resolved Gemini-F5 / GLM-F7 2026-05-19 — НЕ 100K iteration scan; LTX-parse approach занимает <0.5ms vs 1-5s frame freeze), log каждый entry с его engine name через `xr_logic.story_obj_by_id`; **dump_info_portions** — call `valera_endings.get_known_info_portions()` (из T023), iterate список, log те которые `db.actor:has_info(portion_id)` true; register `xr_effects.dump_story_ids` + `xr_effects.dump_info_portions` в registration block
- [ ] T028 [E2E] [US6] Story IDs audit per [quickstart.md §6](./quickstart.md): Scenario A — `exec xr_effects.dump_story_ids` показывает только наши IDs в range без коллизий (SC-050); Scenario B — играть 1h, save (F5), `dump_story_ids` → record N entries, exit → load → `dump_story_ids` → verify same N + same IDs; повторить 5 точечных тестов в разных save/load configurations (SC-051)

**Checkpoint US-6**: story_id mapping verified, save/load preserve IDs.

---

## Phase 9: Polish & Cross-Cutting Concerns

**Purpose**: Cross-section regression (F0+F1+F2+F3a non-regress), performance verification, documentation finalization

- [ ] T029 [E2E] Cross-section regression test per [quickstart.md §7](./quickstart.md): re-run F0 acceptance (cleanup files present), F1 acceptance (4 NPC Толик/Фанат/Лис/Шустрый invulnerable до их quests), F2 acceptance (Шустрый delivery via тайник, migration, unique quest), F3a acceptance (4-bar HUD на 1920×1080, hybrid animation, no flash on load) — ВСЕ должны passing при активном F4; mark SC-090, SC-091
- [ ] T030 [PERF] FPS measurement per [quickstart.md §1 Stage checkpoints](./quickstart.md) + [research.md §R-10](./research.md): через DEV-overlay (MSI Afterburner или engine debug) измерить FPS в 5 точках (Кордон у Сидоровича, Бар, Янтарь у Сахарова, Радар, ЧАЭС); verify ≥30 FPS на минимальных настройках в 5/5 проверках (SC-005, SC-092); если регрессия — профилировать `soc_compat` shim overhead через `DEV_F4_VERBOSE=true` 5min sample
- [X] T031 [DOC] Fill `specs/004-soc-storyline-port/quickstart.md §10` quick-scan results template: финальные значения QS-1 (final SHIMS table size), QS-2 (corrections к CRITICAL_PATH_INFO), QS-3 (collision-free verification), QS-4 (16-location final manifest), QS-5 (video assets per ending), QS-6 (skipped DLTX-patches list), QS-7 (xr_effects API confirmation), QS-8 (Anthology endings trigger_info verify); update [research.md](./research.md) Резюме решений если defaults были скорректированы
- [X] T032 [DOC] Update `docs/roadmap.md` §3 Phase 4 F4: статус → ✅ Done после PR merge в `main`; добавить summary одной строкой ("Critical path Сидорович→ЧАЭС playable, 7 endings, 5 NPC protected, soc_compat shim для ≤20 ТЧ-функций"); link to retrospective.md если `/speckit.retrospective` ran; зафиксировать observation через `/learn` если выявлены reusable patterns для будущих storyline-фич

---

## Dependency Graph

```text
# Phase 1 Setup (T001 — pre-flight, blocks all)
T001 → T002, T003, T004, T005, T006

# Phase 4 US-2 soc_compat (foundation для US-1)
T002 + T004 → T008
T008 → T009
T009 → T010
T010 → T011

# Phase 5 US-3 Locations (needs soc_compat_dev.script base)
T011 + T005 → T012
T012 → T013
T013 → T014

# Phase 6 US-4 NPCs (5 DLTX patches, parallel after setup+QS-6)
T003 + T005 → T015, T016, T017, T018, T019
T015 + T016 + T017 + T018 + T019 → T020

# Phase 7 US-5 Endings (needs QS-2 info portions, depends на soc_compat_dev.script)
T004 → T021
T021 → T022
T022 → T023
T023 + T012 → T024
T024 → T025

# Phase 8 US-6 Story IDs + DEV cmds (depends на soc_compat_dev.script + QS-3)
T006 → T026
T012 + T026 → T027
T027 → T028

# Phase 3 US-1 Integration test (depends на ВСЕ implementation phases)
T011 + T014 + T020 + T025 + T028 → T007

# Phase 9 Polish (after integration test passes)
T007 → T029
T029 → T030, T031
T030 + T031 → T032
```

### Graph self-validation

- ✅ Every task ID in Dependencies exists in the task list (T001..T032)
- ✅ No circular dependencies (each task depends only on lower-numbered IDs или parallel sub-chains)
- ✅ No orphan task IDs
- ✅ Fan-in uses `+` only (T002+T004→T008, T011+T005→T012, T015+T016+T017+T018+T019→T020, T023+T012→T024, T012+T026→T027, T011+T014+T020+T025+T028→T007, T030+T031→T032)
- ✅ Fan-out uses `,` only (T001 → T002,T003,T004,T005,T006; T003+T005 → T015,T016,T017,T018,T019; T029 → T030,T031)
- ✅ No chained arrows on a single line

---

## Parallel Lanes

| Lane | Agent | Tasks | Start condition |
|------|-------|-------|-----------------|
| **Lane A** | `[SETUP]` | T001 → T002, T003 | immediately |
| **Lane B** | `[BE]` Quick-scan | T004, T005, T006 (parallel different greps) | after T001 |
| **Lane C** | `[BE]` US-2 | T008 → T009 → T010 | after T002 + T004 |
| **Lane D** | `[BE]` US-3 base | T012 → T013 | after T011 + T005 |
| **Lane E** | `[GAME]` US-4 | T015, T016, T017, T018, T019 (parallel) | after T003 + T005 |
| **Lane F** | `[BE]` US-5 | T021 → T022 → T023 → T024 | after T004 (+T012 for T024) |
| **Lane G** | `[GAME]`+`[BE]` US-6 | T026, T027 | after T006 (+T012 for T027) |
| **Lane H** | `[E2E]` | T011 → T014 → T020 → T025 → T028 → T007 → T029 | per dependency chain |
| **Lane I** | `[PERF]`+`[DOC]` | T030, T031 → T032 | after T029 |

**Note**: Lanes C/D/F write в разные Lua-файлы (soc_compat.script / soc_compat_dev.script / valera_endings.script). Lane E touches 5 разных DLTX-files. Real-world parallelism достижим если ≥3 devs available. С одним dev — Lane H E2E playthrough (T007) — main time sink (12-20h playtime).

---

## Agent Summary

| Agent | Task count | Tasks |
|-------|-----------|-------|
| `[SETUP]` | 3 | T001, T002, T003 |
| `[BE]` | 13 | T004, T005, T006, T008, T009, T010, T012, T013, T021, T022, T023, T024, T027 |
| `[GAME]` | 6 | T015, T016, T017, T018, T019, T026 |
| `[E2E]` | 7 | T007, T011, T014, T020, T025, T028, T029 |
| `[PERF]` | 1 | T030 |
| `[DOC]` | 2 | T031, T032 |
| **Total** | **32** | T001..T032 |

---

## User Story Summary

| Story | Priority | Task count | Tasks |
|-------|----------|-----------|-------|
| US-1 Critical path (MVP integration) | P1 🎯 | 1 | T007 |
| US-2 soc_compat shim | P1 | 4 | T008, T009, T010, T011 |
| US-3 Locations matrix | P2 | 3 | T012, T013, T014 |
| US-4 5 NPCs invulnerable | P2 | 6 | T015, T016, T017, T018, T019, T020 |
| US-5 7 endings dispatcher | P3 | 5 | T021, T022, T023, T024, T025 |
| US-6 Story IDs + DEV cmds | P3 | 3 | T026, T027, T028 |
| **US-tagged total** | | **22** | (остальные 10 — Setup/Foundational/Polish) |

---

## Critical Path

Longest dependency chain (single-dev sequential execution):

```text
T001 → T002 → T008 → T009 → T010 → T011 → T012 → T013 → T014 → T007 → T029 → T030 → T032
```

**Length**: 13 tasks (но T007 — 12-20h реального геймплея на одиночке, это main wall-clock time sink).

**Compression opportunity**:

- С 3 devs (BE + GAME + E2E parallel): Lanes C/D/E/F/G работают одновременно после foundational phase. Реальное wall-clock — limited by T007 playthrough length (~20h playtime + 5-10 dev days implementation).
- E2E lanes (T011/T014/T020/T025/T028) могут начинаться сразу после respective implementation chunks — не нужно ждать всё implementation done.

**Estimated wall-clock**:

- **Single dev**: ~17-20 days (10-12 days implementation + 5-7 days playtest + iteration)
- **2-3 devs parallel**: ~10-14 days (parallel implementation + 1 dev на E2E playthrough)
- **Limit**: T007 critical path playthrough — 12-20h irreducible (по spec A-7 estimate)

---

## Implementation Strategy

### MVP scope

**MVP F4 = full Phase 1-8 implementation** — невозможно срезать без compromising US-1 critical path. F4 ≠ web-app где MVP = 1 user story; F4 = integration of storyline где каждый US contributes к critical path:

- **US-2 mandatory** — без shim layer Anthology скрипты крашат игру.
- **US-4 mandatory** — без NPC protection игрок может убить Сидоровича до выдачи квеста.
- **US-5 mandatory** (at minimum default Wishmaster) — без ending'a финал = soft-lock.
- **US-6 mandatory** — story_id ranges defined в LTX, required для DEV-команд.
- **US-3 optional** — нужен только для DEV testing matrix (SC-020); MVP playable без него.

**Minimal viable MVP (~8-10 dev days)**:

1. Phase 1+2 (Setup + Quick-scan): T001..T006
2. Phase 4 (US-2 soc_compat): T008..T011
3. Phase 6 (US-4 NPCs): T015..T020 (5 DLTX + verify, skip NPC if QS-6 covers)
4. Phase 7 (US-5 minimal Endings): T021..T023 (ENDINGS table + dispatcher; SKIP T024-T025 if just default Wishmaster acceptable)
5. Phase 8 (US-6 partial): T026 (story_ids ltx only); T027-T028 deferred to v1.0.x
6. Phase 3 (US-1): T007 (full playthrough)

**Full F4 v1.0 (~17-20 dev days)**: все 32 tasks.

### Incremental delivery

Recommended sequence для chunked PR delivery:

1. **PR 1**: Phase 1+2 (T001..T006) — setup + quick-scan findings, no code yet. Document-only PR.
2. **PR 2**: Phase 4 (T008..T011) — soc_compat shim + 30min Cordon test. Foundational.
3. **PR 3**: Phase 5 (T012..T014) — DEV-команды skeleton + jump_to_level.
4. **PR 4**: Phase 6 (T015..T020) — 5 NPC DLTX-patches + verify.
5. **PR 5**: Phase 7 (T021..T025) — endings dispatcher + 7-endings testing.
6. **PR 6**: Phase 8 (T026..T028) — story_ids + dump commands.
7. **PR 7**: Phase 3 (T007) + Phase 9 (T029..T032) — full integration + cross-section + docs.

Each PR должен pass `/speckit.analyze` + ≥2 external reviews (Principle VI) before merge.

### Parallel agent strategy

- **Dev 1 (BE-focus)**: Lane C (US-2) → Lane D (US-3 base) → Lane F (US-5) → Lane G (US-6 BE part)
- **Dev 2 (GAME-focus)**: Lane E (US-4 5 DLTX) → Lane G (US-6 LTX part)
- **Dev 3 (E2E-focus, after impl)**: Lane H (T011 → T014 → T020 → T025 → T028 → T007 → T029)
- **Dev 4 (Polish, optional)**: Lane I (T030 PERF + T031/T032 DOC)

**Single dev sequential**: Lanes C → D → E → F → G → H → I. Длина ≈ critical path (~17-20 days).

---

## Test Infrastructure Note

STALKER X-Ray engine не поддерживает Lua unit-тесты. Все 7 [E2E] задач (T007/T011/T014/T020/T025/T028/T029) — **manual playtests** через MO2 + новая игра.

**Verification method**:

1. **Acceptance Scenarios** из spec.md US-1..US-6 (мапятся 1:1 к quickstart.md §1-7).
2. **Log analysis**: grep `_appdata_/logs/xray_*.log` на `attempt to call global` (SC-010), `lua error`/`fatal` (SC-002, SC-011, SC-031), `assertion` (SC-031).
3. **DEV-команды** для testing — `dump_story_ids`, `dump_info_portions`, `jump_to_level_f4`, `force_ending` (FR-093).
4. **Cross-section regression** (T029): F0+F1+F2+F3a acceptance scenarios re-run.

**Нет CI/CD** для STALKER mod — приёмка через ручной sign-off в [quickstart.md §9](./quickstart.md).

**Critical Test**: T007 (US-1 full playthrough) — 12-20h реального геймплея — irreducible time wall. Может быть split на multiple sessions с save/load (FR-031 + R-3 multi-frame just_loaded из F3a handle smooth resume).

---

## Stop here

Команда `/speckit.tasks` останавливается после генерации tasks.md.

**Next steps**:

1. **`/speckit.analyze`** — cross-artifact consistency check (Constitution Principle VI gate, step 1 of 2).
2. **`/speckit.review` × 2** — independent cross-AI review from Codex / Antigravity / Gemini / Copilot (Principle VI gate, step 2 of 2). Each writes verdict to `specs/004-soc-storyline-port/reviews/<provider>.md`.
3. **`/speckit.implement`** — execute tasks.md (blocked until step 1 PASS + step 2 ≥2 PASS reviewers).
4. **`/speckit.retrospective`** (after implementation) — lessons learned, candidates for constitution updates.

> "План есть — пол-дела. Главное — руки из плеч и почаще делать бэкапы." — Valera
