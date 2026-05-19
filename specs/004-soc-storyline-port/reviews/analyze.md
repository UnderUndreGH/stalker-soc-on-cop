# SpecKit Analyze: 004-soc-storyline-port

**Reviewer**: analyze (Claude self-consistency)
**Reviewed at**: 2026-05-19T08:15:00+03:00
**Commit**: 473c41faf44251564cfe25f783f9341fe295594f
**Artifacts**: spec.md, plan.md, tasks.md, research.md, data-model.md, contracts/* (6 files), quickstart.md

## Findings

| ID | Category | Severity | Location(s) | Summary | Recommendation |
|----|----------|----------|-------------|---------|----------------|
| A1 | Ambiguity | MEDIUM | spec.md FR-003 | "info_portion'ы MUST выдаваться **вовремя**" — timing undefined; verifiable через soft-lock detection (SC-003) но не explicit metric. | Tighten to: "issuance order matches Anthology canonical quest chain progression — verified through 0 soft-locks in US-1 playthrough." |
| A2 | Ambiguity | MEDIUM | spec.md A-2 | "Anthology уже содержит работоспособный порт **большинства** ТЧ-локаций" — "большинства" undefined. | Replace with quantified: "all critical_path locations (≥11/16) per location_manifest.contract.md, validated via T005 QS-4." |
| C1 | Coverage | MEDIUM | spec.md FR-030..033 vs FR-035, SC-030, US-4 intro | Доктор упомянут в US-4 intro + FR-035 (story-protect roster) + SC-030 (5/5 list) + T018 (DLTX-patch), НО не имеет своего "MUST присутствовать" FR симметрично FR-030..033 (Сидорович/Барин/Сахаров/Стрелок). | Добавить FR-032b: "Доктор MUST присутствовать на Янтаре у лабораторий (SKIP-acceptance если QS-6 покажет отсутствие в Anthology — FR-022 known limitation pattern)." |
| C2 | Consistency | MEDIUM | spec.md SC-030; tasks.md T020; quickstart.md §4 | "5/5 NPC findable" утверждается как acceptance criterion, но T018 явно "SKIP if QS-6 показал отсутствие Доктора". Несимметрия между жёстким SC-030 и conditional T018. | Уточнить SC-030: "5/5 NPC findable if Доктор присутствует в Anthology; 4/5 partial pass acceptable per FR-022 если absent." |
| T1 | Task scope | MEDIUM | tasks.md T011 | T011 deliverable description spans pre-T007 (SC-010 30min Cordon, SC-012 coverage log) И post-T007 (SC-011 full playthrough log check). Dependency graph (T010→T011, T011→T007) implies T011 done before T007, что создаёт неявную circular semantics для SC-011. | Split into T011a (30min Cordon, SC-010+SC-012) and T011b (full playthrough log check, SC-011, depends on T007). Alternative — clarify T011 deliverable as "30min Cordon only", defer SC-011 verification to T007 sign-off или новый task T028a. |
| D1 | Duplication | LOW | spec.md SC-005 vs SC-092 | Обе требуют "FPS ≥30 на минимальных в 5/5 проверках" — SC-005 в US-1 phase, SC-092 в Cross-section. Overlap minor. | Acceptable — cross-verification across phases. Add cross-reference comment в SC-092 ссылающийся на SC-005 для clarity. |
| L1 | Terminology | LOW | spec.md, plan.md, contracts/ | "shim" / "прокладка" / "compat shim" used interchangeably. Не блокирует понимание, но canonical term не выбран. | Pick canonical (recommend "shim" — match contract filename `soc_compat.contract.md`). Add gloss в spec §1 Background. |

**Total findings**: 7 (0 CRITICAL, 0 HIGH, 5 MEDIUM, 2 LOW). No overflow.

## Coverage Summary

| Requirement Key | Has Task? | Task IDs | Notes |
|-----------------|-----------|----------|-------|
| FR-001 (passable plot) | ✅ | T007 | Integration test — main MVP deliverable |
| FR-002 (starting inventory) | ✅ | T007 | Anthology native; verified in playthrough |
| FR-003 (info_portions on time) | ✅ | T021, T007 | **A1 ambiguity flagged** |
| FR-004 (≥2 endings) | ✅ | T021, T022, T025 | Default + Monolith minimum |
| FR-005 (death flow) | ✅ | T022 | CreateTimeEvent kill in play_ending |
| FR-010 (soc_compat module) | ✅ | T008 | |
| FR-011 (legacy ТЧ functions export) | ✅ | T008, T010 | T010 extends with QS-1 findings |
| FR-012 (forward / stub strategy) | ✅ | T009 | make_safe_shim helper |
| FR-013 (pcall wrapper) | ✅ | T009 | |
| FR-014 (coverage log) | ✅ | T009 | on_game_start logs all SHIMS |
| FR-020 (16 locations) | ✅ | T012, T013, T014 | |
| FR-021 (level changers) | ✅ | T014 | E2E SC-021 covers |
| FR-022 (missing locations as known limit) | ✅ | T005 (QS-4), T018 (Доктор skip note) | |
| FR-023 (jump_to_level DEV cmd) | ✅ | T013 | |
| FR-030 (Сидорович) | ✅ | T015, T020 | |
| FR-031 (Барин) | ✅ | T016, T020 | |
| FR-032 (Сахаров) | ✅ | T017, T020 | |
| FR-033 (Стрелок) | ✅ | T019, T020 | |
| **(missing FR-032b Доктор)** | ⚠️ Implicit | T018, T020 | **C1 — add FR or document Доктор as story-protect-only** |
| FR-034 (NPC non-collision F1+F2) | ✅ | T020 (regression checklist) | |
| FR-035 (NPC story-protected) | ✅ | T015..T019 | 5 DLTX patches |
| FR-040 (Q1=A maps) | N/A | — | Constraint (clarify decision), not implementation |
| FR-050 (Q2=A Cordon geometry) | N/A | — | Constraint, not implementation |
| FR-060 (default Wishmaster) | ✅ | T021, T022, T025 | |
| FR-061 (Monolith) | ✅ | T021, T022, T025 | |
| FR-062 (5 additional endings) | ✅ | T021, T022, T025 | |
| FR-070 (Q3=B all 7) | ✅ | T021 | ENDINGS table 7 entries |
| FR-080 (soc_compat_story_ids.ltx) | ✅ | T026 | |
| FR-081 (reserved range 200000..299999) | ✅ | T026, T006 (verify collision-free) | |
| FR-082 (save/load preserves IDs) | ✅ | T028 | E2E SC-051 |
| FR-083 (no F1/F2 collision) | ✅ | T020, T028 | |
| FR-090 (Z_SoC scope) | N/A | — | Constraint (verified in plan.md Project Structure) |
| FR-091 (DEV_MODE gate all prints) | ✅ | T009, T013, T022, T023, T027 | All implementation tasks include DEV_MODE guard |
| FR-092 (no F0/F1/F2/F3a regression) | ✅ | T020, T028, T029 | T029 = cross-section regression suite |
| FR-093 (DEV commands) | ✅ | T013, T024, T027 | 4 commands: jump_to_level_f4, force_ending, dump_story_ids, dump_info_portions |
| FR-094 (FPS ≥30) | ✅ | T030 | Performance verification task |
| **SC-001** (≤20h playthrough) | ✅ | T007 | |
| **SC-002** (0 crashes) | ✅ | T007 | |
| **SC-003** (0 soft-locks) | ✅ | T007 | |
| **SC-004** (≤3 warnings) | ✅ | T007 | |
| **SC-005** (FPS ≥30 in 5 points) | ✅ | T007, T030 | D1 overlap with SC-092 |
| **SC-010** (30min 0 attempt-to-call) | ✅ | T011 | T1 scope ambiguity |
| **SC-011** (full playthrough ≤10 warnings) | ✅ | T011 | T1 — implicit post-T007 timing |
| **SC-012** (shim coverage) | ✅ | T011 | |
| **SC-020** (16/16 jumps) | ✅ | T014 | Partial pass per FR-022 |
| **SC-021** (10+ critical path transitions) | ✅ | T014 | |
| **SC-030** (5/5 NPCs findable) | ✅ | T020, T028 | **C2 inconsistency with Доктор conditional** |
| **SC-031** (F1+F2 non-regress) | ✅ | T020, T029 | |
| **SC-040** (default reachable) | ✅ | T025 | |
| **SC-041** (Monolith reachable) | ✅ | T025 | |
| **SC-042** (7/7 force_ending) | ✅ | T025 | |
| **SC-050** (story_ids range 100%) | ✅ | T028 | |
| **SC-051** (save/load preserves) | ✅ | T028 | |
| **SC-090** (20h zero crashes) | ✅ | T029 | |
| **SC-091** (F0/F1/F2/F3a non-regress) | ✅ | T029 | |
| **SC-092** (FPS ≥30 maintained) | ✅ | T030 | D1 overlap with SC-005 |

**Coverage rate**:
- 36 FRs total: 33 mapped + 3 N/A constraints (FR-040, FR-050, FR-090) = **100% of implementable FRs covered**.
- 18 SCs total: 18 mapped = **100% coverage**.
- 1 implicit missing FR (Доктор presence) — **C1 finding**.

## Constitution Alignment Issues

**Constitution мода (docs/roadmap.md §8)**:

| Принцип | Status |
|---------|--------|
| §8 п.1 Только в Z_SoC_1.2_Dev | ✅ All files в `mods-source/Z_SoC_1.2_Dev/` (plan.md Project Structure) |
| §8 п.2 Бэкапы вне gamedata | ✅ N/A — F4 не создаёт `.backup` |
| §8 п.3 DEV_MODE флаг | ✅ FR-091, FR-093, `DEV_F4_VERBOSE`; T009/T013/T022/T023/T027 включают guards |
| §8 п.4 Спавн через лор | ✅ FR-002 Сидорович стартовый набор = лор; shim `give_actor` forwards Anthology native quest rewards (нет F4-direct spawn) |
| §8 п.5 Один speckit = один worktree | ✅ Ветка `004-soc-storyline-port` |
| §8 п.6 Тестирование = новая игра | ✅ Все SCs assume new game (A-4); quickstart §0 prereq |
| §8 п.7 Логи >>> предположения | ✅ SC-002, SC-004, SC-010, SC-011, SC-031 — все log-based |
| §8 п.8 Мокапы — закон | ✅ N/A — F4 не UI |

**Constitution clai-helpers Principles** (`.specify/memory/constitution.md` v1.4.0):

- **Principle VI (Cross-AI Review Gate, NON-NEGOTIABLE)** — этот /speckit.analyze является gate step 1. Step 2 (≥2 external reviewers) — pending. ⏳ correctly pending, not blocking analyze itself.
- **Principle VII (Artifact Versioning)** — все 4 stage tags created: spec/clarify/plan/tasks. ✅
- Principles I-V, VIII — N/A для F4 (mod feature, not CLI infrastructure).

**No constitution violations detected.**

## Unmapped Tasks

Все 32 tasks (T001..T032) либо имеют explicit `[USx]` story label либо находятся в Setup/Foundational/Polish phase per template. **No unmapped tasks.**

## Agent Routing Validation

- ✅ Every task has `[AGENT]` tag (32/32).
- ✅ Agent tags consistent с file paths (`[BE]` Lua scripts, `[GAME]` LTX configs, `[E2E]` playtests, `[SETUP]` scaffolding, `[PERF]` measurements, `[DOC]` documentation).
- ✅ Dependency Graph section exists и valid syntax (only `→`/`+`/`,`).
- ✅ Every task ID in dependencies exists in task list (T001..T032).
- ✅ No circular dependencies (topological sort succeeded).
- ✅ Parallel Lanes table exists.
- ✅ Agent Summary table exists.
- ✅ Lane assignments match agent tags.
- ✅ `[E2E]` tasks depend on implementation tasks (T011 ← T010; T014 ← T013; T020 ← T015..T019; T025 ← T024; T028 ← T027; T007 ← all impl; T029 ← T007).
- ✅ No shared-file conflicts between different agents (multi-edit files like `soc_compat_dev.script` written sequentially by single `[BE]` agent through dependency chain).
- ⚠️ **T1 finding** — T011 implicit scope spanning pre/post T007 detected but not technically circular.

## Metrics

- **Total Requirements**: 36 FRs + 18 SCs = **54 testable requirements**
- **Total Tasks**: 32
- **Coverage % (FRs+SCs with ≥1 task)**: 51 of 54 = **94.4%** (3 N/A constraints excluded; counting them as covered → 54/54 = 100%)
- **Ambiguity count**: 2 (A1 "вовремя", A2 "большинства")
- **Duplication count**: 1 (D1 SC-005/SC-092 overlap)
- **CRITICAL count**: 0
- **HIGH count**: 0
- **MEDIUM count**: 5 (A1, A2, C1, C2, T1)
- **LOW count**: 2 (D1, L1)

## VERDICT

```yaml
verdict: PASS
reviewer: analyze
reviewed_at: 2026-05-19T08:15:00+03:00
commit: 473c41faf44251564cfe25f783f9341fe295594f
critical_count: 0
high_count: 0
medium_count: 5
low_count: 2
```

**Verdict rationale**: Zero CRITICAL findings AND zero HIGH findings. 5 MEDIUM findings are addressable through spec/task refinements but не блокируют implementation start. 2 LOW findings — cosmetic/stylistic, not material to execution.

---

## Next Actions

**File written**: `specs/004-soc-storyline-port/reviews/analyze.md`

**Verdict**: ✅ **PASS** (Principle VI gate step 1 of 2 complete)

**Top-3 findings to address** (optional, not blocking):

1. **C1 (MEDIUM)** — Add explicit FR for Доктор presence symmetric с FR-030..033.
2. **T1 (MEDIUM)** — Split T011 into T011a (30min Cordon) + T011b (post-T007 full log check) for atomic scope clarity.
3. **C2 (MEDIUM)** — Soften SC-030 to accept 4/5 partial pass if Доктор absent in Anthology (per FR-022 known limitations pattern).

**Recommended next step**: Ready for `/speckit.review` from external AIs (Codex Desktop, Antigravity, Gemini CLI, or Copilot). Need **≥2 PASS verdicts** from distinct providers before `/speckit.implement` per Constitution Principle VI.

Reviewers identify themselves by tool — `claude` (this analyze), then need 2 of {`codex`, `antigravity`, `gemini`, `copilot`}. Two reviews from the same provider count as one.
