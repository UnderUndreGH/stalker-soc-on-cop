# Contract: Pstor Packet Schema

**Feature**: F2
**Implementation**: `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/shustriy_pstor.script`

Описывает binary-уровневый формат хранения state Шустрого в save-файле + миграцию схемы.

---

## 1. Storage location

Pstor крепится к самому NPC `esc_shustryi` через стандартный Anomaly `xr_logic.pstor_*` API. Это означает:

- Сохраняется автоматически при сохранении сейв-файла.
- Загружается автоматически при загрузке сейва (одновременно с биндером NPC).
- Если NPC unloaded → online'нется → state восстанавливается из последнего save_state.

**Storage owner**: `esc_shustryi` (story_id, постоянная привязка).

---

## 2. Packet schema (v1)

### Top-level keys

| Key | Type | Required | Default | Description |
|-----|------|----------|---------|-------------|
| `nimble.version` | number | yes | 1 | Версия схемы. Менять при изменениях. |
| `nimble.state` | string | yes | `"captured"` | NPC state (см. data-model.md) |
| `nimble.orders.count` | number | yes | 0 | Кол-во активных заказов (0..5) |
| `nimble.quest.state` | string | yes | `"available"` | Quest US-3 state |

### Orders sub-schema (для каждого активного category)

Для каждой category из `{pistol, assault, sniper, outfit, unique}`, **если** этот заказ активен (status ≠ picked_up):

| Key | Type | Required | Default | Description |
|-----|------|----------|---------|-------------|
| `nimble.orders.<cat>.item` | string | yes | — | item_section (например `wpn_groza_nimble`) |
| `nimble.orders.<cat>.box_id` | number | yes | — | engine ID inventory_box |
| `nimble.orders.<cat>.level` | string | yes | — | level.name() при спавне |
| `nimble.orders.<cat>.label` | string | yes | — | RU-описание места ("у деревни Новичков") |
| `nimble.orders.<cat>.status` | string | yes | — | `pending` / `ready_for_pickup` |
| `nimble.orders.<cat>.created` | number | yes | — | game-time seconds |
| `nimble.orders.<cat>.deadline` | number | yes | — | game-time seconds |

**Note**: Если `nimble.orders.<cat>` отсутствует для какой-то category — значит активного заказа в этой категории нет. Это **подразумевается** через keying, не нужно отдельного флага.

### Quest sub-schema

| Key | Type | Required | Default | Description |
|-----|------|----------|---------|-------------|
| `nimble.quest.accepted` | number | optional | nil | game-time когда принят (только если state ≥ accepted) |
| `nimble.quest.delivered` | number | optional | nil | game-time когда сдан item (только если state ≥ item_delivered) |
| `nimble.quest.deadline` | number | optional | nil | game-time когда таймер unique-доставки истечёт (только если state == item_delivered) |

---

## 3. Serialization API

`shustriy_pstor.script` экспортирует низкоуровневые функции:

```lua
-- Используется из object binder NPC esc_shustryi (через на старте online)
function load_state(npc)
    -- Читает pstor через xr_logic.pstor_load_<type>
    local version = pstor_load_number(npc, "nimble.version", 0)
    if version == 0 then
        -- Свежая инициализация (новая игра или Шустрый ещё не имеет pstor)
        cache = default_state()
        return
    end
    if version ~= CURRENT_VERSION then
        cache = migrate(version, npc)
    else
        cache = read_v1(npc)
    end
end

function save_state(npc)
    pstor_save_number(npc, "nimble.version", CURRENT_VERSION)
    pstor_save_string(npc, "nimble.state", cache.state)
    pstor_save_number(npc, "nimble.orders.count", #cache.orders)
    for cat, order in pairs(cache.orders) do
        pstor_save_string(npc, "nimble.orders." .. cat .. ".item", order.item)
        -- ... остальные поля
    end
    pstor_save_string(npc, "nimble.quest.state", cache.quest.state)
    if cache.quest.accepted then
        pstor_save_number(npc, "nimble.quest.accepted", cache.quest.accepted)
    end
    -- ...
end
```

**Note**: точные имена `pstor_load_*` / `pstor_save_*` могут варьироваться по Anomaly fork. Quick-scan TODO: проверить `xr_logic.script` для актуальной сигнатуры.

---

## 4. Migration strategy (для future v2+)

**v1 → v2** (placeholder, будущая фича):
- При detect версии < CURRENT, прочитать всё, что есть, дополнить новые поля дефолтами, обновить version.
- Никогда не удаляем поля без миграции — добавление полей всегда backward-compatible.

**Текущий v1**: миграции нет, так как v1 — первая версия.

---

## 5. Size budget

Расчёт max-case при 5 активных заказах + завершённый quest:

| Component | Bytes (rough estimate) |
|-----------|------------------------|
| `nimble.version` (uint32) | 4 |
| `nimble.state` (~10 chars) | ~15 |
| `nimble.orders.count` (uint32) | 4 |
| `nimble.orders.<cat>.*` × 5 categories × 7 fields | 5 × 7 × ~25 = ~875 |
| `nimble.quest.*` | ~80 |
| Pstor key overhead (engine-side) | ~30 × 50 keys = ~1500 |
| **Total** | **~2500 bytes** |

**Issue**: Это **сильно** превышает первоначальный estimate в 256 байт из plan.md. Engine pstor key overhead значителен.

**Mitigation** (RISK-2):
- Сериализовать orders как один packed string: `"pistol|wpn_groza_nimble|123|escape|у моста|pending|10000|13600;assault|..."` под одним ключом `nimble.orders.packed`. Парсер на load.
- Аналогично для quest.
- Это сводит число pstor keys с ~50 до ~5, экономя engine overhead.

```lua
-- Альтернативная компактная схема (v1):
pstor_save_string(npc, "nimble.v", "1")
pstor_save_string(npc, "nimble.s", cache.state)              -- "c"/"r"
pstor_save_string(npc, "nimble.o", serialize_orders(cache.orders))  -- packed
pstor_save_string(npc, "nimble.q", serialize_quest(cache.quest))    -- packed
```

**Decision**: используем **компактную packed-схему** в реализации. Это снижает размер до ~300-500 байт, что в пределах нормы для NPC pstor.

---

## 6. Update protocol

Любая модификация cached state требует немедленного save_state:

```lua
function set_npc_state(state)
    cache.state = state
    save_state(get_npc())  -- immediate flush
end
```

**Rationale**: Anomaly не гарантирует, что pstor flushed автоматически при object online/offline переходах. Eager save исключает race conditions.

**Performance**: pstor_save_* для одного NPC — O(N) по числу ключей, ~5 ключей × ~50ns = ~250ns. Acceptable для interactive UX.

---

## 7. Test contract

| Test | Setup | Action | Expected |
|------|-------|--------|----------|
| T-PS1 | Новая игра | Заказать пистолет | `pstor_dump_shustriy` показывает 1 active order, status=pending |
| T-PS2 | Pistol заказан | Сохраниться → загрузиться | pstor восстановлен, status=pending, deadline корректный |
| T-PS3 | 5 категорий заказаны | Сохраниться → загрузиться | 5 active orders в pstor, всё восстановлено |
| T-PS4 | US-3 принят | Сохраниться → загрузиться | quest.state=accepted, accepted timestamp корректный |
| T-PS5 | US-3 item_delivered | Сохраниться → загрузиться | quest.state=item_delivered, deadline восстановлен, Order("unique") существует |
| T-PS6 | Order(pistol) ready, подобран | После save_state | nimble.orders.pistol.* удалён из pstor, count -= 1 |
| T-PS7 | Загрузить v0 pstor (теоретически) | Запустить — proper migrate | cache инициализирован дефолтами, нет крэшей |

---

## 8. DEV_MODE debug commands

```lua
-- shustriy.script (DEV_MODE only)
function valera_pstor_dump()
    if not valera_config.DEV_MODE then return end
    local lines = shustriy_pstor.dump()
    for _, line in ipairs(lines) do
        log(line)
    end
end

-- Регистрация через console (если возможно в Anomaly) или через debug-key bind
```

---

## 9. Rollback

Откат к F1: удалить весь pstor через `pstor_clear_all(npc)` (если Anomaly предоставляет такой API). В случае отсутствия API — единственный путь: новая игра.

**Risk acceptance**: F2 не поддерживает откат на runtime — это plan-фаза, не engine. Если игрок откатывает мод до v1.0, его сейв с активными заказами потеряет данные. Документировать в README.
