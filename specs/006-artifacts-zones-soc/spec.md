# Feature Specification: F6 — SoC Total Conversion Overlay

**Feature Branch**: `006-soc-total-conversion`  
**Created**: 2026-05-21  
**Status**: Draft  
**Input**: "Перестроить так, чтобы игра была как один билд без лишних вещей из аномали (лишние режимы и вот это все) + портировать все из ТЧ (картинки на фон, меню и тд и тп)"

## Clarifications

### Session 2026-05-21

- Q: Which SoC locations are in scope for music/loading screen treatment? → A: Canonical 18 SoC locations: Escape (es1), Garbage, Dark Valley, Agroprom, Agroprom Underground, Yantar, Lab X18 (l04_labx18), Lab X16 (l06_labx16), Army Warehouses (military), Dead City, Rostok, Limansk, Red Forest, Pripyat, CNPP (stancia_1), CNPP-2 (stancia_2), Generators, Sarcophagus
- Q: MCM category filtering strategy — whitelist or blacklist? → A: Whitelist (show only SoC-relevant categories). All others hidden by default.
- Q: PDA backgrounds — include SoC textures in F6 or defer? → A: Not touched. Leave PDA as-is from Anomaly/Anthology 2.0.
- Q: Menu transition/animation fidelity level? → A: SoC visual identity (images, atmosphere) retained, but keep Anomaly/Anthology 2.0 technical enhancements (animations, transitions). Remove only where simpler than keeping.
- Q: Music crossfade behavior on map transitions? → A: Simple fade — current track fades out, new location ambient starts via engine default behavior.

---

## §0. Baseline Reality Check

**Method**: filesystem grep of Anthology 2.0 modpack + Anomaly 1.5.3 engine assets.

### What Anthology/Anomaly already has

| Asset | Location | Status |
|-------|----------|--------|
| SoC main menu background | `[ANT]/gamedata/configs/ui/` + textures | Partial — Anthology uses its own menu |
| SoC loading screens | `[ANT]/gamedata/textures/ui/ui_load_*` | Some SoC-era textures exist |
| SoC main menu music | `[ANT]/gamedata/sounds/` | Needs grep for `music/theme_*` |
| Anomaly MCM options | `[ANT]/gamedata/configs/mod_system_mcm*.ltx` | ~50+ MCM option groups, many Anomaly-specific |
| Anomaly game modes | `scripts/axr_*`, `scripts/alife_*` | Warfare, Survival mode toggles in UI |
| SoC PDA backgrounds | `[ANT]/gamedata/textures/ui/` | Some SoC-era PDA art — NOT in F6 scope, leave as-is |
| SoC dialog portraits | `[ANT]/gamedata/textures/ui/` | SoC character portraits already ported by Anthology |

### What needs to happen

1. **Menu system**: Replace Anomaly menu layout with SoC-style (background image, button layout, music)
2. **Loading screens**: Replace Anomaly/Anthology loading screens with SoC loading screen art
3. **Music**: Port SoC main theme + ambient location music
4. **Game modes**: Hide/disable Anomaly-specific modes (Warfare toggle in main menu, Survival mode)
5. **MCM cleanup**: Hide SoC-irrelevant MCM option groups
6. **UI chrome**: Remove Anomaly branding, replace with SoC identity
7. **Startup flow**: New game starts like SoC (no mode selection screen)

### Predecessor features impact

- **F0**: DEV_MODE flag in `valera_config.script` — extend with `DEV_F6_VERBOSE`
- **F3a**: HUD already implemented — not touched
- **F4**: SoC storyline port complete — music triggers aligned with F4 milestones
- **F5**: Warfare story-gated — Warfare mode toggle hidden from menu but active underneath

---

## User Scenarios & Testing

### User Story 1 — SoC Main Menu Experience (Priority: P1)

Player launches the game and sees a main menu that looks and feels like Shadow of Chernobyl: SoC background image, SoC main menu music playing, SoC-style button layout (New Game / Load / Settings / Quit). No "Warfare mode" toggle, no "Survival mode" toggle, no Anomaly-specific options visible.

**Why this priority**: First impression. The menu IS the game's identity. Currently it looks like Anomaly with mods.

**Independent Test**: Launch game → main menu looks and sounds like SoC. Start new game → goes directly to SoC storyline without mode selection.

**Acceptance Scenarios**:

1. **Given** game launched, **When** main menu appears, **Then** SoC background image displayed, SoC main theme music plays, menu buttons are SoC-style layout
2. **Given** main menu visible, **When** player clicks "New Game", **Then** game starts SoC storyline directly without mode selection screen
3. **Given** main menu visible, **When** player opens Settings, **Then** no Anomaly-specific game mode toggles visible
4. **Given** main menu music playing, **When** player navigates menus, **Then** music continues or transitions appropriately (no silence, no Anomaly jingles)

---

### User Story 2 — SoC Loading Screens (Priority: P1)

When transitioning between levels, loading screens display SoC-era artwork with appropriate location art. No Anomaly/Anthology branding.

**Why this priority**: Loading screens are the second most visible UI element after main menu.

**Independent Test**: Travel between 3+ locations → verify loading screens show SoC art.

**Acceptance Scenarios**:

1. **Given** player travels to a new level, **When** loading screen appears, **Then** SoC-era location artwork is displayed
2. **Given** loading screen visible, **When** loading completes, **Then** smooth transition without Anomaly-specific tips or branding
3. **Given** first-time game launch, **When** initial loading happens, **Then** SoC loading screen shown

---

### User Story 3 — SoC Ambient Music by Location (Priority: P2)

Each SoC location plays its authentic ambient soundtrack — Cordon has the SoC Cordon ambience, Garbage has SoC Garbage music, etc. Combat music triggers match SoC style.

**Why this priority**: Music is 50% of the STALKER atmosphere. SoC's soundtrack is iconic.

**Independent Test**: Visit 5 locations → each plays correct SoC ambient track.

**Acceptance Scenarios**:

1. **Given** player arrives on Cordon, **When** location loads, **Then** SoC Cordon ambient music plays
2. **Given** player in combat on any SoC location, **When** enemies detected, **Then** SoC combat music triggers
3. **Given** player at a story-critical moment (per F4 milestones), **When** milestone triggers, **Then** appropriate SoC stinger/dramatic music plays
4. **Given** ambient music playing, **When** player enters a safe area (Bar, Sidorovich bunker), **Then** appropriate safe-zone music plays

---

### User Story 4 — Anomaly Chrome Removal (Priority: P2)

All visible Anomaly-specific elements are removed or hidden: extra game mode toggles, Anomaly-specific MCM categories, Anomaly branding in UI elements, Anomaly-specific notifications and tips.

**Why this priority**: Players familiar with SoC should not see jarring Anomaly elements.

**Independent Test**: Play 30 minutes → zero visible references to "Anomaly" game mechanics.

**Acceptance Scenarios**:

1. **Given** player opens MCM settings, **When** browsing categories, **Then** only SoC-relevant categories visible (no "Survival mode", "Weapon overheating" etc.)
2. **Given** player opens PDA, **When** viewing tabs, **Then** no Anomaly-specific tabs that aren't SoC-relevant
3. **Given** game running, **When** any notification appears, **Then** no Anomaly-specific tip text

---

### User Story 5 — SoC UI Sound Effects (Priority: P3)

UI interactions (button clicks, PDA beep, inventory open/close, quest notification) use SoC-era sound effects instead of Anomaly defaults.

**Why this priority**: Sound design consistency. SoC clicks vs Anomaly clicks create subliminal dissonance.

**Independent Test**: Open/close inventory 5 times → all sounds are SoC-style.

**Acceptance Scenarios**:

1. **Given** player clicks any UI button, **When** click registers, **Then** SoC-style UI click sound plays
2. **Given** player opens PDA, **When** PDA screen appears, **Then** SoC PDA beep sound plays
3. **Given** player receives a quest update, **When** notification appears, **Then** SoC quest notification sound plays

---

### Edge Cases

- **EC-1**: What happens when player loads a save from before F6 deployment? → Old settings gracefully upgrade, no crash
- **EC-2**: What if SoC source audio files are missing for a specific location? → Fallback to Anomaly default, log warning if DEV_MODE
- **EC-3**: What if MCM categories we hide are depended on by other mods? → Hide only from UI, don't remove config entries
- **EC-4**: What about CoP maps (Zaton, Jupiter, Pripyat) that SoC doesn't have? → Keep Anomaly defaults for non-SoC locations
- **EC-5**: What about players who WANT Anomaly features back? → MCM "Advanced" category with hidden toggle to restore Anomaly UI
- **EC-6**: Player travels from SoC map to CoP map (e.g. Cordon → Zaton) → simple fade-out of SoC ambient, CoP location plays Anomaly default music per FR-015

---

## Requirements

### Functional Requirements

- **FR-001**: Main menu MUST display SoC background image and button layout, removing Anomaly menu structure
- **FR-002**: Main menu MUST play SoC main theme music on loop
- **FR-003**: "New Game" MUST start SoC storyline directly without mode selection screen
- **FR-004**: Anomaly game mode toggles (Warfare, Survival) MUST be hidden from main menu (but functional underneath per F5)
- **FR-005**: Loading screens MUST display SoC-era artwork per location
- **FR-006**: Loading screens MUST NOT show Anomaly tips, branding, or non-SoC content
- **FR-007**: Each SoC location MUST play its authentic SoC ambient soundtrack
- **FR-008**: Combat music MUST trigger SoC-style combat tracks
- **FR-009**: Story-critical moments (per F4 milestones) MUST trigger appropriate SoC stinger music
- **FR-010**: Safe zones (Bar, bunkers) MUST play appropriate SoC safe-zone ambience
- **FR-011**: MCM settings MUST use a whitelist strategy — only explicitly listed SoC-relevant categories visible; all others hidden from UI
- **FR-012**: Hidden MCM categories MUST remain functional (config keys untouched) for mod compatibility
- **FR-013**: UI sound effects (clicks, PDA beep, quest notification) MUST use SoC-era sounds
- **FR-014**: No visible "Anomaly" branding or references in user-facing UI during normal gameplay
- **FR-015**: Non-SoC locations (Zaton, Jupiter, CoP Pripyat) MUST retain Anomaly defaults for music/UI
- **FR-016**: MCM MUST include an "Advanced" toggle to restore Anomaly UI elements for users who want them
- **FR-017**: DEV_MODE flag (`DEV_F6_VERBOSE`) MUST gate debug logging for missing audio/assets
- **FR-018**: Menu transitions and animations MUST preserve Anomaly/Anthology 2.0 technical enhancements; remove only where simpler than keeping
- **FR-019**: Music on level transition MUST use simple fade-out of current track; new location ambient starts via engine default

### Key Entities

- **SoCLocationAudio**: Mapping of each of 18 canonical SoC level names → ambient track + combat track + safe-zone track
- **SoCMenuAsset**: Main menu background image + music track + button layout config
- **SoCLoadingScreen**: Mapping of SoC level name → loading screen artwork
- **MCMCategoryVisibility**: Explicit whitelist of SoC-relevant MCM categories; all others hidden
- **UISoundMap**: UI action → SoC sound file mapping (click, PDA beep, quest notification, etc.)

---

## Success Criteria

### Measurable Outcomes

- **SC-001**: Game launches into SoC-styled main menu — background, music, button layout match SoC identity
- **SC-002**: "New Game" starts SoC storyline in under 3 seconds with no mode selection screen
- **SC-003**: All 18 canonical SoC locations play correct SoC ambient music within 10 seconds of level load
- **SC-004**: Zero visible "Anomaly" branding during 30 minutes of gameplay on SoC maps
- **SC-005**: Loading screens show SoC artwork for all SoC locations
- **SC-006**: MCM settings show only SoC-relevant categories by default
- **SC-007**: FPS ≥30 maintained — audio/texture changes do not degrade performance
- **SC-008**: Existing features (F0-F5) pass acceptance without regression

---

## Assumptions

- SoC source files (textures, audio) are available from both Anthology ports and original SoC installation
- Anomaly engine supports custom menu layouts via XML/LTX overrides (standard DLTX pattern)
- MCM categories can be hidden via config without removing underlying functionality
- Audio format compatibility: SoC uses .ogg, Anomaly uses .ogg — no format conversion needed
- F5 Warfare system remains functional underneath — only menu toggle is hidden, not the mechanic

## Dependencies

- **F0**: valera_config.script with DEV_MODE flag
- **F4**: SoC storyline milestones for music trigger alignment
- **F5**: Warfare story-gated — mode toggle hidden from menu but system active

## Scope Boundaries

### In scope

- Main menu SoC-ification (background, music, layout)
- Loading screen SoC artwork
- SoC ambient music per location
- SoC combat/stinger music
- MCM category cleanup (hide Anomaly-specific)
- UI sound effects SoC-ification
- Anomaly game mode toggles hidden from UI

### Out of scope

- F3b: Inventory UI redesign (separate feature)
- F3c: PDA rework (separate feature) — PDA backgrounds and layout left as Anomaly/Anthology 2.0 defaults
- F3d: Damage icons (separate feature)
- F7: Artifacts/anomaly zones (CANCELLED — baseline sufficient)
- Engine modifications (we only overlay XML/LTX/Lua/audio/texture)
