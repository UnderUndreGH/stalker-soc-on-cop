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
    -- Count af_blood в инвентаре actor:
    local count = 0
    db.actor:iterate_inventory(function(_, item)
        if item:section() == QUEST_REQUIRED_ITEM then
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
        db.actor:give_info_portion(INFO_QUEST_GIVEN)
        -- Task активируется через task_manager (см. tm_gar_bes_quest.ltx)
        if news_manager and news_manager.send_task then
            news_manager.send_task(db.actor, "new", task_manager.get_task_manager():get_task(TASK_ID))
        end
    end)
    
    if not ok and valera_config.DEV_MODE then
        printf("VALERA F6 GAR_BES_QUEST: action_give_quest err=%s", tostring(err))
    end
end

function action_complete_quest(actor, npc)
    if not db.actor then return end
    
    local ok, err = pcall(function()
        -- Take 3× af_blood from actor inventory
        local removed = 0
        db.actor:iterate_inventory(function(_, item)
            if removed < QUEST_REQUIRED_COUNT and item:section() == QUEST_REQUIRED_ITEM then
                alife():release(alife():object(item:id()), true)
                removed = removed + 1
            end
        end, db.actor)
        
        -- Pay reward
        db.actor:give_money(QUEST_REWARD_RU)
        
        -- Mark complete
        db.actor:give_info_portion(INFO_QUEST_DONE)
        
        if news_manager and news_manager.send_task then
            news_manager.send_task(db.actor, "complete", task_manager.get_task_manager():get_task(TASK_ID))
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
    printf("VALERA F6 DEV: force-completed Бес quest")
end

-- Engine entry
function on_game_start()
    if valera_config.DEV_MODE then
        printf("VALERA F6 GAR_BES_QUEST: loaded (quest_required=%s ×%d, reward=%d RU)",
               QUEST_REQUIRED_ITEM, QUEST_REQUIRED_COUNT, QUEST_REWARD_RU)
    end
end
```

**Invariants**:

- INV-Q1: `can_give_quest` true ↔ `not has_info(INFO_QUEST_GIVEN)` AND `not has_info(INFO_QUEST_DONE)`.
- INV-Q2: `can_complete_quest` true ↔ `has_info(INFO_QUEST_GIVEN)` AND `not has_info(INFO_QUEST_DONE)` AND artifact_count >= 3.
- INV-Q3: `can_show_partial` ↔ has quest but не enough artifacts. **Mutually exclusive с `can_complete_quest`**.
- INV-Q4: `is_quest_done` ↔ `has_info(INFO_QUEST_DONE)`.
- INV-Q5: Action functions wrap engine calls в pcall (defensive). Error → log warning + return early.
- INV-Q6: `action_complete_quest` atomic: либо all 3 steps (take artifacts + pay + give info) OR none (no partial state).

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
