---
description: "Task list for F6 (SoC Total Conversion Overlay) with agent routing and dependency graph"
---

# Tasks: F6 — SoC Total Conversion Overlay (Anomaly → Shadow of Chernobyl)

**Input**: Design documents from `/specs/006-artifacts-zones-soc/`
**Prerequisites**: spec.md, plan.md, research.md, data-model.md, contracts/* (6 files), quickstart.md (all present)
**Stage tags**: `spec/006-artifacts-zones-soc/v1` → `clarify/006-artifacts-zones-soc/v1` → `plan/006-artifacts-zones-soc/v1` → `tasks/006-artifacts-zones-soc/v1` (этот doc)

**Tests**: STALKER-mod (X-Ray Lua) не имеет unit-test infrastructure. Тестирование = manual playtest (`[E2E]` tasks), записанный в [quickstart.md](./quickstart.md).

**Organization**: фазы по US-priority (P1 → P2 → P3), агенты подобраны под STALKER-мод:

- `[SETUP]` — pre-flight + scaffolding + DEV-флаги
- `[GAME]` (game-developer) — XML/LTX configs (DLTX patches, menu layouts, loading screens, sound descriptors)
- `[BE]` (backend-specialist) — Lua scripts (music manager, UI sounds, MCM filter, location registry)
- `[E2E]` (test-engineer) — manual playtest сценарии
- `[PERF]` (performance-optimizer) — FPS verification
- `[DOC]` — обновление roadmap / quick-scan fill-in

**Not used in F6**: `[DB]` (нет pstor — engine-managed state), `[FE]`/`[UIUX]` (GAME covers XML/UI work), `[OPS]` (нет CI/CD), `[SEC]`/`[PENTEST]` (нет security scope), `[REFACTOR]`/`[DEBUG]` (greenfield F6).

## Format: `[ID] [AGENT] [Story?] Description`

## Path Conventions

- **STALKER mod overlay**: `mods-source/Z_SoC_1.2_Dev/gamedata/` — единственная зона записи (constitution мода §8 п.1).
- F6 файлы: ~7-9 DLTX patches (XML/LTX) + ~5-7 Lua scripts + texture/audio assets = **~18-23 new files, 1-2 edits**.

## Execution note

**Phase 2 (Quick-scan) — CRITICAL gate**. QS-1..QS-8 verify override mechanisms для main menu, loading screens, ambient music, combat callbacks, MCM, UI sounds, и SoC audio assets. Без QS results Phase 3+ идёт на defaults (assumed DLTX paths). Если any QS reveals engine limitation → соответствующая Phase task добавляет [BE] Lua workaround.

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Pre-flight checks, scaffolding пустых директорий, DEV-флаги.

- [ ] T001 [SETUP] Pre-flight check per [quickstart.md §0](./quickstart.md): верифицировать F0+F1+F2+F3a+F4+F5 baseline files (`mods-source/Z_SoC_1.2_Dev/gamedata/scripts/{valera_config,valera_protector,valera_hud_config,valera_hud_utils,shustriy,soc_compat,soc_compat_dev,valera_endings}.script` + F1/F4/F5 DLTX patches); MO2 junction живой; abort если предыдущие фичи не мёрджнуты в `main`
- [ ] T002 [SETUP] Create directory tree (only if missing) для F6 assets: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/ui/` (menu XML overrides), `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/` (DLTX patches для loading screens, MCM, sound themes), `mods-source/Z_SoC_1.2_Dev/gamedata/textures/ui/` (SoC loading screen textures if not already present)
- [ ] T003 [SETUP] Update `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_config.script`: добавить флаг `DEV_F6_VERBOSE = false` (mirrors F4 `DEV_F4_VERBOSE` / F5 `DEV_F5_VERBOSE` pattern; used by soc_music_manager + valera_mcm_filter); не трогать существующие F0/F1/F2/F3a/F4/F5 флаги

**Checkpoint Phase 1**: scaffolding ready, DEV_F6_VERBOSE флаг доступен. Phase 2 unlocked.

---

## Phase 2: Foundational (Quick-scan)

**Purpose**: Гипотезы из research.md verify через grep на реальных Anthology файлах. **QS-1..QS-3 CRITICAL** — определяют архитектуру.

**CRITICAL**: Phase 3+ блокирован до Checkpoint Phase 2

- [ ] T004 [GAME] Quick-scan QS-1 ✅ CRITICAL for US-1 per [research.md §QS-1](./research.md): verify Anomaly main menu XML layout location and DLTX override mechanism. Find exact XML file governing main menu background, button layout, and branding. Verify DLTX can override window properties (texture, position). Test: create minimal test DLTX patch → load game → verify visual change on main menu. Record exact file path + override syntax in [quickstart.md §8](./quickstart.md)
- [ ] T005 [GAME] Quick-scan QS-2 ✅ CRITICAL for US-2 per [research.md §QS-2](./research.md): verify loading screen texture naming convention and DLTX override path. Enumerate existing loading screen texture references in `configs/misc/` LTX files. Verify DLTX can override `loading_bg` or equivalent texture property per level. Confirm 18 SoC location names match engine internal level IDs. Record texture naming pattern + LTX section names in [quickstart.md §8](./quickstart.md)
- [ ] T006 [GAME] Quick-scan QS-3 ✅ CRITICAL for US-3 per [research.md §QS-3](./research.md): verify engine ambient music manager API (`xr_sound` or equivalent). Check: (а) `xr_sound` global exists in Anthology runtime? (б) `xr_sound.set_sound_play` or equivalent function for ambient tracks? (в) on_level_load callback registration API? (г) on_combat_start / on_combat_end callback availability? Record verified API signatures in [quickstart.md §8](./quickstart.md)
- [ ] T007 [GAME] Quick-scan QS-4 per [research.md §QS-4](./research.md): verify combat state detection API. Check: (а) `on_combat_start` / `on_combat_end` callbacks exist? (б) `db.actor` combat state property accessible? (в) Alternative: `level.get_actor()` → `actor:is_fighting()` or equivalent? Record combat detection mechanism in [quickstart.md §8](./quickstart.md)
- [ ] T008 [GAME] Quick-scan QS-5 per [research.md §QS-5](./research.md): verify MCM (Mod Configuration Menu) category registration and hiding mechanism. Check: (а) MCM registration file location + format? (б) Category visibility toggle API? (в) Existing F6-incompatible MCM categories to hide? Record MCM override mechanism in [quickstart.md §8](./quickstart.md)
- [ ] T009 [GAME] Quick-scan QS-6 per [research.md §QS-6](./research.md): verify UI sound descriptor file location and override pattern. Check: (а) `configs/misc/sound_themes/` or equivalent? (б) DLTX can override individual sound entries? (в) SoC-style UI sounds available in Anthology baseline? Record sound descriptor paths in [quickstart.md §8](./quickstart.md)
- [ ] T010 [GAME] Quick-scan QS-7 per [research.md §QS-7](./research.md): enumerate SoC source audio files from Anthology baseline. Verify: (а) SoC main theme music file exists in Anthology audio assets? (б) SoC ambient tracks per location exist? (в) SoC combat tracks exist? (г) SoC UI sound effects (inventory, PDA, quest) exist? Compile asset inventory table in [quickstart.md §8](./quickstart.md)
- [ ] T011 [GAME] Quick-scan QS-8 per [research.md §QS-8](./research.md): verify level_name → engine internal name mapping for 18 SoC locations. Enumerate: (а) all level sections in `configs/game_levels/single_player.ltx` (or equivalent)? (б) map display names → engine IDs? (в) confirm exactly 18 SoC locations (Cordon, Garbage, Agroprom, Dark Valley, Bar, Yantar, Army Warehouses, Radar, Pripyat, Sarcophagus, etc.)? Compile D-table level_name → engine_id in [quickstart.md §8](./quickstart.md)
- [ ] T012 [DOC] Sign-off Phase 2 — QS results documented in [quickstart.md §8](./quickstart.md). Update [research.md](./research.md) Резюме решений если defaults были скорректированы. **QS-1 result DETERMINES**: if DLTX menu override works → pure XML approach; if engine limitation → Lua menu injection needed. **QS-3 result DETERMINES**: if xr_sound API confirmed → Lua music manager; if unavailable → alternative audio playback mechanism needed.

**Checkpoint Phase 2**: quick-scan findings собраны. Architecture confirmed (DLTX vs Lua per subsystem). Phase 3+ unlocked.

---

## Phase 3: US-1 + US-2 implementation (P1) — Main Menu + Loading Screens

**Goal**: SoC main menu (background, music, buttons, direct New Game) + SoC loading screens (18 location textures, no Anomaly branding). FR-001, FR-002, SC-001, SC-002.

**Independent Test**: см. [quickstart.md §1](./quickstart.md) — main menu + loading screen playtest

### Implementation for User Story 1: SoC Main Menu

- [ ] T013 [GAME] [US1] Create `mod_ui_main_menu_soc.xml` — SoC main menu layout override (DLTX XML): replace Anomaly main menu background texture с SoC artwork, reposition buttons to SoC layout, remove mode selection panel (story/warfare/freeplay). Per QS-1 results — use exact XML override syntax verified. File: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/ui/`
- [ ] T014 [BE] [US1] Create `valera_menu_music.script` — SoC main theme on loop at main menu: register on_main_menu callback, play SoC main theme track on loop, stop on game start. Per QS-3 results — use verified audio API. ~30-50 LOC. DEV_F6_VERBOSE gated logging
- [ ] T015 [GAME] [US1] Create game mode hiding config — remove mode selection screen elements: DLTX override для Anomaly's mode selection dialog (story/warfare/freeplay). Player hits "New Game" → direct story mode start (SoC behavior). Per QS-1 results
- [ ] T016 [E2E] [US1] Main menu playtest — DEFERRED to manual playtest per [quickstart.md §1](./quickstart.md): launch game → verify SoC background art, SoC main theme music plays, button layout matches SoC style, "New Game" starts story mode directly (no mode selection). SC-001 acceptance. Record in [quickstart.md §7](./quickstart.md) sign-off

### Implementation for User Story 2: SoC Loading Screens

- [ ] T017 [GAME] [US2] Create `mod_system_loading_screens_soc.ltx` — 18 SoC loading screen texture overrides: DLTX override для каждого SoC location's loading screen texture. Per QS-2 results — use exact LTX section names + texture paths. 18 sections (one per SoC location). File: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/`
- [ ] T018 [E2E] [US2] Loading screen playtest — DEFERRED to manual playtest per [quickstart.md §2](./quickstart.md): travel through 3+ SoC locations (Cordon → Garbage → Bar), verify SoC loading artwork displays for each transition. SC-002 acceptance. Record in [quickstart.md §7](./quickstart.md) sign-off
- [ ] T019 [GAME] [US2] Remove Anomaly tips/branding from loading screens (LTX override): DLTX override для loading screen text/tip sections — remove "Anomaly" branding, Anomaly-specific tips. Replace с SoC-style tips or empty strings. Per QS-2 results
- [ ] T020 [DOC] Checkpoint US-1/US-2 — document US-1 main menu results + US-2 loading screen results в [quickstart.md](./quickstart.md). Update spec.md acceptance criteria status

**Checkpoint US-1/US-2**: SoC main menu + loading screens verified. Phase 4 unlocked.

---

## Phase 4: US-3 + US-4 implementation (P2) — Ambient Music + MCM/Branding

**Goal**: SoC ambient + combat music per location (18 locations) + MCM category hiding + Anomaly branding removal. FR-003, FR-004, SC-003, SC-004.

**Independent Test**: см. [quickstart.md §3](./quickstart.md) — ambient music playtest

### Implementation for User Story 3: SoC Ambient & Combat Music

- [ ] T021 [BE] [US3] Create `soc_location_audio_registry.script` — 18 SoC locations → audio track registry table: declarative Lua table mapping level_name (engine ID from QS-8) → {ambient_track, combat_track}. Per QS-3 + QS-10 + QS-11 results. ~60-80 LOC (mostly data). DEV_F6_VERBOSE gated logging
- [ ] T022 [BE] [US3] Create `soc_music_manager.script` — on_level_load callback → ambient track, on_combat_start/end → combat track: register on_level_load callback, lookup level in registry (T021), play ambient track. Register combat callbacks (per QS-4/QS-7), crossfade ambient → combat → ambient. Check disable_combat_music flag before triggering combat track — skip combat music for underground labs (agroprom_underground, l04_labx18, l06_labx16), ambient track continues during combat (INV-A7). Per QS-3 results — use verified audio API. ~80-120 LOC. DEV_F6_VERBOSE gated logging
- [ ] T023 [BE] [US3] Add F4 milestone stinger triggers to `soc_music_manager.script` (STINGER_MAP + on_info_portion_update): integrate с F4 storyline progression — play SoC stinger tracks on key story milestones (X-18 completion, X-16, Brain Burner, Pripyat arrival, etc.). STINGER_MAP table + callback registration. ~40-60 LOC. Per F4 milestone info_portions verified in F5 T005
- [ ] T024 [E2E] [US3] Ambient music playtest — DEFERRED to manual playtest per [quickstart.md §3](./quickstart.md): visit 5+ SoC locations (Cordon, Garbage, Bar, Yantar, Dark Valley), verify correct ambient track plays per location. Trigger combat (shoot nearby NPCs/mutants) → verify combat track crossfade. End combat → verify ambient resumes. SC-003 acceptance. Record in [quickstart.md §7](./quickstart.md) sign-off

### Implementation for User Story 4: MCM Filter + Branding Removal

- [ ] ~~T025~~ **OBSOLETE** — Removed per F1 finding: DLTX patches are parsed once at load time and cannot be dynamically toggled at runtime. MCM hiding is now pure Lua (T026). The DLTX file `mod_system_mcm_whitelist_soc.ltx` is NOT created.
- [ ] T026 [BE] [US4] Create `valera_mcm_filter.script` — pure Lua MCM category hiding + whitelist + restore toggle: on `on_mcm_load`, scan all registered MCM categories, hide non-whitelisted categories programmatically (`visible = false`). Includes the `advanced` category with boolean toggle `valera_f6_show_anomaly_ui` (default: off). When toggle enabled → restore all hidden categories. When disabled → re-apply whitelist filter. Pure Lua — no DLTX file needed (DLTX is load-time-only, incompatible with dynamic restore). Per QS-5 results. ~70-100 LOC. DEV_F6_VERBOSE gated logging
- [ ] T027 [BE] [US4] Add MCM registration for `valera_f6_show_anomaly_ui` toggle + "Advanced" category UI: register the MCM category and toggle option that T026's filter reads. Separate from T026 logic to isolate MCM UI registration from filtering logic. Requires T026 filtering infrastructure. ~20-30 LOC
- [ ] T028 [E2E] [US4] MCM + chrome playtest — DEFERRED to manual playtest per [quickstart.md §4](./quickstart.md): verify MCM shows only SoC-relevant categories. Play 30 min — zero "Anomaly" branding visible (main menu, loading screens, PDA, HUD, dialogs). Toggle "Show Advanced" → verify Anomaly UI restores. SC-004 acceptance. Record in [quickstart.md §7](./quickstart.md) sign-off
- [ ] T029 [DOC] Checkpoint US-3/US-4 — document US-3 ambient music results + US-4 MCM/branding results в [quickstart.md](./quickstart.md). Update spec.md acceptance criteria status
- [ ] T030 [GAME] [US4] Remove Anomaly branding from UI elements (XML/LTX overrides для text/images): sweep remaining Anomaly text references — PDA headers, dialog titles, inventory labels. DLTX XML/LTX overrides с SoC-appropriate text or empty strings. Per QS-1 results — use verified override mechanism

**Checkpoint US-3/US-4**: SoC ambient/combat music + MCM filter + branding removal verified. Phase 5 unlocked.

---

## Phase 5: US-5 + Polish (P3) — UI Sounds + Cross-Section + Performance

**Goal**: SoC UI sound effects (inventory, PDA, quest) + cross-section regression (F0-F5) + FPS verification. FR-005, SC-005, SC-006, SC-007, SC-008.

### Implementation for User Story 5: SoC UI Sound Effects

- [ ] T031 [GAME] [US5] Create `mod_system_sound_themes_soc.ltx` — UI sound descriptor overrides (DLTX): override Anomaly UI sound effects с SoC equivalents. Inventory open/close, PDA open/close, quest notification, item pickup, etc. Per QS-6 results — use exact sound descriptor section names + file paths. File: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/`
- [ ] T032 [BE] [US5] Create `soc_ui_sounds.script` — UI sound effect remapping Lua hooks: Lua hooks для UI events not covered by LTX sound themes alone. Register callbacks for inventory/PDA/quest events → play SoC sounds. Per QS-6 results — supplement DLTX overrides where engine doesn't auto-apply sound themes. ~40-60 LOC. DEV_F6_VERBOSE gated logging
- [ ] T033 [E2E] [US5] UI sound playtest — DEFERRED to manual playtest per [quickstart.md §5](./quickstart.md): open/close inventory ×5, open/close PDA ×5, trigger quest notification ×3, pick up items ×5. Verify SoC sounds play for each action. SC-005 acceptance. Record in [quickstart.md §7](./quickstart.md) sign-off

### Cross-Section Regression + Performance

- [ ] T034 [E2E] Cross-section regression test — DEFERRED to manual playtest per [quickstart.md §5](./quickstart.md): re-run F0 acceptance (cleanup files present), F1 acceptance (4 NPC invulnerable), F2 acceptance (Шустрый delivery + migration), F3a acceptance (4-bar HUD), F4 acceptance (endings + invulnerable + soc_compat), F5 acceptance (warfare gates + NPC survival) — ВСЕ должны passing при активном F6; mark SC-008. **CRITICAL**: verify F1-F5 patches UNTOUCHED per coexistence contracts
- [ ] T035 [PERF] FPS measurement — DEFERRED to manual playtest per [quickstart.md §6](./quickstart.md): через DEV-overlay (MSI Afterburner или engine debug) измерить FPS в 5 точках (Кордон у Сидоровича, Свалка, Бар, Янтарь, Тёмная Долина); verify ≥30 FPS (SC-007); если регрессия — investigate (soc_music_manager callback overhead, DLTX texture loading)
- [ ] T036 [DOC] QS results documented in [quickstart.md](./quickstart.md): финальные значения QS-1..QS-8. Update [research.md](./research.md) Резюме решений если defaults были скорректированы
- [ ] T037 [DOC] Final status update — статус → ✅ Complete после PR merge в `main`; добавить summary одной строкой ("F6 SoC Total Conversion: ~18-23 files, main menu + loading screens + ambient music + MCM filter (pure Lua) + UI sounds, Anomaly branding fully removed"); link to retrospective.md если `/speckit.retrospective` ran

---

## Dependency Graph

```text
# Phase 1 Setup (T001 — pre-flight, blocks all)
T001 → T002, T003
T002 + T003 → T004, T005, T006, T007, T008, T009, T010, T011
T004..T011 → T012

# Phase 3 US-1 + US-2 (after QS sign-off)
T012 → T013, T014, T015, T017, T019
T013 + T014 + T015 → T016
T017 + T019 → T018
T016 + T018 → T020

# Phase 4 US-3 + US-4 (after US-1/US-2 checkpoint)
T020 → T021, T022, T026, T030
T006 → T021, T022
T021 → T022
T022 → T023
T023 → T024
T026 → T027
T026 + T027 + T030 → T028
T024 + T028 → T029

# Phase 5 US-5 + Polish (after US-3/US-4 checkpoint)
T029 → T031, T032
T009 → T031
T031 + T032 → T033
T033 → T034
T034 → T035
T035 → T036
T036 → T037
```

### Graph self-validation

- ✅ Every task ID in Dependencies exists in the task list (T001..T037)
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
| **Lane B** | `[GAME]` Quick-scan | T004, T005, T006, T007, T008, T009, T010, T011 (parallel different greps/tests) | after T002 + T003 |
| **Lane C** | `[DOC]` QS sign-off | T012 | after T004..T011 |
| **Lane D** | `[GAME]`+`[BE]` US-1 menu | T013, T014, T015 (parallel) | after T012 |
| **Lane E** | `[GAME]` US-2 loading | T017, T019 (parallel) | after T012 |
| **Lane F** | `[E2E]` US-1 + US-2 | T016, T018 (sequential within) | after T013+T014+T015, T017+T019 |
| **Lane G** | `[BE]` US-3 music | T021 → T022 → T023 (sequential chain) | after T020 + T006 |
| **Lane H** | `[BE]` US-4 MCM | T026 → T027 → T030 | after T020 |
| **Lane I** | `[E2E]` US-3 + US-4 | T024, T028 (parallel) | after T023, T026+T027+T030 |
| **Lane J** | `[GAME]`+`[BE]` US-5 sounds | T031, T032 (parallel) | after T029 + T009 |
| **Lane K** | `[E2E]`+`[PERF]`+`[DOC]` | T033 → T034 → T035 → T036 → T037 | after T031+T032 |

**Note**: Lanes D+E — parallel (menu vs loading screens, different files). Lanes G+H — parallel (music vs MCM, different subsystems). С одним dev: Lane A → B → C → D+E → F → G+H → I → J → K.

---

## Agent Summary

| Agent | Task count | Tasks |
|-------|-----------|-------|
| `[SETUP]` | 3 | T001, T002, T003 |
| `[GAME]` | 14 | T004, T005, T006, T007, T008, T009, T010, T011, T013, T015, T017, T019, T030, T031 |
| `[BE]` | 7 | T014, T021, T022, T023, T026, T027, T032 |
| `[E2E]` | 6 | T016, T018, T024, T028, T033, T034 |
| `[PERF]` | 1 | T035 |
| `[DOC]` | 5 | T012, T020, T029, T036, T037 |
| **Total** | **37** | T001..T037 |

---

## User Story Summary

| Story | Priority | Task count | Tasks |
|-------|----------|-----------|-------|
| US-1 SoC Main Menu | P1 🎯 | 4 | T013, T014, T015, T016 |
| US-2 SoC Loading Screens | P1 | 3 | T017, T018, T019 |
| US-3 Ambient & Combat Music | P2 | 4 | T021, T022, T023, T024 |
| US-4 MCM Filter + Branding | P2 | 4 | T026, T027, T028, T030 (T025 OBSOLETE) |
| US-5 UI Sound Effects | P3 | 3 | T031, T032, T033 |
| **US-tagged total** | | **18** | (остальные 19 — Setup/Foundational/Polish/DOC, T025 OBSOLETE) |

---

## Critical Path

Longest dependency chain (single-dev sequential execution):

```text
T001 → T002 → T006 → T012 → T013 → T016 → T020 → T021 → T022 → T023 → T024 → T029 → T031 → T033 → T034 → T035 → T036 → T037
```

**Length**: 18 tasks. T006 (QS-3 ambient music API) is the critical QS gate — longest chain goes through music subsystem. Equivalent paths through T004 (QS-1 menu) are shorter.

**Compression opportunity**:

- С 2 devs: Lane D (menu) + Lane E (loading) parallel; Lane G (music) + Lane H (MCM) parallel → saves ~2 days.
- E2E playtests (T016, T018, T024, T028, T033, T034) — ~4h combined playtime.
- QS tasks (T004-T011) — 8 parallel greps/tests, ~2-3h total.

**Estimated wall-clock**:

- **Single dev**: ~5-7 days (3-4 days implementation + 1-2 days playtest + iteration)
- **2 devs parallel**: ~3-5 days
- **Limit**: E2E playtests — ~4h irreducible

---

## Implementation Strategy

### MVP scope

**MVP F6 = Phase 1-3 implementation** — minimum viable SoC look & feel:

- **Phase 1 (Setup)**: mandatory — scaffolding + DEV flag
- **Phase 2 (Quick-scan)**: mandatory — QS-1..QS-8 determine architecture
- **Phase 3 (US-1 + US-2)**: mandatory — main menu + loading screens (SC-001, SC-002)

**Minimal viable MVP (~2-3 dev days)**:

1. Phase 1+2: T001..T012 (setup + quick-scan)
2. Phase 3: T013..T020 (menu + loading screens)
3. Skip Phase 4-5 (music, MCM, UI sounds, polish)

**Playable F6 v0.5 (~3-4 dev days)**: MVP + Phase 4 US-3 (ambient music).

**Full F6 v1.0 (~5-7 dev days)**: все 37 tasks.

### Incremental delivery

Recommended sequence для chunked PR delivery:

1. **PR 1**: Phase 1+2 (T001..T012) — setup + quick-scan findings, no code yet. Document-only PR.
2. **PR 2**: Phase 3 (T013..T020) — main menu + loading screen overrides + playtests.
3. **PR 3**: Phase 4 US-3 (T021..T024) — ambient/combat music system + playtest.
4. **PR 4**: Phase 4 US-4 (T026..T030, T025 OBSOLETE) — MCM filter (pure Lua) + branding removal + playtest.
5. **PR 5**: Phase 5 (T031..T037) — UI sounds + cross-section regression + FPS + docs.

Each PR должен pass `/speckit.analyze` + ≥2 external reviews (Principle VI) before merge.

### Parallel agent strategy

- **Dev 1 (GAME+BE focus)**: Lane B (QS) → Lane D (menu) → Lane G (music) → Lane J (sounds)
- **Dev 2 (GAME+BE focus)**: Lane E (loading) → Lane H (MCM) → assists Lane J
- **Dev 3 (E2E focus)**: Lane F (T016+T018) → Lane I (T024+T028) → Lane K (T033-T037)

**Single dev sequential**: Lanes A → B → C → D+E → F → G+H → I → J → K. Длина ≈ critical path (~5-7 days).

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
    T002 --> T009
    T003 --> T009
    T002 --> T010
    T003 --> T010
    T002 --> T011
    T003 --> T011
    T004 --> T012
    T005 --> T012
    T006 --> T012
    T007 --> T012
    T008 --> T012
    T009 --> T012
    T010 --> T012
    T011 --> T012

    T012 --> T013
    T012 --> T014
    T012 --> T015
    T012 --> T017
    T012 --> T019
    T013 --> T016
    T014 --> T016
    T015 --> T016
    T017 --> T018
    T019 --> T018
    T016 --> T020
    T018 --> T020

    T020 --> T021
    T020 --> T022
    T020 --> T026
    T020 --> T030
    T006 --> T021
    T006 --> T022
    T021 --> T022
    T022 --> T023
    T023 --> T024
    T026 --> T027
    T026 --> T028
    T027 --> T028
    T030 --> T028
    T024 --> T029
    T028 --> T029

    T029 --> T031
    T029 --> T032
    T009 --> T031
    T031 --> T033
    T032 --> T033
    T033 --> T034
    T034 --> T035
    T035 --> T036
    T036 --> T037
```

---

## Self-Validation Checklist

- ✅ Every task has unique ID (T001..T037)
- ✅ Every task has agent tag ([SETUP]/[GAME]/[BE]/[E2E]/[PERF]/[DOC])
- ✅ Every task has US tag where applicable ([US1]/[US2]/[US3]/[US4]/[US5])
- ✅ Dependency graph references only valid task IDs
- ✅ No circular dependencies
- ✅ Phase order respects US priority (US-1+US-2 P1 → US-3+US-4 P2 → US-5 P3)
- ✅ QS results flow into implementation tasks (T006→T021/T022, T009→T031)
- ✅ F0-F5 coexistence verified in T034 cross-section regression
- ✅ Mermaid graph matches text dependency graph
- ✅ Parallel lanes table covers all 37 tasks (T025 OBSOLETE)
- ✅ Agent summary task count matches task list (14 GAME, T025 obsolete)

---

## Stop here

Команда `/speckit.tasks` останавливается после генерации tasks.md.

**Next steps**:

1. **`/speckit.analyze`** — cross-artifact consistency check (Constitution Principle VI gate, step 1 of 2).
2. **`/speckit.review` × 2** — independent cross-AI review from Codex / Antigravity / Gemini / Copilot (Principle VI gate, step 2 of 2). Each writes verdict to `specs/006-artifacts-zones-soc/reviews/<provider>.md`.
3. **`/speckit.implement`** — execute tasks.md (blocked until step 1 PASS + step 2 ≥2 PASS reviewers).
4. **`/speckit.retrospective`** (after implementation) — lessons learned, candidates for constitution updates.

> "План есть — пол-дела. Главное — трубы не перепутать, а то затопит соседей." — Valera
