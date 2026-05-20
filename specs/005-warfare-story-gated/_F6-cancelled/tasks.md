---
description: "Task list for F6 v2 (Бес — трейдер на Свалке + Anthology guides integration) — CANCELLED 2026-05-20"
---

# Tasks: F6 v2 — Бес (Свалка) + Anthology guides integration

> # ❌ ALL TASKS CANCELLED — F6 KILLED 2026-05-20
>
> **Reason**: Anthology 2.0 уже содержит "Бес" полноценно under internal name `gar_hellcar` (25 файлов, full character_desc + 45-phrase dialog + quest + squad + smart_terrain + voice + map markers). F6 spec premise "Бес отсутствует в Anthology" was empirically FALSE — quick-scan grep'ал only internal name `gar_bes`, not display-name "Бес" в cp1251 localization files.
>
> **See**: [spec.md §0.5 KILL RATIONALE](./spec.md#05-kill-rationale-2026-05-20) для full evidence + retrospective candidate.
>
> **DO NOT execute any task below.** All checkboxes [ ] remain unchecked → ⛔ blocked permanently by feature cancellation. Implementation never happens.

**Input**: Design documents from `/specs/005-guides-fast-travel/`
**Prerequisites**: spec.md, plan.md, research.md, data-model.md, contracts/* (4 files), quickstart.md (all present)
**Stage tags**: `spec/005-guides-fast-travel/v1` → `clarify/005-guides-fast-travel/v1` → `plan/005-guides-fast-travel/v1` → `tasks/005-guides-fast-travel/v1` → `killed/005-guides-fast-travel/v1` (этот doc)

**Tests**: STALKER-mod (X-Ray Lua) не имеет unit-test infrastructure. Тестирование = manual playtest (`[E2E]` tasks), записанный в [quickstart.md](./quickstart.md).

**Organization**: фазы по US-priority (P1 → P2), агенты подобраны под STALKER-мод (mirror F4 pattern):

- `[BE]` (backend-specialist) — Lua-логика (`*.script`), defensive pcall-wrapping, DEV_MODE-gated logging
- `[GAME]` (game-developer) — XML/LTX configs (character_desc, dialogs, task manifest, DLTX patches, story_ids), quick-scans Anthology baseline
- `[E2E]` (test-engineer) — manual playtest сценарии (US-1/US-2 acceptance, Anthology integration, регрессия)
- `[SETUP]` — pre-flight + scaffolding + DEV-флаги
- `[PERF]` (performance-optimizer) — FPS verification
- `[DOC]` — quick-scan fill-in + retrospective candidate

**Not used in F6**: `[DB]` (нет pstor — engine-managed info_portions), `[FE]`/`[UIUX]` (не UI-фича), `[OPS]` (нет CI/CD), `[SEC]`/`[PENTEST]` (нет security scope), `[REFACTOR]`/`[DEBUG]` (greenfield NPC, не legacy code).

## Format: `[ID] [AGENT] [Story?] Description`

## Path Conventions

- **STALKER mod overlay**: `mods-source/Z_SoC_1.2_Dev/gamedata/` — единственная зона записи (constitution мода §8 п.1, FR-090).
- F6 файлы: 1 Lua script + 5 LTX + 3 XML + 1 DLTX-edit + 1 system register = **9 new files, 2 edits**.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Pre-flight checks, scaffolding пустых заготовок, DEV-флаги. Никаких новых scripts/LTX в Phase 1 — только prep.

- [ ] T001 [SETUP] Pre-flight check per [quickstart.md §0](./quickstart.md): верифицировать F0+F1+F2+F3a+F4 baseline files exist в `mods-source/Z_SoC_1.2_Dev/gamedata/` (валера_config.script, valera_protector.script, valera_hud_config.script, shustriy.script, soc_compat.script, valera_endings.script, mod_system_storyids.ltx); MO2 junction живой к `[ANT]` instance; abort с явным сообщением если F0..F4 не мёрджнуты в `main` (A-1 dependency check)
- [ ] T002 [SETUP] Create directory tree (only if missing) `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/garbage/`, `gamedata/configs/gameplay/`, `gamedata/configs/misc/`, `gamedata/configs/text/rus/`, `gamedata/configs/creatures/`; verify `gamedata/scripts/` уже существует (F0/F4 baseline)
- [ ] T003 [SETUP] Add DEV-flag `DEV_F6_VERBOSE = false` to `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_config.script` (mirrors F4 `DEV_F4_VERBOSE` pattern — per-frame log throttle для F6 quest verbose mode); не трогать существующие F0/F1/F2/F3a/F4 флаги

**Checkpoint Phase 1**: scaffolding ready, `DEV_F6_VERBOSE` доступен. Phase 2 unlocked.

---

## Phase 2: Foundational (Quick-scan)

**Purpose**: Закрыть architectural unknowns (QS-1..QS-5 из [research.md §R-12](./research.md)) через grep на реальных Anthology файлах. Без quick-scan implementation проходит на defaults — стабильно, но less optimal.

**⚠️ CRITICAL**: Phase 3+ блокирован до Checkpoint Phase 2 (sync barrier).

- [ ] T004 [GAME] Quick-scan QS-1 per [research.md §R-1](./research.md): grep `community.*stalker_marginal` в `[ANT]/gamedata/configs/creatures/communities.ltx` (и related files); подтвердить existence ИЛИ fallback на `stalker` community; зафиксировать результат в [quickstart.md §8](./quickstart.md) QS-1 fill-in template — этот результат влияет на T010 `<community>` value
- [ ] T005 [GAME] Quick-scan QS-2 per [research.md §R-2](./research.md) + [contracts/gar_bes_npc.contract.md §3](./contracts/gar_bes_npc.contract.md): через grep `smart_terrain\|way_*\|path_walk` в `[ANT]/gamedata/configs/scripts/garbage/*.ltx` + `[ANT]/gamedata/configs/levels.ltx` найти Свалка smart_terrain network; (а) определить neutral safe-spot coords (gvid + lvid + position vector) на южном/центральном крае away от bandit smart_terrains; (б) ВЫБРАТЬ smart_terrain integration approach per contract §3 — Option A (reuse existing neutral slot если найден), Option B (создать new smart_terrain `gar_neutral_trader` — default), Option C (direct spawn без smart_terrain); document final coords + chosen option для использования в T011 `gar_bes.ltx`; записать findings в [quickstart.md §8](./quickstart.md) QS-2 fill-in
- [ ] T006 [GAME] Quick-scan QS-3 + QS-4 per [research.md §R-3, §R-4](./research.md): (а) grep `^\[af_blood\]\|af_blood\s*=` в `[ANT]/gamedata/configs/misc/items/af/*.ltx` + spawn_sections — verify `af_blood` artifact exists в Anomaly base и spawn-able на ТЧ-локациях; (б) **GLM-F4 spawn frequency check**: grep `af_blood` в `[ANT]/gamedata/configs/misc/items/items_settings.ltx` + level-specific `spawn_sections_*.ltx` (Cordon/Garbage) — verify `probability` / `count` достаточны для ≥3 spawns per playthrough на ранних locations; если spawn rate низкий — document fallback artifact priority list в [quickstart.md §8](./quickstart.md) QS-3 fill-in (priority: `af_blood` → `af_stone_blood` → `af_thorn` → `af_medusa` — все common на ТЧ-картах); (в) verify 10 trade items (ammo_5.45x39_fmj, ammo_9x18_fmj, ammo_12x70_buck, medkit, bandage, af_thorn, device_torch, vodka, bread) existence в `[ANT]/gamedata/configs/misc/items/`; если `af_blood` или ammo секции имеют другие names в Anomaly — записать substitutions в [quickstart.md §8](./quickstart.md) QS-3/QS-4 fill-in; substitutions влияют на T013 dialog inventory + T016 `gar_bes_quest.script` `QUEST_REQUIRED_ITEM` constant + T026 trade inventory
- [ ] T007 [GAME] Quick-scan QS-5 per [research.md §R-10](./research.md): inspect current `mods-source/Z_SoC_1.2_Dev/gamedata/configs/system.ltx` state — определить pattern dialog registration предыдущих features (F2 Шустрый, F4 dialogs): direct edit ИЛИ DLTX `mod_system_dialogs.ltx`; document chosen pattern в [quickstart.md §8](./quickstart.md) QS-5 fill-in; результат влияет на T015 registration approach
- [ ] T008 [DOC] Sign-off Phase 2 — verify all 5 QS results filled in [quickstart.md §8](./quickstart.md); если default decisions из research.md confirmed — задокументировать "all defaults working"; если deviations — document corrections + impact на downstream tasks (T010, T011, T013, T015, T016); commit findings перед Phase 3 unlock

**Checkpoint Phase 2**: quick-scan findings собраны, defaults подтверждены или скорректированы. Phase 3+ unlocked.

---

## Phase 3: User Story 1 — Бес creation + trade + quest (Priority: P1) 🎯 MVP

**Goal**: Создать gar_bes NPC на Свалке (neutral safe-spot), включающий trade inventory (≥8 items), one-shot fetch quest (3× af_blood → 4500 RU), F1 invulnerable pattern до завершения quest, integration в Anthology smart_terrain system (FR-001..006, FR-020..021, FR-030..032, SC-001..005).

**Independent Test**: см. [quickstart.md §1](./quickstart.md) — новая игра → Свалка → найти Беса → trade + quest + invulnerable check (≤1h).

### Implementation for User Story 1

- [ ] T009 [GAME] [US1] Edit `mods-source/Z_SoC_1.2_Dev/gamedata/configs/mod_system_storyids.ltx` per [contracts/gar_bes_invulnerable.contract.md §2](./contracts/gar_bes_invulnerable.contract.md): добавить новую Section E ("F6 NPCs") после Section D Reserved с entry `gar_bes = 200510` (numeric ID в reserved F6 range 200500-200600, collision-free с F1/F2/F4 строковыми + F4 200000-200499 numeric); **post-edit verification** (FR-032): grep `^gar_bes\b\|=\s*200510\b` в `mod_system_storyids.ltx` — verify exactly 1 entry и нет дублей с F4 range
- [ ] T010 [GAME] [US1] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/creatures/mod_character_desc_garbage.xml` per [contracts/gar_bes_npc.contract.md §1](./contracts/gar_bes_npc.contract.md): `<character id="gar_bes">` с `<class>gar_bes</class>`, `<community>` (значение из QS-1 — `stalker_marginal` или fallback `stalker`), `<name>gar_bes_name</name>`, `<bio>gar_bes_bio</bio>`, `<actor_dialog>gar_bes_main</actor_dialog>`, `<money min="5000" max="8000" infinitive="0"/>` (GLM-F2 + Gemini-PR9-#1: min ≥ QUEST_REWARD_RU 4500 — guarantees full payment via `dialogs.relocate_money_to_actor(npc, actor, 4500)` без partial-pay risk; finite wallet preserves trade economy — rejected `infinitive=1` alternative), `<visual>actors\stalker_neutral\stalker_neutral_1</visual>` (stock Anomaly model), `<supplies>` с базовым ПМ + патроны 9×18 + водка (lore-fit для мелкого торговца); INV-NPC1..NPC5 invariants enforced
- [ ] T011 [GAME] [US1] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/garbage/gar_bes.ltx` per [contracts/gar_bes_npc.contract.md §2](./contracts/gar_bes_npc.contract.md): `[logic@gar_bes]` с `active = walker@gar_bes`; `[walker@gar_bes]` с `path_walk = gar_bes_walk` (waypoint coords из QS-2 T005), `combat_ignore_cond = always`, `gather_items_enabled = false`; `[meet@gar_bes]` с `meet_dialog = gar_bes_main`, `trade_enable = true`, `trade = scripts\garbage\trade_garbage_bes.ltx` (Gemini-PR9-#2: full path from configs/ root, backslash X-Ray convention; references T026 file at gamedata/configs/scripts/garbage/), `abuse = false`; smart_terrain binding per QS-2 finding (existing slot reuse / standalone spawn); INV-LTX1..LTX5 invariants
- [ ] T012 [GAME] [US1] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/garbage/mod_gar_bes.ltx` per [contracts/gar_bes_invulnerable.contract.md §1](./contracts/gar_bes_invulnerable.contract.md): F1 DLTX pattern `![logic@gar_bes]` с `invulnerable = {+bes_quest_done} false, true` (OR-семантика: invulnerable true пока info_portion `bes_quest_done` НЕ выдан; false после); load order через `Z_*` префикс гарантирует final override (INV-I1..I5)
- [ ] T013 [GAME] [US1] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/gameplay/dialogs_garbage_bes.xml` per [contracts/gar_bes_dialog.contract.md §1](./contracts/gar_bes_dialog.contract.md): `<dialog id="gar_bes_main">` с 3+ branches — phrase 0 (greeting + next 10/20/100), phrase 10 (trade — action `dialogs.break_dialog` ONLY per Gemini-PR9-#3; Trade UI opens via engine Trade button when `[meet@gar_bes].trade_enable=true` — НЕ `dialogs.relocate_money` action which is money-transfer helper not trade-opener), phrase 20-24 (quest preconditioned branches: 21 give / 22 complete / 23 partial / 24 already_done; preconditions reference `gar_bes_quest.can_*`, actions reference `gar_bes_quest.action_*` — defined в T016), phrase 100 (farewell); **Gemini-F6 UX fix**: quest response phrases (211, 221, 23, 24) MUST `<next>0</next>` (back to greeting) — НЕ `<next>100</next>` (farewell) — позволяет player continue trade без re-open dialog; INV-D1..D6 invariants (mutually exclusive quest branches, trade always available, post-quest UX flow)
- [ ] T014 [GAME] [US1] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/text/rus/st_dialogs_garbage_bes.xml` per [contracts/gar_bes_dialog.contract.md §2](./contracts/gar_bes_dialog.contract.md): `<string_table>` с 10 string ids (gar_bes_greet_0, gar_bes_trade_open, gar_bes_quest_what, gar_bes_quest_give, gar_bes_quest_given_ack, gar_bes_quest_complete, gar_bes_quest_done_ack, gar_bes_quest_partial, gar_bes_quest_already_done, gar_bes_farewell) + 3 character/task strings (gar_bes_name="Бес", gar_bes_bio, gar_bes_quest_title="Кровь Камня для Беса", gar_bes_quest_descr); русские phrases в "блатной" ТЧ-style (см. ТЧ-vocabulary в contract: "лошарик", "прибарахлиться", "пошарь", "мусли", "слышь", "тыща", "гадалка", "базар", "катись"); INV-P1..P3 invariants
- [ ] T015 [GAME] [US1] Register dialog file per QS-5 pattern (T007 result): если DLTX — создать `mods-source/Z_SoC_1.2_Dev/gamedata/configs/mod_system_dialogs.ltx` с `![dialogs]` + `files = ..., dialogs_garbage_bes`; если direct edit (F2 pattern) — edit `mods-source/Z_SoC_1.2_Dev/gamedata/configs/system.ltx` `[dialogs]` `files` line; verify dialog файл загружается engine без errors (lazy check — manual smoke до full E2E)
- [ ] T016 [BE] [US1] Create `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/gar_bes_quest.script` per [contracts/gar_bes_quest.contract.md §1](./contracts/gar_bes_quest.contract.md) (~110 LOC post-safety fixes): module constants (QUEST_REQUIRED_ITEM="af_blood" или substitution из QS-3, QUEST_REQUIRED_COUNT=3, QUEST_REWARD_RU=4500, INFO_QUEST_GIVEN="bes_quest_given", INFO_QUEST_DONE="bes_quest_done", TASK_ID="tm_gar_bes_blood"); **module-top helper** `is_artifact_equipped(item)` (Gemini-F2: belt check via `item:is_on_belt()` с defensive pcall fallback — Lua `local function` scope requires declaration BEFORE consumers); precondition functions `can_give_quest`, `can_complete_quest` (counts **unequipped** только — mirrors action removal logic), `can_show_partial`, `is_quest_done` (typed bool returns, defensive `db.actor` nil-check); action functions: **`action_give_quest` task-first ordering** (Gemini-F1: fetch task via `task_manager.get_task_manager():get_task(TASK_ID)` BEFORE `give_info_portion` — abort if task=nil to prevent soft-lock); **`action_complete_quest` 5-phase atomic** (Phase 1 collect non-equipped IDs to `to_remove` table — GLM-F1 no iteration-during-modification; Phase 2 release after iteration; Phase 3 `dialogs.relocate_money_to_actor(npc, db.actor, REWARD)` for UI toast (Gemini-F4 + Gemini-PR9-#1 — canonical Anomaly API name, explicit "NPC pays actor" direction); Phase 4 `give_info_portion(DONE)`; Phase 5 `news_manager.send_task(complete)`); все actions pcall-wrapped per soc_compat pattern; DEV_MODE-gated error logging; atomic operations per INV-Q5..Q10; DEV-команда `force_complete_quest()` gated by `valera_config.DEV_MODE` (FR-093) — uses `give_money` + `news_manager.relocate_money` fallback (no npc context); `on_game_start()` **gated on `DEV_F6_VERBOSE` (not DEV_MODE)** — Gemini-F3 eliminates dead-code flag T003
- [ ] T017 [GAME] [US1] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/tm_gar_bes_quest.ltx` per [contracts/gar_bes_quest.contract.md §2](./contracts/gar_bes_quest.contract.md): `[tm_gar_bes_blood]` task manifest с `title = gar_bes_quest_title`, `descr = gar_bes_quest_descr`, `target = tm_gar_bes_blood_target`, `storyline = false` (side-quest), `condlist_0 = {+bes_quest_done} complete %=disable_info(bes_quest_given)%`, `condlist_1 = {+bes_quest_given} active`, `reward_money = 0` (reward в Lua action atomic); `[tm_gar_bes_blood_target]` с `type = stalker`, `story_id = gar_bes` (refers 200510 из T009); INV-T1..T4 invariants
- [ ] T026 [GAME] [US1] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/garbage/trade_garbage_bes.ltx` per [data-model.md §Bes Trade Inventory](./data-model.md) + [research.md §R-4](./research.md): `[trader]` секция с item filters для 10 items (ammo_5.45x39_fmj × 60 @ 25 RU, ammo_9x18_fmj × 50 @ 15 RU, ammo_12x70_buck × 20 @ 80 RU, medkit × 5 @ 1500 RU, bandage × 10 @ 200 RU, af_blood × 1 @ 5000 RU, af_thorn × 1 @ 4500 RU, device_torch × 1 @ 800 RU, vodka × 3 @ 100 RU, bread × 5 @ 30 RU); `[trader_buy]`/`[trader_sell]` price multipliers (buy=0.5, sell=1.0 — стандартные Anomaly trader values); **GLM-F6 restock note**: restock timing defaults to Anomaly engine standard (~2 game-days per data-model I-T3, restockable items в Trade Inventory table) — НЕ требует explicit `supply_refresh` section если inheriting from `[trader]` base config; document deviation only if non-default needed; item names из QS-3/QS-4 substitutions если QS findings потребовали. Mirror Anomaly Sidorovich pattern (`[ANT]/gamedata/configs/scripts/escape/trade_sidorovich.ltx` reference)
- [ ] T018 [E2E] [US1] US-1 manual playtest per [quickstart.md §1](./quickstart.md) (≤1h, новая игра): Сценарий A — find Бес на Свалке (SC-001 — `xr_logic.story_obj_by_id(200510)` returns gar_bes); Сценарий B — trade branch ≥8 items + обмен работает (SC-002); Сценарий C — quest give: `bes_quest_given` issued + task active в PDA (SC-003); Сценарий D — quest complete happy path: 3× af_blood taken + 4500 RU paid + `bes_quest_done` issued (SC-004); Сценарий E — partial quest (1-2 артефакта → branch 23, no take, no pay); Сценарий F — invulnerable check (EC-1 — Бес жив pre-quest-done; EC-2 — mortal post-quest-done); verify SC-005 (0 lua errors за 30 мин); зафиксировать sign-off в [quickstart.md §7](./quickstart.md)

**Checkpoint US-1**: 🎯 MVP integration test passed. Если SC-001..SC-005 + EC-1/EC-2/EC-5 верифицированы → F6 v2 §10 release checklist (Бес part) closed.

---

## Phase 4: User Story 2 — Лор-обёртка диалогов Беса (Priority: P2)

**Goal**: ≥80% Бес phrases в аутентичном "блатной" ТЧ-style; phrases не дублируют F4 NPC phrases (FR-050..052, SC-010..011).

**Independent Test**: см. [quickstart.md §2](./quickstart.md) — текстовая ревизия + cross-check с F4 phrases.

### Implementation for User Story 2

- [ ] T019 [GAME] [US2] Audit phrase style в `mods-source/Z_SoC_1.2_Dev/gamedata/configs/text/rus/st_dialogs_garbage_bes.xml` per [contracts/gar_bes_dialog.contract.md §2 audit checklist](./contracts/gar_bes_dialog.contract.md): проверить наличие "блатной" vocabulary markers в каждой из 10 phrases (минимум 1 marker per phrase из: "лошарик", "прибарахлиться", "потрепаться", "пошарь", "мусли", "нянька", "слышь", "Большая Земля", "тыща", "гадалка", "базар", "катись", "молоток" и др.); если <80% (8/10) phrases имеют markers — переписать deficient phrases inline; verify INV-P1 satisfied (≥80% коэффициент)
- [ ] T020 [GAME] [US2] Cross-check F6 phrases vs F4 NPC phrases в `mods-source/Z_SoC_1.2_Dev/gamedata/configs/text/rus/st_*.xml` (Сидорович/Барин/Сахаров/Доктор/Стрелок files если существуют) + Anthology base `[ANT]/gamedata/configs/text/rus/`: verbatim string compare через grep — verify нет verbatim duplicates; если найдены — переписать deficient F6 phrases inline; verify INV-P2 satisfied
- [ ] T021 [E2E] [US2] US-2 manual playtest per [quickstart.md §2](./quickstart.md): открыть Бес dialog → пройти все 4+ branches (greeting, trade open, quest give/complete/partial/already_done, farewell) → verify "блатной" feel субъективно (SC-010 ≥80% phrases в style); cross-reference SC-011 audit log (T020 result); зафиксировать sign-off в [quickstart.md §7](./quickstart.md)

**Checkpoint US-2**: лор-polish acceptance passed. F6 v2 §10 release checklist (лор part) closed.

---

## Phase 5: Polish & Cross-Cutting Concerns

**Purpose**: Anthology integration verify (FR-040..042, SC-020..021), cross-section regression (SC-091), FPS (SC-092), retrospective + roadmap update.

**⚠️ Sync barrier**: ждёт окончания US-1 (T018) + US-2 (T021) перед запуском.

- [ ] T022 [E2E] Anthology integration verify per [quickstart.md §3](./quickstart.md): Сценарий A (SC-020) — новая игра → Кордон → найти default Anthology stalker guide → travel branch → travel Cordon→Garbage за 1000 RU → `actor:money()` decrease verify → Бес findable post-travel (US-1 SC-001 repeat); Сценарий B (SC-021) — same guide → travel dialog list → verify Pripyat/Radar/X18/X16/X10/brainlab/warlab/bunker/ЧАЭС/Саркофаг/Генераторы НЕ присутствуют (Anthology native blockers через `tbl_ignore_Locations`); F6 НЕ модифицирует Anthology `tasks_guide.script` (FR-041 verify через diff `[ANT]` vs `Z_SoC_1.2_Dev`)
- [ ] T023 [E2E] Cross-section regression check per [quickstart.md §4](./quickstart.md) (SC-091): smoke-verify F0..F4 acceptance criteria продолжают passing с активным F6 — F0 (valera_config + cleanup files); F1 (4 NPC invulnerable: Толик/Фанат/Лис/Шустрый — try kill verify alive); F2 (Шустрый delivery + миграция freedom + unique weapon — smoke check); F3a (4-bar HUD на 1920×1080, hybrid animation, no flash on load — visual check); F4 (critical path smoke: Сидорович→первая Свалка travel through native guide — без full 12h playthrough); 0 regressions от F6
- [ ] T024 [PERF] FPS measurement per [quickstart.md §5](./quickstart.md) (SC-092 / FR-094): enable FPS overlay (MSI Afterburner или engine debug); measure 1-min average FPS в 2 точках — у Сидоровича на Кордоне + у Беса на Свалке; verify FPS ≥30 на минимальных настройках в обеих точках; document результаты — F6 overhead expected <0.1% per [research.md §R-11](./research.md)
- [ ] T024b [E2E] 2h burn-in playtest per SC-090: continuous gameplay с активным F6 ≥2 часа реального времени (комбинация free-roam на Свалке + Кордоне + travel через Anthology guides + Бес trade/quest interactions); verify 0 crashes / 0 soft-locks от F6 functionality за 2h window; log scrutiny на lua errors / engine warnings related к gar_bes / soc_compat (F4 extension); зафиксировать sign-off в [quickstart.md §7 SC-090](./quickstart.md)
- [ ] T025 [DOC] Update `docs/roadmap.md` Phase 5 entry — отметить F6 v2 completion, scope reduction note (Anthology native guide system finding); fill in `specs/005-guides-fast-travel/quickstart.md §8` final QS results; prepare retrospective candidate notes (decisions taken vs planned, lessons learned, Anthology baseline discovery process) для `/speckit.retrospective` invocation после merge

---

## Dependency Graph

### Legend

- `→` means "unlocks" (left must complete before right can start)
- `+` means "all of these" (join point — ALL listed tasks must complete)
- `,` means "fan-out" (one unlocks many)
- Tasks not listed here have no dependencies and can start immediately within their phase

### Dependencies

```
# Phase 1 — Setup fan-out
T001 → T002, T003

# Phase 2 — Quick-scans need scaffolding (T002) AND DEV-flag (T003)
T002 + T003 → T004
T002 + T003 → T005
T002 + T003 → T006
T002 + T003 → T007

# Phase 2 sign-off (sync barrier for Phase 3)
T004 + T005 + T006 + T007 → T008

# Phase 3 — QS item findings feed into trade file
T006 → T026

# Phase 3 — US-1 unblock from Phase 2 sync barrier
T008 → T009, T010, T011, T013, T014, T016, T026

# Phase 3 — Internal US-1 dependencies
T009 → T017
T011 → T012
T013 → T015

# US-1 E2E convergence (all implementation must finish)
T010 + T011 + T012 + T013 + T014 + T015 + T016 + T017 + T026 → T018

# Phase 4 — US-2 needs Russian phrases file (T014)
T014 → T019, T020
T019 + T020 → T021

# Phase 5 — Polish needs US-1 done
T018 → T022, T023, T024, T024b

# Final docs/retrospective — needs all polish + US-2 done
T021 + T022 + T023 + T024 + T024b → T025
```

### Self-Validation Checklist

- [x] Every task ID in Dependencies exists in the task list (T001..T026 + T024b) ✓
- [x] No circular dependencies (A→B→A) ✓
- [x] No orphan task IDs referenced that don't exist ✓
- [x] Fan-in uses `+` only, fan-out uses `,` only ✓
- [x] No chained arrows on a single line ✓

---

## Dependency Visualization

```mermaid
graph LR
    T001 --> T002
    T001 --> T003
    T002 & T003 --> T004
    T002 & T003 --> T005
    T002 & T003 --> T006
    T002 & T003 --> T007
    T004 & T005 & T006 & T007 --> T008
    T008 --> T009
    T008 --> T010
    T008 --> T011
    T008 --> T013
    T008 --> T014
    T008 --> T016
    T008 --> T026
    T006 --> T026
    T009 --> T017
    T011 --> T012
    T013 --> T015
    T010 & T011 & T012 & T013 & T014 & T015 & T016 & T017 & T026 --> T018
    T014 --> T019
    T014 --> T020
    T019 & T020 --> T021
    T018 --> T022
    T018 --> T023
    T018 --> T024
    T018 --> T024b
    T021 & T022 & T023 & T024 & T024b --> T025
```

---

## Parallel Lanes

| Lane | Agent Flow | Tasks | Blocked By |
|------|-----------|-------|------------|
| 1 | [SETUP] | T001 → T002, T003 | — |
| 2 | [GAME] quick-scans | T004, T005, T006, T007 (parallel) | T002 + T003 |
| 3 | [DOC] Phase 2 sign-off | T008 | T004 + T005 + T006 + T007 |
| 4 | [GAME] US-1 configs | T009 → T017; T010; T011 → T012; T013 → T015; T014; T026 | T008 (Phase 2 barrier) + internal deps (T006→T026) |
| 5 | [BE] US-1 quest script | T016 | T008 |
| 6 | [E2E] US-1 playtest | T018 | T010 + T011 + T012 + T013 + T014 + T015 + T016 + T017 |
| 7 | [GAME] US-2 audit | T019, T020 (parallel) | T014 |
| 8 | [E2E] US-2 playtest | T021 | T019 + T020 |
| 9 | [E2E] Anthology + regression | T022, T023 (parallel) | T018 |
| 10 | [PERF] FPS | T024 | T018 |
| 11 | [DOC] retrospective | T025 | T021 + T022 + T023 + T024 |

---

## Agent Summary

| Agent | Task Count | Can Start After |
|-------|-----------|-----------------|
| [SETUP] | 3 | immediately (T001) |
| [GAME] | 14 | T002 + T003 (Phase 2 onward) |
| [BE] | 1 | T008 (Phase 2 barrier) |
| [E2E] | 5 | T010..T017 (T018); T019 + T020 (T021); T018 (T022/T023/T024b) |
| [PERF] | 1 | T018 |
| [DOC] | 2 | T004 + T005 + T006 + T007 (T008); T021 + T022 + T023 + T024 (T025) |

**Critical Path** (longest dependency chain): `T001 → T002 → T005 → T008 → T011 → T012 → T018 → T022 → T025` (9 nodes, 8 edges). Equivalent paths through T013→T015 or T009→T017 same length.

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1 (Setup) — T001..T003
2. Complete Phase 2 (Quick-scan) — T004..T008 (sync barrier)
3. Complete Phase 3 (US-1) — T009..T018
4. **STOP and VALIDATE**: SC-001..SC-005 + EC-1/EC-2/EC-5 passing → MVP ready, Бес-trader доступен
5. Deploy/demo если ready

### Incremental Delivery

1. Setup + Foundational → Foundation ready (T001..T008)
2. US-1 → Test independently → MVP (T009..T018) — Бес creation + trade + quest + invulnerable
3. US-2 → Test independently (T019..T021) — лор-polish
4. Polish (T022..T025) — Anthology integration verify, regression, FPS, docs

### Parallel Agent Strategy (Claude Code)

1. Orchestrator completes Phase 1 (T001..T003) directly — Setup sequential.
2. Phase 2 fork: parallel lane T004/T005/T006/T007 ([GAME] agent on все 4 QS scans), converge на T008 ([DOC]).
3. Phase 3 fork (after T008 barrier):
   - Lane 4 [GAME] — config files (T009..T015, T017) with internal chains
   - Lane 5 [BE] — gar_bes_quest.script (T016)
4. T018 [E2E] sync — все impl converge.
5. Phase 4 parallel — [GAME] T019/T020 на phrases polishing (после T014).
6. Phase 5 polish parallel — [E2E] Anthology + regression (T022, T023), [PERF] FPS (T024) — все после T018.
7. T025 [DOC] финальная convergence.

### Multi-Session Strategy (Gemini / Copilot)

1. Phase 1 + Phase 2 sequential — pre-implement gating.
2. Use Agent Summary для role context switching:
   - [GAME] session — config files (XML/LTX/DLTX patches)
   - [BE] session — gar_bes_quest.script Lua
3. T018 manual playtest — tester role, ≤1h budget.
4. Phase 4/5 — separate sessions per agent если параллельность не нужна.

---

## Notes

- `[AGENT]` tag — domain responsibility. [GAME] handles XML/LTX/DLTX; [BE] handles Lua scripts; [E2E] handles manual playtest; [PERF] handles FPS.
- F6 — **side-feature** (S/M, 1-3 dev-days). Scope reduced после Anthology native guide finding (см. [spec.md §0 Background](./spec.md)).
- F6 НЕ модифицирует Anthology `tasks_guide.script` (FR-041, constitution мода §8 п.1) — все edits только в `mods-source/Z_SoC_1.2_Dev/`.
- Quick-scan фаза (T004..T008) **обязательна** — defaults working, но Anthology specifics могут потребовать substitutions (af_blood section name, smart_terrain slot availability, dialog registration mechanism).
- Manual playtest (T018, T021, T022, T023) — основной форма верификации. Lua unit tests не applicable в X-Ray.
- Phase 5 sync barrier — все polish tasks ждут US-1 (T018) или US-2 (T021) prior.
- Commit после каждого task (per /speckit.implement workflow) или after logical group.
- Stop at Checkpoint US-1 для MVP demo (Бес функционален без US-2 лор-polish).
- Avoid: editing Anthology base files (`[ANT]/`), bypass Constitution Principle VI gate, mock states вместо engine info_portions.

---

## Stage tag

После завершения `tasks.md` создаётся snapshot tag:

```powershell
.specify\scripts\powershell\snapshot-stage.ps1 -Stage tasks -Slug 005-guides-fast-travel
```

Ожидаемый tag: `tasks/005-guides-fast-travel/v1` — это anchor для `/speckit.retrospective` post-implement.
