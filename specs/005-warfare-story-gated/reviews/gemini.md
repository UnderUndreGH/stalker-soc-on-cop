# SpecKit Review: 005-warfare-story-gated

**Reviewer**: gemini
**Reviewed at**: 2026-05-20T23:18:00Z
**Commit**: 0c621b2347d700046dd5880b85b243f5f4359ee7
**Artifacts reviewed**: spec.md, plan.md, tasks.md, data-model.md, research.md, contracts/, quickstart.md

## Summary

The design's reliance on `sim_avail = false` to suppress warfare spawns is elegant in theory but introduces severe systemic risks at the X-Ray engine level. The assumption that `sim_avail` can be hijacked via DLTX condlists ignores the parser's primitive type-casting behavior. Furthermore, the Lua fallback orchestrator contract fundamentally misunderstands how `SIMBOARD` caches smart terrain properties. If implemented as written, the pure DLTX path will likely result in a permanent lock (never unlocking), and the Lua fallback will suffer from state desynchronization.

## Findings

| ID | Severity | Area | Finding | Recommendation |
|---|---|---|---|---|
| F1 | CRITICAL | Hidden Assumption | **`ini_sys:r_bool_ex()` does not parse condlists.** The entire pure-DLTX design (QS-1, FR-010) assumes `{+info} true, false` will be dynamically evaluated. `sim_avail` is read by `sim_board.script` using `r_bool_ex`, which expects a primitive "true/false/on/off" string. Passing a condlist will cause the parser to fail to cast to boolean, defaulting to `false` permanently. It will *appear* to work initially (the smart will be locked), but will NEVER unlock when the info_portion is given because it isn't being evaluated by `xr_logic`. | QS-1 Step 2 MUST verify if the engine actually unlocks the region upon receiving the info_portion. Expect this to fail. Prepare to promote the Lua Orchestrator (T026) to the primary implementation path rather than a fallback. |
| F2 | CRITICAL | Architecture | **Lua Orchestrator Fallback state desynchronization.** If T026 is activated, modifying `smart.sim_avail = true` in memory during `on_level_load` is insufficient. `sim_board.script` caches availability and registers smarts into specific population tables during `se_smart_terrain:on_register()`. Modifying the property post-registration without calling the corresponding SIMBOARD refresh functions (like `sim_board:update_smart()` or clearing internal target caches) will result in the simulation engine ignoring the unlock. | Update `warfare_orchestrator_fallback.contract.md`. The orchestrator must either hook into `se_smart_terrain:on_register()` (via monkey-patch) to override the value as it's being read, or it MUST call the appropriate `sim_board` update functions after modifying the property in memory. |
| F3 | HIGH | Edge Case | **Scripted squad defection from locked smarts.** `sim_avail = false` makes a smart terrain invalid for the simulation. If a vanilla/story quest spawns a friendly squad at a protected smart terrain (e.g., reinforcements for Bes), the newly spawned squad may immediately evaluate their current smart as invalid, pick a new target, and migrate away, breaking the quest. | QS-4 (T007) must specifically test quest events at locked smarts (e.g., trigger the bandit attack on Bes). Verify that defenders do not immediately walk away due to the smart being excluded from the simulation. |
| F4 | MEDIUM | Failure Modes | **DEV command `force_unlock_region` breaks storyline.** Using `give_info dar_x18_done` to test warfare unlock (as proposed in R-10) will trigger all associated story callbacks (spawning items, completing tasks, advancing main plot). This makes it a destructive command for testing warfare unlocking logic. | Define dedicated warfare info_portions (e.g., `warfare_unlock_darkvalley`) that are granted alongside the story milestones. The DEV command should only toggle the warfare info_portion, safely isolating warfare testing from storyline state manipulation. |
| F5 | MEDIUM | Performance | **Redundant fallback loop execution.** The Lua fallback contract iterates over all gates on `on_level_load`. If the player is on Cordon, unlocking Dark Valley smarts forces SIMBOARD to load and modify offline objects unnecessarily. While overhead is small, modifying offline objects can trigger unintended offline A-Life updates. | Optimize the Lua fallback to only process smart terrains that belong to the current level being loaded, or handle the unlock lazily when the specific smart terrain comes online. |

## Alternative approaches considered

Instead of fighting `sim_avail` and `SIMBOARD` caching, the most robust approach is to monkey-patch the target selection function within `warfare_levels.script` or `sim_board.script`. By adding a simple hook `valera_protector.is_smart_gated(smart_name)`, you can dynamically exclude specific smart terrains from warfare logic without altering their base `sim_avail` status. This preserves vanilla A-Life (mutants, generic stalkers), completely avoids serialization desyncs, and requires no DLTX parser assumptions.

## VERDICT

```yaml
verdict: CRITICAL
reviewer: gemini
reviewed_at: 2026-05-20T23:18:00Z
commit: 0c621b2347d700046dd5880b85b243f5f4359ee7
critical_count: 2
high_count: 1
medium_count: 2
low_count: 0
```