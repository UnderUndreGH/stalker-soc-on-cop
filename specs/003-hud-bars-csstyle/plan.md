# Implementation Plan: F3a — HUD-полосы в стиле "Исполнитель желаний"

**Branch**: `003-hud-bars-csstyle` | **Date**: 2026-05-19 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/003-hud-bars-csstyle/spec.md`
**Stage tags**: [`clarify/003-hud-bars-csstyle/v1`](./spec.md) → `plan/003-hud-bars-csstyle/v1` (этот документ)

---

## Summary

F3a доводит черновой каркас `valera_protector.script` v10 (4-bar HUD в правом нижнем углу) до приёмочного состояния v1.0, закрывая четыре независимых среза:

1. **US-1 (P1)** — Базовый 4-bar рендер: HP / Броня / Стамина / Радиация, цвета по мокапу [`image15`](../../docs/ui-mockups/image15.jpeg), **гибридная анимация** (мгновенно вниз, lerp 200мс вверх — Clarifications Q3=C), **без текстовых лейблов** (Q2=A), психо-индикатор out of scope → F3d (Q1=D).
2. **US-2 (P1)** — Бар брони показывает реальное состояние outfit **независимо от** `slot_active_7 = false` в `system.ltx` (Q11 roadmap). Решение — **slot-loop iteration с IsOutfit-фильтром** (research R-1), не завязан на slot-config.
3. **US-3 (P2)** — Resolution-aware позиционирование от **правого нижнего угла** через `device():width()/height()` (research R-2). Целевые разрешения: 16:9 (1280×720…3840×2160), 16:10 (1920×1200, 2560×1600), 21:9 (3440×1440, 5120×2160). Fallback на 4:3 (1024×768) — без вылетов.
4. **US-4 (P3)** — Edge cases: `db.actor == nil`, load save без флэш-анимации, скрытие при смерти, нулевое значение → `Show(false)` для всех 4 баров (FR-034 единообразно), DEV_MODE гейт для debug-принтов.

Технически: рефактор `valera_protector.script` (150 → ~200 LOC), вынос констант в новый `valera_hud_config.script`, вынос helpers (outfit_reader / resolution_adapter / lerp / clamp) в новый `valera_hud_utils.script`. Per-frame update через `RegisterScriptCallback("actor_on_update", ...)` (60Гц). Никаких новых textures / XML configs — переиспользуем `ui_inGame2_stamina_bar` с `SetTextureColor` (research R-6). Базовый Anomaly HUD не трогаем; смещаем свой через `OFFSET_*` константы (research R-4).

---

## Technical Context

**Language/Version**: Lua 5.1 (X-Ray engine scripting). XML только для базового UI binding (не трогаем). LTX configs — не правим (HUD-фича не требует config-изменений).

**Primary Dependencies**:

- **X-Ray engine UI API**: `CUIScriptWnd`, `CUIStatic`, `Frect`, `vector2`, `GetARGB`, `SetTextureColor`, `SetTextureRect`, `SetWndRect`, `SetWndPos`, `Show`, `Init`, `AttachChild`, `get_hud():AddDialogToRender` / `RemoveDialogToRender`.
- **X-Ray engine state API**: `db.actor` (`health`, `power`, `radiation`), `db.actor:item_in_slot(N)`, `db.actor:iterate_inventory` (fallback), `IsOutfit` (Anomaly utility, quick-scan QS-1), `device():width()`, `device():height()`, `time_global()`, `CreateTimeEvent`.
- **Anomaly callbacks**: `RegisterScriptCallback("actor_on_update", fn)` (60Гц, research R-5, QS-5), `RegisterScriptCallback("GUI_on_show", fn)`, `RegisterScriptCallback("GUI_on_hide", fn)`, `RegisterScriptCallback("actor_on_net_destroy", fn)`.
- **F0 baseline**: `valera_config.script` (DEV_MODE флаг, см. memory observation #299-300).

**Storage**:

- **N/A** — HUD stateless. Все значения читаются из `db.actor` на каждый кадр. Никаких pstor-ключей, никаких файлов в `gamedata/`.
- **Runtime cache** (in-memory): `Bar.displayed_value` (для lerp-анимации, FR-005) — теряется на load save, восстанавливается мгновенно из `target_value` (FR-031).

**Testing**:

- **Manual playtest** через MO2: каждый US имеет Independent Test (см. spec.md US-1..US-4) + сводный сценарий в [quickstart.md](./quickstart.md).
- **Resolution matrix**: 1024×768 (4:3), 1920×1080 (16:9), 1920×1200 (16:10), 3440×1440 (21:9) — 4 запуска.
- **Visual regression**: скриншоты HUD на разных разрешениях, сравнение с мокапом [`image15.jpeg`](../../docs/ui-mockups/image15.jpeg).
- **Log check**: `_appdata_/logs/xray_<username>.log` — отсутствие lua-ошибок за 1 час геймплея (SC-031).
- **Нет автотестов** — X-Ray engine не поддерживает Lua unit-тесты.

**Target Platform**: Windows x64, Anomaly 1.5.3 (Monolith x64) + Anthology 2.0. Дев-машина автора + on-target проверка перед v1.0 RC.

**Project Type**: STALKER game mod (`mods-source/Z_SoC_1.2_Dev/` оверлей, junction-mounted в MO2 instance).

**Performance Goals**:

- **≥60 FPS** без просадок от HUD-скриптов (SC-040, FR-005).
- **Per-frame HUD update budget**: ≤1.3ms (research R-5: 21µs measured × 60 = 1.26ms/sec). Бюджет per frame ≤16.6ms (60fps) → 7% used by HUD. Запас ×7 для GC pauses / Lua interpretation overhead.
- **Animation smoothness**: lerp 200мс ±50мс при увеличении значения (FR-005, SC-003) — 12 кадров при 60Гц.
- **HUD update reaction time**: ≤16мс (1 кадр) при уменьшении значения (FR-005 hybrid down-instant).

**Constraints**:

- **Constitution мода §8 п.1**: правки **только** в `mods-source/Z_SoC_1.2_Dev/`. Никаких изменений в `[ANT]` / `[BS]` / других модах. Базовый Anomaly HUD не трогаем (research R-4).
- **§8 п.3 DEV_MODE**: все debug-принты обёрнуты `if valera_config.DEV_MODE then ... end` (FR-042, SC-032).
- **§8 п.6 Тестирование = новая игра**: каждый US Independent Test = чистый старт.
- **§8 п.7 Логи >>> предположения**: SC-031 — ноль lua-ошибок за час; quick-scan на implement-фазе через grep + live-test (research R-8).
- **§8 п.8 Мокапы — закон**: визуальное соответствие [`image15.jpeg`](../../docs/ui-mockups/image15.jpeg) — главный критерий (FR-002, FR-003, FR-008, SC-002, SC-005).
- **Без новых текстур**: переиспользуем `ui_inGame2_stamina_bar` для всех 4 баров (research R-6). Никаких pixel-art assets в нашем моде.
- **Без UI XML changes**: HUD создаётся целиком из Lua через `CUIScriptWnd:Init` + `AttachChild` (не требует `gamedata/configs/ui/*.xml`).
- **Single namespace**: все скрипты в flat `gamedata/scripts/` (X-Ray не поддерживает subdirectories для autoload).

**Scale/Scope**:

- **3 файла** в скриптовом слое: 1 EDIT (`valera_protector.script` ~200 LOC после рефактора) + 2 NEW (`valera_hud_config.script` ~50 LOC констант, `valera_hud_utils.script` ~80 LOC helpers).
- **4 UI элемента**: 4 × `CUIStatic` объекта (по одной полоске на параметр) + 1 × `CUIScriptWnd` контейнер.
- **0 новых текстур** / 0 новых XML / 0 новых LTX.
- **1 patch в `valera_config.script`**: добавить флаг `DEV_F3A_VERBOSE` (для per-frame log throttle, опционально).
- **Quick-scan items**: 7 (QS-1..QS-7 из research.md) — все non-blocking, defaults зафиксированы.

---

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

> Notes: `.specify/memory/constitution.md` v1.4.0 это constitution **`clai-helpers` CLI** (upstream-репо), не STALKER-мода. Принципы I-V, VIII применяются к разработке AI-инфры репо и **N/A для F3a** (F3a — модовая фича в `mods-source/`). Применяются: VI (review-gate перед /speckit.implement), VII (snapshot tags). Локальная "constitution мода" из [docs/roadmap.md §8](../../docs/roadmap.md) — отдельный набор правил для STALKER-разработки, проверяется отдельно.

### Principle VI — Cross-AI Review Gate (NON-NEGOTIABLE)

| Требование | Статус | План |
|------------|--------|------|
| `/speckit.analyze` PASS | ⏳ Pending | Запустится после `/speckit.tasks` |
| ≥2 external reviewers PASS | ⏳ Pending | Codex + Antigravity (или Gemini) — после tasks.md |

**Result**: Gate не блочит plan-фазу (gate применяется перед `/speckit.implement`). План соответствует требованию: review нужно запустить после `/speckit.tasks`.

### Principle VII — Artifact Versioning

| Требование | Статус |
|------------|--------|
| `specify/003-hud-bars-csstyle/v1` | ✅ создан (snapshot из specify) |
| `clarify/003-hud-bars-csstyle/v1` | ✅ создан (snapshot из clarify) |
| `plan/003-hud-bars-csstyle/v1` | ⏳ создаётся в конце текущего шага через `snapshot-stage.ps1` |

**Result**: ✅ PASS.

### Constitution мода (docs/roadmap.md §8)

| Пункт | Статус | Где соблюдено |
|-------|--------|---------------|
| §8 п.1 Только в Z_SoC_1.2_Dev | ✅ | Constraints, Project Structure — все файлы под `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/` |
| §8 п.2 Бэкапы вне gamedata | ✅ N/A | F3a не создаёт `.backup`-файлы; рефактор `valera_protector.script` через git history |
| §8 п.3 DEV_MODE флаг | ✅ | FR-042 + Constraints; новый флаг `DEV_F3A_VERBOSE` гейтит per-frame logs (research R-7 §последний) |
| §8 п.4 Спавн через лор | ✅ N/A | F3a не спавнит предметы |
| §8 п.5 Один speckit = один worktree | ✅ | Ветка `003-hud-bars-csstyle` (snapshot tags подтверждают) |
| §8 п.6 Тестирование = новая игра | ✅ | quickstart.md (Phase 1 output) описывает чистые сценарии для каждого US |
| §8 п.7 Логи >>> предположения | ✅ | SC-031 (1ч без lua-ошибок), SC-032 (DEV_MODE off → нет debug-принтов), Quick-scan QS-1..QS-7 |
| §8 п.8 Мокапы — закон | ✅ | **Главный принцип F3a** — спека и план опираются на [`image15.jpeg`](../../docs/ui-mockups/image15.jpeg) как эталон (FR-002, FR-003, FR-008, SC-002, SC-005) |

**Result**: ✅ PASS.

### Constitution Check Verdict

✅ **PASS** — нет нарушений. Complexity Tracking пуст. Переход к Phase 0 уже сделан (research.md написан).

---

## Project Structure

### Documentation (this feature)

```text
specs/003-hud-bars-csstyle/
├── spec.md                  # ✅ Создан (specify + clarify)
├── plan.md                  # 🔄 Этот файл
├── research.md              # ✅ Phase 0 — research-решения R-1..R-7 + QS-1..QS-7
├── data-model.md            # 🔄 Phase 1 — entities (SoCHUD / Bar / ActorParam / ResolutionAdapter)
├── quickstart.md            # 🔄 Phase 1 — playtest-инструкция (matrix 4 разрешений)
├── contracts/               # 🔄 Phase 1
│   ├── hud.script.contract.md          # Публичный API SoCHUD / Bar + helpers
│   ├── ui.contract.md                  # CUIScriptWnd / CUIStatic / Textures / Colors
│   ├── callbacks.contract.md           # RegisterScriptCallback контракты
│   └── resolution.contract.md          # Resolution adapter formula + offset constants
├── reviews/                 # 🔄 будет создан в /speckit.review (codex.md, antigravity.md)
│   └── analyze.md           # 🔄 будет создан в /speckit.analyze
└── tasks.md                 # 🔄 будет создан в /speckit.tasks
```

### Source Code (repository root) — STALKER mod overlay

```text
mods-source/Z_SoC_1.2_Dev/
└── gamedata/
    └── scripts/
        ├── valera_protector.script        # ✏️ EDIT (рефактор: убрать лейблы, hybrid lerp, slot-loop outfit, resolution-aware position; ~150 → ~200 LOC)
        ├── valera_hud_config.script       # ➕ NEW (~50 LOC: COLOR_*, BAR_W/H, OFFSET_RIGHT/BOTTOM, LERP_SPEED, BASE_RES_W/H)
        ├── valera_hud_utils.script        # ➕ NEW (~80 LOC: find_equipped_outfit, get_screen_size, compute_hud_position, lerp_toward, clamp01)
        └── valera_config.script           # ✏️ EDIT (добавить флаг DEV_F3A_VERBOSE = false)
```

**Structure Decision**: STALKER game mod overlay (single project, junction-mounted в MO2).

- **Один scope**: `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/`. Никаких изменений в `[ANT]` / `[BS]` / других модах. Никаких новых файлов в `configs/` / `textures/` / `meshes/`.
- **3-файловое разделение по обязанностям** (mirror F2 pattern `shustriy_*`):
  - `valera_protector.script` — рендер + state machine + callback regs (entry point).
  - `valera_hud_config.script` — все магические числа и цвета.
  - `valera_hud_utils.script` — переиспользуемые helpers (могут пригодиться для F3b/c/d/e).
- **Diff-friendly**: новые файлы преобладают над правкой существующих. `valera_protector.script` остаётся одним файлом (рефактор внутри), не разрезается на 5 — overkill для 200 LOC.
- **No XML / LTX / textures**: вся UI-конструкция в Lua через X-Ray UI API.

---

## Phase 0: Outline & Research

См. [research.md](./research.md) для полного списка решений (R-1..R-7) и quick-scan checklist (QS-1..QS-7).

**Резюме**:

| Тема | Решение |
|------|---------|
| R-1 Slot-independent outfit reading (US-2 FR-011) | Slot-loop iteration 1..14 с `IsOutfit` фильтром (Anomaly utility, QS-1) |
| R-2 Resolution-aware positioning (US-3 FR-020..022) | `device():width()/height()` + offset от правого нижнего угла, base 1920×1080 |
| R-3 Hybrid animation (FR-005) | Manual lerp: мгновенно при target ≤ displayed, linear interpolation 5 unit/sec вверх |
| R-4 Сосуществование с базовым Anomaly HUD (FR-041) | Не трогаем базовый HUD; смещаем свой через `OFFSET_*` константы (quick-scan на implement) |
| R-5 Per-frame callback (FR-005, FR-031) | `RegisterScriptCallback("actor_on_update", on_actor_update)` 60Гц (QS-5) |
| R-6 Bar texture + color (FR-003) | `ui_inGame2_stamina_bar` + `SetTextureColor(GetARGB(...))` для всех 4 баров |
| R-7 Архитектура модулей (FR-040) | 3 файла: protector + config + utils (F2 pattern) |

**Все NEEDS CLARIFICATION закрыты** на уровне defaults. Quick-scan items (QS-1..QS-7) уточняют точные имена API, без переписывания contracts.

---

## Phase 1: Design & Contracts

**Outputs** (созданы в этом запуске):

| Артефакт | Описание |
|---------|----------|
| [data-model.md](./data-model.md) | Entities: SoCHUD (window state machine), Bar (display state + lerp params), ActorParam (data source), ResolutionAdapter (position formula). Lifecycle diagram, invariants, no-pstor note. |
| [contracts/hud.script.contract.md](./contracts/hud.script.contract.md) | Публичный API `SoCHUD` (Init / Update / Show / Hide / Destroy), `Bar` (UpdateValue, SetPosition), engine callbacks (`on_game_start`, `on_actor_update`, `on_gui_show/hide`, `on_actor_net_destroy`) |
| [contracts/ui.contract.md](./contracts/ui.contract.md) | CUIScriptWnd / CUIStatic layout, текстуры (`ui_inGame2_stamina_bar`), цвета (`GetARGB(255, R, G, B)`), z-ordering, AttachChild structure |
| [contracts/callbacks.contract.md](./contracts/callbacks.contract.md) | Контракты для `RegisterScriptCallback`-вызовов: точные имена, сигнатуры, ожидаемое поведение, edge cases (db.actor=nil, load save) |
| [contracts/resolution.contract.md](./contracts/resolution.contract.md) | Resolution adapter formula, base resolution constants (BASE_RES_W=1920, BASE_RES_H=1080), offset constants (OFFSET_RIGHT, OFFSET_BOTTOM), test matrix (4:3 / 16:9 / 16:10 / 21:9) |
| [quickstart.md](./quickstart.md) | Playtest-инструкция: 4 запуска для resolution matrix, US-1..US-4 сценарии, DEV_MODE команды, sign-off sheet |

### Agent context update

Запускается после написания всех артефактов:

```powershell
.specify\scripts\powershell\update-agent-context.ps1 -AgentType claude
```

Скрипт обновит `CLAUDE.md` (или соответствующий agent-specific файл) новой технологией текущего плана (X-Ray UI API + slot-loop pattern), сохраняя ручные правки между маркерами.

---

## Post-Design Constitution Re-check

После Phase 1 (data-model + contracts):

| Принцип | Re-check | Note |
|---------|----------|------|
| VI Cross-AI Review Gate | ⏳ Pending /speckit.review | Не блочит plan |
| VII Artifact Versioning | ✅ `plan/003-hud-bars-csstyle/v1` будет создан в snapshot шаге |
| Мод §8 п.1 (только Z_SoC) | ✅ Все файлы в Project Structure под `mods-source/Z_SoC_1.2_Dev/gamedata/scripts/` |
| Мод §8 п.2 (бэкапы вне gamedata) | ✅ N/A — F3a без `.backup` файлов |
| Мод §8 п.3 (DEV_MODE) | ✅ `DEV_F3A_VERBOSE` флаг для per-frame logs; все `printf` обёрнуты |
| Мод §8 п.4 (спавн через лор) | ✅ N/A — F3a не спавнит |
| Мод §8 п.5 (worktree) | ✅ `003-hud-bars-csstyle` |
| Мод §8 п.6 (новая игра) | ✅ quickstart.md покрывает |
| Мод §8 п.7 (логи) | ✅ SC-031 + SC-032 — прямые требования логов |
| Мод §8 п.8 (мокапы — закон) | ✅ Главный принцип — все FR/SC ссылаются на `image15.jpeg` |

✅ **Re-check PASS**. Готов к `/speckit.tasks`.

---

## Complexity Tracking

> Fill ONLY if Constitution Check has violations that must be justified.

(пусто — нарушений нет)

---

## Stop here

Команда `/speckit.plan` останавливается после Phase 1.

**Next**: `/speckit.tasks` для генерации `tasks.md` с dependency-графом и agent-routing.
