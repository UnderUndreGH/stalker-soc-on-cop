# Implementation Plan: Шустрый 2.0 — лор-обёртка, миграция, квест на универсальное оружие

**Branch**: `002-nimble-trader-2` | **Date**: 2026-05-18 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/002-nimble-trader-2/spec.md`
**Stage tags**: [`clarify/002-nimble-trader-2/v1`](./spec.md) → `plan/002-nimble-trader-2/v1` (этот документ)

---

## Summary

F2 закрывает три блокера v1.0 в `Z_SoC_1.2_Dev`:

1. **US-1 (P1)** — Заказы у Шустрого перестают спавниться в инвентарь актора. Доставка идёт через **тайник по координатам** (`inventory_box`) + ПДА-уведомление с меткой на карте (Clarifications 2026-05-18: Q1=A).
2. **US-2 (P2)** — Шустрый мигрирует с АТП в Деревню Новичков по **явному диалоговому триггеру "ты свободен"** (Q2=B). Предусловие — `esc_kill_bandits_quest_kill` (зачистка АТП, выдаётся Anthology).
3. **US-3 (P3)** — После миграции игроку доступна диалоговая ветка квеста на **уникальный nimble-ствол** `wpn_*_unique_nimble_v1` (Q3=A). Квест одношаговый: принеси редкий предмет → сдай → получи доставку по тому же тайник-каналу, что и обычные заказы. После завершения квеста снимается F1-защита Шустрого.

Технически: рефактор `shustriy.script` с раскладкой по обязанностям (orders / quest / pstor / spawn), расширение `dialogs_escape_nimble.xml` ветками блокировки дубля + квестом + диалогом освобождения, новый `dialogs_escape_nimble_freedom.xml` (ветка плена), DLTX-патч на `esc_lager_shustryi.ltx` для расширения invulnerable на квестовый info_portion + новая логика `esc_village_shustryi.ltx` для статичной позиции в деревне, новый `tm_esc_shustryi_quest.ltx` для квеста.

---

## Technical Context

**Language/Version**: Lua 5.1 (X-Ray engine scripting), XML 1.0 (диалоги / character_desc / quest text), LTX + DLTX-патчи (config).

**Primary Dependencies**:
- **X-Ray engine API**: `db.actor`, `alife()`, `level`, `vector`, `CreateTimeEvent`/`RemoveTimeEvent`, `xr_sound`.
- **Anomaly framework**: `news_manager.send_tip`, `news_manager.send_task`, `xr_logic` (pstor_pack/unpack), `xr_effects`, `xr_conditions`, `xr_smart_terrain`, `task_manager`.
- **Anthology baseline**: NPC `esc_shustryi` (esc_lager_shustryi.ltx logic), info_portion `esc_kill_bandits_quest_kill` (даётся при зачистке АТП), смарт-террейн Деревни Новичков (`esc_smart_terrain_3` / `esc_lager_3` или эквивалент — **TBD в quick-scan**).
- **F1 contract**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_lager_shustryi.ltx` (расширим, не перепишем).

**Storage**:
- **Persistent**: `xr_logic.pstor_pack_*` API → ключи в save-packet под id `esc_shustryi`. Хранятся: список активных заказов (категория, item_section, drop_point_id, status, timer_seconds_left), state Шустрого (`captured` / `relocated`), state квеста (`available` / `accepted` / `item_delivered` / `weapon_received` / `declined`). Через `db.actor:save_state()` это автоматически.
- **Volatile**: orders_table + prices — конфигурационные константы в `shustriy_config.script`.
- **No external files** (никаких json в gamedata).

**Testing**:
- **Manual playtest** через MO2: новая игра + сценарии Independent Test для каждого US.
- **Console verification**: `give_info`, `disable_info`, `spawn`, `xrs_show_npc_state` для триггеров; `pstor_dump` для состояния заказов (через DEV_MODE-only debug-команды).
- **Тест-чек-лист**: см. `quickstart.md`.
- **Нет автотестов** в Lua (X-Ray engine не поддерживает).

**Target Platform**: Windows x64, Anomaly 1.5.3 (Monolith x64). Тесты — на дев-машине автора + on-target проверка перед v1.0 RC.

**Project Type**: STALKER game mod (`mods-source/Z_SoC_1.2_Dev/` оверлей, junction в MO2 instance).

**Performance Goals**:
- ≥60 FPS, без просадок от F2-скриптов.
- Active timers — не более 5 одновременно (по числу категорий + квестовый).
- Pstor packet size — ≤500 байт packed (canonical estimate, см. [contracts/pstor.contract.md §5](./contracts/pstor.contract.md)). Первичный naive ≤256 байт target пересмотрен после учёта engine pstor key overhead (~30 байт/key × N keys); packed-schema под едиными ключами `nimble.o` / `nimble.q` снижает с ~2500 до 300-500 байт.
- Никаких per-frame проверок состояния (только event-driven через `CreateTimeEvent` + диалог-actions).

**Constraints**:
- **Constitution мода §8 п.1**: правки только в `mods-source/Z_SoC_1.2_Dev/`, никаких изменений в `[ANT]` / `[BS]`.
- **§8 п.3 DEV_MODE**: любое debug-логирование оборачивается в `valera_config.DEV_MODE`.
- **§8 п.4 Спавн через лор**: тайник + ПДА — единственный механизм доставки в v1.0.
- **§8 п.6 Тестирование = новая игра**: все Independent Tests запускаются с чистого старта.
- **Русский язык** для всех новых строк (диалоги, ПДА, имена предметов).
- **DLTX-патчи** для `esc_lager_shustryi.ltx`; никаких прямых правок файлов `[ANT]`.
- **Совместимость с F1**: `mod_esc_lager_shustryi.ltx` расширяется, не переписывается; alphabetical-order DLTX гарантирует, что F2-патч применяется поверх F1.
- **Pstor packet versioning**: при добавлении полей — bump packet version + миграция старых сейвов с дефолтами.

**Scale/Scope**:
- 1 NPC (`esc_shustryi`).
- 5 категорий заказов (pistol / assault / sniper / outfit / unique).
- ~3-5 drop_points (один на категорию, либо общий per-локация).
- 1 квестовая цепочка (1 этап = принести 1 предмет).
- ~25-30 новых строк диалога.
- ~3-5 ПДА-сообщений (заказ принят / доставка готова / квест выдан / квест принят / квест завершён).
- 1 новый уникальный ствол.

---

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

> Notes: `.specify/memory/constitution.md` v1.4.0 это constitution **`clai-helpers` CLI**, не STALKER-мода. Принципы I-V, VIII применяются к разработке AI-инфры репо и **N/A для F2** (F2 — модовая фича в `mods-source/`). Применяются: VI (review-gate перед /speckit.implement), VII (snapshot tags). Локальная "constitution мода" из [docs/roadmap.md §8](../../docs/roadmap.md) — отдельный набор правил для STALKER-разработки, проверяется отдельно.

### Principle VI — Cross-AI Review Gate (NON-NEGOTIABLE)

| Требование | Статус | План |
|------------|--------|------|
| `/speckit.analyze` PASS | ⏳ Pending | Запустится после `/speckit.tasks` |
| ≥2 external reviewers PASS | ⏳ Pending | Codex + Antigravity (или Gemini) — после tasks.md |

**Result**: Gate не блочит plan-фазу (gate применяется перед `/speckit.implement`). План соответствует требованию: review нужно запустить после `/speckit.tasks`.

### Principle VII — Artifact Versioning

| Требование | Статус |
|------------|--------|
| `clarify/002-nimble-trader-2/v1` | ✅ создан |
| `plan/002-nimble-trader-2/v1` | ⏳ создаётся в конце текущего шага |

**Result**: ✅ PASS.

### Constitution мода (docs/roadmap.md §8)

| Пункт | Статус | Где соблюдено |
|-------|--------|---------------|
| §8 п.1 Только в Z_SoC_1.2_Dev | ✅ | FR-030, Project Structure |
| §8 п.2 Бэкапы вне gamedata | ✅ N/A | F2 не создаёт `.backup`-файлы |
| §8 п.3 DEV_MODE флаг | ✅ | Раздел Constraints, все новые debug-ветки через `valera_config.DEV_MODE` |
| §8 п.4 Спавн через лор | ✅ | Главный принцип US-1, US-3; реализован через `inventory_box` + news_manager |
| §8 п.5 Один speckit = один worktree | ✅ | Ветка `002-nimble-trader-2` |
| §8 п.6 Тестирование = новая игра | ✅ | quickstart.md описывает чистые сценарии |
| §8 п.7 Логи >>> предположения | ✅ | Quick-scan фаза (D-4) перед implement |
| §8 п.8 Мокапы — закон | ✅ N/A | F2 не UI-фича |

**Result**: ✅ PASS.

### Constitution Check Verdict

✅ **PASS** — нет нарушений. Complexity Tracking пуст. Переход к Phase 0.

---

## Project Structure

### Documentation (this feature)

```text
specs/002-nimble-trader-2/
├── spec.md                  # ✅ Создан (specify + clarify)
├── plan.md                  # 🔄 Этот файл
├── research.md              # 🔄 Phase 0 — research-решения
├── data-model.md            # 🔄 Phase 1 — модели данных
├── quickstart.md            # 🔄 Phase 1 — playtest-инструкция
├── contracts/               # 🔄 Phase 1
│   ├── shustriy.script.contract.md      # API скрипта (функции, сигнатуры)
│   ├── dialogs.contract.md              # XML-контракты диалогов
│   ├── invulnerable.contract.md         # Расширение F1 invulnerable
│   ├── tm_quest.contract.md             # Task manifest квеста US-3
│   └── pstor.contract.md                # Pstor keys + packet format
├── reviews/                 # 🔄 будет создан в /speckit.review (codex.md, antigravity.md)
│   └── analyze.md           # 🔄 будет создан в /speckit.analyze
└── tasks.md                 # 🔄 будет создан в /speckit.tasks
```

### Source Code (repository root) — STALKER mod overlay

```text
mods-source/Z_SoC_1.2_Dev/
└── gamedata/
    ├── configs/
    │   ├── scripts/
    │   │   └── escape/
    │   │       ├── mod_esc_lager_shustryi.ltx           # ✏️ EDIT (F1, расширить invulnerable на F2-info)
    │   │       └── esc_village_shustryi.ltx             # ➕ NEW (логика статичной позиции в Деревне Новичков)
    │   ├── gameplay/
    │   │   ├── dialogs_escape_nimble.xml                # ✏️ EDIT (блок дубля, квестовая ветка, статус-запрос)
    │   │   ├── dialogs_escape_nimble_freedom.xml        # ➕ NEW (диалог "ты свободен" в плену → миграция)
    │   │   └── character_desc_soc_escape.xml            # ✏️ EDIT (привязать новые dialog refs к esc_shustryi)
    │   ├── misc/
    │   │   ├── tm_esc_shustryi_quest.ltx                # ➕ NEW (task manager: квест US-3)
    │   │   └── items/
    │   │       └── weapons/
    │   │           └── mod_wpn_unique_nimble.ltx        # ➕ NEW (DLTX-патч уникального ствола)
    │   ├── text/rus/
    │   │   ├── st_dialogs_escape_nimble.xml             # ✏️ EDIT (новые строки диалогов)
    │   │   ├── st_items_weapons.xml                     # ✏️ EDIT (имя "СПЕЦЗАКАЗ Шустрого")
    │   │   ├── st_tasks_escape.xml                      # ➕ NEW (тексты квеста US-3)
    │   │   └── st_pda_nimble.xml                        # ➕ NEW (тексты ПДА-уведомлений)
    │   └── system.ltx                                   # ✏️ EDIT (зарегистрировать новые dialogs + tm-файл)
    └── scripts/
        ├── shustriy.script                              # ✏️ EDIT (рефактор: orders → drop_point, pstor)
        ├── shustriy_config.script                       # ➕ NEW (константы: prices, orders_table, drop_points, timers)
        ├── shustriy_pstor.script                        # ➕ NEW (сериализация состояния заказов/квеста)
        ├── shustriy_dropbox.script                      # ➕ NEW (логика тайников: spawn / loot / cleanup)
        ├── shustriy_quest.script                        # ➕ NEW (US-3 квест: state machine, precondition/action handlers)
        ├── shustriy_migration.script                    # ➕ NEW (миграция NPC: action на дровник "ты свободен")
        └── valera_config.script                         # ✏️ EDIT (если нужно — флаги DEV_MODE для F2)
```

**Structure Decision**: STALKER game mod overlay (single project, junction-mounted в MO2).
- **Один scope**: `mods-source/Z_SoC_1.2_Dev/`. Никаких изменений в `[ANT]` / `[BS]`.
- **DLTX-патчи** для конфигов Anthology (`mod_*.ltx` pattern).
- **Новые скрипты** разделены по обязанностям (config / pstor / dropbox / quest / migration) — позволяет независимо тестировать и снижает риск регрессии в `shustriy.script`.
- **Diff-friendly**: каждый файл несёт ровно одну ответственность; новые файлы преобладают над правкой существующих.

---

## Phase 0: Outline & Research

См. [research.md](./research.md) для полного списка решений.

**Резюме**:

| Тема | Решение |
|------|---------|
| Лор-канал доставки | `inventory_box` (Anomaly-стандарт), spawn через `alife():create()` с уникальным story_id |
| ПДА-уведомление + метка на карте | `news_manager.send_tip` + `level.map_add_object_spot` для статичной метки тайника |
| Сохранение заказов | `xr_logic.pstor_pack_string` / `pstor_pack_number` под кастомные ключи в `pstor` Шустрого |
| Миграция NPC | DLTX-патч на `esc_lager_shustryi.ltx` — добавить exit-секцию в логику плена; новая логика `esc_village_shustryi.ltx` в смарт-террейне Деревни Новичков |
| Триггер миграции | Action в диалоге `dialog_freedom` ставит info `esc_shustryi_freed`, схема `xr_smart_terrain` переключает работу NPC |
| Расширение F1 invulnerable | Перепишем F1's условие `{+esc_kill_bandits_quest_kill}` на `{-esc_shustryi_quest_unique_completed -esc_shustryi_quest_unique_declined}` (т.е. invulnerable пока квест не закрыт). До зачистки АТП — defacto тоже работает (info_portion не выдан). |
| База уникального ствола | `wpn_groza_nimble` (есть в orders_table, штурмовая категория) — клон с уникальной секцией `wpn_groza_unique_nimble_v1` |
| Квест US-3 цепочка | Одношаговая: принеси `quest_item_shustryi_v1` (artefact-флешка) из заданной точки на Кордоне/Свалке. Точная локация — quick-scan |
| Drop point координаты | Динамический выбор из таблицы 3-5 предопределённых safe-spots на текущей локации актора (Кордон / Свалка). Если игрок не на Кордоне — drop на Кордон-сейфпойнт ближе к Сидоровичу |

**Все NEEDS CLARIFICATION закрыты** (resolved выбором defaults или smoke-tests в quick-scan).

---

## Phase 1: Design & Contracts

**Outputs** (созданы в этом запуске):

| Артефакт | Описание |
|---------|----------|
| [data-model.md](./data-model.md) | Entity Шустрый (state machine), Order, DropPoint, Courier (исключён), Quest; pstor packet structure |
| [contracts/shustriy.script.contract.md](./contracts/shustriy.script.contract.md) | Публичный API скрипта (precondition/action функции для диалога; внутренний API между модулями) |
| [contracts/dialogs.contract.md](./contracts/dialogs.contract.md) | XML-контракты для трёх диалоговых деревьев + character_desc привязка |
| [contracts/invulnerable.contract.md](./contracts/invulnerable.contract.md) | DLTX-расширение F1 + новая логика `esc_village_shustryi.ltx` |
| [contracts/tm_quest.contract.md](./contracts/tm_quest.contract.md) | Task manager XML для квеста US-3 (`tm_esc_shustryi_quest.ltx`) |
| [contracts/pstor.contract.md](./contracts/pstor.contract.md) | Pstor keys, packet versioning, миграция старых сейвов |
| [quickstart.md](./quickstart.md) | Playtest-инструкция: новая игра → сценарии Independent Test |

---

## Post-Design Constitution Re-check

После Phase 1 (data-model + contracts):

| Принцип | Re-check | Note |
|---------|----------|------|
| VI Cross-AI Review Gate | ⏳ Pending /speckit.review | Не блочит plan |
| VII Artifact Versioning | ✅ `plan/002-nimble-trader-2/v1` будет создан в snapshot шаге |
| Мод §8 п.1 (только Z_SoC) | ✅ Все файлы в Project Structure под `mods-source/Z_SoC_1.2_Dev/` |
| Мод §8 п.3 (DEV_MODE) | ✅ Pstor dump-команды + verbose logging — за DEV_MODE гейтом |
| Мод §8 п.4 (Спавн через лор) | ✅ inventory_box + news_manager — нет direct spawn в actor inventory |
| Мод §8 п.5 (worktree) | ✅ `002-nimble-trader-2` |
| Мод §8 п.6 (новая игра) | ✅ quickstart.md покрывает |
| Мод §8 п.7 (логи) | ✅ DEV_MODE info-logs на каждом state transition |

✅ **Re-check PASS**. Готов к `/speckit.tasks`.

---

## Complexity Tracking

> Fill ONLY if Constitution Check has violations that must be justified.

(пусто — нарушений нет)

---

## Stop here

Команда `/speckit.plan` останавливается после Phase 1.

**Next**: `/speckit.tasks` для генерации `tasks.md` с dependency-графом и agent-routing.
