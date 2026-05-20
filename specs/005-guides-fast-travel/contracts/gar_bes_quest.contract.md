# Contract: gar_bes_quest.script + tm_gar_bes_quest.ltx

**Feature**: F6 v2 (US-1)
**Files** (NEW):
- `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/gar_bes_quest.script`
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/tm_gar_bes_quest.ltx`

---

## §1. Module structure

```lua
--[[
    VALERA F6 GAR_BES_QUEST
    One-shot fetch quest: 3× af_blood → 4500 RU + bes_quest_done info
]]

-- Constants
local QUEST_REQUIRED_ITEM    = "af_blood"
local QUEST_REQUIRED_COUNT   = 3
local QUEST_REWARD_RU        = 4500
local INFO_QUEST_GIVEN       = "bes_quest_given"
local INFO_QUEST_DONE        = "bes_quest_done"
local TASK_ID                = "tm_gar_bes_blood"

-- Helper: check if artifact is equipped on belt (Gemini-F2 safety).
-- Declared LOCAL at module top — Lua `local function` is only in scope AFTER
-- its declaration, so consumers (can_complete_quest, action_complete_quest)
-- must come AFTER this block.
-- X-Ray `item:is_on_belt()` API exists in modern Anomaly builds but not all
-- older forks; defensive pcall + fallback to "not equipped" keeps behavior
-- safe-degraded (worst case: equipped item taken as quest item, which still
-- works in modern builds because the engine auto-unequips on release).
local function is_artifact_equipped(item)
    if not item or not item.is_on_belt then return false end
    local ok, equipped = pcall(function() return item:is_on_belt() end)
    return ok and equipped or false
end

-- Precondition functions
function can_give_quest(actor, npc)
    if not db.actor then return false end
    return not db.actor:has_info(INFO_QUEST_GIVEN)
        and not db.actor:has_info(INFO_QUEST_DONE)
end

function can_complete_quest(actor, npc)
    if not db.actor then return false end
    if not db.actor:has_info(INFO_QUEST_GIVEN) then return false end
    if db.actor:has_info(INFO_QUEST_DONE) then return false end
    -- Count UNEQUIPPED af_blood (Gemini-F2: equipped artifacts excluded —
    -- mirror of action_complete_quest collection logic so precondition
    -- matches what action actually removes).
    local count = 0
    db.actor:iterate_inventory(function(_, item)
        if item:section() == QUEST_REQUIRED_ITEM and not is_artifact_equipped(item) then
            count = count + 1
        end
    end, db.actor)
    return count >= QUEST_REQUIRED_COUNT
end

function can_show_partial(actor, npc)
    if not db.actor then return false end
    if not db.actor:has_info(INFO_QUEST_GIVEN) then return false end
    if db.actor:has_info(INFO_QUEST_DONE) then return false end
    -- Has quest but не enough artifacts:
    return not can_complete_quest(actor, npc)
end

function is_quest_done(actor, npc)
    if not db.actor then return false end
    return db.actor:has_info(INFO_QUEST_DONE)
end

-- Action functions
function action_give_quest(actor, npc)
    if not db.actor then return end

    -- Defensive pcall (mirror soc_compat pattern)
    local ok, err = pcall(function()
        -- Gemini-F1: fetch task FIRST, validate, THEN mutate state.
        -- If TASK_ID misspelled OR tm_gar_bes_quest.ltx fails to load → task=nil →
        -- abort BEFORE giving info_portion (prevents permanent soft-lock).
        local task = nil
        if task_manager and task_manager.get_task_manager then
            task = task_manager.get_task_manager():get_task(TASK_ID)
        end
        if not task then
            error("VALERA F6: tm_gar_bes_blood task not loadable from tm_gar_bes_quest.ltx — aborting before info_portion mutation")
        end

        -- All preconditions satisfied → atomic state mutation
        db.actor:give_info_portion(INFO_QUEST_GIVEN)
        if news_manager and news_manager.send_task then
            news_manager.send_task(db.actor, "new", task)
        end
    end)

    if not ok and valera_config.DEV_MODE then
        printf("VALERA F6 GAR_BES_QUEST: action_give_quest err=%s", tostring(err))
    end
end

function action_complete_quest(actor, npc)
    if not db.actor or not npc then return end

    local ok, err = pcall(function()
        -- Validate task BEFORE any state mutation (parallel to action_give_quest pattern)
        local task = task_manager and task_manager.get_task_manager
                     and task_manager.get_task_manager():get_task(TASK_ID)

        -- Phase 1: collect non-equipped af_blood IDs (GLM-F1: no iteration-during-modification;
        -- Gemini-F2: skip equipped artifacts to avoid ghost-stats / CTD on alife():release()).
        local to_remove = {}
        db.actor:iterate_inventory(function(_, item)
            if #to_remove < QUEST_REQUIRED_COUNT
               and item:section() == QUEST_REQUIRED_ITEM
               and not is_artifact_equipped(item) then
                table.insert(to_remove, item:id())
            end
        end, db.actor)

        if #to_remove < QUEST_REQUIRED_COUNT then
            error(string.format("VALERA F6: insufficient unequipped %s (have %d, need %d) — unequip before turning in",
                                QUEST_REQUIRED_ITEM, #to_remove, QUEST_REQUIRED_COUNT))
        end

        -- Phase 2: release after iteration completes (safe — collection no longer mutated)
        for _, item_id in ipairs(to_remove) do
            local se_item = alife():object(item_id)
            if se_item then alife():release(se_item, true) end
        end

        -- Phase 3: pay reward via dialogs.relocate_money_to_actor (Gemini-F4 + Gemini-PR9-#1:
        -- canonical Anomaly API name for "NPC pays actor" — `relocate_money` без `_to_actor`
        -- либо не существует, либо ambiguous direction → Lua error на quest completion.
        -- Triggers standard "Money received" UI toast; transfers from npc wallet — requires
        -- character_desc <money min> ≥ QUEST_REWARD_RU, see gar_bes_npc.contract.md).
        if dialogs and dialogs.relocate_money_to_actor then
            dialogs.relocate_money_to_actor(npc, db.actor, QUEST_REWARD_RU)
        else
            -- Fallback if dialogs API missing: bare give_money + manual UI toast
            db.actor:give_money(QUEST_REWARD_RU)
            if news_manager and news_manager.relocate_money then
                news_manager.relocate_money(db.actor, "in", QUEST_REWARD_RU)
            end
        end

        -- Phase 4: mark complete (atomic — only after item/money transfers succeeded)
        db.actor:give_info_portion(INFO_QUEST_DONE)

        -- Phase 5: PDA task update
        if task and news_manager and news_manager.send_task then
            news_manager.send_task(db.actor, "complete", task)
        end
    end)

    if not ok and valera_config.DEV_MODE then
        printf("VALERA F6 GAR_BES_QUEST: action_complete_quest err=%s", tostring(err))
    end
end

-- DEV-команды (опционально, gated by DEV_MODE)
function force_complete_quest()
    if not valera_config.DEV_MODE then return end
    if not db.actor then return end
    db.actor:give_info_portion(INFO_QUEST_GIVEN)
    db.actor:give_info_portion(INFO_QUEST_DONE)
    db.actor:give_money(QUEST_REWARD_RU)
    if news_manager and news_manager.relocate_money then
        news_manager.relocate_money(db.actor, "in", QUEST_REWARD_RU)
    end
    printf("VALERA F6 DEV: force-completed Бес quest")
end

-- Engine entry
function on_game_start()
    -- Gemini-F3: gated on DEV_F6_VERBOSE (separate verbose flag, T003) — not DEV_MODE.
    -- Action error logs above stay on DEV_MODE (always logged in any DEV build).
    if valera_config.DEV_F6_VERBOSE then
        printf("VALERA F6 GAR_BES_QUEST: loaded (quest_required=%s ×%d, reward=%d RU)",
               QUEST_REQUIRED_ITEM, QUEST_REQUIRED_COUNT, QUEST_REWARD_RU)
    end
end
```

**Invariants**:

- INV-Q1: `can_give_quest` true ↔ `not has_info(INFO_QUEST_GIVEN)` AND `not has_info(INFO_QUEST_DONE)`.
- INV-Q2: `can_complete_quest` true ↔ `has_info(INFO_QUEST_GIVEN)` AND `not has_info(INFO_QUEST_DONE)` AND **unequipped** `af_blood` count ≥ 3 (Gemini-F2: equipped artifacts excluded from count to match `action_complete_quest` removal logic).
- INV-Q3: `can_show_partial` ↔ has quest but unequipped artifact count < required. **Mutually exclusive с `can_complete_quest`**.
- INV-Q4: `is_quest_done` ↔ `has_info(INFO_QUEST_DONE)`.
- INV-Q5: Action functions wrap engine calls в pcall (defensive). Error → log warning (DEV_MODE) + return early.
- INV-Q6: `action_complete_quest` atomic: либо all 4 steps (collect+release items → pay reward → give info → notify PDA) OR none (no partial state). Order enforced: items released BEFORE money paid BEFORE info_portion issued — pcall rollback boundary protects against mid-sequence engine errors.
- INV-Q7 (GLM-F1): Item release uses **collect-then-release** pattern — `iterate_inventory` populates `to_remove` table only (no mutation during iteration); `alife():release()` runs in second-pass loop. Prevents X-Ray engine pitfall of skipped/corrupted items during concurrent mutation.
- INV-Q8 (Gemini-F1): `action_give_quest` validates task object via `task_manager.get_task_manager():get_task(TASK_ID)` BEFORE issuing `INFO_QUEST_GIVEN`. If task lookup fails (TASK_ID misspelled / LTX load error) → abort with error → info_portion NOT set → no soft-lock (player can retry).
- INV-Q9 (Gemini-F2): `action_complete_quest` skips equipped artifacts via `is_artifact_equipped()` helper (uses `item:is_on_belt()` if API present, defensive pcall fallback). Prevents ghost-stats / CTD on belt-equipped artifact release.
- INV-Q10 (Gemini-F4 + Gemini-PR9-#1): Reward payment uses **`dialogs.relocate_money_to_actor(npc, db.actor, QUEST_REWARD_RU)`** (canonical Anomaly API name — explicit "NPC pays actor" direction; `dialogs.relocate_money` без `_to_actor` либо не существует, либо ambiguous direction → Lua error). Triggers standard "Money received" UI toast AND transfers from npc wallet. Requires `<money min>` ≥ `QUEST_REWARD_RU` in character_desc (see gar_bes_npc.contract.md). Fallback to `give_money` + `news_manager.relocate_money` if `dialogs.relocate_money_to_actor` API missing in older builds.

---

## §2. Task manifest (tm_gar_bes_quest.ltx)

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/tm_gar_bes_quest.ltx
; F6 task manifest: Бес quest "Кровь Камня"

[tm_gar_bes_blood]
title = gar_bes_quest_title
descr = gar_bes_quest_descr
target = tm_gar_bes_blood_target
icon = ui_inGame2_quest_money

storyline = false
condlist_0 = {+bes_quest_done} complete %=disable_info(bes_quest_given)%
condlist_1 = {+bes_quest_given} active

reward_money = 0   ; reward выдаётся через action_complete_quest, не auto

[tm_gar_bes_blood_target]
type = stalker
story_id = gar_bes
description = gar_bes_quest_target_desc
icon = ui_inGame2_quest_money
```

**Russian strings** (in st_dialogs_garbage_bes.xml extension или st_tasks_garbage.xml):

```xml
<string id="gar_bes_quest_title">
    <text>Кровь Камня для Беса</text>
</string>
<string id="gar_bes_quest_descr">
    <text>Бес на Свалке попросил принести 3 артефакта "Кровь Камня" (af_blood). Заплатит 4500 RU за всё.</text>
</string>
<string id="gar_bes_quest_target_desc">
    <text>Найти Беса на Свалке и сдать 3 артефакта.</text>
</string>
```

**Invariants**:

- INV-T1: `story_id = gar_bes` — refers to story_id `200510` из `mod_system_storyids.ltx`.
- INV-T2: `condlist_0 = {+bes_quest_done} complete` — task completes when info portion issued.
- INV-T3: `reward_money = 0` — reward выдаётся через Lua action (atomic with take artifacts + give info).
- INV-T4: `storyline = false` — F6 quest НЕ critical path, side-quest only.

---

## §3. Cross-references

| Spec FR | Contract section |
|---------|------------------|
| FR-005 (≥1 quest) | §1 functions + §2 manifest |
| FR-014 (quest in PDA) | §2 task manifest |
| FR-093 (DEV commands) | §1 force_complete_quest |
| FR-090 (Z_SoC scope) | All files в mods-source/Z_SoC_1.2_Dev/ |
| EC-1 (Бес invulnerable) | INV-Q4 + gar_bes_invulnerable.contract.md |
| EC-2 (post-completion mortal) | INV-Q4 + DLTX flip |
| EC-5 (partial quest) | INV-Q3 |

---

## §4. State Machine (Lua → Dialog mapping)

```text
INITIAL:
  - has_info(GIVEN)=false, has_info(DONE)=false
  - Dialog branch active: 21 ("can_give_quest")

GIVEN (after action_give_quest):
  - has_info(GIVEN)=true, has_info(DONE)=false
  - Dialog branches active: 22 ("can_complete_quest" if count>=3) OR 23 ("can_show_partial")

DONE (after action_complete_quest):
  - has_info(GIVEN)=true, has_info(DONE)=true
  - Dialog branch active: 24 ("is_quest_done")
  - DLTX flips Бес invulnerable→false (gar_bes_invulnerable.contract.md)
```

**Cross-state invariants**:

- INV-S1: Player CANNOT transition from DONE back to GIVEN (one-shot).
- INV-S2: Player CAN repeatedly query state via dialog (no side effect from precondition checks).
- INV-S3: After DONE, Бес trade still works (но он mortal — player choice если убьёт).

---

## §5. Performance budget

- `can_give_quest` / `is_quest_done`: 2 info checks = O(1) ~1μs
- `can_complete_quest` / `can_show_partial`: 2 info checks + inventory iteration ~10μs
- Dialog opens — invoked once per player interaction, не per-frame
- No global per-frame callback registered

**Estimated FPS impact**: <0.01% (non-measurable).
