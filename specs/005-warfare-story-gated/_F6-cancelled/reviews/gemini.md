# SpecKit Review: 005-guides-fast-travel

**Reviewer**: gemini
**Reviewed at**: 2026-05-20T12:05:00+03:00
**Commit**: 2492461ff1348b9773ee163aafaecbbd27b4e7fe
**Artifacts reviewed**: spec.md, plan.md, tasks.md, data-model.md, contracts/gar_bes_quest.contract.md, contracts/gar_bes_dialog.contract.md

## Summary

This is a well-structured feature but it contains several X-Ray specific engine traps and logic desyncs. The most critical issues involve state corruption if an exception occurs during quest generation, and unsafe operations on equipped artifacts. Additionally, UX omissions (silent money rewards, abrupt dialog closures, containerized artifacts) will create player friction.

## Findings

| ID | Severity | Area | Finding | Recommendation |
|---|---|---|---|---|
| F1 | HIGH | State Machine | `action_give_quest` sets the `bes_quest_given` info_portion *before* fetching and sending the task via `task_manager`. If the `TASK_ID` is misspelled or the LTX fails to load, `get_task()` returns nil, causing `send_task` to throw. The `pcall` catches it, but the info_portion is already set. The player is permanently soft-locked: the dialog branch is gone, but no quest appears in the PDA. | Fetch the task object first. If it's valid, then issue the `info_portion` and call `send_task`. |
| F2 | HIGH | Engine Crash / Exploit | `can_complete_quest` and `action_complete_quest` iterate `db.actor` inventory and match `af_blood`. This includes artifacts currently equipped on the player's belt. Releasing an equipped artifact via `alife():release()` without un-equipping it first is a known cause of permanent ghost stats (radiation/health buffs stuck on player) or CTDs in X-Ray. | Add a check to ignore equipped artifacts during iteration (e.g., `not db.actor:is_on_belt(item)` if the API supports it, or check slot assignments). |
| F3 | MEDIUM | Logical Consistency | `tasks.md` T003 specifies adding `DEV_F6_VERBOSE = false` to `valera_config.script` for per-frame log throttling. However, `gar_bes_quest.contract.md` only uses the global `valera_config.DEV_MODE` for its error logs and `on_game_start`. The `DEV_F6_VERBOSE` flag is completely unused (dead code). | Either implement `DEV_F6_VERBOSE` gating in `gar_bes_quest.script` if verbose per-frame logs are added later, or remove T003 from `tasks.md`. |
| F4 | MEDIUM | UX / Feedback | `action_complete_quest` uses `db.actor:give_money(QUEST_REWARD_RU)`. In X-Ray, this silently adds money without UI feedback. Players expect a "Money received: 4500 RU" notification when completing a quest. | Use `news_manager.relocate_money(db.actor, "in", QUEST_REWARD_RU)` or the dialog script equivalent to trigger the standard UI notification. |
| F5 | MEDIUM | Edge Case | In Anomaly, players often store radioactive artifacts like `af_blood` in Lead/AAM containers to block radiation, changing their section to `af_blood_lead_box` (or similar). The quest logic strictly checks for `af_blood`. Players will be confused when Бес refuses to accept their containerized artifacts. | Document this as a known limitation in EC-4/EC-5, or expand the section check to `item:section():match("^af_blood")` to allow containerized versions (and remember to give them back empty containers if releasing the full ones!). |
| F6 | LOW | Dialog UX | All quest dialog branches (211, 221, 23, 24) end with `<next>100</next>`, which leads straight to the farewell phrase. If a player wants to trade immediately after accepting or turning in the quest, they are forced to close the entire dialog window and interact with Бес again. | Change the `<next>100</next>` tags to point back to a root phrase, or offer an explicit `<next>10</next>` branch to transition directly to trade. |

## Alternative approaches considered

Instead of a custom Lua script for quest collection, consider using Anomaly's built-in `task_manager` fetch mechanics completely (using `fetch` type tasks) which automatically handles item collection, UI updates, and container unpacking. The current manual `iterate_inventory` + `alife():release` approach reinvents the wheel and exposes the mod to edge cases (belt items, iteration crashes).

## VERDICT

```yaml
verdict: HIGH
reviewer: gemini
reviewed_at: 2026-05-20T12:05:00+03:00
commit: 2492461ff1348b9773ee163aafaecbbd27b4e7fe
critical_count: 0
high_count: 2
medium_count: 3
low_count: 1
```