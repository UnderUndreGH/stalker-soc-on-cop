# Data Model: Шустрый 2.0 (F2)

**Feature**: 002-nimble-trader-2
**Phase**: 1 (Design & Contracts)

---

## Цель

Зафиксировать сущности feature-level, их атрибуты, отношения, state transitions и инварианты. Это **логическая** модель — engine-mapping (Lua tables, LTX-секции, pstor-ключи) детализирован в [contracts/](./contracts/).

---

## Entities

### Шустрый (esc_shustryi)

NPC-узел всей фичи. Один экземпляр на сейв.

**Identity**:

- `story_id` (engine-level): `esc_shustryi` (стабильно через игру, привязка через `system.ltx` и `character_desc_*.xml`)
- `id` (engine-level): runtime numeric ID, выдаётся X-Ray при спавне

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `state` | enum | pstor (`nimble.state`) | Текущая фаза: `captured` / `relocated` |
| `is_invulnerable` | bool (derived) | logic-секция LTX | true пока quest не closed (см. invulnerable.contract.md) |
| `current_smart` | string (derived) | engine | Текущий смарт-террейн (`esc_lager_3` или `esc_village_3` после миграции) |
| `dialog_set` | string (derived) | character_desc.xml | Привязанный набор диалогов (постоянно `escape_nimble_*`) |

**State Machine**:

```
                   freedom-dialog action
                   (info esc_shustryi_freed)
                          │
                          ▼
    ┌──────────────┐         ┌──────────────┐
    │  captured    │ ──────► │  relocated   │  (необратимо, FR-013)
    └──────────────┘         └──────────────┘
         │                          │
         │ invulnerable=true        │ invulnerable пока
         │ пока quest не closed     │ quest не closed
         │                          │
         └────►  quest_closed       │
                   ──────► invulnerable=false (mortal)
                      ▲
                      │
                      └────── quest completed OR declined
                              (info esc_shustryi_quest_unique_completed
                               OR esc_shustryi_quest_unique_declined)
```

**Invariants**:

- I-1: `state == captured` ⇒ Шустрый в смарт-террейне АТП (`esc_lager_3`)
- I-2: `state == relocated` ⇒ Шустрый в смарт-террейне Деревни Новичков (`esc_village_3` — точное имя в quick-scan)
- I-3: Переход `captured → relocated` происходит **только** через action `shustriy_migration.action_release_and_migrate` (триггерится диалогом)
- I-4: Переход `relocated → captured` **запрещён** (необратимая миграция)
- I-5: `is_invulnerable = true` при `state ∈ {captured, relocated}` **И** ни `esc_shustryi_quest_unique_completed`, ни `esc_shustryi_quest_unique_declined` не выданы

---

### Order

Запись о текущей покупке. До 5 параллельных (по числу категорий, см. EC-3). Не более одной на категорию (FR-004).

**Identity**:

- `id`: `nimble_order_<category>` (например, `nimble_order_pistol`) — derivable from category, гарантирует уникальность

**Attributes**:

| Field | Type | Pstor key | Description |
|-------|------|-----------|-------------|
| `category` | enum | implicit (key) | `pistol` / `assault` / `sniper` / `outfit` / `unique` |
| `item_section` | string | `nimble.orders.<cat>.item` | Конкретный wpn_*/outfit_* section, выбранный из orders_table |
| `drop_box_id` | number | `nimble.orders.<cat>.box_id` | Engine ID `inventory_box` на карте |
| `drop_level_name` | string | `nimble.orders.<cat>.level` | Имя локации, где создан drop_point |
| `drop_label` | string | `nimble.orders.<cat>.label` | Человекочитаемая локация ("у Сидоровича", "под мостом") |
| `status` | enum | `nimble.orders.<cat>.status` | `pending` / `ready_for_pickup` / `picked_up` (только `pending` и `ready_for_pickup` хранятся; `picked_up` удаляет запись) |
| `created_at` | number (game-seconds) | `nimble.orders.<cat>.created` | Game time момента создания |
| `deadline_at` | number (game-seconds) | `nimble.orders.<cat>.deadline` | Game time когда таймер закончится (для `pending`) |

**State Machine**:

```
   make_order()                    finish_order()
   (precondition: no active        (CreateTimeEvent fires
    order in this category)        after wait_time)
          │                              │
          ▼                              ▼
    ┌──────────────┐  timer  ┌─────────────────────┐
    │  pending     │ ──────► │ ready_for_pickup    │
    └──────────────┘         └─────────────────────┘
                                      │
                                      │ player loots box
                                      │ (xr_motivator.on_use_callback)
                                      ▼
                              ┌─────────────────────┐
                              │ picked_up (removed) │
                              └─────────────────────┘
```

**Invariants**:

- I-O1: Не более одного `pending` или `ready_for_pickup` на одну категорию одновременно (enforced by precondition в can_order_*)
- I-O2: `deadline_at > created_at`, и `deadline_at - created_at == shustriy_config.timers[category]`
- I-O3: При `status == ready_for_pickup` объект `drop_box_id` существует на карте `drop_level_name`
- I-O4: При `picked_up` — запись удаляется из pstor И ассоциированный `inventory_box` обязательно освобождается через `alife():release(box_object)` (см. shustriy_dropbox `release_box(box_id)`). Накопление пустых контейнеров в release-сборках запрещено (save-bloat / level-clutter risk; см. [reviews/gemini.md](./reviews/gemini.md) F1).

**Validation rules**:

- V-O1: `category ∈ {"pistol", "assault", "sniper", "outfit", "unique"}` — иначе reject в `can_order_*` precondition
- V-O2: `category == "unique"` ⇒ заказ создаётся **только** через `action_complete_quest_handover`, не через денежный диалог
- V-O3: При создании заказа категории X должно выполняться `not has_active_order(X)` — иначе precondition блокирует

---

### DropPoint

Физический тайник в игровом мире, ассоциированный с одним `Order`.

**Identity**:

- `box_id` (engine): runtime numeric ID `inventory_box` объекта

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `box_id` | number | engine | Runtime ID |
| `level_name` | string | engine (`level.name()` at spawn) | Локация, где спавнен |
| `position` | vector | engine | XYZ |
| `level_vertex` | number | engine | level_vertex_id |
| `game_vertex` | number | engine | game_vertex_id |
| `safe_spot_id` | string | shustriy_config.drop_spots | Логический ID safe-spot ("esc_drop_01") |
| `contained_item_section` | string | engine (alife child) | Имя секции спавненного item внутри |
| `map_spot_active` | bool | derived | true если `map_add_object_spot` активен |

**Lifecycle**:

```
   spawn_drop_point()                    on_actor_loot
   (alife():create("inventory_box",      (xr_motivator.on_use_callback
    pos, lv, gv))                         или event-based detection)
          │                                       │
          ▼                                       ▼
    ┌──────────────┐                    ┌─────────────────────┐
    │   active     │  ────────────────► │   looted (cleanup)  │
    │ map_spot=ON  │                    │   map_spot=OFF      │
    └──────────────┘                    └─────────────────────┘
```

**Invariants**:

- I-D1: Один DropPoint = один Order (1:1)
- I-D2: `position` всегда на достижимом для актора level_vertex (FR-005)
- I-D3: При `looted` — соответствующий Order переходит в `picked_up` и удаляется из pstor

---

### Quest (quest_unique_weapon)

Состояние US-3 квеста. Один экземпляр на сейв.

**Identity**: implicit, привязан к Шустрому. В pstor ключи `nimble.quest.*`.

**Attributes**:

| Field | Type | Pstor key | Description |
|-------|------|-----------|-------------|
| `state` | enum | `nimble.quest.state` | См. ниже |
| `accepted_at` | number (game-seconds, optional) | `nimble.quest.accepted` | Game time принятия |
| `delivered_at` | number (game-seconds, optional) | `nimble.quest.delivered` | Game time сдачи quest_item |
| `deadline_at` | number (game-seconds, optional) | `nimble.quest.deadline` | Game time когда таймер доставки unique истечёт |
| `target_item_section` | string | const `quest_item_shustryi_flash_v1` | Целевой quest_item |
| `target_position` | vector (const) | shustriy_config.quest_target | Где спавнится quest_item |
| `target_level` | string | const `garbage` | Локация спавна |

**State Machine**:

```
   shustriy в state=relocated
   game start (Phase 0)
          │
          ▼
    ┌──────────────┐
    │  available   │ ◄────── default state when shustriy migrates
    └──────────────┘
          │
          │ action_accept_unique_quest
          │ (info: shustriy_quest_accepted)
          ▼
    ┌──────────────┐
    │   accepted   │
    │  + quest_item│
    │   spawned    │
    └──────────────┘
          │
          │ action_complete_quest_handover
          │ (item transferred to npc, item removed)
          │ (info: shustriy_quest_item_delivered)
          ▼
    ┌──────────────────┐    timer (deadline_at)
    │  item_delivered  │ ────────────────────────┐
    │  (unique order   │                         │
    │   created in     │                         ▼
    │   "unique"       │              ┌─────────────────────┐
    │   category)      │              │  weapon_received    │
    └──────────────────┘              │  (player looted box)│
          │                           │  info: shustriy_q.. │
          │                           │   _unique_completed │
          │                           └─────────────────────┘
          │
          OR (from "available" branch)
          │
    ┌──────────────┐
    │  declined    │ ──────► info: shustriy_quest_unique_declined
    └──────────────┘         (alternative path, blocks future quest reopening)
```

**Invariants**:

- I-Q1: `state ∈ {accepted, item_delivered}` ⇒ Шустрый invulnerable (см. I-5)
- I-Q2: `state == accepted` ⇒ существует `Order` категории `unique` **НЕТ**; `quest_item` существует на `target_level` ИЛИ в инвентаре актора
- I-Q3: `state == item_delivered` ⇒ `Order` категории `unique` существует со `status=pending`, `deadline_at` совпадает с `nimble.quest.deadline`
- I-Q4: `state == weapon_received` ⇒ актор получил unique weapon (через тот же тайник-flow что и обычные заказы), info `shustriy_quest_unique_completed` выдан
- I-Q5: `state == declined` ⇒ info `shustriy_quest_unique_declined` выдан, повторный диалог "уникальный заказ" **скрыт** (FR-025)
- I-Q6: При `weapon_received` или `declined` — снимается F1+F2 invulnerable Шустрого
- I-Q7: `state == available` доступен только после `shustriy.state == relocated` (FR-020)

**Validation rules**:

- V-Q1: Сдача `target_item` (action_complete_quest_handover) валидна **только** при `state == accepted` и `actor:object(target_item_section) ~= nil` (предмет в инвентаре)
- V-Q2: Принятие квеста (action_accept_unique_quest) валидно **только** при `state == available` и `shustriy.state == relocated`

---

### Реляционная карта

```
   Шустрый (1) ─────────── (1) Quest
       │                       │
       │ owns                  │ triggers (state=item_delivered)
       │                       │
       │ (1..N)                ▼
       └─────────────► Order (1) ─── (1) DropPoint
                       
   Order.category == "unique" ⇒ Order создан только если Quest.state == item_delivered
```

---

## Pstor Packet Schema (v1)

Полный формат — см. [contracts/pstor.contract.md](./contracts/pstor.contract.md).

Сводно:

```
nimble.version              : number (= 1)
nimble.state                : string (captured / relocated)
nimble.orders.count         : number (0..5)
nimble.orders.<cat>.item    : string  ; для каждой активной категории
nimble.orders.<cat>.box_id  : number
nimble.orders.<cat>.level   : string
nimble.orders.<cat>.label   : string
nimble.orders.<cat>.status  : string (pending / ready_for_pickup)
nimble.orders.<cat>.created : number
nimble.orders.<cat>.deadline: number
nimble.quest.state          : string (available / accepted / item_delivered / weapon_received / declined)
nimble.quest.accepted       : number (если state >= accepted)
nimble.quest.delivered      : number (если state >= item_delivered)
nimble.quest.deadline       : number (если state == item_delivered)
```

Размер pstor packet при 5 активных заказах + квест: **~300-500 байт packed** — источник истины [contracts/pstor.contract.md §5](./contracts/pstor.contract.md). Первичный naive estimate ~200-220 байт без учёта engine pstor key overhead был пересмотрен; см. [research.md RISK-2](./research.md#открытые-риски).

---

## Validation summary

Все требования из spec.md покрыты:

| Spec FR | Entity / Invariant |
|---------|---------------------|
| FR-001 (тайник вместо инвентаря) | Order + DropPoint |
| FR-002 (ПДА с координатами) | Order.drop_label + DropPoint.position |
| FR-003 (нет тайм-аута) | Order.status может оставаться `ready_for_pickup` навсегда (нет state с очисткой по времени) |
| FR-004 (блок дубля) | I-O1 + V-O3 |
| FR-005 (достижимость) | I-D2 |
| FR-006 (save/load) | Pstor schema |
| FR-010 (миграция через диалог) | Шустрый I-3 |
| FR-011 (доступен до триггера) | Шустрый state=captured + dialog reachable |
| FR-012 (доступен после миграции) | Шустрый state=relocated + dialog reachable |
| FR-013 (необратимая миграция) | I-4 |
| FR-014 (state в сейве) | nimble.state в pstor |
| FR-015 (нейтрально к новичкам) | combat_ignore_cond в logic@esc_village_shustryi (см. invulnerable.contract.md) |
| FR-020 (ветка после миграции) | I-Q7 + V-Q2 |
| FR-021 (квест в ПДА) | tm_esc_shustryi_quest.ltx (см. tm_quest.contract.md) |
| FR-022 (спавн в локации без F4) | Quest.target_level = garbage |
| FR-023 (сдача убирает item) | V-Q1 + action |
| FR-024 (тот же тайник-канал) | Order.category=unique → DropPoint (см. реляц. карта) |
| FR-025 (однократный квест) | I-Q5 (`declined`/`weapon_received` блокируют ветку) |
| FR-026 (state в сейве) | nimble.quest.* в pstor |
| FR-027 (секционное имя) | Quest.target_section + R-6 в research.md |
| FR-030 (только Z_SoC) | Structure Decision в plan.md |
| FR-031 (DLTX) | invulnerable.contract.md |
| FR-032 (русский) | dialogs.contract.md + tm_quest.contract.md |
| FR-033 (совместимость с F1) | R-5/R-12 + invulnerable.contract.md |
