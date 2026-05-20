# SpecKit Analyze: 005-warfare-story-gated

**Reviewer**: analyze (Claude self-consistency)
**Reviewed at**: 2026-05-20T19:53:00+03:00
**Commit**: 0c621b2347d700046dd5880b85b243f5f4359ee7 (uncommitted F5 working tree)
**Artifacts**: spec.md, plan.md, tasks.md, research.md, data-model.md, contracts/* (4 files), quickstart.md

---

## Findings

| ID | Category | Severity | Location(s) | Summary | Recommendation |
|----|----------|----------|-------------|---------|----------------|
| **G1** | Agent Routing | **HIGH** | tasks.md:L103 (T026 conditional) + L140 (dep `T021+...+T026 → T027`) | T026 [BE] [US2] помечен **CONDITIONAL** ("SKIP this task if QS-1 confirms pure DLTX works") но dep-graph включает T026 как mandatory prerequisite для T027. Если T026 пропускается (ожидаемый случай по CQ4=B) → T027 permanently blocked (cascade `[~]`) → US-2 acceptance не достигается. Bug в dep-graph composition with conditional tasks. | Поменять dep-line: `T021 + T022 + T023 + T024 + T025 → T027` (убрать T026). Добавить отдельный note: T026 в parallel lane, optional pass-through (если QS-1 reveals pure DLTX works → mark T026 как `[X] skipped`). ИЛИ задокументировать protocol: skipped conditional tasks treated as `[X]` for dep-resolution. |
| **F1** | Inconsistency | **MEDIUM** | plan.md:L166-190 (Project Structure) | Region-level patches `mod_simulation_objects_props_<level>.ltx` placed в `configs/scripts/<level>/` (напр. `configs/scripts/darkvalley/`), но baseline Anthology files в `configs/misc/simulation_objects_props/`. DLTX engine resolves by filename (basename match), но convention требует size-by-side placement. Same-class bug как F6 Gemini-PR9-#2 (trade path resolution). | Move region-level patches в `configs/misc/simulation_objects_props/mod_simulation_objects_props_<level>.ltx` (рядом с baseline). Smart-level patches в `configs/scripts/<level>/mod_<smart_id>.ltx` (correct — baseline в scripts/). Update plan.md §Project Structure + tasks.md T021-T025 file paths. |
| **C1** | Coverage Gap | **MEDIUM** | spec.md:L178 (EC-5) vs tasks.md (no task) | **EC-5**: "New game from save WITHOUT F5 active (e.g., older save before F5 deployed) — F5 orchestrator should re-validate current info_portions and apply correct state on first load callback." Нет explicit task в tasks.md проверяющего этот сценарий. T027 covers fresh save/load (within-F5 save chain) but не "old save before F5 deployed". | Добавить task T027b [E2E] [US2]: load pre-F5 save (если есть из main branch без F5) → verify info_portions correctly evaluated → no error spam. ИЛИ document как deferred to implement-phase manual smoke check. |
| **B1** | Ambiguity | **MEDIUM** | spec.md:FR-093 (MAY) vs tasks.md T020/T027 (rely on DEV cmds) | FR-093: "F5 **MAY** поддерживать DEV-команды: `dump_warfare_status`, `force_unlock_region`". Но tasks T020 + T027 + Independent Test описания используют `dump_warfare_status` для verification. Если FR-093 не реализован (T026 skipped per CQ4=B) → DEV cmds не существуют → tasks have alternative (visual obs / `xr_logic.story_obj_by_id()`) но это soft fallback. | Поднять FR-093 до **SHOULD** если T020/T027 reliance критичен для verification. Либо переписать tasks/scenarios чтобы primary verification = visual/story_obj_by_id, secondary = DEV cmds when present. Update SC-002 wording accordingly. |
| **D1** | Constitution | **MEDIUM** | spec.md:L82, plan.md:L82, L103 references "Principle IX" | F5 spec + plan ссылаются на "Constitution **Principle IX** (Baseline Reality Check)" multiple times. НО `.specify/memory/constitution.md` v1.4.0 имеет только Principles I-VIII — IX **proposed в F6 retrospective**, **NOT promoted to constitution yet**. F5 voluntarily applies principle — technically not violation, но documentation drift (spec asserts compliance with non-existent constitution principle). | Либо (a) promote Principle IX через `/speckit.constitution` BEFORE F5 implement (retrospective candidate finalized), либо (b) downgrade references в F5 spec/plan: "applies Principle IX *proposed* in F6 retrospective (pending promotion)". Either path closes drift. |
| **B2** | Ambiguity | **LOW** | spec.md:L6 | `**Status**: 🟡 Draft — /speckit.specify first iteration. Awaiting clarify pass.` STALE — все 4 CQ resolved (Session 2026-05-20). | Update: `🟢 Ready for /speckit.review — clarify+plan+tasks complete (CQ1-CQ4 resolved 2026-05-20).` |
| **B3** | Ambiguity | **LOW** | spec.md:L241-247 (Stage tags section) | "Stage tags (in progress)" lists `clarify/v1 ⏳`, `plan/v1 ⏳`, `tasks/v1 ⏳` — STALE. Все 4 tags существуют (verified `git tag -l "*005-warfare-story-gated*"`). | Update statuses: ✅ для spec/clarify/plan/tasks v1; ⏳ только для `implement` (still pending). |
| **B4** | Ambiguity | **LOW** | spec.md:L139, L182, L227 | Inline disclaimers: "(will refine in clarify)" (L139 US-1 Acceptance), "(mandatory, will refine in /speckit.plan)" (L182 Requirements header), "Project Structure (preliminary)" (L227). STALE — clarify+plan done. | Remove or update disclaimers. Mark sections finalized post-CQ1-CQ4. |
| **F2** | Inconsistency | **LOW** | plan.md:L5 stage-tags chain | `[spec/...] → plan/.../v1` — missing `clarify/v1` link в chain. Tasks.md L9 has full chain. | Update plan.md L5: `[spec/...] → [clarify/...] → plan/.../v1`. |
| **F3** | Inconsistency | **LOW** | tasks.md:L207 Critical Path | `T001 → T002 → T004 → T009 → T010 → T020 → T027 → T028 → T029 → T030 → T031` — claims length 11. Но T020 НЕ unlocks T027 (T020 и T027 — siblings of T028). Actual longest chain ≤10 nodes (T020 OR T027 to T028, not both sequentially). | Recompute critical path: `T001 → T002 → T004 → T009 → T010 → T020 → T028 → T029 → T030 → T031` (10 nodes) OR equivalent через T021/T027. Update length to 10. |

---

## Coverage Summary

| Requirement Key | Has Task? | Task IDs | Notes |
|-----------------|-----------|----------|-------|
| FR-001 (region-level DLTX) | ✅ | T021-T025 | OK |
| FR-002 (no override for non-progression regions) | ⚠ implicit | — | Negative requirement; verified by absence. No explicit test task. |
| FR-003 (smart-level DLTX) | ✅ | T010-T019 | OK |
| FR-004 (no touch non-critical smarts) | ⚠ implicit | — | Negative requirement; verified by absence. |
| FR-005 (F1 defense-in-depth) | ✅ | T010-T019 (contract refs) + T028 (regression) | OK |
| FR-010 (DLTX conditional syntax) | ✅ | T010-T025 (via contracts) | OK |
| FR-011 (declarative mapping) | ✅ | T010-T025 | OK |
| FR-012 (conditional Lua fallback) | ✅ | T026 CONDITIONAL | But see G1 — dep-graph composition issue |
| FR-020 (engine-delegated save/load) | ✅ | T027 (save/load scenario) | OK |
| FR-090 (only Z_SoC_1.2_Dev) | ✅ | enforced by file paths | OK |
| FR-091 (DEV_MODE gated) | ✅ | T003 (flag) + T026 (logging gate) | OK |
| FR-092 (no F0..F4 regression) | ✅ | T028 | OK |
| FR-093 (DEV-cmds MAY) | ⚠ partial | T026 (if created) | See B1 — tasks rely on optional cmds |
| FR-094 (FPS ≥30) | ✅ | T029 | OK |
| SC-001 (0 story NPCs killed 30min) | ✅ | T020 | OK |
| SC-002 (warfare active after milestone+travel) | ✅ | T027 | OK (revised criterion per CQ4=B) |
| SC-003 (save/load preserves state) | ✅ | T027 | OK |
| SC-004 (no F0..F4 regression) | ✅ | T028 | OK |
| SC-005 (FPS ≥30) | ✅ | T029 | OK |
| EC-1 (console give_info bypass) | ✅ | T020 (explicitly mentioned) | OK |
| EC-2 (multi-info idempotent) | ✅ | T020 (mentioned) | OK |
| EC-3 (save mid-combat) | ✅ | T027 (covers) | OK |
| EC-4 (pre-milestone spawn blocked) | ✅ | T027 (explicitly mentioned) | OK |
| EC-5 (old save without F5) | ❌ | — | **GAP** — see C1 |

**Coverage tally**:
- FRs: 15/15 (100%, with 2 implicit + 1 partial)
- SCs: 5/5 (100%)
- ECs: 4/5 (80%) — EC-5 missing
- US: 3/3 (100%)

---

## Constitution Alignment Issues

**clai-helpers Constitution v1.4.0**:
- ✅ Principle VI (Cross-AI Review Gate): F5 plan explicitly acknowledges; gate pending.
- ✅ Principle VII (Artifact Versioning): 4 stage tags created (spec/clarify/plan/tasks v1) — verified `git tag -l`.
- ⚠ **Principle IX (Baseline Reality Check)**: F5 voluntarily applies, but principle **NOT YET in constitution.md** (still proposed in F6 retrospective). Documentation drift — see finding **D1**. Not a violation since principle is candidate, not promoted MUST.

**Mod constitution `docs/roadmap.md §8`**:
- ✅ §8.1-8.8 all compliant per plan.md §Constitution Check (verified inline в plan.md L122-129).

**Zero blocking constitution violations.**

---

## Unmapped Tasks

All 31 tasks (T001..T031) map to at least one FR, SC, EC, or process need. **No truly orphan tasks.**

---

## Agent Routing Validation

| Check | Status | Notes |
|-------|--------|-------|
| Every task has [AGENT] tag | ✅ | All 31 tasks tagged |
| Agent ↔ file path consistency | ✅ | [GAME] for XML/LTX/DLTX; [BE] for .script; [E2E] for playtests; [PERF] for FPS; [DOC] for docs |
| Story labels correct | ✅ | Phase 1+2+5 no label; Phase 3 all [US1]; Phase 4 all [US2] |
| Dependency Graph present | ✅ | tasks.md L121 |
| Dependency syntax (→ and + only) | ✅ | No chained arrows |
| All task IDs in deps exist | ✅ | T001..T031 |
| No circular dependencies | ✅ | Topological order valid |
| Parallel Lanes table | ✅ | tasks.md L160, 9 lanes |
| Agent Summary table | ✅ | tasks.md L178, 6 agents |
| Lane ↔ agent tag match | ✅ | Consistent |
| [E2E] depends on impl (not vice versa) | ✅ | T020 ← T010-T019; T027 ← T021-T026 |
| Shared file conflicts | ✅ | Single-writer per file |
| **Conditional task composition** | ❌ | **G1 — T026 conditional + T027 dependency contradiction** |

---

## Metrics

- Total Functional Requirements (FRs): 15
- Total Success Criteria (SCs): 5
- Total Edge Cases (ECs): 5
- Total User Stories (US): 3
- Total Tasks: 31
- Coverage % (FRs with ≥1 task): 100% (15/15, with 2 implicit + 1 partial)
- Coverage % (SCs with task): 100% (5/5)
- Coverage % (ECs explicitly tested): 80% (4/5; EC-5 missing)
- Ambiguity count: 4 (B1, B2, B3, B4)
- Duplication count: 0
- Inconsistency count: 3 (F1, F2, F3)
- Coverage Gap count: 1 (C1)
- Constitution drift count: 1 (D1)
- Agent Routing issues: 1 (G1)
- CRITICAL count: 0
- HIGH count: 1 (G1)
- MEDIUM count: 4 (F1, C1, B1, D1)
- LOW count: 5 (B2, B3, B4, F2, F3)

---

## VERDICT

```yaml
verdict: MEDIUM
reviewer: analyze
reviewed_at: 2026-05-20T19:53:00+03:00
commit: 0c621b2347d700046dd5880b85b243f5f4359ee7
critical_count: 0
high_count: 1
medium_count: 4
low_count: 5
```

**Rationale**: 1 HIGH finding (G1 — T026 conditional task dependency contradiction blocks T027 if pure-DLTX scenario triggers, which is the EXPECTED case per CQ4=B). 4 MEDIUM findings: file-path convention (F1 — same-class as F6 Gemini PR9 #2), missing EC-5 coverage (C1), DEV-cmds MAY-vs-SHOULD mismatch (B1), Principle IX documentation drift (D1). 5 LOW findings — stale wording/disclaimers/critical-path miscount.

**Verdict per heuristic table**: 1 HIGH + 0 CRITICAL → **MEDIUM**. Implementation may proceed with explicit user acceptance OR fix G1 (recommended — it's a real composition issue that will trip the orchestrator).

**Comparison to F6 analyze**: F6 had 1 HIGH (C1 trade inventory gap), 3 MEDIUM. F5 has comparable severity profile (1 HIGH, 4 MEDIUM). Both feature classes show similar review yields → analyze gate functioning consistently.

**Notable**: F5 applies new Principle IX baseline check rigorously (§0 in spec) which prevented a F6-style cancellation. Principle IX practice is paying off — but ironically created its own drift issue (D1, Principle IX referenced before constitution promoted).

---

## Suggested Remediations (top 3 by impact)

### G1 (HIGH) — Fix T026 conditional dependency

**Option A** (Recommended): Remove T026 from T027 dependency

```diff
- T021 + T022 + T023 + T024 + T025 + T026 → T027
+ T021 + T022 + T023 + T024 + T025 → T027
```

Add prose: "T026 (CONDITIONAL Lua fallback) is parallel to T021-T025; if QS-1 confirms pure DLTX works → T026 skipped (mark `[X] skipped — pure DLTX confirmed by QS-1`) and T027 fires immediately after T021-T025."

**Option B**: Promote conditional skip protocol via project-wide convention in tasks-template.md (constitution-level change).

### F1 (MEDIUM) — Fix DLTX patch directory placement

```diff
- mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/darkvalley/mod_simulation_objects_props_darkvalley.ltx
+ mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/simulation_objects_props/mod_simulation_objects_props_darkvalley.ltx
```

(Same for yantar/radar/pripyat/x16/x10 region-level patches.) Smart-level patches stay в `configs/scripts/<level>/` (correct, baseline там же).

Update: plan.md §Project Structure + tasks.md T021-T025 file paths + research.md R-4 (region-level patch structure).

### C1 (MEDIUM) — Add EC-5 test task

Insert new task before T028:

```
- [ ] T027b [E2E] [US2] EC-5 backward compatibility test per [spec.md EC-5](./spec.md): Load existing save from main branch (pre-F5 deploy) → verify info_portions correctly evaluated by F5 DLTX patches → no "missing section" errors in log → warfare state correctly inferred from existing info_portions. If pre-F5 saves unavailable → manual smoke check via fresh save on F5 active branch.
```

Update T028 dep: `T020 + T027 + T027b → T028`.

---

## Next Actions

After file write, print:

- **File path**: `specs/005-warfare-story-gated/reviews/analyze.md` ← THIS report
- **Verdict**: MEDIUM (1 HIGH, 4 MEDIUM, 5 LOW)
- **Top-3 findings**:
  1. **G1 (HIGH)** — T026 conditional dependency blocks T027 if pure-DLTX scenario triggers (expected per CQ4=B)
  2. **F1 (MEDIUM)** — Region-level DLTX patches in non-standard directory (configs/scripts/ vs configs/misc/simulation_objects_props/)
  3. **C1 (MEDIUM)** — EC-5 (old save without F5) not covered by any task

- **Recommended next step**: Fix G1 (5-min edit in tasks.md) + optionally F1 (path correctness) + C1 (add EC-5 task) → re-run `/speckit.analyze` to confirm PASS → then `/speckit.review` (≥2 external AIs per Principle VI). Alternative: accept MEDIUM verdict explicitly via `/speckit.analyze --override "<reason>"` if you want to proceed knowing G1 will need manual handling during /speckit.implement.

**Would you like me to suggest concrete remediation edits for the top N issues?** (Do NOT apply automatically — explicit approval required.)
