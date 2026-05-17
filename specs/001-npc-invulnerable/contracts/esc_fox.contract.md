# Contract: esc_fox (Лис) — DLTX Patch

**Feature**: F1
**Target NPC**: `esc_fox` (Лис)
**Action**: PATCH existing invulnerable (BUGGED_WARFARE → CONDITIONAL_INFO)

---

## Input contract (что мы читаем из Anthology)

**File**: `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/configs/scripts/escape/esc_stalker_fox.ltx`

**Existing sections** (must exist для patch):
- `[walker@esc_stalker_fox]` — line 22
- `[remark@esc_stalker_fox]` — line 31
- `[camper@esc_stalker_fox]` — line 38
- `[remark@end_esc_stalker_fox]` — line 45
- `[kamp@esc_stalker_fox]` — line 53

**Existing invulnerable value** (must match для confidence):
```ini
invulnerable = {=is_warfare} false, {!actor_true_enemy} true, false
```

**Pre-flight check**: T-007 (testing) должен grep'нуть это значение и провалиться если оно изменилось — это бы означало обновление Anthology, требующее ревью patch.

---

## Output contract (что мы пишем)

**File**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_stalker_fox.ltx`

**Content**:
```ini
; ============================================================================
; F1 PATCH: Лис безусловно immortal до завершения квеста с ним
; Override Anthology's {=is_warfare} false bypass — мы хотим защиту в любом режиме
; Release condition: +escape_stalker_done (info_portion из tm_soc_escape.ltx)
; ============================================================================

![walker@esc_stalker_fox]
invulnerable = {+escape_stalker_done} false, true

![remark@esc_stalker_fox]
invulnerable = {+escape_stalker_done} false, true

![camper@esc_stalker_fox]
invulnerable = {+escape_stalker_done} false, true

![remark@end_esc_stalker_fox]
invulnerable = {+escape_stalker_done} false, true

![kamp@esc_stalker_fox]
invulnerable = {+escape_stalker_done} false, true
```

---

## Semantic contract

**Before patch (Anthology default)**:
- Игрок не враг + Warfare выкл → Лис immortal ✅
- Игрок не враг + Warfare вкл → **Лис УЯЗВИМ** ❌ (баг)
- Игрок враг → Лис уязвим ✅

**After patch (F1)**:
- `escape_stalker_done` не получен → Лис immortal ВСЕГДА ✅
- `escape_stalker_done` получен → Лис уязвим (нормальная смертность) ✅

**Tradeoff documented**: см. research.md §6 (is_warfare ignored by design)

---

## Test contract (acceptance criteria)

**Test 1 — Survival**:
1. Новая игра, Warfare включён через MCM
2. Не идти к Лису 30 минут реального времени
3. Бежать к нему
4. **Expected**: Лис жив, доступен для диалога

**Test 2 — Mortal after quest**:
1. Пройти квест с Лисом (он выдаст `+escape_stalker_done`)
2. Стрелять в Лиса из стартового pm
3. **Expected**: 3-5 выстрелов убивают Лиса

**Test 3 — DLTX activation**:
1. Запустить Anomaly Launcher с включённым нашим модом
2. Проверить лог `_appdata_/logs/xrEngine.log` на наличие `[DLTX] Patched esc_stalker_fox.ltx` (или подобную запись)
3. **Expected**: запись есть, DLTX подхватил patch

**Test 4 — Dog spawn survival** (specific edge case):
1. Получить `+soc_start` и `+escape_stalker_dog_spawn` (через ход сюжета)
2. `esc_dogs_fox_attack.ltx` запустит `=create_squad(esc_fox_dog_squad:esc_smart_terrain_8_6)`
3. Подождать пока собаки добегут до Лиса
4. **Expected**: Лис жив (invulnerable перебивает атаку запланированного squad'а)

---

## Rollback contract

Если patch не работает или вызывает регрессии — **удалить файл** `mod_esc_stalker_fox.ltx`. MO2 перестанет применять, Anthology baseline восстановится.

Никаких runtime-команд не нужно — DLTX patches применяются only at load time.

---

## Dependencies

- **Read**: `esc_stalker_fox.ltx` от Anthology (must exist + must contain patched sections)
- **Write**: только наш `mod_esc_stalker_fox.ltx` в `mods-source/`
- **Runtime**: AOEngine с DLTX поддержкой (уже установлена в Anthology)
- **Info portion**: `escape_stalker_done` (Anthology выдаёт через `tm_soc_escape.ltx`)
