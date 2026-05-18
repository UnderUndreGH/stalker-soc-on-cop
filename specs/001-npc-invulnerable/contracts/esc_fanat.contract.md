# Contract: esc_fanat (Фанат) — DLTX Patch

**Feature**: F1
**Target NPC**: `esc_fanat` (Фанат, лидер деревни Новичков)
**Action**: PATCH existing invulnerable + СОЗДАТЬ новый info_portion

> **Amendment (2026-05-18)**: Добавлен File B — второй DLTX patch для simulation-варианта Фаната (`esc_2_12_stalker_fanat`), обнаруженного при code review. Output file numbering changed from sequential (1-4) to semantic (A/B/C + Modification) for clarity.

---

## Input contract

Anthology содержит **ДВА** Фаната:

**File 1**: `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/configs/scripts/escape/esc_fanat.ltx`
- Squad: `esc_fanat_squad`, активен после Тёмной Долины

**File 2**: `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/configs/scripts/escape/esc_2_12_stalker_fanat.ltx`
- Squad: `esc_2_12_stalker_fanat_squad`, активен со старта игры

**Existing sections (File 1)** (must exist):
- `[walker@esc_fanat]` — line 7
- `[walker@surge]` — line 20
- `[sleeper@sleeper_1]` — line 29

**Existing sections (File 2)** (must exist):
- `[walker@esc_2_12_stalker_fanat]` — line 4
- `[walker@surge]` — line 9
- `[sleeper@sleeper_1]` — line 15

**Existing invulnerable** (both files, must match):
```ini
invulnerable = {=is_warfare} false, {!actor_true_enemy} true, false
```

---

## Output contract

**File A**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_fanat.ltx`
(post-DV respawn variant)

```ini
; ============================================================================
; F1 PATCH: Фанат immortal до завершения линии квестов лидера новичков
; Release condition: +escape_lager_leader_done (новый info_portion, см. info_escape_soc12.xml)
; ============================================================================

![walker@esc_fanat]
invulnerable = {+escape_lager_leader_done} false, true

![walker@surge]
invulnerable = {+escape_lager_leader_done} false, true

![sleeper@sleeper_1]
invulnerable = {+escape_lager_leader_done} false, true
```

**File B**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_2_12_stalker_fanat.ltx`
(simulation variant, активен со старта игры)

```ini
; ============================================================================
; F1 PATCH: Фанат (simulation variant) immortal до завершения линии квестов лидера новичков
; Этот файл патчит esc_2_12_stalker_fanat — simulation-space Фанат, активен со старта игры.
; Без этого патча Фанат уязвим в Warfare в начале игры.
; Release condition: +escape_lager_leader_done (тот же info_portion)
; ============================================================================

![walker@esc_2_12_stalker_fanat]
invulnerable = {+escape_lager_leader_done} false, true

![walker@surge]
invulnerable = {+escape_lager_leader_done} false, true

![sleeper@sleeper_1]
invulnerable = {+escape_lager_leader_done} false, true
```

**File C**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/info_portions/info_escape_soc12.xml`

```xml
<?xml version="1.0" encoding="windows-1251"?>
<info_portions>
    <!--
        info_portion escape_lager_leader_done:
        - После завершения сюжетной линии Фаната
        - Выдаётся в F4 (Перенос квестов ТЧ) когда реализована полная цепочка квестов лидера
        - В F1 — только определение portion, выдача — placeholder через console для тестов

        NB: <action>...</action> в X-Ray принимает ИМЯ Lua-функции, не текст и не LTX-комментарии.
        Любой текст внутри <action> вызовет engine crash при выдаче info_portion.
        Поскольку логика выдачи живёт в F4, тут info_portion определяется БЕЗ <action> — только id.
    -->
    <info_portion id="escape_lager_leader_done"/>
</info_portions>
```

**Modification**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/system.ltx`
Append `, info_escape_soc12` to `[info_portions] files` line. No other changes.

**File 2** (modification): `mods-source/Z_SoC_1.2_Dev/gamedata/configs/system.ltx` — append `, info_escape_soc12` to `[info_portions] files` line.

**File 3**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/info_portions/info_escape_soc12.xml` (see separate section below).

**File 4**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_2_12_stalker_fanat.ltx`

```ini
; ============================================================================
; F1 PATCH: Фанат (simulation variant) immortal до завершения линии квестов лидера новичков
; Этот файл патчит esc_2_12_stalker_fanat — simulation-space Фанат, активен со старта игры.
; Без этого патча Фанат уязвим в Warfare в начале игры.
; Release condition: +escape_lager_leader_done (тот же info_portion)
; ============================================================================

![walker@esc_2_12_stalker_fanat]
invulnerable = {+escape_lager_leader_done} false, true

![walker@surge]
invulnerable = {+escape_lager_leader_done} false, true

![sleeper@sleeper_1]
invulnerable = {+escape_lager_leader_done} false, true
```

```xml
<?xml version="1.0" encoding="windows-1251"?>
<info_portions>

    <!--
        info_portion escape_lager_leader_done:
        - После завершения сюжетной линии Фаната
        - Выдаётся в F4 (Перенос квестов ТЧ) когда реализована полная цепочка квестов лидера
        - В F1 — только определение portion, выдача — placeholder через console для тестов

        NB: <action>...</action> в X-Ray принимает ИМЯ Lua-функции, не текст и не LTX-комментарии.
        Любой текст внутри <action> вызовет engine crash при выдаче info_portion.
        Поскольку логика выдачи живёт в F4, тут info_portion определяется БЕЗ <action> — только id.
    -->
    <info_portion id="escape_lager_leader_done"/>

</info_portions>
```

**File 3** (modification): добавить регистрацию файла info_portions в `system.ltx`:

```ini
; В секции [info_portions]:
files = info_portions, ..., info_pripyat, info_escape_soc12
```

---

## Semantic contract

**Before**: Anthology защищает обоих Фанатов, но не в Warfare-режиме. Simulation-Фанат (File 2) уязвим со старта игры, post-DV Фанат (File 1) — после Тёмной Долины.
**After**: Оба Фаната immortal до получения `+escape_lager_leader_done`.

**Note**: в F1 этот info_portion НЕ выдаётся автоматически — только через console для тестирования. В F4 будет добавлен trigger в task_manager или в скриптовый callback "цепочка квестов завершена".

**Implication for F1 alone**: Фанат фактически immortal **навсегда** до тех пор пока F4 не будет реализован. Это acceptable по Q2 (безусловная защита до конца сюжета).

---

## Test contract

**Test 1 — Survival in Warfare**:
1. Новая игра, Warfare включён, max difficulty
2. Не вмешиваться в деревню Новичков 30 минут
3. **Expected**: Фанат жив, на своём месте, готов к диалогу

**Test 2 — Mortal after info_portion**:
1. Console: `give_info escape_lager_leader_done`
2. Стрелять в Фаната
3. **Expected**: умирает

**Test 3 — Sleep state invulnerable**:
1. Новая игра, дождаться ночи (sleeper@sleeper_1 активируется)
2. Атаковать Фаната группой бандитов (или через console спавн)
3. **Expected**: спит, immortal

---

## Rollback

Удалить `mod_esc_fanat.ltx`, `mod_esc_2_12_stalker_fanat.ltx` и `info_escape_soc12.xml`. Откатить добавление в system.ltx.

---

## Dependencies

- **Read**: `esc_fanat.ltx`, `esc_2_12_stalker_fanat.ltx`
- **Write**: Files A, B, C (3 new) + system.ltx modification
- **Runtime**: AOEngine DLTX
- **Info portion source**: F1 создаёт сам (release_info_source: F1_NEW)
