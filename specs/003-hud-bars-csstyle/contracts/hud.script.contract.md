# Contract: HUD scripts (valera_protector + valera_hud_config + valera_hud_utils)

**Feature**: F3a
**Files**:

- `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_protector.script` (EDIT)
- `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_hud_config.script` (NEW)
- `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_hud_utils.script` (NEW)
- `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_config.script` (EDIT — добавить DEV_F3A_VERBOSE флаг)

Описывает публичный API всех 3 файлов HUD-модуля и инварианты вызова из engine callbacks.

---

## Модули и их роли

| Файл | Роль | Status |
|------|------|--------|
| `valera_protector.script` | Entry point: класс `SoCHUD`, регистрация callbacks, `start_hud()` / `destroy_hud()`, per-frame Update | ✏️ EDIT (рефактор) |
| `valera_hud_config.script` | Константы: COLOR_*, BAR_W/H, BAR_GAP, OFFSET_RIGHT/BOTTOM, BASE_RES_W/H, LERP_SPEED, INIT_DELAY_S | ➕ NEW |
| `valera_hud_utils.script` | Helpers: `find_equipped_outfit`, `read_armor_durability`, `get_screen_size`, `compute_hud_position`, `lerp_toward`, `clamp01` | ➕ NEW |
| `valera_config.script` | Дополнить флагом `DEV_F3A_VERBOSE` (per-frame log throttle) | ✏️ EDIT |

---

## valera_protector.script (entry point)

### Module exports

| Symbol | Type | Description |
|--------|------|-------------|
| `SoCHUD` | class (CUIScriptWnd subclass) | Главный UI-контейнер. Создаётся через `SoCHUD()` constructor + `:Init()` |
| `hud_instance` | module-local var (initially nil) | Текущий активный экземпляр SoCHUD или nil |
| `on_game_start` | function | Engine entry-point. Регистрирует callbacks и CreateTimeEvent |

### SoCHUD class

| Method | Signature | Returns | Description |
|--------|-----------|---------|-------------|
| `__init` | `()` | self | Constructor. Вызывает `CUIScriptWnd.__init(self)`. НЕ выполняет UI setup — это делает `Init()`. |
| `Init` | `(x, y, w, h)` | void | Настраивает window rect через `SetWndRect(Frect(x,y,w,h))`. Создаёт 4 Bar child объектов и вызывает `AttachChild` для каждого. Устанавливает `last_update_time = time_global() / 1000`. |
| `Update` | `(dt)` | void | Per-frame апдейт. Вызывает CUIScriptWnd:Update(). Если `db.actor == nil` (I-H8) → return. Для каждого Bar: читает target value через ActorParam, применяет lerp (research R-3), обновляет `fill.SetWndRect` и `fill.Show / bg.Show` (FR-034). |
| `OnInitFirstActorUpdate` | `()` | void | One-shot после load save: для каждого Bar — `displayed_value := target_value` мгновенно (I-B4, FR-031). |
| `Show` | `(visible: bool)` | void | Делегирует в CUIScriptWnd:Show + обновляет `is_attached_to_render` флаг. Для transition к `hidden` (FR-007). |

### Bar class (вложенный или отдельный — design choice on implement)

| Method | Signature | Returns | Description |
|--------|-----------|---------|-------------|
| `__init` | `(parent_hud)` | self | Constructor для child. Хранит ссылку на parent. |
| `Init` | `(name, color, max_w, height, offset_y, instant_when)` | void | Создаёт `bg` (CUIStatic, alpha-mask), `fill` (CUIStatic, окрашенный). Привязывает текстуру `ui_inGame2_stamina_bar` к обоим. Устанавливает позицию относительно parent. `instant_when` = `"decrease"` (HP/armor/stamina) или `"increase"` (radiation). См. [ui.contract.md](./ui.contract.md) §2. |
| `UpdateValue` | `(target_value: number, dt: number, just_loaded: bool)` | void | Core lerp + render logic. См. data-model.md "State Transitions". При `just_loaded == true` — мгновенно копирует target → displayed (I-B4). |
| `Destroy` | `()` | void | Освобождает child CUIStatic объекты (X-Ray engine может авто-собрать через AttachChild, но явный cleanup — defensive). |

### Module functions (top-level)

| Function | Signature | Returns | Description |
|----------|-----------|---------|-------------|
| `on_game_start` | `()` | void | Регистрирует 4 callback'а: `actor_on_update`, `GUI_on_show`, `GUI_on_hide`, `actor_on_net_destroy`. Запускает CreateTimeEvent через `INIT_DELAY_S` секунд для вызова `start_hud()`. |
| `start_hud` | `()` | void | **Idempotent**: если `hud_instance ~= nil`, сначала вызывает `destroy_hud()`. Затем создаёт SoCHUD instance, вычисляет позицию через `valera_hud_utils.compute_hud_position()`, вызывает `:Init(x,y,w,h)`. Проверяет `local hud = get_hud(); if not hud then return end`. Регистрирует через `hud:AddDialogToRender(hud_instance)`. Устанавливает `hud_instance`. |
| `destroy_hud` | `()` | void | Если `hud_instance ~= nil`: `local hud = get_hud(); if hud then hud:RemoveDialogToRender(hud_instance) end`, `hud_instance = nil`. Nil-safe для `get_hud()`. |
| `on_actor_update` | `()` | void | Per-frame callback. Вычисляет `dt` через `time_global() / 1000 - last_update_time`, делегирует в `hud_instance:Update(dt)`. См. [callbacks.contract.md](./callbacks.contract.md) §1. |
| `on_gui_show` | `()` | void | Callback при открытии меню. Инкрементирует `gui_depth`. Если `gui_depth == 1` (первое открытие) — скрывает HUD через `hud_instance:Show(false)` (state: active → hidden). |
| `on_gui_hide` | `()` | void | Callback при закрытии меню. Декрементирует `gui_depth` (floor at 0). Если `gui_depth == 0` — восстанавливает HUD через `hud_instance:Show(true)` (state: hidden → active). |
| `on_actor_net_destroy` | `()` | void | Callback при смерти / переходе в меню. Вызывает `destroy_hud()`. |

### Invariants

- INV-S1: `on_game_start` вызывается **один раз** при старте игры (engine entry-point). Повторная регистрация callback'ов не должна происходить (engine гарантирует через `RegisterScriptCallback` semantics).
- INV-S2: `start_hud` вызывается **только** после `INIT_DELAY_S` задержки от `on_game_start` (т.е. после полного спавна актора). Преждевременный вызов с `db.actor == nil` ведёт к no-op render.
- INV-S3: `hud_instance` либо `nil`, либо валидный SoCHUD объект. Никаких "dangling" ссылок после `destroy_hud`.
- INV-S4: `on_actor_update` MUST безопасно return при `hud_instance == nil` (до `start_hud`) или при `not hud_instance:IsShown()` (during `hidden` state).
- INV-S5: Все debug `printf` обёрнуты `if valera_config.DEV_MODE then ... end`. Per-frame logs дополнительно гейтятся `valera_config.DEV_F3A_VERBOSE` для предотвращения log-spam (FR-042).

---

## valera_hud_config.script (constants)

Экспортирует module-level константы (read-only).

```lua
-- Цвета по FR-003 (примерные RGB, точные значения подстраиваются по мокапу image15)
COLOR_HP        = GetARGB(255, 255,  50,  50)   -- красный
COLOR_ARMOR     = GetARGB(255,  50,  50, 255)   -- синий
COLOR_STAMINA   = GetARGB(255,  50, 200, 255)   -- голубой
COLOR_RADIATION = GetARGB(255, 255, 200,  50)   -- жёлтый
COLOR_BG        = GetARGB(180,  20,  20,  20)   -- тёмный полупрозрачный фон

-- Размеры (в пикселях base resolution 1920×1080)
BAR_W           = 190   -- ширина каждой полоски (исходный v10)
BAR_H           = 10    -- высота каждой полоски
BAR_GAP         = 4     -- отступ между полосками по Y

-- Offsets от правого нижнего угла экрана (research R-2)
OFFSET_RIGHT    = 250   -- от правого края: BAR_W + padding
OFFSET_BOTTOM   = 150   -- от нижнего края: выше счётчика патронов (quick-scan QS-3 уточняет точное значение)

-- Базовое разрешение для расчётов (FHD 16:9)
BASE_RES_W      = 1920
BASE_RES_H      = 1080

-- Animation (research R-3)
LERP_SPEED      = 5.0   -- 1.0 / 0.2 sec = 5 unit/sec для lerp UP

-- Init delay (research R-5)
INIT_DELAY_S    = 2.0   -- задержка от on_game_start до start_hud (актор успевает заспавниться)

-- Texture
TEXTURE_BAR     = "ui_inGame2_stamina_bar"   -- единая текстура для всех 4 баров (research R-6)
```

**Contract**: ни одна функция модуля не должна модифицировать константы (Lua не имеет true const, но соглашение). Если нужно условное значение — экспортировать функцию `get_*()`.

---

## valera_hud_utils.script (helpers)

### Outfit reading (research R-1)

| Function | Signature | Returns | Description |
|----------|-----------|---------|-------------|
| `find_equipped_outfit` | `(actor: game_object \| nil)` | game_object \| nil | Slot-loop iteration 1..14 с `IsOutfit` фильтром. Возвращает первый найденный outfit в slot-ах актора, либо nil. См. [callbacks.contract.md](./callbacks.contract.md) §4 для edge cases. |
| `read_armor_durability` | `(actor: game_object \| nil)` | number ∈ [0, 1] | Вызывает `find_equipped_outfit`. Если nil → return 0. Иначе → outfit:condition() (стандартный X-Ray API, возвращает [0, 1]). |

```lua
function find_equipped_outfit(actor)
    if not actor then return nil end
    for slot_idx = 1, 14 do
        local item = actor:item_in_slot(slot_idx)
        if item and IsOutfit(item) then
            return item
        end
    end
    return nil
end

function read_armor_durability(actor)
    local outfit = find_equipped_outfit(actor)
    if not outfit then return 0 end
    local cond = outfit:condition()
    if type(cond) ~= "number" then return 0 end  -- nil-safe (review fix)
    return cond
end
```

### Resolution adapter (research R-2)

| Function | Signature | Returns | Description |
|----------|-----------|---------|-------------|
| `get_screen_size` | `()` | `(width: number, height: number)` | Прямой вызов `device():width()` и `device():height()` |
| `compute_hud_position` | `(screen_w: number, screen_h: number)` | `(x: number, y: number)` | Формула R-2: `x = screen_w - OFFSET_RIGHT; y = screen_h - OFFSET_BOTTOM` |

### Animation helpers (research R-3)

| Function | Signature | Returns | Description |
|----------|-----------|---------|-------------|
| `clamp01` | `(v: number \| nil)` | number ∈ [0, 1] | Nil-safe: `if type(v) ~= "number" then return 0 end; math.max(0, math.min(1, v))` |
| `lerp_toward` | `(current: number, target: number, max_delta: number, instant_when: string)` | number | Per-bar danger direction: если `instant_when == "decrease"` и `current >= target` → instant (return target); если `instant_when == "increase"` и `current <= target` → instant (return target). Иначе: `current + min(|target - current|, max_delta) * sign`. Используется в Bar.UpdateValue. |

```lua
function clamp01(v)
    if type(v) ~= "number" then return 0 end  -- nil-safe (review fix)
    if v < 0 then return 0 end
    if v > 1 then return 1 end
    return v
end

function lerp_toward(current, target, max_delta, instant_when)
    -- Per-bar danger direction (FR-005 review fix):
    -- instant_when == "decrease": instant when target drops (HP/armor/stamina)
    -- instant_when == "increase": instant when target rises (radiation)
    if instant_when == "increase" then
        if target >= current then
            return target   -- instant up (radiation danger, FR-005)
        end
    else -- "decrease" (default)
        if current >= target then
            return target   -- instant down (HP/armor/stamina danger, FR-005)
        end
    end
    -- Lerp toward target (recovery direction)
    local diff = target - current
    local abs_diff = math.abs(diff)
    if abs_diff <= max_delta then
        return target
    end
    local sign = diff > 0 and 1 or -1
    return current + max_delta * sign
end
```

### Logging helper

| Function | Signature | Returns | Description |
|----------|-----------|---------|-------------|
| `log_verbose` | `(...)` | void | Wrapper над `printf`, гейтится через `valera_config.DEV_F3A_VERBOSE`. Используется в per-frame Update для дебаг-вывода bar values без spam в production. |

### Invariants

- INV-U1: `find_equipped_outfit` MUST НЕ выкидывать exception на `actor == nil` (guard в начале).
- INV-U2: `read_armor_durability` MUST вернуть число в [0, 1] всегда (даже при nil outfit → 0).
- INV-U3: `compute_hud_position` — pure function (research data-model.md I-R1). Может быть вызвана многократно.
- INV-U4: `lerp_toward` MUST корректно обрабатывать `current == target` (return target, no-op).
- INV-U5: Все utils-функции **stateless** (нет module-local vars кроме const-таблиц).

---

## valera_config.script (patch)

Добавить **только одну** строку в существующий файл (созданный F0):

```lua
DEV_F3A_VERBOSE = false   -- per-frame HUD log (default off; включить только для дебага анимации/lerp)
                          -- WARNING: produces ~20MB/hour of logs at 60fps (review fix: added warning)
```

Не трогать существующие флаги (`DEV_MODE`, F1/F2 флаги).

---

## Совокупный flow (HUD lifecycle)

```text
1. Game start:
   on_game_start()
   ├─→ RegisterScriptCallback("actor_on_update", on_actor_update)
   ├─→ RegisterScriptCallback("GUI_on_show", on_gui_show)
   ├─→ RegisterScriptCallback("GUI_on_hide", on_gui_hide)
   ├─→ RegisterScriptCallback("actor_on_net_destroy", on_actor_net_destroy)
   ├─→ gui_depth = 0              -- (review fix: depth counter for nested menus)
   └─→ CreateTimeEvent("soc_hud_start", "soc_hud_start", INIT_DELAY_S, function()
          start_hud()
          return true
       end)

2. After INIT_DELAY_S (2s):
   start_hud()
   ├─→ if hud_instance then destroy_hud() end   -- idempotent (review fix)
   ├─→ local w, h = valera_hud_utils.get_screen_size()
   ├─→ local x, y = valera_hud_utils.compute_hud_position(w, h)
   ├─→ local hud_w = BAR_W
   ├─→ local hud_h = BAR_H * 4 + BAR_GAP * 3
   ├─→ hud_instance = SoCHUD()
   ├─→ hud_instance:Init(x, y, hud_w, hud_h)
   │     ├─→ self.bars.health = Bar(...) : Init("health", COLOR_HP, BAR_W, BAR_H, 0, "decrease")
   │     ├─→ self.bars.armor = Bar(...) : Init("armor", COLOR_ARMOR, BAR_W, BAR_H, BAR_H + BAR_GAP, "decrease")
   │     ├─→ self.bars.stamina = Bar(...) : Init("stamina", COLOR_STAMINA, BAR_W, BAR_H, 2*(BAR_H + BAR_GAP), "decrease")
   │     └─→ self.bars.radiation = Bar(...) : Init("radiation", COLOR_RADIATION, BAR_W, BAR_H, 3*(BAR_H + BAR_GAP), "increase")
   ├─→ local hud = get_hud(); if not hud then return end   -- nil-safe (review fix)
   ├─→ hud:AddDialogToRender(hud_instance)
   └─→ State: inactive → active

3. Per-frame (60Hz):
   on_actor_update()
   ├─→ if not hud_instance or not hud_instance:IsShown() then return end
   ├─→ now = time_global() / 1000
   ├─→ dt = (last_update_time and (now - last_update_time)) or 0.016
   ├─→ if dt < 0 then dt = 0 end   -- mandatory guard (review fix)
   ├─→ last_update_time = now
   └─→ hud_instance:Update(dt)
         ├─→ if not db.actor then return end (FR-030, I-H8)
         ├─→ for _, name in ipairs({"health", "armor", "stamina", "radiation"}) do  -- ordered (review fix)
         │     local bar = self.bars[name]
         │     ├─→ target = read_value_for(name, db.actor)
         │     ├─→ bar:UpdateValue(target, dt, just_loaded)
         │     │     ├─→ target = clamp01(target)   -- nil-safe
         │     │     ├─→ danger check per bar.instant_when (FR-005 review fix)
         │     │     ├─→ if displayed == 0: fill:Show(false)  (FR-034: bg stays visible)
         │     │     └─→ else: fill:Show(true); fill:SetWndRect(0,0, max_w*displayed, height)
         │     └─→ end
         └─→ end

4. Player opens menu (I key / dialog / etc):
   on_gui_show()
   ├─→ gui_depth = gui_depth + 1         -- depth counter (review fix)
   └─→ if gui_depth == 1 then hud_instance:Show(false) end  → state: active → hidden

5. Player closes menu:
   on_gui_hide()
   ├─→ gui_depth = math.max(0, gui_depth - 1)  -- floor at 0 (review fix)
   └─→ if gui_depth == 0 then hud_instance:Show(true) end   → state: hidden → active

6. Player dies / exits to menu:
   on_actor_net_destroy()
   └─→ destroy_hud()
         ├─→ local hud = get_hud(); if hud then hud:RemoveDialogToRender(hud_instance) end  -- nil-safe
         ├─→ hud_instance = nil   → state: active/hidden → inactive
         └─→ gui_depth = 0
```

---

## Quick-scan items refresher

См. [research.md §R-8](../research.md) для полного списка QS-1..QS-7. На implement-фазе уточняются:

- QS-1: точное имя `IsOutfit` / эквивалент в `[ANT]/gamedata/scripts/utils_item.script`
- QS-3: точные пиксели `OFFSET_BOTTOM` под счётчик патронов (live-test)
- QS-5: точное имя callback (`actor_on_update` vs `on_actor_update`) в Anomaly 1.5.3
- QS-6: позиции базовых индикаторов Anomaly для избежания перекрытия

Все QS — **не блокеры plan-фазы**. Defaults зафиксированы; live-corrections fold-in.
