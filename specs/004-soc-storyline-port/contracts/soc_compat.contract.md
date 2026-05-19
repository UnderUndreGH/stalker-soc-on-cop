# Contract: soc_compat.script (Lua shim layer)

**Feature**: F4 (US-2)
**File**: `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/soc_compat.script` (NEW)

Описывает Lua-прокладку для legacy ТЧ-функций, отсутствующих или имеющих другую сигнатуру в Anomaly engine.

---

## Module exports

| Symbol | Type | Description |
|--------|------|-------------|
| `SHIMS` | module-local table | Декларативный registry shim-функций (см. §2) |
| `_G[<shim_name>]` | global function (per shim) | Каждый shim из SHIMS экспортируется в global namespace |
| `on_game_start` | function | Engine entry-point. Регистрирует все shims, log coverage (FR-014) |

---

## §1. Registry-table structure

```lua
local SHIMS = {
    { name        = "<legacy_tch_function_name>",
      forward     = function(...) ... end,    -- Lua closure
      strategy    = "forward" | "stub",
      source      = "<description>" },        -- e.g., "ТЧ → Anomaly (db.actor:give_info_portion)"
    ...
}
```

**Invariants**:

- INV-SC1: `SHIMS` — module-local, read-only после `on_game_start`.
- INV-SC2: `name` — valid Lua identifier, уникален в registry.
- INV-SC3: `forward` — non-nil function. Если `strategy = "stub"` — closure возвращает nil после log warning.

---

## §2. Required shim functions (default set, expanded by QS-1)

Эти 5 shim'ов — **обязательный baseline** для F4 v1.0. Расширения через QS-1.

### 2.1 give_info(id, who?)

**Legacy ТЧ-signature**: `give_info(id)` — global function, актор выдаёт info_portion.

**Forward**:

```lua
forward = function(id, who)
    if type(id) ~= "string" then return end
    local target = (who and type(who) == "userdata") and who or db.actor
    if not target then return end
    target:give_info_portion(id)
end,
strategy = "forward",
source = "ТЧ → Anomaly (game_object:give_info_portion)",
```

### 2.2 disable_info_portion(id)

**Legacy ТЧ-signature**: `disable_info_portion(id)` — global function, deactivate portion.

**Forward**:

```lua
forward = function(id)
    if type(id) ~= "string" then return end
    if not db.actor then return end
    db.actor:disable_info_portion(id)
end,
strategy = "forward",
source = "ТЧ → Anomaly (db.actor:disable_info_portion)",
```

### 2.3 has_alife_info(id)

**Legacy ТЧ-signature**: `has_alife_info(id)` — global function, check actor's info.

**Forward**:

```lua
forward = function(id)
    if type(id) ~= "string" then return false end
    if not db.actor then return false end
    return db.actor:has_info(id)
end,
strategy = "forward",
source = "ТЧ → Anomaly (db.actor:has_info, renamed)",
```

**Note**: возвращает bool — единственный shim с возвращаемым значением. pcall-wrapper передаёт return value наружу (см. §3).

### 2.4 give_actor(section)

**Legacy ТЧ-signature**: `give_actor(section)` — спавн предмета в инвентарь актора.

**Forward**:

```lua
forward = function(section)
    if type(section) ~= "string" then return end
    if not db.actor then return end
    alife():create(section,
                   db.actor:position(),
                   db.actor:level_vertex_id(),
                   db.actor:game_vertex_id(),
                   db.actor:id())
end,
strategy = "forward",
source = "ТЧ → alife():create with parent_id=actor (constitution мода §8 п.4 OK — это вызов из лор-quest action)",
```

### 2.5 kill_actor(reason?)

**Legacy ТЧ-signature**: `kill_actor(reason)` — script-driven death (cutscene, ending).

**Forward**:

```lua
forward = function(reason)
    if not db.actor then return end
    db.actor:kill(db.actor)  -- self-kill semantic
end,
strategy = "forward",
source = "ТЧ → Anomaly self-kill (game_object:kill)",
```

---

## §3. pcall wrapper pattern (FR-013) + Pending Events Queue (Gemini-F2 fix)

Все shim'ы вызываются через `pcall`. Fatal exceptions → log warning + silent continue. **Дополнительно**: если `db.actor == nil` (load save / level transition / pre-spawn окно), event буферизуется в queue и replay'ится на `actor_on_net_spawn` callback. Без queue события молча терялись бы → quest soft-lock (Gemini-F2 finding 2026-05-19).

```lua
-- Module-local Pending Events Queue (Gemini-F2 fix)
local PENDING_QUEUE = {}

local function flush_pending_queue()
    if not db.actor then return end
    if #PENDING_QUEUE == 0 then return end
    if valera_config.DEV_MODE then
        printf("VALERA SOC_COMPAT: flushing %d pending events on actor_on_net_spawn",
               #PENDING_QUEUE)
    end
    local queue_snapshot = PENDING_QUEUE
    PENDING_QUEUE = {}   -- reset BEFORE replay (avoid re-queue races)
    for _, item in ipairs(queue_snapshot) do
        local ok, err = pcall(item.forward, unpack(item.args))
        if not ok and valera_config.DEV_MODE then
            printf("VALERA SOC_COMPAT: pending event '%s' replay err=%s",
                   item.name, tostring(err))
        end
    end
end

local function make_safe_shim(shim_def)
    return function(...)
        local args = {...}
        -- Gemini-F2 fix: buffer events when db.actor nil
        if not db.actor and shim_def.requires_actor then
            table.insert(PENDING_QUEUE, {
                name = shim_def.name,
                forward = shim_def.forward,
                args = args,
            })
            if valera_config.DEV_MODE then
                printf("VALERA SOC_COMPAT: buffered '%s' (db.actor==nil), queue size=%d",
                       shim_def.name, #PENDING_QUEUE)
            end
            return nil
        end
        local ok, ret_or_err = pcall(shim_def.forward, unpack(args))
        if not ok then
            if valera_config.DEV_MODE then
                printf("VALERA SOC_COMPAT ERROR: shim=%s args=(%s) err=%s",
                       shim_def.name,
                       table.concat({...}, ","),
                       tostring(ret_or_err))
            end
            return nil   -- silent fallback (FR-013)
        end
        return ret_or_err  -- pass through return value (for has_alife_info)
    end
end

-- Registration with double-registration guard (Gemini-F6 / GLM-F6 fix):
for _, shim in ipairs(SHIMS) do
    if _G[shim.name] and type(_G[shim.name]) == "function" then
        -- Already registered (e.g., after `g_reload_scripts`); skip silently
        if valera_config.DEV_MODE then
            printf("VALERA SOC_COMPAT: shim '%s' already registered, skipping", shim.name)
        end
    else
        _G[shim.name] = make_safe_shim(shim)
    end
end
```

**SHIMS table extension**: каждый shim entry должен иметь `requires_actor` boolean field (default `true` для всех 5 baseline shims, поскольку они работают с `db.actor`). Future read-only shims могут быть `requires_actor = false`.

**Invariants**:

- INV-SC4: `pcall` обрабатывает ВСЕ исключения, не пропускает наверх.
- INV-SC5: Return value сохраняется через `ret_or_err` для shim'ов с output (has_alife_info).
- INV-SC6: При DEV_MODE=false — silent (no log spam в production).

---

## §4. Coverage logging (FR-014) + actor_on_net_spawn registration (Gemini-F2 fix)

```lua
function on_game_start()
    -- Register shims (см. §3 — с double-register guard + pending queue)
    for _, shim in ipairs(SHIMS) do
        if _G[shim.name] and type(_G[shim.name]) == "function" then
            if valera_config.DEV_MODE then
                printf("VALERA SOC_COMPAT: shim '%s' already registered, skipping", shim.name)
            end
        else
            _G[shim.name] = make_safe_shim(shim)
        end
    end

    -- Register actor_on_net_spawn callback for pending-queue replay (Gemini-F2)
    RegisterScriptCallback("actor_on_net_spawn", flush_pending_queue)

    if valera_config.DEV_MODE then
        printf("VALERA SOC_COMPAT: registered %d shim functions + pending queue replay", #SHIMS)
        for _, shim in ipairs(SHIMS) do
            printf("  shim %-20s ← %s (strategy=%s, requires_actor=%s)",
                   shim.name, shim.source, shim.strategy, tostring(shim.requires_actor))
        end
    end
end
```

**Output example в DEV-логе**:

```text
VALERA SOC_COMPAT: registered 5 shim functions
  shim give_info             ← ТЧ → Anomaly (game_object:give_info_portion) (strategy=forward)
  shim disable_info_portion  ← ТЧ → Anomaly (db.actor:disable_info_portion) (strategy=forward)
  shim has_alife_info        ← ТЧ → Anomaly (db.actor:has_info, renamed) (strategy=forward)
  shim give_actor            ← ТЧ → alife():create with parent_id=actor (strategy=forward)
  shim kill_actor            ← ТЧ → Anomaly self-kill (game_object:kill) (strategy=forward)
```

---

## §5. Quick-scan QS-1 extension protocol

Если на implement-фазе grep `[ANT]/gamedata/scripts/` найдёт дополнительные ТЧ-функции, добавляются в SHIMS:

| Кандидат (типичный ТЧ) | Pattern для grep | Forward strategy |
|------------------------|------------------|------------------|
| `spawn_section(section, pos)` | `\bspawn_section\(` | `alife():create(section, vector(pos), ...)` |
| `move_actor(pos)` | `\bmove_actor\(` | `db.actor:set_position(vector(pos))` |
| `create_squad(section, smart)` | `\bcreate_squad\(` | `alife():create_squad(section, smart_id)` |
| `level_changer_invitation` | `\blevel_changer_invitation\b` | `xr_effects.level_changer_invitation` forward |
| `set_actor_pos(pos)` | `\bset_actor_pos\(` | как `move_actor` |
| `give_money(amount)` | `\bgive_money\(` | `db.actor:give_money(amount)` |

**Action на implement-фазе**: запустить grep, добавить найденные shim'ы в SHIMS table, run testing playthrough на Cordon — если log показывает `attempt to call global 'xxx'` — найден ещё shim-кандидат, добавить и retest.

---

## §6. Error classification (anti-pattern §14.4 coding standards)

`soc_compat.script` НЕ классифицирует ошибки через substring match (`err.message:includes("...")`). Использует structural signals:

- `ok = false` (pcall result) — error happened
- `ret_or_err` — error object (тип varies)
- DEV-log выводит `tostring(ret_or_err)` — для diagnose, но не для control flow

---

## §7. Invariants summary

- INV-SC1: `SHIMS` read-only после init.
- INV-SC2: Каждый shim name — valid Lua identifier, уникальный.
- INV-SC3: Каждый shim имеет non-nil forward function.
- INV-SC4: Все shim calls pcall-wrapped.
- INV-SC5: Return values passed through wrapper.
- INV-SC6: DEV_MODE=false → silent log (production-safe).
- INV-SC7: `on_game_start` вызывается **один раз** engine-ом, registration идемпотентна. **Double-registration guard** (Gemini-F6 / GLM-F6 fix 2026-05-19): check `_G[name]` existence перед re-write — защищает от `g_reload_scripts` console command + от other-mod conflicts.
- INV-SC8: `soc_compat.script` НЕ хранит state между shim вызовами (shim closures stateless). **Exception** (Gemini-F2 fix): `PENDING_QUEUE` module-local table для buffering events до actor spawn — содержит short-lived state, очищается на каждый `actor_on_net_spawn`.
- INV-SC9 (Gemini-F2 added 2026-05-19): Если `db.actor == nil` и `shim.requires_actor == true` — событие buffered в `PENDING_QUEUE`, replay через `actor_on_net_spawn` callback. **No silent event drops** — все события либо выполняются immediately, либо deferred-then-replayed.
