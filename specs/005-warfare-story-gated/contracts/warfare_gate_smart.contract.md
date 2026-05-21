# Contract: Smart-level Warfare Gate (D-C слой)

**Feature**: F5 — 005-warfare-story-gated
**Scope**: Smart-level DLTX patches для индивидуальных story-NPC smart_terrains
**CQ1 ref**: D-C (Hybrid, smart layer)
**Related**: FR-003, FR-004, FR-005, CQ2=A

---

## §1. File structure / template

Каждый ProtectedSmart → DLTX-патч на конкретный smart_terrain. Патчи расположены в `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/simulation_objects_props/` (per Gemini-F2 CRIT fix — placed in baseline scope where sim_avail property is read via system_ini).

### Именование

```text
mod_simulation_objects_props_<level_name>_2_smart.ltx
```

Filename `_2_smart` suffix — alphabetically AFTER region-level patches (`_1_region`), ensuring DLTX load order precedence (Gemini-F3 / GLM-F1 fix).

### Template (per-smart patch)

```ini
; File: mod_simulation_objects_props_garbage_2_smart.ltx
; Feature: F5 — Smart-level story NPC protection
; Scope: smart-level (individual NPC protection)
; NPC: gar_hellcar (Бес)
; Level: garbage (warfare-active region)
; Milestone: bes_quest_done (after Bes quest completed)
; FR-003, FR-005, CQ1=D-C

![gar_smart_terrain_3_7]
sim_avail = {+bes_quest_done} true, false
```

### Template (grouped per level, alternative)

```ini
; File: mod_simulation_objects_props_escape_story_npcs.ltx
; Feature: F5 — Smart-level story NPC protection for escape (Кордон)
; NPCs: Лис, Фанат, Шустрый, Толик
; FR-003, CQ1=D-C

![esc_smart_terrain_lis]
sim_avail = {+lis_quest_done} true, false

![esc_smart_terrain_fanat]
sim_avail = {+fanat_quest_done} true, false

![esc_smart_terrain_shustriy]
sim_avail = {+shustriy_quest_done} true, false

![esc_smart_terrain_tolik]
sim_avail = {+tolik_quest_done} true, false
```

### Ключевые правила синтаксиса

1. **Per-NPC milestone**: каждый smart имеет свой `protection_milestone_info_portion` — в отличие от region-level (один milestone на весь регион).
2. **Default `false`**: `sim_avail = {+<info>} true, false` → smart заблокирован до прохождения NPC-квеста.
3. **Whitelist-only**: только story-critical NPC smart_terrains патчатся (FR-004).

### §1.5 DLTX precedence rule (Gemini-F3 / GLM-F1 fix)

Smart-level patches MUST use filename prefix `_2_smart` to load AFTER region-level patches (prefix `_1_region`).
Alphabetical filename ordering in DLTX = load order = smart-level override wins for dual-covered smart_terrains.

Example dual-coverage resolution:
- Region patch `mod_simulation_objects_props_yantar_1_region.ltx`: `![all_yantar_smarts]` sim_avail = {+yan_x16_done} true, false
- Smart patch `mod_simulation_objects_props_yantar_2_smart.ltx`: `![<sakharov_smart>]` sim_avail = {+sakharov_quest_done} true, false
- Result: sakharov_smart uses sakharov_quest_done conditional (smart_2 loaded last); other yantar smarts use yan_x16_done conditional (only region_1 applies).

---

## §2. Invariants

| ID | Invariant | Rationale |
|----|-----------|-----------|
| INV-S1 | Per-smart conditional — **не** region-wide lock | Smart-level granularity: другие smarts на той же локации не затронуты (I-G3) |
| INV-S2 | `f1_overlap = true` записи НЕ модифицируют F1 DLTX-патчи | CQ2=A defense-in-depth: F1 (`invulnerable=true`) и F5 (`sim_avail=false`) — independent layers |
| INV-S3 | F5 smart-patch добавляется как **новая** DLTX секция или override `sim_avail` only | Не трогает `invulnerable`, `spawn_story`,或其他 properties |
| INV-S4 | Smart-patches существуют **только** в warfare-active регионах (escape/garbage/bar/яntar) | Non-protection в StoryRegion-locked регионах избыточен — region-level уже блокирует |
| INV-S5 | После `protection_milestone_info_portion` — smart разблокируется для warfare | NPC квест пройден → больше не нужен protection → warfare может spawn squads рядом |

---

## §3. Cross-references

| Ref | Direction | Description |
|-----|-----------|-------------|
| FR-003 | spec → this | Smart-level DLTX patches for story-critical NPC smarts |
| FR-004 | spec → this | Only story-critical smarts patched, not random camps |
| FR-005 | spec → this | F1/F5 coexistence — F1 untouched (see f1_f5_coexistence.contract.md) |
| I-G3 | data-model → this | Smart gate doesn't affect other smarts |
| ProtectedSmart | data-model → this | Entity definition with attributes |
| F4 story_ids | dependency D-3 | NPC story_id mapping |
| F1 invulnerable | dependency D-2 | Overlap NPCs have both F1 + F5 patches (CQ2=A) |

---

## §4. Quick-scan dependencies

| QS ID | Question | Impact on this contract |
|-------|----------|------------------------|
| QS-3 | What are the exact smart_terrain IDs where story NPCs spawn? | Directly fills `smart_id` in templates. Need enumeration from Anthology configs. |
| QS-3b | What are the exact info_portion names for NPC quest completion milestones? | Fills `protection_milestone_info_portion`. From F4 storyline + Anthology task configs. |
| QS-3c | Are smart_terrain IDs stable across Anthology versions? | If IDs change → patch targets change. Verify stability. |

---

## Preliminary entry list (~10-12 entries)

| smart_id (placeholder) | level | NPC | f1_overlap |
|------------------------|-------|-----|------------|
| `esc_smart_terrain_*` | escape | Сидорович | no |
| `gar_smart_terrain_3_7` | garbage | Бес | no |
| `gar_smart_terrain_*` | garbage | Барин | no |
| `esc_smart_terrain_*` | escape | Лис | **yes** |
| `esc_smart_terrain_*` | escape | Фанат | **yes** |
| `esc_smart_terrain_*` | escape | Шустрый | **yes** |
| `esc_smart_terrain_*` | escape | Толик | **yes** |
| `yan_smart_terrain_*` | yantar | Сахаров | no |
| `yan_smart_terrain_*` | yantar | Доктор | no |
| `rad_smart_terrain_*` | radar | Стрелок | no |
| `val_smart_terrain_*` | darkvalley | NPC ТД | no |
| `pri_smart_terrain_*` | pripyat | NPC Припяти | no |

> Точные smart_terrain IDs — TBD plan-phase quick-scan QS-3.
