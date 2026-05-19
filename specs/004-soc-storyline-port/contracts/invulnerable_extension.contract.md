# Contract: Invulnerable Extension (DLTX-patches для 5 F4 NPC)

**Feature**: F4 (US-4)
**Files** (NEW):

- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_sidorovich.ltx`
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/garbage/mod_gar_barin.ltx`
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/yantar/mod_yan_sakharov.ltx`
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/yantar/mod_yan_doctor.ltx`
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/x10/mod_x10_strelok.ltx`

Расширение F1 invulnerable infrastructure на 5 ключевых F4 NPC.

---

## §1. Pattern (наследуется от F1)

F1 invulnerable pattern: `invulnerable = {+<quest_done_info>} false, true` — OR-семантика:

- если info_portion `<quest_done_info>` активен → `invulnerable = false` (mortal)
- иначе → `invulnerable = true` (immortal)

```ini
; F1 example (Шустрый):
![logic@esc_shustryi]
invulnerable = {+esc_shustryi_quest_unique_completed} false, true
```

F4 mirrors этот pattern для каждого из 5 NPC.

---

## §2. DLTX-patch templates

### 2.1 Сидорович (Кордон)

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_sidorovich.ltx
; F4 invulnerable extension (US-4 FR-035, EC-1)

![logic@esc_sidorovich]
; Invulnerable до выдачи info_portion первого стартового квеста
; (имя portion verify через QS-2 — здесь default guess)
invulnerable = {+esc_kill_bandits_quest_kill} false, true
```

**Rationale**: `esc_kill_bandits_quest_kill` — info_portion, который F1/F2 уже используют. Сидорович становится mortal после очистки АТП.

**Alt name** (если QS-2 покажет другое): `esc_sidorovich_quest_done` — для cleaner semantic.

### 2.2 Барин (Свалка)

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/garbage/mod_gar_barin.ltx
; F4 invulnerable extension

![logic@gar_barin]
invulnerable = {+gar_barin_quest_done} false, true
```

**Rationale**: Барин — quest-issuer для Свалки, mortal после выдачи всех заданий.

### 2.3 Сахаров (Янтарь)

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/yantar/mod_yan_sakharov.ltx
; F4 invulnerable extension

![logic@yan_sakharov]
invulnerable = {+radar_brain_burner_killed} false, true
```

**Rationale**: Сахаров живёт до конца квеста "Деактивировать Выжигатель Мозгов" (на Радаре, info `radar_brain_burner_killed`).

### 2.4 Доктор (Янтарь)

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/yantar/mod_yan_doctor.ltx
; F4 invulnerable extension

![logic@yan_doctor]
invulnerable = {+yan_doctor_quest_done} false, true
```

**Rationale**: Доктор — second тourer на Янтаре, side-quest issuer.

**Quick-scan QS-6 verify**: Доктор может отсутствовать в Anthology порте (был в ТЧ, но Anthology мог его убрать). Если QS-6 не находит — этот файл удаляется (FR-022).

### 2.5 Стрелок (X10)

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/x10/mod_x10_strelok.ltx
; F4 invulnerable extension (EC-7)

![logic@x10_strelok]
invulnerable = {+x10_strelok_cutscene_triggered} false, true
```

**Rationale**: Стрелок MUST быть жив до сюжетной катсцены на X10. После катсцены — может умереть (или сюжетно умирает по cutscene logic).

---

## §3. DLTX-patch ordering

X-Ray engine применяет mod_*.ltx patches в alphabetical order по filename. Загрузка:

```text
[ANT] base file: esc_sidorovich.ltx
↓
Anthology mods: mod_esc_sidorovich_<other_mod>.ltx (если другие моды patch'ат)
↓
Наш мод (Z_ prefix последний): mod_esc_sidorovich.ltx
```

**Префикс `Z_SoC_1.2_Dev`** обеспечивает, что наш DLTX-patch применяется **последним** — overriding всех previous patches.

**No conflict with F1**: F1 трогает только `mod_esc_lager_shustryi.ltx` (для Шустрого, Толика, Фаната, Лиса). F4 NPC — другие файлы.

---

## §4. Info portion guard list

| F4 NPC | Guard info_portion | Источник имени |
|--------|--------------------|-----------------|
| Сидорович | `esc_kill_bandits_quest_kill` | F1 reuse (already in info_*.xml) |
| Барин | `gar_barin_quest_done` | F4 add (через QS-2 verify) |
| Сахаров | `radar_brain_burner_killed` | Anthology canonical |
| Доктор | `yan_doctor_quest_done` | F4 add |
| Стрелок | `x10_strelok_cutscene_triggered` | F4 add |

**Quick-scan QS-2 confirms**: для каждого guard info — найти точное имя в Anthology `info_*.xml`. Если info не существует — F4 декларирует его в новом info-файле (TBD на implement-фазе).

---

## §5. Cross-feature regression (FR-092, SC-091)

F4 DLTX-patches **НЕ модифицируют**:

- `mod_esc_lager_shustryi.ltx` (F1 file)
- `valera_protector.script` (F3a file)
- `shustriy*.script` (F2 files)

F4 только **добавляет** новые DLTX-files. Ergo:

- F1 acceptance продолжает работать — Шустрый/Толик/Фанат/Лис invulnerable через свой F1 patch.
- F2 acceptance продолжает работать — Шустрый migration via его F2 logic.
- F3a acceptance продолжает работать — HUD не зависит от NPC protection.

**Verification на implement**: run F1+F2+F3a quickstart playtest scenarios после F4 deployment. Pass criteria — все ✓.

---

## §6. Logic section naming (FR-035)

DLTX `![logic@<section_name>]` syntax:

- `<section_name>` — exact name из Anthology base file (e.g., `esc_sidorovich`). Quick-scan QS-2 confirms точные имена.
- `!` prefix — DLTX "override" mode (replace section content). Альтернативы:
  - `+` — extend (merge keys).
  - Без префикса — error если section exists в base.

Используем `!` для **clean override** — наш `invulnerable` определение полностью замещает любое previous (из Anthology base или других модов).

**Edge case**: если Anthology base уже имеет `invulnerable = ...` — наш override clean overrides. Если QS-6 покажет, что Anthology уже invulnerable — наш patch redundant, можно удалить (но безопасно оставить).

**Resolved Gemini-F4 / GLM-F4 (MEDIUM 2026-05-19)**: DLTX `![logic@<name>]` override **зависит от exact section name match** в Anthology base. Если Anthology использует, например, `logic@esc_trader_main` вместо `logic@esc_sidorovich`, наш DLTX **создаст НОВУЮ секцию** вместо override existing → NPC остаётся unprotected. **Extended QS-6 scope** (T005 in tasks.md):

1. **Section name verification**: grep `\[logic@\w+\]` в `[ANT]/gamedata/configs/scripts/<level>/<npc>.ltx` для каждого из 5 F4 NPC. Verify exact match с expected DLTX section names (`logic@esc_sidorovich`, `logic@gar_barin`, `logic@yan_sakharov`, `logic@yan_doctor`, `logic@x10_strelok`). Если mismatch — скорректировать DLTX `![logic@...]` на actual Anthology section name.
2. **character_desc story_id consistency**: grep `<actor_dialog>|story_id` в `[ANT]/gamedata/configs/creatures/character_desc_*.xml` для verify, что dialog references не сломаются после нашего DLTX story_id remap. Если character_desc hardcodes story_id strings (например, `<story_id>esc_sidorovich</story_id>`) — наш numeric remap может break diaog binding. Document conflicts.

Document findings в [quickstart.md §10](../quickstart.md) QS-6 fill-in template.

---

## §7. Invariants

- INV-INV1: Каждый F4 NPC имеет один DLTX-patch файл (1:1 mapping).
- INV-INV2: Naming convention: `mod_<level_prefix>_<npc_name>.ltx`.
- INV-INV3: Все patches используют `invulnerable = {+<info>} false, true` (OR-семантика).
- INV-INV4: Guard info_portion имена либо reuse F1 portions либо новые F4-добавленные (verify через QS-2).
- INV-INV5: Patches **не конфликтуют** с F1/F2/F3a files (отдельные файлы, разные NPC).
- INV-INV6: Patches применяются последними в load order (префикс `Z_`).
- INV-INV7: Если QS-6 покажет, что NPC уже invulnerable в Anthology — patch redundant, не вредит.
