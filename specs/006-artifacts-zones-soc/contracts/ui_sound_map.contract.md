# Contract: UI Sound Map (Звуки интерфейса)

**Feature**: F6 — 006-artifacts-zones-soc
**Scope**: UI action → SoC sound file mapping через DLTX overrides
**User Story**: US-5 — SoC UI Sound Effects
**Related**: FR-013, FR-014, FR-017

---

## §1. Purpose / Назначение

Заменить Anomaly UI sound effects на SoC-аутентичные: клики кнопок, PDA beep, inventory open/close, quest notification. SoC sounds = .ogg формат, совместимый с Anomaly (no conversion). Оригинальные Anomaly звуки сохранены для rollback.

---

## §2. DLTX template

### Файл

```text
mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/mod_system_sound_themes_soc.ltx
```

### LTX sections

```ini
; File: mod_system_sound_themes_soc.ltx
; Feature: F6 — SoC UI sound overrides
; Scope: US-5, FR-013, FR-014

![snd_button_click]
type = effect
path = interface\btn_click

![snd_pda_open]
type = effect
path = interface\pda_beep

![snd_pda_close]
type = effect
path = interface\pda_beep

![snd_inventory_open]
type = effect
path = interface\inv_open

![snd_inventory_close]
type = effect
path = interface\inv_close

![snd_quest_new]
type = effect
path = interface\quest_new

![snd_quest_complete]
type = effect
path = interface\quest_done

![snd_map_ping]
type = effect
path = interface\map_ping
```

> Точные section names — TBD plan-phase. Выше — логическая структура. Точные пути к .ogg файлам — placeholder.

---

## §3. Sound mapping table

| action_id | SoC sound file | Anomaly original | Description |
|-----------|---------------|-----------------|-------------|
| `button_click` | `interface\btn_click` * | `interface\anm_btn_click` * | UI button click |
| `pda_open` | `interface\pda_beep` * | `interface\anm_pda_open` * | PDA open |
| `pda_close` | `interface\pda_beep` * | `interface\anm_pda_close` * | PDA close |
| `inventory_open` | `interface\inv_open` * | `interface\anm_inv_open` * | Inventory open |
| `inventory_close` | `interface\inv_close` * | `interface\anm_inv_close` * | Inventory close |
| `quest_notification` | `interface\quest_new` * | `interface\anm_quest_new` * | New quest |
| `quest_complete` | `interface\quest_done` * | `interface\anm_quest_done` * | Quest completed |
| `map_ping` | `interface\map_ping` * | `interface\anm_map_ping` * | Map ping |

> \* Placeholder paths. Exact paths — TBD plan-phase asset-scan.

---

## §4. Invariants

| ID | Invariant | Rationale |
|----|-----------|-----------|
| INV-S1 | Все SoC sound files = .ogg формат | SoC и Anomaly используют .ogg — no conversion needed (assumption) |
| INV-S2 | Оригинальные Anomaly sound files НЕ удаляются — сохранены для rollback | Rollback capability: restore Anomaly sounds by removing DLTX patch |
| INV-S3 | Missing SoC sound file → fallback на Anomaly original + DEV_MODE warning | EC-2: graceful degradation, FR-017 |

---

## §5. Cross-references

| Ref | Direction | Description |
|-----|-----------|-------------|
| FR-013 | spec → this | SoC UI sound effects |
| FR-014 | spec → this | No visible Anomaly branding (cross-cutting) |
| FR-017 | spec → this | DEV_F6_VERBOSE debug logging |
| I-US1..I-US4 | data-model → this | UISoundMap entity invariants |
| UISoundMap | data-model → this | Entity definition |
| valera_config.script | dependency F0 | DEV_F6_VERBOSE flag |

---

## §6. Quick-scan dependencies

| QS ID | Question | Impact on this contract |
|-------|----------|------------------------|
| QS-6 | Do SoC UI sound .ogg files exist in Anthology baseline? If NO → need porting from SoC installation. Directly fills sound mapping table paths. Placeholder paths used until resolved. |
