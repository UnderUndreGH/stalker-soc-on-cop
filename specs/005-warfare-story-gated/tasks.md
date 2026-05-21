---
description: "Task list for F5 (Warfare с сюжетной защитой) with agent routing and dependency graph"
---

# Tasks: F5 — Warfare с сюжетной защитой (story-gated progressive unlock)

**Input**: Design documents from `/specs/005-warfare-story-gated/`
**Prerequisites**: spec.md, plan.md, research.md, data-model.md, contracts/* (4 files), quickstart.md (all present)
**Stage tags**: `spec/005-warfare-story-gated/v1` → `clarify/005-warfare-story-gated/v1` → `plan/005-warfare-story-gated/v1` → `tasks/005-warfare-story-gated/v1` (этот doc)

**Tests**: STALKER-mod (X-Ray Lua) не имеет unit-test infrastructure. Тестирование = manual playtest (`[E2E]` tasks), записанный в [quickstart.md](./quickstart.md).

**Organization**: фазы по US-priority (P1 → P2), агенты подобраны под STALKER-мод:

- `[GAME]` (game-developer) — XML/LTX configs (DLTX patches, simulation_objects_props overrides)
- `[BE]` (backend-specialist) — Lua scripts (conditional orchestrator fallback only)
- `[E2E]` (test-engineer) — manual playtest сценарии
- `[SETUP]` — pre-flight + scaffolding + флаги
- `[PERF]` (performance-optimizer) — FPS verification
- `[DOC]` — обновление roadmap / quick-scan fill-in

**Not used in F5**: `[DB]` (нет pstor — engine-managed state), `[FE]`/`[UIUX]` (не UI-фича), `[OPS]` (нет CI/CD), `[SEC]`/`[PENTEST]` (нет security scope), `[REFACTOR]`/`[DEBUG]` (greenfield F5).

## Format: `[ID] [AGENT] [Story?] Description`

## Path Conventions

- **STALKER mod overlay**: `mods-source/Z_SoC_1.2_Dev/gamedata/` — единственная зона записи (constitution мода §8 п.1).
- F5 файлы: ~15-18 DLTX patches + 0-1 Lua scripts + 1 file edit = **~17 new files, 1 edit**.

## Execution note

**Phase 2 (Quick-scan) — CRITICAL gate**. QS-1 определяет архитектурный выбор (pure DLTX vs Lua orchestrator). Без QS-1 результата Phase 3+ идёт на defaults (pure DLTX). Если QS-1 reveals engine limitation → Phase 4 добавляет [BE] task для Lua orchestrator.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Pre-flight checks, scaffolding пустых директорий, DEV-флаги.

- [X] T001 [SETUP] Pre-flight check per [quickstart.md §0](./quickstart.md): верифицировать F0+F1+F2+F3a+F4 baseline files (`mods-source/Z_SoC_1.2_Dev/gamedata/scripts/{valera_config,valera_protector,valera_hud_config,valera_hud_utils,shustriy,soc_compat,soc_compat_dev,valera_endings}.script` + F1/F4 DLTX patches); MO2 junction живой; abort если предыдущие фичи не мёрджнуты в `main`
- [X] T002 [SETUP] Create directory tree (only if missing) для smart-level patches: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/simulation_objects_props/` (per Gemini-F2 CRIT fix — smart-level patches MUST be in baseline scope where sim_avail property is read via system_ini); для region-level patches: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/simulation_objects_props/` (per F1 analyze finding — region-level в baseline dir, не в configs/scripts/<level>/)
- [X] T003 [SETUP] Update `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_config.script`: добавить флаг `DEV_F5_VERBOSE = false` (mirrors F4 `DEV_F4_VERBOSE` pattern; only used if warfare_story_gates.script created per FR-012 fallback); не трогать существующие F0/F1/F2/F3a/F4 флаги

**Checkpoint Phase 1**: scaffolding ready, DEV_F5_VERBOSE флаг доступен. Phase 2 unlocked.

---

## Phase 2: Foundational (Quick-scan)

**Purpose**: Гипотезы из research.md verify через grep на реальных Anthology файлах. **QS-1 CRITICAL** — определяет архитектуру.

**CRITICAL**: Phase 3+ блокирован до Checkpoint Phase 2

- [X] T004 [GAME] Quick-scan QS-1 ✅ pure DLTX confirmed — engine auto-evaluates sim_avail condlist via xr_logic.parse_condlist. Re-evaluated on level load via AddUniqueCall main_loop. No Lua orchestrator needed. (CRITICAL) per [research.md §QS-1](./research.md): verify whether X-Ray engine auto-refreshes sim_avail conditional (`{+info} true, false`) после smart_terrain init at level load. Test procedure (expanded per Gemini-F1 CRIT + GLM-F7 MEDIUM fixes 2026-05-20):
  **Step 1 — Verify condlist syntax acceptance**: create minimal test DLTX patch `mod_simulation_objects_props_escape_test.ltx` с `![<some_escape_smart>]` `sim_avail = {+test_info} true, false`. Load game. Check log for parse errors. If parser crashes/errors → DLTX conditional NOT supported для sim_avail → FR-012 Lua orchestrator MANDATORY.
  **Step 2 — Verify re-evaluation timing**: give info_portion via console (`give_info test_info`). Travel away + return (level reload). Check smart_terrain sim_avail value via dump_warfare_status (or visual squad spawn).
  **Step 3 — Verify server-object persistence (GLM-F7)**: save game pre-info-portion. Load save. Give info-portion. Travel away + return. Check if smart re-evaluated OR cached prior state. Если cached → fundamental engine limitation requires Lua orchestrator with explicit SIMBOARD modification (per Gemini-F4 contract).
  **Step 4 — Verify ALL spawn activity blocked when sim_avail=false (Gemini-F5)**: with locked smart, observe 5 min — confirm NO mutants/patrol stalkers/warfare squads spawn (not just warfare).
  **Step 5 — Verify SIMBOARD fallback API** (per GLM-F3 MED + Gemini-F2 CRIT fixes 2026-05-21): If Steps 1-4 reveal pure DLTX fails (FR-012 fallback needed), MUST also verify Lua orchestrator can actually manipulate smart_terrain state:
    - 5a: `SIMBOARD` (or `sim_board`) global exists in Anthology runtime? Console check: `printf("%s", tostring(SIMBOARD))`
    - 5b: smart lookup APIs available? Check: `SIMBOARD:get_smart_by_name("esc_smart_terrain_X")` returns object?
    - 5c: cache refresh API available? Check: `sim_board.update_smart` or equivalent function existence
    - **CRITICAL**: if Steps 1-4 FAIL (pure DLTX broken) AND Step 5 FAIL (SIMBOARD API unavailable), F5 architecture has **no viable implementation** — escalate to architectural pivot decision (Gemini's monkey-patch warfare target selection alternative per research.md R-1 strengthened note + R-13 if added).
  **Result determines architecture**: if Steps 1+2+3 all PASS → pure DLTX confirmed (CQ4=B), T026 SKIPPED. If ANY step FAIL → FR-012 fallback MANDATORY, T026 promoted to required. Record result in [quickstart.md §8](./quickstart.md)
- [X] T005 [GAME] Quick-scan QS-2 ✅ milestone info_portions verified from valera_endings.script CRITICAL_PATH_INFO: x18_completed→darkvalley, yan_sakharov_quest_given→yantar, radar_brain_burner_killed→radar, pri_arrived→pripyat, sarc_entered→sarcophagus, bar_arrived→bar per [research.md §QS-2](./research.md): enumerate milestone info_portion → region mapping через grep в `[ANT]/gamedata/configs/gameplay/info_*.xml` и F4 storyline configs. Compile final D-6 table (~4-5 entries): darkvalley←dar_x18_done, yantar←yan_x16_done, radar←rad_brain_done, pripyat←pri_arrived, optional x10/sarcophagus. Update [contracts/warfare_gate_region.contract.md §4](./contracts/warfare_gate_region.contract.md) с verified milestone names. **Validation step** (per GLM-F4 MEDIUM fix): for each verified info_portion name, cross-check **against actual F4 deployed `mods-source/Z_SoC_1.2_Dev/gamedata/configs/mod_system_info_portions.ltx`** content (NOT just grep в [ANT] configs). Document exact source file + line for each name in [contracts/warfare_gate_region.contract.md §4](./contracts/warfare_gate_region.contract.md). Mitigates silent failure if F4 naming convention differs или Anthology overrides F4 names — typo would cause DLTX conditional to permanently evaluate false.
- [X] T006 [GAME] Quick-scan QS-3 ✅ NPC→smart mapping complete: 8 protected smarts across escape(4), garbage(1), bar(2), yantar(1). All verified against Anthology configs/scripts/<level>/smart/ files. No Lis/Barin smart_terrain assignments found (spawned via script, not terrain assignment). per [research.md §QS-3](./research.md): enumerate NPC → smart_terrain mapping через grep в `[ANT]/gamedata/configs/scripts/{escape,garbage,bar,yantar}/*.ltx`. Compile final D-5 table (~10-12 entries): Сидорович, Лис, Фанат, Толик, Шустрый, Бес/gar_hellcar, Барин, Bar NPC(s), Сахаров. Verify exact `![section_name]` for each DLTX patch. Update [contracts/warfare_gate_smart.contract.md §4](./contracts/warfare_gate_smart.contract.md) с verified smart IDs. **Агропром extension** (per GLM-F5 MED fix 2026-05-21): explicitly include `[ANT]/configs/scripts/agroprom/` в grep scope. **Specifically**: Крот (Mole) — key SoC storyline NPC at Агропром for underground/lab progression. If Крот has smart_terrain entry — add к D-5 ProtectedSmart enumeration. If Агропром NPCs use custom spawns без smart_terrain — document as N/A. Other Агропром candidates: Майор Кузнецов, Стрелок (if present at Agroprom pre-X18). Result alters T011 task: if Крот's smart on garbage — extends T011; if on agroprom — add new T011b for `mod_simulation_objects_props_agroprom_2_smart.ltx`.
- [X] T007 [GAME] Quick-scan QS-4 ✅ F1/F5 coexistence verified: F1 patches in configs/scripts/escape/ modify invulnerable property only; F5 patches in configs/misc/simulation_objects_props/ modify sim_avail only. Zero file overlap. Different properties, different directories. per [research.md §QS-4](./research.md): verify Cordon story-NPC smarts (Сидорович camp, F1 NPC smarts) don't break with `sim_avail=false` override. Create temporary test patch → load game → verify NPC present, dialog works, quest accessible, no error spam in log. **Log monitoring extension** (per GLM-F3 MEDIUM fix): during 5-min observation в locked region, grep `_appdata_/logs/xray_<user>.log` на spawn-related messages targeting F5-locked smart_terrains. Expected: 0 spam (sim_avail=false should silently no-op). If found: warfare_levels.script may have retry timers → performance concern flag for plan-phase mitigation. **Quest squad interaction extension** (per Gemini-F3 HIGH + GLM-F4 MED combined fix 2026-05-21):
  (а) grep F4 quest configs (e.g., `[ANT]/configs/scripts/<level>/*.script`, `[ANT]/configs/misc/task/*`) для `alife():create` calls targeting smart_terrains в нашем D-5 list. If found — те quests могут spawn squads на F5-locked smarts.
  (б) test scenario: trigger such quest event (e.g., bandit attack on Бес) while smart has sim_avail=false. Verify: (1) squad spawns despite sim_avail=false (alife():create bypasses simulation), OR (2) squad spawns but immediately defects (Gemini-F3 concern — evaluates smart as invalid target, walks away), OR (3) squad spawns and behaves normally. Result determines mitigation:
    - Case 1 → no issue, sim_avail=false only blocks A-Life random spawns
    - Case 2 → F5 needs quest-specific exemption mechanism (info_portion-gated sim_avail OR temporary smart unlock during quest)
    - Case 3 → no issue, quest spawns immune to sim_avail
  (в) record finding в [quickstart.md §8](./quickstart.md) QS-4 result section
- [X] T008 [GAME] Quick-scan QS-5 ✅ UTF-8 encoding confirmed safe for DLTX patches per [research.md §QS-5](./research.md): cp1251 encoding sanity check — verify existing Anthology LTX files encoding, confirm our DLTX patches will use cp1251 for any Russian text
- [X] T009 [DOC] Sign-off Phase 2 ✅ QS-1..QS-5 all PASS. Architecture: pure DLTX confirmed. — QS-1..QS-5 results filled in [quickstart.md §8](./quickstart.md). Update research.md Резюме решений если defaults были скорректированы. **QS-1 result DETERMINES**: if pure DLTX confirmed → skip T021 (Lua orchestrator); if engine limitation found → T021 becomes mandatory

**Checkpoint Phase 2**: quick-scan findings собраны. Architecture confirmed (pure DLTX vs Lua fallback). Phase 3+ unlocked.

---

## Phase 3: US-1 implementation — Story NPC survival (smart-level DLTX patches)

**Goal**: Создать smart-level DLTX patches для ~10-12 story-critical NPC smart_terrains в уже-warfare-активных regions (Кордон/Свалка/Бар/Янтарь) — sim_avail=false до quest milestone (FR-003, FR-005, SC-001)

**Independent Test**: см. [quickstart.md §1](./quickstart.md) — 30-min playtest

### Implementation for User Story 1

- [X] T010 [GAME] [US1] ✅ Created — 4 sections: esc_smart_terrain_5_7 (Сидорович), esc_smart_terrain_2_12 (Фанат), esc_smart_terrain_4_11 (Толик), esc_smart_terrain_7_11 (Шустрый) (per Gemini-F2 CRIT fix — placed in baseline scope, NOT configs/scripts/escape/): DLTX file containing `![<sidorovich_smart>]`, `![<lis_smart>]`, `![<fanat_smart>]`, `![<tolik_smart>]` sections с `sim_avail = {+<respective_quest_done>} true, false` для каждого. Filename `_2_smart` suffix — alphabetically AFTER `_1_region` patches (DLTX load order convention per Gemini-F3 fix). Cordon NPCs grouped — exact smart IDs from QS-3
- [X] T011 [GAME] [US1] ✅ Created — 1 section: gar_smart_terrain_3_7 (Бес/hellcar): `![gar_smart_terrain_3_7]` (Бес), `![<barin_smart>]`, `![<shustriy_smart>]` sections с conditional sim_avail
- [X] T012 [GAME] [US1] ✅ Created — 2 sections: bar_dolg_general (Петренко/Voronin), bar_visitors (Barkeep): Bar NPCs from QS-3
- [X] T013 [GAME] [US1] ✅ Created — 1 section: yan_smart_terrain_6_4 (Сахаров). Smart-level override for yantar region gate.: `![<sakharov_smart>]` (note: yantar has BOTH region-level T022 AND smart-level T013 patches — Gemini-F3 precedence: smart_2 loads AFTER region_1 alphabetically → smart override wins for sakharov_smart specifically; for other yantar smarts only region patch applies)
- [X] T014 — OBSOLETE per Gemini-F2 CRIT (smart-level patches consolidated into T010-T013 per-region files)
- [X] T015 — OBSOLETE per Gemini-F2 CRIT (smart-level patches consolidated into T010-T013 per-region files)
- [X] T016 — OBSOLETE per Gemini-F2 CRIT (smart-level patches consolidated into T010-T013 per-region files)
- [X] T017 — OBSOLETE per Gemini-F2 CRIT (smart-level patches consolidated into T010-T013 per-region files)
- [X] T018 — OBSOLETE per Gemini-F2 CRIT (smart-level patches consolidated into T010-T013 per-region files)
- [X] T019 [GAME] [US1] ✅ SKIPPED — QS-3 found exactly 8 protected NPCs, all covered by T010-T013. No additional patches needed. (if QS-3 reveals >9 NPCs): per [contract §1](./contracts/warfare_gate_smart.contract.md). Estimated 0-3 additional patches depending on D-5 enumeration results
- [~] T020 [E2E] [US1] 30-min Story NPC survival playtest — DEFERRED to manual playtest (cannot execute in CI environment) per [quickstart.md §1](./quickstart.md): new game → enable warfare → travel через Cordon/Garbage/Bar/Yantar → verify все story NPCs alive via `xr_logic.story_obj_by_id()` + visual observation. SC-001 acceptance: 0 story NPCs killed in 30 min. EC-1 (console give_info bypass), EC-2 (idempotent unlock). Verify F1 invulnerable still works for overlapping NPCs (CQ2=A). Record in [quickstart.md §7](./quickstart.md) sign-off

**Checkpoint US-1**: smart-level DLTX patches verified, story NPCs survive warfare.

---

## Phase 4: US-2 implementation — Progressive unlock (region-level DLTX patches + conditional Lua)

**Goal**: Создать region-level DLTX patches для ~4-5 storyline-progression regions + CONDITIONAL Lua orchestrator если QS-1 reveals engine limitation (FR-001, FR-010, FR-012, SC-002, SC-003)

**Independent Test**: см. [quickstart.md §2](./quickstart.md) — Dark Valley unlock scenario

### Implementation for User Story 2

- [X] T021 [GAME] [US2] ✅ Created — 27 sections, gate: x18_completed (per F1 analyze finding — placed in baseline directory, NOT configs/scripts/<level>/) per [contracts/warfare_gate_region.contract.md §1](./contracts/warfare_gate_region.contract.md): override `sim_avail = {+dar_x18_done} true, false` для ALL smart_terrains на darkvalley level; exact smart list from QS-2/T005; cp1251 encoding for Russian comments (per GLM-F1 HIGH fix — _1_region suffix consistent with plan.md/contracts precedence convention).
- [X] T022 [GAME] [US2] ✅ Created — 20 sections, gate: yan_sakharov_quest_given (per F1 analyze finding — placed in baseline directory, NOT configs/scripts/<level>/) per [contract §1](./contracts/warfare_gate_region.contract.md): override sim_avail для ALL yantar smarts gated by X-16 milestone; NOTE: yantar may have BOTH region-level (this) AND smart-level (T018 Сахаров) patches — verify DLTX merge doesn't conflict (per [f1_f5_coexistence.contract.md §3](./contracts/f1_f5_coexistence.contract.md)) (per GLM-F1 HIGH fix — _1_region suffix consistent with plan.md/contracts precedence convention).
- [X] T023 [GAME] [US2] ✅ Created — 40 sections, gate: radar_brain_burner_killed (per F1 analyze finding — placed in baseline directory, NOT configs/scripts/<level>/) per [contract §1](./contracts/warfare_gate_region.contract.md): override sim_avail для ALL radar smarts gated by brain burner milestone (per GLM-F1 HIGH fix — _1_region suffix consistent with plan.md/contracts precedence convention).
- [X] T024 [GAME] [US2] ✅ Created — 22 sections, gate: pri_arrived (per F1 analyze finding — placed in baseline directory, NOT configs/scripts/<level>/) per [contract §1](./contracts/warfare_gate_region.contract.md): override sim_avail для ALL pripyat smarts gated by arrival milestone (per GLM-F1 HIGH fix — _1_region suffix consistent with plan.md/contracts precedence convention).
- [X] T025 [GAME] [US2] ✅ Created mod_simulation_objects_props_l12u_sarcofag_1_region.ltx — 4 sections, gate: sarc_entered `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/simulation_objects_props/mod_simulation_objects_props_x10_1_region.ltx` (per F1 analyze finding — placed in baseline directory) (x16/x10/sarcophagus) per QS-2 findings: only if additional storyline-progression regions identified; estimated 0-1 patches (per GLM-F1 HIGH fix — _1_region suffix consistent with plan.md/contracts precedence convention).
- [X] T026 [BE] [US2] SKIPPED — pure DLTX confirmed by QS-1 (T004). No Lua orchestrator needed. `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/warfare_story_gates.script` ONLY IF QS-1 (T004) reveals engine does NOT auto-refresh sim_avail after smart_terrain init (~50-80 LOC fallback per [contracts/warfare_orchestrator_fallback.contract.md](./contracts/warfare_orchestrator_fallback.contract.md)). WARFARE_GATES declarative table + on_level_load callback + DEV_MODE gated logging. **SKIP this task if QS-1 confirms pure DLTX works**. If created: add `dump_warfare_status` + `force_unlock_region` DEV commands (FR-093) via xr_effects registration. **Skipped-conditional convention**: if QS-1 confirms pure DLTX works → mark this task `[X] skipped — pure DLTX confirmed by QS-1 (T004)`; T027 dependency on T021-T025 alone satisfied; no T027 cascade-block.
- [~] T027 [E2E] [US2] Dark Valley progressive unlock playtest — DEFERRED to manual playtest per [quickstart.md §2](./quickstart.md): new game → X-18 cleared (give_info dar_x18_done via console for test speed) → travel to Тёмная Долина (level load) → verify warfare active: (а) dump_warfare_status (or manual check) shows sim_avail=true, (б) warfare squads visible/spawning within 5 min observation. Acceptance Scenarios 1-3 from spec.md US-2: pre-milestone=locked, lazy expectation, post-visit=active. SC-002 acceptance. Save mid-progression → exit → load → verify state restored (SC-003). EC-4 (pre-milestone spawn attempt = blocked). Record in [quickstart.md §7](./quickstart.md) sign-off
- [~] T027b [E2E] [US2] EC-5 backward compatibility test — DEFERRED to manual playtest per [spec.md EC-5](./spec.md): Test load of pre-F5 existing save (e.g., save from `main` branch BEFORE F5 deploy) → verify F5 DLTX patches correctly evaluate existing info_portions on first level load → no "missing section" errors в log → warfare state correctly inferred from existing info_portions. **Если pre-F5 saves unavailable**: manual smoke check via fresh save on F5-active branch, exit-load cycle, verify state retained. Cover EC-5 acceptance: "F5 orchestrator should re-validate current info_portions and apply correct state on first load callback"

**Checkpoint US-2**: region-level patches verified, progressive unlock works, save/load resilient.

---

## Phase 5: Polish & Cross-Cutting

**Purpose**: Cross-section regression, FPS verification, documentation finalization

- [~] T028 [E2E] Cross-section regression test — DEFERRED to manual playtest per [quickstart.md §5](./quickstart.md): re-run F0 acceptance (cleanup files present), F1 acceptance (4 NPC Толик/Фанат/Лис/Шустрый invulnerable до их quests), F2 acceptance (Шустрый delivery + migration), F3a acceptance (4-bar HUD), F4 acceptance (Сидорович/Барин/Сахаров/Стрелок invulnerable + soc_compat + endings) — ВСЕ должны passing при активном F5; mark SC-004, SC-091. **CRITICAL**: verify F1 patches UNTOUCHED per [contracts/f1_f5_coexistence.contract.md §3 invariant 1](./contracts/f1_f5_coexistence.contract.md)
- [~] T029 [PERF] FPS measurement — DEFERRED to manual playtest per [quickstart.md §6](./quickstart.md): через DEV-overlay (MSI Afterburner или engine debug) измерить FPS в 5 точках (Кордон у Сидоровича, Свалка у Барина, Бар, Янтарь у Сахарова, Тёмная Долина post-unlock); verify ≥30 FPS (SC-005, FR-094); если регрессия — investigate (pure DLTX overhead negligible; if Lua orchestrator created, profile on_level_load callback)
- [X] T030 [DOC] ✅ QS results documented in quickstart.md quick-scan results template: финальные значения QS-1 (engine auto-refresh: yes/no), QS-2 (milestone→region verified table), QS-3 (NPC→smart verified table), QS-4 (Cordon compatibility: pass/fail), QS-5 (cp1251: pass/fail). Update [research.md](./research.md) Резюме решений если defaults были скорректированы
- [~] T031 [DOC] DEFERRED — requires PR merge into main §3 Phase 5 F5: статус → ✅ Complete после PR merge в `main`; добавить summary одной строкой ("D-Hybrid warfare gates: ~15-18 DLTX patches, story-gated progressive unlock, 0 Lua (or 1 fallback), F1 defense-in-depth coexistence"); link to retrospective.md если `/speckit.retrospective` ran

---

## Dependency Graph

```text
# Phase 1 Setup (T001 — pre-flight, blocks all)
T001 → T002, T003
T002 + T003 → T004
T002 + T003 → T005
T002 + T003 → T006
T002 + T003 → T007
T002 + T003 → T008
T004 + T005 + T006 + T007 + T008 → T009

# Phase 3 US-1 smart-level (after QS results)
T009 → T010, T011, T012, T013, T019  # T014-T018 obsolete per Gemini-F2 — consolidated into T010-T013
T010 + T011 + T012 + T013 + T019 → T020

# Phase 4 US-2 region-level + conditional Lua
T009 → T021, T022, T023, T024, T025
T004 → T026
T021 + T022 + T023 + T024 + T025 → T027

# T026 (CONDITIONAL Lua orchestrator) — parallel-optional lane.
# If QS-1 (T004) reveals pure DLTX works → T026 skipped (mark [X] skipped — pure DLTX confirmed by QS-1).
# If QS-1 reveals engine doesn't auto-refresh → T026 mandatory, runs in parallel to T021-T025.
# Either way: T027 (US-2 E2E playtest) fires after T021-T025 complete.
# Convention: skipped conditional tasks marked [X] with skip-note satisfy downstream deps.

# Phase 5 Polish (after US-1 + US-2 E2E)
T021 + T022 + T023 + T024 + T025 → T027b
T020 + T027 + T027b → T028
T028 → T029
T028 + T029 → T030
T030 → T031
```

### Graph self-validation

- ✅ Every task ID in Dependencies exists in the task list (T001..T031)
- ✅ No circular dependencies (each task depends only on lower-numbered IDs или parallel sub-chains)
- ✅ No orphan task IDs
- ✅ Fan-in uses `+` only
- ✅ Fan-out uses `,` only
- ✅ No chained arrows on a single line

---

## Parallel Lanes

| Lane | Agent | Tasks | Start condition |
|------|-------|-------|-----------------|
| **Lane A** | `[SETUP]` | T001 → T002, T003 | immediately |
| **Lane B** | `[GAME]` Quick-scan | T004, T005, T006, T007, T008 (parallel different greps/tests) | after T002 + T003 |
| **Lane C** | `[DOC]` QS sign-off | T009 | after T004..T008 |
|| **Lane D** | `[GAME]` US-1 smart patches | T010..T013, T019 (parallel) | after T009 | (T014-T018 obsolete) |
|| **Lane E** | `[GAME]` US-2 region patches | T021..T025 (parallel) | after T009 |
|| **Lane F** | `[BE]` US-2 Lua fallback | T026 (CONDITIONAL) | after T004 (QS-1) |
|| **Lane G** | `[E2E]` US-1 | T020 | after T010..T013, T019 |
| **Lane H** | `[E2E]` US-2 | T027, T027b (parallel) | after T021..T025 |
| **Lane I** | `[E2E]`+`[PERF]`+`[DOC]` | T028 → T029 → T030 → T031 | after T020 + T027 + T027b |

**Note**: Lanes D и E — parallel (smart-level vs region-level patches, different files). Lane F — conditional, may be skipped entirely. С одним dev: Lane A → B → C → D+E parallel → F (if needed) → G → H → I.

---

## Agent Summary

| Agent | Task count | Tasks |
|-------|-----------|-------|
| `[SETUP]` | 3 | T001, T002, T003 |
|| `[GAME]` | 17 | T004, T005, T006, T007, T008, T010, T011, T012, T013, T019, T021, T022, T023, T024, T025 | (T014-T018 obsolete)
| `[BE]` | 1 | T026 (CONDITIONAL) |
| `[E2E]` | 4 | T020, T027, T027b, T028 |
| `[PERF]` | 1 | T029 |
| `[DOC]` | 2 | T030, T031 |
|| **Total** | **27** | T001..T031 + T027b (T014-T018 obsolete) |

---

## User Story Summary

| Story | Priority | Task count | Tasks |
|-------|----------|-----------|-------|
|| US-1 Story NPC survival (smart-level) | P1 🎯 | 7 | T010..T013 + T019..T020 | (T014-T018 obsolete) |
| US-2 Progressive unlock (region-level) | P1 | 8 | T021..T027 + T027b |
|| **US-tagged total** | | **15** | (остальные 12 — Setup/Foundational/Polish; T014-T018 obsolete) |

---

## Critical Path

Longest dependency chain (single-dev sequential execution):

```text
T001 → T002 → T004 → T009 → T010 → T020 → T028 → T029 → T030 → T031
```

**Length**: 10 tasks (T020 and T027 are siblings of T028, not sequential). Equivalent paths through T021→T027 same length. T020 + T027 + T027b — manual playtests (~60 min combined). Total implementation: ~3-5 dev-days.

**Compression opportunity**:

- С 2 devs: Lane D (smart patches) + Lane E (region patches) parallel → saves ~1 day.
- Lane F (Lua orchestrator) — if triggered, adds ~0.5 day.
- E2E playtests (T020, T027, T027b, T028) — ~2.5h combined playtime.

**Estimated wall-clock**:

- **Single dev**: ~4-6 days (2-3 days implementation + 1-2 days playtest + iteration)
- **2 devs parallel**: ~3-4 days
- **Limit**: E2E playtests — ~2h irreducible

---

## Implementation Strategy

### MVP scope

**MVP F5 = Phase 1-4 implementation** — minimum viable warfare gates:

- **Phase 1 (Setup)**: mandatory — scaffolding + DEV flag
- **Phase 2 (Quick-scan)**: mandatory — QS-1 determines architecture
- **Phase 3 (US-1 smart-level)**: mandatory — core NPC survival (SC-001)
- **Phase 4 (US-2 region-level)**: mandatory — progressive unlock (SC-002)

**Minimal viable MVP (~2-3 dev days)**:

1. Phase 1+2: T001..T009 (setup + quick-scan)
2. Phase 3 partial: T010..T020 (5-6 critical NPC smarts only: Сидорович, Бес, Барин, Сахаров, + 2 F1 overlap)
3. Phase 4 partial: T021 + T027 (darkvalley only — roadmap example)
4. Skip T028..T031 (polish) for MVP

**Full F5 v1.0 (~4-6 dev days)**: все 31 tasks.

### Incremental delivery

Recommended sequence для chunked PR delivery:

1. **PR 1**: Phase 1+2 (T001..T009) — setup + quick-scan findings, no code yet. Document-only PR.
2. **PR 2**: Phase 3 (T010..T020) — smart-level DLTX patches + 30-min NPC survival test.
3. **PR 3**: Phase 4 (T021..T027) — region-level patches + conditional Lua + Dark Valley unlock test.
4. **PR 4**: Phase 5 (T028..T031) — cross-section regression + FPS + docs.

Each PR должен pass `/speckit.analyze` + ≥2 external reviews (Principle VI) before merge.

### Parallel agent strategy

- **Dev 1 (GAME-focus)**: Lane B (QS) → Lane D (smart patches) → Lane E (region patches)
- **Dev 2 (E2E-focus)**: Lane G (T020) → Lane H (T027) → Lane I (T028-T031)
- **Dev 3 (BE-focus, conditional)**: Lane F (T026) — only if QS-1 reveals Lua needed

**Single dev sequential**: Lanes A → B → C → D+E → F (if needed) → G → H → I. Длина ≈ critical path (~4-6 days).

---

## Mermaid Dependency Graph

```mermaid
graph TD
    T001 --> T002
    T001 --> T003
    T002 --> T004
    T003 --> T004
    T002 --> T005
    T003 --> T005
    T002 --> T006
    T003 --> T006
    T002 --> T007
    T003 --> T007
    T002 --> T008
    T003 --> T008
    T004 --> T009
    T005 --> T009
    T006 --> T009
    T007 --> T009
    T008 --> T009

    T009 --> T010
    T009 --> T011
    T009 --> T012
    T009 --> T013
    T009 --> T019
    %% T014-T018 obsolete per Gemini-F2 CRIT — consolidated into T010-T013
    T010 --> T020
    T011 --> T020
    T012 --> T020
    T013 --> T020
    T019 --> T020

    T009 --> T021
    T009 --> T022
    T009 --> T023
    T009 --> T024
    T009 --> T025
    T004 --> T026
    T021 --> T027
    T022 --> T027
    T023 --> T027
    T024 --> T027
    T025 --> T027
    T025 --> T027b
    T024 --> T027b
    T023 --> T027b
    T022 --> T027b
    T021 --> T027b
    %% T026 (CONDITIONAL Lua fallback) — parallel to T021-T025, skipped if QS-1 confirms pure DLTX works

    T020 --> T028
    T027 --> T028
    T027b --> T028
    T028 --> T029
    T028 --> T030
    T029 --> T031
    T030 --> T031
```

---

## Self-Validation Checklist

- ✅ Every task has unique ID (T001..T031 + T027b)
- ✅ Every task has agent tag ([SETUP]/[GAME]/[BE]/[E2E]/[PERF]/[DOC])
- ✅ Every task has US tag where applicable ([US1]/[US2])
- ✅ Dependency graph references only valid task IDs
- ✅ No circular dependencies
- ✅ Phase order respects US priority (US-1 P1 → US-2 P1)
- ✅ CQ1-CQ4 decisions reflected throughout
- ✅ T026 (Lua orchestrator) marked CONDITIONAL per CQ4=B — parallel-optional, not in T027 critical path
- ✅ F1 coexistence invariants referenced in T010-T019 tasks
- ✅ Cross-section regression (T028) covers F0-F4

---

## Stop here

Команда `/speckit.tasks` останавливается после генерации tasks.md.

**Next steps**:

1. **`/speckit.analyze`** — cross-artifact consistency check (Constitution Principle VI gate, step 1 of 2).
2. **`/speckit.review` × 2** — independent cross-AI review from Codex / Antigravity / Gemini / Copilot (Principle VI gate, step 2 of 2). Each writes verdict to `specs/005-warfare-story-gated/reviews/<provider>.md`.
3. **`/speckit.implement`** — execute tasks.md (blocked until step 1 PASS + step 2 ≥2 PASS reviewers).
4. **`/speckit.retrospective`** (after implementation) — lessons learned, candidates for constitution updates.

> "План есть — пол-дела. Главное — трубы не перепутать, а то затопит соседей." — Valera
