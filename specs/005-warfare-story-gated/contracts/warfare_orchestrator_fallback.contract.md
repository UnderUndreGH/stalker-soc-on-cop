# Contract: Lua Orchestrator Fallback (Conditional on QS-1 failure)

**Feature**: F5 — 005-warfare-story-gated
**Scope**: Lua fallback script `warfare_story_gates.script` — создаётся ТОЛЬКО если quick-scan QS-1 выявит что engine не auto-refresh `sim_avail`
**FR ref**: FR-012 (conditional), CQ4=B (lazy DLTX preferred)
**Status**: 🟡 CONDITIONAL — не создаётся если DLTX-only approach работает

---

## §0. Creation condition

**Этот файл описывает fallback-скрипт который создаётся ТОЛЬКО при выполнении условия:**

```
QS-1 result: engine does NOT auto-refresh sim_avail on level load
  after info_portion fires → CREATE warfare_story_gates.script
QS-1 result: engine DOES auto-refresh → DO NOT CREATE, DLTX-only F5
```

**Rationale** (CQ4=B): «Lazy на next level visit» — DLTX conditional syntax `{+info} true, false` должен re-evaluate при smart_terrain init на level load. Если движок это делает (expected default) → Lua не нужен. Если нет → fallback orchestrator.

---

## §1. File structure

**Path**: `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/warfare_story_gates.script`
**Estimated LOC**: ~50-80 (if created)

```lua
-- warfare_story_gates.script
-- Feature: F5 — Warfare story-gated progressive unlock
-- Purpose: FALLBACK orchestrator — forces sim_avail refresh on level load
--          ONLY exists if QS-1 reveals engine doesn't auto-refresh
-- Created: conditional per FR-012, CQ4=B
-- Dependencies: valera_config.DEV_MODE (D-1), F4 info_portions (D-3)

local dev = false -- set to valera_config.DEV_MODE at init

-- StoryRegion milestone → level mapping (mirrors StoryRegion table from data-model.md)
local STORY_REGION_GATES = {
    -- { milestone_info_portion, level_name }
    -- Populated from StoryRegion entries after QS-2 resolves info_portion names
    -- Example: { "dar_x18_done", "darkvalley" },
}

-- ProtectedSmart milestone → smart_id mapping (mirrors ProtectedSmart table)
local PROTECTED_SMART_GATES = {
    -- { protection_milestone, smart_id }
    -- Populated from ProtectedSmart entries after QS-3 resolves smart IDs
}

----------------------------------------------------------------
-- API
----------------------------------------------------------------

--- Called by engine on game start (registered via level_add)
function on_game_start()
    dev = valera_config and valera_config.DEV_MODE or false
    -- Register level-change callback
end

--- Called on level load / level change
--- Re-validates all gates against current actor info_portions
--- Idempotent — safe to call multiple times
function on_level_load()
    -- For each STORY_REGION_GATES entry:
    --   if actor has milestone_info_portion → force sim_avail on level smarts
    --   else → ensure sim_avail = false
    -- For each PROTECTED_SMART_GATES entry:
    --   if actor has protection_milestone → force sim_avail on smart
    --   else → ensure sim_avail = false
end

----------------------------------------------------------------
-- Internal helpers
----------------------------------------------------------------

--- Force-set sim_avail on a smart_terrain object
-- @param smart_id string  smart_terrain section name
-- @param avail bool       true = warfare active, false = locked
local function set_sim_avail(smart_id, avail)
    -- Implementation: use alife() + smart_terrain API
    -- or ini Override mechanism
    if dev then
        printf("[F5] warfare_story_gates: set sim_avail=%s for %s",
            tostring(avail), smart_id)
    end
end

return {
    on_game_start = on_game_start,
    on_level_load = on_level_load,
}
```

---

## §2. API

| Function | Trigger | Purpose |
|----------|---------|---------|
| `on_game_start()` | Engine callback at game init | Register `on_level_load` callback. Read DEV_MODE from valera_config. |
| `on_level_load()` | Engine callback on level change | Iterate STORY_REGION_GATES + PROTECTED_SMART_GATES. For each: check actor info_portion → set `sim_avail` on corresponding smart_terrains. |
| `set_sim_avail(smart_id, avail)` | Internal helper | Force-set sim_avail on a specific smart_terrain. DEV_MODE gated log. |

### Callback registration pattern

```lua
function on_game_start()
    -- level_add is Anthology callback registration mechanism
    level_add(function() on_level_load() end)
    -- or similar Anthology callback pattern (verify in QS-1)
end
```

### §2.5 SIMBOARD-based property modification (per Gemini-F4 HIGH fix)

If pure DLTX `sim_avail = {+info} true, false` conditional не supported (QS-1 reveals engine doesn't auto-refresh OR doesn't accept condlist for sim_avail), orchestrator MUST use Lua server-object API:

```lua
-- warfare_story_gates.script (~80-120 LOC if mandatory)
-- Resolve smart_terrain by string name → server object → modify property in-memory

-- Derived from STORY_REGION_GATES after QS-2 populates info_portion names:
-- INFO_TO_LEVELS_MAP[info_portion] = { level_name, ... }
-- Example: { dar_x18_done = {"darkvalley"}, yan_x16_done = {"yantar"} }
local INFO_TO_LEVELS_MAP = {}
for _, gate in ipairs(STORY_REGION_GATES) do
    INFO_TO_LEVELS_MAP[gate[1]] = INFO_TO_LEVELS_MAP[gate[1]] or {}
    table.insert(INFO_TO_LEVELS_MAP[gate[1]], gate[2])
end

local function unlock_region(level_name)
    if not SIMBOARD then return end  -- defensive: SIMBOARD may not exist in all Anthology builds
    local smarts_by_level = SIMBOARD.get_smarts_by_level(level_name)  -- check exact API name in Anthology (QS-1b)
    if not smarts_by_level then return end
    for _, smart in pairs(smarts_by_level) do
        if smart and smart.sim_avail ~= nil then
            smart.sim_avail = true  -- in-memory modification, not LTX
            -- per Gemini-F2 CRIT fix 2026-05-21: sim_board.script caches availability and registers smarts
            -- in population tables during se_smart_terrain:on_register(). Post-registration property modification
            -- alone is insufficient — engine ignores cached state. MUST call refresh:
            if SIMBOARD and SIMBOARD.update_smart then
                SIMBOARD.update_smart(smart)  -- Anthology may also expose SIMBOARD.reset_smart_caches() or similar
            end
            -- Alternative (if sim_board:update_smart doesn't exist or doesn't fully clear caches):
            -- monkey-patch se_smart_terrain:on_register to override sim_avail as it's read,
            -- OR clear specific cache tables (sim_board.smarts_by_id, simulation_targets) — Anthology-specific
        end
    end
    if valera_config.DEV_F5_VERBOSE then
        printf("[F5] Unlocked %d smart_terrains on %s", #smarts_by_level, level_name)
    end
end

function actor_on_info_callback(npc, info_id)
    -- per Gemini-F5 MED fix 2026-05-21: level-scoped iteration only.
    -- Iterating ALL gates on every info_portion fire causes unnecessary offline A-Life touches.
    -- Resolve info_id → target level(s), only process smarts на CURRENT level (if loaded) или target level (if currently being loaded).
    local target_levels = INFO_TO_LEVELS_MAP[info_id]
    if not target_levels then return end

    local current_level = level and level.name and level.name() or nil
    for _, lvl in ipairs(target_levels) do
        if lvl == current_level then
            unlock_region(lvl)  -- immediate refresh if on target level
        end
        -- if not on target level: lazy unlock на next level_load event (separate callback handles это)
    end
end

-- Lazy-unlock on level transition (per Gemini-F5 MED — defer offline modification)
function actor_on_first_update_callback()
    local current_level = level and level.name and level.name() or nil
    if not current_level then return end
    -- Re-evaluate all gates targeting current level if any milestone info_portion already issued
    for info_id, levels in pairs(INFO_TO_LEVELS_MAP) do
        if db.actor and db.actor:has_info(info_id) then
            for _, lvl in ipairs(levels) do
                if lvl == current_level then
                    unlock_region(lvl)
                end
            end
        end
    end
end

function on_game_start()
    dev = valera_config and valera_config.DEV_MODE or false
    RegisterScriptCallback("actor_on_info_callback", actor_on_info_callback)
    RegisterScriptCallback("actor_on_first_update", actor_on_first_update_callback)
end
```

**Note**: `RegisterScriptCallback` is Anthology's callback registration mechanism — verify exact API name in QS-1b. Alternative: `level_add` for level-load callbacks.

**Invariants**:
- INV-O7: SIMBOARD API name verified в plan-phase QS (currently assumed `SIMBOARD.get_smart_by_name(name)` and `.get_smarts_by_level(level)` — verify Anthology actually exposes these).
- INV-O8: Defensive nil-checks для SIMBOARD (older Anthology builds may differ).
- INV-O9: In-memory modification only — НЕ writes LTX (engine state, not config).
- INV-O10: actor_on_info_callback registered once at on_game_start, idempotent on multiple fires (no-op if smart already at target state).
- INV-O5 (per Gemini-F2 CRIT 2026-05-21): in-memory sim_avail modification MUST be accompanied by SIMBOARD cache refresh (`SIMBOARD.update_smart()` call OR equivalent Anthology refresh API). Without refresh, engine uses cached state from initial smart_terrain registration — unlock will appear in property but warfare logic still treats smart as locked. **QS-1 Step 5b (new) MUST verify**: SIMBOARD.update_smart() exists as API in Anthology builds being targeted; if not, alternative cache-clear mechanism must be identified before T026 can ship.
- INV-O6 (per Gemini-F5 MED 2026-05-21): `actor_on_info_callback` MUST resolve info_id → target_levels, process ONLY smarts on current OR target level. `actor_on_first_update_callback` handles deferred unlocks for non-current-level milestones. Avoid unconditional iteration of all gates на каждом info_portion fire.

---

## §3. Invariants

| ID | Invariant | Rationale |
|----|-----------|-----------|
| INV-O1 | **Idempotent** — `on_level_load()` безопасно вызывать многократно | Level change callbacks may fire more than once. Re-applying same state = no-op. |
| INV-O2 | **DEV_MODE gated logs** — все printf обёрнуты `if dev then` | FR-091: debug output only in DEV_MODE |
| INV-O3 | **Не модифицирует info_portions** — скрипт только читает `has_info_portion` | info_portion management — engine/F4 domain. F5 orchestrator only reads. |
| INV-O4 | **Не создаёт/удаляет squads** — только sim_avail toggle | Squad management — warfare_levels.script domain. F5 only controls terrain availability. |
| INV-O5 | **0 pstor** — нет постоянного состояния в скрипте | FR-020: state через info_portions (engine-managed). Скрипт stateless. |
| INV-O6 | **DLTX-декларации остаются** — скрипт не заменяет DLTX conditionals | Скрипт — дополнение к DLTX, не замена. DLTX provides default, script forces refresh. |

---

## §4. Cross-references

| Ref | Direction | Description |
|-----|-----------|-------------|
| FR-012 | spec → this | Conditional Lua orchestrator, fallback only |
| CQ4=B | spec → this | Lazy DLTX preferred; script created only if QS-1 fails |
| QS-1 | spec → this | Quick-scan: does engine auto-refresh sim_avail? Determines if this file gets created |
| FR-020 | spec → this | Save/load resilience via info_portion persistence |
| FR-091 | spec → this | DEV_MODE gated debug output |
| valera_config | dependency D-1 | DEV_MODE flag source |
| warfare_levels.script | dependency D-4 | Base warfare system (read-only reference) |
| warfare_gate_region.contract.md | sibling | Region-level DLTX (complements this fallback) |
| warfare_gate_smart.contract.md | sibling | Smart-level DLTX (complements this fallback) |

---

## §5. Conditional — creation decision flow

```text
  plan-phase quick-scan QS-1
          │
          ▼
  ┌─────────────────────────────────┐
  │ Engine auto-refreshes sim_avail │
  │ on level load after info_portion│
  │ fires?                          │
  └─────────────────────────────────┘
          │
    ┌─────┴──────┐
    │ YES        │ NO
    ▼            ▼
  DLTX-only    Create this file
  F5 (0 Lua)   warfare_story_gates.script
  → ~15-18     → ~15-18 DLTX patches
  DLTX files     + 1 Lua script (~50-80 LOC)
  → SC-002      → SC-002 with explicit
  via engine     refresh guarantee
```

**Default assumption**: engine DOES auto-refresh (QS-1 expected YES). This contract exists as safety net.

**If created**: файл попадает в `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/`. Тестируется idempotency (INV-O1) + DEV_MODE gate (INV-O2) + regression suite (FR-092).

---

## §6. Validation DEV-command contract (per GLM-F6 MEDIUM fix)

`validate_warfare_patches` (gated by `valera_config.DEV_MODE`):
- Iterate all F5-patched smart_terrain sections (compile list from WARFARE_GATES table)
- For each, query current `sim_avail` value via smart_terrain object lookup
- Report:
  - ✅ PASS — sim_avail matches expected conditional state
  - ❌ FAIL — sim_avail = default true (DLTX patch silently ignored — parse failure or wrong path)
- Log to `_appdata_/logs/xray_<user>.log` with `[F5_VALIDATE]` prefix
- Output: "F5 patches validated: X/Y PASS, Y-X FAIL — see log for details"

Invariant INV-V1: command MUST work even if Lua orchestrator (T026) skipped (i.e., pure DLTX path) — runs as standalone validation script.
INV-V2: command does NOT modify state, read-only diagnostic.
