# Contract: SoC Loading Screen → Level Mapping (Загрузочные экраны)

**Feature**: F6 — 006-artifacts-zones-soc
**Scope**: DLTX-патчи для loading screen → level texture mapping
**User Story**: US-2 — SoC Loading Screens
**Related**: FR-005, FR-006, FR-015

---

## §1. Purpose / Назначение

Заменить Anomaly/Anthology loading screens на SoC-аутентичные для 18 канонических SoC-локаций. Non-SoC локации (Zaton, Jupiter, CoP Pripyat) сохраняют Anomaly defaults (FR-015). No Anomaly tips/branding (FR-006).

---

## §2. DLTX template

### Файл

```text
mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/mod_system_loading_screens_soc.ltx
```

### LTX sections

```ini
; File: mod_system_loading_screens_soc.ltx
; Feature: F6 — SoC loading screen artwork
; Scope: US-2, FR-005, FR-006, FR-015
; 18 canonical SoC locations → SoC loading textures

![loading_screen_escape]
level_name = escape
loading_texture = ui\ui_load_escape

![loading_screen_garbage]
level_name = garbage
loading_texture = ui\ui_load_garbage

![loading_screen_darkvalley]
level_name = darkvalley
loading_texture = ui\ui_load_darkvalley

![loading_screen_agroprom]
level_name = agroprom
loading_texture = ui\ui_load_agroprom

![loading_screen_agroprom_underground]
level_name = agroprom_underground
loading_texture = ui\ui_load_agroprom_ug

![loading_screen_yantar]
level_name = yantar
loading_texture = ui\ui_load_yantar

![loading_screen_l04_labx18]
level_name = l04_labx18
loading_texture = ui\ui_load_labx18

![loading_screen_l06_labx16]
level_name = l06_labx16
loading_texture = ui\ui_load_labx16

![loading_screen_military]
level_name = military
loading_texture = ui\ui_load_military

![loading_screen_dead_city]
level_name = dead_city
loading_texture = ui\ui_load_deadcity

![loading_screen_rostok]
level_name = rostok
loading_texture = ui\ui_load_rostok

![loading_screen_limansk]
level_name = limansk
loading_texture = ui\ui_load_limansk

![loading_screen_red_forest]
level_name = red_forest
loading_texture = ui\ui_load_redforest

![loading_screen_pripyat]
level_name = pripyat
loading_texture = ui\ui_load_pripyat

![loading_screen_stancia_1]
level_name = stancia_1
loading_texture = ui\ui_load_stancia1

![loading_screen_stancia_2]
level_name = stancia_2
loading_texture = ui\ui_load_stancia2

![loading_screen_generators]
level_name = generators
loading_texture = ui\ui_load_generators

![loading_screen_sarcophagus]
level_name = sarcophagus
loading_texture = ui\ui_load_sarcophagus

; NO entries for zaton, jupiter, pripyat (CoP) — keep Anomaly defaults (FR-015)
```

> Точные section names и field names — TBD plan-phase. Выше — логическая структура по DLTX `![section]` override pattern. Точные пути к текстурам — placeholder по SoC naming convention; verified QS-2.

---

## §3. Invariants

| ID | Invariant | Rationale |
|----|-----------|-----------|
| INV-L1 | Ровно 18 entries — по одной на каждую каноническую SoC-локацию | I-LS1: SoCLoadingScreen entity покрывает все SoC levels |
| INV-L2 | Loading tips НЕ содержат Anomaly-specific контент (no Anomaly branding, no non-SoC tips) | FR-006: no Anomaly tips/branding |
| INV-L3 | Non-SoC локации (Zaton, Jupiter, CoP Pripyat) НЕ имеют entries → Anomaly defaults preserved | FR-015: non-SoC locations keep Anomaly defaults |
| INV-L4 | `loading_texture` path → файл существует в textures tree. Missing → fallback Anomaly default + DEV_MODE warning | EC-2: graceful degradation |

---

## §4. Cross-references

| Ref | Direction | Description |
|-----|-----------|-------------|
| FR-005 | spec → this | SoC loading screen artwork per location |
| FR-006 | spec → this | No Anomaly tips/branding |
| FR-015 | spec → this | Non-SoC locations keep Anomaly defaults |
| I-LS1 | data-model → this | 18 unique level_name entries |
| I-LS2 | data-model → this | loading_texture exists |
| I-LS3 | data-model → this | No Anomaly-specific tips |
| I-LS4 | data-model → this | Non-SoC untouched |
| SoCLoadingScreen | data-model → this | Entity definition |

---

## §5. Quick-scan dependencies

| QS ID | Question | Impact on this contract |
|-------|----------|------------------------|
| QS-2 | Do SoC loading screen textures (`ui_load_*`) exist in Anthology baseline? If NO → need porting from SoC installation. Directly fills `loading_texture` paths. Placeholder names used until resolved. |
