# Contract: SoC Location Audio Manager (Музыка локаций)

**Feature**: F6 — 006-artifacts-zones-soc
**Scope**: Lua-скрипт для location-aware ambient/combat/stinger music management
**User Story**: US-3 — SoC Ambient Music by Location
**Related**: FR-007, FR-008, FR-009, FR-010, FR-015, FR-017, FR-019

---

## §1. Purpose / Назначение

Управление SoC-аутентичной музыкой для 18 канонических локаций: ambient-треки при загрузке уровня, combat-треки при обнаружении противника, stinger-треки при F4 storyline milestones. Non-SoC локации → Anomaly defaults (FR-015). Простой fade-out при переходе (FR-019).

---

## §2. Lua API

### Файл

```text
mods-source/Z_SoC_1.2_Dev/gamedata/scripts/soc_music_manager.script
```

### Таблицы

#### AMBIENT_MAP — 18 SoC location ambient tracks

```lua
local AMBIENT_MAP = {
    escape               = { track = "music\\ambient\\esc_day",       combat = "music\\combat\\esc_combat" },
    garbage              = { track = "music\\ambient\\gar_day",       combat = "music\\combat\\gar_combat" },
    darkvalley           = { track = "music\\ambient\\val_day",       combat = "music\\combat\\val_combat" },
    agroprom             = { track = "music\\ambient\\agr_day",       combat = "music\\combat\\agr_combat" },
    agroprom_underground = { track = "music\\ambient\\agr_ugnd",     combat = "music\\combat\\agr_ugnd_combat", disable_combat_music = true },
    yantar               = { track = "music\\ambient\\yan_day",      combat = "music\\combat\\yan_combat" },
    l04_labx18           = { track = "music\\ambient\\x18_amb",      combat = "music\\combat\\x18_combat", disable_combat_music = true },
    l06_labx16           = { track = "music\\ambient\\x16_amb",      combat = "music\\combat\\x16_combat", disable_combat_music = true },
    military             = { track = "music\\ambient\\mil_day",      combat = "music\\combat\\mil_combat" },
    dead_city            = { track = "music\\ambient\\cit_day",      combat = "music\\combat\\cit_combat" },
    rostok               = { track = "music\\ambient\\ros_day",      combat = "music\\combat\\ros_combat", safe = "music\\safe\\bar_music" },
    limansk              = { track = "music\\ambient\\lim_day",      combat = "music\\combat\\lim_combat" },
    red_forest           = { track = "music\\ambient\\red_day",      combat = "music\\combat\\red_combat" },
    pripyat              = { track = "music\\ambient\\pri_day",      combat = "music\\combat\\pri_combat" },
    stancia_1            = { track = "music\\ambient\\sta1_amb",     combat = "music\\combat\\sta1_combat" },
    stancia_2            = { track = "music\\ambient\\sta2_amb",     combat = "music\\combat\\sta2_combat" },
    generators           = { track = "music\\ambient\\gen_amb",      combat = "music\\combat\\gen_combat" },
    sarcophagus          = { track = "music\\ambient\\sar_amb",      combat = "music\\combat\\sar_combat" },
}
```

#### Combat track — dynamic lookup (per G1 finding)

Combat track is NOT a static variable. It is resolved dynamically inside `on_combat_start` from `AMBIENT_MAP[level.name()].combat`. The level is unknown at script load time — `level.name()` returns nil before engine loads a level.

```lua
-- Do NOT pre-compute combat track at script load:
-- local COMBAT_TRACK = AMBIENT_MAP[getCurrentLevel()].combat  -- BUG: nil at load time

-- Instead, resolve dynamically in on_combat_start:
-- local loc = AMBIENT_MAP[level.name()]
-- if loc and not loc.disable_combat_music then
--     play_combat_track(loc.combat)
-- end
```

#### STINGER_MAP — F4 milestone → stinger track mapping

```lua
local STINGER_MAP = {
    -- F4 milestone info_portion → SoC stinger track
    -- Exact mapping defined in f4_f6_milestone_alignment.contract.md
    esc_find_wolf            = "music\\stinger\\esc_wolf",
    esc_rescue_novice        = "music\\stinger\\esc_rescue",
    dar_x18_done             = "music\\stinger\\x18_complete",
    yan_x16_done             = "music\\stinger\\x16_complete",
    agr_duty_contact         = "music\\stinger\\agr_duty",
    mil_freedom_contact      = "music\\stinger\\mil_freedom",
    red_forest_clear         = "music\\stinger\\red_clear",
    pri_arrived              = "music\\stinger\\pri_arrive",
    sta_entered              = "music\\stinger\\sta_enter",
    -- ... full list in f4_f6_milestone_alignment.contract.md §2
}
```

> Точные info_portion names и track paths — placeholder. Verified against F4 spec in plan-phase.

### Callbacks

```lua
function on_level_load()
    -- Called on level change event
    -- Lookup AMBIENT_MAP[current_level]
    -- If found: play ambient track via engine sound_theme
    -- If not found (non-SoC): do nothing → Anomaly default plays (FR-015)
    -- Missing track file → fallback + DEV warning (INV-A5)
end

function on_combat_start()
    -- Called when combat detected on current level
    -- local loc = AMBIENT_MAP[level.name()]
    -- Only fires if loc exists (SoC location)
    -- If loc.disable_combat_music → SKIP combat track (INV-A7: underground labs)
    -- Else: play loc.combat track
    -- Non-SoC: no intervention → Anomaly combat music (INV-A4)
end

function on_combat_end()
    -- Called when combat ends
    -- Resume ambient track for current level
    -- Non-SoC: no intervention (INV-A4)
end

function on_info_portion_update(info_portion)
    -- Called when info_portion fires (F4 milestone)
    -- Lookup STINGER_MAP[info_portion]
    -- If found: play one-shot stinger (non-looping)
    -- If not found: no play + DEV warning (INV-A5)
end
```

---

## §3. Invariants

| ID | Invariant | Rationale |
|----|-----------|-----------|
| INV-A1 | AMBIENT_MAP содержит ровно 18 entries — по одной на каноническую SoC-локацию | I-LA1, I-LA2: все SoC locations покрыты ambient + combat |
| INV-A2 | Combat tracks trigger ТОЛЬКО на SoC-локациях (current_level ∈ AMBIENT_MAP) | FR-008: SoC combat style. Non-SoC → Anomaly defaults |
| INV-A3 | Stingers fire ТОЛЬКО при F4 milestone info_portion-событиях (STINGER_MAP lookup) | FR-009: story-critical stingers aligned with F4 |
| INV-A4 | Non-SoC локации → полное отсутствие вмешательства (no ambient, no combat, no stinger override) | FR-015: non-SoC locations keep Anomaly defaults |
| INV-A5 | Missing track file (ambient/combat/stinger) → fallback на Anomaly default + DEV_MODE warning через `DEV_F6_VERBOSE` | EC-2: graceful degradation, FR-017 |
| INV-A6 | Audio file existence MUST be cached during script initialization (on_game_start). No runtime file existence checks allowed in callbacks (on_level_load, on_combat_start, etc.). Cache stored as Lua table keyed by track path | EC-2: avoid disk I/O on main thread during gameplay callbacks → no micro-stutters |
| INV-A7 | Combat music MUST NOT trigger in underground laboratory locations (`agroprom_underground`, `l04_labx18`, `l06_labx16`). Ambient track continues during combat in these locations. Matches authentic SoC behavior | Horror atmosphere preservation in labs (X-18, X-16, Agroprom Underground) — original SoC design intent |

---

## §4. F4 milestone alignment table

Полная таблица info_portion → stinger track — в [f4_f6_milestone_alignment.contract.md](./f4_f6_milestone_alignment.contract.md) §2.

| F4 milestone (info_portion) | F6 stinger track | Notes |
|----------------------------|-------------------|-------|
| `esc_find_wolf` | `music\stinger\esc_wolf` * | First story beat |
| `esc_rescue_novice` | `music\stinger\esc_rescue` * | Rescue mission |
| `dar_x18_done` | `music\stinger\x18_complete` * | X-18 lab cleared |
| `yan_x16_done` | `music\stinger\x16_complete` * | X-16 lab cleared |
| `agr_duty_contact` | `music\stinger\agr_duty` * | Duty contact |
| `mil_freedom_contact` | `music\stinger\mil_freedom` * | Freedom contact |
| `red_forest_clear` | `music\stinger\red_clear` * | Red Forest |
| `pri_arrived` | `music\stinger\pri_arrive` * | Pripyat arrival |
| `sta_entered` | `music\stinger\sta_enter` * | CNPP entrance |

> \* Placeholder tracks. Full list + exact info_portion names — TBD plan-phase, verified against F4 spec.

---

## §5. Cross-references

| Ref | Direction | Description |
|-----|-----------|-------------|
| FR-007 | spec → this | SoC ambient per location |
| FR-008 | spec → this | SoC combat music |
| FR-009 | spec → this | Stinger at F4 milestones |
| FR-010 | spec → this | Safe zone ambience (rostok safe track) |
| FR-015 | spec → this | Non-SoC keep Anomaly defaults |
| FR-017 | spec → this | DEV_F6_VERBOSE debug logging |
| FR-019 | spec → this | Simple fade on level transition |
| I-LA1..I-LA7 | data-model → this | SoCLocationAudio entity invariants |
| F4 info_portions | dependency D-3 | Milestone names come from F4 storyline |
| f4_f6_milestone_alignment | sibling contract | Full stinger mapping table |
| valera_config.script | dependency F0 | DEV_F6_VERBOSE flag |

---

## §6. Quick-scan dependencies

| QS ID | Question | Impact on this contract |
|-------|----------|------------------------|
| QS-3 | Do SoC ambient .ogg files exist in Anthology baseline for all 18 locations? If NO → need porting from SoC installation. Directly fills AMBIENT_MAP track paths. |
| QS-4 | What are the exact F4 milestone info_portion names for storyline events? Directly fills STINGER_MAP keys. Placeholder names used until resolved. |
| QS-8 | Does X-Ray engine expose `on_level_load` / `on_combat_start` / `on_info_portion_update` callback hooks? If NO → need alternative hook mechanism (e.g., levelchanger callback, alife update loop). |
