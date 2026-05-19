# SpecKit Review: 003-hud-bars-csstyle

**Reviewer**: gemini
**Reviewed at**: 2026-05-19T00:00:00Z
**Commit**: 9fb23570c18989c85f5e3e2bec5fcc52bc93b60d
**Artifacts reviewed**: spec.md, plan.md, tasks.md, data-model.md, research.md, quickstart.md, contracts/hud.script.contract.md, contracts/ui.contract.md, contracts/resolution.contract.md, contracts/callbacks.contract.md, constitution.md

## Summary

The SpecKit provides a very detailed and thorough design for the F3a HUD feature. The use of X-Ray UI API without XML is a solid choice for reducing conflicts. However, the review reveals several critical logical inconsistencies between the spec's intent and the planned implementation, particularly regarding the radiation bar's animation logic and `nil` handling in Lua, which will lead to crashes and broken UX. The initialization flow also contains a race condition with X-Ray's inventory sync.

## Findings

| ID | Severity | Area | Finding | Recommendation |
|---|---|---|---|---|
| F1 | HIGH | Logical consistency | **Radiation animation logic is inverted.** Spec FR-005 explicitly states "рост радиации — обновление мгновенное". However, `lerp_toward` (hud.script.contract.md) uses `if current >= target then return target` for instant updates. When radiation increases (e.g., player enters an anomaly), `target > current`, which triggers the *smooth lerp* branch. Conversely, using antirad (`target < current`) will snap instantly. This completely breaks the UX goal of showing critical danger immediately. | Add an `is_inverse` flag to the `Bar` class (true for radiation). In `UpdateValue`, if `is_inverse`, flip the instant/lerp logic: `if target >= current then return target else lerp`. |
| F2 | HIGH | Failure mode | **`clamp01(nil)` causes Lua crash.** `callbacks.contract.md` specifies that if `db.actor.health == nil`, `clamp01(nil)` should treat it as 0 without crashing. But the implementation in `hud.script.contract.md` is `if v < 0...`. In Lua 5.1, comparing `nil < 0` throws an `attempt to compare number with nil` exception, crashing the game on every frame. | Update `clamp01` in `hud.script.contract.md`: `if v == nil then return 0 end` at the beginning of the function. |
| F3 | HIGH | Edge case | **Outfit initialization race condition on load.** To prevent a flash animation, `is_first_update_after_load` snaps values instantly on the first frame (data-model I-B4). However, in X-Ray, `item_in_slot` often returns `nil` for the first few frames after a save is loaded while the inventory synchronizes. The armor bar will snap to 0 on frame 1, and then on frame 2 (when the outfit is found) it will *lerp* from 0 to 100, completely defeating FR-031. | Keep `just_loaded = true` until `time_global()` has passed a certain threshold after load, or until `find_equipped_outfit` returns non-nil for the first time (if the player has an outfit). |
| F4 | HIGH | Failure mode | **Orphaned HUD instances on repeated `start_hud`.** If `start_hud()` is called while `hud_instance` already exists, a new `SoCHUD` is created and registered to `get_hud()`, but the old one is never unregistered (`RemoveDialogToRender`). This causes a memory leak and visual overlap. | Add a guard at the beginning of `start_hud()`: `if hud_instance then destroy_hud() end`. |
| F5 | HIGH | Failure mode | **`get_hud()` nil dereference.** In `destroy_hud()` (callbacks.contract.md), `get_hud():RemoveDialogToRender(...)` is called. During early initialization or engine teardown, `get_hud()` can return `nil`, leading to an `attempt to index a nil value` crash. | Add a nil check: `local hud = get_hud(); if hud then hud:RemoveDialogToRender(hud_instance) end`. |
| F6 | MEDIUM | Edge case | **HUD hiding leaves visual gaps.** If Armor or Radiation is 0%, `Show(false)` hides them (FR-034). Because `offset_y` is hardcoded (e.g., Stamina is always at `2 * (BAR_H + BAR_GAP)`), hiding Armor leaves a visible gap between HP and Stamina. The spec does not specify if the HUD should dynamically collapse upwards to close the gap. | Explicitly define the behavior. If gaps are unacceptable, `SoCHUD:Update` needs to dynamically recalculate `offset_y` for visible bars based on which ones are active. |
| F7 | MEDIUM | Hidden assumption | **Resolution change restart assumption.** `resolution.contract.md` §4 assumes changing resolution re-fires `on_game_start`. In Anomaly, changing resolution via Options re-initializes the render device but does *not* reload scripts or re-fire `on_game_start`. The HUD will remain at the old coordinates (misaligned) until the game is restarted or a save is loaded. | If live resolution changes must be supported, register the `on_screen_resolution_changed` callback (if available) or poll `device():width()` periodically to trigger a position recalculation. Otherwise, document this as a known limitation. |

## Alternative approaches considered

- **Dynamic HUD collapsing**: Instead of hardcoding `offset_y` in `Bar:Init`, `SoCHUD:Update` could iterate through visible bars and assign them sequential Y-offsets. This would elegantly solve the visual gaps issue (F6) when bars like Armor or Radiation are at 0% and hidden.

## VERDICT

```yaml
verdict: HIGH
reviewer: gemini
reviewed_at: 2026-05-19T00:00:00Z
commit: 9fb23570c18989c85f5e3e2bec5fcc52bc93b60d
critical_count: 0
high_count: 5
medium_count: 2
low_count: 0
```
