# Quickstart: F6 v2 Manual Playtest (Бес + Anthology guides integration)

**Feature**: 005-guides-fast-travel
**Audience**: разработчик/тестировщик
**Prereqs**: F0+F1+F2+F3a+F4 мёрджнуты в `main`, MO2 настроен с junction

---

## 0. Pre-flight check

```powershell
cd D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop

# F0..F4 baseline
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\valera_config.script
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\scripts\escape\mod_esc_lager_shustryi.ltx
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\shustriy.script
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\valera_hud_config.script
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\mod_system_storyids.ltx

# F6 v2 files (after implement)
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\creatures\mod_character_desc_garbage.xml
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\gameplay\dialogs_garbage_bes.xml
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\text\rus\st_dialogs_garbage_bes.xml
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\scripts\garbage\gar_bes.ltx
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\scripts\garbage\mod_gar_bes.ltx
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\misc\tm_gar_bes_quest.ltx
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\gar_bes_quest.script

# Verify mod_system_storyids.ltx contains gar_bes entry
Select-String -Pattern "gar_bes\s*=\s*200510" mods-source\Z_SoC_1.2_Dev\gamedata\configs\mod_system_storyids.ltx
```

DEV_MODE для verbose:

```text
# valera_config.script
DEV_MODE = true
```

Очистить лог: `Remove-Item "$env:USERPROFILE\Documents\STALKER-Anomaly\_appdata_\logs\xray_*.log" -ErrorAction SilentlyContinue`

---

## 1. US-1 — Бес creation + trade + quest (P1) 🎯 MVP

**Cleanup**: новая игра. Длительность: ≤1h.

### Сценарий A — Find Бес (SC-001)

1. **Start**: новая игра, спавн в Кордоне.
2. Travel на Свалку (через Anthology native guide ИЛИ пешком).
3. На Свалке: найти Беса в **neutral safe-spot** (QS-2 определит точное место). Default expectation — южный/центральный край away от bandit smart_terrains.
4. **DEV log**: `[VALERA F6 GAR_BES_QUEST] loaded (quest_required=af_blood ×3, reward=4500 RU)`.
5. **Verify SC-001**: `xr_logic.story_obj_by_id(200510)` returns Бес object (через DEV console если доступен), либо visual confirm — NPC с tag "Бес" present.

**Acceptance SC-001**: ✓ если Бес findable.

### Сценарий B — Trade (SC-002)

1. Открыть диалог с Бесом → видна "блатной" greeting фраза.
2. Выбрать **trade branch** → engine открывает standard trade UI.
3. **Verify inventory** — минимум 10 items:
   - ammo_5.45x39_fmj × 60 @ 25 RU
   - ammo_9x18_fmj × 50 @ 15 RU
   - ammo_12x70_buck × 20 @ 80 RU
   - medkit (army) × 5 @ 1500 RU
   - bandage × 10 @ 200 RU
   - af_blood × 1 @ 5000 RU
   - af_thorn × 1 @ 4500 RU
   - device_torch × 1 @ 800 RU
   - vodka × 3 @ 100 RU
   - bread × 5 @ 30 RU
4. Купить 10 патронов 9×18 → проверить: `actor:money()` decreases by 150 RU + item в инвентаре.

**Acceptance SC-002**: ✓ если ≥8 items + trade work.

### Сценарий C — Quest give (SC-003)

1. В Бес dialog → выбрать **quest branch** → видна phrase "Дело есть?".
2. Выбрать **"Кровь Камня для Беса"** (phrase 21).
3. Бес отвечает: "Принеси 3 артефакта Кровь Камня, по 1500 за каждый."
4. **Verify**:
   - info_portion `bes_quest_given` issued (`actor:has_info('bes_quest_given')` → true).
   - Quest "Кровь Камня для Беса" appears in PDA active section.
   - **DEV log**: `[VALERA F6 GAR_BES_QUEST] action_give_quest issued bes_quest_given`.

**Acceptance SC-003**: ✓.

### Сценарий D — Quest complete happy path (SC-004)

1. Покинуть Свалку → искать `af_blood` artifact (Кордон/Свалка hot anomalies).
2. Альтернативно: купить 3× af_blood у Бес ИЛИ другого trader.
3. Когда у actor 3 af_blood в инвентаре → вернуться к Бесу.
4. Open dialog → quest branch → **phrase 22 active** ("Принёс три Крови Камня").
5. Выбрать → Бес отвечает "Молоток... 4500 деревянных."
6. **Verify**:
   - Бес takes 3× `af_blood` из inventory (count = 0).
   - `actor:money()` increases by 4500 RU.
   - info_portion `bes_quest_done` issued.
   - Quest "Кровь Камня для Беса" appears as completed in PDA.
   - **DEV log**: `[VALERA F6 GAR_BES_QUEST] action_complete_quest paid 4500 RU + issued bes_quest_done`.

**Acceptance SC-004**: ✓.

### Сценарий E — Partial quest (EC-5)

1. Repeat Scenario C (get quest) на **новой игре**.
2. Найти/купить только **1 af_blood**.
3. Open dialog with Бес → quest branch → **phrase 23 active** ("Я что, на гадалку похож?").
4. **Verify**:
   - info_portion `bes_quest_done` NOT issued.
   - Quest still active in PDA.
   - actor's af_blood count unchanged (still 1, не consumed).

**Acceptance EC-5**: ✓.

### Сценарий F — Invulnerable check (EC-1, EC-2)

1. Repeat Scenario C (get quest).
2. **Try kill Бес** with weapon → Бес remains alive (INV-I3, EC-1).
3. Repeat Scenario D (complete quest).
4. **Try kill Бес** with weapon → Бес dies normally (INV-I4, EC-2).
5. **Verify**:
   - Before quest done: weapon shots → no damage to Бес (engine-enforced invulnerable).
   - After quest done: weapon shots → Бес dies (normal mortal NPC).

**Acceptance EC-1+EC-2**: ✓.

---

## 2. US-2 — Лор-обёртка (P2)

**Cleanup**: текстовая ревизия через игру или dialog inspection.

### Сценарий A — Style audit (SC-010)

1. Перечитать все 10 Бес phrases в `st_dialogs_garbage_bes.xml`:
   - `gar_bes_greet_0`, `gar_bes_trade_open`, `gar_bes_quest_what`, `gar_bes_quest_give`, `gar_bes_quest_given_ack`, `gar_bes_quest_complete`, `gar_bes_quest_done_ack`, `gar_bes_quest_partial`, `gar_bes_quest_already_done`, `gar_bes_farewell`.
2. Verify "блатной" vocabulary markers (per gar_bes_dialog.contract.md §2 audit checklist):
   - phrase contains words like: "лошарик", "прибарахлиться", "потрепаться", "пошарь", "мусли", "нянька", "слышь", "Большая Земля", "тыща", "гадалка", "базар", "катись".
3. **Verify**:
   - ≥80% (8/10) phrases имеют ≥1 "блатной" marker.

**Acceptance SC-010**: ✓.

### Сценарий B — No F4 phrase duplication (SC-011)

1. Cross-check F6 phrases vs F4 NPC phrases (Сидорович/Барин/Сахаров/Доктор/Стрелок).
2. **Verify**:
   - Никакая F6 phrase не идентична F4 phrase (verbatim).

**Acceptance SC-011**: ✓.

---

## 3. Anthology integration verification (SC-020, SC-021)

**Cleanup**: новая игра.

### Сценарий A — Travel Cordon→Garbage (SC-020)

1. Новая игра → дойти до Кордона.
2. Найти any default Anthology stalker guide (typical location — у Сидоровича camp или возле level changer).
3. Открыть диалог → travel branch доступен.
4. Travel to **Свалка** за 1000 RU.
5. **Verify**:
   - `actor:money()` decreases by 1000 RU.
   - Actor teleports на Garbage.
   - Бес findable post-travel (US-1 SC-001 repeat).
6. **DEV log**: Anthology guide standard log entries (не наш).

**Acceptance SC-020**: ✓.

### Сценарий B — Blocker check (SC-021)

1. Same default guide на Кордоне.
2. Open travel dialog → list destinations.
3. **Verify**:
   - Pripyat / Radar / X18 / X16 / X10 / brainlab / warlab / bunker / ЧАЭС / Саркофаг / Генераторы **НЕ** в list (Anthology blocked per `tbl_ignore_Locations`).

**Acceptance SC-021**: ✓.

---

## 4. Cross-section regression (SC-091)

**Cleanup**: новая игра.

### Сценарий A — F0..F4 acceptance re-run

1. **F0**: cleanup files present (valera_config, _backup directory) — ✓.
2. **F1**: 4 NPC (Толик/Фанат/Лис/Шустрый) invulnerable до их quests — try kill, verify alive — ✓.
3. **F2**: Шустрый delivery via тайник + ПДА; migration freedom dialog; unique weapon quest — full playthrough or smoke test — ✓.
4. **F3a**: 4-bar HUD visible on 1920×1080, hybrid animation, no flash on load — visual check — ✓.
5. **F4**: critical path Сидорович→ЧАЭС playable (smoke check, не full 12h) — ✓.

**Acceptance SC-091**: все ✓.

---

## 5. FPS measurement (SC-092)

**Cleanup**: any save in any location.

1. Enable FPS overlay (MSI Afterburner или engine debug).
2. На Кордоне у Сидоровича: measure 1 minute average FPS.
3. На Свалке у Беса: measure 1 minute average FPS.
4. **Verify**: FPS ≥30 на минимальных настройках в обеих точках.

**Acceptance SC-092**: ✓ if all measurements ≥30 FPS.

---

## 6. DEV_MODE команды

| Команда | Назначение | Acceptance |
|---------|-----------|------------|
| `exec gar_bes_quest.force_complete_quest` | Force-skip quest cycle | EC-7 / smoke testing |
| (existing F4 DEV cmds work с активным F6) | `dump_story_ids`, `dump_info_portions` continue working | SC-091 (no regression) |

При DEV_MODE = false — все debug log silent.

---

## 7. Acceptance Sign-off Sheet

```text
=== F6 v2 Manual Playtest Sign-off ===

US-1 (P1) Бес creation + trade + quest:
[ ] SC-001 — Бес findable в neutral safe-spot на Свалке
[ ] SC-002 — Trade inventory ≥8 items, обмен работает
[ ] SC-003 — Quest "Кровь Камня" дан + active в PDA
[ ] SC-004 — Quest complete: 3× af_blood taken, 4500 RU paid, info issued
[ ] SC-005 — 0 lua errors за 30 мин с Бес interaction

US-2 (P2) Лор:
[ ] SC-010 — ≥80% phrases в "блатной" ТЧ-style
[ ] SC-011 — Нет дублей с F4 NPC phrases

Anthology integration:
[ ] SC-020 — Cordon→Garbage travel через native guide работает
[ ] SC-021 — Blocked locations (Pripyat/Radar/ЧАЭС) недоступны

Edge cases:
[ ] EC-1 — Бес invulnerable до quest done
[ ] EC-2 — Бес mortal после quest done
[ ] EC-5 — Partial quest (insufficient artifacts) handled correctly

Cross-section:
[ ] SC-090 — 2h геймплея без crashes от F6
[ ] SC-091 — F0+F1+F2+F3a+F4 acceptance продолжают passing
[ ] SC-092 — FPS ≥30 maintained

Tester: _____________________   Date: __________
```

---

## 8. Quick-scan results (fill on implement)

```text
QS-1 (stalker_marginal community):  ____________________ (exists / fallback to stalker)
QS-2 (Свалка neutral safe-spot):    ____________________ (final gvid + lvid + position)
QS-3 (af_blood + spawns):           ____________________ (verified / alternative artifact used)
QS-4 (10 trade items existence):    ____________________ (verified / substitutions made)
QS-5 (dialog registration):         ____________________ (DLTX vs direct system.ltx edit)

F6 v2 default decisions confirmed/corrected: ____________________________
```
