# Contract: esc_shustryi (Шустрый) — DLTX ADD

**Feature**: F1
**Target NPC**: `esc_shustryi` (Шустрый, пленник на АТП)
**Action**: ADD invulnerable (отсутствует в Anthology baseline)

---

## Input contract

**File**: `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/configs/scripts/escape/esc_lager_shustryi.ltx`

**Existing sections** (must exist):
- `[logic@esc_lager_shustryi]` — line 2
- `[walker@esc_lager_prisoner]` — line 7
- `[remark@esc_lager_help]` — line 16
- `[remark@esc_shustryi_wait]` — line 25
- `[remark@esc_lager_prisoner]` — line 33
- `[remark@wait_player_at_lager]` — line 42

**Existing invulnerable**: ОТСУТСТВУЕТ во всех секциях.

---

## Output contract

**File**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_lager_shustryi.ltx`

```ini
; ============================================================================
; F1 ADD: Шустрый immortal в плену пока игрок не освободит АТП
; Anthology НЕ защищает Шустрого — бандиты могут убить пленника в офлайне
; Release condition: +esc_kill_bandits_quest_kill (выдаётся при зачистке АТП)
; ============================================================================

![walker@esc_lager_prisoner]
invulnerable = {+esc_kill_bandits_quest_kill} false, true

![remark@esc_lager_help]
invulnerable = {+esc_kill_bandits_quest_kill} false, true

![remark@esc_shustryi_wait]
invulnerable = {+esc_kill_bandits_quest_kill} false, true

![remark@esc_lager_prisoner]
invulnerable = {+esc_kill_bandits_quest_kill} false, true

![remark@wait_player_at_lager]
invulnerable = {+esc_kill_bandits_quest_kill} false, true
```

---

## Semantic contract

**Before**: Шустрый уязвим всегда. Бандиты в радиусе a-life могут убить.
**After**: Шустрый immortal до зачистки АТП. После — обычный смертный NPC (но он уже свободен и пошёл в деревню Новичков).

**Note**: F2 (Шустрый 2.0) **расширит** эту защиту:
- После переезда в деревню Новичков — может потребоваться новый invulnerable scope (другой info_portion для quest на универсальное оружие)
- F2 переопределит наш `mod_esc_lager_shustryi.ltx` своим или дополнит

---

## Test contract

**Test 1 — Captive survives**:
1. Новая игра, спавнятся бандиты на АТП + Шустрый в плену
2. Не идти на АТП 30 минут
3. Подойти к АТП, найти Шустрого
4. **Expected**: Шустрый жив, в позе пленника, готов к диалогу

**Test 2 — Mortal after liberation**:
1. Зачистить АТП от бандитов (выдаётся `+esc_kill_bandits_quest_kill`)
2. Поговорить с Шустрым, освободить
3. Console: `give_info esc_kill_bandits_quest_kill` (если не получен автоматически)
4. Стрелять в Шустрого
5. **Expected**: умирает

**Test 3 — Bandit AoE attack**:
1. Новая игра, на АТП спавнятся бандиты
2. Через console спавнить группу мутантов рядом с лагерем
3. Бандиты + мутанты могут начать драку, задев Шустрого
4. **Expected**: Шустрый жив

---

## Rollback

Удалить `mod_esc_lager_shustryi.ltx`.

---

## Dependencies

- **Read**: `esc_lager_shustryi.ltx`
- **Write**: 1 new file
- **Runtime**: AOEngine DLTX
- **Info portion source**: `esc_kill_bandits_quest_kill` (выдаётся Anthology автоматически при зачистке АТП — см. `tm_soc_escape.ltx` task `esc_kill_bandits_quest`)
- **Coupling**: F2 будет расширять (см. F2 в roadmap.md)
