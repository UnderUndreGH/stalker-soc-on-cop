# Quickstart: F6 Manual Playtest

**Feature**: 006-artifacts-zones-soc (SoC Total Conversion Overlay)
**Audience**: разработчик/тестировщик
**Prereqs**: F0+F1+F2+F3a+F4+F5 мёрджнуты в `main`, MO2 настроен с junction
**Ключевые решения**: R-5 (Lua music manager), R-7 (MCM whitelist pure Lua, no DLTX), R-11 (non-SoC fallback to Anomaly defaults)

---

## 0. Pre-flight check

```powershell
cd D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop

# F0 baseline
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\valera_config.script
# F1 baseline
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\scripts\escape\mod_esc_lager_shustryi.ltx
# F2 baseline
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\shustriy.script
# F3a baseline
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\valera_hud_config.script
# F4 baseline
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\soc_compat.script
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\soc_compat_dev.script
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\mod_system_storyids.ltx
# F5 baseline
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\misc\simulation_objects_props\mod_simulation_objects_props_darkvalley_1_region.ltx

# F6 files (after implement)
# SoC main menu layout override
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\ui\mod_ui_main_menu_soc.xml
# SoC loading screen layout override
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\ui\mod_ui_loading_screen_soc.xml
# MCM category whitelist
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\misc\mod_system_mcm_whitelist_soc.ltx
# Loading screen → level mapping
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\misc\mod_system_loading_screens_soc.ltx
# UI sound override mappings
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\misc\mod_system_sound_themes_soc.ltx
# Lua music manager
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\soc_music_manager.script
# Lua UI sound remapping
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\soc_ui_sounds.script
# SoC location → audio track registry
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\soc_location_audio_registry.script
```

Включить DEV_MODE + F6 verbose флаг:

```text
# valera_config.script
DEV_MODE = true
DEV_F6_VERBOSE = false   # включать только для детального дебага audio asset resolution
```

Очистить лог: `Remove-Item "$env:USERPROFILE\Documents\STALKER-Anomaly\_appdata_\logs\xray_*.log" -ErrorAction SilentlyContinue`

---

## 1. US-1 — SoC Main Menu (P1) 🎯 MVP

**Cleanup**: новая игра. **Длительность**: ~5 мин.

### Сценарий — Main Menu SoC identity verification

**Цель**: проверить что главное меню выглядит и звучит как Shadow of Chernobyl.

1. **Launch**: запустить игру через MO2.
2. **Verify**: SoC background image отображается (не Anomaly/Anthology default).
3. **Verify**: SoC main theme музыка играет на loop (узнаваемая SoC мелодия).
4. **Verify**: кнопки меню — SoC-style layout (New Game / Load / Settings / Quit). Нет "Warfare mode" toggle, нет "Survival mode" toggle.
5. **Verify**: нет Anomaly-специфичных иконок/лого/текста на главном экране.
6. Нажать **Settings** → **verify**: нет Anomaly game mode toggles в настройках.
7. Вернуться в главное меню → **verify**: музыка продолжает играть (no silence, no Anomaly jingles per FR-004).
8. Нажать **New Game** → **verify**: SoC storyline стартует напрямую (no mode selection screen, FR-003).
9. **Verify**: загрузка прошла за <3 сек до появления игрового мира (SC-002).

### Acceptance (US-1)

- **SC-001**: SoC-styled main menu — background + music + button layout ✓
- **SC-002**: "New Game" → SoC storyline в <3 сек, без mode selection ✓
- **FR-001/002/003/004/018**: все covered above

---

## 2. US-2 — SoC Loading Screens (P1) 🎯 MVP

**Cleanup**: продолжаетя с US-1 (новая игра на Кордоне). **Длительность**: ~15 мин.

### Сценарий — Travel через 3+ SoC locations → loading screen verification

**Цель**: проверить что loading screens показывают SoC-era artwork для каждого SoC location.

1. После new game на Кордоне (Escape).
2. Travel через level-changer на Свалку (Garbage).
3. **Verify**: loading screen показал SoC Garbage artwork (не Anomaly default).
4. **Verify**: нет Anomaly tips/branding на loading screen.
5. Travel на Янтарь (Yantar).
6. **Verify**: loading screen показал SoC Yantar artwork.
7. Travel на Агропром (Agroprom).
8. **Verify**: loading screen показал SoC Agroprom artwork.
9. **DEV cmd**: `dump_soc_audio_status` → записать текущее состояние audio registry.

### Acceptance (US-2)

- **SC-005**: Loading screens показывают SoC artwork для SoC locations ✓
- **FR-005/006**: no Anomaly branding, SoC-era artwork per location ✓

---

## 3. US-3 — SoC Ambient Music (P2)

**Cleanup**: продолжаетя с US-2. **Длительность**: ~20-30 мин.

### Сценарий — Visit 5 locations → verify ambient + combat + stinger

**Цель**: проверить что каждый SoC location играет корректный SoC ambient track, combat music triggers, и F4 milestone stingers работают.

#### Шаг 1: Ambient music verification (5 locations)

1. На Кордоне (Escape) — **verify**: SoC Cordon ambient играет в течение 10 сек после загрузки (FR-007).
2. **DEV cmd**: `dump_soc_audio_status` → verify: level=`escape`, ambient track = SoC Cordon track.
3. Travel на Свалку (Garbage) → **verify**: SoC Garbage ambient.
4. Travel в Тёмную Долину (Dark Valley) → **verify**: SoC Dark Valley ambient.
5. Travel на Янтарь (Yantar) → **verify**: SoC Yantar ambient.
6. Travel на Армейские Склады (Army Warehouses) → **verify**: SoC Army Warehouses ambient.
7. **DEV cmd**: `force_play_location_music yantar` → verify: SoC Yantar ambient начинается принудительно.

#### Шаг 2: Combat music verification

8. Найти/спровоцировать combat (агрессивные NPC/mutants).
9. **Verify**: SoC combat track triggers при обнаружении врагов (FR-008).
10. Устранить угрозу → **verify**: combat music fades, ambient возобновляется.

#### Шаг 3: Story stinger verification (F4 milestone)

11. Пройти до X-16 → деактивация → `info_portion radar_brain_burner_killed`.
12. **Verify**: SoC dramatic stinger играет при milestone trigger (FR-009, F4↔F6 alignment).
13. **DEV cmd**: `dump_soc_audio_status` → verify: stinger triggered, milestone info_portion logged.

### Acceptance (US-3)

- **SC-003**: Все 18 canonical SoC locations play correct ambient (проверено 5/18, остальные по log/dev cmd) ✓
- **FR-007/008/009/010**: ambient + combat + stinger + safe-zone ✓
- **SC-003 sub-criterion**: ambient играет в течение 10 сек после level load ✓

---

## 4. US-4 — Anomaly Chrome Removal (P2)

**Cleanup**: продолжаетя с US-3. **Длительность**: ~30 мин gameplay.

### Сценарий — 30 min gameplay zero Anomaly branding

**Цель**: проверить что за 30 минут gameplay на SoC maps нет ни одного visible "Anomaly" reference.

#### Шаг 1: MCM whitelist verification

1. Открыть MCM settings (Mod Configuration Manager).
2. **Verify**: видны только SoC-relevant категории (whitelist strategy per FR-011).
3. **Verify**: НЕТ "Survival mode", "Weapon overheating", и других Anomaly-специфичных категорий.
4. **Verify**: скрытые категории — config keys целы (FR-012). Проверить через `dump_soc_audio_status` или equivalent что MCM backend не сломан.

#### Шаг 2: 30-minute branding-free gameplay

5. Играть 30 минут на SoC locations (Кордон → Свалка → Бар → Янтарь → Агропром).
6. **Verify**: ZERO visible "Anomaly" branding в UI, notifications, tips, PDA (SC-004).
7. **Verify**: нет Anomaly-специфичных tip text при loading screen transitions.
8. **Verify**: нет Anomaly game mode notifications/Popups.

#### Шаг 3: Advanced toggle check (EC-5)

9. MCM → найти "Advanced" категорию → включить toggle "Restore Anomaly UI".
10. **Verify**: Anomaly UI elements restored (FR-016).
11. Вернуть toggle OFF → **verify**: SoC UI restored.

### Acceptance (US-4)

- **SC-004**: 0 visible "Anomaly" branding за 30 min gameplay ✓
- **SC-006**: MCM показывает только SoC-relevant категории ✓
- **FR-011/012/014/016**: whitelist + hidden functional + branding removed + Advanced toggle ✓

---

## 5. US-5 — SoC UI Sound Effects (P3)

**Cleanup**: продолжаетя с US-4. **Длительность**: ~10 мин.

### Сценарий — UI sound verification

**Цель**: проверить что UI interactions используют SoC-era sound effects.

1. Открыть inventory → **verify**: SoC-style open/close sound (FR-013).
2. Закрыть inventory → **verify**: SoC-style close sound.
3. Повторить 5 раз → **verify**: consistent SoC sounds, no Anomaly defaults.
4. Открыть PDA → **verify**: SoC PDA beep sound (FR-013).
5. Закрыть PDA → **verify**: SoC close sound.
6. Получить quest update (принять квест у NPC) → **verify**: SoC quest notification sound (FR-013).
7. Click любую UI кнопку в меню/диалоге → **verify**: SoC UI click sound.
8. **DEV cmd**: `dump_soc_audio_status` → verify: UISoundMap entries loaded, all SoC sound paths valid.

### Acceptance (US-5)

- **FR-013**: UI sounds = SoC-era (click, PDA beep, quest notification) ✓
- 5/5 inventory open/close = SoC sounds ✓

---

## 6. Edge Cases (EC-1..EC-6)

### EC-1 — Old save before F6 deployment

1. Загрузить save ДО F6 deployment (если доступен).
2. **Verify**: F6 settings gracefully upgrade, no crash, no missing-asset error dialog.
3. **Acceptance**: graceful upgrade → ✓

### EC-2 — Missing SoC source audio

1. Если SoC audio file отсутствует для конкретной location (simulate: temporarily rename one .ogg).
2. Travel на affected location → **verify**: fallback to Anomaly default music.
3. При `DEV_MODE=true` + `DEV_F6_VERBOSE=true` → **verify**: warning logged: `[F6] missing audio for <level>, using fallback`.
4. **Acceptance**: silent fallback + dev warning → ✓

### EC-3 — Hidden MCM categories depended on by other mods

1. Проверить что hidden MCM categories — config keys целы (не удалены).
2. Загрузить save с модами что зависят от hidden categories → **verify**: mods functional, only UI hidden.
3. **Acceptance**: hide only from UI, don't remove config entries → ✓

### EC-4 — CoP maps (non-SoC locations)

1. Travel на Zaton (CoP map) через level-changer (если доступен).
2. **Verify**: Anomaly default music играет (not SoC ambient) per FR-015.
3. **Verify**: Anomaly default loading screen для Zaton.
4. **Acceptance**: non-SoC locations retain Anomaly defaults → ✓

### EC-5 — Advanced toggle to restore Anomaly UI

1. MCM → "Advanced" → включить "Restore Anomaly UI".
2. **Verify**: Anomaly UI elements visible again.
3. Выключить toggle → **verify**: SoC UI restored.
4. **Acceptance**: round-trip toggle → ✓

### EC-6 — SoC map → CoP map transition

1. На Кордоне (SoC location, SoC ambient playing).
2. Travel на Zaton (CoP map) через level-changer.
3. **Verify**: SoC ambient fades out (simple fade per FR-019).
4. **Verify**: CoP location plays Anomaly default music (FR-015).
5. Travel обратно на Кордон → **verify**: SoC ambient resumes.
6. **Acceptance**: crossfade + correct music per location type → ✓

---

## 7. Cross-section regression (SC-008)

После US-1..US-5 + EC acceptance — re-run F0+F1+F2+F3a+F4+F5 quicktest scenarios:

- **F0**: cleanup config files present, `valera_config.script` содержит `DEV_F6_VERBOSE`
- **F1**: 4 NPC (Толик/Фанат/Лис/Шустрый) invulnerable до их quests done — F6 overlay не сломал F1 invulnerable logic
- **F2**: Шустрый delivery via тайник + ПДА + migration + unique quest
- **F3a**: 4-bar HUD visible on 1920×1080, hybrid animation, no flash on load
- **F4**: `dump_story_ids` → все story IDs в range 200000..299999, `dump_info_portions` → info_portions корректны, `jump_to_level` → 16/16 pass
- **F5**: warfare gates functional — Тёмная Долина sim_avail after X-18 milestone, save/load preserves unlock state

### Acceptance (cross-section)

- **SC-008**: F0+F1+F2+F3a+F4+F5 acceptance не сломаны при F6 active → 0 регрессий → ✓

---

## 8. FPS measurement (SC-007)

### Сценарий — FPS под нагрузкой F6 + audio + textures

1. Новая игра → пройти до Тёмной Долины (multiple locations, SoC audio active).
2. В консоли: `rs_stats on`.
3. Измерить FPS в 5 точках:
   - (a) Кордон — SoC ambient playing, ~10 visible NPCs
   - (b) Свалка — warfare active (F5), SoC ambient, squad combat
   - (c) Янтарь — SoC ambient, high density indoors
   - (d) Тёмная Долина — SoC ambient + combat music active
   - (e) Бар — SoC safe-zone ambient, high NPC density
4. **Acceptance SC-007**: FPS ≥30 в 5/5 измерениях.
5. При `DEV_F6_VERBOSE=false` → verify: 0 log spam от music manager (не per-frame, events only).

---

## 9. Acceptance Sign-off Sheet

```text
=== F6 Manual Playtest Sign-off ===

US-1 (P1) SoC Main Menu:
[ ] SC-001 — SoC-styled main menu (background + music + button layout)
[ ] SC-002 — "New Game" → SoC storyline в <3 сек, no mode selection
[ ] FR-004 — no Warfare/Survival toggles visible
[ ] FR-018 — menu transitions preserve Anomaly technical enhancements

US-2 (P1) SoC Loading Screens:
[ ] SC-005 — loading screens show SoC artwork for SoC locations
[ ] FR-006 — no Anomaly tips/branding on loading screens

US-3 (P2) SoC Ambient Music:
[ ] SC-003 — all 18 SoC locations play correct ambient within 10 sec
[ ] FR-007 — correct SoC ambient per location (verified 5/18)
[ ] FR-008 — SoC combat music triggers on enemy detection
[ ] FR-009 — SoC stinger on F4 milestone (X-16 verified)
[ ] FR-010 — safe-zone ambience (Bar)

US-4 (P2) Anomaly Chrome Removal:
[ ] SC-004 — 0 visible "Anomaly" branding за 30 min gameplay
[ ] SC-006 — MCM shows only SoC-relevant categories
[ ] FR-011 — MCM whitelist strategy applied
[ ] FR-012 — hidden MCM categories remain functional
[ ] FR-016 — "Advanced" toggle restores Anomaly UI

US-5 (P3) SoC UI Sound Effects:
[ ] FR-013 — UI sounds = SoC-era (click, PDA beep, quest notification)
[ ] 5/5 inventory open/close = SoC sounds

Edge cases:
[ ] EC-1 — old save before F6 → graceful upgrade, no crash
[ ] EC-2 — missing SoC audio → fallback to Anomaly default + dev warning
[ ] EC-3 — hidden MCM categories → config keys intact, mods functional
[ ] EC-4 — CoP maps (Zaton) → Anomaly defaults for music/loading
[ ] EC-5 — Advanced toggle round-trip → Anomaly UI on/off
[ ] EC-6 — SoC map → CoP map transition → fade + correct music

Cross-section regression:
[ ] SC-008 — F0+F1+F2+F3a+F4+F5 acceptance non-regress

Performance:
[ ] SC-007 — FPS ≥30 в 5/5 измерениях с F6 + audio + textures active

Tester: _____________________   Date: __________
Resolution coverage: [ ] 16:9 FHD  [ ] 16:10  [ ] 21:9  [ ] 4:3
DEV_MODE off final check: [ ] PASS (no debug output)
DEV_F6_VERBOSE final check: [ ] PASS (no audio log spam)
Audio assets verified: [ ] 18/18 SoC locations have audio files
Loading screen assets verified: [ ] 18/18 SoC locations have loading screen textures
```

---

## 10. Quick-scan results (post-implement — filled ____________)

```text
QS-1 (SoC main menu assets in Anthology baseline): ___
  - Background image: ___
  - Main theme music: ___
  - Button layout XML reference: ___

QS-2 (SoC loading screen textures in Anthology baseline): ___
  - ___

QS-3 (SoC ambient audio availability): ___
  - ___

QS-4 (MCM category enumeration): ___
  - Total Anomaly MCM categories: ___
  - SoC-relevant categories (whitelist): ___
  - Hidden categories: ___

QS-5 (engine music_theme infrastructure): ___
  - ___

QS-6 (UI sound event hooks): ___
  - ___

F6 default decisions confirmed/corrected:
  - R-5 (Lua music manager): ___
  - R-8 (MCM whitelist DLTX): ___
  - R-11 (non-SoC fallback): ___
  - Total: ___ DLTX files, ___ Lua scripts, ___ XML layouts
```
