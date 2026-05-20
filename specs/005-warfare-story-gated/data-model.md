# Data Model: F5 — Warfare с сюжетной защитой (story-gated progressive unlock)

**Feature**: 005-warfare-story-gated
**Phase**: 1 (Design & Contracts)

---

## Цель

Зафиксировать сущности feature-level, атрибуты, отношения, state transitions, инварианты. F5 — **не создаёт собственного pstor** (как F4): все state через engine-managed info_portions. DLTX conditional syntax `sim_avail = {+<info>} true, false` делегирует persistence engine'у. Это логическая модель — DLTX-mapping детализирован в [contracts/](./contracts/).

---

## Entities

### WarfareGate

Логический концепт: один «затвор» = один набор smart_terrains, которые переходят из `sim_avail = false` в `sim_avail = true` по info_portion триггеру. Не имеет engine-level ID — существует как DLTX-патч (per CQ1=D, CQ4=B).

**Identity**: `gate_id` — символьное имя для документации (например, `darkvalley_x18`, `yantar_x16`).

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `gate_id` | string | manual | Уникальный идентификатор затвора (docs-only, не в engine) |
| `scope` | enum | CQ1=D | `region` (все smarts на локации) или `smart` (конкретный smart_terrain) |
| `target_id` | string | engine config | Имя локации (`darkvalley`) или smart_terrain ID (`gar_smart_terrain_3_7`) |
| `milestone_info_portion` | string | F4 storyline | info_portion который переключает sim_avail в true (e.g., `dar_x18_done`) |
| `default_state` | bool | const | `false` — sim_avail = false до триггера |
| `conditional_state` | string | DLTX syntax | `{+<milestone_info_portion>} true, false` — DLTX conditional expression |

**State Machine** (per WarfareGate):

```text
   game start / level load
          │
          ▼
   ┌──────────────┐
   │   locked     │ sim_avail = false (warfare squads НЕ спавнятся)
   └──────────────┘
          │
          │ milestone_info_portion fires (quest completion / info give)
          │ + player travels to level (lazy per CQ4=B)
          ▼
   ┌──────────────┐
   │   unlocked   │ sim_avail = true (warfare squads спавнятся по warfare_levels.script)
   └──────────────┘
```

**Transition semantics** (per CQ4=B Lazy DLTX):
- `locked → unlocked`: движок re-evaluates DLTX conditional `sim_avail = {+dar_x18_done} true, false` при smart_terrain init (обычно при level load когда игрок enters region). Не immediate, не polling — lazy на next visit.
- `unlocked → locked`: **НЕВОЗМОЖНО**. info_portion не удаляется из save. Односторонний переход.

**Invariants**:

- I-G1: Каждый WarfareGate привязан ровно к одному `milestone_info_portion` (нет OR-комбинаций в одной DLTX строке — читаемость).
- I-G2: `scope = region` gates MUST покрывать ВСЕ smart_terrains на целевой локации (no partial region lock — FR-001).
- I-G3: `scope = smart` gates НЕ влияют на другие smart_terrains на той же локации (FR-003/FR-004).
- I-G4: Для Кордона (escape) НЕ существует region-level gate (per CQ3=A — Кордон warfare-active с начала).

---

### StoryRegion

Таблица привязки локаций к milestone info_portion'ам для region-level gating (CQ1=D-B слой). ~4-5 записей. Реализуется как DLTX-патчи `mod_simulation_objects_props_<level>.ltx`.

**Identity**: `level_name` — engine-level имя локации.

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `level_name` | string | engine | Имя локации (e.g., `darkvalley`) |
| `display_name_rus` | string | manual | Русское имя (e.g., «Тёмная Долина») |
| `milestone_info_portion` | string | F4 storyline | info_portion story-milestone'а для разблокировки |
| `milestone_description` | string | manual | Что сделал игрок (e.g., «Прошёл X-18») |
| `gated_smarts` | list of strings | engine config | Все smart_terrain IDs на этой локации |
| `dltx_file` | string | derived | Имя DLTX-файла (`mod_simulation_objects_props_<level>.ltx`) |

**Записи** (preliminary, уточняется в plan-phase):

| level_name | display_name_rus | milestone_info_portion | milestone_description |
|------------|-----------------|----------------------|-----------------------|
| `darkvalley` | Тёмная Долина | `dar_x18_done` | Прошёл X-18 |
| `yantar` | Янтарь | `yan_x16_done` * | Прошёл X-16 |
| `radar` | Радар | `rad_x10_done` * | Прошёл X-10 / Радар |
| `pripyat` | Припять | `pri_entered` * | После X-10 / доступ к Припяти |
| `sarcophagus` | X-19 / Саркофаг | `sar_entered` * | После Припяти (optional) |

> \* Точные info_portion имена — TBD plan-phase quick-scan. Имена выше — placeholder по аналогии с F4 `dar_x18_done`.

**Validation rules**:

- V-SR1: Каждый `level_name` уникален (no duplicate region entries).
- V-SR2: `milestone_info_portion` ссылается на реально существующий info_portion из F4 storyline (FR-011).
- V-SR3: `gated_smarts` содержит ≥1 smart_terrain (пустой регион не имеет смысла для gating).
- V-SR4: Записи НЕ включают `escape` (Кордон), `garbage` (Свалка), `bar` (Бар) — эти локации warfare-active по умолчанию (per CQ3=A, FR-002).

---

### ProtectedSmart

Таблица индивидуальных smart_terrains для сюжетных NPC в уже-warfare-активных регионах (CQ1=D-C слой). ~10-12 записей. Реализуется как DLTX-патчи на конкретные smart_terrain конфиги.

**Identity**: `smart_id` — engine-level ID smart_terrain'а.

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `smart_id` | string | engine config | ID smart_terrain (e.g., `gar_smart_terrain_3_7`) |
| `level_name` | string | engine config | Локация где smart_terrain находится |
| `npc_id` | string | F4 story_ids | Story-id NPC (e.g., `esc_sidorovich`) |
| `npc_name_rus` | string | manual | Имя NPC (e.g., «Сидорович») |
| `protection_milestone_info_portion` | string | F4 storyline | info_portion после которого smart разблокируется (quest-done) |
| `f1_overlap` | bool | F1 spec | true если NPC уже имеет F1 invulnerable DLTX-патч (CQ2=A overlap) |

**Записи** (preliminary, уточняется в plan-phase):

| smart_id | level_name | npc_id | npc_name_rus | protection_milestone | f1_overlap |
|----------|-----------|--------|-------------|---------------------|------------|
| `esc_smart_terrain_1` * | escape | `esc_sidorovich` | Сидорович | `esc_sidorovich_quest_done` * | no |
| `gar_smart_terrain_3_7` | garbage | `gar_hellcar` | Бес | `bes_quest_done` * | no |
| `gar_smart_terrain_*` * | garbage | `bar_leader` | Барин | `bar_leader_quest_done` * | no |
| `esc_smart_terrain_*` * | escape | `esc_lis` | Лис | `lis_quest_done` * | **yes** |
| `esc_smart_terrain_*` * | escape | `esc_fanat` | Фанат | `fanat_quest_done` * | **yes** |
| `esc_smart_terrain_*` * | escape | `esc_shustriy` | Шустрый | `shustriy_quest_done` * | **yes** |
| `esc_smart_terrain_*` * | escape | `esc_tolik` | Толик | `tolik_quest_done` * | **yes** |
| `yan_smart_terrain_*` * | yantar | `yan_saharov` | Сахаров | `yan_saharov_quest_done` * | no |
| `yan_smart_terrain_*` * | yantar | `yan_doctor` | Доктор | `yan_doctor_quest_done` * | no |
| `rad_smart_terrain_*` * | radar | `rad_strelok` | Стрелок | `rad_strelok_quest_done` * | no |
| `val_smart_terrain_*` * | darkvalley | `val_npc_*` | NPC Тёмной Долины | TBD | no |
| `pri_smart_terrain_*` * | pripyat | `pri_npc_*` | NPC Припяти | TBD | no |

**Note (per GLM-F7 LOW fix 2026-05-21)**: entries для StoryRegion-locked regions (radar/darkvalley/pripyat) are **conditional on QS-3 findings**. Если QS-3 reveals story NPCs at those smart_terrains требующих post-unlock individual protection → add corresponding T019 sub-task. Если region-level protection alone sufficient (no overlap NPCs in those regions) → these ProtectedSmart entries SKIPPED, V-PS4 still satisfied (entries marked as "deferred to QS-3 conclusion").

> \* Точные smart_terrain IDs, npc_ids, info_portion имена — TBD plan-phase quick-scan D-5/D-6.

**Validation rules**:

- V-PS1: `smart_id` уникален (один smart_terrain — одна запись).
- V-PS2: `npc_id` ссылается на реально существующий story_id из F4 Story ID Migration Table.
- V-PS3: `f1_overlap = true` записи НЕ должны модифицировать F1 DLTX-патчи (CQ2=A, FR-005).
- V-PS4 (revised per GLM-F2 + Gemini-F3 fixes 2026-05-20): ProtectedSmart записи могут находиться в ЛЮБЫХ регионах (warfare-активных ИЛИ StoryRegion-locked) — different threat models:
  - **In warfare-active regions** (Кордон/Свалка/Бар): smart-level patch — sole protection (region не gated)
  - **In StoryRegion-locked regions** (darkvalley/yantar/radar/pripyat): smart-level patch = POST-UNLOCK NPC protection (region gate handles pre-unlock; smart gate handles post-unlock when region opens but NPC quest still pending)
DLTX merge precedence (per Gemini-F3 fix): smart-level (`_2_smart` filename) loads AFTER region-level (`_1_region`) — smart override wins for dual-covered smart_terrains. См. contracts/warfare_gate_smart.contract.md §1.5 precedence rule.
- V-PS5: `protection_milestone_info_portion` — info_portion квеста после прохождения которого NPC больше не нужно защищать (smart разблокируется для warfare).

---

## Реляционная карта

```text
   WarfareGate (logical concept)
       ├── scope = region ──► StoryRegion (4-5 entries)
       │       │                     │ milestone_info_portion
       │       │                     ▼
       │       │              F4 Info Portion Migration Table (dependency D-3)
       │       │
       └── scope = smart ──► ProtectedSmart (10-12 entries)
               │                     │ npc_id
               │                     ▼
               │              F4 Story ID Migration Table (dependency D-3)
               │
               └── f1_overlap ──► F1 NPC Invulnerable Patches (dependency D-2, CQ2=A)

   StoryRegion .dltx_file ──► mod_simulation_objects_props_<level>.ltx (FR-001)
   ProtectedSmart ─────────► mod_smart_terrain_<smart_id>.ltx (FR-003)

   Engine re-evaluation ◄── info_portion persistence (FR-020, CQ4=B)
```

---

## Persistence Schema

**N/A** — F5 НЕ использует pstor (per CQ4=B + FR-020). Все state через:

1. **info_portion'ы** (engine-managed, в save) — milestone info_portions persist через save/load автоматически. DLTX conditional re-evaluates при level load.
2. **DLTX conditional syntax** `sim_avail = {+<info>} true, false` — движок парсит при smart_terrain init. F5 не хранит runtime state.
3. **No Lua orchestrator state** — default план 0 Lua (FR-012: Lua fallback ТОЛЬКО если QS-1 выявит проблему).

**Loading**: при load save все info_portion'ы автоматически восстанавливаются engine'ом. DLTX conditionals re-evaluate при входе на локацию. F5 — **stateless**, не имеет post-load init code (по умолчанию).

**No save corruption risks** — F5 ничего не пишет в save format. Нет pstor, нет Lua state.

---

## Validation summary

Все требования из spec.md покрыты:

| Spec FR | Entity / Invariant |
|---------|---------------------|
| FR-001 (region-level DLTX) | StoryRegion + I-G2 (ALL smarts gated) |
| FR-002 (не трогать non-progression) | StoryRegion V-SR4 (escape/garbage/bar excluded) |
| FR-003 (smart-level DLTX) | ProtectedSmart |
| FR-004 (не трогать non-critical smarts) | ProtectedSmart V-PS4 (whitelist only) |
| FR-005 (F1 coexistence, CQ2=A) | ProtectedSmart `f1_overlap` + contracts/f1_f5_coexistence.contract.md |
| FR-010 (DLTX conditional unlock) | WarfareGate `conditional_state` + StoryRegion |
| FR-011 (declarative mapping) | StoryRegion `milestone_info_portion` per entry |
| FR-012 (Lua fallback conditional) | contracts/warfare_orchestrator_fallback.contract.md (conditional on QS-1) |
| FR-020 (save/load via engine) | Persistence Schema — info_portion persistence, 0 pstor |
| FR-090 (только Z_SoC) | Project Structure constraint, not data model |
| FR-091 (DEV_MODE gate) | contracts/warfare_orchestrator_fallback.contract.md (DEV_MODE gated logs) |
| FR-092 (regression F0-F4) | contracts/f1_f5_coexistence.contract.md §4 |
| FR-093 (DEV commands) | Not data model — implementation detail |
| FR-094 (FPS ≥30) | Not data model — runtime validation |
