# Contract: RegisterScriptCallback integration

**Feature**: F3a
**Domain**: Anomaly script callback API (`RegisterScriptCallback("event_name", function)`)

Описывает контракты для четырёх engine callbacks, которые HUD регистрирует в `on_game_start`. Точные имена и сигнатуры подтверждаются на implement-фазе (quick-scan QS-5), defaults зафиксированы здесь.

---

## 1. actor_on_update (per-frame, 60Hz)

**Trigger**: каждый кадр в `bind_stalker.actor_binder:update(delta)`. Частота равна frame rate игры (обычно 60Гц, может быть 30Гц на слабых машинах).

**Callback signature**:

```lua
function on_actor_update()
    -- no args, no return value
end
```

**Expected behavior**:

```lua
function on_actor_update()
    if not hud_instance then return end           -- INV-S4
    if not hud_instance:IsShown() then return end -- skip during 'hidden' state

    local now = time_global() / 1000              -- ms → sec
    local dt = (last_update_time and (now - last_update_time)) or 0.016
    last_update_time = now

    hud_instance:Update(dt)
end
```

**Inside hud_instance:Update(dt)**:

1. `if not db.actor then return end` — FR-030, EC-1
2. Detect just_loaded flag — first update after load save (см. §6 ниже)
3. Read target values via ActorParam (см. data-model.md):
   - `db.actor.health` → bars.health.target
   - `read_armor_durability(db.actor)` → bars.armor.target
   - `db.actor.power` → bars.stamina.target
   - `db.actor.radiation` → bars.radiation.target
4. For each bar: `bar:UpdateValue(target, dt, just_loaded)`

**Performance budget** (research R-5):

- Per call: ~21µs measured (1× outfit slot-loop + 4× lerp + 4× SetWndRect)
- At 60Hz: 1.3 ms/sec → 7% of 16.6ms frame budget at 60fps
- Headroom ×7 для GC / Lua interpretation

**Edge cases**:

| Condition | Expected behavior |
|-----------|-------------------|
| `hud_instance == nil` (before INIT_DELAY_S, after destroy_hud) | Early return, no log |
| `db.actor == nil` (load save in progress, between maps) | hud_instance:Update returns early (EC-1) |
| `db.actor.health == nil` (extremely rare, engine bug) | Per FR-033: `clamp01(nil)` should NOT crash → treat as 0 → polosa hidden via FR-034 |
| `dt > 1.0` (lag spike, e.g. 1 sec frame stall) | Lerp produces large delta — capped by `target - current` so no overshoot (research R-3 lerp_toward) |
| `dt < 0` (time_global wraparound, theoretical) | **Mandatory** guard: `if dt < 0 then dt = 0 end` (review fix: promoted from optional to mandatory — time_global() wraps after ~24.8 game-days of continuous session) |

**Quick-scan QS-5**: подтвердить точное имя (`actor_on_update` vs `on_actor_update`) в Anomaly 1.5.3 (`[ANT]/gamedata/scripts/`).

---

## 2. GUI_on_show (menu opened)

**Trigger**: при открытии любого full-screen UI: инвентарь (I), КПК (P), карта (M), диалог NPC, торговец, спальный мешок, опции.

**Callback signature**:

```lua
function on_gui_show()
    -- no args
end
```

**Expected behavior**:

```lua
-- Module-local depth counter (review fix: nested menus safety)
local gui_depth = 0

function on_gui_show()
    gui_depth = gui_depth + 1
    if gui_depth == 1 and hud_instance then
        hud_instance:Show(false)   -- state: active → hidden (only on first open)
    end
end
```

**Edge cases**:

| Condition | Expected behavior |
|-----------|-------------------|
| `hud_instance == nil` (callback fires before start_hud completed) | Guard, no-op |
| Player opens/closes menu rapidly | Each show/hide increments/decrements gui_depth — no race condition (callbacks serial in main thread) |
| **Nested menus** (inventory → trader → dialog) | gui_depth > 1; HUD stays hidden until ALL menus closed (review fix) |
| Cutscene / death screen | `actor_on_net_destroy` handles separately (см. §4), resets gui_depth to 0 |

**Why not `hud_instance.Destroy`**: меню — temporary state. Уничтожать UI и пересоздавать каждый раз — overkill. `Show(false)` снимает с render-стека до восстановления.

---

## 3. GUI_on_hide (menu closed)

**Trigger**: при закрытии full-screen UI (комплементарно §2).

**Callback signature**:

```lua
function on_gui_hide()
    -- no args
end
```

**Expected behavior**:

```lua
function on_gui_hide()
    gui_depth = math.max(0, gui_depth - 1)  -- floor at 0 (review fix)
    if gui_depth == 0 and hud_instance then
        hud_instance:Show(true)    -- state: hidden → active (only when ALL menus closed)
    end
end
```

**Edge cases**: те же, что в §2 (nested menus handled by gui_depth counter).

---

## 4. actor_on_net_destroy (death / level transition)

**Trigger**: при смерти ГГ, переходе в главное меню (exit to menu), или при переходе между уровнями (если engine это считает за destroy — quick-scan).

**Callback signature**:

```lua
function on_actor_net_destroy()
    -- no args
end
```

**Expected behavior**:

```lua
function on_actor_net_destroy()
    destroy_hud()
end

function destroy_hud()
    if hud_instance then
        local hud = get_hud()                          -- nil-safe (review fix)
        if hud then hud:RemoveDialogToRender(hud_instance) end
        hud_instance = nil
        last_update_time = nil
    end
    gui_depth = 0   -- reset depth counter (review fix)
end
```

**Edge cases**:

| Condition | Expected behavior |
|-----------|-------------------|
| Player respawns / loads save после смерти | `start_hud` re-fires через CreateTimeEvent на следующем on_game_start |
| Multiple consecutive death scenes | `destroy_hud` идемпотентен (nil-guard) — safe для повторных вызовов |
| `hud_instance` уже nil | No-op (FR-032 guarantee) |

---

## 5. on_game_start (engine entry-point)

**Trigger**: при старте игры (новая игра, load save) — стандартный Anomaly engine hook.

**Callback signature**:

```lua
function on_game_start()
    -- no args, called by engine
end
```

**Expected behavior**:

```lua
function on_game_start()
    RegisterScriptCallback("actor_on_update", on_actor_update)
    RegisterScriptCallback("GUI_on_show", on_gui_show)
    RegisterScriptCallback("GUI_on_hide", on_gui_hide)
    RegisterScriptCallback("actor_on_net_destroy", on_actor_net_destroy)

    CreateTimeEvent("soc_hud_start", "soc_hud_start", INIT_DELAY_S, function()
        start_hud()
        return true  -- one-shot
    end)
end
```

**Invariants**:

- INV-CB1: Этот callback вызывается engine ровно один раз за game session. Повторная регистрация callback'ов не должна происходить.
- INV-CB2: `CreateTimeEvent` с уникальным ID "soc_hud_start" — повторный CreateTimeEvent с тем же ID будет no-op (engine deduplicates).
- INV-CB3: INIT_DELAY_S (default 2.0) — компромисс между "слишком рано (actor не успел заспавниться)" и "слишком поздно (игрок видит миг без HUD)". Значение может быть скорректировано на implement-этапе по live-тесту.

---

## 6. Just-loaded detection

**Problem**: при load save первый `actor_on_update` срабатывает с `displayed_value = 0` (только что создан Bar), но `target_value` может быть, например, 0.3 (HP=30% в сохранении). Без специальной обработки lerp анимирует от 0 до 0.3 за 60мс — это **flash animation**, нарушает FR-031.

**Additional problem (review fix)**: X-Ray может не синхронизировать inventory slots в первых кадрах после load. `find_equipped_outfit` может вернуть nil на frame 1, даже если у игрока надет outfit. Если `just_loaded` сбрасывается после одного кадра, armor bar snap-нется к 0, потом lerp к 100% — flash animation вернётся.

**Decision**: SoCHUD имеет счётчик `just_loaded_frames` (initially `JUST_LOADED_FRAMES_MAX` после Init, default 10 = ~167мс при 60fps). Пока `just_loaded_frames > 0`, все Bar получают `just_loaded = true` и snap-ят мгновенно. Декрементируется каждый кадр.

```lua
JUST_LOADED_FRAMES_MAX = 10  -- ~167ms at 60fps (review fix: multi-frame just_loaded)

function SoCHUD:Update(dt)
    if not db.actor then return end

    local just_loaded = self.just_loaded_frames > 0
    if just_loaded then
        self.just_loaded_frames = self.just_loaded_frames - 1
    end

    -- read targets...
    for _, name in ipairs({"health", "armor", "stamina", "radiation"}) do  -- ordered (review fix)
        local bar = self.bars[name]
        local target = read_for(name, db.actor)
        bar:UpdateValue(target, dt, just_loaded)
    end
end

function Bar:UpdateValue(target, dt, just_loaded)
    target = clamp01(target)   -- nil-safe (review fix)
    if just_loaded then
        self.displayed_value = target   -- instant snap, no lerp (I-B4)
    else
        -- Per-bar danger direction (FR-005 review fix)
        self.displayed_value = lerp_toward(self.displayed_value, target, LERP_SPEED * dt, self.instant_when)
    end
    -- render: fill Show / SetWndRect (bg always visible per FR-034 review fix)
    if self.displayed_value <= 0 then
        self.fill:Show(false)
    else
        self.fill:Show(true)
        self.fill:SetWndRect(Frect():set(0, self.offset_y, math.ceil(self.max_w * self.displayed_value), self.offset_y + self.height))
    end
end
```

**Invariants**:

- INV-CB4: `just_loaded_frames` — `JUST_LOADED_FRAMES_MAX` после `SoCHUD:Init()` (т.е. после load save + INIT_DELAY_S + start_hud).
- INV-CB5: После `JUST_LOADED_FRAMES_MAX` кадров (≈167мс) счётчик достигает 0 и lerp работает нормально для последующих кадров.
- INV-CB6: Это решает FR-031 (no flash animation) для **всех 4** Bar единообразно, включая outfit init race (review fix).

---

## 7. Debug logging contract (FR-042)

**Все** `printf` / `log` вызовы в HUD-коде MUST быть гейтнуты:

```lua
-- Standard log (FR-042, SC-032)
if valera_config.DEV_MODE then
    printf("VALERA HUD: state transition active → hidden")
end

-- Per-frame log (additional throttle to prevent log-spam at 60Hz)
if valera_config.DEV_MODE and valera_config.DEV_F3A_VERBOSE then
    valera_hud_utils.log_verbose("hp=%.2f armor=%.2f stamina=%.2f rad=%.2f",
                                  db.actor.health, ..., ...)
end
```

**Invariants**:

- INV-CB7: При `valera_config.DEV_MODE == false` (production / release build) — **zero** debug-принтов в лог (SC-032).
- INV-CB8: Per-frame logs (вызываются 60 раз в секунду) MUST дополнительно гейтиться через `DEV_F3A_VERBOSE` — иначе log file разрастётся на 100MB за час геймплея.
- INV-CB9: Error logs (lua exceptions, asserts) — НЕ гейтятся, всегда видны для диагностики (SC-031 проверяет именно их отсутствие).

---

## 8. Quick-scan items

См. [research.md §R-8](../research.md) для QS-1..QS-7. Конкретно для callbacks:

- **QS-5**: Подтвердить имя callback для per-frame: `actor_on_update` (default) vs `on_actor_update` vs `bind_stalker_on_update`. Grep: `RegisterScriptCallback.*actor` в `[ANT]/gamedata/scripts/`.

Все QS — non-blocking. Default `actor_on_update` зафиксирован.
