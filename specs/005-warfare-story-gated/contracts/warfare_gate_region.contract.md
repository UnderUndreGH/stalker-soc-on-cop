# Contract: Region-level Warfare Gate (D-B слой)

**Feature**: F5 — 005-warfare-story-gated
**Scope**: Region-level DLTX patches для storyline-progression локаций
**CQ1 ref**: D-B (Hybrid, region layer)
**Related**: FR-001, FR-010, FR-011, FR-002

---

## §1. File structure / template

Каждый StoryRegion → один DLTX-файл, расположенный в `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/simulation_objects_props/`.

### Именование

```text
mod_simulation_objects_props_<level_name>_1_region.ltx
```

Filename `_1_region` suffix — alphabetically BEFORE smart-level patches (`_2_smart`), ensuring region loads first and smart override wins for dual-covered smart_terrains (Gemini-F3 / GLM-F1 precedence fix).

Где `<level_name>` — engine имя локации (e.g., `darkvalley`, `yantar`, `radar`, `pripyat`).

### Template

```ini
; File: mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/simulation_objects_props/mod_simulation_objects_props_darkvalley_1_region.ltx
; Feature: F5 — Warfare story-gated unlock
; Scope: region-level (ALL smart_terrains on darkvalley)
; Milestone: dar_x18_done (X-18 cleared)
; FR-001, FR-010, CQ1=D-B

![smart_terrain_name_1]
sim_avail = {+dar_x18_done} true, false

![smart_terrain_name_2]
sim_avail = {+dar_x18_done} true, false

; ... repeat for every smart_terrain on darkvalley level
; Smart list compiled in plan-phase from simulation_objects_props_darkvalley.ltx
```

### Ключевые правила синтаксиса

1. **DLTX override syntax**: `![<section>]` — переопределяет существующую секцию из базового конфига.
2. **Conditional sim_avail**: `{+dar_x18_done} true, false` — если info_portion `dar_x18_done` active → `true` (warfare active), иначе → `false` (locked).
3. **Одинаковый milestone для всего региона**: все smarts в одном файле используют один и тот же `{+<milestone>}` conditional (I-G2).

### §1.5 Coexistence with smart-level patches (per Gemini-F3 / GLM-F1 HIGH fix)

When both region-level AND smart-level patches target the same smart_terrain (e.g., yantar Сахаров — region patch gates ALL yantar smarts by `yan_x16_done`, smart patch protects sakharov_smart by `sakharov_quest_done`):

**Precedence rule**: smart-level wins for the specific smart_terrain via DLTX alphabetical load order.
- Region patches: filename `mod_simulation_objects_props_<level>_1_region.ltx` (loads first)
- Smart patches: filename `mod_simulation_objects_props_<level>_2_smart.ltx` (loads after `_1_region`)

DLTX last-loaded-wins → smart_2 override replaces region_1 override for the specific smart section.

**Effective semantics** for dual-covered smart_terrains:
- sakharov_smart: governed by sakharov_quest_done (smart-level override applies)
- Other yantar smarts (not sakharov): governed by yan_x16_done (only region-level applies)

Cross-reference: contracts/warfare_gate_smart.contract.md §1.5 (same rule, smart-side).

---

## §2. Invariants

| ID | Invariant | Rationale |
|----|-----------|-----------|
| INV-R1 | **ALL** smart_terrains на целевой локации перечислены в файле | Partial region lock создаёт inconsistent warfare behavior (I-G2) |
| INV-R2 | Один `milestone_info_portion` на файл (регион) | Читаемость, no OR-комбинации (I-G1) |
| INV-R3 | `sim_avail` — единственное переопределяемое свойство | F5 не трогает capacity, spawn_story, squad compositions — только sim_avail |
| INV-R4 | Нет partial-region patches | Если регион gated — все smarts gated. Если unlocked — все unlocked (I-G2) |
| INV-R5 | Не существует region-level patch для `escape` | CQ3=A: Кордон warfare-active с начала (I-G4) |
| INV-R6 | Не существует region-level patch для `garbage`, `bar` | FR-002: non-progression regions untouched |

---

## §3. Cross-references

| Ref | Direction | Description |
|-----|-----------|-------------|
| FR-001 | spec → this | Region-level DLTX patches for story-progression regions |
| FR-010 | spec → this | DLTX conditional unlock mechanism (CQ4=B lazy) |
| FR-011 | spec → this | Declarative info_portion → region mapping in DLTX |
| FR-002 | spec → this | Non-progression regions (escape/garbage/bar) NOT patched |
| I-G1 | data-model → this | One milestone per gate |
| I-G2 | data-model → this | ALL smarts gated in region |
| StoryRegion | data-model → this | Entity definition with attributes |
| F4 info_portions | dependency D-3 | Milestone info_portion names come from F4 storyline |

---

## §4. Quick-scan dependencies

| QS ID | Question | Impact on this contract |
|-------|----------|------------------------|
| QS-1 | Does engine auto-refresh `sim_avail` on level load after info_portion fires? | If NO → region-level DLTX alone insufficient, need Lua orchestrator (see warfare_orchestrator_fallback.contract.md) |
| QS-2 | What are the exact info_portion names for story milestones (X-18, X-16, X-10, etc.)? | Directly fills `milestone_info_portion` field in template. Placeholder names used until QS-2 resolved. |

---

## Preliminary file list (~4-5 files)

| File | Level | Milestone (placeholder) |
|------|-------|------------------------|
| `mod_simulation_objects_props_l04_darkvalley_1_region.ltx` | Тёмная Долина | `x18_completed` |
| `mod_simulation_objects_props_l08_yantar_1_region.ltx` | Янтарь | `yan_sakharov_quest_given` |
| `mod_simulation_objects_props_az_radar_1_region.ltx` | Радар | `radar_brain_burner_killed` |
| `mod_simulation_objects_props_l11_pripyat_1_region.ltx` | Припять | `pri_arrived` |
| `mod_simulation_objects_props_l12u_sarcofag_1_region.ltx` | X-19 / Саркофаг | `sarc_entered` (optional) |

> Точные имена файлов и количество smarts — TBD plan-phase.
