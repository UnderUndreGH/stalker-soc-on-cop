# Contract: esc_tutorial_wounded (Толик) — DLTX ADD

**Feature**: F1
**Target NPC**: `esc_tutorial_wounded` (Толик, раненый в туториале)
**Action**: ADD invulnerable (отсутствует в Anthology baseline)

---

## Input contract

**File**: `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/configs/scripts/escape/esc_corps_wounded.ltx`

**Existing sections**:
- `[wounded@esc_corps_wounded_heavy]` — line 8 (специальная wounded-секция)
- `[logic@esc_corps_wounded]` — line 22
- `[walker@wounded_esc_corps_wounded]` — line 27
- `[remark@thanks_esc_corps_wounded]` — line 34

**Existing invulnerable**: ОТСУТСТВУЕТ.

**Special note**: Толик в состоянии **wounded** (тяжело ранен, HP threshold 101). Это специфическая X-Ray механика — `wounded@*` секции имеют свои правила. Нужно проверить совместимость с invulnerable.

---

## Output contract

**File**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_corps_wounded.ltx`

```ini
; ============================================================================
; F1 ADD: Толик immortal пока игрок не передаст ему аптечку (туториал-квест)
; Release condition: +tutorial_wounded_help (выдаётся при help-диалоге)
; 
; ВАЖНО: Толик в wounded-состоянии. invulnerable = true ДОЛЖЕН быть совместим
; с wounded@* logic. Тест в quickstart обязателен (см. Test 3).
; ============================================================================

![walker@wounded_esc_corps_wounded]
invulnerable = {+tutorial_wounded_help} false, true

![remark@thanks_esc_corps_wounded]
invulnerable = {+tutorial_wounded_help} false, true
```

**Не патчим** `[wounded@esc_corps_wounded_heavy]` секцию напрямую — это HP threshold definition, не logic state. Invulnerable в logic state блокирует входящий damage до того как сработает wounded transition.

---

## Semantic contract

**Before**: Толик уязвим. Может умереть от первой случайной перестрелки в стартовом домике (хотя там спавн только тебя и Сидоровича — риск низкий).
**After**: Толик immortal пока не получен `+tutorial_wounded_help`.

**Risk assessment**: Толик в стартовом домике, изолирован от внешних угроз. F1 для него — больше про **корректность дизайна** (нельзя оставлять квестовых NPC уязвимыми) чем про реальную проблему. Но Q1 decision = 7 NPC → Толик включён.

---

## Test contract

**Test 1 — Survives random hostility**:
1. Новая игра, не помогать Толику
2. Через console спавнить врага рядом с Толиком (`spawn_section bandit_easy near_actor`)
3. Враг атакует Толика
4. **Expected**: Толик жив

**Test 2 — Mortal after help**:
1. Передать Толику аптечку (вызывается `tutorial_wounded_give_medkit` диалог)
2. Получен `+tutorial_wounded_help`
3. Стрелять в Толика
4. **Expected**: умирает

**Test 3 — Wounded state compatibility** (CRITICAL):
1. Новая игра, спавн в стартовом домике
2. Проверить что Толик в wounded-анимации (лежит, кровь, hp_state working)
3. **Expected**: invulnerable не ломает wounded-state, Толик корректно лежит и реагирует на approach (выводит сообщение `tolik_help_tutor`)

---

## Rollback

Удалить `mod_esc_corps_wounded.ltx`.

---

## Dependencies

- **Read**: `esc_corps_wounded.ltx`
- **Write**: 1 new file
- **Runtime**: AOEngine DLTX
- **Info portion source**: `tutorial_wounded_help` (Anthology выдаёт через диалог `tutorial_wounded_give_medkit`)
- **Caveat**: wounded-state compatibility — обязательная проверка в T-007 quickstart
