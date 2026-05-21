# Quickstart: F5 Manual Playtest

**Feature**: 005-warfare-story-gated
**Audience**: разработчик/тестировщик
**Prereqs**: F0+F1+F2+F3a+F4 мёрджнуты в `main`, MO2 настроен с junction
**Ключевые решения**: CQ1=D (Hybrid), CQ2=A (Defense-in-depth), CQ3=A (Кордон normal), CQ4=B (Lazy DLTX, 0 Lua default)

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

# F5 files (after implement)
# Region-level DLTX patches (~4-5)
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\misc\simulation_objects_props\mod_simulation_objects_props_darkvalley_1_region.ltx
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\misc\simulation_objects_props\mod_simulation_objects_props_yantar_1_region.ltx
# Smart-level DLTX patches (~10-12)
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\misc\simulation_objects_props\mod_simulation_objects_props_garbage_2_smart.ltx
# Lua orchestrator (FALLBACK only — may not exist if DLTX-only path works)
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\warfare_story_gates.script
```

Включить DEV_MODE + F5 verbose флаг:

```text
# valera_config.script
DEV_MODE = true
DEV_F5_VERBOSE = false   # включать только для детального дебага sim_avail re-evaluation
```

Очистить лог: `Remove-Item "$env:USERPROFILE\Documents\STALKER-Anomaly\_appdata_\logs\xray_*.log" -ErrorAction SilentlyContinue`

---

## 1. US-1 — Story NPC survival (P1) 🎯 MVP

**Cleanup**: новая игра. **Длительность**: ~30 мин playtest.

### Сценарий — Travel через warfare-активные регионы

**Цель**: проверить что все story-critical NPCs выживают при warfare squads в активных регионах (Кордон/Свалка/Бар/Янтарь).

1. **Start**: новая игра. Спавн в палатке Сидоровича на Кордоне.
2. **Verify**: Сидорович жив и доступен для диалога.
3. Открыть диалог с Сидоровичем → принять первый квест.
4. **DEV cmd**: `exec xr_effects.dump_story_ids` → записать все story NPC IDs в диапазоне 200000..299999.
5. Играть ~10 мин на Кордоне — наблюдать warfare squad'ы ( Anthology default: Кордон warfare-active с начала per CQ3=A ).
6. **Verify**: Лис, Фанат, Толик, Шустрый — все живы. F1 invulnerable + F5 `sim_avail=false` на их smart_terrains (defense-in-depth per CQ2=A).
7. Переход на Свалку через level-changer.
8. **Verify**: Барин на позиции, `sim_avail=false` на его smart_terrain.
9. Найти Бес/`gar_hellcar` в `gar_smart_terrain_3_7`. **Verify**: жив, smart_terrain не принимает warfare squads.
10. Переход на Бар → Янтарь.
11. **Verify**: Сахаров жив, invulnerable до `radar_brain_burner_killed` (F4 patch).
12. Пройти до X16 → деактивация → `info_portion radar_brain_burner_killed`.
13. Вернуться к Сахарову → **verify**: mortal (quest done) но всё ещё жив (warfare squad'ы не спавнятся на его smart_terrain).

### Acceptance (US-1)

- **SC-001**: 0 story NPCs killed by warfare squads за 30 минут → ✓
- **DEV dump**: `dump_story_ids` показывает все story NPC alive
- **EC-1 verify**: console `give_info dar_x18_done` без прохождения X-18 → Тёмная Долина unlock не должен ломать NPC survival
- **EC-2 verify**: повторный `give_info dar_x18_done` (idempotent) → no error, no crash

---

## 2. US-2 — Progressive unlock (P1) 🎯 MVP

**Cleanup**: новая игра. **Длительность**: ~30-45 мин.

### Сценарий — Dark Valley unlock через X-18 milestone

**Цель**: проверить staged warfare unlock — DLTX conditional `sim_avail = {+dar_x18_done} true, false` активирует warfare в Тёмной Долине после X-18.

#### Шаг 1: Pre-milestone verification (Acceptance Scenario 1)

1. Новая игра → Кордон.
2. **DEV cmd**: `exec xr_effects.dump_warfare_status` (или эквивалент из F5 DEV-команд, FR-093).
3. **Verify**: Тёмная Долина smart_terrains = `sim_avail=false` (warfare-locked, Тёмная Долина — story-progression регион per FR-001).
4. Переход на Свалку → Агропром → Тёмная Долина (через level-changer, до X-18).
5. **Verify**: в Тёмной Долине нет warfare squad spawn'а за 3 мин наблюдения.

#### Шаг 2: Milestone trigger (Acceptance Scenario 2)

6. Вернуться → пройти X-18 → `info_portion x18_completed` (или `dar_x18_done`).
7. **DEV cmd**: `dump_warfare_status` → Тёмная Долина smart_terrains ещё `sim_avail=false` (lazy expectation: engine hasn't re-evaluated yet per CQ4=B).
8. **Verify**: это ожидаемо, не баг — unlock происходит на next level load.

#### Шаг 3: Post-milestone level visit (Acceptance Scenario 3)

9. Travel в Тёмную Долину (level load trigger).
10. **DEV cmd**: `dump_warfare_status` → Тёмная Долина smart_terrains = `sim_avail=true`.
11. **Verify**: warfare squads visible/spawning в первые 5 min playtime.
12. Наблюдать 2-3 squad spawn цикла → verify faction vs faction combat.

### Acceptance (US-2)

- **SC-002**: после X-18 milestone + travel в Тёмную Долину → warfare active (verified via `dump_warfare_status` = active OR visual squad spawn).
- **SC-003**: save/load preserves unlock state (проверяется в §3).
- **US-2 Acceptance Scenario 1** ✓ — Тёмная Долина pre-milestone = `sim_avail=false`
- **US-2 Acceptance Scenario 2** ✓ — post-milestone pre-visit = ещё `sim_avail=false` (lazy)
- **US-2 Acceptance Scenario 3** ✓ — post-milestone + visit = `sim_avail=true` + squads visible

---

## 3. US-3 — Save/load resilience (P2)

**Cleanup**: продолжаетя с US-2 (после X-18 milestone).

### Сценарий — Save mid-progression → load → verify

1. После X-18 milestone + travel в Тёмную Долину (warfare active).
2. **DEV cmd**: `dump_warfare_status` → записать результат (Тёмная Долина = active).
3. Сохранить (F5 quick-save).
4. Выйти в главное меню.
5. Загрузить save.
6. **DEV cmd**: `dump_warfare_status` → **verify**: Тёмная Долина = active (info_portion persisted, DLTX conditional re-evaluated).
7. Наблюдать 2 мин → warfare squads продолжают spawn.

### Acceptance (US-3)

- **SC-003**: 1/1 save/load тест — warfare unlock state preserved → ✓
- Engine info_portion persistence + DLTX conditional re-evaluation подтверждены (per CQ4=B + FR-020).

---

## 4. Edge cases (EC-1..EC-5)

### EC-1 — Console `give_info` bypass

1. Новая игра → Кордон.
2. Console: `give_info dar_x18_done` (без прохождения X-18).
3. Travel в Тёмную Долину → **verify**: warfare active (info-driven, не behavior-driven per FR-010).
4. **Acceptance**: unlock работает через console bypass → ✓

### EC-2 — Multiple info_portions same region

1. Если несколько milestone info_portions мапят на один регион (e.g., `dar_x18_done` + `yan_x16_done` → Тёмная Долина) — verify idempotent unlock.
2. Console: `give_info dar_x18_done` → travel Тёмная Долина → verify active.
3. `give_info yan_x16_done` → re-enter Тёмная Долина → verify: no error, no crash, state unchanged (already active).
4. **Acceptance**: idempotent → ✓

### EC-3 — Save during warfare combat

1. В Тёмной Долине с active warfare — дождаться squad combat.
2. Сохранить mid-combat → load → verify: combat restored, no crash, no duplicate squads.
3. **Acceptance**: engine-managed (F5 не должен сломать) → ✓

### EC-4 — Pre-milestone spawn attempt

1. Новая игра → travel Тёмная Долина (до X-18).
2. Наблюдать 3 мин → **verify**: `sim_avail=false` prevents squad spawn. No error, no log spam.
3. **Acceptance**: silent prevention → ✓

### EC-5 — New game from old save

1. Загрузить save ДО F5 deployment (если доступен).
2. **Verify**: F5 orchestrator re-validates info_portions на first load callback.
3. Если Lua fallback (`warfare_story_gates.script`) существует → verify log: `[warfare_story_gates] re-validated state on load`.
4. Если DLTX-only → verify engine auto-re-evaluates conditionals.
5. **Acceptance**: graceful handling → ✓

---

## 5. Cross-section regression (SC-004, SC-091)

После US-1..US-3 + EC acceptance — re-run F0+F1+F2+F3a+F4 quicktest scenarios:

- **F0**: cleanup config files present, `valera_config.script` содержит `DEV_F5_VERBOSE`
- **F1**: 4 NPC (Толик/Фанат/Лис/Шустрый) invulnerable до их quests done — F5 `sim_avail=false` layer не сломал F1 `invulnerable=true` (defense-in-depth per CQ2=A)
- **F2**: Шустрый delivery via тайник + ПДА + migration + unique quest
- **F3a**: 4-bar HUD visible on 1920×1080, hybrid animation, no flash on load
- **F4**: `dump_story_ids` → все story IDs в range 200000..299999, `dump_info_portions` → info_portions корректны, `jump_to_level` → 16/16 pass

### Acceptance (cross-section)

- **SC-004**: F0+F1+F2+F3a+F4 acceptance не сломаны при F5 active → 0 регрессий → ✓
- **SC-091**: explicit regression check — все predecessor feature acceptance scenarios pass

---

## 6. FPS measurement (SC-005)

### Сценарий — FPS под нагрузкой F5 + warfare

1. Новая игра → пройти до X-18 → unlock Тёмная Долина → travel туда.
2. **Verify**: warfare active (squads spawning).
3. В консоли: `rs_stats on` (или等效ный Anomaly FPS display).
4. Измерить FPS в 5 точках:
   - (a) В центре Тёмной Долины с ~10 visible NPCs
   - (b) Возле smart_terrain с active combat
   - (c) На Кордоне (warfare-active per CQ3=A)
   - (d) На Свалке с 2+ squad encounters
   - (e) В Баре (high NPC density)
5. **Acceptance SC-005**: FPS ≥30 в 5/5 измерениях.
6. Если Lua orchestrator fallback (`warfare_story_gates.script`) существует → verify no per-frame overhead (`DEV_F5_VERBOSE` off → 0 log spam).

---

## 7. Acceptance Sign-off Sheet

```text
=== F5 Manual Playtest Sign-off ===

US-1 (P1) Story NPC survival:
[ ] SC-001 — 0 story NPCs killed by warfare squads за 30 min
[ ] EC-1 — console give_info bypass works
[ ] EC-2 — idempotent unlock (multiple info_portions)

US-2 (P1) Progressive unlock:
[ ] SC-002 — warfare active after milestone + first region visit
[ ] US-2 Scenario 1 — Тёмная Долина pre-milestone = sim_avail=false
[ ] US-2 Scenario 2 — post-milestone pre-visit = lazy (not yet active)
[ ] US-2 Scenario 3 — post-milestone + visit = active + squads visible

US-3 (P2) Save/load resilience:
[ ] SC-003 — save/load preserves warfare unlock state (1/1)

Edge cases:
[ ] EC-1 — console give_info bypass
[ ] EC-2 — multiple info_portions same region (idempotent)
[ ] EC-3 — save during combat → load restored
[ ] EC-4 — pre-milestone spawn attempt → silent prevention
[ ] EC-5 — old save + F5 load → graceful handling

Cross-section regression:
[ ] SC-004 — F0+F1+F2+F3a+F4 acceptance non-regress
[ ] SC-091 — explicit predecessor feature check

Performance:
[ ] SC-005 — FPS ≥30 в 5/5 измерениях с F5 + warfare active

Tester: _____________________   Date: __________
Resolution coverage: [ ] 16:9 FHD  [ ] 16:10  [ ] 21:9  [ ] 4:3
DEV_MODE off final check: [ ] PASS (no debug output)
DEV_F5_VERBOSE final check: [ ] PASS (no sim_avail log spam)
```

---

## 8. Quick-scan results (post-implement — filled 2026-05-21)

```text
QS-1 (engine re-evaluates sim_avail на level load): CONFIRMED
  - xr_logic.parse_condlist parses sim_avail as CONDLIST in simulation_objects.script
  - Re-evaluated on level load via AddUniqueCall main_loop
  - Pure DLTX path viable. NO Lua orchestrator needed.

QS-2 (story-critical smart_terrain enumeration, D-5): 8 entries
  Smart-level protected NPCs (in warfare-active regions):
  1. esc_smart_terrain_5_7 — Сидорович (escape, gate: esc_kill_bandits_quest_kill)
  2. esc_smart_terrain_2_12 — Фанат/Wolf/medic (escape, gate: escape_lager_leader_done)
  3. esc_smart_terrain_4_11 — Толик (escape, gate: tutorial_wounded_help)
  4. esc_smart_terrain_7_11 — Шустрый/bandits (escape, gate: esc_shustryi_quest_unique_completed)
  5. gar_smart_terrain_3_7 — Бес/hellcar (garbage, gate: gar_barin_found)
  6. bar_dolg_general — Петренко/Voronin (bar, gate: bar_arrived)
  7. bar_visitors — Barkeep/informator (bar, gate: bar_arrived)
  8. yan_smart_terrain_6_4 — Сахаров (yantar, gate: yan_sakharov_quest_given)

  Not found (no smart_terrain assignment — spawned via script):
  - Лис (Lis) — no dedicated smart_terrain in escape
  - Барин (Barin) — no dedicated smart_terrain in garbage

QS-3 (milestone info_portion → region mapping, D-6): 5 entries
  Region-level gates (storyline-progression regions):
  1. darkvalley (l04_darkvalley) — x18_completed — 27 smarts
  2. yantar (l08_yantar) — yan_sakharov_quest_given — 20 smarts
  3. radar (az_radar) — radar_brain_burner_killed — 40 smarts
  4. pripyat (l11_pripyat) — pri_arrived — 22 smarts
  5. sarcophagus (l12u_sarcofag) — sarc_entered — 4 smarts

  Source: valera_endings.script CRITICAL_PATH_INFO table (L69-85)

QS-4 (F1/F5 coexistence): PASS
  - F1 patches in configs/scripts/escape/ modify invulnerable property only
  - F5 patches in configs/misc/simulation_objects_props/ modify sim_avail only
  - Zero file overlap, different properties, different directories

QS-5 (Lua orchestrator needed?): NO — pure DLTX confirmed
  - No warfare_story_gates.script created
  - T026 SKIPPED

F5 default decisions confirmed/corrected:
  - CQ4=B (Lazy DLTX) ✅ confirmed
  - CQ1=D (Hybrid) ✅ 9 DLTX files: 4 smart + 5 region
  - CQ2=A (Defense-in-depth) ✅ F1+F5 independent layers
  - CQ3=A (Кордон normal) ✅ no region gate on escape
  - Total: 121 smart_terrain section overrides across 9 DLTX files
```
