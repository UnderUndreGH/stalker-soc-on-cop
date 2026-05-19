# Contract: Endings (valera_endings.script)

**Feature**: F4 (US-5, FR-060..062, FR-070)
**File**: `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_endings.script` (NEW)

7 канонических ТЧ-эндингов dispatcher + force_ending DEV-команда. Q3=B confirmed scope.

---

## §1. Module exports

| Symbol | Type | Description |
|--------|------|-------------|
| `ENDINGS` | module-local table | 7-entry declarative endings registry |
| `CRITICAL_PATH_INFO` | module-local table | Master info_portion table для critical path (см. research R-2) |
| `play_ending` | function | Core dispatcher: проигрывает ending |
| `force_ending` | function | DEV-only: устанавливает trigger_info + вызывает play_ending |
| `list_endings` | function | Returns array of ending names — для DEV-cmd help |
| `get_known_info_portions` | function | Returns array of all known info_portion IDs (для dump_info_portions) |
| `on_game_start` | function | Engine entry-point |

---

## §2. ENDINGS table

```lua
ENDINGS = {
    -- Wishmaster default (false desire)
    wishmaster_default = {
        display_name    = "Wishmaster — ложное желание (default)",
        trigger_info    = "actor_wishmaster_default_chosen",
        completion_info = "ending_wishmaster_default_played",
        video           = "ending_wishmaster.ogm",
        fallback_text   = "Ваше желание... исполнено. Но не так, как вы хотели.\n\nВечный обман Зоны.",
        is_default      = true,
    },
    
    -- 4 false Wishmaster wishes
    wishmaster_riches = {
        display_name    = "Wishmaster — Богатство",
        trigger_info    = "actor_wishmaster_riches_chosen",
        completion_info = "ending_wishmaster_riches_played",
        video           = "ending_riches.ogm",
        fallback_text   = "Деньги материализовались... в виде ядовитой пыли.\n\nЗона не прощает жадности.",
        is_default      = false,
    },
    wishmaster_immortality = {
        display_name    = "Wishmaster — Бессмертие",
        trigger_info    = "actor_wishmaster_immortality_chosen",
        completion_info = "ending_wishmaster_immortality_played",
        video           = "ending_immortality.ogm",
        fallback_text   = "Бессмертие... в виде каменной статуи.\n\nВы видите всё. Но больше не двигаетесь.",
        is_default      = false,
    },
    wishmaster_insight = {
        display_name    = "Wishmaster — Прозрение",
        trigger_info    = "actor_wishmaster_insight_chosen",
        completion_info = "ending_wishmaster_insight_played",
        video           = "ending_insight.ogm",
        fallback_text   = "Знание ослепило вас навсегда.\n\nИстина оказалась слишком яркой.",
        is_default      = false,
    },
    wishmaster_mirror = {
        display_name    = "Wishmaster — Зеркало",
        trigger_info    = "actor_wishmaster_mirror_chosen",
        completion_info = "ending_wishmaster_mirror_played",
        video           = "ending_mirror.ogm",
        fallback_text   = "Вы стали двойником. Двойник стал вами.\n\nКто из вас настоящий?",
        is_default      = false,
    },
    
    -- Monolith ending (true но "плохой")
    monolith = {
        display_name    = "Monolith — стать частью Зоны",
        trigger_info    = "actor_finished_monolith",
        completion_info = "ending_monolith_played",
        video           = "ending_monolith.ogm",
        fallback_text   = "Вы стали частью Монолита.\n\nЗона ждала вас. Теперь вы — её часть. Навсегда.",
        is_default      = false,
    },
    
    -- True ending (Strelok wins)
    true_strelok = {
        display_name    = "True Strelok — уничтожить Монолит",
        trigger_info    = "actor_destroyed_monolith",
        completion_info = "ending_true_strelok_played",
        video           = "ending_true_strelok.ogm",
        fallback_text   = "Монолит уничтожен. Стрелок жив.\n\nЗона открывает новую главу. Но это уже другая история.",
        is_default      = false,
    },
}
```

---

## §3. play_ending function (with save-safety + pcall resilience)

**Resolved GLM-F1 (HIGH 2026-05-19)**: все critical engine calls (`give_info_portion`, `has_info`, `kill`, `news_manager.send_tip`) обёрнуты `pcall` для inconsistent-resilience parity с soc_compat. **Resolved Gemini-F3 + GLM-F2 (HIGH)**: `alife():disable_save()` блокирует save во время 5-сек timer window; `on_game_start` recovery (см. §11) перерисовывает game-over если save случился до того, как мы успели заблокировать.

```lua
local function safe_call(label, fn, ...)
    local ok, ret = pcall(fn, ...)
    if not ok then
        if valera_config.DEV_MODE then
            printf("VALERA ENDINGS: pcall err in %s — %s", label, tostring(ret))
        end
        return nil
    end
    return ret
end

function play_ending(name)
    local e = ENDINGS[name]
    if not e then
        if valera_config.DEV_MODE then
            printf("VALERA ENDINGS: unknown ending '%s'", tostring(name))
        end
        return
    end
    
    if not db.actor then return end
    
    local has_trigger = safe_call("has_info", function() return db.actor:has_info(e.trigger_info) end)
    if not has_trigger then
        if valera_config.DEV_MODE then
            printf("VALERA ENDINGS: trigger info '%s' not active, cannot play '%s'",
                   e.trigger_info, name)
        end
        return
    end
    
    -- Mark completion FIRST (so on_game_start recovery sees it — Gemini-F3 / GLM-F2 fix)
    safe_call("give_info_portion(completion)", function()
        db.actor:give_info_portion(e.completion_info)
    end)
    
    -- Block saves during 5-sec timer window (Gemini-F3 fix)
    -- alife():disable_save() гарантирует, что autosave / manual save во время cutscene
    -- не создаст битый save с completion_info active но pending kill.
    safe_call("disable_save", function()
        if alife() and alife().disable_save then alife():disable_save() end
    end)
    
    -- Display fallback text (always show as backup; video через QS-5 если есть)
    safe_call("send_tip", function()
        if news_manager and news_manager.send_tip then
            news_manager.send_tip(db.actor, e.fallback_text, nil, nil, 20000)
        end
    end)
    
    if valera_config.DEV_MODE then
        printf("VALERA ENDINGS: played '%s' → completion_info='%s' (save disabled)",
               name, e.completion_info)
    end
    
    -- Trigger game-over flow (FR-005) — kill через 5s
    CreateTimeEvent("valera_endings_gameover", "delay", 5.0, function()
        safe_call("kill_actor", function()
            if db.actor then db.actor:kill(db.actor) end
        end)
        return true
    end)
end
```

**Invariants**:

- INV-E1: Каждый ending имеет unique `trigger_info` и `completion_info`.
- INV-E2: `play_ending` no-ops если trigger_info НЕ active (защита от misuse).
- INV-E3: Game-over delay 5 сек — позволяет прочитать fallback_text.
- INV-E4: `completion_info` выдаётся **до** kill — gravely важно, чтобы статистика прохождения знала, какой ending был сыгран.

---

## §4. force_ending function (DEV-only)

```lua
function force_ending(name)
    if not valera_config.DEV_MODE then return end
    
    local e = ENDINGS[name]
    if not e then
        printf("VALERA ENDINGS force_ending: unknown name '%s'", tostring(name))
        printf("Valid endings: %s", table.concat(list_endings(), ", "))
        return
    end
    
    if not db.actor then return end
    
    -- Force trigger_info active
    db.actor:give_info_portion(e.trigger_info)
    
    printf("VALERA ENDINGS force_ending: triggered '%s' (trigger_info='%s')", name, e.trigger_info)
    
    -- Now play (normal dispatcher)
    play_ending(name)
end
```

**Usage** (DEV console):

```text
~ exec xr_effects.force_ending wishmaster_default
~ exec xr_effects.force_ending true_strelok
```

См. [dev_commands.contract.md §4](./dev_commands.contract.md) для xr_effects registration.

---

## §5. list_endings function

```lua
function list_endings()
    local names = {}
    for name, _ in pairs(ENDINGS) do
        table.insert(names, name)
    end
    table.sort(names)
    return names
end
```

**Returns**: array of 7 ending names sorted alphabetically.

---

## §6. get_known_info_portions function

Для `dump_info_portions` DEV-команды.

```lua
function get_known_info_portions()
    local list = {}
    
    -- From CRITICAL_PATH_INFO:
    for _, portion_id in pairs(CRITICAL_PATH_INFO) do
        table.insert(list, portion_id)
    end
    
    -- From ENDINGS trigger + completion:
    for _, e in pairs(ENDINGS) do
        table.insert(list, e.trigger_info)
        table.insert(list, e.completion_info)
    end
    
    return list
end
```

Returns ~25 unique info_portion IDs (8 critical path + 14 endings + extras).

---

## §7. CRITICAL_PATH_INFO table (see research R-2)

```lua
CRITICAL_PATH_INFO = {
    -- Stage 1 (Кордон/Свалка/Агропром)
    sidorovich_first_quest_taken    = "esc_sid_first_quest_given",
    sidorovich_first_quest_done     = "esc_kill_bandits_quest_kill",
    barin_found                     = "gar_barin_found",
    barin_quest_taken               = "gar_barin_quest_given",
    agroprom_pda_received           = "agr_strelok_pda",
    -- Stage 2 (Тёмная Долина/X18)
    x18_passed                      = "x18_completed",
    informer_found                  = "bar_informer_found",
    -- Stage 3 (Бар/Янтарь/X16)
    bar_arrived                     = "bar_arrived",
    sakharov_quest_taken            = "yan_sakharov_quest_given",
    brain_burner_killed             = "radar_brain_burner_killed",
    -- Stage 4 (Радар/X10/ЧАЭС)
    pripyat_arrived                 = "pri_arrived",
    strelok_cutscene_triggered      = "x10_strelok_cutscene_triggered",
    cnpp_arrived                    = "cnpp_arrived",
    -- Stage 5 (Саркофаг — endings)
    sarcophagus_entered             = "sarc_entered",
    final_choice_available          = "final_ending_choice_available",
}
```

**Quick-scan QS-2 verify**: точные имена info_portion'ов через grep в Anthology `info_*.xml`. Update mismatches.

---

## §8. Engine integration

```lua
function on_game_start()
    -- GLM-F2 / Gemini-F3 fix (2026-05-19): post-load ending recovery
    -- Если any completion_info active но game-over не наступил
    -- (save case during 5-sec timer window), re-trigger game-over.
    if db.actor then
        for name, e in pairs(ENDINGS) do
            if db.actor:has_info(e.completion_info) then
                if valera_config.DEV_MODE then
                    printf("VALERA ENDINGS: post-load recovery — ending '%s' completion_info active, replaying game-over", name)
                end
                -- Short delay to allow engine post-load settling, then kill
                CreateTimeEvent("valera_endings_recovery", "delay", 2.0, function()
                    if db.actor then db.actor:kill(db.actor) end
                    return true
                end)
                break  -- only one ending can be active
            end
        end
    end
    
    if valera_config.DEV_MODE then
        printf("VALERA ENDINGS: loaded %d endings (%s)",
               #list_endings(), table.concat(list_endings(), ", "))
    end
end
```

### §8.1. Save/load recovery semantics (GLM-F2 / Gemini-F3 resolution 2026-05-19)

**Problem**: `play_ending` issues `completion_info` first, then waits 5s via `CreateTimeEvent` to kill actor. If player saves manually OR autosave triggers in this 5s window → save persists `completion_info=true` but timer state is NOT preserved (engine save format doesn't serialize `CreateTimeEvent` timers). Load that save → player stuck с completion_info set, no kill, no game-over screen, no menu return. **Soft-lock**.

**Solution** (two-layer):

1. **Preventive**: `alife():disable_save()` immediately после `give_info_portion(completion_info)` в play_ending — блокирует save во время критического окна.
2. **Recovery**: `on_game_start` scans active endings completion_info. Если ANY active → schedule kill after 2s post-load settling. Эта safety-net handles cases где save случился BEFORE `disable_save` сработал (race condition with autosave thread).

**Acceptance**: добавляется SC к US-5: "Save/load during ending sequence completes to game-over в ≤15s after load (5s settle + 2s kill delay + ~5s game-over screen)."

---

## §9. Cross-references

| Spec FR/SC | Endings contract section |
|------------|-------------------------|
| FR-060 (default Wishmaster) | §2 wishmaster_default |
| FR-061 (Monolith) | §2 monolith |
| FR-062 (5 additional) | §2 wishmaster_riches/immortality/insight/mirror + true_strelok |
| FR-070 (Q3=B all 7) | §2 (all 7 entries) |
| SC-040 (default reachable) | §3 play_ending |
| SC-041 (Monolith reachable) | §3 play_ending |
| SC-042 (7/7 via force_ending) | §4 force_ending DEV-cmd |

---

## §10. Invariants summary

- INV-E1: ENDINGS — declarative, read-only после init.
- INV-E2: Каждый ending имеет 4 mandatory fields: display_name, trigger_info, completion_info, fallback_text.
- INV-E3: `video` — optional (если nil → используется только fallback_text).
- INV-E4: trigger_info уникален per ending (нет ambiguous endings).
- INV-E5: play_ending — pure side-effect function: даёт completion_info → показывает text/video → kill actor.
- INV-E6: force_ending — DEV-only; в production no-op.
- INV-E7: `is_default = true` только у wishmaster_default — игра идёт к нему если игрок не выбирает альтернатив.
