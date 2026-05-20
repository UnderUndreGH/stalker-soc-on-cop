# Implementation Plan: F6 v2 — Бес (Свалка) + Anthology guides integration

> # ❌ PLAN SUPERSEDED — F6 KILLED 2026-05-20
>
> **Reason**: empirical finding that "Бес" уже implemented in Anthology 2.0 as `gar_hellcar` (25 файлов реализуют его). F6 spec premise was based on incomplete quick-scan (looked for `gar_bes` internal name, missed cp1251 display-name "Бес" in localization files).
>
> **See**: [spec.md §0.5 KILL RATIONALE](./spec.md#05-kill-rationale-2026-05-20) для evidence + lessons learned.
>
> Plan preserved as historical record per Constitution Principle VII. **Do not implement.** Architecture decisions (R-1..R-12, QS-1..QS-5, 3 entities, 4 contracts) remain as documented reasoning for future reference but are no longer actionable.

**Branch**: `005-guides-fast-travel` | **Date**: 2026-05-19 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/005-guides-fast-travel/spec.md`
**Stage tags**: [`spec/005-guides-fast-travel/v1`](./spec.md) → [`clarify/005-guides-fast-travel/v1`](./spec.md) → `plan/005-guides-fast-travel/v1` → `killed/005-guides-fast-travel/v1` (этот документ)

---

## Summary

F6 v2 (post-reduction после Anthology finding 2026-05-19) — **узкая фича S/M (1-3 dev-days)**, объединяет 2 user stories:

1. **US-1 (P1)** — Создание `gar_bes` (Свалка neutral safe-spot, трейдер + квестодатель + F1-invulnerable до завершения его quest).
2. **US-2 (P2)** — Лор-полировка диалогов Беса в "блатной" ТЧ-style.

**Out of scope** (closed by Anthology native через `tasks_guide.script`):

- Создание Проводник named NPC
- Fast-travel mechanism
- Тарификация модель (Anthology native fixed 1000 RU)
- Travel destinations matrix
- Storyline блокировки destinations

Технически: новый dialog XML (`dialogs_garbage_bes.xml`) + новый LTX logic (`gar_bes.ltx`) + character_desc XML patch (`mod_character_desc_garbage.xml`) + новый Lua-quest (`gar_bes_quest.script` ~80 LOC если нужен) + 1 DLTX-patch (`mod_gar_bes.ltx` F1 invulnerable extension) + 1 entry в `mod_system_storyids.ltx` (F4 extension).

---

## Technical Context

**Language/Version**: Lua 5.1 (X-Ray engine scripting), XML 1.0 (character_desc + dialogs), LTX (DLTX patches + logic секция).

**Primary Dependencies**:

- **X-Ray engine API**: `db.actor:give_info_portion()`, `db.actor:has_info()`, `db.actor:money()` / `give_money()`, `alife():create()` (для quest item spawn), `xr_logic.story_obj_by_id()`.
- **Anomaly framework**: `xr_conditions`, `xr_effects`, `news_manager`, `task_manager` (PDA quest tracking), `dialogs.relocate_money_to_actor` (canonical Anomaly API для NPC→actor платежей per Gemini-PR9-#1).
- **Anthology baseline**: `tasks_guide.script` (SadBlackFox — guide system, unmodified), generic stalker character profiles в `character_desc_soc_*.xml`, smart_terrain network на Свалке (`l02_garbage` level).
- **F0 baseline**: `valera_config.script` (DEV_MODE).
- **F1 contract**: DLTX pattern `mod_<level>_<npc>.ltx` — reuse для Беса.
- **F4 contract**: `mod_system_storyids.ltx` — extend с Section E entry `gar_bes = 200510`.

**Storage**:

- **Persistent**: engine save format Anomaly. `bes_quest_given` / `bes_quest_done` info portions engine-managed. story_id 200510 в save tracked engine.
- **Volatile**: `gar_bes_quest_config.script` (если нужен) — static таблица required_items + reward_RU.
- **No new pstor schema**.

**Testing**:

- **Manual playtest** через MO2 + новая игра. Tester scenario: новая игра → Свалка → найти Бес → trade + quest. ≤1h playtime budget.
- **Anthology integration verify**: travel из Кордона на Свалку через Anthology native guide → Бес findable.
- **Cross-section regression**: F0+F1+F2+F3a+F4 acceptance non-regress (SC-091).
- **Log analysis**: 0 lua errors при Бес interaction.

**Target Platform**: Windows x64, Anomaly 1.5.3 (Monolith x64) + Anthology 2.0. Тесты на дев-машине автора.

**Project Type**: STALKER game mod (`mods-source/Z_SoC_1.2_Dev/` оверлей, junction-mounted в MO2).

**Performance Goals**:

- **FPS ≥30** на минимальных (стандартный ТЗ criterion).
- **0 crashes** за 1h playtime с активным F6.
- **Бес dialog open latency**: ≤500мс (engine-standard, не optimization target F6).
- **Quest progress check**: O(1) info_portion check per dialog branch.

**Constraints**:

- **Constitution мода §8 п.1**: правки **только** в `mods-source/Z_SoC_1.2_Dev/`. Anthology `tasks_guide.script` НЕ модифицируется.
- **§8 п.3 DEV_MODE**: debug prints обёрнуты `if valera_config.DEV_MODE then`.
- **§8 п.4 Спавн через лор**: Бес trade items через standard dialog mechanism (lore-wrapped); никаких script-spawn в inventory.
- **§8 п.6 Тестирование = новая игра**: SC-001..005 — new game.
- **§8 п.7 Логи >>> предположения**: SC-005, quick-scan на implement-фазе.
- **§8 п.8 Мокапы — закон**: N/A (F6 не UI-фича).
- **Русский язык** для всех Бес dialog phrases (lore consistency, ТЧ-блатной стиль).
- **Resolved decisions**: Q1=A (Anthology native pricing), Q2=A (Бес neutral safe-spot), scope-reset=A (Бес-only).

**Scale/Scope**:

- **8 новых файлов** + 2 EDIT (GLM-F5: count actual list ниже — gar_bes.ltx + mod_gar_bes.ltx + trade_garbage_bes.ltx + dialogs_garbage_bes.xml + mod_character_desc_garbage.xml + st_dialogs_garbage_bes.xml + tm_gar_bes_quest.ltx + gar_bes_quest.script = 8 NEW; mod_system_storyids.ltx + system.ltx = 2 EDIT):
  - `gamedata/configs/scripts/garbage/gar_bes.ltx` (NEW, ~30 LOC — logic секция)
  - `gamedata/configs/scripts/garbage/mod_gar_bes.ltx` (NEW, ~5 LOC — DLTX invulnerable extension)
  - `gamedata/configs/scripts/garbage/trade_garbage_bes.ltx` (NEW, ~30 LOC — trader item filters + prices per data-model.md Bes Trade Inventory)
  - `gamedata/configs/gameplay/dialogs_garbage_bes.xml` (NEW, ~100 LOC — 3 dialog branches)
  - `gamedata/configs/creatures/mod_character_desc_garbage.xml` (NEW, ~30 LOC — Бес profile)
  - `gamedata/configs/text/rus/st_dialogs_garbage_bes.xml` (NEW, ~50 LOC — Russian phrases)
  - `gamedata/configs/mod_system_storyids.ltx` (EDIT, +1 entry)
  - `gamedata/configs/misc/tm_gar_bes_quest.ltx` (NEW, ~20 LOC — task manifest)
  - `gamedata/scripts/gar_bes_quest.script` (NEW, ~80 LOC — quest state machine + actions/preconditions)
  - `gamedata/configs/system.ltx` (EDIT, +1 line — register dialogs_garbage_bes if нужно через DLTX)
- **0 новых текстур / 0 моделей / 0 звуков** — используем Anomaly stock assets.
- **Quick-scan items**: 5 (см. research.md §QS-1..QS-5).

---

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

> Notes: `.specify/memory/constitution.md` v1.4.0 — constitution `clai-helpers` CLI. Principles I-V, VIII N/A для F6. Применяются: VI (review-gate перед `/speckit.implement`), VII (snapshot tags). Constitution мода (`docs/roadmap.md §8`) — отдельный набор.

### Principle VI — Cross-AI Review Gate (NON-NEGOTIABLE)

| Требование | Статус | План |
|------------|--------|------|
| `/speckit.analyze` PASS | ⏳ Pending | После `/speckit.tasks` |
| ≥2 external reviewers PASS | ⏳ Pending | Codex + Antigravity / Gemini |

**Result**: Gate не блочит plan. PASS expected.

### Principle VII — Artifact Versioning

| Требование | Статус |
|------------|--------|
| `spec/005-guides-fast-travel/v1` | ✅ создан |
| `clarify/005-guides-fast-travel/v1` | ✅ создан |
| `plan/005-guides-fast-travel/v1` | ⏳ создаётся в snapshot шаге |

**Result**: ✅ PASS.

### Constitution мода (docs/roadmap.md §8)

| Пункт | Статус | Где |
|-------|--------|-----|
| §8 п.1 Только в Z_SoC_1.2_Dev | ✅ | Project Structure |
| §8 п.2 Бэкапы вне gamedata | ✅ N/A | F6 без `.backup` |
| §8 п.3 DEV_MODE флаг | ✅ | FR-091; reuse F0 valera_config infrastructure |
| §8 п.4 Спавн через лор | ✅ | Trade items через стандартный dialog mechanism; quest item spawn через `alife():create()` в quest location |
| §8 п.5 Один speckit = один worktree | ✅ | Ветка `005-guides-fast-travel` |
| §8 п.6 Тестирование = новая игра | ✅ | SC-001..005 — A-7 |
| §8 п.7 Логи >>> предположения | ✅ | SC-005 (0 lua errors) + quick-scan D-7 |
| §8 п.8 Мокапы — закон | ✅ N/A | F6 не UI |

**Result**: ✅ PASS.

### Constitution Check Verdict

✅ **PASS** — нет нарушений. Complexity Tracking пуст. Переход к Phase 0.

---

## Project Structure

### Documentation (this feature)

```text
specs/005-guides-fast-travel/
├── spec.md                              # ✅ Создан (specify + clarify, scope-reset + Q1/Q2 resolved)
├── plan.md                              # 🔄 Этот файл
├── research.md                          # 🔄 Phase 0 — R-1..R-8 + QS-1..QS-5
├── data-model.md                        # 🔄 Phase 1 — 3 entities (NPC + Inventory + Quest)
├── quickstart.md                        # 🔄 Phase 1 — playtest scenarios
├── contracts/                           # 🔄 Phase 1
│   ├── gar_bes_npc.contract.md          # character_desc + LTX logic + smart_terrain binding
│   ├── gar_bes_dialog.contract.md       # dialog XML structure + phrase requirements
│   ├── gar_bes_quest.contract.md        # task manifest + info_portion chain + state machine
│   └── gar_bes_invulnerable.contract.md # F1 DLTX extension pattern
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
    │   ├── creatures/
    │   │   └── mod_character_desc_garbage.xml      # ➕ NEW — gar_bes profile DLTX-patch
    │   ├── gameplay/
    │   │   └── dialogs_garbage_bes.xml             # ➕ NEW — 3 dialog branches
    │   ├── misc/
    │   │   └── tm_gar_bes_quest.ltx                # ➕ NEW — quest task manifest
    │   ├── scripts/
    │   │   └── garbage/
    │   │       ├── gar_bes.ltx                     # ➕ NEW — logic секция (walker scheme + smart_terrain)
    │   │       ├── mod_gar_bes.ltx                 # ➕ NEW — F1 invulnerable DLTX-patch
    │   │       └── trade_garbage_bes.ltx           # ➕ NEW — trader buy/sell filters + prices (10 items)
    │   ├── text/rus/
    │   │   └── st_dialogs_garbage_bes.xml          # ➕ NEW — Russian "блатной" phrases
    │   ├── mod_system_storyids.ltx                 # ✏️ EDIT — Section E: gar_bes = 200510
    │   └── system.ltx                              # ✏️ EDIT — register dialogs_garbage_bes (через DLTX `mod_system_*.ltx` если нужно)
    └── scripts/
        └── gar_bes_quest.script                    # ➕ NEW (~80 LOC) — quest state machine
```

**Structure Decision**: STALKER game mod overlay (single project).

- **Один scope**: `mods-source/Z_SoC_1.2_Dev/`. Anthology `tasks_guide.script` не трогаем (FR-041, constitution §8.1).
- **DLTX patches** для extensions (`mod_*.ltx` pattern из F1/F2/F4).
- **7 новых файлов** + 2 edits (1 в `mod_system_storyids.ltx`, optional 1 в `system.ltx`).
- **Mirror F2 pattern** (Шустрый 2.0) для quest mechanics — но **проще**, поскольку Бес — side-trader без миграции / без множественных категорий заказов.

---

## Phase 0: Outline & Research

См. [research.md](./research.md) для полного списка решений (R-1..R-8) + quick-scan checklist (QS-1..QS-5).

**Резюме**:

| Тема | Решение |
|------|---------|
| R-1 Bес community/faction | `stalker_marginal` community (нейтральный, не bandit-warfare-prone) |
| R-2 Свалка neutral safe-spot | Quick-scan QS-2 определит точные gvid + lvid + position на южном/центральном краю Свалки |
| R-3 Quest type | One-shot artifact-fetch ("Принеси 3 артефакта Кровь Камня", reward 1500 RU × 3) |
| R-4 Trade inventory | 8-10 items: 3 типа ammo (5.45/9×18/12-калибр) + medkit + бинт + 1-2 artifact (af_blood / af_thorn) |
| R-5 Dialog architecture | 3 branches (greeting / trade / quest); ТЧ-блатной phrasing inline |
| R-6 F1 invulnerable | DLTX `mod_gar_bes.ltx`: `invulnerable = {+bes_quest_done} false, true` |
| R-7 Story_id extension | `gar_bes = 200510` в Section E `mod_system_storyids.ltx` |
| R-8 Anthology integration verify | Travel Cordon→Garbage через native guide → Бес reachable post-travel (SC-020 baseline) |

**Все NEEDS CLARIFICATION закрыты** на уровне defaults. Quick-scan items уточняют точные coords + Anthology dialog registration mechanism.

---

## Phase 1: Design & Contracts

**Outputs** (созданы в этом запуске):

| Артефакт | Описание |
|---------|----------|
| [data-model.md](./data-model.md) | 3 entities: gar_bes NPC (state machine), Bes Trade Inventory, Bes Quest (info_portion chain) |
| [contracts/gar_bes_npc.contract.md](./contracts/gar_bes_npc.contract.md) | character_desc XML структура + LTX logic секции + smart_terrain binding |
| [contracts/gar_bes_dialog.contract.md](./contracts/gar_bes_dialog.contract.md) | Dialog XML structure (3 branches) + ТЧ-блатной phrase requirements |
| [contracts/gar_bes_quest.contract.md](./contracts/gar_bes_quest.contract.md) | Task manifest format + info_portion chain (`bes_quest_given` → `bes_quest_done`) + state machine |
| [contracts/gar_bes_invulnerable.contract.md](./contracts/gar_bes_invulnerable.contract.md) | F1 DLTX-extension pattern с invulnerable cond |
| [quickstart.md](./quickstart.md) | Playtest: новая игра → travel Cordon→Garbage через native guide → найти Бес → trade + quest + invulnerable check |

### Agent context update

Запускается после написания всех артефактов:

```powershell
.specify\scripts\powershell\update-agent-context.ps1 -AgentType claude
```

---

## Post-Design Constitution Re-check

| Принцип | Re-check | Note |
|---------|----------|------|
| VI Cross-AI Review Gate | ⏳ Pending /speckit.review | Не блочит plan |
| VII Artifact Versioning | ✅ `plan/005-guides-fast-travel/v1` будет создан |
| Мод §8 п.1 (только Z_SoC) | ✅ Все файлы в Project Structure под `mods-source/Z_SoC_1.2_Dev/` |
| Мод §8 п.2 (бэкапы) | ✅ N/A |
| Мод §8 п.3 (DEV_MODE) | ✅ |
| Мод §8 п.4 (спавн через лор) | ✅ |
| Мод §8 п.5 (worktree) | ✅ |
| Мод §8 п.6 (новая игра) | ✅ quickstart.md покрывает |
| Мод §8 п.7 (логи) | ✅ SC-005 + quick-scan |
| Мод §8 п.8 (мокапы) | ✅ N/A |

✅ **Re-check PASS**. Готов к `/speckit.tasks`.

---

## Complexity Tracking

> Fill ONLY if Constitution Check has violations that must be justified.

(пусто — нарушений нет)

---

## Stop here

Команда `/speckit.plan` останавливается после Phase 1.

**Next**: `/speckit.tasks` для генерации `tasks.md`.
