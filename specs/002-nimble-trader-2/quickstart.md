# Quickstart: F2 Manual Playtest

**Feature**: 002-nimble-trader-2
**Audience**: разработчик / тестировщик, выполняющий приёмочные сценарии для F2
**Prereqs**: F0 + F1 мёрджнуты в `main`, MO2 настроен с junction на `mods-source/Z_SoC_1.2_Dev/`

---

## 0. Pre-flight check

```powershell
# В корне репо
cd D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop

# Проверить, что F1 ассеты на месте
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\scripts\escape\mod_esc_lager_shustryi.ltx
# Должно быть True

# Проверить, что F0 cleanup сделан
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\creatures\character_desc_soc_escape.xml
# Должно быть True

# F2 файлы (после implement)
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\shustriy_config.script
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\shustriy_pstor.script
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\shustriy_dropbox.script
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\shustriy_quest.script
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\scripts\shustriy_migration.script
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\gameplay\dialogs_escape_nimble_freedom.xml
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\scripts\escape\esc_village_shustryi.ltx
Test-Path mods-source\Z_SoC_1.2_Dev\gamedata\configs\misc\tm_esc_shustryi_quest.ltx
```

Включить DEV_MODE для verbose-логов:
```powershell
# Открыть mods-source\Z_SoC_1.2_Dev\gamedata\scripts\valera_config.script
# Установить DEV_MODE = true
```

---

## 1. US-1 — Курьерская доставка (P1)

**Cleanup**: новая игра.

### Сценарий A — стандартный заказ

1. **Start**: новая игра, актор спавнится в Кордоне.
2. Дойти до АТП (по карте, западнее Сидоровича).
3. **Открыть диалог** с Шустрым (в плену). Видимые опции:
   - "Шустрый, есть дело..." (escape_nimble_order phrase 0)
   - "Эй, ты живой?..." (escape_nimble_freedom phrase 0)
4. Выбрать **"Шустрый, есть дело..."**.
5. На phrase id=1 (главное меню заказов) выбрать **"Нужен хороший пистолет... (3000 RU)"**.
6. Проверить:
   - Деньги списались: 3000 RU
   - Уведомление "Шустрый: заказ принят..."
   - **DEV_MODE log**: `[shustriy] order created: pistol → item=wpn_*_nimble, box=<id>, level=escape, label=<...>`
7. **Подождать 1 час игрового времени** (ускорить через сон / waste time).
8. Проверить:
   - ПДА-уведомление "Заказ готов. Забери в <место>."
   - На карте появилась метка типа `primary_object` в указанном месте
   - **DEV_MODE log**: `[shustriy] order ready: pistol, box=<id>`
9. Дойти до метки. **Найти inventory_box** (физический контейнер).
10. Использовать ящик (E на ПК). **Внутри** — заказанный ствол.
11. Забрать ствол → ящик опустеет.
12. Проверить:
    - Ствол в инвентаре актора **только** после ручного забора (не появился автоматически)
    - Метка на карте исчезла
    - **DEV_MODE log**: `[shustriy] order picked_up: pistol`

**Acceptance**: SC-001 ✓, SC-002 ✓ (если время в пределах ±5 мин), SC-004 ✓ (тайник достижим).

### Сценарий B — повторный заказ той же категории (FR-004)

1. Из сценария A: заказ pistol активен, не подобран.
2. Открыть диалог Шустрого → главное меню.
3. **Ожидание**: ветка "Нужен хороший пистолет... (3000 RU)" **скрыта**. Видна ветка "Что там с моими предыдущими заказами?".
4. Выбрать "Что там с моими предыдущими заказами?".
5. Проверить:
   - Шустрый отвечает "Дай гляну..."
   - ПДА-уведомление с координатами активного pistol-заказа сброшено повторно
   - Метка на карте перевалидирована
6. Заказать **другую категорию** (assault — 12000 RU). **Должно работать** (EC-3).

**Acceptance**: FR-004 ✓, EC-4 ✓.

### Сценарий C — save/load (FR-006)

1. Заказать 2-3 категории.
2. Сохраниться (F5).
3. Выйти в главное меню.
4. Загрузить сейв.
5. Проверить:
   - Активные заказы сохранились (открыть диалог → ветка "статус заказов" доступна)
   - Таймеры продолжаются с того места, где остановились
   - **DEV_MODE**: `pstor_dump_shustriy` показывает корректный state

**Acceptance**: SC-013 ✓, FR-006 ✓.

---

## 2. US-2 — Миграция Шустрого (P2)

**Cleanup**: новая игра.

### Сценарий A — миграция через freedom-диалог

1. Новая игра, дойти до АТП.
2. **Зачистить АТП** (убить всех бандитов в squad'ах атп-лагеря).
3. Проверить: info_portion `esc_kill_bandits_quest_kill` выдан Anthology автоматически.
   - **DEV_MODE console**: `info_active esc_kill_bandits_quest_kill` (или эквивалент)
4. Подойти к Шустрому. **Открыть диалог**.
5. Выбрать **"Эй, ты живой?..."** (freedom-диалог).
6. Phrase id=1 "Живой, сталкер..." → видимая опция **"Деревня нормальная. Ты свободен — иди."** (id=2, precondition can_open_freedom_dialog).
7. Выбрать.
8. Проверить:
   - info_portion `esc_shustryi_freed` выдан
   - **DEV_MODE log**: `[shustriy] migration triggered: captured → relocated`
   - ПДА-tip "Шустрый: спасибо, сталкер. Найду тебя в Деревне Новичков."
9. Подождать игровые ~15 минут.
10. Прийти в Деревню Новичков.
11. Проверить:
    - Шустрый стоит/сидит в заданной точке
    - Открыть диалог — доступны категории заказов (21-24)
    - **На АТП** Шустрого **нет**

**Acceptance**: SC-010 ✓, SC-011 ✓, SC-012 ✓, FR-010 ✓, FR-013 ✓.

### Сценарий B — без зачистки АТП freedom-диалог недоступен

1. Новая игра.
2. Дойти до АТП. **НЕ убивать бандитов**.
3. Подойти к Шустрому. Открыть диалог.
4. Проверить:
   - Видна ветка "Шустрый, есть дело..." (заказы доступны и до спасения)
   - **Ветка "Деревня нормальная. Ты свободен — иди."** (phrase id=2) **СКРЫТА** (precondition can_open_freedom_dialog → false из-за отсутствия info esc_kill_bandits_quest_kill)
5. Шустрый остаётся в плену.

**Acceptance**: AS-1 (US-2) ✓.

### Сценарий C — save/load до миграции

1. Зачистить АТП, **не** заходить в freedom-диалог.
2. Сохраниться.
3. Зайти в freedom-диалог → "Ты свободен" → миграция началась.
4. Загрузить сохранение (до диалога).
5. Проверить:
   - Шустрый снова в плену на АТП
   - info `esc_shustryi_freed` **не** выдан
   - pstor.state == "captured"

**Acceptance**: AS-5 (US-2) ✓.

---

## 3. US-3 — Квест на уникальное оружие (P3)

**Cleanup**: новая игра + миграция уже завершена (US-2 сценарий A).

### Сценарий A — полный happy path

1. Шустрый в Деревне Новичков. Открыть диалог.
2. Видимая опция: **"Слыхал, у тебя серьёзный заказ есть..."** (phrase 50).
3. Выбрать → phrase 51 → выбрать **"Договорились. Где конкретно искать?"** (phrase 52).
4. Проверить:
   - Задание "Шустрый: Спецзаказ" появилось в журнале ПДА
   - На карте Свалки появился маркер на quest_item
   - **DEV_MODE log**: `[shustriy] quest accepted, item spawned at garbage:<pos>`
5. Дойти до Свалки, найти маркер.
6. Подобрать `quest_item_shustryi_flash_v1`. Проверить:
   - Предмет в инвентаре
   - **Нельзя выкинуть** (quest_item=true)
7. Вернуться в Деревню Новичков, открыть диалог Шустрого.
8. Видимая опция: **"Принёс твою флешку."** (phrase 60).
9. Выбрать → phrase 61.
10. Проверить:
    - quest_item исчез из инвентаря
    - info `esc_shustryi_quest_item_delivered` выдан
    - Задание сменило описание на "Ожидай доставку"
    - **DEV_MODE log**: `[shustriy] quest item delivered, unique order created, deadline=<game-time+21600>`
11. Подождать 6 игровых часов (waste time).
12. Проверить:
    - ПДА-уведомление "Шустрый: твой спецзаказ готов. Координаты на ПДА."
    - На карте появилась метка на drop_box
13. Дойти до тайника, открыть, забрать `wpn_groza_unique_nimble_v1`.
14. Проверить:
    - Ствол в инвентаре, имеет имя "СПЕЦЗАКАЗ Шустрого: ОЦ-14"
    - info `esc_shustryi_quest_unique_completed` выдан
    - Задание помечено как complete (✓)
15. Вернуться к Шустрому. Расстрелять его.
16. Проверить: **Шустрый умирает** (invulnerable снят).

**Acceptance**: SC-020 ✓, SC-021 ✓, SC-022 ✓, SC-023 ✓, EC-1 ✓.

### Сценарий B — отказ от квеста

1. Из миграции. Открыть диалог Шустрого → phrase 50 → phrase 51 → выбрать **"Я не курьер. Найди другого."** (phrase 53).
2. Проверить:
   - info `esc_shustryi_quest_unique_declined` выдан
   - В диалоге phrase 50 больше **не доступна**; вместо неё видна phrase 80 ("больше связей нет")
3. Расстрелять Шустрого → **умирает** (invulnerable снят).

**Acceptance**: AS-5 (US-3) ✓ (вариант с decline вместо повторного reorder).

### Сценарий C — попытка убить Шустрого до завершения квеста

1. Миграция выполнена. Квест **не** принят.
2. Расстрелять Шустрого.
3. **Ожидание**: жив (invulnerable=true).
4. Принять квест.
5. Расстрелять.
6. **Ожидание**: жив.
7. Сдать quest_item.
8. Расстрелять.
9. **Ожидание**: жив (state=item_delivered, ещё не received).

**Acceptance**: EC-1 ✓, EC-7 косвенно через decline ✓.

### Сценарий D — EC-7 (убийство после сдачи item)

1. Сдать quest_item Шустрому (state=item_delivered).
2. Подождать 6 game-hours.
3. Не идти в тайник, вернуться к Шустрому. Расстрелять.
4. **Ожидание**: жив. info `esc_shustryi_quest_unique_completed` **ещё не выдан** (он выдаётся только при подборе из тайника).
5. Дойти до тайника, забрать unique.
6. Расстрелять.
7. **Ожидание**: умирает.

**Acceptance**: EC-7 ✓, R-5 / I-5 ✓.

---

## 4. Кросс-секционный smoke-test (SC-030, SC-031)

**Cleanup**: новая игра.

1. Выполнить полный путь:
   - Заказать 4 категории на АТП.
   - Подобрать все 4 тайника.
   - Зачистить АТП.
   - Freedom-диалог → миграция.
   - Принять US-3, забрать quest_item, сдать, дождаться, забрать unique.
2. Проверить:
   - 0 вылетов
   - Все info-portion'ы корректно выдавались
   - Все pstor-save/load работали без потери данных
3. Играть **10 часов реального времени** с активной F2.
4. **Acceptance**: SC-030 ✓ (0 вылетов), SC-031 ✓.

---

## 5. DEV_MODE команды

| Команда | Назначение |
|---------|-----------|
| `pstor_dump_shustriy` | Console-вывод pstor состояния |
| `force_migrate_shustriy` | Force переход в relocated state (skip dialog) |
| `force_quest_complete_shustriy` | Выдать info `esc_shustryi_quest_unique_completed` (тест EC-7) |
| `clear_all_orders` | Сброс активных заказов |

Все доступны **только** при `valera_config.DEV_MODE == true`. В релизной сборке отключаются.

---

## 6. Acceptance Sign-off Sheet

После прохождения всех сценариев заполнить:

```
=== F2 Manual Playtest Sign-off ===

US-1 (P1) Курьерская доставка:
[ ] SC-001 — 5/5 заказов получены через тайник, не в инвентарь
[ ] SC-002 — Среднее время доставки ≈ 1 game-hour (±5 min)
[ ] SC-003 — Тайники не пропадают через 5 game-hours
[ ] SC-004 — Тайник достижим за ≤5 min пешком

US-2 (P2) Миграция:
[ ] SC-010 — Migration completes within 15 game-minutes
[ ] SC-011 — Trade dialog works identically post-migration
[ ] SC-012 — No clones on АТП post-migration
[ ] SC-013 — Save/load preserves Шустрый state

US-3 (P3) Уникальный ствол:
[ ] SC-020 — Quest completable within 60 real-time minutes
[ ] SC-021 — PDA journal up-to-date at each stage
[ ] SC-022 — Unique weapon visually distinct
[ ] SC-023 — Invulnerable removed at quest completion/decline

Cross-cutting:
[ ] SC-030 — 0 crashes over 10 real-time hours
[ ] SC-031 — All 30 SC simultaneously valid

Tester: _____________________   Date: __________
```
