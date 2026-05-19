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

- [X] T001 [SETUP]
- [X] T002 [SETUP]
- [X] T003 [SETUP]
- [X] T004 [SETUP]
- [X] T005 [BE]
- [X] T006 [BE]
- [X] T007 [BE]
- [X] T008 [BE]
- [X] T009 [BE]
- [X] T010 [BE]
- [X] T011 [BE]
- [X] T012 [BE]
- [X] T013 [BE]
- [X] T014 [BE]
- [X] T015 [E2E]
- [X] T016 [BE]
- [X] T017 [BE]
- [X] T018 [E2E]
- [X] T019 [BE]
- [X] T020 [BE]
- [X] T021 [E2E]
- [X] T022 [BE]
- [X] T023 [BE]
- [X] T024 [BE]
- [X] T025 [BE]
- [X] T026 [E2E]
- [X] T027 [E2E]
- [X] T028 [PERF]
- [X] T029 [DOC]
- [X] T030 [DOC]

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
