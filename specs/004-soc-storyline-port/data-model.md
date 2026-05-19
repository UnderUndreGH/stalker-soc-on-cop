# Data Model: F4 — Адаптация сюжета Shadow of Chernobyl

**Feature**: 004-soc-storyline-port
**Phase**: 1 (Design & Contracts)

---

## Цель

Зафиксировать сущности feature-level, атрибуты, отношения, state transitions, инварианты. F4 — **не создаёт собственного pstor** (в отличие от F2): все state через engine-managed info_portions и story_ids. Это логическая модель — engine-mapping (Lua tables, LTX-формат, DLTX) детализирован в [contracts/](./contracts/).

---

## Entities

### Critical Path Quest Chain

Упорядоченная последовательность сюжетных квестов от Кордона до ЧАЭС (US-1). Граф направленный, acyclic. Завершение одного квеста разблокирует следующий через info_portion триггер.

**Identity**: implicit — quest chain не имеет engine-level ID, существует как graph of `Quest` nodes.

**Attributes** (per Quest node):

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `quest_id` | string | `task_manager` registration | Engine-level task ID (например, `esc_kill_bandits_quest`) |
| `preconditions` | list of strings | Anthology config | info_portion'ы которые MUST быть active для quest availability |
| `output_info` | list of strings | Anthology config | info_portion'ы выдаваемые при completion |
| `assigned_npc_id` | string | character_desc | Story-id выдающего NPC (e.g., `esc_sidorovich`) |
| `level_name` | string | Anthology config | Локация на которой quest активен |
| `predecessor_quests` | list of quest_ids | derived from preconditions | Какие квесты должны быть completed до этого |
| `successor_quests` | list of quest_ids | derived from output_info | Что разблокируется после |
| `is_critical_path` | bool | derived | true если quest на main story-line (Сидорович → ЧАЭС), false для side-quests |

**State Machine** (per Quest):

```text
   precondition info_portions satisfied
          │
          ▼
   ┌──────────────┐
   │  available   │ (quest visible in PDA when player meets NPC)
   └──────────────┘
          │
          │ player accepts quest
          ▼
   ┌──────────────┐
   │   active     │ (quest in PDA, progression tracked)
   └──────────────┘
          │
          │ player completes objective
          ▼
   ┌──────────────────┐
   │   completed      │ (output_info portions given, quest archived in PDA)
   └──────────────────┘
          │
          │ output_info unlocks successor quests
          ▼
       (next Quest available)
```

**Invariants**:

- I-Q1: Critical path quests — единственный путь к ending'у. Если игрок пропускает critical path quest (cheating), final точка на ЧАЭС не доступна.
- I-Q2: Каждый critical path Quest имеет ≥1 successor (кроме финальных quests, ведущих к endings).
- I-Q3: Кольцевые зависимости (Quest A precondition includes Quest B's output_info AND vice versa) — engine MUST не допускать; soft-lock prevention.

---

### Info Portion Migration Table

Соответствие ТЧ-info_portion имён к Anthology/Anomaly эквивалентам. Реализуется как Lua table `CRITICAL_PATH_INFO` в `valera_endings.script` (см. research R-2).

**Identity**: implicit — единственный экземпляр (module-level constant).

**Attributes** (per entry):

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `tch_name` | string | оригинальный ТЧ-канон | Имя info_portion как в ТЧ-моде (например, `bar_pripyat_pda_received`) |
| `anthology_name` | string | Anthology порт | Соответствующее имя в Anthology (после quick-scan QS-2) |
| `description` | string | manual | Что значит этот info_portion |
| `trigger_npc_or_script` | string | inferred | Кто/что выдаёт portion (NPC dialog action, script trigger) |
| `is_critical_path` | bool | manual | Часть critical path или side-quest |

**Validation rules**:

- V-IM1: `tch_name` уникален в таблице (нет дубликатов).
- V-IM2: `anthology_name` либо string, либо `nil` (если portion не существует в Anthology — defer to F4 implementation).
- V-IM3: Все critical path portions (is_critical_path=true) MUST иметь известный `anthology_name` (через quick-scan QS-2).

---

### Story ID Migration Table

Маппинг ТЧ-story_id в Anomaly reserved range `200000..299999`. Реализуется как LTX-файл `soc_compat_story_ids.ltx` (см. research R-3).

**Identity**: implicit — единственный экземпляр (engine-loaded ini).

**Attributes** (per entry):

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `readable_name` | string | manual | Lua-friendly имя (e.g., `soc_strelok`) |
| `anomaly_id` | number | manual | Numeric ID в reserved range |
| `tch_origin` | string | manual | ТЧ NPC/item name (e.g., "Strelok" из ТЧ) |
| `anthology_presence` | bool | quick-scan | Существует ли entity в Anthology baseline (если да — remap не нужен) |
| `notes` | string | manual | Комментарии о migration semantics |

**Validation rules**:

- V-SI1: `anomaly_id` ∈ `[200000, 299999]` (reserved range, FR-081).
- V-SI2: `anomaly_id` уникален во всей таблице (нет дубликатов).
- V-SI3: `readable_name` уникален.
- V-SI4: F1/F2/F3a story_ids (Шустрый/Толик/Фанат/Лис) — string-based, **НЕ** в этом диапазоне, не пересекаются (FR-083).

**Collision detection**: через `dump_story_ids` DEV-команду (см. contracts/dev_commands.contract.md).

---

### Compat Shim Function

Одна Lua-функция в `soc_compat.script`, реализующая legacy ТЧ-сигнатуру через forward-resolve или stub. Реализуется как entry в registry-table `SHIMS` (см. research R-1).

**Identity**: `name` — глобальное имя функции (legacy ТЧ-сигнатура).

**Attributes** (per SHIM entry):

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `name` | string | const | ТЧ-функция (e.g., `give_info`) |
| `forward` | function | manual | Lua closure которая реализует функцию |
| `source` | string | manual | Описание (`"ТЧ → Anomaly (db.actor:give_info_portion)"`) |
| `strategy` | enum | derived | `"forward"` (есть Anomaly эквивалент) / `"stub"` (no-op + warn) |
| `status` | enum | implementation | `"implemented"` / `"pending quick-scan"` (если QS-1 ещё не done) |

**State** — pure stateless. Each shim is a function, не имеет per-call state.

**Validation rules**:

- V-SF1: `name` — valid Lua identifier (нет spaces, специальных символов).
- V-SF2: `forward` всегда вызывается через `pcall` (FR-013 — silent fallback).
- V-SF3: Если `strategy = "stub"` — `forward` логирует warning + return early.

---

### Ending Variant

Один из 7 канонических ТЧ-эндингов. Реализуется как entry в `ENDINGS` table в `valera_endings.script` (см. research R-5).

**Identity**: `name` — Lua key в table (e.g., `wishmaster_default`).

**Attributes** (per ENDING entry):

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `name` | string | const (key) | Внутреннее имя (e.g., `wishmaster_default`) |
| `display_name` | string | manual | Локализованное имя для UI (e.g., "default Wishmaster (ложное желание)") |
| `trigger_info` | string | manual | info_portion который активирует ending выбор |
| `completion_info` | string | manual | info_portion который выдаётся при play_ending() |
| `video` | string | optional | Имя video asset (`ending_wishmaster.ogm`) или nil |
| `fallback_text` | string | manual | Текстовый fallback если video не доступен |
| `is_default_unlocked` | bool | manual | Доступен ли ending без специальных prerequisites (true для default Wishmaster) |

**State Machine** (per Ending lifecycle):

```text
   actor reaches final point on CNPP/Sarcophagus
          │
          ▼
   trigger_info available for choice
          │
          │ player triggers ending (dialog choice OR force_ending DEV-cmd)
          ▼
   ┌──────────────────────────────────┐
   │  play_ending(name) called        │
   └──────────────────────────────────┘
          │
          │ check db.actor:has_info(trigger_info)
          │
          ▼
   [if not active] → no-op + DEV log warn
   [if active]    → continue
          │
          ▼
   ┌──────────────────────────────────┐
   │  db.actor:give_info_portion      │
   │  (completion_info)               │
   └──────────────────────────────────┘
          │
          ▼
   video playback OR fallback_text shown
          │
          ▼
   ┌──────────────────────────────────┐
   │  db.actor:kill(db.actor)         │
   │  (force game-over → main menu)   │
   └──────────────────────────────────┘
```

**Invariants**:

- I-E1: `trigger_info` для каждого ending уникален (no сразу несколько endings).
- I-E2: `completion_info` уникален per ending — позволяет detect какой ending был splayed в previous run.
- I-E3: Default Wishmaster `is_default_unlocked = true` — доступен без специальных pre-requisites.
- I-E4: True Strelok `is_default_unlocked = false` — требует прохождения hidden conditions (e.g., не выбрать Wishmaster).
- I-E5: Все 7 endings достижимы через `force_ending <name>` DEV-команду (Q3=B requirement, SC-042).

---

### Location Manifest

16-location table со статусом (present / merged / missing) в Anthology порте. Реализуется как docs/static markup в `contracts/location_manifest.contract.md` (см.) + опционально как Lua table для DEV-команд.

**Identity**: `level_name` — engine-level имя локации (e.g., `escape`, `garbage`).

**Attributes** (per location):

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `level_name` | string | engine | Engine name (e.g., `escape`) |
| `tch_name_rus` | string | manual | Каноническое русское имя (e.g., "Кордон") |
| `anthology_status` | enum | quick-scan QS-4 | `"present"` / `"merged_with_X"` / `"missing"` |
| `level_changers_in` | list | quick-scan | Локации откуда можно сюда попасть |
| `level_changers_out` | list | quick-scan | Локации куда можно отсюда уйти |
| `is_critical_path` | bool | manual | Локация на главном пути сюжета (true: Кордон, Свалка, Агропром, Бар, Янтарь, Радар, X10, ЧАЭС) |
| `key_npcs` | list | manual | Story-id NPC'ы которые тут спавнятся (например, `esc_sidorovich` для escape) |

**16 locations** (per spec FR-020):

```text
1.  escape (Кордон)                       — critical path, Сидорович
2.  garbage (Свалка)                      — critical path, Барин
3.  agroprom (Агропром)                   — critical path
4.  agroprom_underground (Подземелья Агропрома) — может быть merged_with agroprom (TBD QS-4)
5.  darkvalley (Тёмная Долина)            — critical path
6.  x18 (X18 Лаборатория)                 — critical path
7.  bar (Бар "100 рентген")               — critical path
8.  military (Дикая Территория)           — может быть merged_with bar или yantar (TBD QS-4)
9.  yantar (Янтарь)                       — critical path, Сахаров, Доктор
10. x16 (X16 Лаборатория)                 — critical path
11. radar (Радар)                         — critical path
12. x10 (X10 Лаборатория)                 — critical path, Стрелок
13. pripyat (Припять)                     — может быть merged_with cnpp (TBD QS-4)
14. cnpp (ЧАЭС)                           — critical path, финальная точка
15. military_2 (Армсклады)                — side-location
16. sarcophagus (Саркофаг)                — финальная катсцена, ending dispatcher
```

**Validation rules**:

- V-LM1: Минимум 11 critical_path локаций должны быть `anthology_status = "present"` для US-1 SC-001.
- V-LM2: Не-critical локации (Подземелья, Дикая Территория, Армсклады) могут быть merged → SC-020 partial pass (14/16).
- V-LM3: Каждая локация имеет ≥1 level_changer (in или out), кроме финальных (sarcophagus has only "in").

---

## Реляционная карта

```text
   Critical Path Quest Chain
       │ uses
       ▼
   Info Portion Migration Table ◄─── Compat Shim Function (give_info shim references portions)
       │ triggers
       ▼
   Ending Variant
       │ requires
       ▼
   Story ID Migration Table (Сидорович, Стрелок, etc. need story_ids)

   Location Manifest ──── owns ────► Critical Path Quest Chain (quests are level-scoped)
                                     Story ID Migration Table (NPCs spawn on levels)
```

---

## Persistence Schema

**N/A** — F4 НЕ использует pstor (отличие от F2). Все state — через:

1. **info_portion'ы** (engine-managed, в save) — для quest progression, endings, NPC protection.
2. **`xr_logic.story_obj_by_id` lookup** (engine-managed) — для NPC location persistence.
3. **`alife()` API** (engine-managed) — для quest items spawn/cleanup.

**Loading**: при load save все info_portion'ы и story_ids автоматически восстанавливаются engine'ом. F4 Lua modules — **stateless**, не имеют post-load init code.

**No save corruption risks** — F4 ничего не пишет в save format.

---

## Validation summary

Все требования из spec.md покрыты:

| Spec FR | Entity / Invariant |
|---------|---------------------|
| FR-001 (passable plot) | Critical Path Quest Chain + I-Q1 |
| FR-002 (starting inventory) | предусмотрено Anthology native quest setup, не data model |
| FR-003 (all required portions) | Info Portion Migration Table |
| FR-004 (≥2 endings at end) | Ending Variant + I-E1 |
| FR-005 (death flow) | engine-managed, не data model |
| FR-010..014 (soc_compat) | Compat Shim Function + V-SF1..V-SF3 |
| FR-020..023 (16 locations) | Location Manifest + V-LM1..V-LM3 |
| FR-030..035 (key NPCs) | Story ID Migration Table + V-SI1..V-SI4 + F1 extension (DLTX, contracts/) |
| FR-040 (Q1=A: Anomaly/Anthology maps) | Location Manifest (anthology baseline) |
| FR-050 (Q2=A: расширенная Кордон) | Location Manifest (escape with extended geometry) |
| FR-060..062 (default + Monolith + 5 more) | Ending Variant × 7 |
| FR-070 (Q3=B: все 7 endings) | Ending Variant × 7 + I-E5 (force_ending) |
| FR-080..083 (story_ids) | Story ID Migration Table + V-SI1..V-SI4 |
| FR-090 (только Z_SoC) | Project Structure (plan.md) |
| FR-091 (DEV_MODE gate) | contracts/soc_compat.contract.md + contracts/dev_commands.contract.md |
| FR-092 (cross-section regression) | research R-9 |
| FR-093 (DEV commands) | contracts/dev_commands.contract.md |
| FR-094 (FPS ≥30) | research R-10 |
