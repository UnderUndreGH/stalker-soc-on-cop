# Data Model: F1 NPC Invulnerable Logic

**Feature**: F1
**Date**: 2026-05-17

> "Хорошая модель = меньше вопросов на этапе кода." — data entities, поля, переходы состояний.

---

## 1. Entity: ProtectedNPC

Описывает одного защищаемого NPC.

### Fields

| Field | Type | Description | Example |
|-------|------|-------------|---------|
| `npc_id` | string | Уникальный идентификатор NPC из `character_desc_*.xml` | `esc_fox` |
| `display_name` | string (RU) | Имя для документации | `Лис` |
| `location` | string | Уровень X-Ray где спавнится | `escape` (Кордон) |
| `base_ltx_file` | path | Файл логики в Anthology | `gamedata/configs/scripts/escape/esc_stalker_fox.ltx` |
| `patch_ltx_file` | path | Наш DLTX-patch файл (relative to mods-source) | `gamedata/configs/scripts/escape/mod_esc_stalker_fox.ltx` |
| `sections_to_patch` | string[] | Имена секций где правим invulnerable | `["walker@esc_stalker_fox", "remark@esc_stalker_fox", ...]` |
| `baseline_protection` | enum | Состояние защиты до F1 | `BUGGED_WARFARE` / `NONE` / `FULL` |
| `release_info_portion` | string | Info portion который снимает защиту | `escape_stalker_done` |
| `release_info_source` | enum | Где определён info_portion | `ANTHOLOGY_EXISTING` / `F1_NEW` |
| `f1_action` | enum | Что делаем в F1 | `PATCH` / `ADD` / `SKIP` / `DEFER` |

### Enums

**baseline_protection**:
- `FULL` — `invulnerable = true` без условий (готово, F1 не нужен)
- `BUGGED_WARFARE` — есть защита, но ломается в Warfare-режиме (нужно patch)
- `NONE` — защиты нет, нужно добавить
- `NOT_EXISTS` — NPC отсутствует в Anthology (defer в другую фичу)

**f1_action**:
- `PATCH` — модифицируем существующее условие invulnerable
- `ADD` — добавляем invulnerable строку в существующую секцию
- `SKIP` — NPC уже защищён, ничего не делаем
- `DEFER` — NPC не существует, переносим в другую фичу

**release_info_source**:
- `ANTHOLOGY_EXISTING` — info_portion уже выдаётся в Anthology (tm_*.ltx или скриптом)
- `F1_NEW` — нужно создать в F1 (новый info_portions файл)

---

## 2. Instances (4 NPC в F1 scope)

### 2.1 Лис

```yaml
npc_id: esc_fox
display_name: Лис
location: escape
base_ltx_file: gamedata/configs/scripts/escape/esc_stalker_fox.ltx
patch_ltx_file: mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_stalker_fox.ltx
sections_to_patch:
  - walker@esc_stalker_fox
  - remark@esc_stalker_fox
  - camper@esc_stalker_fox
  - remark@end_esc_stalker_fox
  - kamp@esc_stalker_fox
baseline_protection: BUGGED_WARFARE
release_info_portion: escape_stalker_done
release_info_source: ANTHOLOGY_EXISTING  # выдаётся в tm_soc_escape.ltx
f1_action: PATCH
```

### 2.2 Фанат (два варианта NPC в Anthology)

**File 1** — post-Тёмная Долина (респавн):
```yaml
npc_id: esc_fanat
display_name: Фанат (post-DV respawn)
location: escape
base_ltx_file: gamedata/configs/scripts/escape/esc_fanat.ltx
patch_ltx_file: mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_fanat.ltx
sections_to_patch:
  - walker@esc_fanat
  - walker@surge
  - sleeper@sleeper_1
baseline_protection: BUGGED_WARFARE
release_info_portion: escape_lager_leader_done
release_info_source: F1_NEW
f1_action: PATCH
```

**File 2** — simulation variant (активен со старта):
```yaml
npc_id: esc_2_12_stalker_fanat
display_name: Фанат (simulation, start-of-game)
location: escape
base_ltx_file: gamedata/configs/scripts/escape/esc_2_12_stalker_fanat.ltx
patch_ltx_file: mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_2_12_stalker_fanat.ltx
sections_to_patch:
  - walker@esc_2_12_stalker_fanat
  - walker@surge
  - sleeper@sleeper_1
baseline_protection: BUGGED_WARFARE
release_info_portion: escape_lager_leader_done
release_info_source: F1_NEW  # тот же info_portion что и File 1
f1_action: PATCH
```

Оба файла используют один и тот же release_info_portion `escape_lager_leader_done`.

### 2.3 Шустрый

```yaml
npc_id: esc_shustryi
display_name: Шустрый
location: escape (АТП)
base_ltx_file: gamedata/configs/scripts/escape/esc_lager_shustryi.ltx
patch_ltx_file: mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_lager_shustryi.ltx
sections_to_patch:
  - walker@esc_lager_prisoner
  - remark@esc_lager_help
  - remark@esc_shustryi_wait
  - remark@esc_lager_prisoner
  - remark@wait_player_at_lager
baseline_protection: NONE
release_info_portion: esc_kill_bandits_quest_kill
release_info_source: ANTHOLOGY_EXISTING  # выдаётся при освобождении АТП
f1_action: ADD
```

### 2.4 Толик

```yaml
npc_id: esc_tutorial_wounded
display_name: Толик
location: escape (стартовый домик)
base_ltx_file: gamedata/configs/scripts/escape/esc_corps_wounded.ltx
patch_ltx_file: mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_corps_wounded.ltx
sections_to_patch:
  - walker@wounded_esc_corps_wounded
  - remark@thanks_esc_corps_wounded
baseline_protection: NONE
release_info_portion: tutorial_wounded_help
release_info_source: ANTHOLOGY_EXISTING
f1_action: ADD
```

---

## 3. Deferred / Skipped (не в F1 scope)

### 3.1 Крот

```yaml
npc_id: agr_krot
display_name: Крот
location: agroprom
base_ltx_file: gamedata/configs/scripts/agroprom/agr_krot.ltx
patch_ltx_file: null
baseline_protection: FULL  # invulnerable = true без условий
f1_action: SKIP
note: Anthology уже защищает идеально. Никаких действий.
```

### 3.2 Проводник

```yaml
npc_id: esc_provodnik (planned)
display_name: Проводник
location: escape
base_ltx_file: null
baseline_protection: NOT_EXISTS
f1_action: DEFER
defer_to: F4 (Перенос квестов ТЧ) or F6 (Проводники)
note: NPC отсутствует в Anthology. Нужно создавать профиль + логику + диалоги.
```

### 3.3 Бес

```yaml
npc_id: gar_bes (planned)
display_name: Бес
location: garbage
base_ltx_file: null
baseline_protection: NOT_EXISTS
f1_action: DEFER
defer_to: F4 (Перенос квестов ТЧ) or F6
note: NPC отсутствует в Anthology.
```

---

## 4. State Machine: ProtectionState

Каждый защищённый NPC имеет state machine:

```
              [+release_info_portion]
PROTECTED  ─────────────────────────►  UNPROTECTED
   │                                         │
   │  игрок стреляет:                        │  игрок стреляет:
   │  урон = 0                               │  урон применяется
   │  диалог доступен                        │  NPC может умереть
   └─────────────────────────────────────────┘
              ▲                                ▲
              │                                │
        начальное состояние               final state
       (от спавна до квеста)             (после квеста до конца игры)
```

**Trigger**: получение info_portion `release_info_portion` (через игровое событие или console-команду для тестинга).

**Persistence**: state хранится через info_portion в сейве (см. research.md §5).

**One-way**: PROTECTED → UNPROTECTED. Нет обратного перехода (по дизайну). Если игрок откатывает сейв — info_portion исчезает → state возвращается в PROTECTED.

---

## 5. Validation rules

| Rule | Description |
|------|-------------|
| **R-1** | `f1_action: PATCH` требует `base_ltx_file != null` и `baseline_protection: BUGGED_WARFARE` |
| **R-2** | `f1_action: ADD` требует `base_ltx_file != null` и `baseline_protection: NONE` |
| **R-3** | `f1_action: SKIP` валиден только при `baseline_protection: FULL` |
| **R-4** | `f1_action: DEFER` валиден только при `baseline_protection: NOT_EXISTS` |
| **R-5** | Если `release_info_source: F1_NEW` — должен существовать `info_portions/info_escape_soc12.xml` файл который определяет этот portion |
| **R-6** | Все `sections_to_patch` должны существовать в `base_ltx_file` (проверка через grep) |
| **R-7** | `patch_ltx_file` должен иметь префикс `mod_` для DLTX activation |

---

## 6. Implementation order

Для генерации `tasks.md` (`/speckit.tasks`):

1. **T-001**: создать `info_escape_soc12.xml` с `escape_lager_leader_done` (для Фаната)
2. **T-002..T-005** (параллельно): создать 4 mod_*.ltx файла для каждого NPC
3. **T-006**: зарегистрировать info_portions file в `system.ltx [info_portions]`
4. **T-007**: тест в игре (см. quickstart.md)

Dependency graph:
```
T-001 ──┐
        ├──► T-006 ──► T-007
T-002..T-005 ──┘
```

T-002..T-005 могут идти параллельно (4 разных файла, ноль пересечений).
