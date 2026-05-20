# SpecKit Review: 005-guides-fast-travel

**Reviewer**: glm
**Reviewed at**: 2026-05-20T12:00:00+03:00
**Commit**: 2492461ff1348b9773ee163aafaecbbd27b4e7fe
**Artifacts reviewed**: spec.md, plan.md, tasks.md, data-model.md, research.md, contracts/ (4 files), quickstart.md, reviews/analyze.md

## Summary

Well-scoped, well-documented S/M feature. The scope-reduction after Anthology native finding was the right call — avoids reinventing a working system. The strongest aspect is cross-document traceability (every FR maps to tasks, every task references contracts). The headline weakness is a **latent crash risk** in the quest completion logic (modifying inventory during iteration) and an **unverified economy assumption** (NPC wallet sufficiency for quest reward). Both are fixable pre-implement with minor contract/script adjustments.

## Findings

| ID | Severity | Area | Finding | Recommendation |
|---|---|---|---|---|
| F1 | HIGH | Failure mode | `action_complete_quest` in gar_bes_quest.contract.md:83-89 calls `alife():release()` inside `db.actor:iterate_inventory()`. Modifying a collection during iteration is a known X-Ray engine pitfall — can cause skipped items (quest completes but only 2/3 artifacts removed), silent inventory corruption, or CTD. The pcall wrapper catches errors but doesn't prevent partial state. | Collect item IDs into a table during iteration, then release after iteration completes. ~5 LOC change in contract §1 `action_complete_quest`. |
| F2 | HIGH | Hidden assumption | character_desc `<money min="2000" max="5000" infinitive="0"/>` — quest reward is 4500 RU. If NPC wallet rolls low (e.g., 2000 RU), `db.actor:give_money(4500)` may give partial or fail silently (X-Ray behavior varies by build). No invariant or test covers this. | Either (a) set `infinitive="1"` (infinite money, standard for static traders in Anomaly — Сидорович uses this), or (b) lower reward to ≤2000 RU, or (c) explicitly verify NPC has sufficient money before `give_money()` call. Option (a) is simplest and matches Anomaly trader conventions. |
| F3 | MEDIUM | Edge case | Post-quest, Бес is mortal (DLTX flips invulnerable→false) but still has `combat_ignore_cond = always` (gar_bes.ltx:75). combat_ignore prevents Бес from initiating/replying to combat, but doesn't prevent NPCs from attacking him. Result: mortal + defenseless = guaranteed death if bandits/mutants path near his position. EC-7 (surrounded by bandits) only considers invulnerable state. | Either (a) remove combat_ignore after quest done (DLTX conditional), or (b) document this as intentional design ("Бес dies without player intervention post-quest = realistic"), or (c) keep invulnerable forever (simpler, but contradicts spec EC-2). Recommend (b) with explicit note in quickstart edge cases. |
| F4 | MEDIUM | Hidden assumption | Quest requires 3× af_blood. QS-3 verifies existence but not spawn frequency. In Anomaly, artifact spawn rates are configurable via `items_settings.ltx` and can be very low on certain maps. If af_blood doesn't spawn on Свалка/Кордон in sufficient numbers, quest becomes soft-locked. Research R-3 mentions alternatives but no concrete fallback logic in T016. | Add fallback logic in gar_bes_quest.script: if QS-3 finds af_blood unavailable, switch to next artifact from priority list (af_stone_blood → af_thorn → af_medusa). Or add a task dependency: T006 output explicitly gates T016 QUEST_REQUIRED_ITEM constant. |
| F5 | MEDIUM | Inconsistency | plan.md:89 says "7 новых файлов + 2 edits", but tasks.md:29 says "9 new files, 2 edits" and Project Structure in plan.md:78-88 lists 9 new files. The 7 vs 9 discrepancy is plan.md Summary vs detailed Project Structure. | Update plan.md:89 to say "9 new files + 2 edits" to match Project Structure and tasks.md. |
| F6 | LOW | Underspecification | data-model.md I-T3 states "Restockable items reset every 2 game-days (standard Anomaly trader cycle)." No task explicitly configures restock timing. trade_garbage_bes.ltx (T026) description lists items/quantities but doesn't mention restock schedule. | Add `supply_refresh` or equivalent section reference in T026 task description, or note that Anomaly default restock timing applies without explicit config. |
| F7 | LOW | Underspecification | analyze.md findings C1 (trade inventory task gap) and C2 (missing 2h burn-in) appear resolved in current commit — T026 and T024b are present. However, the analyze.md file itself hasn't been updated to reflect resolution. Its VERDICT still says MEDIUM with rationale referencing these as open issues. | Either re-run `/speckit.analyze` to update verdict, or add a note in analyze.md that C1 and C2 were addressed in commit 2492461f. Current state creates confusion for gate-keepers. |
| F8 | LOW | Alternative approach | Quest item collection uses Lua `alife():release()` + `give_money()`. An alternative: use X-Ray's built-in `dialogs.relocate_item_n` action in dialog XML (engine-native, handles inventory modification safely). Current Lua approach gives more control but introduces the iteration-modification risk (F1). | Consider whether `dialogs.relocate_item_n` can replace the manual inventory iteration. If it can, F1 becomes moot. If not (e.g., need dynamic count), document why Lua approach is necessary. |

## Alternative approaches considered

1. **`dialogs.relocate_item_n` vs manual Lua iteration** (F8 above) — worth weighing. Engine-native action avoids the crash risk entirely. The Lua approach was chosen for parity with F2 (Шустрый) pattern, but Шустрый may not have had the same iteration-during-modification issue depending on implementation. If F2 already safely handles this case, the current approach is fine — just needs the collect-then-release fix from F1.

## VERDICT

```yaml
verdict: MEDIUM
reviewer: glm
reviewed_at: 2026-05-20T12:00:00+03:00
commit: 2492461ff1348b9773ee163aafaecbbd27b4e7fe
critical_count: 0
high_count: 2
medium_count: 3
low_count: 3
```
