# Research: F6 — SoC Total Conversion Overlay (меню/музыка/загрузки/UI под ТЧ)

**Feature**: 006-artifacts-zones-soc
**Phase**: 0 (Outline & Research)
**Last updated**: 2026-05-23

---

## Цель

Закрыть все архитектурные unknowns из F6 spec Technical Context, зафиксировать решения с обоснованием. Decisions + Rationale + Alternatives considered. Quick-scan items (QS-*) — non-blocking уточнения на implement-фазе, defaults зафиксированы.

---

## Dependency Table

| ID | Dependency | Source | Status | Notes |
|----|-----------|--------|--------|-------|
| D-1 | Anomaly main menu XML layout location | Engine | ⏳ QS-1 | Need path + structure |
| D-2 | DLTX XML override mechanism for menus | Engine | ✅ Known | Standard DLTX pattern |
| D-3 | Loading screen texture naming convention | Engine | ⏳ QS-2 | Need per-level texture names |
| D-4 | Engine ambient music API (`xr_sound` or equiv) | Engine | ⏳ QS-3 | Callback-based? Direct? |
| D-5 | Combat state detection API | Engine | ⏳ QS-4 | `on_combat_start` / `on_combat_end` |
| D-6 | MCM category registration mechanism | MCM mod | ⏳ QS-5 | How categories register |
| D-7 | UI sound descriptor file location | Engine | ⏳ QS-6 | Path + DLTX override pattern |
| D-8 | SoC source audio files from Anthology baseline | Anthology | ⏳ QS-7 | Enumerate available tracks |
| D-9 | `level_name` → engine internal name mapping (18 locs) | Engine | ⏳ QS-8 | Full mapping table |
| D-10 | `valera_config.script` DEV_MODE extension | F0 | ✅ Exists | Add `DEV_F6_VERBOSE` flag |
| D-11 | F4 storyline milestone info_portions | F4 | ✅ Exists | Music trigger alignment |
| D-12 | F5 warfare system (hidden toggle) | F5 | ✅ Exists | Menu toggle hidden, system active |
| D-13 | Audio format compat (.ogg sample rate) | Engine | ✅ Assumed | Both SoC and Anomaly use .ogg |
| D-14 | MCM UI rendering hooks | MCM mod | ⏳ QS-5 | Category show/hide API |
| D-15 | Engine music manager vs Lua script boundary | Engine | ⏳ QS-3 | Where engine stops, Lua starts |

---

## R-1: Menu system approach — XML/LTX override for main menu (FR-001, FR-003)

**Проблема**: Заменить Anomaly main menu на SoC-style (background, button layout, no mode selection).

**Decision**: DLTX XML override for main menu layout. Anomaly uses `ui/scripts/ui_mm_main.ltx` (or similar XML descriptor). DLTX patch replaces background texture reference + restructures button layout (New Game / Load / Settings / Quit — SoC order).

```ini
; mod_ui_mm_main.ltx (DLTX patch)
; F6: SoC-style main menu

![background]
texture = ui\ui_mm_soc_main_bg

![button_new_game]
; Direct start — skip mode selection
```

**Rationale**:

- **Non-destructive** — DLTX override, original file untouched. Revert = remove patch.
- **Config-time only** — no per-frame Lua, zero FPS impact.
- **Precedent** — Anomaly mods routinely override menu XML via DLTX.

**Alternatives considered**:

- **Lua script replacing entire menu**: **Rejected** — 200+ LOC for what a config change does. Hard to maintain across engine updates.
- **Full XML replacement (not DLTX)**: **Rejected** — destructive, breaks on Anthology updates. DLTX merge is safer.

**Quick-scan dependency**: QS-1 — verify exact Anomaly main menu XML location and DLTX override mechanism.

---

## R-2: Main menu music — Lua callback with engine fallback (FR-002)

**Проблема**: SoC main theme music plays on loop at main menu.

**Decision**: Lua script `valera_menu_music.script` using `xr_sound` API. On main menu enter → play SoC theme on loop. On game start / menu exit → stop.

```lua
-- valera_menu_music.script (pseudocode)
local soc_theme = "music\\soc_main_theme"

function on_main_menu_on()
    xr_sound.set_music(soc_theme, true) -- true = loop
end

function on_main_menu_off()
    xr_sound.stop_music()
end

function on_game_start()
    RegisterScriptCallback("on_main_menu_on", on_main_menu_on)
    RegisterScriptCallback("on_main_menu_off", on_main_menu_off)
end
```

**Rationale**:

- **Callback-driven** — engine fires `on_main_menu_on`/`off` natively. No polling.
- **Loop control** — Lua gives precise play/stop/loop control.
- **Fallback** — if `xr_sound` API unavailable, engine music config in LTX as backup.

**Alternatives considered**:

- **Engine music config** (`music_theme = ...` in LTX): **Rejected** — limited loop control, no dynamic stop on menu exit. But kept as fallback.
- **SoundDef override via DLTX**: **Rejected** — menu music isn't a sound descriptor, it's a managed track.

**Quick-scan dependency**: QS-3 — verify `xr_sound` or equivalent API exists and supports looped playback.

---

## R-3: Loading screen approach — DLTX texture override per level (FR-005, FR-006)

**Проблема**: Loading screens show SoC-era artwork per location, no Anomaly branding/tips.

**Decision**: DLTX override for loading screen texture references. Anomaly maps level_name → loading texture via config. F6 patches this mapping to SoC textures.

```ini
; mod_ui_loading_screens.ltx (DLTX patch)
; F6: SoC loading screens per location

![loading_screen_escape]
texture = ui\ui_load_soc_escape

![loading_screen_garbage]
texture = ui\ui_load_soc_garbage

; ... for each of 18 SoC locations
```

**Rationale**:

- **Pure config** — texture swap, no Lua, no code.
- **Per-location granularity** — each SoC location gets its own SoC artwork.
- **Non-SoC locations untouched** — Zaton/Jupiter/CoP Pripyat keep Anomaly defaults (EC-4).

**Alternatives considered**:

- **Lua script intercepting level load**: **Rejected** — texture swap shouldn't need runtime code. Config-time is sufficient.
- **Direct texture file replacement**: **Rejected** — destructive, breaks if Anthology updates textures.

**Quick-scan dependency**: QS-2 — verify loading screen texture naming convention and exact DLTX override path.

---

## R-4: Ambient music system — Lua script with location callback (FR-007, FR-010)

**Проблема**: Each of 18 SoC locations plays authentic SoC ambient soundtrack. Non-SoC locations keep Anomaly defaults.

**Decision**: Lua script `valera_ambient_music.script` with `on_level_load` callback. Maps `level_name` → ambient `.ogg` track. If level not in table → do nothing (Anomaly default plays).

```lua
-- valera_ambient_music.script (pseudocode)
local AMBIENT_MAP = {
    escape      = "music\\soc_ambient_escape",
    garbage     = "music\\soc_ambient_garbage",
    darkvalley  = "music\\soc_ambient_darkvalley",
    agroprom    = "music\\soc_ambient_agroprom",
    yantar      = "music\\soc_ambient_yantar",
    -- ... 18 entries total (QS-8 for full mapping)
}

function on_level_load()
    local level = level.name()
    local track = AMBIENT_MAP[level]
    if track then
        xr_sound.play_ambient(track, true) -- true = loop
    end
    -- else: Anomaly engine default plays, no intervention
end

function on_game_start()
    RegisterScriptCallback("on_level_load", on_level_load)
end
```

**Rationale**:

- **Declarative table** — easy to audit, easy to extend. 18 entries = ~20 LOC data + ~10 LOC logic.
- **Non-SoC safe** — levels not in table are untouched. CoP maps keep Anomaly music (EC-4, FR-015).
- **Engine-managed playback** — Lua only triggers, engine handles decode/decode/mix. No per-frame code.

**Alternatives considered**:

- **Engine music manager override** (config-only): **Rejected** — Anomaly's ambient music system is less flexible than a Lua table. Can't easily do per-level conditional logic.
- **Per-level LTX music config**: **Rejected** — 18 separate config files vs one Lua table. More files, harder to audit.

**Quick-scan dependencies**: QS-3 (engine API), QS-8 (full level_name mapping).

---

## R-5: Combat music triggers — Lua callback on combat state (FR-008)

**Проблема**: Combat triggers SoC-style combat music tracks.

**Decision**: Lua callback on combat state change. Hook `on_combat_start` / `on_combat_end` (or equivalent). Play SoC combat track on start, resume ambient on end.

```lua
-- In valera_ambient_music.script (extended)
local COMBAT_TRACK = "music\\soc_combat_generic"

function on_combat_start()
    local level = level.name()
    if AMBIENT_MAP[level] then -- only SoC locations
        xr_sound.set_music(COMBAT_TRACK, true)
    end
end

function on_combat_end()
    on_level_load() -- resume ambient for current level
end
```

**Rationale**:

- **Event-driven** — no polling. Engine fires callback on state transition.
- **SoC-location-only** — combat music only plays on SoC maps. CoP maps keep Anomaly combat music.
- **Same script** — combat logic lives in `valera_ambient_music.script`. No extra file.

**Alternatives considered**:

- **Per-location combat tracks** (different track per location): **Deferred** — SoC used ~2-3 combat tracks shared across locations. Start with one generic track, extend if needed.
- **Engine combat music config**: **Rejected** — same reason as R-4, less flexible than Lua.

**Quick-scan dependency**: QS-4 — verify combat state detection API exists (`on_combat_start`/`on_combat_end` or equivalent callbacks).

---

## R-6: Story stinger music — F4 milestone integration (FR-009)

**Проблема**: Story-critical moments (F4 milestones) trigger SoC stinger/dramatic music.

**Decision**: F4 info_portion callbacks trigger stinger playback via `valera_ambient_music.script`. When F4 quest fires milestone info_portion → F6 callback detects it → plays stinger.

```lua
-- In valera_ambient_music.script (extended)
local STINGER_MAP = {
    dar_x18_done          = "music\\soc_stinger_x18",
    yan_x16_done          = "music\\soc_stinger_x16",
    rad_brain_burner_killed = "music\\soc_stinger_brain",
    pri_arrived           = "music\\soc_stinger_pripyat",
    -- ... aligned with F4 milestones (D-11)
}

function on_info_portion_update(info_id)
    local stinger = STINGER_MAP[info_id]
    if stinger then
        xr_sound.play_stinger(stinger)
    end
end
```

**Rationale**:

- **Decoupled from F4** — F6 only reads info_portions, doesn't modify F4 scripts.
- **Declarative** — milestone → stinger mapping in table, easy audit.
- **Stinger = one-shot** — plays once, doesn't loop. Resumes ambient after.

**Alternatives considered**:

- **F4 script directly calls F6**: **Rejected** — creates F4→F6 dependency. F6 should observe, not be called.
- **Quest script callbacks per-quest**: **Rejected** — 18+ callbacks vs one table. More code, harder to maintain.

**Quick-scan dependency**: D-11 (F4 milestones list).

---

## R-7: MCM category hiding — pure Lua on MCM init (FR-011, FR-012)

**Проблема**: MCM shows ~50+ option groups. F6 needs to show only SoC-relevant ones.

**Decision**: Pure Lua script `valera_mcm_filter.script` that hides non-whitelisted categories on MCM init. Whitelist defined as static table. No DLTX file is used — DLTX patches are parsed once at engine load time and cannot be dynamically toggled at runtime, which makes them incompatible with the "Advanced" restore toggle (R-13).

```lua
-- valera_mcm_filter.script (pseudocode)
local SOC_WHITELIST = {
    "hud",          -- F3a HUD settings
    "audio",        -- Sound volume etc
    "controls",     -- Keybinds
    "gameplay",     -- Basic gameplay
    "valera_f6",    -- F6 own settings
    -- ... QS-5 enumerates full list
}

function on_mcm_load()
    local show_all = mcm.get("valera_f6_show_anomaly_ui")
    if show_all then
        return -- show everything, no filtering
    end
    for _, cat in ipairs(mcm.get_all_categories()) do
        if not is_whitelisted(cat.id) then
            cat.visible = false
        end
    end
end
```

**Rationale**:

- **Whitelist = deny-by-default** — anything not listed is hidden. Safe stance (FR-011).
- **Config untouched** — hidden categories still exist in config. Other mods still work (FR-012, EC-3).
- **Reversible** — MCM "Advanced" toggle (R-13) can re-show everything.
- **Pure Lua** — no DLTX file needed. DLTX patches are load-time-only and cannot be undone dynamically, making them incompatible with the runtime restore toggle.

**Alternatives considered**:

- **Blacklist** (hide specific categories): **Rejected** — fragile. New Anomaly update adds category → it shows. Whitelist is future-proof.
- **Delete MCM config entries**: **Rejected** — breaks mod compatibility (FR-012). Hide from UI only.
- **DLTX override of MCM config**: **Rejected** — DLTX patches are parsed once at engine load time. They cannot be dynamically undone at runtime, making them fundamentally incompatible with the "Advanced" toggle (R-13) that restores hidden Anomaly UI elements. Pure Lua is the only mechanism that supports both hiding AND dynamic restoration.

**Quick-scan dependency**: QS-5 — verify MCM category registration and hiding mechanism.

---

## R-8: UI sound replacement — DLTX override for sound descriptors (FR-013)

**Проблема**: UI sounds (clicks, PDA beep, quest notification) should be SoC-era.

**Decision**: DLTX override for UI sound descriptors. Anomaly defines UI sounds in config files (sound descriptors). F6 patches these to point to SoC sound files.

```ini
; mod_ui_sounds.ltx (DLTX patch)
; F6: SoC UI sound effects

![snd_ui_click]
path = sounds\soc_ui\click

![snd_ui_pda_open]
path = sounds\soc_ui\pda_beep

![snd_ui_quest_update]
path = sounds\soc_ui\quest_notification

; ... etc
```

**Rationale**:

- **Pure config** — sound descriptor swap, zero Lua.
- **Non-destructive** — DLTX, original descriptors untouched.
- **Atomic** — one DLTX file covers all UI sounds.

**Alternatives considered**:

- **Lua script intercepting UI events**: **Rejected** — over-engineering. Sound descriptors are config-time.
- **Direct sound file replacement**: **Rejected** — destructive, breaks on Anthology updates.

**Quick-scan dependency**: QS-6 — verify UI sound descriptor file location and exact override pattern.

---

## R-9: Game mode hiding — XML menu override (FR-003, FR-004)

**Проблема**: "New Game" must skip mode selection (Warfare/Survival toggles). Go directly to SoC storyline.

**Decision**: XML menu override that removes mode-selection screen elements. "New Game" button wired directly to SoC storyline start (bypassing mode selection entirely).

```ini
; In mod_ui_mm_main.ltx (DLTX patch, extends R-1)
; F6: Remove mode selection — New Game starts SoC storyline directly

![button_new_game]
action = ui_mm_new_game_soc  -- direct start, no mode screen

; Mode selection buttons: removed from layout
```

**Rationale**:

- **Menu-level** — mode selection is a UI element, not a game mechanic. Remove the screen, not the backend.
- **F5 coexistence** — warfare system stays active underneath (D-12). Only the toggle is hidden.
- **Survival mode** — if active by default, remains active. Hidden from player view.

**Alternatives considered**:

- **Lua script intercepting "New Game" click**: **Rejected** — UI flow should be config-driven, not scripted.
- **Disable Warfare/Survival in engine config**: **Rejected** — breaks F5 (warfare must stay active).

---

## R-10: Asset source strategy — Anthology-bundled first (EC-2, Assumptions)

**Проблема**: Where do SoC textures/audio come from? Original SoC install vs Anthology port?

**Decision**: Prefer Anthology-bundled assets. Anthology already ported many SoC assets (textures, portraits, some audio). For anything missing, port from original SoC installation.

**Priority order**:

1. **Anthology 2.0 bundled assets** — already in the modpack, tested, correct format.
2. **SoC original port** — extract from SoC Gamedata, convert if needed.
3. **Fallback to Anomaly default** — if neither available (EC-2). Log warning if `DEV_F6_VERBOSE`.

**Rationale**:

- **Anthology = tested baseline** — assets already work with Anomaly engine. Less risk.
- **Avoid duplication** — if Anthology already has the SoC menu bg, don't re-port.
- **Fallback chain** — missing asset → Anomaly default → no crash.

**Quick-scan dependency**: QS-7 — enumerate SoC source audio files available from Anthology baseline.

---

## R-11: Non-SoC location handling — Anomaly defaults preserved (EC-4, FR-015)

**Проблема**: CoP maps (Zaton, Jupiter, CoP Pripyat) have no SoC equivalent. What does F6 do?

**Decision**: Keep Anomaly defaults for all non-SoC locations. `AMBIENT_MAP` table in `valera_ambient_music.script` only contains SoC entries. If `level.name()` not in table → do nothing, Anomaly engine plays its default.

**Rationale**:

- **Zero risk** — non-SoC locations completely untouched. No regressions possible.
- **Consistent with spec** — FR-015 explicitly requires this.
- **Simple mental model** — SoC locations = F6 handles. Everything else = Anomaly handles.

**Alternatives considered**:

- **Silence** (no music on CoP maps): **Rejected** — worse than Anomaly default. Player gets dead air.
- **SoC ambient on CoP maps too**: **Rejected** — breaks immersion. Zaton is not Cordon.

---

## R-12: DEV_MODE gating — DEV_F6_VERBOSE flag (FR-017)

**Проблема**: Debug logging for missing assets/audio during development.

**Decision**: `DEV_F6_VERBOSE` boolean flag in `valera_config.script`. When enabled, F6 scripts log:
- Missing ambient track for a level
- Missing loading screen texture
- Missing UI sound file
- MCM category whitelist misses

```lua
-- In valera_config.script
DEV_F6_VERBOSE = true  -- only in dev builds

-- In valera_ambient_music.script
function on_level_load()
    local level = level.name()
    local track = AMBIENT_MAP[level]
    if not track and valera_config.DEV_F6_VERBOSE then
        printf("VALERA F6: no ambient mapping for level [%s]", level)
    end
    -- ...
end
```

**Rationale**:

- **Same pattern as F4/F5** — DEV_MODE gates for debug output. Consistent across features.
- **Zero overhead in release** — flag = false → all log calls short-circuit.
- **Actionable output** — logs tell you exactly what's missing and where.

---

## R-13: "Advanced" MCM toggle — restore Anomaly UI (EC-5, FR-016)

**Проблема**: Some players want Anomaly features visible. How to restore?

**Decision**: MCM boolean toggle `valera_f6_show_anomaly_ui` in its own MCM category. When enabled → re-shows all hidden MCM categories + restores Anomaly menu elements.

```lua
-- In valera_mcm_filter.script (extended)
function on_mcm_load()
    local show_all = mcm.get("valera_f6_show_anomaly_ui")
    if show_all then
        return -- show everything, no filtering
    end
    -- ... normal whitelist filtering
end
```

**Rationale**:

- **User-controlled** — player decides, not hardcoded.
- **Single toggle** — one checkbox restores everything. Simple.
- **Safe** — doesn't change config values, only UI visibility.

**Alternatives considered**:

- **Separate "Advanced" tab with hidden options**: **Rejected** — more complex UI for same result.
- **Console command**: **Rejected** — less discoverable than MCM toggle.

---

## R-14: Audio format compatibility (Assumptions, D-13)

**Проблема**: Will SoC .ogg files play in Anomaly engine?

**Decision**: No conversion needed. SoC uses .ogg (Ogg Vorbis). Anomaly uses .ogg. Format match. Verify sample rate compatibility during QS-7.

**Potential issues**:

| Property | SoC typical | Anomaly typical | Risk |
|----------|-------------|-----------------|------|
| Container | .ogg | .ogg | ✅ Match |
| Codec | Vorbis | Vorbis | ✅ Match |
| Sample rate | 44100 Hz | 44100 Hz | ⏳ Verify QS-7 |
| Channels | Stereo (music) / Mono (SFX) | Same | ✅ Match |
| Bitrate | Variable | Variable | ✅ Match |

**Rationale**: Both games run on X-Ray engine family. Audio pipeline identical. Sample rate mismatch is the only potential issue — extremely unlikely.

**Alternatives considered**:

- **Batch convert all audio**: **Rejected** — unnecessary if formats match. Waste of dev time.
- **Resample to specific rate**: **Rejected** — only if QS-7 reveals mismatch.

**Quick-scan dependency**: QS-7 — verify sample rates of Anthology-bundled SoC audio.

---

## R-15: Performance budget — ≤2% FPS impact (SC-007, FR-007)

**Проблема**: FPS ≥30 maintained. F6 adds music triggers + UI overrides.

**Decision**: Performance budget analysis:

| Component | Overhead | When | Impact |
|-----------|----------|------|--------|
| Main menu music (Lua callback) | ~0.1ms | On menu enter (once) | 0% |
| Ambient music trigger (Lua callback) | ~0.1ms | On level load (once) | 0% |
| Combat music trigger (Lua callback) | ~0.1ms | On combat state change | 0% |
| MCM filter (Lua) | ~1ms | On MCM open (once) | 0% |
| DLTX texture overrides | 0ms | Config-time, loaded at startup | 0% |
| DLTX sound descriptor overrides | 0ms | Config-time, loaded at startup | 0% |
| Engine audio decode/mix | Engine-managed | Continuous | Not F6 overhead |
| Loading screen texture swap | 0ms | Config-time | 0% |

**Total F6 overhead**: **~0% FPS impact**. All F6 Lua code is event-driven (callbacks fire once per trigger, not per-frame). Audio decode/mix is engine-managed. UI changes are config-time only.

**Rationale**:

- **No per-frame code** — every Lua callback fires on events (level load, combat start, menu enter).
- **Engine manages audio** — F6 only calls "play this track", engine handles decode + mixing.
- **Config-time UI** — DLTX patches applied at startup, zero runtime cost.

---

## QS-1: Anomaly main menu XML layout location and override mechanism

**Что проверить**: Exact file path for Anomaly main menu XML/LTX descriptor. How DLTX overrides menu layout elements (background, buttons, actions).

**Как проверить**:

```powershell
# Search for main menu UI descriptors
$root = "D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop\A.N.T.H.O.L.O.G.Y_2.0\mods"
Select-String -Pattern "ui_mm_main|main_menu" -Path "$root\*\gamedata\configs\ui\*.xml" -Recurse
Select-String -Pattern "ui_mm_main" -Path "$root\*\gamedata\configs\ui\scripts\*.ltx" -Recurse
```

**Влияние**: R-1, R-9 depend on exact file path + override syntax.

**Статус**: ⏳ Pending plan-phase verification.

---

## QS-2: Loading screen texture naming convention and DLTX override path

**Что проверить**: How Anomaly maps level → loading screen texture. Exact config file and section names.

**Как проверить**:

```powershell
$root = "D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop\A.N.T.H.O.L.O.G.Y_2.0\mods"
Select-String -Pattern "ui_load|loading_screen" -Path "$root\*\gamedata\configs\ui\*.xml" -Recurse
Select-String -Pattern "ui_load" -Path "$root\*\gamedata\configs\textures\ui\*.ltx" -Recurse
```

**Влияние**: R-3 depends on exact texture mapping.

**Статус**: ⏳ Pending plan-phase verification.

---

## QS-3: Engine ambient music manager API (xr_sound or equivalent)

**Что проверить**: Does `xr_sound` API exist in Anomaly? What functions for play/stop/loop ambient tracks? Is there an `on_level_load` callback?

**Как проверить**:

```powershell
$root = "D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop\A.N.T.H.O.L.O.G.Y_2.0\mods"
Select-String -Pattern "xr_sound|play_ambient|set_music" -Path "$root\*\gamedata\scripts\*.script" -Recurse
Select-String -Pattern "on_level_load" -Path "$root\*\gamedata\scripts\*.script" -Recurse
```

**Влияние**: R-2, R-4, R-5, R-6 all depend on this API.

**Статус**: ⏳ Pending plan-phase verification.

---

## QS-4: Combat state detection API

**Что проверить**: Does Anomaly engine provide `on_combat_start` / `on_combat_end` callbacks? Or equivalent mechanism?

**Как проверить**:

```powershell
$root = "D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop\A.N.T.H.O.L.O.G.Y_2.0\mods"
Select-String -Pattern "on_combat|combat_start|combat_end|is_combat" -Path "$root\*\gamedata\scripts\*.script" -Recurse
```

**Влияние**: R-5 depends on combat state detection.

**Статус**: ⏳ Pending plan-phase verification.

---

## QS-5: MCM category registration and hiding mechanism

**Что проверить**: How MCM categories register (script API). Can categories be hidden from UI without removing config? What's the hide/show API?

**Как проверить**:

```powershell
$root = "D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop\A.N.T.H.O.L.O.G.Y_2.0\mods"
Select-String -Pattern "mcm\." -Path "$root\*\gamedata\scripts\*.script" -Recurse
Select-String -Pattern "register.*category|add_category" -Path "$root\*\gamedata\scripts\*.script" -Recurse
```

**Влияние**: R-7, R-13 depend on MCM hiding API.

**Статус**: ⏳ Pending plan-phase verification.

---

## QS-6: UI sound descriptor file location and override pattern

**Что проверить**: Where Anomaly defines UI sound effects (click, PDA beep, notification). Exact file path + DLTX override syntax.

**Как проверить**:

```powershell
$root = "D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop\A.N.T.H.O.L.O.G.Y_2.0\mods"
Select-String -Pattern "ui_click|ui_beep|ui_notify|snd_ui" -Path "$root\*\gamedata\configs\*.ltx" -Recurse
```

**Влияние**: R-8 depends on exact descriptor location.

**Статус**: ⏳ Pending plan-phase verification.

---

## QS-7: Enumerate SoC source audio files available from Anthology baseline

**Что проверить**: What SoC audio files already exist in Anthology modpack? Which ambient tracks, combat tracks, menu music, UI sounds are already ported?

**Как проверить**:

```powershell
$root = "D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop\A.N.T.H.O.L.O.G.Y_2.0\mods"
Get-ChildItem -Path "$root\*\gamedata\sounds" -Recurse -Filter "*.ogg" |
    Where-Object { $_.Name -match "ambient|combat|menu|theme|ui" }
# Also check for SoC-specific directory naming
Get-ChildItem -Path "$root\*\gamedata\sounds" -Recurse -Directory |
    Where-Object { $_.Name -match "soc|stalker" }
```

**Влияние**: R-4, R-5, R-10, R-14 all depend on available audio inventory.

**Статус**: ⏳ Pending plan-phase verification.

---

## QS-8: level_name → internal engine name mapping for all 18 SoC locations

**Что проверить**: Exact `level.name()` return values for all 18 canonical SoC locations. Needed for `AMBIENT_MAP` table keys.

**Как проверить**:

```powershell
# Check level descriptors
$root = "D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop\A.N.T.H.O.L.O.G.Y_2.0\mods"
Select-String -Pattern "level_name|level_id" -Path "$root\*\gamedata\configs\game_levels*.ltx" -Recurse
# Check game_maps mapping
Select-String -Pattern "^\[" -Path "$root\*\gamedata\configs\game_maps*.ltx" -Recurse
```

**Предварительная таблица** (from F6 spec clarifications):

| SoC Location | level_name (TBD) | Status |
|-------------|-------------------|--------|
| Escape (es1) | `escape` (probable) | ⏳ Verify |
| Garbage | `garbage` (probable) | ⏳ Verify |
| Dark Valley | `darkvalley` (probable) | ⏳ Verify |
| Agroprom | `agroprom` (probable) | ⏳ Verify |
| Agroprom Underground | `agroprom_u` (TBD) | ⏳ Verify |
| Yantar | `yantar` (probable) | ⏳ Verify |
| Lab X-18 | `l04_labx18` (probable) | ⏳ Verify |
| Lab X-16 | `l06_labx16` (probable) | ⏳ Verify |
| Army Warehouses | `military` (probable) | ⏳ Verify |
| Dead City | `dead_city` (TBD) | ⏳ Verify |
| Rostok | `rostok` (probable) | ⏳ Verify |
| Limansk | `limansk` (TBD) | ⏳ Verify |
| Red Forest | `red_forest` (probable) | ⏳ Verify |
| Pripyat | `pripyat` (probable) | ⏳ Verify |
| CNPP | `stancia_1` (probable) | ⏳ Verify |
| CNPP-2 | `stancia_2` (probable) | ⏳ Verify |
| Generators | `generators` (probable) | ⏳ Verify |
| Sarcophagus | `sarcophagus` (probable) | ⏳ Verify |

**Влияние**: R-4, R-5 depend on correct level_name keys.

**Статус**: ⏳ Pending plan-phase verification.

---

## Резюме решений

| Тема | Решение |
|------|---------|
| R-1 Menu system | DLTX XML override for layout + background |
| R-2 Main menu music | Lua `valera_menu_music.script` via `xr_sound` API |
| R-3 Loading screens | DLTX texture override per level |
| R-4 Ambient music | Lua `valera_ambient_music.script` with level_name → track table |
| R-5 Combat music | Same script, `on_combat_start`/`end` callbacks |
| R-6 Story stingers | F4 info_portion → stinger table in ambient script |
| R-7 MCM filtering | Pure Lua `valera_mcm_filter.script`, whitelist strategy (no DLTX) |
| R-8 UI sounds | DLTX sound descriptor override |
| R-9 Game mode hiding | XML menu override, remove mode selection screen |
| R-10 Asset source | Anthology-bundled first, SoC original fallback, Anomaly default last |
| R-11 Non-SoC locations | Keep Anomaly defaults — zero intervention |
| R-12 DEV_MODE | `DEV_F6_VERBOSE` flag in `valera_config.script` |
| R-13 MCM "Advanced" toggle | Boolean toggle restores all hidden Anomaly UI |
| R-14 Audio format | .ogg = .ogg, no conversion. Verify sample rate QS-7 |
| R-15 Performance | ≤2% FPS — event-driven Lua, config-time UI, engine-managed audio |

**Все 15 решений зафиксированы**. Quick-scan QS-1..QS-8 — fold-in на plan/implement-фазе.
