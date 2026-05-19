# SpecKit Review: 003-hud-bars-csstyle

**Reviewer**: glm
**Reviewed at**: 2026-05-19T00:00:00Z
**Commit**: 9fb23570c18989c85f5e3e2bec5fcc52bc93b60d
**Artifacts reviewed**: spec.md, plan.md, tasks.md, data-model.md, research.md, quickstart.md, contracts/hud.script.contract.md, contracts/ui.contract.md, contracts/resolution.contract.md, contracts/callbacks.contract.md, constitution.md

## Summary

Артефакты F3a — один из самых плотно проработанных наборов, какие я видел в мод-деве. Спека покрывает 4 user stories с acceptance scenarios, data model с инвариантами, 4 контракта, research с alternatives considered. Главная слабость — три unverified assumptions в критическом пути: (1) `item_in_slot()` работает при `slot_active_N=false` — если нет, весь US-2 мёртв; (2) `outfit:condition()` не имеет nil-guard — краш на каждый кадр при corrupt outfit; (3) level transition cleanup при `actor_on_net_destroy` + re-fire `on_game_start` не покрыт explicit таской. Все три — по одной строке кода на фикс, но до фикс должен быть verified.

## Findings

| ID | Severity | Area | Finding | Recommendation |
|---|---|---|---|---|
| F1 | HIGH | Hidden assumption | `item_in_slot(N)` behaviour when `slot_active_N = false` is the **foundational assumption** of US-2 (research R-1 line 39: "item_in_slot(N) корректно возвращает item даже для деактивированных slot-ов"). This claim has zero evidence — no X-Ray source citation, no Anomaly code reference, no empirical test. If wrong, `find_equipped_outfit` always returns nil → armor bar permanently 0% → US-2 fails completely. QS-1 verifies `IsOutfit` name but does NOT verify `item_in_slot` with inactive slot. | Add explicit verification step to T009 quick-scan: test `db.actor:item_in_slot(7)` with `slot_active_7 = false` while wearing an outfit. If returns nil — fallback to `iterate_inventory` + `is_equipped` check (rejected alternative in R-1) or activate slot 7. |
| F2 | HIGH | Failure mode | `read_armor_durability` (hud.script.contract.md:138-141) calls `outfit:condition()` without nil-check on the return value. If `condition()` returns nil (corrupt save, mod conflict, outfit class without condition method), the function propagates nil → `clamp01(nil)` → `math.max(0, math.min(1, nil))` → Lua error "compare nil with number" → crash every frame at 60Hz. data-model.md I-A3 says "returns 0" but the contract code doesn't implement this guarantee when condition() itself is nil. | Add guard: `local cond = outfit:condition(); return (cond and cond >= 0) and cond or 0` in `read_armor_durability`. One line. |
| F3 | MEDIUM | Missing edge case | Level transition: `actor_on_net_destroy` fires → `destroy_hud()` → sets `hud_instance = nil`. Then level loads → `on_game_start` re-fires → new `CreateTimeEvent`. But if old `CreateTimeEvent` fires AFTER destroy_hud but BEFORE new `on_game_start` (race in engine event queue), `start_hud()` could run with stale state. Contract INV-CB2 claims engine deduplicates CreateTimeEvent by ID, but this is unverified. No E2E task tests level transition (quickstart.md has no "change level" scenario). | Add level transition test to quickstart.md §4 or §5: travel between levels (e.g., Кордон → Агропром), verify HUD reappears correctly. Verify CreateTimeEvent dedup in T009 quick-scan. |
| F4 | MEDIUM | Logical consistency | EC-8 (base Anomaly HUD conflict) → spec FR-041 requires "no duplication" → plan R-4 defers to quick-scan → T009 QS-6 discovers positions → but no task implements the decision. T020 calibrates OFFSET_BOTTOM but doesn't include "if overlap detected → hide base indicators or shift ours". The decision tree from spec ("either hide or shift") has no implementation task. | Add a task between T020 and T021: "If QS-6 reveals overlap with base Anomaly HP/stamina indicators → implement resolution (either adjust OFFSET_* or hide base indicators via config/MCM)". Or explicitly defer to F3b with documented known issue. |
| F5 | MEDIUM | Missing edge case | `time_global()` wraparound — callbacks.contract.md:62 marks `dt < 0` guard as "optional" ("defensive, никогда не должно случиться"). But `time_global()` returns signed 32-bit ms → wraps after ~24.8 game-days. A long playthrough (5-hour SC-040 + extended sessions) easily reaches this. Negative dt causes lerp to move wrong direction (bars animate opposite). | Make the `dt < 0 → dt = 0` guard **mandatory** in T024 implementation, not optional. One line. |
| F6 | MEDIUM | Missing edge case | Near-zero bar visibility threshold — FR-034 says "at 0% → Show(false)" but doesn't define when displayed_value is "practically 0". With floating-point arithmetic, `displayed_value` can be 0.001 → `math.ceil(190 * 0.001) = 1px` visible bar. This produces a sub-pixel artifact visible as a faint line. | Add threshold constant to valera_hud_config: `BAR_HIDE_THRESHOLD = 0.01` — if `displayed_value < BAR_HIDE_THRESHOLD` → Show(false). Update Bar:UpdateValue logic accordingly. |
| F7 | MEDIUM | Failure mode | `get_hud()` called in `start_hud()` and `destroy_hud()` without nil guard. If HUD system not yet initialized (early in game load sequence), `get_hud()` could return nil → crash on `:AddDialogToRender()`. Research R-5 doesn't verify get_hud() availability at INIT_DELAY_S=2.0 timing. | Add nil guard: `local hud = get_hud(); if not hud then return end` in start_hud and destroy_hud. Two lines. |
| F8 | MEDIUM | Performance | Performance budget (research R-5: 21µs/frame) is theoretical estimate, not measured. T028 (per-frame budget verification) uses DEV_F3A_VERBOSE log throughput as proxy — but log timing ≠ actual frame time. No task uses `time_global()` markers to measure actual HUD update duration. The "21µs" claim could be off by 10x if Lua↔C++ boundary is slower than assumed. | Add `time_global()` instrumentation to T028: measure `t0 = time_global()` before Update, `t1 = time_global()` after, log `t1-t0` via DEV_F3A_VERBOSE. This gives actual µs-per-frame data. |
| F9 | LOW | Missing edge case | Scope/binoculars view — when player uses weapon scope or binoculars, the HUD layout changes. Does `GUI_on_show` fire? If yes, HUD hides (acceptable). If no, 4 bars may overlay scope reticle. Not covered in spec or quickstart. | Add one check to T026 E2E: aim down scope → verify HUD behavior (hidden or not interfering). |
| F10 | LOW | Quality | DEV_F3A_VERBOSE at 60Hz produces ~21MB/hour of logs (3600 lines/min × 100 bytes × 60 min). quickstart.md and valera_hud_config.script should warn about this to prevent disk fill on extended debug sessions. | Add comment in valera_hud_config: `-- WARNING: produces ~20MB/hour of logs at 60fps` and note in quickstart §0. |
| F11 | LOW | Stakeholder clarity | FR-005 "lerp 200мс ±50мс" refers to full 0→1 range transition. For partial changes (e.g., HP 80→85%), lerp completes in ~20ms. Stakeholders reading spec may expect every upward change to take 200ms. | Clarify in spec FR-005: "200мс for full-range (0→1) transition; proportional for partial changes". |
| F12 | LOW | Quality | `pairs(self.bars)` iteration in SoCHUD:Update — Lua table iteration order is undefined. While bars are positioned by offset_y (safe), the Update loop processes bars in nondeterministic order. Currently harmless, but if inter-bar dependencies are added later (e.g., armor affects HP display), this becomes a bug source. | Use ordered iteration: `for _, name in ipairs({"health", "armor", "stamina", "radiation"}) do local bar = self.bars[name]` — deterministic and self-documenting. |
| F13 | LOW | Logical consistency | `compute_hud_position` fallback for `device():width() == 0` is described in resolution.contract.md §5 edge case but not implemented in the pseudocode (hud.script.contract.md:149 or resolution.contract.md:37-41). | Add fallback to contract pseudocode: `if screen_w == 0 or screen_h == 0 then screen_w, screen_h = BASE_RES_W, BASE_RES_H end`. |

## Alternative approaches considered

1. **XML-defined HUD with Lua script bindings** — Anomaly supports XML layout for HUD elements. Current approach is pure-Lua UI (no XML). Pure-Lua is justified: avoids file conflicts with base Anomaly UI XML, simpler diff management, constitution §8 п.1 compliance. XML would only help for complex layouts, which 4 bars are not. Current approach is correct.

2. **Event-driven value updates instead of per-frame polling** — subscribe to health/power/radiation change events instead of reading every frame. X-Ray doesn't have native change-detection callbacks for actor stats. Delta-detection would require storing previous values anyway (equivalent to current displayed_value). Per-frame at 21µs is cheaper than engineering an event system. Current approach is correct.

3. **Dedicated outfit event listener** — `actor_on_item_take`/`actor_on_item_drop` to cache outfit reference, avoiding 14-iteration slot-loop every frame. Research R-1 rejected this (adds state management, load-save complexity). Correct rejection — 14 iterations of C++ method calls is negligible vs. the complexity of cache invalidation.

## VERDICT

```yaml
verdict: MEDIUM
reviewer: glm
reviewed_at: 2026-05-19T00:00:00Z
commit: 9fb23570c18989c85f5e3e2bec5fcc52bc93b60d
critical_count: 0
high_count: 2
medium_count: 6
low_count: 5
```
