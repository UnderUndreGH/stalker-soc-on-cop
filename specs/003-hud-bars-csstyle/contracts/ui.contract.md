# Contract: UI Layout / Textures / Colors

**Feature**: F3a
**Domain**: X-Ray UI API (CUIScriptWnd / CUIStatic) — без LTX / XML, целиком конструируется из Lua

Описывает визуальную структуру SoCHUD: дочерние объекты, их расположение, текстуры, цвета, z-ordering.

---

## 1. Class hierarchy

```text
SoCHUD : CUIScriptWnd
├── bars.health   : Bar
│   ├── bg        : CUIStatic (alpha-mask, COLOR_BG)
│   └── fill      : CUIStatic (alpha-mask, COLOR_HP)
├── bars.armor    : Bar
│   ├── bg        : CUIStatic
│   └── fill      : CUIStatic (COLOR_ARMOR)
├── bars.stamina  : Bar
│   ├── bg        : CUIStatic
│   └── fill      : CUIStatic (COLOR_STAMINA)
└── bars.radiation : Bar
    ├── bg        : CUIStatic
    └── fill      : CUIStatic (COLOR_RADIATION)
```

**Attachment**:

- `SoCHUD:AttachChild(bg)` для каждого фона
- `SoCHUD:AttachChild(fill)` для каждой цветной полоски

**Note**: `Bar` — логическая обёртка (Lua class), не настоящий X-Ray UI node. Реальные UI элементы — `bg` и `fill` CUIStatic, оба — direct children of SoCHUD.

---

## 2. Layout positions (relative to SoCHUD top-left)

Размеры/отступы из [`valera_hud_config.script`](./hud.script.contract.md#valera_hud_configscript-constants):

| Bar | Y-offset | Height | Width (max) |
|-----|----------|--------|-------------|
| health (HP) | `0` | `BAR_H` (10px) | `BAR_W` (190px) |
| armor (Броня) | `BAR_H + BAR_GAP` (14px) | `BAR_H` | `BAR_W` |
| stamina (Стамина) | `2 * (BAR_H + BAR_GAP)` (28px) | `BAR_H` | `BAR_W` |
| radiation (Радиация) | `3 * (BAR_H + BAR_GAP)` (42px) | `BAR_H` | `BAR_W` |

**Total SoCHUD height**: `4 * BAR_H + 3 * BAR_GAP = 52px`.
**Total SoCHUD width**: `BAR_W = 190px`.

**Порядок (сверху вниз)** строго соответствует мокапу [`image15.jpeg`](../../../docs/ui-mockups/image15.jpeg) (FR-002).

### Per-bar layout

```text
┌─────────────────────────────────────────┐
│ bg (full width, COLOR_BG, alpha=180)    │  ← рисуется первым (под fill)
│ ┌──────────────────────┐                │
│ │ fill (width =        │                │
│ │  BAR_W * displayed_v,│                │
│ │  COLOR_<name>)       │                │  ← рисуется поверх bg
│ └──────────────────────┘                │
└─────────────────────────────────────────┘
```

`bg` и `fill` оба используют текстуру `ui_inGame2_stamina_bar` (research R-6). Цвет применяется через `SetTextureColor(color_argb)`.

---

## 3. Textures

| Texture name | Source | Usage |
|-------------|--------|-------|
| `ui_inGame2_stamina_bar` | Anomaly base UI bundle | Единая текстура для всех 4 баров (research R-6). Серая градиентная — работает как alpha-mask под `SetTextureColor`. |

**No custom textures** in `Z_SoC_1.2_Dev/gamedata/textures/`. F3a не добавляет pixel-art assets.

**Quick-scan QS-7**: подтвердить, что `CUIStatic` без `SetStretchTexture` корректно рендерит этот ассет в произвольном rect. Альтернатива (если что-то не так) — `SetStretchTexture(true)` + `SetTextureRect(Frect(0, 0, w, h))`.

---

## 4. Colors (FR-003)

Все цвета через `GetARGB(alpha, R, G, B)` ARGB-формат X-Ray.

| Bar | RGB (approx, ±10% perceptive) | Alpha | ARGB constant in valera_hud_config |
|-----|-------------------------------|-------|------------------------------------|
| HP (health) | (255, 50, 50) red | 255 | `COLOR_HP` |
| Броня (armor) | (50, 50, 255) blue | 255 | `COLOR_ARMOR` |
| Стамина (stamina) | (50, 200, 255) cyan | 255 | `COLOR_STAMINA` |
| Радиация (radiation) | (255, 200, 50) yellow | 255 | `COLOR_RADIATION` |
| Фон (bg) | (20, 20, 20) dark gray | 180 (полупрозрачный) | `COLOR_BG` |

**Точные значения** подстраиваются по мокапу `image15.jpeg` на implement-фазе (SC-002: ±10% RGB). Текущие defaults — приближение по визуальному осмотру мокапа.

---

## 5. Z-ordering

- `bg` создаётся **первым** и attach-ится первым → нижний слой.
- `fill` создаётся **вторым** и attach-ится вторым → верхний слой.

X-Ray engine рисует children в порядке `AttachChild` вызовов. SoCHUD сам attach-ится через `get_hud():AddDialogToRender(self)` — это самый верхний слой game HUD (поверх базовых индикаторов Anomaly, если они есть в той же зоне).

**Конфликт с базовым Anomaly HUD**: research R-4 решает не трогать базовый HUD, а смещать наш через `OFFSET_*`. На implement-фазе quick-scan QS-6 уточняет позиции базовых индикаторов.

---

## 6. CUIStatic init pattern

Псевдокод для одного Bar (например, HP):

```lua
-- Bar:Init(name, color, max_w, height, offset_y) в protector.script

-- 1. Создать bg
self.bg = CUIStatic()
self.bg:SetAutoDelete(true)
self.bg:Init(0, offset_y, max_w, height)        -- relative to parent SoCHUD
self.bg:InitTexture(valera_hud_config.TEXTURE_BAR)
self.bg:SetTextureColor(valera_hud_config.COLOR_BG)
self.bg:SetStretchTexture(true)
parent_hud:AttachChild(self.bg)

-- 2. Создать fill (поверх bg)
self.fill = CUIStatic()
self.fill:SetAutoDelete(true)
self.fill:Init(0, offset_y, max_w, height)      -- сначала full width, потом обрезаем в UpdateValue
self.fill:InitTexture(valera_hud_config.TEXTURE_BAR)
self.fill:SetTextureColor(color)
self.fill:SetStretchTexture(true)
parent_hud:AttachChild(self.fill)

-- 3. Запомнить параметры
self.name = name
self.color = color
self.max_w = max_w
self.height = height
self.offset_y = offset_y
self.target_value = 0
self.displayed_value = 0
```

В UpdateValue только ширина fill пересчитывается:

```lua
function Bar:UpdateValue(target_value, dt, just_loaded)
    -- clamp + lerp logic (см. hud.script.contract.md)
    -- ...

    -- FR-034 (review fix): bg ALWAYS visible; only fill hides at 0%
    -- This ensures 4 dark background tracks are always on screen (FR-001 compliance)
    if self.displayed_value <= 0 then
        self.fill:Show(false)
    else
        self.fill:Show(true)
        local new_w = math.ceil(self.max_w * self.displayed_value)
        self.fill:SetWndRect(Frect():set(0, self.offset_y, new_w, self.offset_y + self.height))
    end
end
```

---

## 7. Text labels — **ABSENT** (FR-008, FR-043, Clarifications Q2=A)

**Запрещено**:

- НЕ создавать `CUITextWnd` или `CUIStatic` с текстовым содержимым над/рядом с полосками.
- НЕ использовать `SetText` API.
- НЕ загружать строки из `gamedata/configs/text/rus/`.

Идентификация полосок — **исключительно по цвету и порядку** (FR-002, FR-003).

**Удалить из current v10**: строки 104-116 (создание `health_label`, `armor_label`, `power_label`, `radiation_label` + AttachChild для них).

---

## 8. Invariants

- INV-UI1: SoCHUD имеет ровно 4 Bar children. Не 3, не 5. Психо-индикатор out of scope (FR-001, FR-045). **Все 4 bg-фона всегда видимы** (review fix: FR-001/FR-034 consistency).
- INV-UI2: Каждый Bar имеет ровно 2 CUIStatic объекта (`bg` + `fill`). `bg` всегда `Show(true)`. `fill` скрывается при displayed_value=0 (FR-034 review fix).
- INV-UI3: `bg.SetTextureColor(COLOR_BG)` и `fill.SetTextureColor(color)` — оба должны быть установлены до первого `Show(true)`, иначе текстура отрисуется в дефолтном (вероятно белом) цвете.
- INV-UI4: Порядок полосок (FR-002) кодируется через `offset_y` константы в Init — не зависит от порядка `AttachChild` вызовов.
- INV-UI5: При load save — UI создаётся заново (через `start_hud` после INIT_DELAY_S задержки), displayed_value инициализируется из target (I-B4 / FR-031) — никакого flash 100% → актуальное.
- INV-UI6: Никакого CUITextWnd / SetText / текстовых лейблов (FR-008, INV точно).
- INV-UI7: SoCHUD-окно НЕ имеет border / decoration вокруг 4 полосок (мокап `image15` показывает чистые полоски без рамки).

---

## 9. Visual regression criteria (SC-002)

Для приёмки v1.0:

1. Сделать screenshot HUD на 1920×1080 при HP=100%, Броня=100%, Стамина=100%, Рад=50%.
2. Сравнить с мокапом `image15.jpeg` (соответствующая часть).
3. Критерии PASS:
   - 4 полоски в правом нижнем углу ✓
   - Порядок (сверху вниз): HP/Броня/Стамина/Рад ✓
   - Цвета совпадают с мокапом в пределах ±10% по RGB-каналам ✓
   - Нет текстовых лейблов ✓
   - Полоски прямоугольные, тонкие (≈ 10px высота) ✓
   - Полупрозрачный тёмный фон видно за заполненной частью ✓

Любой fail — implement-этап вернётся к этому контракту с корректировкой констант или layout-формулы.
