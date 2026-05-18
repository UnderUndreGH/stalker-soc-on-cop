# Contract: Dialog XML (F2)

**Feature**: F2
**Files**:
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/gameplay/dialogs_escape_nimble.xml` (✏️ EDIT)
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/gameplay/dialogs_escape_nimble_freedom.xml` (➕ NEW)
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/creatures/character_desc_soc_escape.xml` (✏️ EDIT)
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/text/rus/st_dialogs_escape_nimble.xml` (✏️ EDIT)

---

## 1. dialogs_escape_nimble.xml — расширение (US-1, US-3)

### Существующее дерево (recall)

```
escape_nimble_order
├── id=0 "Шустрый, есть дело..."
├── id=1 "Тише ты. Есть выходы..." → 21/22/23/24/99
├── id=21 pistol order (precondition can_order_pistol)
├── id=22 assault order
├── id=23 sniper order
├── id=24 outfit order
├── id=30 "Заказ принят..."
└── id=99 "Дороговато, пойду."
```

### Новые ветки

#### A. Блок при наличии активного заказа той же категории (FR-004)

Каждая ветка категории получает **второе precondition** — отсутствие active order. Реализуется через рефактор:

- `can_order_pistol` теперь проверяет `not has_active_order("pistol") AND money >= 3000`.

Дополнительная ветка после id=1, видна если есть **любой** активный заказ:

```xml
<phrase id="40">
    <text>Что там с моими предыдущими заказами?</text>
    <precondition>shustriy.has_any_active_order</precondition>
    <next>41</next>
</phrase>

<phrase id="41">
    <text>Дай гляну...</text>
    <action>shustriy.action_remind_coordinates</action>
    <next>42</next>
</phrase>

<phrase id="42">
    <text>Координаты сброшены тебе на ПДА. Не теряй.</text>
    <next>1</next>  <!-- возврат в главное меню -->
</phrase>
```

#### B. Ветка квеста на уникальный ствол (US-3)

Доступна **только при** `shustriy.state == relocated` AND `quest.state == available`:

```xml
<phrase id="50">
    <text>Слыхал, у тебя серьёзный заказ есть. Что за зверь?</text>
    <precondition>shustriy.can_open_unique_quest</precondition>
    <next>51</next>
</phrase>

<phrase id="51">
    <text>Серьёзный — это серьёзный. Нужно сначала кое-что принести. Связной мой на Свалке у бандитов сидит, держит флешку с информацией. Нужно её выручить. За ствол потом договоримся.</text>
    <next>52</next>
    <next>53</next>
</phrase>

<phrase id="52">
    <text>Договорились. Где конкретно искать?</text>
    <action>shustriy.action_accept_unique_quest</action>
    <next>54</next>
</phrase>

<phrase id="53">
    <text>Я не курьер. Найди другого.</text>
    <action>shustriy.action_decline_unique_quest</action>
    <next>55</next>
</phrase>

<phrase id="54">
    <text>На карте отметил. Возвращайся когда найдёшь.</text>
    <action>dialogs.break_dialog</action>
</phrase>

<phrase id="55">
    <text>Жаль. Тогда обычной торговлей и ограничимся.</text>
    <action>dialogs.break_dialog</action>
</phrase>
```

#### C. Ветка сдачи quest_item (US-3 step 2)

Доступна при `quest.state == accepted AND actor has quest_item`:

```xml
<phrase id="60">
    <text>Принёс твою флешку.</text>
    <precondition>shustriy.can_complete_quest_handover</precondition>
    <next>61</next>
</phrase>

<phrase id="61">
    <text>Молодец, сталкер. Связному за труды передам. Ствол твой к шести вечера будет готов — координаты сброшу как обычно. Жди.</text>
    <action>shustriy.action_complete_quest_handover</action>
    <next>62</next>
</phrase>

<phrase id="62">
    <text>Хорошо. Жду сигнала.</text>
    <action>dialogs.break_dialog</action>
</phrase>
```

#### D. Сообщение "квест в процессе" (FR-021 visibility)

Доступна при `quest.state == accepted AND no quest_item in inventory`:

```xml
<phrase id="70">
    <text>Как там с моим спецзаказом?</text>
    <precondition>shustriy.is_quest_in_progress</precondition>
    <next>71</next>
</phrase>

<phrase id="71">
    <text>Без флешки разговора нет. Иди ищи.</text>
    <next>1</next>
</phrase>
```

#### E. Сообщение "квест завершён" (FR-025)

Закрывает дальнейшие попытки взять unique-квест:

```xml
<phrase id="80">
    <text>Может, ещё чего эксклюзивного есть?</text>
    <precondition>shustriy.is_quest_completed_or_declined</precondition>
    <next>81</next>
</phrase>

<phrase id="81">
    <text>Больше у меня таких связей нет. Может, позже что подвернётся. Но пока — нет.</text>
    <next>1</next>
</phrase>
```

### Изменения phrase id=1 (главное меню)

`<next>` список расширяется:

```xml
<phrase id="1">
    <text>Тише ты. Есть выходы на серьезных людей. Товар эксклюзивный, доставка быстрая, предоплата 100%. Что именно нужно?</text>
    <next>21</next>  <!-- pistol -->
    <next>22</next>  <!-- assault -->
    <next>23</next>  <!-- sniper -->
    <next>24</next>  <!-- outfit -->
    <next>40</next>  <!-- статус заказов (если есть активные) -->
    <next>50</next>  <!-- unique quest начать (relocated + available) -->
    <next>60</next>  <!-- unique quest сдать item (accepted + has item) -->
    <next>70</next>  <!-- unique quest в процессе (accepted + no item) -->
    <next>80</next>  <!-- unique quest закрыт -->
    <next>99</next>  <!-- отмена -->
</phrase>
```

X-Ray engine скрывает phrase'ы, чьи precondition вернули false, поэтому игрок видит только релевантные опции.

---

## 2. dialogs_escape_nimble_freedom.xml — новый файл (US-2)

Отдельный диалог для триггера миграции. Привязывается к Шустрому **только в состоянии плена** (через character_desc — см. ниже).

```xml
<?xml version="1.0" encoding="windows-1251" ?>
<game_dialogs>

    <!-- Диалог "Освобождение Шустрого" -->
    <dialog id="escape_nimble_freedom">
        <phrase_list>
            <phrase id="0">
                <text>Эй, ты живой? Бандиты тут больше не помешают.</text>
                <next>1</next>
            </phrase>

            <phrase id="1">
                <text>Живой, сталкер. Спасибо, что зашёл. Эти твари совсем меня загнобили. Дай-ка я выберусь да обустроюсь где поспокойнее. У вас в деревне Новичков, говорят, безопасно?</text>
                <next>2</next>
                <next>3</next>
            </phrase>

            <phrase id="2">
                <text>Деревня нормальная. Ты свободен — иди.</text>
                <precondition>shustriy.can_open_freedom_dialog</precondition>
                <action>shustriy.action_release_and_migrate</action>
                <next>4</next>
            </phrase>

            <phrase id="3">
                <text>Сиди пока. Подумаю, что с тобой делать.</text>
                <action>dialogs.break_dialog</action>
            </phrase>

            <phrase id="4">
                <text>Понял, ухожу. Найдёшь меня там. Если что нужно — обращайся.</text>
                <action>dialogs.break_dialog</action>
            </phrase>
        </phrase_list>
    </dialog>

</game_dialogs>
```

**Precondition `can_open_freedom_dialog`**:
- `shustriy.state == "captured"` (ещё не сбежал)
- `has_info("esc_kill_bandits_quest_kill")` (АТП зачищен — Anthology триггер)

Это гарантирует, что диалог доступен только при выполненном предусловии (зачистка АТП).

---

## 3. character_desc_soc_escape.xml — расширение

В существующем профиле `<specific_character id="esc_shustryi">` добавляется второй `<actor_dialog>`:

```xml
<specific_character id="esc_shustryi">
    <!-- ... остальные поля без изменений ... -->
    <actor_dialog>escape_nimble_order</actor_dialog>          <!-- уже было -->
    <actor_dialog>escape_nimble_freedom</actor_dialog>        <!-- ➕ NEW -->
</specific_character>
```

Оба диалога активны на всех state Шустрого, видимость регулируется через precondition'ы в phrase id=0 / id=2.

**Important**: F0 уже восстановил `character_desc_soc_escape.xml`. F2 правит этот же файл — diff минимальный (одна строка `<actor_dialog>`).

---

## 4. system.ltx — регистрация диалогов

В секции `[dialogs]` добавить новый файл:

```ini
[dialogs]
files = dialogs, ... existing ..., dialogs_escape_nimble, dialogs_escape_nimble_freedom
```

Конкретное место добавления — после уже зарегистрированного `dialogs_escape_nimble` (см. plan.md Project Structure).

---

## 5. st_dialogs_escape_nimble.xml — русские строки

Существующий файл уже содержит строки текущих фраз id=0..30. F2 добавит:

```xml
<!-- US-1 status-check ветка -->
<string id="esc_nimble_phrase_40">
    <text>Что там с моими предыдущими заказами?</text>
</string>
<!-- ... аналогично 41, 42 ... -->

<!-- US-3 квестовые ветки -->
<string id="esc_nimble_phrase_50">
    <text>Слыхал, у тебя серьёзный заказ есть. Что за зверь?</text>
</string>
<!-- ... 51..81 ... -->

<!-- US-2 freedom dialog -->
<string id="esc_nimble_freedom_0">
    <text>Эй, ты живой? Бандиты тут больше не помешают.</text>
</string>
<!-- ... 1..4 ... -->
```

**Note**: На данном этапе плана я использую inline text в phrase'ах для лаконичности контракта. На implement-фазе все строки переносятся в st_*.xml через `<text>%c[default,255,255,255]string_id</text>` паттерн.

---

## Test contract (manual)

| Test | Setup | Action | Expected |
|------|-------|--------|----------|
| T-D1 | Новая игра, captured, АТП не зачищен | Открыть диалог Шустрого | Видны: phrase 0 (заказ), phrase ?freedom hidden (no info), phrase 50 hidden (state != relocated) |
| T-D2 | АТП зачищен (esc_kill_bandits info), captured | Открыть диалог | Видны: freedom (phrase 2 active), phrase 50 hidden |
| T-D3 | Migrated (relocated), no quest yet | Открыть диалог | Видны: 21-24 (заказы), 50 (unique quest start), 99 (отмена) |
| T-D4 | Migrated, ordered pistol, ready_for_pickup | Открыть диалог | Видны: 22-24 (другие категории), 40 (status check), 21 **hidden** (active order) |
| T-D5 | Migrated, quest accepted, no quest_item in inv | Открыть диалог | Видны: 21-24, 70 (quest in progress remark), 50 **hidden** |
| T-D6 | Migrated, quest accepted, quest_item in inv | Открыть диалог | Видны: 21-24, 60 (handover), 70 **hidden** |
| T-D7 | Quest completed (weapon_received) | Открыть диалог | Видны: 21-24, 80 (closed remark), 50/60/70 **hidden** |
