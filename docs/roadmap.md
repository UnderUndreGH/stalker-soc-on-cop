# S.T.A.L.K.E.R. SoC 1.2 — Master Roadmap

> **Project**: Перенос сюжета Shadow of Chernobyl на современный движок (Anomaly + Anthology) с UI-гибридом ЧН+ТЧ+ЗП.
> **Codename**: SoC 1.2 (директория мода: `Z_SoC_1.2_Dev`)
> **Persona/Lead**: Валера (Digital Plumber)
> **Last updated**: 2026-05-16
> **Source ТЗ**: оригинальные docx-черновики заказчика (см. §11)

---

## 0. TL;DR

Берём готовый каркас (**Anomaly 1.5.3 + Anthology 2.0** в Mod Organizer 2) → накатываем оверлей `Z_SoC_1.2_Dev/` → реализуем:
1. UI-гибрид (ЧН-инвентарь, кастомные полоски HUD, урезанный КПК) — **по 23 мокапам заказчика**
2. Защита квестовых NPC (Лис/Проводник/Бес — invulnerable до завершения квестов)
3. Шустрый 2.0 (диалог + торговля + квест на универсальное оружие)
4. Перенос сюжетной линии ТЧ через Anthology-ассеты
5. Война группировок с сюжетной защитой (Warfare A-Life Overhaul)
6. Проводники / fast travel с тарификацией
7. Артефакты и аномальные поля на ТЧ-картах

**Не лезем в .db архивы**, **не пишем движок с нуля**, **не правим чужие моды**.

---

## 1. Технологический стек (зафиксирован)

| Слой | Что | Где лежит | В git? | Трогаем? |
|------|-----|-----------|--------|----------|
| **Engine** | Anomaly 1.5.3 (Monolith x64) | `Anomaly-1.5.3-Full/` (17 GB) | ❌ Игнорируется | ❌ Никогда |
| **Story base** | A.N.T.H.O.L.O.G.Y 2.0 | `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/` (102 GB) | ❌ Игнорируется | ❌ Только читаем для референса |
| **Mod manager** | Mod Organizer 2 | `A.N.T.H.O.L.O.G.Y_2.0/` | ❌ Игнорируется | ❌ Конфигурим, не правим |
| **Наш мод (исходник)** | Z_SoC_1.2_Dev | [`mods-source/Z_SoC_1.2_Dev/`](../mods-source/Z_SoC_1.2_Dev/) | ✅ **Версионируется** | ✅ **Только тут пишем** |
| **Наш мод (для MO2)** | junction → mods-source | `A.N.T.H.O.L.O.G.Y_2.0/mods/Z_SoC_1.2_Dev/` (NTFS Junction) | ❌ Игнорируется (как сама A.N.T.H.O.L.O.G.Y_2.0) | ⚠ Не правим через junction — git не увидит |
| **Аддоны (зависимости)** | [BS], [COM], [DBG]... | `A.N.T.H.O.L.O.G.Y_2.0/mods/[XXX] *` | ❌ Игнорируется | ⚠ Только конфиги в МСМ |

### 1.1 Архитектура версионирования (Junction-pattern)

```
stalker-soc-on-cop/                              ← git root
├── mods-source/Z_SoC_1.2_Dev/                   ← реальные файлы, в git
│   └── gamedata/...
├── A.N.T.H.O.L.O.G.Y_2.0/                       ← MO2 инстанс (gitignored)
│   └── mods/
│       ├── [ANT] A.N.T.H.O.L.O.G.Y 2.0/         ← база (gitignored)
│       └── Z_SoC_1.2_Dev/  ───junction──→  /mods-source/Z_SoC_1.2_Dev/
└── Anomaly-1.5.3-Full/                          ← движок (gitignored)
```

**Зачем junction:**
- MO2 видит `A.N.T.H.O.L.O.G.Y_2.0/mods/Z_SoC_1.2_Dev/` как обычную папку → грузит мод
- Git видит реальные файлы в `mods-source/Z_SoC_1.2_Dev/` → версионирует, диффит, откатывает
- Переключение веток в git автоматически меняет содержимое мода в MO2 (через симлинк)
- 119 GB игровых ресурсов не засирают git

**Создание junction (если когда-то надо пересоздать):**
```powershell
New-Item -ItemType Junction `
  -Path "A.N.T.H.O.L.O.G.Y_2.0\mods\Z_SoC_1.2_Dev" `
  -Value "D:\путь\к\stalker-soc-on-cop\mods-source\Z_SoC_1.2_Dev"
```

### 1.2 База — решение зафиксировано

В исходном ТЗ заказчик указал ЗП 1.6.02 + Stason174. **Подтверждённое решение** (заказчик согласовал 2026-05-16): база = **Anomaly 1.5.3 + Anthology 2.0**. Причины:
- 32-битный ЗП не тянет масштаб (память, A-Life, Warfare с 16 локациями)
- Anthology уже содержит готовые порты сюжетов ТЧ/ЧН/ЗП
- Все механики ЧН+ЗП доступны из коробки

Карты Stason174 — селективно: только визуальные изюминки ("разрушенная база на Кордоне", "сталкерская база за мостом") накладываются на стабильную геометрию Anomaly.

---

## 2. Что уже сделано (Z_SoC_1.2_Dev)

| Компонент | Файл | Статус |
|-----------|------|--------|
| **Debug ping** | [`mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_debug.script`](../mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_debug.script) | ✅ Работает |
| **HUD 4-bar** | [`mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_protector.script`](../mods-source/Z_SoC_1.2_Dev/gamedata/scripts/valera_protector.script) | ✅ HP/ARM/PWR/RAD в правом нижнем углу |
| **Nimble dialog** | [`mods-source/Z_SoC_1.2_Dev/gamedata/configs/gameplay/dialogs_escape_nimble.xml`](../mods-source/Z_SoC_1.2_Dev/gamedata/configs/gameplay/dialogs_escape_nimble.xml) | ✅ Дерево заказов |
| **Nimble logic** | [`mods-source/Z_SoC_1.2_Dev/gamedata/scripts/shustriy.script`](../mods-source/Z_SoC_1.2_Dev/gamedata/scripts/shustriy.script) | ✅ F2: delivery через тайник + ПДА, миграция, квест |
| **Dialog reg** | [`mods-source/Z_SoC_1.2_Dev/gamedata/configs/system.ltx:92`](../mods-source/Z_SoC_1.2_Dev/gamedata/configs/system.ltx) | ✅ Зарегистрирован |

### Блокеры в текущем коде

| Проблема | Severity | Статус |
|----------|----------|--------|
| `character_desc_soc_escape.xml` отсутствует — есть только `.backup` → диалог Шустрого не привязан к NPC | 🔴 BLOCKER | ✅ F0: восстановлен + зарегистрирован в system.ltx + добавлен `<actor_dialog>escape_nimble_order</actor_dialog>` Шустрому |
| `slot_active_7 = false` (outfit) и `slot_active_9 = false` (detector) в нашем `system.ltx` | 🟡 | ⏸ Перенесено в Q11 (вероятно намеренная настройка под F3b) |
| `valera_debug.script` шумит на каждый старт — прод-код в дебаге | 🟡 | ✅ F0: обёрнут через `valera_config.DEV_MODE` (по умолчанию false) |
| `hud_soc.script.backup` мусором в `scripts/` | 🟢 | ✅ F0: перенесён в `_backup/scripts/` |
| `shustriy.script` спавнит ствол через `db.actor` напрямую (нет курьера/тайника) | 🟡 | ✅ F2: переписан — доставка через `inventory_box` + ПДА-уведомление + drop-spot |

---

## 3. Карта фич (Feature Roadmap) — обновлено с учётом ТЗ

### Phase 0 — Pre-flight

| ID | Фича | Сложность | Цель |
|----|------|-----------|------|
| **F0** | Cleanup существующего | **S** (1д) | Перенести `.backup` в `_backup/`, восстановить `character_desc_soc_escape.xml`, починить `slot_active_*`, добавить `DEV_MODE` флаг, удалить `hud_soc.script.backup` |

### Phase 1 — NPC Survival (фундамент сюжета)

| ID | Фича | Сложность | Зависит от | Цель |
|----|------|-----------|-----------|------|
| **F1** | Защита квестовиков (invulnerable logic) | **S** (4-6ч после quick-scan) | F0 | **Amended 2026-05-17**: scope сжат 7→4 NPC (Лис, Фанат, Шустрый, Толик — DLTX patches). Крот уже защищён в Anthology (SKIP). ~~Проводник + Бес НЕ существуют в Anthology, перенесены в F6.~~ **Correction 2026-05-20**: Бес УЖЕ существует as `gar_hellcar` (internal name) — F1 quick-scan grep'ал only `gar_bes` and missed cp1251 display name. F6 cancelled. Подробности в [`specs/001-npc-invulnerable/plan.md`](../specs/001-npc-invulnerable/plan.md) + [`specs/005-guides-fast-travel/spec.md`](../specs/005-guides-fast-travel/spec.md) §0.5. |

### Phase 2 — Шустрый и торговля

| ID | Фича | Сложность | Зависит от | Цель |
|----|------|-----------|-----------|------|
| **F2** | Шустрый 2.0 | **M** (3-5д) | F0, F1 | ✅ **Complete** (2026-05-18). Переписан спавн через курьерские тайники (`inventory_box` + ПДА), миграция Шустрого с АТП в Деревню Новичков, квест на уникальное оружие (`wpn_groza_unique_nimble_v1`). См. [`specs/002-nimble-trader-2/`](../specs/002-nimble-trader-2/). |

### Phase 3 — UI-гибрид (разделён по ТЗ заказчика)

> 📁 **Все мокапы**: [`docs/ui-mockups/image1..23.jpeg`](ui-mockups/) — извлечены из docx заказчика

| ID | Фича | Сложность | Зависит от | Цель |
|----|------|-----------|-----------|------|
| **F3a** | HUD-полосы (стиль "Исполнитель желаний") | **S** (1-2д) | F0 | ✅ **Complete** (2026-05-19). Реализован 4-bar HUD (HP/Броня/Стамина/Радиация) с гибридной анимацией, адаптивным позиционированием и защитой от edge cases. См. [`specs/003-hud-bars-csstyle/`](../specs/003-hud-bars-csstyle/). |
| **F3b** | Инвентарь гибрид (ЧН+ЗП) | **L** (1-2 нед) | F0 | Полная переверстка `actor_menu.xml`: верх-центр (оружие/броня/контейнеры артефактов/quick-аптечка/quick-бинт/детектор), низ-центр (энергия/здоровье/радиация), справа (рюкзак), верх-справа (фото/деньги/группировка), лево (часы/карта), низ-справа (вес). Цвет — синий ЧН с непрозрачными деталями ТЧ. См. мокапы [`image1-7.jpeg`](ui-mockups/) |
| **F3c** | КПК — урезание и кастомизация | **M** (1 нед) | F0 | Оставить только 4 вкладки: Задачи / Война группировок (скрыта до вступления в Долг/Свобода) / Статистика (фото+ранг+группировка+репутация ГГ, список фракций с силой и логотипами, классическая ЗП-статистика) / История сообщений. Карта показывает персонажей как в ЧН. См. мокапы [`image8-11.jpeg`](ui-mockups/) |
| **F3d** | Иконки повреждений ТЧ-стиля | **M** (3-5д) | F0 | Кровотечение, пси-атака, ожог, электроожог, состояние брони/оружия, радиация — иконки с цветовой градацией (зелёный→оранжевый→красный). См. мокапы [`image16-21.jpeg`](ui-mockups/) |
| **F3e** | Предупреждения (центр экрана) | **S** (1-2д) | F0 | Истощение и перегруз — по центру. См. мокапы [`image22-23.jpeg`](ui-mockups/) |

### Phase 4 — Сюжет

| ID | Фича | Сложность | Зависит от | Цель |
|----|------|-----------|-----------|------|
| **F4** | Адаптация сюжета ТЧ | **XL** (2-4 нед) | F1, F2 | ✅ **Complete** (2026-05-19). Critical path Сидорович→ЧАЭС playable, 7 endings, 5 NPC protected, soc_compat shim для 9 ТЧ-функций. |

### Phase 5 — Симуляция и логистика

| ID | Фича | Сложность | Зависит от | Цель |
|----|------|-----------|-----------|------|
| **F5** | Warfare с сюжетной защитой (story-gated progressive unlock) | **M-L** (3-7д after baseline check 2026-05-20) | F4 | **Scope refined 2026-05-20**: применили new Principle IX (Baseline Reality Check) → Anthology УЖЕ имеет warfare system (`warfare_levels.script` 309 LOC) + sim_avail infrastructure (88 level configs) + faction war mechanics + `is_warfare` condition. F5 truly new работа: (a) DLTX-patches `mod_simulation_objects_props_<level>.ltx` для ~10-12 story-critical smart_terrains (sim_avail=false до milestone), (b) Lua orchestrator `warfare_story_gates.script` (~120-150 LOC) — `actor_on_info_portion` callback mapping info_portion → warfare region unlock (например, прошёл X-18 → Тёмная Долина становится warfare-active). См. [`specs/005-warfare-story-gated/spec.md`](../specs/005-warfare-story-gated/spec.md) §0 Baseline Reality Check для full evidence. |
| **F6** | ~~Проводники / Fast Travel + создание Беса~~ | ~~L~~ | ~~F4~~ | ❌ **CANCELLED 2026-05-20** — feature redundant. F6 spec premise empirically FALSE: filesystem grep of Anthology 2.0 (2026-05-20) показал что "Бес" уже существует under internal name `gar_hellcar` (25 файлов: full character_desc + 45-phrase dialog + quest "defence of Garbage from bandit ambush" + squad + smart_terrain + voice + map markers). Travel system covered by Anthology native `tasks_guide.script` (1000 RU per trip, 14 locations, F4-confirmed). F1 historical claim "Бес НЕ существует" — incorrect; quick-scan grep'ал only internal name `gar_bes`, missed cp1251 display-name "Бес" in `[ANT]/configs/text/rus/st_dialogs_soc_garbage.xml` (30 refs) + `[ANT]/configs/text/rus/st_characters_soc.xml`. See [`specs/005-guides-fast-travel/spec.md`](../specs/005-guides-fast-travel/spec.md) §0.5 KILL RATIONALE для full evidence chain + lessons learned (anti-pattern: single-axis grep на existence of named entity). |
| **F7** | Артефакты + аномальные поля на ТЧ-картах | **L** (1-2 нед) | F0 | На картах Кордон/Свалка/Агропром расставить `zone_field_*` для работы детекторов. Контейнеры артефактов — опционально через MCM |

### Phase 6 — Опционально

| ID | Фича | Сложность | Цель |
|----|------|-----------|------|
| **F11** | Классическое меню ТЧ (опция) | **S** (1-2д) | Опциональное переключение в настройках на классический внешний вид главного меню ТЧ |
| **F12** | Адаптация музыки и звуков ТЧ | **M** (3-5д) | Перенос саундтрека и эффектов из ТЧ в нужные локации |

### Phase 7 — Опрессовка

| ID | Задача | Цель |
|----|--------|------|
| **F8** | E2E прохождение | 3 полные игры по сюжету, ловля регрессий, проверка стабильности FPS (≥30 на минималках — критерий приёмки ТЗ) |

---

## 4. Граф зависимостей

```mermaid
graph TD
    F0[F0: Cleanup]
    F1[F1: NPC Invulnerable]
    F2[F2: Шустрый 2.0]
    F3a[F3a: HUD-полосы]
    F3b[F3b: Инвентарь]
    F3c[F3c: КПК]
    F3d[F3d: Damage icons]
    F3e[F3e: Warnings]
    F4[F4: Сюжет ТЧ]
    F5[F5: Warfare]
    F6[F6: Проводники]
    F7[F7: Артефакты + поля]
    F8[F8: E2E тест]
    F11[F11: Меню ТЧ опт]
    F12[F12: Звук ТЧ]

    F0 --> F1
    F0 --> F3a
    F0 --> F3b
    F0 --> F3c
    F0 --> F3d
    F0 --> F3e
    F0 --> F7
    F0 --> F11
    F0 --> F12
    F1 --> F2
    F1 --> F4
    F2 --> F4
    F4 --> F5
    F4 --> F6
    F3a --> F8
    F3b --> F8
    F3c --> F8
    F3d --> F8
    F3e --> F8
    F5 --> F8
    F6 --> F8
    F7 --> F8

    style F0 fill:#ff6b6b,color:#fff
    style F1 fill:#ffa94d,color:#000
    style F2 fill:#ffd43b,color:#000
    style F3a fill:#69db7c,color:#000
    style F3b fill:#69db7c,color:#000
    style F3c fill:#69db7c,color:#000
    style F3d fill:#69db7c,color:#000
    style F3e fill:#69db7c,color:#000
    style F4 fill:#4dabf7,color:#fff
    style F5 fill:#9775fa,color:#fff
    style F6 fill:#9775fa,color:#fff
    style F7 fill:#9775fa,color:#fff
    style F8 fill:#868e96,color:#fff
    style F11 fill:#dee2e6,color:#000
    style F12 fill:#dee2e6,color:#000
```

**Параллельные ветки** (могут идти одновременно после F0):
- UI: F3a, F3b, F3c, F3d, F3e (но F3b большая — съест неделю-две)
- Сюжет: F1 → F2 → F4 → {F5, F6}
- Артефакты: F7

---

## 5. Карта механик из ТЗ → где реализованы

ТЗ заказчика требует механики из ЧН и ЗП. Большинство **уже есть в Anomaly из коробки**:

### 5.1 Из Clear Sky (через Anomaly)

| Механика из ТЗ | Где в Anomaly | Что нам делать |
|----------------|---------------|----------------|
| Война фракций / захват точек | Warfare mode | F5: настроить + сюжетная защита |
| Ремонт у механиков | Mechanic dialogs | F4: добавить техников в ТЧ-локациях (Волк, Петренко) |
| Артефакты + детекторы | Anomaly artefact system | F7: расставить зоны на ТЧ-картах |
| Система ранений (кровотечение/ожог) | Anomaly damage system | F3d: визуализация иконками ТЧ-стиля |
| Динамическая погода | Anomaly weather | ✅ Из коробки, проверить настройки |

### 5.2 Из Call of Pripyat (через Anomaly)

| Механика из ТЗ | Где в Anomaly | Что нам делать |
|----------------|---------------|----------------|
| Сон и выносливость | Anomaly stamina system | ✅ Из коробки |
| Улучшенный ИИ | Mod Pack AI | ✅ Из коробки, проверить настройки |
| Детекторы аномалий | Anomaly detectors | ✅ Из коробки (F7 — настройка полей) |
| Уникальные мутанты (Бурер, Химера, Псевдогигант) | Anomaly mutants | ✅ Из коробки, проверить spawn в ТЧ-картах |
| Динамические цены, торговля | Anomaly trade | F2: настройка для Шустрого |

**Вывод:** 70% механик ТЗ уже работают благодаря выбору Anomaly как базы. Наша работа = **точечная настройка и интеграция с сюжетом ТЧ**.

---

## 6. Технические риски и митигации

| Риск | Вероятность | Удар | Митигация |
|------|-------------|------|-----------|
| Конфликт скриптов с другими `[XXX]` модами в MO2 | 🔴 Высокая | 🔴 Вылеты | Префикс `Z_` = последний в загрузке → перезаписываем всё. Тестировать с минимальным набором аддонов |
| Потеря сейвов (Net-packet corruption) | 🟡 Средняя | 🔴 Игра неиграбельна | Использовать `pda.script` из Anthology, не плодить кастомные packet-данные |
| Лис/Проводник дохнут до игрока | 🔴 Высокая | 🔴 Сюжет блочится | F1 решает |
| Warfare ломает сюжет | 🔴 Высокая | 🟡 | F5: `sim_avail = false` + сюжетная защита |
| `character_desc_*` коллизии с Anthology | 🟡 Средняя | 🟡 Дубли NPC | Override через partial XML |
| UI ломается на 21:9 | 🟡 Средняя | 🟢 | Тестировать на 16:9, 16:10, 21:9 |
| `attempt to call global 'xxx'` от ТЧ-скриптов | 🔴 Высокая | 🔴 Вылет | F4: `soc_compat.script` — прокладка |
| Заказчик настаивает на ванильном ЗП 1.6.02 | 🟡 Средняя | 🔴 Проект non-feasible | Q1: обосновать переход на Anomaly заказчику с показом результатов F0-F2 |
| Мокапы UI требуют нестандартных скриптовых решений (мини-карта в инвентаре) | 🔴 Высокая | 🟡 | F3b — разбить на milestone'ы, сначала каркас, потом мини-карта |

---

## 7. Открытые вопросы для заказчика

| # | Вопрос | Зачем |
|---|--------|-------|
| ~~Q1~~ | ~~Подтвердить смену базы на Anomaly+Anthology~~ | ✅ **ЗАКРЫТО 2026-05-16** — заказчик подтвердил |
| **Q2** | Карты — берём из Anomaly/Anthology или гибрид с stason174 (визуальные изюминки)? | От ответа зависит F4 объём |
| **Q3** | Уровень динамики Warfare — с момента старта по всему миру или поэтапная разблокировка по сюжету? | Влияет на сложность F5 |
| **Q4** | Цвет полоски Пси-здоровья в HUD — четвёртый слот (но он занят радиацией) или пятая полоска? | F3a |
| ~~Q5~~ | ~~Цена Проводников — фиксированная или динамическая? Завязка на расстояние или зоны?~~ | ✅ **ЗАКРЫТО 2026-05-20** — Anthology native fixed 1000 RU (`tasks_guide.script` stdzarplata); F6 cancelled (Бес уже существует как `gar_hellcar`) |
| **Q6** | Универсальное оружие Шустрого — кастомная моделька с нуля или использовать существующий `wpn_*_nimble` пак? | F2 объём: +1-2 недели если кастомная модель |
| **Q7** | Геометрия Кордона — расширенная (как в ЧН/CoC с базой за мостом) или строго ТЧ-каноничная? | Влияет на катсцены и квесты F4 |
| **Q8** | Опциональные фичи (F11 меню ТЧ, F12 звук ТЧ) — включать в первую версию или отложить на v1.3? | Влияет на сроки |
| **Q9** | Контейнеры артефактов — обязательно (как в Anomaly) или опционально через MCM? | F7 |
| **Q10** | Локализация — только русский (как в ТЗ) или сразу с английским задилом? | F4 и F8 |
| **Q11** | В `system.ltx` нашего мода `slot_active_7 = false` (outfit) и `slot_active_9 = false` (detector). Это намеренная архитектура под гибридный UI (F3b) или незакрытое изменение? | F0 не трогал эти настройки. Зависит от F3b — если есть план "outfit через кастомный слот" — оставляем; иначе включаем. |

---

## 8. Принципы разработки (constitution)

1. **Только в Z_SoC_1.2_Dev**: никаких правок в `[ANT]`, `[BS]`, и т.д.
2. **Бэкапы — вне gamedata**: `.backup` файлы в `_backup/` рядом с `gamedata/` (MO2 не подгружает).
3. **DEV_MODE флаг**: все дебаг-скрипты обёрнуты `if DEV_MODE then`. Константа в `valera_config.script`.
4. **Спавн предметов через лор**: курьер, тайник, ПДА-сообщение — всегда есть нарративная обёртка.
5. **Один speckit.start = одна фича = один worktree**.
6. **Тестирование = новая игра**: каждая F-фича имеет acceptance criterion "запускается новая игра, доходит до checkpoint X".
7. **Логи >>> предположения**: при вылете — лог из `_appdata_/logs/`, не догадки.
8. **Мокапы — закон**: для F3* — точное следование 23-м мокапам заказчика. Если что-то нельзя реализовать на движке — поднимаем `Q*` вопрос, не отсебятим.

---

## 9. Рекомендуемый порядок выполнения

```
СПРИНТ 1 (1 неделя): Фундамент
  → /speckit.start cleanup-z-soc-dev      (F0)
  → /speckit.start npc-invulnerable        (F1)

СПРИНТ 2-3 (2-3 недели): Параллельно UI + Шустрый
  ║ UI ветка:
  → /speckit.start hud-bars-csstyle        (F3a)  ← быстрая, доделка
  → /speckit.start damage-icons-soc        (F3d)
  → /speckit.start warnings-center         (F3e)
  ║ Шустрый ветка:
  → /speckit.start nimble-trader-2         (F2)

СПРИНТ 4-5 (2-3 недели): Большой UI
  → /speckit.start hybrid-inventory        (F3b)  ← самая объёмная UI
  → /speckit.start pda-rework              (F3c)

СПРИНТ 6-9 (3-4 недели): Сюжет
  → /speckit.start soc-storyline-port      (F4)   ← XL

СПРИНТ 10-11 (2 недели): Симуляция
  → branch rename 005-guides-fast-travel → 005-warfare-story-gated (F5 in-progress 2026-05-20)
  → ~~/speckit.start guides-fast-travel~~ — F6 cancelled 2026-05-20 (Бес уже в Anthology)
  → /speckit.start artifacts-zones-soc     (F7)

СПРИНТ 12 (1 неделя): Опрессовка
  → E2E + bugfixes (F8)

ОПЦИОНАЛЬНО (можно после релиза v1.0):
  → /speckit.start classic-tch-menu        (F11)
  → /speckit.start sound-tch-adaptation    (F12)
```

**Итого**: ~12 недель чистой разработки одним разработчиком. С параллельным выполнением через SpecKit-агентов → 8-10 недель.

---

## 10. Контрольный лист релиза v1.0

- [ ] F0: Z_SoC_1.2_Dev почищен, никакого мусора
- [ ] F1: Лис, ~~Проводник~~, ~~Бес~~, ~~Крот~~ выживают до конца своих квестов (Проводник/Бес/Крот уже Anthology native — Бес = `gar_hellcar`, Крот pre-protected, Проводник через `tasks_guide.script`)
- [x] F2: У Шустрого можно заказать ствол → курьер приносит → лор соблюдён
- [ ] F3a-e: UI соответствует мокапам заказчика, работает 16:9/16:10/21:9
- [x] F4: Сюжет ТЧ проходим от Сидоровича до ЧАЭС без вылетов
- [ ] F5: Warfare идёт фоном, сюжетные базы не падают
- [x] ~~F6: Проводники доступны после спасения, fast travel с тарификацией~~ ✅ **CANCELLED 2026-05-20** — Anthology native (`tasks_guide.script` 1000 RU/trip 14 locations) + Бес уже existing (`gar_hellcar` 25-file integration) closes scope
- [ ] F7: На Кордоне можно искать артефакты с детектором
- [ ] **FPS ≥30 на минимальных настройках** (критерий приёмки из ТЗ)
- [ ] F8: 3 полных прохождения без критических багов

---

## 11. Исходные материалы

### От заказчика (черновики ТЗ)
- **ТЗ-Черновое.docx** — основной перечень требований (база, локации, механики, критерии приёмки). Скопирован в [`docs/Обсуждение требований и плана мода.md`](Обсуждение требований и плана мода.md) (раздел 5.1, 6.1)
- **Основное-черновик.docx** — детальная спецификация UI/HUD/инвентаря/КПК с 23 мокапами. Мокапы извлечены в [`docs/ui-mockups/`](ui-mockups/)

### Ресёрчевые отчёты (мои предварительные исследования)
- [`План разработки мода Сталкер_ ТЧ в ЗП.md`](План разработки мода Сталкер_ ТЧ в ЗП.md) — план Валеры
- [`Планирование разработки мода S.T.A.L.K.E.R.md`](Планирование разработки мода S.T.A.L.K.E.R.md) — углублённый
- [`Обсуждение требований и плана мода.md`](Обсуждение требований и плана мода.md) — критический разбор

### Инфраструктура
- [`.claude/commands/speckit.start.md`](../.claude/commands/speckit.start.md) — канонический вход для каждой фичи
- [`A.N.T.H.O.L.O.G.Y_2.0/mods/Z_SoC_1.2_Dev/`](../A.N.T.H.O.L.O.G.Y_2.0/mods/Z_SoC_1.2_Dev/) — рабочая папка мода

---

> "План есть. Инструменты есть. Главное — руки из плеч и почаще делать бэкапы." — Валера
