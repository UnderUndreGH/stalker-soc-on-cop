# Data Model: F6 v2 — Бес (Свалка)

**Feature**: 005-guides-fast-travel
**Phase**: 1 (Design & Contracts)

---

## Цель

Зафиксировать 3 entities feature-level, атрибуты, состояния, инварианты. **No new pstor** — все state через engine-managed info_portions + character_desc + LTX logic.

---

## Entities

### gar_bes (Бес NPC)

**Identity**:
- `story_id`: `gar_bes` (string) → numeric `200510` через `mod_system_storyids.ltx` Section E
- engine `id`: runtime numeric

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `name` | string | character_desc | "Бес" (рус.) |
| `community` | string | character_desc | `stalker_marginal` (или fallback `stalker`) — research R-1 |
| `default_dialog` | string | character_desc | `gar_bes_main` (dialog id) |
| `level_name` | string | engine | `garbage` (Свалка) |
| `smart_terrain` | string | gar_bes.ltx logic | TBD via QS-2 (neutral safe-spot) |
| `position` | vector | gar_bes.ltx logic | gvid + lvid + position TBD via QS-2 |
| `invulnerable` | bool (derived) | mod_gar_bes.ltx | true пока `+bes_quest_done` info НЕ выдан; false после |
| `quest_state` | enum (derived) | actor info_portions | `not_started` / `active` / `completed` |

**State Machine** (quest_state derived from info_portions):

```text
                 give_quest action
   ┌─────────────┐                ┌─────────────┐
   │ not_started │ ──────────────→│   active    │
   │             │  (give info     │             │
   │             │   bes_quest_    │             │
   │             │   given)        │             │
   └─────────────┘                └─────────────┘
                                         │
                                         │ complete_quest action
                                         │ (give info bes_quest_done +
                                         │  take 3× af_blood + pay 4500 RU)
                                         ▼
                                  ┌─────────────┐
                                  │ completed   │
                                  │             │
                                  │ Бес mortal  │
                                  │ (DLTX flips │
                                  │  invulnerable→false)
                                  └─────────────┘
```

**Invariants**:

- I-N1: `story_id = gar_bes` (string) ↔ numeric `200510` через DLTX `mod_system_storyids.ltx`. Both must match.
- I-N2: `community ∈ {stalker_marginal, stalker}` — verified via QS-1.
- I-N3: `invulnerable=true` iff `not has_info(bes_quest_done)` — enforced через DLTX cond.
- I-N4: `default_dialog = gar_bes_main` must reference XML id в `dialogs_garbage_bes.xml`.
- I-N5: Spawn position MUST НЕ overlap с Anthology bandit smart_terrain "actor visibility radius" (FR-021 conflict avoidance).

---

### Bes Trade Inventory

**Identity**: implicit (one instance, attached к gar_bes through dialog `dialogs.relocate_item` calls).

**Attributes** (per inventory entry):

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `item_section` | string | const (R-4) | Engine item section (`ammo_5.45x39_fmj`, `medkit`, `af_blood`, etc.) |
| `category` | enum | const | `ammo` / `medkit` / `artifact` / `misc` |
| `quantity_initial` | number | const | Starting count в inventory |
| `price_per_unit_RU` | number | const | Price в RU |
| `restockable` | bool | const | true если restocks через game-day cycle |
| `tier` | enum | const | `low` / `mid` / `high` — для balance audit |

**Inventory entries** (10 items per R-4):

```text
Category  | Item                | Qty | Price | Tier | Restock
---------|---------------------|-----|-------|------|--------
ammo     | ammo_5.45x39_fmj   | 60  | 25    | mid  | yes
ammo     | ammo_9x18_fmj       | 50  | 15    | low  | yes
ammo     | ammo_12x70_buck     | 20  | 80    | mid  | yes
medkit   | medkit (army)       | 5   | 1500  | mid  | yes
medkit   | bandage             | 10  | 200   | low  | yes
artifact | af_blood            | 1   | 5000  | high | no (one-shot)
artifact | af_thorn            | 1   | 4500  | high | no
misc     | device_torch        | 1   | 800   | low  | no
misc     | vodka               | 3   | 100   | low  | yes
misc     | bread               | 5   | 30    | low  | yes
```

**Invariants**:

- I-T1: Каждый item_section существует в Anomaly base (verified QS-4).
- I-T2: Sum value of inventory ≈ 12,000 RU — balanced для early-game.
- I-T3: Restockable items reset каждые 2 game-days (стандартный Anomaly trader cycle).
- I-T4: Artifacts (af_blood / af_thorn) — НЕ restockable (one-shot ownership transfer).

---

### Bes Quest

**Identity**: implicit (one quest instance, tracked через `tm_gar_bes_quest.ltx` task manifest + info_portion chain).

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `quest_id` | string | const | `tm_gar_bes_blood` |
| `required_item_section` | string | const | `af_blood` |
| `required_count` | number | const | 3 |
| `reward_RU_per_item` | number | const | 1500 |
| `total_reward_RU` | number | derived | 1500 × 3 = 4500 |
| `info_portion_given` | string | const | `bes_quest_given` |
| `info_portion_done` | string | const | `bes_quest_done` |
| `quest_type` | enum | const | `one_shot_fetch` |

**State Machine**:

```text
            actor receives quest from Бес
            (dialog action_give_quest)
                       │
                       ▼
            ┌──────────────────────┐
            │ active               │
            │ (info: bes_quest_    │
            │  given;               │
            │  task in PDA active) │
            └──────────────────────┘
                       │
                       │ player collects 3 af_blood
                       │ + returns to Бес
                       ▼
            actor:object("af_blood") count >= 3
            (precondition for completion dialog branch)
                       │
                       │ action_complete_quest:
                       │ - take 3 af_blood from actor
                       │ - give_money(+4500 RU)
                       │ - give_info(bes_quest_done)
                       │ - task complete in PDA
                       ▼
            ┌──────────────────────┐
            │ completed            │
            │ (info: bes_quest_    │
            │  done; Бес mortal)   │
            └──────────────────────┘
```

**Invariants**:

- I-Q1: `bes_quest_given` issued exactly once.
- I-Q2: `bes_quest_done` issued only if `bes_quest_given` previously active AND actor has >= 3 `af_blood` AT MOMENT of completion dialog.
- I-Q3: Reward `give_money(+4500 RU)` issued exactly once at completion.
- I-Q4: 3× `af_blood` removed from actor inventory at completion (либо ручной transfer, либо `dialogs.relocate_item`).
- I-Q5: Quest cannot be re-given после completion (dialog branch 20.4 "Спасибо, сталкер, дело сделано").

**Validation rules**:

- V-Q1: `required_count > 0`.
- V-Q2: `total_reward_RU = required_count × reward_RU_per_item` (computed, not hardcoded separately).
- V-Q3: Если `af_blood` actor inventory < 3 при попытке complete — dialog branch 20.3 ("Я что, на гадалку похож? Принеси все 3.") вместо 20.2.

---

## Реляционная карта

```text
   gar_bes (NPC, 1 instance)
       │
       ├── owns ──→ Bes Trade Inventory (10 items, restockable subset)
       │
       └── gives ──→ Bes Quest (1 instance, one-shot)
                       │
                       └── requires ──→ 3× af_blood (player must possess)
                              │
                              └── reward ──→ +4500 RU + bes_quest_done info
```

---

## Persistence Schema

**N/A** — F6 не использует pstor. State через engine-managed:

1. **info_portions** (engine save format):
   - `bes_quest_given` — quest активен/выдан
   - `bes_quest_done` — quest завершён
2. **Story ID mapping** (engine save format):
   - `gar_bes = 200510` через `mod_system_storyids.ltx`
3. **NPC live state** — Anthology stalker save format (position, inventory remaining, dialog history).

**Loading**: при load save все info_portions + story_ids + NPC state восстанавливаются engine'ом. F6 Lua module `gar_bes_quest.script` — stateless, никаких post-load init.

---

## Validation summary

| Spec FR | Entity / Invariant |
|---------|---------------------|
| FR-001 (Бес profile) | gar_bes NPC + I-N1..I-N5 |
| FR-002 (LTX logic) | gar_bes NPC.smart_terrain + position |
| FR-003 (≥3 dialog branches) | Bes Quest state machine + Trade Inventory |
| FR-004 (≥8 trade items) | Bes Trade Inventory (10 items) + I-T1 |
| FR-005 (≥1 quest) | Bes Quest + I-Q1..I-Q5 |
| FR-006 (auto-spawn) | gar_bes NPC.smart_terrain binding |
| FR-020 (neutral safe-spot) | gar_bes NPC.position + V-LM (FR-021) |
| FR-021 (no faction conflict) | I-N5 (no smart_terrain overlap) |
| FR-030 (invulnerable DLTX) | gar_bes NPC.invulnerable + I-N3 |
| FR-031 (story_id 200510) | gar_bes NPC.story_id + I-N1 |
| FR-032 (no F1/F2/F4 collision) | I-N1 numeric range exclusivity (200510 vs 200000-200499 F4) |
| FR-040..042 (Anthology verify) | N/A (verification только, не data) |
| FR-050..052 (lore) | Bes Quest dialog phrases (style audit, не data) |
| FR-090..094 (cross-section) | All entities through Anomaly engine standard |
