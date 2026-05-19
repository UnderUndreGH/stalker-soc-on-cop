# Contract: DEV Commands (soc_compat_dev.script)

**Feature**: F4 (FR-093)
**File**: `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/soc_compat_dev.script` (NEW)

DEV-команды для тестирования F4. Все за `valera_config.DEV_MODE` гейтом.

---

## §1. API: dump_story_ids

**Purpose**: вывод всех story_ids в reserved range `200000..299999` для аудита (US-6, SC-050).

**Signature**:

```lua
-- soc_compat_dev.dump_story_ids(actor?, npc?, params?)
-- (signature matches xr_effects callback pattern: 3 args, all optional)
```

**Behavior** (resolved Gemini-F5 / GLM-F7 performance issue 2026-05-19):

Previous version сканировал 100K IDs (200000..299999) что в X-Ray Lua-to-C++ binding overhead = 1-5 секунд freeze. **Fixed**: парсим `mod_system_storyids.ltx` для actual used IDs, итерируем только их (≤50 entries обычно).

```lua
function dump_story_ids(actor, npc, params)
    if not valera_config.DEV_MODE then return end

    printf("VALERA SOC_COMPAT story_id audit (parsed from mod_system_storyids.ltx):")

    -- Parse used IDs из DLTX-config (fast, no C++ overhead per ID)
    local ini = ini_file("mod_system_storyids.ltx")
    if not ini or not ini:section_exist("story_ids") then
        printf("VALERA SOC_COMPAT: mod_system_storyids.ltx not loadable or no [story_ids] section")
        return
    end

    local count = 0
    local n = ini:line_count("story_ids")
    for i = 0, n - 1 do
        local _, name, value = ini:r_line("story_ids", i, "", "")
        local id = tonumber(value)
        if id and id >= 200000 and id <= 299999 then
            local obj = xr_logic.story_obj_by_id(id)
            if obj then
                printf("  %d: name=%s section=%s engine_name=%s",
                       id, name, tostring(obj:section()), tostring(obj:name()))
            else
                printf("  %d: name=%s — NOT SPAWNED (LTX entry exists, no live object)", id, name)
            end
            count = count + 1
        end
    end
    printf("VALERA SOC_COMPAT audit complete: %d entries in [story_ids] range 200000..299999.", count)
end
```

**Console usage**:

```text
~ exec xr_effects.dump_story_ids
```

**Performance** (post-fix): ≤50 LTX entries × 1 `story_obj_by_id` call ≈ 0.5ms total (vs 1-5s previous). 100x improvement. No frame-time impact even при DEV invocation в gameplay.

---

## §2. API: dump_info_portions

**Purpose**: вывод активных info_portion'ов актора (US-1 SC-002 debug, US-6 SC-051).

**Behavior**:

```lua
function dump_info_portions(actor, npc, params)
    if not valera_config.DEV_MODE then return end
    if not db.actor then return end

    -- Используем CRITICAL_PATH_INFO + KNOWN_INFO_PORTIONS из valera_endings.script
    printf("VALERA SOC_COMPAT info_portions audit:")
    
    local known = valera_endings.get_known_info_portions()  -- exported function
    local active_count = 0
    for _, portion_id in ipairs(known) do
        if db.actor:has_info(portion_id) then
            printf("  + %s", portion_id)
            active_count = active_count + 1
        end
    end
    printf("VALERA SOC_COMPAT: %d/%d known portions active.", active_count, #known)
end
```

**Note**: X-Ray не предоставляет "list all active info_portions" engine API. Mы итерируем по **known set** (определён в `valera_endings.script`).

**Console usage**:

```text
~ exec xr_effects.dump_info_portions
```

---

## §3. API: jump_to_level

**Purpose**: перенос игрока на любую локацию для тестирования US-3 (SC-020).

**Behavior**:

```lua
function jump_to_level(actor, npc, params)
    if not valera_config.DEV_MODE then return end
    
    local level_name = params and params[1]
    if not level_name or type(level_name) ~= "string" then
        if valera_config.DEV_MODE then
            printf("VALERA SOC_COMPAT: jump_to_level requires level name (e.g., 'pripyat')")
        end
        return
    end
    
    -- Используем Anomaly-native xr_effects.jump_to_level (если exists)
    if xr_effects and xr_effects.jump_to_level then
        xr_effects.jump_to_level(actor or db.actor, npc, {level_name})
        if valera_config.DEV_MODE then
            printf("VALERA SOC_COMPAT: jumped to level=%s", level_name)
        end
    else
        -- Fallback: direct level.change_game_vertex
        if valera_config.DEV_MODE then
            printf("VALERA SOC_COMPAT: jump_to_level fallback (xr_effects unavailable)")
        end
        -- TODO: получить game_vertex_id для level_name через level.name_to_gvid (если есть)
        -- ИЛИ потребовать pre-defined mapping в location_manifest
    end
end
```

**Console usage**:

```text
~ exec xr_effects.jump_to_level_f4 pripyat
~ exec xr_effects.jump_to_level_f4 cnpp
```

**Note**: суффикс `_f4` чтобы не collidировать с Anthology-native `jump_to_level` (QS-7 verify).

**Quick-scan QS-7**: проверить, какой API доступен в Anomaly 1.5.3 для cross-level travel:

```powershell
Select-String -Pattern "function jump_to_level|jump_to_lvl|change_game_vertex" -Path "[ANT]/gamedata/scripts/*.script"
```

---

## §4. API: force_ending

**Purpose**: принудительный trigger одного из 7 endings (US-5 SC-042) — пропуск 12-20h playthrough для testing.

**Behavior**:

```lua
function force_ending(actor, npc, params)
    if not valera_config.DEV_MODE then return end
    
    local ending_name = params and params[1]
    if not ending_name then
        if valera_config.DEV_MODE then
            printf("VALERA SOC_COMPAT: force_ending requires name (one of: %s)",
                   table.concat(valera_endings.list_endings(), "/"))
        end
        return
    end
    
    -- Delegate в valera_endings dispatcher
    valera_endings.force_ending(ending_name)
end
```

**Console usage**:

```text
~ exec xr_effects.force_ending wishmaster_default
~ exec xr_effects.force_ending monolith
~ exec xr_effects.force_ending true_strelok
```

**7 ending names** (per [endings.contract.md](./endings.contract.md)):
- `wishmaster_default`
- `wishmaster_riches`
- `wishmaster_immortality`
- `wishmaster_insight`
- `wishmaster_mirror`
- `monolith`
- `true_strelok`

---

## §5. xr_effects registration

```lua
-- Bottom of soc_compat_dev.script:

xr_effects.dump_story_ids      = dump_story_ids
xr_effects.dump_info_portions  = dump_info_portions
xr_effects.jump_to_level_f4    = jump_to_level
xr_effects.force_ending        = force_ending

if valera_config.DEV_MODE then
    printf("VALERA SOC_COMPAT_DEV: 4 DEV-commands registered (dump_story_ids, dump_info_portions, jump_to_level_f4, force_ending)")
end
```

**Quick-scan QS-7 verify**: точный mechanism для extending `xr_effects`. Альтернатива — register через `_g.script` extension.

---

## §6. Production safety

| DEV_MODE state | Behavior |
|----------------|----------|
| `DEV_MODE = true` | Все команды работают, log выводится |
| `DEV_MODE = false` (production) | Команды no-op silently |

**No security risk**: даже если игрок узнает console-имена команд (`dump_story_ids` и т.д.), вызов в production = no-op. Никаких side effects.

**Invariant INV-DEV1**: каждая команда **первой строкой** проверяет `if not valera_config.DEV_MODE then return end`.

---

## §7. Cross-feature compatibility

DEV-команды F4 НЕ конфликтуют с DEV-командами F2:

- F2 имеет `pstor_dump_shustriy`, `force_migrate_shustriy`, etc.
- F4 имеет `dump_story_ids`, `dump_info_portions`, `jump_to_level_f4`, `force_ending`.

Имена unique. Можно вызывать в любом порядке.

---

## §8. Invariants

- INV-DEV1: Каждая команда — DEV_MODE-guarded.
- INV-DEV2: Registration через `xr_effects.<name> = function` — стандартный Anomaly pattern.
- INV-DEV3: Suffix `_f4` (для `jump_to_level`) избегает naming collision с Anthology.
- INV-DEV4: No state хранится между команд invocations (stateless).
- INV-DEV5: Параметры через `params` table (по соглашению xr_effects callbacks).
- INV-DEV6: `force_ending` delegate в `valera_endings.script` — single source of truth для ending logic.
