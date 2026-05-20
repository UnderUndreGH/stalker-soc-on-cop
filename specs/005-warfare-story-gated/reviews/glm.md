# SpecKit Review: 005-warfare-story-gated

**Reviewer**: glm
**Reviewed at**: 2026-05-20T23:08:00Z
**Commit**: 0c621b2347d700046dd5880b85b243f5f4359ee7
**Artifacts reviewed**: spec.md, plan.md, tasks.md, data-model.md, research.md, contracts/ (4 files), quickstart.md, constitution.md, reviews/analyze.md, reviews/gemini.md, reviews/glm.md (prior GLM review)

## Summary

Prior review cycle (Gemini CRITICAL + GLM HIGH + analyze MEDIUM) drove meaningful fixes: DLTX directory placement corrected per Gemini-F2, precedence rules added per Gemini-F3/GLM-F1, T026 conditional dependency decoupled per analyze-G1, V-PS4 revised per GLM-F2, EC-5 task T027b added per analyze-C1, FR-002 qualified per GLM-F8. Spec is in materially better shape. Remaining weakness: tasks.md filenames for region-level patches (T021-T025) diverge from the `_1_region` convention established in plan.md and contracts — breaks the documented precedence rule even though ASCII ordering saves it in practice. Secondary gap: quickstart.md pre-flight paths are stale relative to the directory/naming fixes. Tertiary: SIMBOARD API fallback chain has no verification gate.

## Findings

| ID | Severity | Area | Finding | Recommendation |
|---|---|---|---|---|
| F1 | HIGH | Logical consistency | **tasks.md T021-T025 filenames diverge from `_1_region` convention.** plan.md §Project Structure (L168-176) defines region-level patches as `mod_simulation_objects_props_<level>_1_region.ltx` and smart-level as `_2_smart.ltx`. Contracts (warfare_gate_region.contract.md §1, warfare_gate_smart.contract.md §1.5) codify `_1_region` / `_2_smart` alphabetical precedence. T010-T013 correctly use `_2_smart` suffix. But T021-T025 use bare names without suffix (e.g., T021: `mod_simulation_objects_props_darkvalley.ltx`). **Functional impact**: ASCII ordering (`.` 0x2E < `_` 0x5F) means bare name still loads before `_2_smart` — precedence technically preserved. But convention is violated, and any future contributor adding a file between bare-name and `_2_smart` would break precedence silently. | Update T021-T025 filenames to include `_1_region` suffix matching plan.md. Alternatively, if bare naming is intentional, update plan.md and contracts to drop the suffix convention and document the ASCII dot-vs-underscore precedence instead. Consistency is the invariant, not the specific suffix. |
| F2 | MEDIUM | Edge case | **quickstart.md pre-flight paths stale after Gemini-F2 directory fix.** Line 33: `configs\scripts\garbage\mod_gar_hellcar_sim.ltx` — wrong directory (should be `configs\misc\simulation_objects_props\`). Lines 30-31: region-level filenames missing `_1_region` suffix per convention (same as F1). Pre-flight check will FAIL even when implementation is correct — misleading tester into thinking files are missing. | Update quickstart.md §0 to match current plan.md file paths and naming convention. Mirror the exact paths from plan.md §Project Structure. |
| F3 | MEDIUM | Failure modes | **SIMBOARD API fallback has no verification gate.** If QS-1 reveals pure DLTX fails AND `warfare_story_gates.script` Lua fallback is activated, the orchestrator contract (warfare_orchestrator_fallback.contract.md §2.5) assumes `SIMBOARD:get_smarts_by_level()` and `SIMBOARD:get_smart_by_name()` exist in Anthology. INV-O7 says "verified в plan-phase QS" but no QS item (QS-1..QS-5) actually checks SIMBOARD API existence. If SIMBOARD doesn't expose these methods, BOTH primary (DLTX) and fallback (Lua) paths fail simultaneously — no viable implementation remains. | Add QS-1b or extend QS-1 Step 5: verify SIMBOARD API surface in Anthology's `warfare_levels.script` and related scripts. Specifically: (a) does `SIMBOARD` global exist, (b) does it expose smart lookup by name/level, (c) can smart properties be modified in-memory? Record result alongside QS-1. If SIMBOARD unavailable → fallback contract needs alternative approach (direct alife() object iteration). |
| F4 | MEDIUM | Hidden assumption | **Quest-spawned squads vs sim_avail=false interaction untested.** sim_avail=false blocks A-Life simulation spawns, but SoC storyline quests sometimes spawn friendly/escort squads via `xr_spawner` or direct `alife():create()` at quest NPC locations. If such a quest spawns a squad at a smart_terrain where F5 set sim_avail=false, the spawn may silently fail — breaking quest progression. spec.md Known side-effects (L82-86) acknowledges mutant/patrol blocking but doesn't address quest-scripted spawns. | QS-4 (T007) should include a check: identify any SoC quests that spawn squads at F5-protected smart_terrains (grep `alife():create` + smart_terrain IDs from QS-3 in F4 quest configs). If found, test whether sim_avail=false blocks direct alife():create (unlikely — that bypasses simulation — but worth confirming). Document as non-issue or add to edge cases. |
| F5 | MEDIUM | Hidden assumption | **Агропром story NPCs missing from ProtectedSmart enumeration.** spec.md D-5 table (L128, deferred to plan-phase QS-3) lists NPCs for Кордон/Свалка/Бар/Янтарь/Радар/Тёмная Долина/Припять. No Агропром NPCs mentioned. SoC storyline includes Крот (Mole) at Агропром — key quest NPC for underground/lab storyline. Агропром is warfare-active (not a StoryRegion per V-SR4 — it's not in the StoryRegion table). If Крот has a smart_terrain, F5 needs to protect it. | QS-3 (T006) enumeration should explicitly include Агропром level. Grep `[ANT]/configs/scripts/agroprom/` for story NPC sections. If Крот or other SoC story NPCs exist on Агропром with smart_terrains — add to ProtectedSmart table and create corresponding DLTX patch task. If Агропром NPCs don't use smart_terrains (placed via custom spawn) — document as non-applicable. |
| F6 | MEDIUM | Stakeholder clarity | **research.md R-5 template still uses old directory path.** research.md L152-159 shows smart-level patch template in `configs/scripts/garbage/`. This contradicts Gemini-F2 CRIT fix (all patches in `configs/misc/simulation_objects_props/`). While contracts and plan.md were updated, research.md was not. Future reader seeing R-5 gets wrong guidance. | Update research.md R-5 template to show `configs/misc/simulation_objects_props/mod_simulation_objects_props_garbage_2_smart.ltx` path. Keep R-5 as historical record of alternatives considered, but mark old path as "SUPERSEDED per Gemini-F2". |
| F7 | LOW | Logical consistency | **ProtectedSmart entries for radar/darkvalley/pripyat — different threat model but no explicit DLTX patch tasks.** data-model.md ProtectedSmart table lists `rad_smart_terrain_*` (radar/Стрелок), `val_smart_terrain_*` (darkvalley NPC), `pri_smart_terrain_*` (pripyat NPC). V-PS4 was revised to allow these for post-unlock protection. But tasks.md Phase 3 only creates patches for escape/garbage/bar/yantar (T010-T013). No task creates smart-level patches for radar/darkvalley/pripyat NPCs. If these entries are intentional → missing tasks. If they're aspirational → data-model table should note "optional, depends on QS-3 findings". | Clarify: either (a) add tasks for radar/darkvalley/pripyat smart-level patches (T019 covers "additional patches if QS-3 reveals >9 NPCs" but doesn't explicitly list these regions), or (b) mark data-model.md entries as "conditional on QS-3 — may be handled by region-level protection alone post-unlock". |
| F8 | LOW | Performance | **QS-1 server-object persistence scenario (GLM-F7 from prior review) partially addressed but not fully.** Prior GLM-F7 flagged pre-existing squad plans. research.md R-1 Secondary risk now mentions: "smart_terrain server objects могут persist в saved game state". T004 Step 3 was added to verify server-object persistence. Good. But Step 3 only checks cached state — doesn't verify what happens to squads ALREADY ASSIGNED to a smart_terrain before sim_avail flips to false. If warfare_levels.script scheduled a squad to spawn at darkvalley_smart_1 on game start (before F5 gates activate), does that scheduled spawn honor sim_avail=false? | Extend T004 Step 4 (Gemini-F5 "verify ALL spawn activity blocked") to also check: with a fresh game where darkvalley has sim_avail=false from start, observe 5 min — confirm no pre-scheduled squads appear. If warfare_levels.script assigns squads at game_init time (before sim_avail gates read), there's a race condition. Unlikely but worth the 2-min check. |
| F9 | LOW | Missing edge case | **F1 invulnerable + F5 sim_avail=false + quest npc_must_alive check interaction.** Some SoC quests check `npc:alive()` as precondition. If an F5-protected NPC's smart_terrain has sim_avail=false, and a quest script checks whether the smart_terrain is "active" before proceeding (not checking NPC directly), the quest could stall. This is speculative — depends on quest implementation details. | Flag for QS-4 (T007) observation: when testing locked smarts, check quest dialogue availability for NPCs at those smarts. If quest dialog works → non-issue. If not → sim_avail=false needs quest-specific exemptions. |

## Alternative approaches considered

1. **Warfare-level exclusion array over sim_avail manipulation.** Gemini suggested inspecting `warfare_levels.script` for a native region-locking variable (exclusion list or active-level array). This remains unexplored. If warfare_levels.script has something like `disabled_levels = {}` or `excluded_smarts = {}`, appending to it dynamically would be cleaner than overriding sim_avail (which affects all A-Life, not just warfare). The spec should at least document why this was rejected (QS-1 could check for such a variable).

2. **Per-NPC sim_avail override via NPC custom_data rather than smart_terrain config.** Instead of overriding the smart_terrain's sim_avail, attach a per-NPC flag that prevents warfare from targeting that NPC's location. This would be more surgical but requires understanding how warfare_levels.script selects targets — another QS-1 sub-check.

## Prior review fix verification

| Prior finding | Status | Verified in |
|---|---|---|
| Gemini-F2 CRIT (wrong directory) | ✅ Fixed | plan.md L166-186, tasks T010-T013 descriptions reference correct path |
| Gemini-F3 HIGH (DLTX precedence) | ✅ Fixed | Contracts §1.5, plan.md uses `_1_region`/`_2_smart` suffix |
| GLM-F1 HIGH (merge conflict) | ✅ Fixed | Precedence rule documented in both region + smart contracts |
| GLM-F2 HIGH (V-PS4 violation) | ✅ Fixed | V-PS4 revised in data-model.md L143-147 |
| Analyze-G1 HIGH (T026 dep) | ✅ Fixed | tasks.md L146: T026 decoupled from T027 |
| Analyze-C1 MEDIUM (EC-5 missing) | ✅ Fixed | T027b added in tasks.md L110 |
| GLM-F8 MEDIUM (FR-002 ambiguity) | ✅ Fixed | spec.md FR-002 revised with "region-level" qualifier |
| Analyze-D1 MEDIUM (Principle IX drift) | ⚠ Partial | spec.md L12-14 now says "pending promotion" but still labels it "Principle IX" (not "proposed Principle IX") in multiple locations |
| Analyze-B2 LOW (stale status) | ✅ Fixed | spec.md L6 updated to 🟢 |
| Analyze-B3 LOW (stale stage tags) | ✅ Fixed | spec.md L252-257 updated |

## VERDICT

```yaml
verdict: MEDIUM
reviewer: glm
reviewed_at: "2026-05-20T23:08:00Z"
commit: 0c621b2347d700046dd5880b85b243f5f4359ee7
critical_count: 0
high_count: 1
medium_count: 5
low_count: 3
```

**Rationale**: Prior review cycle fixed the major architectural issues. Remaining HIGH (F1) is a filename convention inconsistency — functionally non-breaking due to ASCII ordering but violates documented contract. Five MEDIUMs: stale quickstart paths (F2), unverified SIMBOARD fallback chain (F3), quest-spawn interaction assumption (F4), missing Агропром NPC enumeration (F5), stale research.md template (F6). No CRITICAL — architecture is sound. All findings addressable with targeted edits, no rework needed.

**Comparison to prior GLM review**: prior verdict was HIGH (2 HIGH + 6 MEDIUM). Both HIGHs fixed. Current profile is flatter — 1 HIGH + 5 MEDIUM — reflecting that the big structural gaps are closed and remaining issues are consistency/documentation/verification gaps. Spec is implementable after addressing F1-F3.
