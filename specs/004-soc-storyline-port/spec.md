# Feature Specification: F4 — Адаптация сюжета Shadow of Chernobyl

**Feature ID**: F4 (см. [`docs/roadmap.md`](../../docs/roadmap.md) §3 Phase 4)
**Feature Branch**: `004-soc-storyline-port`
**Created**: 2026-05-19
**Status**: ✅ Ready for `/speckit.plan` — все 4 clarifications разрешены (Q1=A, Q2=A, Q3=B, Q4=A)
**Input**: User description: "F4: Адаптация сюжета Shadow of Chernobyl — перенос 16 локаций, soc_compat.script прокладка, story_id миграция, ветки концовок"

---

## 0. Overview

F4 — **сюжетный кор мода SoC 1.2**: канон Shadow of Chernobyl (Меченый → Стрелок → ЧАЭС → 7 концовок) запускается на движке Anomaly 1.5.3 + Anthology 2.0. Это **XL-фича (2-4 недели чистой разработки)**, объединяющая четыре независимых среза:

1. **Critical path** — игрок проходит главную сюжетную линию ТЧ от пробуждения у Сидоровича до финала на ЧАЭС/Саркофаге без вылетов.
2. **`soc_compat.script` shim layer** — Lua-прокладка (далее канонически — **shim**) для ТЧ-функций (`give_info`/`disable_info`/`actor`-vars и т.п.), которые в ЗП/Anomaly API имеют другую сигнатуру или отсутствуют.
3. **Локации и переходы** — все 16 ТЧ-карт (Кордон, Свалка, Агропром, Подземелья Агропрома, Тёмная Долина, X18, Бар, Дикая Территория, Янтарь, X16, Радар, X10, Припять, ЧАЭС, Армсклады, Саркофаг) доступны через корректные переходы.
4. **Story IDs + ветки концовок** — миграция ТЧ-Story IDs (Стрелок, Доктор, Сахаров, Призрак, Гид и т.д.) и поддержка концовок (минимум default + Monolith, остальные 5 — opt-in).

Anthology 2.0 уже содержит **готовые порты ассетов ТЧ** (карты + character_desc + диалоги). Наша задача — **интеграция и доводка**, не написание сюжета с нуля. Большинство механик (Warfare защита, Faction wars, артефакты, мутанты) уже работают через Anomaly из коробки или закроются F5/F6/F7.

Фича прямо опирается на F0 (cleanup), F1 (NPC invulnerable — гарантия выживания Лиса/Шустрого/Толика/Фаната до конца их квестов) и F2 (Шустрый 2.0 — лор-обёртка торговца). F3a уже завершён (HUD). F3b/c/d/e — параллельная UI-ветка, **не блокирует** F4.

---

## 1. Background

### Почему "адаптация", не "порт"

Anthology 2.0 — готовый порт ТЧ на Anomaly. Карты, NPC, диалоги, квесты — **уже в `[ANT]/gamedata/`**. F4 — это не написание ТЧ сюжета, а **обёртка вокруг Anthology-портa** под наш мод:

- Активация конкретных info_portion'ов на нужных триггерах (старт у Сидоровича, спавн PDA Стрелка, и т.д.).
- Исправление ТЧ-specific lua-вызовов через `soc_compat.script` (Anthology unify-ит API, но не везде — есть legacy ТЧ-скрипты которые могут крашить).
- Привязка наших F1/F2 NPC (Шустрый, Толик, Фанат, Лис) к story_id миграции.
- Поддержка **концовок**: ТЧ имеет 7 endings (3 "wishmaster" + 4 "true endings" через скрытые info_portion'ы); Anthology порт может оставить только default — нам нужно проверить и доделать недостающие.

### Архитектура зависимостей

```text
F1 (NPC invulnerable) ─┐
                       ├─→ F4 (Сюжет ТЧ) ─→ F5 (Warfare with story protection)
F2 (Шустрый 2.0)    ───┘                ─→ F6 (Проводники + Бес)
                                        ─→ F8 (E2E проход сюжета)
F0 (Cleanup) ──────→ всё выше
```

F4 разблокирует F5/F6/F7/F8 — финальную часть проекта. Без F4 невозможно сделать E2E приёмочное прохождение.

### Что **не** в scope F4

- **UI-фичи** (F3b инвентарь, F3c КПК, F3d damage icons, F3e warnings) — отдельные feature-ветки, идут параллельно.
- **Warfare-настройка** (F5) — войны фракций включаются только после прохождения сюжета.
- **Проводники / fast travel** (F6) — отдельная фича.
- **Артефакты на ТЧ-картах** (F7) — отдельная фича.
- **Кастомные модели оружия / NPC** — используем Anthology ассеты.
- **Локализация на английский** (Q10 из roadmap) — пока только русский.
- **Сейв-совместимость с ванильным ТЧ** — не поддерживаем, мод требует новой игры (§8 п.6).

---

## Glossary

(Added 2026-05-19 to close GLM-F8 finding.)

- **Soft-lock**: game state where player cannot progress дальше в сюжете, но engine продолжает работать (no crash). Пример: invulnerable NPC blocks key quest, или missing info_portion prevents next stage trigger. F4 success criteria SC-003 = "0 soft-locks в US-1 playthrough".
- **shim** (canonical term, prev. "прокладка"): Lua-функция в `soc_compat.script` которая реализует legacy ТЧ-сигнатуру через forward в Anomaly API или stub no-op.
- **DLTX (Dynamic LTX)**: Anomaly extension to X-Ray engine ini-parser. Файлы с префиксом `mod_*.ltx` и operator-syntax (`!override`, `+append`) в section headers auto-merge в global config tree без manual `system.ltx` includes.
- **Story ID**: stable numeric identifier (engine-level) для NPC/items/anchors, persisted через save/load via `xr_logic.story_obj_by_id(id)` lookup.
- **info_portion**: engine-managed boolean flag (true/false per actor), используется для quest progression triggers и state queries (`db.actor:has_info(id)`).

---

## Clarifications

### Session 2026-05-19

- Q: Откуда берём геометрию/визуал для 16 ТЧ-локаций (Anomaly/Anthology-only vs гибрид со Stason174)? → **A: Anomaly/Anthology only** — стандартные карты Anthology, никаких Stason174-визуальных элементов в v1.0 (откладывается на v1.1). Закреплено в FR-040. Roadmap Q2 → resolved.
- Q: Геометрия Кордона — расширенная (Anomaly/Anthology с базой за мостом, расширенный блокпост) vs строго ТЧ-каноничная? → **A: Расширенная** — Anthology baseline уже расширенный, откат потребует disabling кучи Anthology-features. Минорная адаптация ТЧ-катсцен под новую геометрию приемлема. Закреплено в FR-050. Roadmap Q7 → resolved.
- Q: Scope концовок — только default+Monolith vs все 7 канонических ТЧ-эндингов? → **B: Все 7 канонических** (Богатство/Бессмертие/Прозрение/Зеркало Wishmaster + Monolith + True Strelok + default). +2-3 дня timeline для US-5; тестирование ускоряется через `force_ending <name>` DEV-команду. Закреплено в FR-070, добавлен FR-062, SC-042 теперь unconditional.
- Q: Как story-protect F4 ключевых NPC (Сидорович/Барин/Сахаров/Стрелок/Доктор) до завершения их квестов? → **A: Extend F1 invulnerable roster** — DLTX-patches на logic-секции каждого NPC с `invulnerable = {+<quest_done_info>} false, true` semantics. F1 infrastructure готова, predictable scope (~1-2 dev days). Закреплено в FR-035, EC-1, EC-7.

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Critical path: Сидорович → ЧАЭС (Priority: P1) 🎯 MVP

Игрок запускает новую игру, спавнится в палатке Сидоровича на Кордоне (классическая ТЧ-точка старта). Сидорович даёт первый квест ("Принеси PDA от мёртвого сталкера"). Игрок проходит главную сюжетную ветку Меченого: восстановление памяти → поиск Стрелка → X18 → X16 (Выжигатель мозгов отключен) → Радар → Припять → ЧАЭС → Саркофаг → финал (минимум default ending — "Wishmaster ложное желание"). **Игра проходима от старта до титров без вылетов**, без необходимости активации DEV_MODE команд для обхода багов.

**Why this priority**: Это **главный приёмочный критерий мода** (§10 release checklist: "Сюжет ТЧ проходим от Сидоровича до ЧАЭС без вылетов"). Без P1 проекта не существует — все остальные фичи (F3b UI, F5 Warfare, F6 проводники) обслуживают этот критический путь. MVP F4 — это **закрытие основного обязательства перед заказчиком**.

**Independent Test**: Один полный playthrough от 12 до 20 часов реального геймплея. Начало — новая игра, дефолтные настройки, 16:9 1920×1080. Финиш — экран с финальным роликом или текстом "Конец игры" после ЧАЭС-эндинга. Метрики: 0 вылетов, 0 soft-lock-ов (где игрок не может прогрессировать), all required info_portion'ы выдаются вовремя, все required key NPC живы до конца своих квестов (F1 invulnerable работает).

**Acceptance Scenarios**:

1. **Given** игрок запустил новую игру со стандартными настройками, **When** прогружается стартовая сцена, **Then** ГГ спавнится у Сидоровича на Кордоне в палатке торговца, в инвентаре стартовый набор (ПМ + 2 магазина + бинт + аптечка + ПДА), Сидорович доступен для диалога, видна метка квеста на карте.
2. **Given** игрок выполнил квест "Принеси PDA сталкера" (Кордон), **When** возвращается к Сидоровичу, **Then** Сидорович сдаёт квест, выдаёт следующий квест-цепочку (поиск Барина на Свалке) И/ИЛИ открывается доступ к другим локациям через переход.
3. **Given** игрок прошёл квест "Найти Стрелка" на лаборатории X10, **When** инициируется финальная катсцена, **Then** игрок попадает на ЧАЭС, видна точка финального выбора, доступны минимум 2 концовки (default Wishmaster + Monolith скрытый info-портал).
4. **Given** игрок выбрал default ending на ЧАЭС/Саркофаге, **When** финальная катсцена воспроизводится, **Then** видеоролик отрабатывает (либо текстовое уведомление если ролик отсутствует), game-over экран, статистика прохождения, возврат в главное меню без вылета.
5. **Given** игрок прошёл сюжет за 15 часов реального времени, **When** просматривает лог `_appdata_/logs/xray_<username>.log`, **Then** в логе **отсутствуют** lua-ошибки или asserts от сюжетных скриптов (тогда как warnings допустимы).

---

### User Story 2 — `soc_compat.script` shim layer (Priority: P1)

Когда игрок запускает игру, движок прогружает Lua-скрипты Anthology, включая ТЧ-портированные. Часть ТЧ-скриптов вызывает функции, которые в ЗП/Anomaly API имеют **другую сигнатуру** или отсутствуют (например, `give_info(id)` vs `actor:give_info(id)`, или `disable_info_portion(id)` отсутствует в Anomaly). Без compatibility-прокладки часть квестов крашит игру или silent-fail-ит триггеры. F4 предоставляет `soc_compat.script` — единая Lua-прокладка, которая объявляет недостающие функции и переименовывает ТЧ-сигнатуры на ЗП-эквиваленты.

**Why this priority**: P1 равно с US-1, потому что **US-1 не работает без US-2**. Любая lua-ошибка в сюжетном скрипте → вылет → US-1 acceptance невозможен. soc_compat MUST быть готов до того, как мы пытаемся пройти первый квест.

**Independent Test**: Запустить игру, прокладывать DEV_MODE команды `quests_dump` / `info_portions_dump`. На Кордоне: убедиться что Anthology ТЧ-квесты (например, "Защити сталкеров от бандитов") инициируются без lua-ошибок. Проверка через лог: за 30 минут игры в каждой локации — **ноль** `attempt to call global 'xxx'` ошибок от ТЧ-скриптов.

**Acceptance Scenarios**:

1. **Given** F4 deployed, soc_compat.script зарегистрирован в system.ltx, **When** игрок проходит первые 30 минут на Кордоне, **Then** в логе xray.log отсутствуют `attempt to call global` errors от сюжетных скриптов Anthology.
2. **Given** скрипт ТЧ вызывает `give_info("esc_kill_bandits_quest_kill")` (старая ТЧ-сигнатура), **When** soc_compat активен, **Then** info_portion выдаётся актору корректно (verifiable через `info_active esc_kill_bandits_quest_kill` console).
3. **Given** скрипт ТЧ вызывает `disable_info_portion(id)` (отсутствует в Anomaly), **When** soc_compat активен, **Then** функция стаб-резолвится в `actor:disable_info_portion(id)` (если доступно) или log-варнинг без вылета.
4. **Given** игрок переходит между всеми 16 локациями в течение playthrough, **When** инициализируются location-specific скрипты, **Then** в логе **0 fatal-ошибок** от ТЧ-функций; warnings допустимы.
5. **Given** F4 deployed, **When** запускается `valera_config.DEV_MODE = true`, **Then** soc_compat выводит в лог список **shim-функций**, которые он стабит (для аудита и отладки).

---

### User Story 3 — 16 локаций доступны и переходимы (Priority: P2)

Игрок может попасть на каждую из 16 классических ТЧ-локаций через корректные переходы (level changers, портал-сцены, story-triggered teleports). Переходы работают **в обе стороны** (или односторонне — где это сюжетно обусловлено, например, X10 → ЧАЭС). Не должно быть soft-lock-ов, когда игрок застрял на одной локации без выхода. Все 16 локаций имеют корректные `level.ltx` записи в нашем моде или в Anthology base. Отсутствующие локации (если Anthology не покрыл) — поднимаем как defect, корректировка не входит в F4 scope.

**Why this priority**: P2, потому что **критический путь** требует только подмножества локаций (Кордон → Свалка → Агропром → Тёмная Долина → X18 → Бар → Янтарь → X16 → Радар → X10 → ЧАЭС). **Остальные** локации (Дикая Территория, Подземелья Агропрома, Припять, Армсклады, Саркофаг) могут быть optional или скрытыми — некоторые ТЧ-локации в Anthology порту могли быть слиты с другими. US-3 — это **полнота**, не блокер MVP.

**Independent Test**: Через DEV_MODE команду `jump_to_level <name>` посетить каждую из 16 локаций. На каждой: загрузка завершается без crash, актор спавнится в корректной точке, видна базовая геометрия, базовые AI-spawn'ы (мутанты/сталкеры) работают.

**Acceptance Scenarios**:

1. **Given** F4 deployed, **When** игрок переходит с Кордона на Свалку через стандартный level changer (южная граница Свалки), **Then** загрузка завершается в течение 10-20 сек, актор спавнится в правильной точке Свалки, геометрия видна, мутанты/сталкеры присутствуют согласно Anthology spawn.
2. **Given** игрок на Янтаре, **When** входит в подземелье X16 через сюжетный переход (после квеста "Деактивировать Выжигатель"), **Then** локация X16 прогружается, базовая геометрия лабораторий доступна, главный квест-NPC (если есть) спавнится.
3. **Given** игрок на Радаре, **When** переходит на X10 через сюжетный портал, **Then** X10 прогружается, локация Лаборатория Стрелка доступна.
4. **Given** F4 deployed, **When** игрок выполняет `jump_to_level pripyat` через DEV_MODE console, **Then** локация Припять прогружается без crash (даже если игрок ещё не дошёл до Припяти по сюжету).
5. **Given** F4 deployed, **When** проверяется список локаций в `gamedata/configs/levels.ltx` (или эквивалент), **Then** все 16 ТЧ-локаций имеют корректные записи (либо в нашем моде, либо унаследованы от Anthology base).

---

### User Story 4 — Ключевые сюжетные NPC присутствуют (Priority: P2)

Главные NPC ТЧ — Сидорович (Кордон), Барин (Свалка), Сахаров (Янтарь), Призрак (квест-обёртка, может быть посмертно), Доктор (Янтарь), Стрелок (X10/Радар) — присутствуют на правильных локациях, имеют правильные диалоги, дают/принимают сюжетные квесты. Привязка через `character_desc_*` (от Anthology) + наши overrides из F0/F1/F2 для уже привязанных NPC (Шустрый, Толик, Фанат, Лис).

**Why this priority**: P2, потому что **минимум для P1** — это Сидорович (стартовый квест) + Стрелок (финальный квест). Остальные NPC (Барин, Сахаров, Доктор) — расширение сюжета. Если кто-то отсутствует — сюжет идёт через альтернативные триггеры (script-driven info_portion'ы), playable но менее immersive.

**Independent Test**: На каждой локации проверить наличие key NPC через `xrs_show_npc_state esc_sidorovich` (и аналоги). Открыть диалог с каждым → видна правильная ветка приветствия + ветка квестов соответственно стадии прохождения.

**Acceptance Scenarios**:

1. **Given** игрок на Кордоне в палатке Сидоровича, **When** открывает диалог, **Then** Сидорович приветствует игрока ТЧ-фразой, доступна ветка стартового квеста "Принеси PDA сталкера".
2. **Given** игрок на Свалке у бара "Сто рентген" (или эквивалент Anthology), **When** ищет Барина, **Then** Барин найден в правильной точке (по character_desc + smart_terrain), доступен диалог, доступна ветка следующего сюжетного квеста.
3. **Given** игрок на Янтаре у лабораторий, **When** ищет Сахарова, **Then** Сахаров присутствует в куполе или у входа в лабораторию, диалог + квест-ветка работают.
4. **Given** игрок на X10 в лаборатории Стрелка, **When** инициирует сюжетную катсцену, **Then** Стрелок спавнится (либо как живой NPC, либо как сюжетный труп — зависит от Anthology порта), требуемый info_portion выдаётся.
5. **Given** F1 deployed для 4 NPC (Шустрый/Толик/Фанат/Лис), **When** игрок пытается убить Шустрого до завершения F2-квеста, **Then** Шустрый MUST остаться жив (F1 invulnerable + F2 quest-protected) — **F4 не должна сломать F1**.

---

### User Story 5 — Альтернативные концовки (Priority: P3)

После прохождения главного сюжета на ЧАЭС/Саркофаге игрок может выбрать одну из 7 канонических ТЧ-концовок. **Минимум поддерживаются 2** — default "Wishmaster ложное желание" и Monolith ("стать частью Монолита"). Остальные 5 — opt-in по объёму времени (Q3 ⏳).

ТЧ-эндинги:

- Wishmaster: Богатство / Бессмертие / Прозрение / Зеркало (4 false endings через 4 wishes к С.Т.А.Л.К.Е.Р./Монолиту)
- True endings: Завершить ОСознание (Monolith ending) / Уничтожить Монолит (Strelok true ending) / X10-cliffhanger (если игрок принял неправильное решение)

**Why this priority**: P3, потому что **MVP US-1** требует только default ending. Все остальные — расширение sales-pitch ("у нас все 7 концовок ТЧ!"), но не критичны для приёмки v1.0. Если время поджимает — отрезаем US-5, оставляем default + Monolith.

**Independent Test**: Через DEV_MODE команду `force_ending <name>` достичь точки финального выбора, проверить что каждая из 2 (min) концовок доступна, ролик/текст отрабатывает, экран статистики показывается.

**Acceptance Scenarios**:

1. **Given** игрок завершил квестовую цепочку до Саркофага, **When** достигает финальной точки выбора, **Then** доступны минимум 2 ending-варианта (Wishmaster + Monolith), один из них помечен как default (через info_portion `actor_no_wish_helper`).
2. **Given** игрок выбрал Wishmaster default ending, **When** активируется ролик, **Then** ролик воспроизводится (если есть в Anthology assets) ИЛИ показывается текстовая концовка → game-over → меню.
3. **Given** игрок выбрал Monolith ending, **When** активируется ролик, **Then** аналогично — ролик/текст → game-over.
4. **Given** Q3 ответ = "все 7 endings", **When** проверяются info_portion'ы для остальных 5 концовок (Богатство/Бессмертие/Прозрение/Зеркало/True Strelok), **Then** каждый эндинг имеет уникальную trigger-цепочку + ролик/текст.
5. **Given** игрок повторно проходит игру с другим выбором концовки, **When** загружается новая игра, **Then** previous-playthrough info_portion'ы НЕ влияют на новую игру (нет save-corruption между endings).

---

### User Story 6 — Story IDs миграция (Priority: P3)

Anthology имеет систему `story_id` (стабильные numeric IDs для NPC/items, переживают engine save/load). ТЧ-original скрипты ссылаются на конкретные story_id'ы (например, `Strelok = 100`). При миграции на ЗП/Anomaly engine эти story_id могут конфликтовать с Anthology-нативными ID. F4 предоставляет миграционную таблицу (Lua module или LTX) которая мапит ТЧ-story_id'ы на free-slot'ы в Anomaly engine, без конфликтов с Anthology.

**Why this priority**: P3, потому что **большинство story_id уже корректно сопоставлены в Anthology порте**. F4 проверяет и довольно немногое — типичный сценарий: 90% работает из коробки, 10% требует override. US-6 — это **catch-net для regression**.

**Independent Test**: DEV_MODE команда `dump_story_ids` выводит все известные story_id'ы. Сравнить с master-таблицей в `soc_compat_story_ids.ltx` (наш файл) или Anthology base. Конфликты → fix через override. Verify через cross-save check (сейв на 1 час, load → все NPC на правильных местах).

**Acceptance Scenarios**:

1. **Given** F4 deployed с soc_compat_story_ids.ltx, **When** игрок проходит сюжет, **Then** все ключевые сюжетные NPC (Сидорович/Барин/Сахаров/Доктор/Стрелок) findable через `xr_logic.story_obj_by_id(<known_id>)`.
2. **Given** игрок сохраняется на 1 час, **When** загружает сейв, **Then** ВСЕ story_id-привязанные объекты (NPC + quest items + переходы) восстанавливаются на правильных позициях с правильными состояниями.
3. **Given** F2 deployed (Шустрый story_id = `esc_shustryi`), **When** F4 интегрируется, **Then** Шустрый story_id НЕ конфликтует с ТЧ-импортированными NPC (соответствует Constitution мода §8 п.1 — F4 не ломает F2).
4. **Given** DEV_MODE команда `dump_story_ids`, **When** запускается на Кордоне, **Then** в логе перечислены все active story_id'ы текущей локации (для аудита).
5. **Given** F4 deployed, **When** игрок переходит между всеми 16 локациями, **Then** story_id'ы NPC и items, привязанные к локациям, не теряются (сохраняются между переходами).

---

### Edge Cases

- **EC-1**: Игрок убивает Сидоровича до получения первого квеста. Ожидание: Сидорович MUST быть invulnerable через F1-extension DLTX-patch (Q4=A resolved) с `invulnerable = {+esc_sidorovich_first_quest_done} false, true`. До выдачи квестового info_portion — НЕуязвим, после — обычный mortal NPC.
- **EC-2**: Игрок ломает сюжет (например, не идёт к Сидоровичу, сразу убегает на Свалку). Ожидание: Сидорович всё равно ждёт. При возврате — стартовый квест доступен.
- **EC-3**: Игрок умирает на сюжетной катсцене (например, в X10 от выстрела Стрелка). Ожидание: перезагрузка с последнего autosave, корректное состояние info_portion'ов.
- **EC-4**: Сейв-файл из vanilla ТЧ-моды (не Anthology) загружается в наш мод. Ожидание: **не поддерживается**, явный warning при попытке (либо игнор — нет downgrade-сценария).
- **EC-5**: Игрок проходит ТЧ-сюжет через Anthology, но затем активирует Warfare (F5). Ожидание: F5 НЕ запускает войны во время активных сюжетных квестов (sim_avail = false для сюжетных смартов до завершения квеста).
- **EC-6**: ТЧ-функция в Anthology базе вызвана с неправильным числом аргументов (legacy bug). Ожидание: soc_compat ловит ошибку через `pcall` wrapper, логирует, продолжает (no fatal crash).
- **EC-7**: Игрок убивает Стрелка до сюжетной катсцены X10. Ожидание: Стрелок invulnerable через F1-extension (Q4=A resolved) с `invulnerable = {+x10_strelok_cutscene_triggered} false, true`. Катсцена при входе на X10 автоматически выдаёт info → Стрелок становится mortal или сюжетно умирает по cutscene-логике.
- **EC-8**: Несколько ТЧ-локаций в Anthology порте слиты с другими (например, Дикая Территория слита с Янтарем). Ожидание: F4 detect через quick-scan + либо принимает merge, либо требует add-on от пользователя для split локаций (не наш scope).
- **EC-9**: Игрок выходит в главное меню во время сюжетной катсцены. Ожидание: сохраняется state pre-катсцены, при load — катсцена не повторяется (info_portion `cutscene_played_X` set).
- **EC-10**: Story IDs конфликт (ТЧ-stretch `100` совпадает с Anthology `Сидорович=100`). Ожидание: detect через `dump_story_ids` + remap ТЧ-ID в free range (`200000..299999` зарезервирован под наш мод).
- **EC-11** (added 2026-05-19 resolving GLM-F2 + Gemini-F3): Игрок делает manual save (или autosave triggers) во время 5-секундного timer window после `play_ending(name)` — между `completion_info` issuance и `db.actor:kill()`. Ожидание: (1) `alife():disable_save()` блокирует save во время window; (2) если save всё же прошёл (race с autosave thread) — `on_game_start` recovery callback в `valera_endings.script` detect-ит unfinished ending (completion_info active без kill) и re-trigger game-over в ≤2 сек после load. Acceptance: SC-043 "Save/load during ending sequence completes to game-over в ≤15s after load".
- **EC-12** (added 2026-05-19 resolving Gemini-F2): ТЧ-скрипт вызывает `give_info`/`give_actor`/`disable_info_portion` во время `db.actor == nil` (load save, level transition, pre-spawn окно). Ожидание: shim buffers event в `PENDING_QUEUE`, replays на `actor_on_net_spawn` callback. **Никаких silent event drops** — все events либо immediate, либо deferred-replayed.

---

## Requirements *(mandatory)*

### Functional Requirements

#### Critical path (US-1)

- **FR-001**: Игра MUST позволить пройти главный ТЧ-сюжет от точки старта у Сидоровича до финальной точки выбора эндинга на ЧАЭС/Саркофаге без crash-ов, soft-lock-ов или lua-ошибок, сломывающих прогрессию.
- **FR-002**: Стартовая точка MUST спавнить ГГ в палатке Сидоровича на Кордоне с инвентарём {ПМ, 2 магазина 9x18, бинт, аптечка, ПДА} и активным первым квестом ("Принеси PDA мёртвого сталкера").
- **FR-003**: Все required info_portion'ы для прогрессии сюжета MUST выдаваться в порядке, соответствующем canonical Anthology quest chain progression (verifiable через **0 soft-locks** в US-1 playthrough — см. SC-003): `bar_pripyat_pda_received`, `barhopper_x18_passed`, `radar_brain_burner_killed`, `cnpp_strelok_killed`, `final_ending_chosen`, и т.д. Полный список — определяется через quick-scan Anthology порта на plan-фазе. (Resolved A1 ambiguity 2026-05-19: тестируемый через SC-003 instead of vague "вовремя".)
- **FR-004**: Финальная точка на ЧАЭС/Саркофаге MUST предоставлять минимум 2 ending-варианта (default Wishmaster + Monolith).
- **FR-005**: При смерти ГГ на сюжетной катсцене (`actor_on_net_destroy`) MUST срабатывать стандартный death-flow Anomaly с возможностью load последнего сейва.

#### `soc_compat.script` shim layer (US-2)

- **FR-010**: F4 MUST включать `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/soc_compat.script` — Lua module с прокладкой ТЧ-функций для Anomaly engine.
- **FR-011**: `soc_compat.script` MUST экспортировать legacy ТЧ-функции в global namespace: `give_info(id, who?)`, `disable_info_portion(id)`, `has_alife_info(id)`, `give_actor(item_section)`, `kill_actor(reason)`, и эквиваленты — список определяется через quick-scan ТЧ-skript'ов в Anthology порте.
- **FR-012**: Каждая legacy функция MUST либо resolve-иться в нативную ЗП-функцию (например, `give_info(id)` → `db.actor:give_info_portion(id)`), либо корректно стаб-резолвиться (log warning + no-op) если эквивалента нет.
- **FR-013**: `soc_compat.script` MUST использовать `pcall`-wrapper для всех потенциально опасных переадресаций — fatal exceptions от ТЧ-скриптов превращаются в log-warning, не вылет.
- **FR-014**: При `valera_config.DEV_MODE = true` `soc_compat.script` MUST выводить в лог список stubbed-функций (для аудита покрытия).

#### Локации и переходы (US-3)

- **FR-020**: F4 MUST верифицировать наличие и работоспособность всех 16 ТЧ-локаций: Кордон, Свалка, Агропром, Подземелья Агропрома, Тёмная Долина, X18, Бар, Дикая Территория, Янтарь, X16, Радар, X10, Припять, ЧАЭС, Армсклады, Саркофаг.
- **FR-021**: Каждый level-changer (портал между локациями) MUST корректно telepor-ить ГГ в правильную точку target локации без crash. Failures fix через `mod_<level>.ltx` overrides или story_id remap.
- **FR-022**: Локации, отсутствующие в Anthology порте (если quick-scan такие найдёт), MUST быть зафиксированы как **известное ограничение** в spec — F4 не пишет новые локации с нуля.
- **FR-023**: DEV_MODE команда `jump_to_level <name>` MUST работать для отладки (резолвится через `xr_effects.jump_to_level` Anthology).

#### Ключевые NPC (US-4)

- **FR-030**: Сидорович MUST присутствовать в палатке торговца на Кордоне (story_id `esc_sidorovich` или Anthology эквивалент), с привязанным `<actor_dialog>esc_sidorovich_start</actor_dialog>` (либо Anthology native dialog).
- **FR-031**: Барин MUST присутствовать на Свалке (story_id `gar_barin` или эквивалент), доступен для квеста "Найти Барина".
- **FR-032**: Сахаров MUST присутствовать на Янтаре, доступен для квеста "Деактивировать Выжигатель".
- **FR-032b**: Доктор MUST присутствовать на Янтаре у лабораторий, доступен для side-quest диалога. **Skip-acceptance** если QS-6 (T005 quick-scan) покажет отсутствие Доктора в Anthology порте — известное ограничение per FR-022 (added 2026-05-19 to close C1 finding from /speckit.analyze).
- **FR-033**: Стрелок MUST присутствовать на X10 (либо как живой NPC, либо как сюжетный труп — зависит от Anthology порта).
- **FR-034**: F4 NPC integration MUST НЕ конфликтовать с F1+F2 NPC (Шустрый, Толик, Фанат, Лис) — никаких character_desc/story_id collisions.
- **FR-035**: F4 NPC (Сидорович, Барин, Сахаров, Стрелок, Доктор) MUST быть story-protected через **расширение F1 invulnerable roster** (resolved 2026-05-19 Q4=A). Каждый NPC получает DLTX-patch на его logic-секцию с `invulnerable = {+<quest_done_info>} false, true` (OR-семантика как в F2/F1 — invulnerable пока не выдан соответствующий quest-completion info_portion). Конкретные info_portion'ы — определяются на quick-scan (Anthology порт) на plan-фазе.

#### Карты (Q1)

- **FR-040**: Карты для 16 ТЧ-локаций MUST быть взяты из **Anomaly/Anthology базы** (resolved 2026-05-19 Q1=A). Никаких Stason174-визуальных элементов в v1.0 — откладывается на v1.1. См. roadmap Q2.

#### Геометрия Кордона (Q2)

- **FR-050**: Геометрия Кордона MUST соответствовать **расширенной Anomaly/Anthology-версии** (с базой за мостом, расширенным блокпостом, дополнительными POI) — resolved 2026-05-19 Q2=A. Минорные ТЧ-катсцены адаптируются под новую геометрию на implement-фазе. См. roadmap Q7.

#### Концовки (US-5, Q3)

- **FR-060**: Игра MUST предоставлять default Wishmaster ending на ЧАЭС/Саркофаге.
- **FR-061**: Игра MUST предоставлять Monolith ending (через info_portion `actor_finished_monolith`).
- **FR-062**: Игра MUST предоставлять **5 дополнительных канонических ТЧ-концовок** (resolved 2026-05-19 Q3=B):
  - **Богатство** (false wishmaster wish: купоны/деньги материализуются как яд)
  - **Бессмертие** (false wishmaster wish: вечность как камень)
  - **Прозрение** (false wishmaster wish: слепота от знания)
  - **Зеркало** (false wishmaster wish: ГГ становится двойником)
  - **True Strelok** (true ending: ГГ уничтожает Монолит, сюжет завершается caниcclifhanger / открытым финалом)
  Каждый эндинг доступен через уникальную цепочку info_portion'ов в финальной точке Саркофага (см. FR-003 для полного списка триггеров).
- **FR-070**: Все 7 канонических ТЧ-эндингов MUST быть реализованы в v1.0 (resolved 2026-05-19 Q3=B). +2-3 дня timeline на US-5 implement, тестирование через `force_ending <name>` DEV-команду (FR-093) минимизирует playtest overhead.

#### Story IDs (US-6)

- **FR-080**: F4 MUST включать `mods-source/Z_SoC_1.2_Dev/gamedata/configs/soc_compat_story_ids.ltx` (или эквивалент Lua module) — таблица миграции ТЧ-story_id'ов в Anomaly free-range.
- **FR-081**: Все ТЧ-портированные story_id'ы MUST мапиться в reserved range `200000..299999` чтобы не пересекаться с Anthology native IDs.
- **FR-082**: Story IDs привязка MUST сохраняться через save/load цикл — `xrs_show_npc_state <id>` после load возвращает корректное состояние.
- **FR-083**: F4 MUST НЕ переписывать существующие story_id'ы F1+F2 (Шустрый, Толик, Фанат, Лис).

#### Кросс-секционные

- **FR-090**: Все изменения вносятся только в `mods-source/Z_SoC_1.2_Dev/` (constitution мода §8 п.1). Никаких правок в `[ANT]`/`[BS]`/других модов.
- **FR-091**: Все debug-принты в `soc_compat.script` и других F4-скриптах MUST быть обёрнуты `if valera_config.DEV_MODE then` (constitution мода §8 п.3). Per-frame logs — двойной гейт через дополнительный `DEV_F4_VERBOSE` флаг.
- **FR-092**: F4 MUST НЕ ломать F0/F1/F2/F3a acceptance criteria — все previous-feature playtest scenarios continue to pass with F4 active (cross-section regression test).
- **FR-093**: F4 MUST поддерживать DEV_MODE команды для отладки: `dump_story_ids`, `dump_info_portions`, `jump_to_level <name>`, `force_ending <name>` — все гейтнуты `valera_config.DEV_MODE`.
- **FR-094**: F4 MUST обеспечить FPS ≥30 на минимальных настройках во время прохождения сюжета (критерий приёмки из ТЗ заказчика).

### Key Entities *(include if feature involves data)*

- **Critical Path Quest Chain**: упорядоченная последовательность сюжетных квестов от Кордона до ЧАЭС. Атрибуты: ID квеста, требуемые info_portion'ы (precondition), info_portion'ы на старте (output), назначенный NPC, локация, predecessor/successor связи в графе.
- **Info Portion Migration Table**: соответствие ТЧ-info_portion имён (`bar_pripyat_pda_received`, etc.) к Anthology/Anomaly эквивалентам. Атрибуты: ТЧ-имя, Anthology-имя (если отличается), описание, точка триггера (NPC/script).
- **Story ID Migration Table**: маппинг ТЧ-story_id (`Strelok=100`, `Doctor=110`) в Anomaly reserved range `200000..299999`. Атрибуты: ТЧ-ID, ТЧ-name, Anomaly-ID, Anthology-presence (true/false), notes.
- **Compat Shim Function**: одна Lua-функция в `soc_compat.script`, реализующая ТЧ-legacy сигнатуру. Атрибуты: имя (`give_info`), сигнатура (`(id, who?)`), стратегия (`forward to db.actor:give_info_portion` / `stub no-op + warn`), статус (`implemented` / `pending quick-scan`).
- **Ending Variant**: один из ТЧ-7 канонических endings. Атрибуты: имя (`wishmaster_false`/`monolith`/`true_strelok`), trigger info_portion (`actor_wishmaster_chose`), катсцена-видео (если есть, иначе текстовый fallback), достижим-ли в default scope или требует Q3=expanded.
- **Location Manifest**: список 16 ТЧ-локаций с статусом (`present_in_anthology` / `merged_with_X` / `missing`). Атрибуты: ТЧ-имя (`escape`/`garbage`/`agroprom`), Anthology-name, level_changers (in/out), требуемые квесты для разблокировки.

---

## Success Criteria *(mandatory)*

### Measurable Outcomes

#### Для US-1 (Critical path)

- **SC-001**: 1 пользователь (тестировщик) проходит полный сюжет от Сидоровича до ЧАЭС за ≤20 часов реального геймплея в 1/1 тесте, без необходимости DEV_MODE-команд для обхода багов.
- **SC-002**: В 1 полном прохождении (1/1 тестов) **ноль вылетов** (Net-packet errors, lua fatal errors, engine crashes).
- **SC-003**: В 1 полном прохождении **ноль soft-lock-ов** (точек где игрок не может прогрессировать) — verifiable через retracing шагов quickstart.md.
- **SC-004**: В 1 полном прохождении в файле лога `_appdata_/logs/xray_<username>.log` присутствуют ≤3 lua-warning'a от сюжетных скриптов (warnings допустимы, errors — нет).
- **SC-005**: FPS ≥30 на минимальных настройках в 5/5 точечных проверках в разных локациях (Кордон, Бар, Янтарь, Радар, ЧАЭС).

#### Для US-2 (`soc_compat.script`)

- **SC-010**: За 30 минут геймплея на Кордоне после F4 deployment — **0 lua-ошибок** `attempt to call global <ТЧ-name>` в файле лога (1/1 тест).
- **SC-011**: За полное прохождение (US-1) — **0 fatal lua-ошибок** от сюжетных скриптов; warnings ≤10 (1/1 тест).
- **SC-012**: `soc_compat.script` shim покрытие проверено через DEV_MODE log: 100% legacy ТЧ-функций, найденных в Anthology порте через quick-scan, имеют либо forward, либо stub.

#### Для US-3 (Локации)

- **SC-020**: Все 16 ТЧ-локаций (или подмножество, зафиксированное в FR-022 как известные merge) — `jump_to_level <name>` через DEV_MODE работает без crash, в 16/16 тестах.
- **SC-021**: Все level-changer переходы по critical path (минимум 10 переходов: Кордон↔Свалка, Свалка↔Агропром, и т.д.) — работают в 10/10 тестах.

#### Для US-4 (NPC)

- **SC-030**: Ключевые сюжетные NPC присутствуют на правильных локациях через `xr_logic.story_obj_by_id`: **5/5** (Сидорович/Барин/Сахаров/Стрелок/Доктор) если Доктор present в Anthology, **4/5 partial pass acceptable** если Доктор absent (FR-032b skip-acceptance per FR-022 known limitations).
- **SC-031**: F1+F2 NPC (Шустрый/Толик/Фанат/Лис) сохраняют их invulnerable behavior при активном F4 — 4/4 регрессионных теста.

#### Для US-5 (Концовки)

- **SC-040**: Default Wishmaster ending достигается из финальной точки в 1/1 тесте.
- **SC-041**: Monolith ending достигается из финальной точки в 1/1 тесте.
- **SC-042**: Все 7 канонических ТЧ-эндингов (Богатство/Бессмертие/Прозрение/Зеркало/Monolith/True Strelok/default Wishmaster) достигаются в 7/7 тестах через DEV_MODE `force_ending <name>` (Q3=B unconditional).
- **SC-043** (added 2026-05-19 EC-11): Save/load во время 5-сек ending timer window — load → ending recovery → game-over screen в **≤15 сек после load** в 1/1 тесте (manual save в 5-сек window → exit → load → таймер до menu return).

#### Для US-6 (Story IDs)

- **SC-050**: 100% story_id'ов F4-портированных NPC мапятся в reserved range `200000..299999` без коллизий — verifiable через `dump_story_ids` (1/1 тест).
- **SC-051**: Save/load цикл (≥1 час геймплея → save → load) — все story_id'ы корректно восстанавливаются в 5/5 точечных тестах.

#### Кросс-секционные

- **SC-090**: За 20 часов реального прохождения с активным F0+F1+F2+F3a+F4 — **0 вылетов** связанных с F4 фичами.
- **SC-091**: F1+F2+F3a acceptance criteria все продолжают выполняться при F4 deployed — 0 регрессий.
- **SC-092**: FPS ≥30 на минимальных в 5/5 проверок — **re-verification of SC-005** в Polish phase после cross-section regression (T029); цель: убедиться что F4 не вносит FPS-регрессии относительно F0+F1+F2+F3a baseline (SC-005 — initial measurement during US-1 playthrough; SC-092 — independent re-check post-implementation).

---

## Assumptions

| ID | Допущение |
|----|-----------|
| **A-1** | F0 (cleanup), F1 (NPC invulnerable), F2 (Шустрый 2.0), F3a (HUD) уже завершены и мёрджнуты в `main`. `valera_config.DEV_MODE` инфраструктура работает. |
| **A-2** | Anthology 2.0 уже содержит работоспособный порт ТЧ-локаций — **минимум 11/16 critical_path** (Кордон/Свалка/Агропром/Тёмная Долина/X18/Бар/Янтарь/X16/Радар/X10/ЧАЭС) per [location_manifest.contract.md](./contracts/location_manifest.contract.md), validated через T005 QS-4. Side-locations (Подземелья Агропрома, Дикая Территория, Припять, Армсклады, military_2) могут быть merged или missing — FR-022 known limitations. F4 — интеграция и доводка, не реализация с нуля. |
| **A-3** | Большинство критических ТЧ-функций уже резолвится Anthology unify-слоем. `soc_compat.script` нужен для оставшихся ≤20 legacy-функций — точное число определит quick-scan на plan-фазе. |
| **A-4** | Игрок начинает **новую игру**. Сейв-совместимость с ванильным ТЧ-модом не поддерживается (out of scope). |
| **A-5** | Сюжетные NPC F1/F2 (Шустрый/Толик/Фанат/Лис) UI-привязка работает корректно (F1 invulnerable, F2 dialog branches). F4 расширяет, не переписывает. |
| **A-6** | Anomaly engine 1.5.3 + Anthology 2.0 поддерживают стандартные ТЧ-функции engine API: `level.change_game_vertex`, `xr_logic.story_obj_by_id`, `alife()` API, `xr_effects`. |
| **A-7** | Тестировщик имеет MO2 установленный с правильной junction-конфигурацией. Прохождение сюжета занимает 12-20 часов реального времени (типичная ТЧ playthrough длительность). |
| **A-8** | DEV_MODE команды (`dump_story_ids`, `jump_to_level`, `force_ending`) реализуются через `xr_effects` или `_g.script` extensions — стандартная Anomaly debug-инфраструктура. |
| **A-9** | Бюджет тестирования F4 — ≤40 часов реального playthrough времени (включая повторные прогоны после bugfixes). После 40 часов без passing — feature considered "needs serious redesign". |

---

## Open Questions

### Q1 (FR-040): Карты — Anomaly/Anthology vs гибрид со Stason174?

См. [`docs/roadmap.md`](../../docs/roadmap.md) §7 Q2.

| Опция | Что значит | Импликация |
|-------|-----------|-----------|
| A     | **Anomaly/Anthology only** — стандартные карты Anthology, без визуальных кастомизаций | Стабильность ★★★, объём F4 минимизирован (фокус только на сюжет/скрипты). Опция по умолчанию. |
| B     | **Гибрид со Stason174** — селективные визуальные элементы Stason174 ("разрушенная база", "сталкерская база за мостом") поверх Anomaly | Визуальная индивидуальность ★★, но +3-5 дней на интеграцию + риски геометрических коллизий |

**Default if unanswered**: A (Anomaly/Anthology only) — минимизирует scope, оставляет Stason174 на v1.1.

---

### Q2 (FR-050): Геометрия Кордона — расширенная или строго ТЧ?

См. [`docs/roadmap.md`](../../docs/roadmap.md) §7 Q7.

| Опция | Что значит | Импликация |
|-------|-----------|-----------|
| A     | **Расширенная** (ЧН/CoC-style с базой за мостом, расширенным блокпостом) | Больше контента, но требует адаптации ТЧ-катсцен под новую геометрию |
| B     | **Строго ТЧ-каноничная** (палатка Сидоровича + блокпост + ферма Барина без расширений) | Канон ★★★, простота, но "пусто" для современного игрока |

**Default if unanswered**: A (расширенная) — соответствует выбору Anomaly+Anthology как base, использует Anthology-native расширения по умолчанию.

---

### Q3 (FR-070): Scope концовок — 2 или 7?

| Опция | Что значит | Импликация |
|-------|-----------|-----------|
| A     | **Только default + Monolith** (2 endings) | MVP объём, ≤20 часов playthrough для US-5, риск ★ |
| B     | **Все 7 канонических ТЧ-эндингов** (default Wishmaster + 4 false Wishmaster + Monolith + True Strelok) | Полнота ★★★, +2-3 дня timeline + расширенное тестирование (×3 playthroughs минимум) |

**Default if unanswered**: A (только 2 endings) — минимизирует scope, остальные 5 — v1.1 или mod-side opt-in.

---

## Out of Scope

- **F3b/c/d/e** (UI inventory/PDA/damage icons/warnings) — отдельные feature-ветки Phase 3. Параллельны F4.
- **F5 Warfare** (с сюжетной защитой) — после F4 in roadmap order.
- **F6 Проводники + создание Беса** — после F4.
- **F7 Артефакты + аномальные поля на ТЧ-картах** — параллельно F4.
- **F11/F12** (опционные меню/звук) — Phase 6.
- **Кастомные модели NPC/оружия** — используем Anthology assets.
- **Локализация на английский** (Q10 ⏳) — только русский.
- **Сейв-совместимость с ванильным ТЧ** — требует новой игры.
- **Mod-side override ТЧ-сценариев** (alternate Strelok storyline, custom endings) — out of scope.
- **Кооператив/мультиплеер** — Anomaly не поддерживает.
- **Сложность настройки** (Stalker/Veteran/Master) — наследуется от Anomaly базы.

---

## Dependencies

| ID | Зависимость |
|----|-------------|
| **D-1** | **F0** — cleanup, `valera_config.DEV_MODE` (✅ готово, `main`). |
| **D-2** | **F1** — NPC invulnerable (✅ готово, `main`) — расширяется F4 для Сидоровича/Стрелка/etc. |
| **D-3** | **F2** — Шустрый 2.0 (✅ готово, `main`) — F4 не ломает F2 (FR-034, FR-083, SC-091). |
| **D-4** | **F3a** — HUD (✅ готово, `main`) — F4 не зависит, но F3a остаётся активным во время прохождения. |
| **D-5** | **Anomaly 1.5.3 + Anthology 2.0** — базовая сборка ([`docs/roadmap.md §1`](../../docs/roadmap.md)). |
| **D-6** | **Quick-scan фаза** в plan-этапе: проверить (а) точный список ТЧ-функций которые крашат игру → soc_compat scope, (б) точный список story_id'ов которые нужно мигрировать, (в) состояние локаций в Anthology порте (полностью / merged / missing), (г) Anthology dialog/quest entry-points для интеграции с Сидорович/Барин/Сахаров. |
| **D-7** | **Q1, Q2, Q3 ответы** — required перед `/speckit.plan`. |
| **D-8** | **Заказчик готов к 12-20-часовому playthrough тестингу** — для SC-001/SC-002/SC-003 нужен real-game completion. |

---

## Acceptance Sign-off Plan

Для F4 считается выполненной, когда:

- [x] Все четыре Open Questions (Q1=A, Q2=A, Q3=B, Q4=A) разрешены заказчиком 2026-05-19 — через `/speckit.clarify`
- [ ] Все Success Criteria (SC-001..SC-092) приняты как verifiable
- [ ] Спека утверждена в `/speckit.analyze` (cross-artifact consistency PASS)
- [ ] Спека прошла `/speckit.review` от ≥2 внешних reviewers (Constitution Principle VI)
- [ ] План фазы `/speckit.plan` завершён с quick-scan-результатами D-6
- [ ] 1 полное прохождение (US-1 SC-001..SC-005) — 0 вылетов, ≤20 часов
- [ ] Cross-section regression check (SC-091) — F0+F1+F2+F3a продолжают работать

---

## Constitution Alignment

- **§8 п.1** (Только в Z_SoC_1.2_Dev): FR-090.
- **§8 п.2** (Бэкапы вне gamedata): не применимо — F4 не создаёт `.backup` файлов; рефакторинг существующих скриптов через git history.
- **§8 п.3** (DEV_MODE флаг): FR-091 + FR-093 — все debug-принты и DEV-команды обёрнуты.
- **§8 п.4** (Спавн предметов через лор): FR-002 (стартовый инвентарь Сидоровича — это лор-точка ТЧ); другие сюжетные spawn — через Anthology native quest-rewards.
- **§8 п.5** (Один speckit.start = одна фича = один worktree): F4 — отдельная ветка `004-soc-storyline-port`.
- **§8 п.6** (Тестирование = новая игра): SC-001..SC-005 — playthrough от новой игры (A-4).
- **§8 п.7** (Логи >>> предположения): SC-002/SC-004/SC-010/SC-011 — прямые требования логов.
- **§8 п.8** (Мокапы — закон): N/A — F4 не UI-фича. UI следует F3a/b/c/d/e отдельно.
