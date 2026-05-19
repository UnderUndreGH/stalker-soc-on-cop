# Implementation Plan: F4 — Адаптация сюжета Shadow of Chernobyl

**Branch**: `004-soc-storyline-port` | **Date**: 2026-05-19 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/004-soc-storyline-port/spec.md`
**Stage tags**: [`spec/004-soc-storyline-port/v1`](./spec.md) → [`clarify/004-soc-storyline-port/v1`](./spec.md) → `plan/004-soc-storyline-port/v1` (этот документ)

---

## Summary

F4 закрывает **сюжетный кор мода SoC 1.2** — XL фича (2-4 недели), объединяющая 6 user stories по 3 priority уровням:

1. **US-1 (P1)** — Critical path Сидорович → ЧАЭС, default Wishmaster ending, 1 playthrough ≤20h без вылетов.
2. **US-2 (P1)** — `soc_compat.script` Lua-прокладка для legacy ТЧ-функций (`give_info`, `disable_info_portion`, `has_alife_info`, `give_actor`, `kill_actor` + quick-scan-найденные). Без этого US-1 не работает.
3. **US-3 (P2)** — Все 16 ТЧ-локаций доступны через DEV-команду `jump_to_level` + level-changer переходы по critical path.
4. **US-4 (P2)** — 5 ключевых NPC (Сидорович/Барин/Сахаров/Стрелок/Доктор) story-protected через **F1 invulnerable extension** (Q4=A): DLTX-patches на logic-секции с `invulnerable = {+<quest_done>} false, true`.
5. **US-5 (P3)** — Все 7 канонических ТЧ-эндингов (Q3=B): default Wishmaster + 4 false Wishmaster (Богатство/Бессмертие/Прозрение/Зеркало) + Monolith + True Strelok. Тестирование через DEV-команду `force_ending <name>` минимизирует playtest cost.
6. **US-6 (P3)** — Story IDs мигрированы в reserved range `200000..299999`, без коллизий с F1/F2/F3a и Anthology native IDs.

Технически: новый файл `soc_compat.script` + `mod_system_storyids.ltx` + DLTX-patches на 5 logic-секций (`mod_<level>_<npc>.ltx`) + DEV-команды через `xr_effects` extension. **Карты** (Q1=A) — Anomaly/Anthology baseline, никаких Stason174-визуалов. **Геометрия Кордона** (Q2=A) — расширенная Anthology-version. Никаких новых текстур, моделей, ассетов — только Lua + LTX integration с уже готовым Anthology-портом ТЧ-сюжета.

---

## Technical Context

**Language/Version**: Lua 5.1 (X-Ray engine scripting), LTX (DLTX патчи через `mod_*.ltx` pattern), XML (character_desc overrides если потребуется).

**Primary Dependencies**:

- **X-Ray engine API**: `db.actor:give_info_portion()`, `db.actor:disable_info_portion()`, `db.actor:has_info()`, `alife()`, `level.change_game_vertex()`, `xr_logic.story_obj_by_id()`, `xr_effects.*`, `CreateTimeEvent`, `time_global()`.
- **Anomaly framework**: `xr_conditions`, `xr_effects` (для DEV-команд `dump_*`, `jump_to_level`, `force_ending`), `news_manager` (для quest notifications), `task_manager` (для quest tracking).
- **Anthology baseline**: ТЧ-портированные локации (16 штук в `[ANT]/gamedata/configs/levels.ltx`), character_desc-профили ТЧ-NPC, диалоги ТЧ-quests, готовые info_portion цепочки в `gameplay/info_*.xml`.
- **F0 baseline**: `valera_config.script` (DEV_MODE, +DEV_F4_VERBOSE флаг).
- **F1 contract**: DLTX-pattern `mod_<level>_<npc>.ltx` — расширяется для 5 F4 NPC.
- **F2 contract**: `shustriy_*.script` модули — F4 не трогает (cross-section regression test SC-091).
- **F3a contract**: SoCHUD класс активен — F4 не трогает.

**Storage**:

- **Persistent**: engine save format Anomaly (1 save = 1 .scop файл). Story IDs reserved range `200000..299999` живёт в save через `xr_logic.story_obj_by_id` engine API.
- **Volatile**: `mod_system_storyids.ltx` — статическая mapping таблица, не пишется в save.
- **Quest state**: info_portion'ы (engine-managed, в save).
- **No new pstor schema** — F4 НЕ создаёт собственных pstor-ключей (отличие от F2). Все state — через info_portion'ы.

**Testing**:

- **Manual playtest** через MO2: новая игра + полное прохождение US-1 critical path (12-20h).
- **DEV_MODE команды**: `dump_story_ids`, `dump_info_portions`, `jump_to_level <name>`, `force_ending <name>` — все за DEV_MODE гейтом (FR-093).
- **Cross-section regression**: F0+F1+F2+F3a acceptance criteria продолжают выполняться при F4 active (SC-091).
- **Log analysis**: grep `_appdata_/logs/xray_<username>.log` на отсутствие `attempt to call global` errors (SC-010) и lua fatal exceptions (SC-002, SC-011).
- **Нет автотестов** — X-Ray engine не поддерживает Lua unit-тесты.

**Target Platform**: Windows x64, Anomaly 1.5.3 (Monolith x64) + Anthology 2.0. Тесты — на дев-машине автора с MO2 junction-конфигурацией.

**Project Type**: STALKER game mod (`mods-source/Z_SoC_1.2_Dev/` оверлей, junction-mounted в MO2 instance).

**Performance Goals**:

- **FPS ≥30** на минимальных настройках в 5/5 точечных проверках (Кордон, Бар, Янтарь, Радар, ЧАЭС) — критерий приёмки ТЗ (SC-005, FR-094).
- **0 crashes** за 20h полное прохождение (SC-002).
- **0 soft-lock-ов** в critical path (SC-003).
- **`soc_compat.script` overhead**: ≤10μs per shim call. Большинство shim'ов — простые forward-reference, performance impact пренебрежим.
- **Loading times между локациями**: ≤30 сек (inherits from Anthology base, не optimization target F4).

**Constraints**:

- **Constitution мода §8 п.1**: правки **только** в `mods-source/Z_SoC_1.2_Dev/`. Никаких изменений в `[ANT]`/`[BS]`/других модов. DLTX-патчи overrides на Anthology-конфиги.
- **§8 п.2** (Бэкапы вне gamedata): N/A — F4 не создаёт `.backup`.
- **§8 п.3 DEV_MODE**: все debug-принты и DEV-команды обёрнуты `if valera_config.DEV_MODE then` (FR-091, FR-093). Per-frame logs — двойной гейт через `DEV_F4_VERBOSE` флаг.
- **§8 п.4 Спавн через лор**: FR-002 (стартовый инвентарь Сидоровича — лор-точка), Anthology native quest-rewards для остального.
- **§8 п.6 Тестирование = новая игра**: SC-001..SC-005 — playthrough от новой игры (A-4).
- **§8 п.7 Логи >>> предположения**: SC-002/SC-004/SC-010/SC-011 — прямые требования логов.
- **§8 п.8 Мокапы — закон**: N/A — F4 не UI-фича.
- **Русский язык** для всех новых строк (диалогов, ПДА, имён предметов).
- **Q1=A** (карты): Anomaly/Anthology only, никаких Stason174-визуалов в v1.0.
- **Q2=A** (геометрия Кордона): расширенная Anthology baseline.
- **Q3=B** (концовки): все 7 канонических ТЧ-эндингов.
- **Q4=A** (NPC protection): F1 invulnerable extension через DLTX-patches.

**Scale/Scope**:

- **3 новых Lua-скрипта** в `gamedata/scripts/`:
  - `soc_compat.script` (~200 LOC: ≤20 shim functions + pcall wrappers + DEV log)
  - `soc_compat_dev.script` (~100 LOC: DEV-команды `dump_*`, `jump_to_level`, `force_ending`)
  - `valera_endings.script` (~150 LOC: 7-endings dispatcher + info_portion triggers + game-over flow)
- **1 новый LTX-файл** в `gamedata/configs/`:
  - `mod_system_storyids.ltx` (~50 entries: ТЧ-story_id → Anomaly range mapping)
- **5 DLTX-патчей** в `gamedata/configs/scripts/<level>/`:
  - `mod_esc_sidorovich.ltx` (invulnerable + dialog binding)
  - `mod_gar_barin.ltx`
  - `mod_yan_sakharov.ltx`
  - `mod_x10_strelok.ltx`
  - `mod_yan_doctor.ltx`
- **1 patch в `valera_config.script`**: добавить `DEV_F4_VERBOSE = false` флаг.
- **0 patches в `system.ltx`** (resolved Gemini PR#7 feedback 2026-05-19): DLTX auto-merge для `mod_system_storyids.ltx` устраняет необходимость system.ltx includes; Lua scripts в `gamedata/scripts/` автоматически discovered engine'ом.
- **0 новых текстур / 0 новых моделей / 0 новых звуков** — используем Anthology assets.
- **Quick-scan items**: 8 (см. research.md §QS-1..QS-8) — все non-blocking, defaults зафиксированы.

---

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

> Notes: `.specify/memory/constitution.md` v1.4.0 это constitution **`clai-helpers` CLI** (upstream-репо), не STALKER-мода. Принципы I-V, VIII применяются к разработке AI-инфры репо и **N/A для F4** (F4 — модовая фича). Применяются: VI (review-gate перед `/speckit.implement`), VII (snapshot tags). Локальная "constitution мода" из [`docs/roadmap.md §8`](../../docs/roadmap.md) — отдельный набор правил для STALKER-разработки.

### Principle VI — Cross-AI Review Gate (NON-NEGOTIABLE)

| Требование | Статус | План |
|------------|--------|------|
| `/speckit.analyze` PASS | ⏳ Pending | После `/speckit.tasks` |
| ≥2 external reviewers PASS | ⏳ Pending | Codex + Antigravity (или Gemini) — после tasks.md |

**Result**: Gate не блочит plan-фазу. План соответствует требованию: review запускается после `/speckit.tasks`.

### Principle VII — Artifact Versioning

| Требование | Статус |
|------------|--------|
| `spec/004-soc-storyline-port/v1` | ✅ создан (specify snapshot) |
| `clarify/004-soc-storyline-port/v1` | ✅ создан (clarify snapshot) |
| `plan/004-soc-storyline-port/v1` | ⏳ создаётся в конце текущего шага |

**Result**: ✅ PASS.

### Constitution мода (docs/roadmap.md §8)

| Пункт | Статус | Где соблюдено |
|-------|--------|---------------|
| §8 п.1 Только в Z_SoC_1.2_Dev | ✅ | Constraints + Project Structure — все файлы под `mods-source/Z_SoC_1.2_Dev/` |
| §8 п.2 Бэкапы вне gamedata | ✅ N/A | F4 без `.backup`-файлов |
| §8 п.3 DEV_MODE флаг | ✅ | FR-091, FR-093; `DEV_F4_VERBOSE` flag; все DEV-команды гейтнуты |
| §8 п.4 Спавн предметов через лор | ✅ | FR-002 (Сидорович стартовый набор — лор-точка); остальное — Anthology native rewards |
| §8 п.5 Один speckit = один worktree | ✅ | Ветка `004-soc-storyline-port` |
| §8 п.6 Тестирование = новая игра | ✅ | SC-001..SC-005 — A-4 new game, quickstart описывает чистые сценарии |
| §8 п.7 Логи >>> предположения | ✅ | SC-002, SC-004, SC-010, SC-011 — прямые требования логов; quick-scan на implement-фазе через grep |
| §8 п.8 Мокапы — закон | ✅ N/A | F4 не UI-фича. UI-канон закрывается F3a/b/c/d/e отдельно |

**Result**: ✅ PASS.

### Constitution Check Verdict

✅ **PASS** — нет нарушений. Complexity Tracking пуст. Переход к Phase 0.

---

## Project Structure

### Documentation (this feature)

```text
specs/004-soc-storyline-port/
├── spec.md                              # ✅ Создан (specify + clarify, Q1/Q2/Q3/Q4 resolved)
├── plan.md                              # 🔄 Этот файл
├── research.md                          # 🔄 Phase 0 — R-1..R-8 + QS-1..QS-8
├── data-model.md                        # 🔄 Phase 1 — 6 entities
├── quickstart.md                        # 🔄 Phase 1 — playtest matrix
├── contracts/                           # 🔄 Phase 1
│   ├── soc_compat.contract.md           # Shim API + pcall wrapper pattern
│   ├── story_ids.contract.md            # Migration table + reserved range
│   ├── invulnerable_extension.contract.md   # DLTX patches для 5 NPC (extends F1)
│   ├── dev_commands.contract.md         # DEV-команды (dump_*, jump_to_level, force_ending)
│   ├── location_manifest.contract.md    # 16-location status table
│   └── endings.contract.md              # 7 endings trigger map + dispatcher
├── checklists/
│   └── requirements.md                  # ✅ Создан (specify)
├── reviews/                             # 🔄 будет создан в /speckit.review + /speckit.analyze
└── tasks.md                             # 🔄 будет создан в /speckit.tasks
```

### Source Code (repository root) — STALKER mod overlay

```text
mods-source/Z_SoC_1.2_Dev/
└── gamedata/
    ├── configs/
    │   ├── scripts/
    │   │   ├── escape/
    │   │   │   └── mod_esc_sidorovich.ltx          # ➕ NEW — invulnerable + dialog bind для Сидоровича
    │   │   ├── garbage/
    │   │   │   └── mod_gar_barin.ltx               # ➕ NEW — Барин
    │   │   ├── yantar/
    │   │   │   ├── mod_yan_sakharov.ltx            # ➕ NEW — Сахаров
    │   │   │   └── mod_yan_doctor.ltx              # ➕ NEW — Доктор (если присутствует на Янтаре)
    │   │   └── x10/
    │   │       └── mod_x10_strelok.ltx             # ➕ NEW — Стрелок
    │   └── mod_system_storyids.ltx                # ➕ NEW — ТЧ→Anomaly story_id mapping (DLTX auto-merge; no system.ltx edit needed)
    └── scripts/
        ├── soc_compat.script                       # ➕ NEW — shim layer для legacy ТЧ-функций
        ├── soc_compat_dev.script                   # ➕ NEW — DEV-команды (dump_*, jump_to_level, force_ending)
        ├── valera_endings.script                   # ➕ NEW — 7-endings dispatcher
        └── valera_config.script                    # ✏️ EDIT — добавить DEV_F4_VERBOSE = false
```

**Structure Decision**: STALKER game mod overlay (single project, junction-mounted в MO2).

- **Один scope**: `mods-source/Z_SoC_1.2_Dev/`. Никаких изменений в `[ANT]`/`[BS]`/других модах.
- **DLTX-patches pattern** (`mod_*.ltx`) для NPC logic-секций — наследуется от F1/F2.
- **Новые скрипты** разделены по обязанностям (compat / dev / endings) — diff-friendly, F-numbering в именах НЕ светится (constitution мода §14.1 anti-pattern equivalent).
- **5 DLTX-patches распределены по level-папкам** — облегчает merge conflict resolution с другими F-features.
- **`mod_system_storyids.ltx`** — единая mapping таблица в одном файле для аудита.

---

## Phase 0: Outline & Research

См. [research.md](./research.md) для полного списка решений (R-1..R-8) и quick-scan checklist (QS-1..QS-8).

**Резюме**:

| Тема | Решение |
|------|---------|
| R-1 soc_compat функции (US-2, FR-010..014) | Lua module с registry-table формата `{name=, forward=, fallback=, source=}`; pcall-wrapper на всё; DEV-log shim coverage |
| R-2 Critical path info_portions (US-1, FR-003) | Quick-scan Anthology ТЧ-info-цепочки + наша master-таблица в `valera_endings.script` |
| R-3 Story IDs миграция (US-6, FR-080..083) | LTX-формат `mod_system_storyids.ltx` с reserved range `200000..299999`; collision detection через `dump_story_ids` DEV-command |
| R-4 Locations manifest (US-3, FR-020..023) | `jump_to_level` reuses `xr_effects` API; missing/merged локации = известные ограничения через FR-022 |
| R-5 Endings dispatcher (US-5, FR-060..062, FR-070) | `valera_endings.script` с 7-entry table; trigger через info_portion match; force_ending DEV-команда для testing |
| R-6 F1 invulnerable extension (US-4, FR-035) | DLTX-patches на 5 NPC logic-секций; формат `invulnerable = {+<quest_done>} false, true`; F1 roster expand pattern |
| R-7 DEV команды (FR-093) | `xr_effects` registration + `soc_compat_dev.script` модуль; все за `valera_config.DEV_MODE` гейтом |
| R-8 Архитектура модулей (FR-090) | 3 файла (compat + dev + endings) + 1 LTX + 5 DLTX-patches |

**Все NEEDS CLARIFICATION закрыты** на уровне defaults. Quick-scan items (QS-1..QS-8) уточняют точные имена API и список ТЧ-функций — без переписывания contracts.

---

## Phase 1: Design & Contracts

**Outputs** (созданы в этом запуске):

| Артефакт | Описание |
|---------|----------|
| [data-model.md](./data-model.md) | 6 entities: Critical Path Quest Chain, Info Portion Migration Table, Story ID Migration Table, Compat Shim Function, Ending Variant, Location Manifest. State transitions, инварианты, no-pstor note. |
| [contracts/soc_compat.contract.md](./contracts/soc_compat.contract.md) | Публичный API `soc_compat.script` — registry-table, shim sigs (`give_info`, `disable_info_portion`, `has_alife_info`, `give_actor`, `kill_actor`, ...), pcall-wrapper, DEV-log coverage |
| [contracts/story_ids.contract.md](./contracts/story_ids.contract.md) | LTX-формат `mod_system_storyids.ltx`, reserved range, conflict detection, save/load semantics |
| [contracts/invulnerable_extension.contract.md](./contracts/invulnerable_extension.contract.md) | DLTX-template для 5 NPC, F1 roster expand pattern, info_portion guard conditions |
| [contracts/dev_commands.contract.md](./contracts/dev_commands.contract.md) | DEV-команды (`dump_story_ids`, `dump_info_portions`, `jump_to_level <name>`, `force_ending <name>`), registration через `xr_effects` |
| [contracts/location_manifest.contract.md](./contracts/location_manifest.contract.md) | 16-location table (Кордон..Саркофаг) со статусом (`present`/`merged`/`missing`), level_changer matrix |
| [contracts/endings.contract.md](./contracts/endings.contract.md) | 7 endings (default Wishmaster + 4 false + Monolith + True Strelok) + dispatcher signature + force-trigger semantics |
| [quickstart.md](./quickstart.md) | Manual playtest: US-1 (full critical path 12-20h) + US-2 (30min Cordon log check) + US-3 (16 jumps) + US-4 (5 NPC checks) + US-5 (7 endings via force_ending) + US-6 (save/load story_ids) + cross-section regression |

### Agent context update

Запускается после написания всех артефактов:

```powershell
.specify\scripts\powershell\update-agent-context.ps1 -AgentType claude
```

---

## Post-Design Constitution Re-check

После Phase 1 (data-model + contracts):

| Принцип | Re-check | Note |
|---------|----------|------|
| VI Cross-AI Review Gate | ⏳ Pending /speckit.review | Не блочит plan |
| VII Artifact Versioning | ✅ `plan/004-soc-storyline-port/v1` будет создан в snapshot шаге |
| Мод §8 п.1 (только Z_SoC) | ✅ Все файлы в Project Structure под `mods-source/Z_SoC_1.2_Dev/` |
| Мод §8 п.2 (бэкапы) | ✅ N/A — F4 без `.backup` |
| Мод §8 п.3 (DEV_MODE) | ✅ `DEV_F4_VERBOSE` флаг; все DEV-команды гейтнуты |
| Мод §8 п.4 (спавн через лор) | ✅ FR-002 Сидорович стартовый набор; остальное — Anthology native rewards |
| Мод §8 п.5 (worktree) | ✅ `004-soc-storyline-port` |
| Мод §8 п.6 (новая игра) | ✅ quickstart.md покрывает |
| Мод §8 п.7 (логи) | ✅ SC-002/SC-004/SC-010/SC-011 — прямые log requirements |
| Мод §8 п.8 (мокапы) | ✅ N/A |

✅ **Re-check PASS**. Готов к `/speckit.tasks`.

---

## Complexity Tracking

> Fill ONLY if Constitution Check has violations that must be justified.

(пусто — нарушений нет)

---

## Stop here

Команда `/speckit.plan` останавливается после Phase 1.

**Next**: `/speckit.tasks` для генерации `tasks.md` с dependency-графом и agent-routing.
