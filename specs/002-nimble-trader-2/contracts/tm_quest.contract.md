# Contract: Task Manager — US-3 Quest

**Feature**: F2
**Files**:
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/tm_esc_shustryi_quest.ltx` (➕ NEW)
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/text/rus/st_tasks_escape.xml` (➕ NEW)

---

## 1. tm_esc_shustryi_quest.ltx — task manifest

Стандарт Anomaly task manager — описывает задание ПДА (журнал, маркер на карте, состояния).

```ini
; ============================================================================
; F2 NEW: квест US-3 — Спецзаказ Шустрого (уникальное оружие)
; Многоэтапное задание с подзадачами:
;   1. accepted    → "Принеси флешку со Свалки"
;   2. delivered   → "Ожидай доставку у тайника"
;   3. completed   → "Ствол получен" (resolved)
; Игрок может отказаться (declined) до принятия — это закрывает доступ к квесту.
; ============================================================================

[esc_shustryi_quest_unique]
title         = esc_shustryi_quest_unique_title
descr         = esc_shustryi_quest_unique_descr_accepted
icon          = ui_inGame2_Pomogi_naiti_artefact   ; стандартная иконка задания
prior         = 50
storyline     = false
condlist_0    = {+esc_shustryi_quest_unique_completed} complete
condlist_1    = {+esc_shustryi_quest_unique_declined} fail
condlist_2    = {+esc_shustryi_quest_item_delivered} %=set_descr_delivered%
target        = $story_id(esc_shustryi)            ; маркер на Шустром после получения flash
on_init       = %=give_task_marker_garbage%

[esc_shustryi_quest_unique_subtask_find_flash]
title         = esc_shustryi_quest_unique_title
descr         = esc_shustryi_quest_unique_descr_find_flash
target        = $story_id(quest_item_shustryi_flash_story)
condlist_0    = {+esc_shustryi_quest_item_delivered} complete

[esc_shustryi_quest_unique_subtask_wait_delivery]
title         = esc_shustryi_quest_unique_title
descr         = esc_shustryi_quest_unique_descr_wait_delivery
target        = $story_id(shustriy_unique_dropbox_story)   ; динамически проставляется при spawn drop_box
condlist_0    = {+esc_shustryi_quest_unique_completed} complete
```

**Ключевые поля**:
- `prior = 50` — средний приоритет в журнале (стандарт для side-quest'ов в Anomaly)
- `storyline = false` — не storyline, opt-in для игрока
- `condlist_0..N` — условия по `info_portion`'ам в порядке проверки; первый сработавший выигрывает
- `target = $story_id(X)` — динамический target, привязан к engine story_id (для меток и фокуса камеры)

### Story IDs (дополнительно)

В `system.ltx` или эквиваленте нужно зарегистрировать новые story_id:

```ini
[story_objects]
...
esc_shustryi                       ; уже есть в Anthology
quest_item_shustryi_flash_story    ; ➕ NEW (привязывается к спавненному quest_item)
shustriy_unique_dropbox_story      ; ➕ NEW (привязывается к box доставки unique-ствола)
```

---

## 2. st_tasks_escape.xml — тексты заданий

```xml
<?xml version="1.0" encoding="windows-1251" ?>
<string_table>

    <string id="esc_shustryi_quest_unique_title">
        <text>Шустрый: Спецзаказ</text>
    </string>

    <string id="esc_shustryi_quest_unique_descr_accepted">
        <text>Шустрый обещал достать уникальный ствол, но просит сначала забрать у его связного на Свалке некую флешку. Без неё разговора о стволе не будет.</text>
    </string>

    <string id="esc_shustryi_quest_unique_descr_find_flash">
        <text>Связной Шустрого сидит у блокпоста бандитов на Свалке. У него на руках — флешка для Шустрого. Найди связного и забери флешку.</text>
    </string>

    <string id="esc_shustryi_quest_unique_descr_delivered">
        <text>Флешка передана Шустрому. Теперь нужно ждать доставку ствола. Координаты тайника придут на ПДА.</text>
    </string>

    <!-- Внутренние строки (для set_descr_delivered effect, если используется) -->
    <string id="esc_shustryi_quest_unique_descr_wait_delivery">
        <text>Шустрый организовал доставку. Координаты тайника отмечены на карте.</text>
    </string>

</string_table>
```

---

## 3. system.ltx — регистрация tm-файла

В Anomaly task manifest'ы регистрируются автоматически через `tm_*.ltx` именование (если они лежат в `configs/misc/`). Если требуется явная регистрация — добавить в `system.ltx` секцию `[tasks_xrs]`:

```ini
[tasks_xrs]
files = ... existing ..., tm_esc_shustryi_quest
```

Quick-scan TODO: подтвердить, нужна ли явная регистрация в текущей Anomaly version.

---

## 4. Custom effects (xr_effects.script)

Для `on_init = %=give_task_marker_garbage%` и `condlist_2 = ... %=set_descr_delivered%` нужны custom effects. Реализуются в `shustriy_quest.script` либо как extension `xr_effects.script` (нативный Anomaly extension point):

```lua
-- shustriy_quest.script (или xr_effects extension)
function give_task_marker_garbage(actor, npc, p)
    -- При выдаче задания: спавн quest_item на Свалке (если ещё не спавнен) +
    -- автоматический маркер на карте через target field
    shustriy_quest.spawn_quest_item_if_needed()
end

function set_descr_delivered(actor, npc, p)
    -- При сдаче item: переключение описания задания на новую стадию (visible в журнале)
    -- (если не сделано автоматически через condlist target re-eval)
end
```

**Note**: точный синтаксис `%=function_name%` в Anomaly — это lua-callback hook. Quick-scan для проверки совместимости с Anthology fork.

---

## 5. Lifecycle

```
quest.state == "available" (default after migration)
        │
        │ shustriy_quest.accept_quest()
        │   ├── give_info "esc_shustryi_quest_accepted"
        │   ├── alife():create("quest_item_shustryi_flash_v1", target_pos, ...)
        │   │     → engine присваивает story_id "quest_item_shustryi_flash_story"
        │   └── task_manager.add_task("esc_shustryi_quest_unique")
        │         → task появляется в журнале, маркер на target (story_id)
        ▼
quest.state == "accepted"
        │
        │ Player loots quest_item from Свалка
        │ (action_complete_quest_handover triggered in dialog, see dialogs.contract.md)
        │
        │ shustriy_quest.complete_handover()
        │   ├── drop+release quest_item (см. research.md RISK-5; actor:remove_item не работает на quest_item=true):
        │   │     local item = db.actor:object("quest_item_shustryi_flash_v1")
        │   │     db.actor:drop_item(item)
        │   │     alife():release(alife_object(item:id()), true)
        │   ├── give_info "esc_shustryi_quest_item_delivered"
        │   ├── Order("unique") создан + dropbox spawn
        │   │     → engine присваивает story_id "shustriy_unique_dropbox_story" на drop_box
        │   ├── set_descr_delivered effect (re-render task descr)
        │   └── CreateTimeEvent("nimble_order_unique", "ready", 21600, ...)
        ▼
quest.state == "item_delivered"
        │
        │ 21600 game-seconds passes
        │
        │ on_unique_delivery_ready (timer fires)
        │   ├── Order("unique").status = ready_for_pickup
        │   ├── news_manager.send_tip "Шустрый: спецзаказ готов..."
        │   └── (target story_id уже привязан к drop_box, метка автоматически появится)
        │
        │ Player walks to drop_box, loots
        │
        │ on_unique_picked_up (callback from dropbox.on_box_use)
        │   ├── pstor.delete_order("unique")
        │   ├── give_info "esc_shustryi_quest_unique_completed"
        │   └── (condlist_0 task complete → задание помечается ✓)
        ▼
quest.state == "weapon_received" + invulnerable снимается
```

---

## 6. Test contract

| Test | Setup | Action | Expected |
|------|-------|--------|----------|
| T-Q1 | Migrated, available | Открыть unique-ветку → accept | Задание появляется в журнале, маркер на Свалке |
| T-Q2 | Quest accepted | Прийти на Свалку, забрать quest_item | quest_item в инвентаре, нельзя выкинуть (`quest_item=true`) |
| T-Q3 | Has quest_item | Открыть диалог Шустрого → handover | quest_item исчез из инвентаря, задание сменило описание ("Ожидай доставку"), маркер появился на drop_box |
| T-Q4 | Item delivered, 21600s game time passed | Ждать | ПДА-уведомление "ствол готов", метка на drop_box активна |
| T-Q5 | Ready_for_pickup | Подобрать unique weapon из тайника | Задание помечено как complete (✓), invulnerable снят |
| T-Q6 | Available | Открыть unique-ветку → decline | invulnerable снят, ветка 50 больше не доступна (заменена на 80) |
| T-Q7 | Quest weapon_received | Открыть unique-ветку | Видна phrase 80 "больше связей нет", квест не reopen-able |

---

## 7. Rollback

- Удалить `tm_esc_shustryi_quest.ltx`
- Удалить `st_tasks_escape.xml`
- Удалить custom effect functions из `shustriy_quest.script`
- (опционально) удалить story_id регистрации
