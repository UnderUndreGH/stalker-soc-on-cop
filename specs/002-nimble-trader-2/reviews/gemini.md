# SpecKit Review: 002-nimble-trader-2

**Reviewer**: gemini
**Reviewed at**: 2026-05-18T12:00:00Z
**Commit**: db3ebc263a92473ef92041bdac43d9bfc147430f
**Artifacts reviewed**: spec.md, plan.md, tasks.md, data-model.md, quickstart.md, research.md, constitution.md

## Summary

The specification and plan are exceptionally detailed and well-aligned with the X-Ray engine constraints and Anomaly framework capabilities. However, the mechanism of dynamically spawning physical `inventory_box` objects for each order poses a significant risk to game stability over a long playthrough. Issues such as physical overlap (Z-fighting) and save bloat must be addressed before implementation proceeds.

## Findings

| ID | Severity | Area | Finding | Recommendation |
|---|---|---|---|---|
| F1 | HIGH | Performance & Logic | `T017` and `shustriy_dropbox.script` do not destroy the spawned `inventory_box` after looting. Spawning a new box for every order will pollute the level with physics objects, leading to save bloat and clutter over a long playthrough. | In `T017`, when the order is marked as picked up, set a flag to `alife():release` the box once it is empty, or reuse existing static world stashes instead of spawning new dynamic boxes. |
| F2 | HIGH | Edge Case (Physics) | `pick_drop_spot` (T011, R-8) randomly selects from 3-5 coordinates. With multiple parallel orders, the same coordinate can be selected multiple times. Spawning multiple `inventory_box` physical entities at the exact same XYZ causes X-Ray physics glitches (Z-fighting, explosive physics). | `pick_drop_spot` must exclude coordinates currently occupied by any `pending` or `ready_for_pickup` orders. |
| F3 | MEDIUM | Edge Case | `T017` and `T034` trigger order completion on `xr_motivator.on_use_callback` (when the box is *opened*). If the player opens the box but doesn't take the item, the map marker vanishes, the order is cleared, and Shustriy loses invulnerability, leaving the item behind with no quest state. | Switch to a `take_item_from_box` callback to only complete the order when the specific item is looted, or explicitly document this limitation as acceptable for v1.0. |
| F4 | MEDIUM | Code Quality | `T014` specifies `time()` + `timers[cat]` for deadline calculations. Standard Lua `time()` is OS time, which will break game-time logic and save/loads in X-Ray. | Explicitly specify `game.get_game_time()` for all deadline arithmetic and Pstor persistence. |

## Alternative approaches considered

Instead of dynamically spawning and managing `inventory_box` objects, the implementation could utilize the hundreds of pre-existing, static stashes in the world (e.g., `inv_box*`). The script could find the nearest empty static stash, place the ordered item inside, and apply the map marker. This completely avoids physics collision risks, save bloat, and the need to clean up dynamic boxes.

## VERDICT

```yaml
verdict: HIGH
reviewer: gemini
reviewed_at: 2026-05-18T12:00:00Z
commit: db3ebc263a92473ef92041bdac43d9bfc147430f
critical_count: 0
high_count: 2
medium_count: 2
low_count: 0
```
