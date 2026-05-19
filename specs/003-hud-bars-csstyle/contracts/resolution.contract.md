# Contract: Resolution Adapter

**Feature**: F3a
**Domain**: Адаптивное позиционирование HUD под разные разрешения экрана (FR-020..FR-023, SC-020..SC-023)

Описывает формулу расчёта позиции SoCHUD из текущего разрешения экрана + константы из `valera_hud_config.script`.

---

## 1. Base resolution & constants

Все константы — в [`valera_hud_config.script`](./hud.script.contract.md#valera_hud_configscript-constants):

```lua
-- Базовое разрешение для расчётов (FHD 16:9)
BASE_RES_W      = 1920
BASE_RES_H      = 1080

-- Offsets от правого нижнего угла экрана (research R-2)
OFFSET_RIGHT    = 250   -- ширина HUD-блока + padding до правого края
OFFSET_BOTTOM   = 150   -- высота HUD-блока + отступ выше счётчика патронов
```

**Note**: `OFFSET_RIGHT = 250` рассчитан как `BAR_W (190) + правый padding (60)`. `OFFSET_BOTTOM = 150` — высота HUD-блока (52px) + отступ до счётчика патронов (~98px). Точные значения уточняются на implement-фазе через quick-scan QS-3 (live-test на 1920×1080).

---

## 2. Formula

```lua
-- valera_hud_utils.get_screen_size() → (w, h)
function get_screen_size()
    local w = device():width()
    local h = device():height()
    -- Fallback for early init / broken device API (review fix)
    if not w or w == 0 then w = valera_hud_config.BASE_RES_W end
    if not h or h == 0 then h = valera_hud_config.BASE_RES_H end
    return w, h
end

-- valera_hud_utils.compute_hud_position(w, h) → (x, y)
function compute_hud_position(screen_w, screen_h)
    local x = screen_w - valera_hud_config.OFFSET_RIGHT
    local y = screen_h - valera_hud_config.OFFSET_BOTTOM
    return x, y
end
```

**Rationale** (research R-2):

- Расчёт **от правого нижнего угла** (а не от центра / левого верхнего) гарантирует, что на ультрашироких разрешениях HUD прижимается к правому краю — FR-022.
- Пиксельный отступ (а не процентный) совместим с X-Ray UI API стандартом и базовыми HUD-элементами Anomaly.
- Не масштабирует размер HUD (BAR_W остаётся 190px на всех разрешениях) — на 4K HUD визуально меньше относительно экрана, на 720p — больше. Это **by design**: соответствует мокапу image15, который не указывает auto-scaling.

---

## 3. Test matrix (SC-020..SC-023)

Целевые разрешения для приёмки v1.0:

| # | Resolution | Aspect | x (pos) | y (pos) | Verdict |
|---|-----------|--------|---------|---------|---------|
| 1 | 1280×720 | 16:9 HD | 1030 | 570 | OK — HUD в правом нижнем |
| 2 | **1920×1080** | **16:9 FHD (базовое)** | **1670** | **930** | **OK — эталон, SC-020** |
| 3 | 2560×1440 | 16:9 QHD | 2310 | 1290 | OK |
| 4 | 3840×2160 | 16:9 4K | 3590 | 2010 | OK — HUD визуально меньше относительно экрана (допустимо) |
| 5 | 1920×1200 | 16:10 | 1670 | 1050 | OK — SC-021 |
| 6 | 2560×1600 | 16:10 | 2310 | 1450 | OK |
| 7 | 3440×1440 | 21:9 UWFHD | 3190 | 1290 | OK — прижат к правому краю (FR-022, SC-022) |
| 8 | 5120×2160 | 21:9 5K2K | 4870 | 2010 | OK |
| 9 | 1024×768 | 4:3 (legacy) | 774 | 618 | OK — HUD остаётся видимым (FR-023, SC-023), может частично перекрывать счётчик патронов (acceptable compromise) |

**Algorithm**: `x = screen_w - 250; y = screen_h - 150`. Простота — фича: одна формула для всех 9 пресетов.

---

## 4. Runtime detection vs init-time freeze

**Decision**: вычисляется **один раз** при `start_hud()`. Если игрок изменит разрешение через настройки видео — потребуется перезапуск игры (либо load save) для применения новой позиции. Это допустимо для v1.0:

- Большинство игроков не меняют разрешение в session — оно фиксируется при первом запуске.
- **Known limitation (review fix)**: смена разрешения через Anomaly Options re-initializes render device но **не** re-fires `on_game_start`. HUD остаётся на старых координатах до перезапуска или загрузки сейва. Документируется как known limitation v1.0.
- Альтернатива (per-frame resolution check) — overhead на каждый кадр, не оправдан для v1.0. Может быть добавлен в F3*.x если пользователи жалуются.

**На implement-фазе** quick-scan: проверить, переинициализируется ли наш `on_game_start` callback при смене разрешения через menu Options. Если нет — добавить hook на `engine_options_changed` (если такой callback существует).

---

## 5. Edge cases

| Case | Expected behavior |
|------|-------------------|
| `device():width()` или `device():height()` возвращает 0 / nil | `compute_hud_position` использует BASE_RES_W / BASE_RES_H как fallback (guard в начале функции) |
| Игрок запускает игру на **сверх-узком** разрешении (например, 800×600 4:3) — реже стандартного fallback | `x = 800 - 250 = 550`, `y = 600 - 150 = 450` — HUD остаётся в правом нижнем, может конфликтовать с другими элементами. Допустимо (FR-023). |
| Игрок запускает игру на **сверх-широком** разрешении (например, 7680×2160 32:9 dual-4K) | `x = 7430`, `y = 2010` — HUD прижат к правому краю (FR-022). Никаких проблем. |
| Multimonitor / changed аспект runtime | Resolution adapter не перепрезидует runtime (см. §4). Перезапуск решает. |
| FOV / UI scale настройка в Anomaly | Не учитывается — FOV влияет на render, не на UI пиксели. UI scale (если есть в Anomaly options) — quick-scan QS-... (не критично для v1.0). |

---

## 6. OFFSET_BOTTOM calibration (Quick-scan QS-3)

**Цель**: рассчитать точное значение `OFFSET_BOTTOM`, чтобы 4 полоски расположились **непосредственно над** счётчиком патронов на 1920×1080 (FR-006).

**Метод** (на implement-фазе):

1. Запустить игру на 1920×1080 без F3a (или с `start_hud()` no-op).
2. Сделать screenshot.
3. Измерить пиксели от нижней границы экрана до **верхней границы счётчика патронов** Anomaly базового HUD.
4. Прибавить высоту нашего HUD-блока (52px) + желаемый отступ (5-10px) — это `OFFSET_BOTTOM`.

**Пример расчёта**:

- Если базовый счётчик патронов занимает y=950..1010 (60px высотой) на 1920×1080.
- Тогда наш HUD должен заканчиваться на y=940 (на 10px выше).
- HUD высотой 52px → top на y=888.
- `OFFSET_BOTTOM = 1080 - 888 = 192`.

**Update**: финальное значение `OFFSET_BOTTOM` фиксируется в `valera_hud_config.script` после live-теста.

---

## 7. Invariants

- INV-RA1: `compute_hud_position` — pure function (research data-model.md I-R1). Stateless, deterministic.
- INV-RA2: При любом разрешении ≥ (OFFSET_RIGHT, OFFSET_BOTTOM) возвращаемые `x, y` ≥ 0 (HUD остаётся внутри экрана).
- INV-RA3: Расчёт **независим от aspect ratio** — формула одна для 4:3, 16:9, 16:10, 21:9. Соответствие FR-022 (прижатие к правому краю на ультрашироких).
- INV-RA4: HUD size (`hud_w = BAR_W`, `hud_h = 4*BAR_H + 3*BAR_GAP`) **не масштабируется** под разрешение. На 4K HUD визуально меньше, на 720p — больше (FR-008/FR-020: размер по мокапу, без auto-scaling).

---

## 8. Acceptance criteria mapping

| SC | Mapped to |
|----|-----------|
| SC-020 (16:9 1920×1080 — HUD в правом нижнем, не перекрывает счётчик) | Test matrix row #2 + OFFSET_BOTTOM calibration (§6) |
| SC-021 (16:10 1920×1200 — то же) | Row #5 |
| SC-022 (21:9 3440×1440 — прижат к правому, не сдвигается к центру) | Row #7 + INV-RA3 |
| SC-023 (4:3 1024×768 — HUD видим, без crash) | Row #9 + INV-RA2 |
