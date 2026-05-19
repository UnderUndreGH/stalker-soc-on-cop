# Data Model: F3a — HUD-полосы ЧН-стиля

**Feature**: 003-hud-bars-csstyle
**Phase**: 1 (Design & Contracts)

---

## Цель

Зафиксировать сущности feature-level, их атрибуты, отношения, state transitions и инварианты. F3a — UI-фича без персистентного состояния: **нет pstor-ключей, нет сейв/лоад-логики** (HUD пересоздаётся при загрузке игры, значения читаются из `db.actor` напрямую). Это **логическая** модель — engine-mapping (CUI-классы, текстуры, callback-сигнатуры) детализирован в [contracts/](./contracts/).

---

## Entities

### SoCHUD (главный контейнер)

Главный UI-узел фичи. Один экземпляр на игровой запуск. Создаётся в `start_hud()`, уничтожается в `on_actor_net_destroy`.

**Identity**:

- `hud_instance` (module-local в `valera_protector.script`): nil при `inactive`, ссылка на CUIScriptWnd при `active`/`hidden`
- Story-level ID **отсутствует** (HUD не имеет engine-side persistent ID)

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `state` | enum | runtime | `inactive` / `active` / `hidden` — см. State Machine |
| `bars` | table | runtime | `{ health = Bar, armor = Bar, stamina = Bar, radiation = Bar }` — 4 child объекта |
| `position` | vector2 | derived | Top-left угол HUD-окна в screen-пикселях (вычисляется через ResolutionAdapter) |
| `size` | vector2 | const | `{ w = BAR_W, h = (BAR_H * 4) + (BAR_GAP * 3) }` (research R-7) |
| `is_attached_to_render` | bool | derived | true если `get_hud():AddDialogToRender(self)` был вызван без последующего Remove |
| `last_update_time` | number | runtime | `time_global() / 1000` — для вычисления delta-time в lerp (research R-3, R-5) |

**State Machine**:

```text
   on_game_start                 actor_on_first_update
   CreateTimeEvent 2s             (after spawn)
        │                              │
        ▼                              ▼
   ┌────────────┐    start_hud()    ┌──────────┐
   │ inactive   │ ────────────────► │ active   │
   │ (nil)      │                   │ visible  │
   └────────────┘                   └──────────┘
        ▲                            │  ▲
        │                            │  │
        │ on_actor_net_destroy       │  │
        │ (destroy_hud)              │  │ GUI_on_hide
        │                  GUI_on_show│  │ (game UI closed)
        │                  (menu/PDA  │  │
        │                   opened)   ▼  │
        │                         ┌──────────┐
        └─────────────────────────│ hidden   │
                                  │ (HUD     │
                                  │  removed │
                                  │  from    │
                                  │  render) │
                                  └──────────┘
```

**Invariants**:

- I-H1: `state == inactive` ⇒ `hud_instance == nil` ⇒ `is_attached_to_render == false`
- I-H2: `state == active` ⇒ `hud_instance ~= nil` И `is_attached_to_render == true`
- I-H3: `state == hidden` ⇒ `hud_instance ~= nil`, остаётся attached к render-стеку, но `Show(false)` (объект жив, attached, но невидим). `RemoveDialogToRender` используется **только** при destroy/death (I-H6).
- I-H4: Переход `inactive → active` — только через `start_hud()` (вызывается из CreateTimeEvent после 2-секундной задержки от `on_game_start`)
- I-H5: Переход `active ↔ hidden` — через `GUI_on_show` / `GUI_on_hide` callbacks (FR-007, EC-7)
- I-H6: Переход в `inactive` — только через `destroy_hud()` в `on_actor_net_destroy` (FR-032)
- I-H7: При `state ∈ {hidden}` метод `Update()` MUST безопасно no-op (быстрый return без чтения db.actor)
- I-H8: При `db.actor == nil` (EC-1) метод `Update()` MUST безопасно return без модификации Bar.displayed_value

---

### Bar (одна полоска)

Один из 4 индикаторов. Дочерний объект `SoCHUD`. Хранит как target_value (актуальное значение из `db.actor`), так и displayed_value (то, что фактически рисуется, для lerp-анимации FR-005).

**Identity**:

- `name` (string): `"health"` / `"armor"` / `"stamina"` / `"radiation"` — стабильный ID для лукапа в `SoCHUD.bars` table

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `name` | string | const (key) | См. выше |
| `color` | number | `valera_hud_config.COLOR_*` | ARGB-цвет полоски (FR-003): HP=red, armor=blue, stamina=cyan, radiation=yellow |
| `bg` | CUIStatic | runtime | Фоновый прямоугольник (тёмный полупрозрачный, ширина = max_w) |
| `fill` | CUIStatic | runtime | Цветной forefill (ширина = max_w × displayed_value / 100) |
| `max_w` | number | const | Полная ширина в пикселях base-resolution (исходный 190px для совместимости с current v10) |
| `height` | number | const | Высота полоски в пикселях (исходный 8-10px) |
| `offset_y` | number | const (по позиции) | Y-offset от top SoCHUD (0 для HP, h+gap для armor, etc.) |
| `target_value` | number | runtime | [0, 1] — текущее значение параметра из db.actor (или durability outfit) |
| `displayed_value` | number | runtime | [0, 1] — то, что фактически рисуется. Lerp-driven (research R-3) |
| `instant_when` | string | const | `"decrease"` для HP/armor/stamina (мгновенно при падении); `"increase"` для radiation (мгновенно при росте). Определяет направление опасности per-bar (FR-005 review fix). |
| `is_visible` | bool | derived | true если `displayed_value > 0` (FR-034: fill скрывается при 0%, bg остаётся видимым) |

**State Transitions (per-frame Update)**:

```text
   on_actor_update(dt)
        │
        ▼
   1. target_value = read_from_actor(name)   ; см. ActorParam
   2. target_value = clamp01(target_value)    ; FR-033 (nil-safe: nil → 0)
        │
        ▼
   3. Determine danger direction (per-bar instant_when):
      if instant_when == "decrease":
         is_danger = (target_value <= displayed_value)
      else:  -- "increase" (radiation)
         is_danger = (target_value >= displayed_value)

   if is_danger:
      ┌──────────────────────────────────┐
      │ INSTANT (FR-005 hybrid)          │
      │ displayed_value := target_value  │
      └──────────────────────────────────┘
   else:
      ┌──────────────────────────────────┐
      │ LERP (FR-005 hybrid)             │
      │ delta = min(|target - displayed|,│
      │             LERP_SPEED * dt)     │
      │ displayed_value moves toward     │
      │ target_value by delta            │
      └──────────────────────────────────┘
        │
        ▼
   4. if displayed_value == 0:
        fill:Show(false)                 ; FR-034: fill скрыта
        bg остаётся видимым              ; FR-001: 4 фона всегда
      else:
        fill:Show(true)
        fill.SetWndRect(0, 0, max_w * displayed_value, height)
```

**Invariants**:

- I-B1: `displayed_value ∈ [0, 1]` всегда (clamp перед записью)
- I-B2: `target_value ∈ [0, 1]` всегда (clamp01 в Update перед сравнением, FR-033)
- I-B3: При `displayed_value == 0` — `fill:Show(false)` (заливка скрыта), но `bg` остаётся видимым (FR-001: 4 фоновых трека всегда на экране, FR-034 updated)
- I-B4: При load save (см. R-3 edge cases) — `displayed_value` инициализируется **мгновенно** из `target_value` (без lerp), чтобы избежать флэш-анимации "100% → актуальное" (FR-031). Флаг `just_loaded` держится **несколько кадров** (≥10 frames / ≥200мс после start_hud), а не один кадр, чтобы дать X-Ray время на синхронизацию inventory slots (outfit init race fix).
- I-B5: `color` неизменяем после `Init()` — цвета фиксированы по FR-003, никакой динамической перекраски
- I-B6: При смерти ГГ (`actor_on_net_destroy`) — Bar объекты уничтожаются вместе с SoCHUD (FR-032)

**Validation rules**:

- V-B1: При `Init(name)` — `name ∈ {"health", "armor", "stamina", "radiation"}`, иначе error log + no-op
- V-B2: `LERP_SPEED` константа из `valera_hud_config` (default 5.0 = 1.0/0.2 sec для 200мс) — должна быть > 0, иначе деление на ноль / зависание lerp

---

### ActorParam (источник данных)

Логический источник значений для каждого Bar. Читается каждый кадр в `SoCHUD:Update()`. Не хранит state — pure read из engine state.

**Mapping**:

| Bar name | Engine source | Range | Notes |
|----------|---------------|-------|-------|
| `health` | `db.actor.health` | [0, 1] | Прямое чтение, FR-003 red |
| `stamina` | `db.actor.power` | [0, 1] | Прямое чтение, FR-003 cyan |
| `radiation` | `db.actor.radiation` | [0, 1] | Прямое чтение, FR-003 yellow. При значении 0 — Show(false) (FR-034) |
| `armor` | `find_equipped_outfit(db.actor):condition()` | [0, 1] | Slot-loop reader (research R-1). Если outfit==nil → return 0 → Show(false) (FR-012, EC-2) |

**Helper function** (см. [contracts/hud.script.contract.md](./contracts/hud.script.contract.md)):

```lua
-- valera_hud_utils.find_equipped_outfit(actor) → outfit_obj | nil
-- valera_hud_utils.read_armor_durability(actor) → number ∈ [0, 1]
```

**Invariants**:

- I-A1: При `db.actor == nil` (EC-1) — все 4 чтения MUST return `nil` (caller обрабатывает); функции `read_*_value(actor)` имеют guard в начале
- I-A2: `find_equipped_outfit` — slot-loop с `IsOutfit` фильтром (research R-1), НЕ зависит от `slot_active_*` конфигурации в `system.ltx` (FR-011)
- I-A3: Если `find_equipped_outfit` возвращает `nil` — `read_armor_durability` возвращает 0 (полоска броня скроется через FR-034)
- I-A4: Все чтения O(1) кроме `find_equipped_outfit` — O(14) slot-loop. Бюджет per-frame подтверждён (research R-5: ~1µs)

---

### ResolutionAdapter (адаптер разрешения)

Pure-функция модуль (no state). Вычисляет screen-пиксельные координаты HUD-окна из текущего разрешения экрана. Применяется при `start_hud()` и при `on_actor_update` если разрешение поменялось runtime (EC-9, опционально).

**API** (см. [contracts/resolution.contract.md](./contracts/resolution.contract.md)):

```lua
-- valera_hud_utils.get_screen_size() → (width, height)
-- valera_hud_utils.compute_hud_position(screen_w, screen_h) → (x, y)
```

**Formula** (research R-2):

```text
x = screen_w - OFFSET_RIGHT
y = screen_h - OFFSET_BOTTOM
```

где `OFFSET_RIGHT` и `OFFSET_BOTTOM` — константы из `valera_hud_config.script`, рассчитаны под базовое разрешение 1920×1080 (FHD 16:9) и не пересчитываются для других разрешений (расчёт от правого нижнего угла даёт корректную позицию на любом aspect ratio через FR-022).

**Test matrix** (см. [contracts/resolution.contract.md](./contracts/resolution.contract.md) §3):

| Resolution | Aspect | Expected position |
|-----------|--------|-------------------|
| 1024×768 | 4:3 (legacy) | x=1024-OFFSET_R, y=768-OFFSET_B — HUD остаётся в правом нижнем (FR-023) |
| 1280×720 | 16:9 (HD) | x=1280-OFFSET_R, y=720-OFFSET_B |
| 1920×1080 | 16:9 (FHD, базовое) | x=1920-OFFSET_R, y=1080-OFFSET_B |
| 2560×1440 | 16:9 (QHD) | x=2560-OFFSET_R, y=1440-OFFSET_B |
| 3840×2160 | 16:9 (4K) | x=3840-OFFSET_R, y=2160-OFFSET_B |
| 1920×1200 | 16:10 | x=1920-OFFSET_R, y=1200-OFFSET_B |
| 2560×1600 | 16:10 | x=2560-OFFSET_R, y=1600-OFFSET_B |
| 3440×1440 | 21:9 (UWFHD) | x=3440-OFFSET_R, y=1440-OFFSET_B — прижат к правому краю (FR-022) |
| 5120×2160 | 21:9 (5K2K) | x=5120-OFFSET_R, y=2160-OFFSET_B |

**Invariants**:

- I-R1: `compute_hud_position` — pure function (без побочных эффектов). Может вызываться многократно без последствий
- I-R2: Возвращаемые координаты ∈ [0, screen_size] всегда (если OFFSET_* < screen_size) — clamp при необходимости (4:3 fallback edge case)
- I-R3: На разрешении меньше base (4:3 1024×768) — HUD может частично перекрывать счётчик патронов. Допустимый компромисс (FR-023, US-3 AS-4), не блокирующий

---

## Реляционная карта

```text
   SoCHUD (1) ───────owns──────► Bar (4)
       │                          │
       │ position via             │ value from
       ▼                          ▼
   ResolutionAdapter        ActorParam
   (pure function)          (engine state read)
                            └─► db.actor.health
                            └─► db.actor.power
                            └─► db.actor.radiation
                            └─► find_equipped_outfit(db.actor):condition()
                                                    │
                                                    ▼
                                            slot-loop iter
                                            (research R-1)
```

---

## Persistence Schema

**N/A** — F3a не использует pstor. Все Bar.displayed_value теряются на load save и инициализируются мгновенно из target_value (FR-031, I-B4). Это by design: HUD визуализация, не game state.

**Edge case (load save)**:

При первом `on_actor_update` после load — для каждого Bar:

```text
displayed_value := target_value  ; мгновенно, без lerp (I-B4)
```

Это предотвращает флэш-анимацию "100% → 50% → 30%..." при загрузке сейва, где HP актора реально 30%.

---

## Validation summary

Все требования из spec.md покрыты:

| Spec FR | Entity / Invariant |
|---------|---------------------|
| FR-001 (ровно 4 полоски) | SoCHUD.bars table = 4 entries |
| FR-002 (порядок HP/Броня/Стамина/Рад) | Bar.offset_y по фиксированному порядку (см. ui.contract.md) |
| FR-003 (цвета) | Bar.color from valera_hud_config.COLOR_* |
| FR-004 (динамика 0%-100%) | Bar.target_value читается каждый кадр |
| FR-005 (hybrid lerp) | Bar state transition diagram (INSTANT DOWN / LERP UP) + I-B2 |
| FR-006 (позиция над патронами) | ResolutionAdapter + OFFSET_* constants |
| FR-007 (скрытие при меню) | SoCHUD state machine (active ↔ hidden via GUI_on_show/hide) |
| FR-008 (нет лейблов) | Bar entity не имеет label поля; ui.contract.md §2 запрещает CUIStatic для текста |
| FR-010 (бар брони показывает durability) | ActorParam.armor mapping → outfit:condition() |
| FR-011 (slot-independent) | I-A2 + research R-1 slot-loop |
| FR-012 (нет outfit → скрыт) | I-A3 + FR-034 единообразное Show(false) |
| FR-013 (обновление при смене outfit ≤500мс) | actor_on_update 60Гц → ≤16мс per frame → ≤500мс выполнено с большим запасом |
| FR-020..023 (разрешения) | ResolutionAdapter test matrix |
| FR-030 (db.actor=nil safety) | I-H8 + I-A1 |
| FR-031 (no-flash on load) | I-B4 |
| FR-032 (cleanup on death) | I-H6 + actor_on_net_destroy callback |
| FR-033 (clamp [0, 1]) | I-B1 + I-B2 (clamp01) |
| FR-034 (0% → Show(false) единообразно) | I-B3 |
| FR-040 (только Z_SoC) | Project Structure (plan.md) — все файлы под Z_SoC_1.2_Dev/ |
| FR-041 (не дублировать базовый HUD) | research R-4 — quick-scan на implement-фазе |
| FR-042 (DEV_MODE флаг для debug) | Все `printf` в коде обёрнуты `if valera_config.DEV_MODE then` (callbacks.contract.md) |
| FR-043 (нет лейблов = нет языковых требований) | Bar entity без label, ui.contract.md без CUIStatic для текста |
| FR-044 (не конфликтует с F1/F2/F0) | F3a трогает только HUD-скрипты — изолированный scope |
| FR-045 (psy_health out of scope) | SoCHUD.bars table содержит ровно 4 entries (FR-001), пятая не предусмотрена |
