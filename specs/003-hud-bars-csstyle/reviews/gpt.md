# SpecKit Review: 003-hud-bars-csstyle

**Reviewer**: gpt
**Reviewed at**: 2026-05-19T02:08:54Z
**Commit**: 9fb23570c18989c85f5e3e2bec5fcc52bc93b60d
**Artifacts reviewed**: spec.md, plan.md, tasks.md, data-model.md, research.md, quickstart.md, contracts/hud.script.contract.md, contracts/ui.contract.md, contracts/resolution.contract.md, contracts/callbacks.contract.md, constitution.md

## Summary

Документы сильные: scope зафиксирован, контракты подробные, manual acceptance расписан лучше среднего для X-Ray/Lua моддинга. Главная проблема — несколько требований визуально и логически конфликтуют друг с другом: "ровно 4 полоски всегда" vs `Show(false)` при 0%, generic animation direction vs radiation danger direction, and naive GUI show/hide callbacks vs nested menus. Без правок implementation может пройти часть smoke tests, но провалить базовую визуальную приёмку и edge cases.

## Findings

| ID | Severity | Area | Finding | Recommendation |
|---|---|---|---|---|
| F1 | HIGH | Logical consistency | **FR-001/SC-001 conflict with FR-034.** spec.md requires HUD MUST display exactly four bars (FR-001; SC-001 expects four bars visible after new game). But FR-034 and ui.contract.md §6 say when value is 0% the entire bar is hidden via `bg:Show(false)` + `fill:Show(false)`. New-game states often include radiation=0 and possibly no outfit/armor=0, so the HUD may show only 2 bars, directly failing the "ровно четыре" and mockup fidelity requirements. | Decide one invariant: either (A) always render four dark backgrounds and hide only `fill` at 0%, or (B) allow conditional bars and update FR-001/SC-001/mockup acceptance accordingly. For mockup fidelity, prefer A: keep bg visible, fill width=0. |
| F2 | HIGH | Logical consistency / UX | **Hybrid animation direction is wrong for radiation.** FR-005 correctly says critical losses include `рост радиации` and should update instantly. The planned helper `lerp_toward(current, target, max_delta)` treats only `target <= current` as instant and lerps upward. That makes radiation danger appear slowly and radiation recovery snap instantly — the opposite of the stated UX invariant. | Add per-bar danger direction, e.g. `instant_when = "decrease"` for HP/armor/stamina and `instant_when = "increase"` for radiation. Update data-model, contracts, and T007/T011 to encode this explicitly. |
| F3 | HIGH | Edge case / UI state | **`GUI_on_show`/`GUI_on_hide` is modeled as boolean, but game UI can be nested.** Opening inventory → trader/dialog/options can produce multiple show/hide events. A single `GUI_on_hide` may fire while another full-screen UI remains open, causing HUD to reappear over menus. The state model has no `gui_depth` counter or current-owner tracking. | Track menu depth: increment on `GUI_on_show`, decrement on `GUI_on_hide` with floor at 0; show HUD only when depth returns to 0 and actor is alive. Add rapid/nested menu test to quickstart. |
| F4 | HIGH | Failure mode / lifecycle | **Callback registration is not guarded against repeated `on_game_start`.** contracts/callbacks.contract.md assumes `on_game_start` is called once per session. In Anomaly/X-Ray mod stacks, load/reload paths and script re-init can call startup hooks more than once. Re-registering `actor_on_update` duplicates per-frame work and can call `start_hud` multiple times, causing duplicate renders or leaks. | Add module-local `callbacks_registered` and `hud_start_event_scheduled` guards. Make `start_hud()` idempotent: if an instance exists, destroy or return before creating another. Add a load-save/restart scenario to quickstart. |
| F5 | MEDIUM | Data source assumption | **The armor reader assumes "first outfit in slots 1..14" is the equipped armor.** research.md R-1 rejects inventory iteration but does not prove there cannot be multiple outfit-like slot items (helmet/backpack/exo components, companion/modded slots, artifact containers classified as outfit-like). Returning the first `IsOutfit(item)` may choose the wrong item if slot order is not semantically "equipped body armor first". | Quick-scan should identify the canonical outfit slot/API, not just `IsOutfit` name. If no stable API exists, filter by section kind/class and preferred slot order, and log which slot was chosen. |
| F6 | MEDIUM | Resolution / stakeholder clarity | **"Над счётчиком патронов" is calibrated only as a fixed bottom offset.** T020 calibrates `OFFSET_BOTTOM` on 1920×1080, but ammo counter position can vary by HUD preset, UI scale, weapon type, widescreen layout, or disabled base HUD modules. Fixed `screen_h - OFFSET_BOTTOM` may satisfy one screenshot while failing FR-006/FR-021 on another valid configuration. | Define supported HUD preset/UI scale explicitly. Capture ammo-counter bounding box if an API/XML reference exists, or add per-preset constants. At minimum, quickstart should record the tested HUD preset and UI scale as acceptance prerequisites. |
| F7 | MEDIUM | Contract inconsistency | **Hidden-state invariant disagrees with implementation contract.** data-model.md I-H3 says hidden means `is_attached_to_render == false` and "removed from render", while callbacks/hud contracts implement `hud_instance:Show(false)` only. These are different engine states: hidden-but-attached still receives lifecycle/render-stack semantics differently from removed. | Choose one model. For menu hide, prefer attached + `Show(false)` for cheap restore, then update data-model I-H3 wording. Reserve `RemoveDialogToRender` only for destroy/death. |
| F8 | MEDIUM | Failure mode | **Nil-safety is promised but not fully specified for numeric actor fields.** callbacks.contract.md says `db.actor.health == nil` should not crash, but hud.script.contract.md `clamp01(v)` pseudocode compares `v < 0`, which crashes on nil in Lua 5.1. Similar risk exists for `outfit:condition()` returning nil. | Make `clamp01` nil-safe (`if type(v) ~= "number" then return 0 end`) and wrap all engine numeric reads through it before arithmetic. |
| F9 | LOW | Testing | **Manual tests depend on hard-to-control values without fixtures.** SC-004 asks exact HP/rad percentages and SC-030 asks save with HP=50%, armor=75%, rad=20%, but quickstart gives no console/debug helper to set these deterministically. Manual testers may approximate visually and produce noisy sign-off. | Add optional DEV-only console helpers or accepted approximation ranges for setting/reading actor stats, or explicitly mark those checks as visual/manual estimates. |
| F10 | LOW | Performance | **Per-frame logging guidance underestimates operational risk.** DEV_F3A_VERBOSE logs every frame; at 60 FPS this can rapidly dominate I/O and distort the very performance being measured in T028. | In T028, use sampled logging (e.g. once per second) or aggregate counters. Warn that verbose mode invalidates FPS measurements unless throttled. |

## Alternative approaches considered

- **Always-four-shells layout**: render four stable background tracks at all times and vary only fill width/visibility. This best satisfies mockup fidelity, removes layout gaps, and avoids FR-001 vs FR-034 contradiction.
- **Depth-counted GUI state**: use a small state machine (`active`, `hidden_by_gui_depth>0`, `destroyed`) instead of bare `Show(false/true)`. This is still simple but robust against nested menus.
- **Per-bar animation policy**: model animation as data (`instant_on = increase/decrease/both`) rather than one global helper. This avoids special-case bugs for radiation and future F3d damage indicators.

## VERDICT

```yaml
verdict: HIGH
reviewer: gpt
reviewed_at: 2026-05-19T02:08:54Z
commit: 9fb23570c18989c85f5e3e2bec5fcc52bc93b60d
critical_count: 0
high_count: 4
medium_count: 4
low_count: 2
```
