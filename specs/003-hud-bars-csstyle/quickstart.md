# Quickstart: F3a Manual Playtest

**Feature**: 003-hud-bars-csstyle
**Audience**: разработчик / тестировщик, выполняющий приёмочные сценарии для F3a HUD
**Prereqs**: F0 + F1 + F2 мёрджнуты в `main`, MO2 настроен с junction на `mods-source/Z_SoC_1.2_Dev/`

---

## 0. Pre-flight check

```powershell
# В корне репо
cd D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop

# Проверить, что F0 baseline на месте
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\valera_config.script
# Должно быть True

# Проверить, что F1 + F2 ассеты на месте (косвенный санитарный чек)
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\scripts\escape\mod_esc_lager_shustryi.ltx
# Должно быть True

# F3a файлы (после implement)
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\valera_protector.script
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\valera_hud_config.script
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\valera_hud_utils.script
```

Включить DEV_MODE для verbose-логов:

```powershell
# Открыть mods-source\Z_SoC_1.2_Dev\gamedata\scripts\valera_config.script
# Установить:
#   DEV_MODE        = true
#   DEV_F3A_VERBOSE = true   ; per-frame HUD logs (опционально, для дебага анимации)
#   WARNING: DEV_F3A_VERBOSE produces ~20MB/hour of logs at 60fps!
#            Не оставлять включённым для длительных сессий (review fix).
```

Очистить лог:

```powershell
Remove-Item "$env:LOCALAPPDATA\GSC Game World\STALKER-COP\logs\xray_*.log" -ErrorAction SilentlyContinue
# или путь Anomaly: %userprofile%\Documents\STALKER-Anomaly\_appdata_\logs\
```

---

## 1. US-1 — 4-bar HUD рендер (P1)

**Cleanup**: новая игра. Стандартное разрешение 1920×1080.

### Сценарий A — базовый рендер (AS-1..AS-2)

1. **Start**: новая игра, актор спавнится в Кордоне у Сидоровича.
2. **Подождать ≤2 секунды** после прогрузки экрана (INIT_DELAY_S).
3. Проверить визуально:
   - В **правом нижнем углу** видны **четыре** горизонтальные полоски (AS-1).
   - **Порядок сверху вниз**: HP (красный) / Броня (синий) / Стамина (голубой) / Радиация (жёлтый).
   - Полоски расположены **над зоной счётчика патронов** активного оружия (FR-006).
   - **НЕТ текстовых лейблов** "HP" / "ARM" / "PWR" / "RAD" над полосками (FR-008, SC-005).
4. **DEV_MODE log**: `[VALERA HUD] state: inactive → active, pos=(1670, 930), screen=(1920x1080)`

**Acceptance**: SC-001 ✓, SC-005 ✓.

### Сценарий B — реакция на изменение параметров (AS-2..AS-5)

1. **HP** (FR-005 hybrid down-instant):
   - Подойти к мутанту (плоть, slepy dog) и пропустить удар.
   - Проверить: полоска HP **мгновенно** сокращается (≤16мс), визуально один frame.
   - **DEV_MODE log**: `[VALERA HUD] bar=health target=0.60 displayed=0.60 (instant down)`
2. **Броня** (AS-3):
   - Купить у Сидоровича стандартный комбинезон новичка (3000 RU).
   - Надеть → подождать ≤500мс → полоска Броня появляется на 100%.
   - Получить попадание от мутанта → полоска Броня сокращается (durability падает).
3. **Стамина** (AS-4):
   - Побежать (Shift + W).
   - Проверить: полоска Стамина плавно убывает в реальном времени (мгновенно вниз).
   - Перестать бежать → стамина начинает восстанавливаться → полоска **плавно** растёт (lerp 200мс).
   - **DEV_MODE log**: `[VALERA HUD] bar=stamina target=0.50 displayed=0.45 (lerp delta=0.025)` каждый кадр.
4. **Радиация** (AS-5):
   - Дойти до радиоактивной зоны (Кордон — у антенн ЧАЭС-связи).
   - Проверить: полоска Радиация **появляется** (была скрыта при rad=0%, FR-034) и растёт.
   - Уйти из зоны → радиация падает → полоска плавно сокращается → при 0% — скрывается полностью.

**Acceptance**: SC-002 ✓ (если перцептивно цвета совпадают с мокапом), SC-003 ✓, SC-004 ✓.

### Сценарий C — гибридная анимация (FR-005, SC-003)

1. HP=100%. Получить **сильный удар** (например, выстрел из дробовика по броне на 60%).
2. Записать видео или открыть DEV_MODE log.
3. Проверить:
   - **На уменьшение**: HP полоска **скачком** сократилась в течение ≤16мс (1 кадр при 60fps).
   - НЕТ плавной анимации вниз.
4. Использовать аптечку (медикит).
5. Проверить:
   - **На увеличение**: HP полоска **плавно** растёт за 200мс (12 кадров).
   - НЕТ мгновенного скачка вверх.
6. **DEV_MODE log**: соответствующие записи `instant down` vs `lerp delta`.

**Acceptance**: SC-003 ✓.

### Сценарий D — скрытие HUD при меню (AS-6, FR-007)

1. HUD активен.
2. Открыть инвентарь (I).
3. Проверить: **HUD скрылся** (4 полоски не видны).
   - **DEV_MODE log**: `[VALERA HUD] state: active → hidden (GUI_on_show)`
4. Закрыть инвентарь.
5. Проверить: HUD восстановился.
   - **DEV_MODE log**: `[VALERA HUD] state: hidden → active (GUI_on_hide)`
6. Повторить для КПК (P), карты (M), диалога NPC.

**Acceptance**: AS-6 (US-1) ✓.

---

## 2. US-2 — Бар брони независимо от slot config (P1)

**Cleanup**: новая игра.

### Сценарий A — outfit при `slot_active_7 = false` (FR-011, AS-1..AS-4)

1. **Подтвердить** в `mods-source/Z_SoC_1.2_Dev/gamedata/configs/system.ltx`: `slot_active_7 = false`.
2. Новая игра, дойти до Сидоровича.
3. **Без outfit** — проверить: полоска Броня **скрыта** (FR-034 + I-A3 — `find_equipped_outfit == nil` → durability=0 → Show(false)).
4. Купить и **надеть** стандартный комбинезон новичка (durability 100%).
5. Подождать ≤500мс.
6. Проверить:
   - Полоска Броня **появилась**, заполнена на 100%.
   - **DEV_MODE log**: `[VALERA HUD] outfit found in slot=N (slot_active_7=false), condition=1.00`
7. Подойти к слепому псу и принять несколько укусов.
8. Проверить:
   - Полоска Броня **сокращается** пропорционально durability (FR-013).
   - При durability=50% — полоска ровно на 50% длины (±2%, FR-033).

**Acceptance**: SC-010 ✓, AS-1 ✓, AS-4 ✓.

### Сценарий B — смена outfit (AS-5)

1. Из A: надет комбинезон 50% durability.
2. Снять комбинезон → полоска Броня **скрывается** в течение ≤500мс.
3. Купить и надеть **экзоскелет** (или другой outfit, 100% durability).
4. Закрыть инвентарь.
5. Проверить:
   - Полоска Броня **обновилась** на новое значение (≈100%) в течение ≤500мс.
   - НЕТ "залипания" предыдущего 50% значения.

**Acceptance**: SC-011 ✓, SC-012 ✓, AS-5 ✓.

### Сценарий C — разные классы outfit

Если в моде доступны разные классы outfit (light / heavy / scientific) — повторить A для каждого:

1. **Комбинезон** (light) → Броня видна, корректное значение.
2. **СКАТ-9 / экзоскелет** (heavy) → то же.
3. **Научный костюм** → то же.
4. **Бронекостюм Свободы / Долга** → то же.

Каждый раз — `DEV_MODE log` показывает slot, в котором найден outfit (через `find_equipped_outfit` slot-loop iteration).

**Acceptance**: SC-010 ✓ (вариация по outfit классам).

---

## 3. US-3 — Адаптивность под разрешения (P2)

**Cleanup**: новая игра для каждого разрешения.

### Resolution matrix — 4 запуска

#### Запуск 1: 1920×1080 (16:9 FHD, эталон)

1. Установить в Anomaly Options → Video → Resolution: **1920×1080**.
2. Перезапустить игру.
3. Новая игра, прогрузка.
4. Проверить (AS-1):
   - HUD в правом нижнем углу.
   - НЕ перекрывает счётчик патронов.
   - НЕ перекрывает мини-карту (если она в правом верхнем).
   - НЕ выходит за границу экрана.
5. **Сделать screenshot**. Сохранить в `_appdata_/screenshots/f3a_1920x1080.png`.
6. **DEV_MODE log**: `[VALERA HUD] screen=(1920, 1080), pos=(1670, 930)`

**Acceptance**: SC-020 ✓.

#### Запуск 2: 1920×1200 (16:10)

1. Options → Resolution → **1920×1200**. Перезапуск.
2. Повторить шаги 3-6.
3. Проверить:
   - Относительное положение полосок **то же**, что в Запуск 1 (визуально те же 4 полоски над патронами).
   - Без смещения вправо или вверх.
4. Screenshot → `f3a_1920x1200.png`.
5. **DEV_MODE log**: `pos=(1670, 1050)` — корректное смещение вниз на 120px.

**Acceptance**: SC-021 ✓, AS-2 ✓.

#### Запуск 3: 3440×1440 (21:9 UWFHD)

1. Options → Resolution → **3440×1440** (если поддерживается монитором / тестовой машиной). Если нет — пропустить, отметить в sign-off как **DEFERRED** до доступа к ультрашироким.
2. Повторить шаги 3-6.
3. Проверить:
   - HUD **прижат к правому краю** экрана (FR-022).
   - НЕ сдвинулся к центру (если был бы расчёт от центра — это сломало бы).
4. Screenshot → `f3a_3440x1440.png`.
5. **DEV_MODE log**: `pos=(3190, 1290)` — корректное прижатие.

**Acceptance**: SC-022 ✓, AS-3 ✓.

#### Запуск 4: 1024×768 (4:3, legacy fallback)

1. Options → Resolution → **1024×768**. Перезапуск.
2. Повторить шаги 3-5.
3. Проверить:
   - HUD **видим** в правом нижнем углу.
   - Может частично перекрывать счётчик патронов — **acceptable** (FR-023, legacy fallback).
   - **НЕТ lua-ошибок** в логе (FR-023 + SC-023).
4. Screenshot → `f3a_1024x768.png`.

**Acceptance**: SC-023 ✓, AS-4 ✓.

### Сравнение screenshots с мокапом

После 4 запусков сравнить screenshots с мокапом [`image15.jpeg`](../../docs/ui-mockups/image15.jpeg) (только базовое разрешение 1920×1080):

1. Открыть `f3a_1920x1080.png` и `image15.jpeg` рядом.
2. Проверить визуально:
   - Цвета совпадают (HP красный, Броня синий, Стамина голубой, Радиация жёлтый) ±10% RGB.
   - Полоски тонкие, прямоугольные.
   - Полупрозрачный тёмный фон под цветом.
   - НЕТ текстовых лейблов.
3. Если расхождение по цвету > 10% — корректировка `COLOR_*` констант в `valera_hud_config.script`.

**Acceptance**: SC-002 ✓, SC-005 ✓.

---

## 4. US-4 — Edge cases (P3)

**Cleanup**: для каждого сценария — отдельный старт.

### Сценарий A — load save с изменёнными параметрами (FR-031, AS-1)

1. Новая игра, пройти 30 минут реального времени:
   - Получить урон (HP=50%).
   - Изнашать броню (Броня=75%).
   - Войти и выйти из радзоны (Рад=20%).
2. Сохраниться (F5).
3. Выйти в главное меню.
4. Загрузить сейв.
5. Проверить:
   - В течение ≤2 секунд после прогрузки HUD появляется.
   - HUD **сразу показывает** HP=50%, Броня=75%, Рад=20%.
   - **НЕТ флэш-анимации** "100% → 50%" — полоски стартуют с правильных значений мгновенно (I-B4, FR-031).
6. **DEV_MODE log**: `[VALERA HUD] first update after load: instant snap (just_loaded=true)`

**Acceptance**: SC-030 ✓, AS-1 ✓.

### Сценарий B — диалог с NPC (AS-2)

1. HUD активен.
2. Подойти к Сидоровичу, открыть диалог.
3. Проверить: HUD **скрылся** во время диалога.
4. Выйти из диалога.
5. Проверить: HUD восстановился, значения корректные.

**Acceptance**: AS-2 (US-4) ✓.

### Сценарий C — 1 час без lua-ошибок (SC-031)

1. Запустить игру с DEV_MODE=true, DEV_F3A_VERBOSE=false.
2. Играть **1 час реального времени**:
   - Перемещение по уровням, бой, сон, торговля, диалоги, инвентарь, КПК.
3. Открыть лог: `_appdata_/logs/xray_<username>.log` (или `xray.log`).
4. Поискать:
   - `[error] valera_protector` → должно быть **0 совпадений**.
   - `lua error` ИЛИ `assert` ИЛИ `crash` → должно быть **0 совпадений** в связке с F3a.

**Acceptance**: SC-031 ✓.

### Сценарий D — death scene (AS-4)

1. HUD активен.
2. Спровоцировать смерть ГГ (зайти в радиозону, не лечиться → HP=0).
3. Проверить:
   - При HP=0 → срабатывает death scene (стандартная Anomaly анимация).
   - HUD **скрывается** одновременно со смертью (FR-032, `on_actor_net_destroy`).
   - **DEV_MODE log**: `[VALERA HUD] destroy_hud(): removing from render`

**Acceptance**: AS-4 (US-4) ✓.

### Сценарий E — DEV_MODE=false → нет debug-принтов (SC-032)

1. Открыть `valera_config.script`, установить `DEV_MODE = false`.
2. Запустить игру, играть 5 минут.
3. Открыть лог.
4. Поискать `VALERA HUD` → должно быть **0 совпадений** (production-ready).
5. Однако **lua errors / asserts** (если вдруг возникнут) — всё равно видны (INV-CB9), это не блокируется DEV_MODE гейтом.

**Acceptance**: SC-032 ✓, AS-5 ✓.

### Сценарий F — Level transition (review fix)

1. HUD активен на Кордоне.
2. Перейти на другую локацию (например, Агропром через быстрое перемещение или пешком).
3. Дождаться полной прогрузки нового уровня.
4. Проверить:
   - HUD **появился** корректно через ≤2 секунды после прогрузки.
   - Значения полосок соответствуют актуальным параметрам ГГ (не "залипли" от предыдущего уровня).
   - **НЕТ** дублей HUD (визуально не видно удвоенных полосок).
   - В логе нет lua-ошибок от `valera_protector` / `valera_hud_*`.
5. Вернуться на Кордон, повторить проверку.

**Acceptance**: level transition HUD ✓.

---

## 5. Кросс-секционный smoke-test (SC-040, SC-041)

**Cleanup**: новая игра.

1. Включить DEV_MODE=true.
2. Запустить игру с активным F3a HUD.
3. Сделать **полный путь** (5 часов реального времени), включая:
   - F1 сценарии (NPC invulnerable — попытка убить Сидоровича / Шустрого).
   - F2 сценарии (заказ у Шустрого, миграция, квест на unique оружие).
   - Стандартный геймплей: бой, торговля, аномалии, артефакты, выживание.
4. Проверить:
   - **0 вылетов**, связанных с HUD / script callbacks (SC-040).
   - F1 + F2 acceptance criteria **продолжают выполняться** при включённом F3a (SC-041).
   - HUD стабильно работает на протяжении всех 5 часов.
5. Открыть лог: 0 lua errors от `valera_protector` / `valera_hud_*` (refresher SC-031).

**Acceptance**: SC-040 ✓, SC-041 ✓.

---

## 6. DEV_MODE команды

| Команда (console) | Назначение |
|-------------------|-----------|
| `valera_config.DEV_MODE = true` | Toggle через console (если поддерживается X-Ray) — или редактирование файла |
| `valera_config.DEV_F3A_VERBOSE = true` | Per-frame logs (для дебага анимации/lerp) |
| `force_hud_destroy` | DEV-only: ручной вызов `destroy_hud()` для тестов EC-4 |
| `force_hud_start` | DEV-only: пересоздать HUD после destroy |
| `dump_hud_state` | DEV-only: вывести в console текущие displayed/target для всех 4 баров |

(Console-команды реализуются опционально на implement-фазе через `level.add_call` или эквивалент.)

---

## 7. Acceptance Sign-off Sheet

После прохождения всех сценариев заполнить:

```text
=== F3a Manual Playtest Sign-off ===

US-1 (P1) 4-bar HUD:
[ ] SC-001 — 5/5 запусков: HUD виден в ≤2 сек, 4 полоски в правом нижнем углу
[ ] SC-002 — Цвета совпадают с мокапом image15 в пределах ±10% RGB
[ ] SC-003 — Hybrid lerp: мгновенно вниз, плавно вверх (200мс ±50мс) в 5/5 тестов
[ ] SC-004 — Точность отображения ±2% (HP=50/30/10%, Rad=20/50/80%)
[ ] SC-005 — НЕТ текстовых лейблов в 5/5 запусков

US-2 (P1) Бар брони:
[ ] SC-010 — 5/5 тестов с разными outfit: бар работает при slot_active_7=false
[ ] SC-011 — Смена outfit обновляет бар в ≤500мс в 5/5 тестов
[ ] SC-012 — Снятие outfit → бар скрывается / 0% без залипания

US-3 (P2) Адаптивность:
[ ] SC-020 — 1920×1080: HUD корректно, не перекрывает critical UI
[ ] SC-021 — 1920×1200 (16:10): то же
[ ] SC-022 — 3440×1440 (21:9): прижат к правому краю
[ ] SC-023 — 1024×768 (4:3): видим, без crash

US-4 (P3) Edge cases:
[ ] SC-030 — Load save: значения корректные сразу, без флэш-анимации
[ ] SC-031 — 1 час без lua-ошибок в логе
[ ] SC-032 — DEV_MODE=false: нет debug-принтов в логе

Cross-cutting:
[ ] SC-040 — 5 часов без вылетов
[ ] SC-041 — F1 + F2 acceptance criteria не сломаны при активном F3a

Visual regression:
[ ] Screenshot 1920×1080 совпадает с мокапом image15
[ ] Screenshot 21:9 показывает прижатие к правому краю

Tester: _____________________   Date: __________
Resolution coverage: [ ] 16:9 FHD  [ ] 16:10  [ ] 21:9  [ ] 4:3
DEV_MODE off final check: [ ] PASS (no debug in log)
```

---

## 8. Quick-scan results (fill on implement)

После live-теста на implement-фазе заполнить:

```text
QS-1 (IsOutfit API)        : IsOutfit (confirmed)
QS-2 (actor_effects helper): absent (using slot-loop fallback)
QS-3 (OFFSET_BOTTOM calib) : 150 (final value)
QS-4 (CUIStatic:Animate)   : absent (using manual lerp)
QS-5 (callback name)       : actor_on_update (confirmed)
QS-6 (Anomaly HUD positions): no conflict (shifted via OFFSET_*)
QS-7 (CUIStatic без текстуры): supported (as dark bg)

Сводно: F3a default decisions in research.md confirmed / corrected: confirmed
```
