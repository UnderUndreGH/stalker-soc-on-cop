# Contract: F2 Invulnerable Extension + Village Logic

**Feature**: F2
**Files**:
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_lager_shustryi.ltx` (✏️ EDIT — F1's file)
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/esc_village_shustryi.ltx` (➕ NEW)

**Depends on**: [`specs/001-npc-invulnerable/contracts/esc_shustryi.contract.md`](../../001-npc-invulnerable/contracts/esc_shustryi.contract.md)

---

## 1. F1 invulnerable extension (расширение F1)

### Input contract (F1 baseline)

F1 создал `mod_esc_lager_shustryi.ltx` с условием `{+esc_kill_bandits_quest_kill} false, true` для всех logic-секций. После F1:

```ini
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

### Output contract (F2 после правки)

F2 переписывает условие на квестовый info_portion:

```ini
; ============================================================================
; F2 EXTEND: invulnerable до завершения квеста US-3 (или его отклонения)
; Базовый F1 контракт: invulnerable до зачистки АТП.
; F2 расширяет: invulnerable до того момента, как игрок:
;   - получил уникальный ствол через квест US-3 (+esc_shustryi_quest_unique_completed)
;   - ИЛИ явно отказался от квеста (+esc_shustryi_quest_unique_declined)
; До любого из этих info — Шустрый бессмертен, даже после миграции.
; ============================================================================

![walker@esc_lager_prisoner]
invulnerable = {+esc_shustryi_quest_unique_completed} false, {+esc_shustryi_quest_unique_declined} false, true

![remark@esc_lager_help]
invulnerable = {+esc_shustryi_quest_unique_completed} false, {+esc_shustryi_quest_unique_declined} false, true

![remark@esc_shustryi_wait]
invulnerable = {+esc_shustryi_quest_unique_completed} false, {+esc_shustryi_quest_unique_declined} false, true

![remark@esc_lager_prisoner]
invulnerable = {+esc_shustryi_quest_unique_completed} false, {+esc_shustryi_quest_unique_declined} false, true

![remark@wait_player_at_lager]
invulnerable = {+esc_shustryi_quest_unique_completed} false, {+esc_shustryi_quest_unique_declined} false, true
```

### Migration exit (новый patch)

F2 добавляет в `mod_esc_lager_shustryi.ltx` runtime switch через `on_info` внутри активной схемы, чтобы при выдаче info `esc_shustryi_freed` Шустрый переключился на village-логику. **Канонический X-Ray паттерн**: `active = condlist` парсится один раз при bind-е логики и НЕ пере-evaluates при изменении info_portion'ов в рантайме — для runtime-перехода используем `on_info` (см. xr_logic.try_switch_to_another_section). См. [external review gemini-code-assist 2026-05-18](../reviews/gemini.md) F-active-condlist.

```ini
; on_info триггерит smart_terrain refresh + scheme switch через action_release_and_migrate
![walker@esc_lager_prisoner]
on_info = {+esc_shustryi_freed} %=shustriy_migration.switch_to_village_logic%
invulnerable = {+esc_shustryi_quest_unique_completed} false, {+esc_shustryi_quest_unique_declined} false, true
```

`shustriy_migration.switch_to_village_logic` (Lua effect-функция) выполняет engine-side операцию: либо `xr_smart_terrain.set_npc_job` с переключением на смарт-террейн Деревни Новичков (предпочтительно), либо load-section для нового `[walker@esc_village_trader]` из `esc_village_shustryi.ltx`. Точный API — quick-scan в implement-фазе.

---

## 2. Village logic — новый файл

Новый файл `esc_village_shustryi.ltx` создаёт логику Шустрого в Деревне Новичков:

```ini
; ============================================================================
; F2 NEW: логика Шустрого как торговца в Деревне Новичков
; Активируется после миграции (info_portion esc_shustryi_freed).
; Привязка к смарт-террейну Деревни Новичков (esc_village_3 — TBD quick-scan).
; ============================================================================

[logic]
active = walker@trader

[walker@trader]
path_walk = way_esc_village_trader_walk          ; TBD quick-scan
path_look = way_esc_village_trader_look          ; TBD quick-scan
invulnerable = {+esc_shustryi_quest_unique_completed} false, {+esc_shustryi_quest_unique_declined} false, true
combat_ignore_cond = always
meet = meet@trader
on_info = nil

[meet@trader]
close_anim = nil
close_snd_distance = 3
close_snd_hello = nil
close_snd_bye = nil
close_victim = nil
close_dialog = nil
far_anim = nil
far_snd_distance = 30
far_snd = nil
far_victim = nil
use = self
meet_dialog = nil
abuse = false
trade_enable = true
allow_break = true
meet_on_talking = true
use_text = nil
```

**Ключевые поля**:
- `combat_ignore_cond = always` — Шустрый не ввязывается в бой (FR-015)
- `invulnerable = {...} false, true` — то же условие, что и в lager (симметрия)
- `trade_enable = true` — стандартный торговец-интерфейс доступен (для базовой торговли, диалог заказов работает отдельно)
- `use = self` — actor может использовать NPC (открыть диалог)

---

## 3. Trade profile (опционально)

Если требуется, чтобы Шустрый имел базовый трейд-инвентарь помимо diaolg-orders, нужно создать `trade_esc_shustryi.ltx` (Anomaly-стандарт trade-конфига). На v1.0 — **OUT OF SCOPE** (см. spec.md Out of Scope: "расширение торговой системы за пределы стволов/брони"). F2 ограничивается диалоговой системой.

---

## 4. Semantic contract

| Состояние | invulnerable | Поведение |
|-----------|--------------|-----------|
| captured + АТП не зачищен | true | Сидит в плене, нельзя убить |
| captured + АТП зачищен | true (квест не закрыт) | Сидит в плене, готов к freedom-диалогу |
| relocated + квест available | true | В Деревне Новичков, диалоги доступны |
| relocated + квест accepted | true | Аналогично, плюс quest-handover диалог |
| relocated + квест item_delivered | true | Ждёт доставку (виртуально — на самом деле игрок), diaolg-statys |
| relocated + квест weapon_received | **false** | Mortal, торговля по-прежнему доступна |
| relocated + квест declined | **false** | Mortal |

**Ключевая инвариантна**: invulnerable снимается **только** после завершения или отказа от US-3. До этого Шустрый бессмертен — это и есть EC-1 в spec.md.

---

## 5. Rollback

Удалить `esc_village_shustryi.ltx`.

Откатить `mod_esc_lager_shustryi.ltx` к F1-версии (`{+esc_kill_bandits_quest_kill} false, true` без exit и без расширенного condition).

---

## 6. Test contract

| Test | Setup | Action | Expected |
|------|-------|--------|----------|
| T-INV-1 | Новая игра, captured, АТП не зачищен | Расстрелять Шустрого | Шустрый жив |
| T-INV-2 | АТП зачищен (info есть), freedom-диалог не пройден | Расстрелять Шустрого | Шустрый жив (invulnerable still true, нет quest_completed/declined) |
| T-INV-3 | Migrated, US-3 не начат | Расстрелять Шустрого в Деревне | Шустрый жив |
| T-INV-4 | Migrated, US-3 принят, item не доставлен | Расстрелять Шустрого | Шустрый жив |
| T-INV-5 | US-3 declined | Расстрелять Шустрого | Шустрый умирает |
| T-INV-6 | US-3 weapon_received (ствол подобран из тайника) | Расстрелять Шустрого | Шустрый умирает |
| T-INV-7 | Freedom-диалог пройден, чек current_smart | Подойти к Шустрому в Деревне | Шустрый там; на АТП его нет (FR-013) |
| T-INV-8 | Migrated, загрузить сейв до миграции | Load → подойти к АТП | Шустрый в плене, info `esc_shustryi_freed` не выдан (FR-014) |

---

## 7. Dependencies

- **F1** должен быть мёрджнут в `main` до начала F2 implement.
- Quick-scan TODO (implement-фаза):
  - Точное имя смарт-террейна Деревни Новичков (`esc_village_3` или эквивалент)
  - Точные waypoint `way_esc_village_trader_walk` / `way_esc_village_trader_look` (либо создать новые в `ways.ltx`)
  - DLTX-синтаксис для `active = {info} A, B` — подтвердить или адаптировать
