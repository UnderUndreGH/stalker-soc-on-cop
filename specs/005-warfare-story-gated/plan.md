# Implementation Plan: F5 — Warfare с сюжетной защитой (story-gated progressive unlock)

**Branch**: `005-warfare-story-gated` | **Date**: 2026-05-20 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/005-warfare-story-gated/spec.md`
**Stage tags**: [`spec/005-warfare-story-gated/v1`](./spec.md) → [`clarify/005-warfare-story-gated/v1`](./spec.md#clarifications) → `plan/005-warfare-story-gated/v1` (этот документ)

---

## Summary

F5 закрывает **story-gated progressive unlock warfare** — M-L фича (3-7 dev-days), добавляющая middleware-layer "story progression gates" поверх существующего Anthology warfare system. Anthology имеет full warfare из коробки (`warfare_levels.script`, 309 LOC, werejew), но он binary on/off для всех regions одновременно. F5 делает warfare staged opt-in: войну в конкретном регионе можно "распечатать" через info_portion после прохождения story milestone.

Архитектура — **D-Hybrid** (CQ1): region-level DLTX patches для storyline-progression регионов (~4-5: Тёмная Долина / Янтарь / Радар / Припять / опц. X-10) + smart-level DLTX patches для специфических story-NPC smart_terrains (~10-12) в уже-warfare-активных регионах (Кордон/Свалка/Бар). Итого ~15-18 DLTX patches. Unlock timing — **lazy** (CQ4=B): чистый DLTX conditional `sim_avail = {+<milestone>} true, false` по умолчанию, 0 Lua кода. Lua orchestrator `warfare_story_gates.script` (~50-80 LOC) — **только как fallback** если quick-scan QS-1 покажет, что engine не пересматривает sim_avail после smart_terrain init.

---

## Technical Context

**Language/Version**: Lua 5.1 (X-Ray engine scripting), LTX (DLTX патчи через `mod_*.ltx` pattern), cp1251 encoding для любых Russian text.

**Primary Dependencies**:

- **X-Ray engine API**: `sim_avail` property on smart_terrains, DLTX conditional syntax `{+info_portion} true, false`, engine-managed info_portion persistence.
- **Anthology warfare baseline**: `warfare_levels.script` (309 LOC, werejew) — full warfare system, **read-only**. F5 НЕ модифицирует.
- **`simulation_objects_props_*.ltx`** — 88 Anthology baseline per-level configs с `sim_avail` property. F5 расширяет через DLTX overrides.
- **`is_warfare` condition function** — exists in Anthology, used by F1 already.
- **F0 baseline**: `valera_config.script` (DEV_MODE, +DEV_F5_VERBOSE флаг).
- **F1 contract**: `invulnerable = {=is_warfare} false, true` pattern — F5 НЕ трогает (CQ2=A defense-in-depth).
- **F4 contract**: `mod_system_info_portions.ltx` — milestone info_portion names для storyline progression. F5 реиспользует эти имена.

**Storage**:

- **Persistent**: engine save format Anomaly (1 save = 1 .scop файл). Info_portion'ы persist автоматически через engine → save/load resilience "free" (FR-020).
- **No new pstor** — F5 НЕ создаёт собственных pstor-ключей. Все state — через info_portion'ы (engine-managed).
- **No Lua state** (per CQ4=B default) — если Lua orchestrator fallback не нужен.

**Testing**:

- **Manual playtest** через MO2: новая игра + targeted scenarios (30 min NPC survival + Dark Valley unlock scenario).
- **DEV_MODE команды**: `dump_warfare_status`, `force_unlock_region <name>` — за DEV_MODE гейтом (FR-093).
- **Cross-section regression**: F0+F1+F2+F3a+F4 acceptance criteria продолжают выполняться при F5 active (SC-004, SC-091).
- **Log analysis**: grep `_appdata_/logs/xray_<username>.log` на отсутствие warfare-related errors.
- **Нет автотестов** — X-Ray engine не поддерживает Lua unit-тесты.

**Target Platform**: Windows x64, Anomaly 1.5.3 (Monolith x64) + Anthology 2.0. Тесты — на дев-машине автора с MO2 junction-конфигурацией.

**Project Type**: STALKER game mod (`mods-source/Z_SoC_1.2_Dev/` оверлей, junction-mounted в MO2 instance).

**Performance Goals**:

- **FPS ≥30** — критерий приёмки ТЗ (SC-005, FR-094).
- **0% FPS impact** — F5 = pure DLTX по умолчанию (no per-frame Lua code). Если Lua fallback создаётся — overhead ≤50μs/sec (≤0.3% frame budget at 60fps).
- **Loading times**: ≤30 сек (inherits from Anthology base).

**Constraints**:

- **Constitution мода §8 п.1**: правки **только** в `mods-source/Z_SoC_1.2_Dev/`. Никаких изменений в `[ANT]`/`[BS]`/других модов.
- **§8 п.2** (Бэкапы вне gamedata): N/A — F5 не создаёт `.backup`.
- **§8 п.3 DEV_MODE**: все debug-принты и DEV-команды обёрнуты `if valera_config.DEV_MODE then` (FR-091, FR-093).
- **§8 п.4 Спавн через лор**: N/A — F5 не спавнит предметы.
- **§8 п.6 Тестирование = новая игра**: SC-001..SC-005 — playthrough от новой игры.
- **§8 п.7 Логи >>> предположения**: все quick-scan findings = grep-verified.
- **§8 п.8 Мокапы — закон**: N/A — F5 не UI-фича.

**Scale/Scope**:

- **~9-10 DLTX patches total** (consolidated per Gemini-F2 + GLM-F1 fixes):
  - **~4-5 region-level** `mod_simulation_objects_props_<level>_1_region.ltx`
  - **~4 smart-level (per-region grouped)** `mod_simulation_objects_props_<level>_2_smart.ltx`
  - **Alphabetical filename ordering** = DLTX load order = smart-level overrides region-level for dual-covered smart_terrains (Gemini-F3 precedence rule)
- **0-1 Lua scripts** (per CQ4=B lazy):
  - `warfare_story_gates.script` (~50-80 LOC) — **CONDITIONAL**, only if QS-1 reveals engine doesn't auto-refresh sim_avail
- **1 DEV-flag**: `valera_config.DEV_F5_VERBOSE = false` (only used if Lua orchestrator gets created)
- **0 new assets** (no models / textures / sounds)
- **0 F5 pstor** (per CQ4=B + FR-020)

---

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

> Notes: `.specify/memory/constitution.md` v1.4.0 — constitution `clai-helpers` CLI (upstream repo). Принципы I-V, VIII — N/A для F5 (F5 — модовая фича). Применяются: VI (review-gate), VII (snapshot tags). **Principle IX (Baseline Reality Check)** — *proposed candidate в F6 retrospective, pending promotion to constitution v1.5.0 via /speckit.constitution*. F5 applies practice voluntarily — see §0 Baseline Reality Check.

### Principle VI — Cross-AI Review Gate (NON-NEGOTIABLE)

| Требование | Статус | План |
|------------|--------|------|
| `/speckit.analyze` PASS | ⏳ Pending | После `/speckit.tasks` |
| ≥2 external reviewers PASS | ⏳ Pending | Codex + Antigravity (или Gemini) — после tasks.md |

**Result**: Gate не блочит plan-фазу. План соответствует требованию.

### Principle VII — Artifact Versioning

| Требование | Статус |
|------------|--------|
| `spec/005-warfare-story-gated/v1` | ✅ создан (specify snapshot) |
| `clarify/005-warfare-story-gated/v1` | ✅ создан (CQ1-CQ4 resolved) |
| `plan/005-warfare-story-gated/v1` | ⏳ создаётся в конце текущего шага |

**Result**: ✅ PASS.

### Principle IX — Baseline Reality Check (F6 retrospective *candidate, pending constitution promotion*; F5 applies voluntarily)

| Baseline finding | Статус | Где в spec.md |
|-----------------|--------|---------------|
| B1: Warfare system EXISTS (warfare_levels.script, 309 LOC) | ✅ Verified | spec.md §0 |
| B2: sim_avail infrastructure EXISTS (88 files) | ✅ Verified | spec.md §0 |
| B3: is_warfare condition EXISTS | ✅ Verified | spec.md §0 |
| B4: faction_war mechanics EXISTS (4 core scripts) | ✅ Verified | spec.md §0 |
| B5: Story-staged unlock DOES NOT EXIST (0 matches) | ❌ GAP — F5 core | spec.md §0 |
| B6: List of story-critical smarts | ❓ Pending plan-phase QS-3 | spec.md §0 |

**Quick-scan items** (QS-1..QS-5) defined in research.md — all non-blocking for plan phase.

**Result**: ✅ PASS — multi-axis baseline check completed BEFORE user stories drafted (Principle IX compliance). F6 lesson applied.

### Constitution мода (docs/roadmap.md §8)

| Пункт | Статус | Где соблюдено |
|-------|--------|---------------|
| §8 п.1 Только в Z_SoC_1.2_Dev | ✅ | Project Structure — все файлы под `mods-source/Z_SoC_1.2_Dev/` |
| §8 п.2 Бэкапы вне gamedata | ✅ N/A | F5 без `.backup`-файлов |
| §8 п.3 DEV_MODE флаг | ✅ | FR-091, FR-093; `DEV_F5_VERBOSE` flag; все DEV-команды гейтнуты |
| §8 п.4 Спавн предметов через лор | ✅ N/A | F5 не спавнит предметы |
| §8 п.5 Один speckit = один worktree | ✅ | Ветка `005-warfare-story-gated` |
| §8 п.6 Тестирование = новая игра | ✅ | SC-001..SC-005 — A-4 new game |
| §8 п.7 Логи >>> предположения | ✅ | QS-1..QS-5 — прямые grep verification commands |
| §8 п.8 Мокапы — закон | ✅ N/A | F5 не UI-фича |

**Result**: ✅ PASS.

### Constitution Check Verdict

✅ **PASS** — нет нарушений. Complexity Tracking пуст. Переход к Phase 0.

---

## Project Structure

### Documentation (this feature)

```text
specs/005-warfare-story-gated/
├── spec.md                                       # ✅ Создан (specify + clarify, CQ1-CQ4 resolved)
├── plan.md                                       # 🔄 Этот файл
├── research.md                                   # 🔄 Phase 0 — R-1..R-12 + QS-1..QS-5
├── data-model.md                                 # 🔄 Phase 1 — 3 entities
├── quickstart.md                                 # 🔄 Phase 1 — playtest scenarios
├── contracts/                                    # 🔄 Phase 1
│   ├── warfare_gate_region.contract.md           # DLTX template для region-level patches
│   ├── warfare_gate_smart.contract.md            # DLTX template для smart-level patches
│   ├── f1_f5_coexistence.contract.md             # F1↔F5 coexistence invariants
│   └── warfare_orchestrator_fallback.contract.md # Lua fallback contract (CONDITIONAL)
├── _F6-cancelled/                                # 📛 Read-only archive (F6 KILL evidence)
└── tasks.md                                      # 🔄 будет создан в /speckit.tasks
```

### Source Code (repository root) — STALKER mod overlay

```text
mods-source/Z_SoC_1.2_Dev/
└── gamedata/
    ├── configs/
    │   ├── misc/
    │   │   └── simulation_objects_props/                                    # Anthology native baseline + F5 patches
    │   │       ├── mod_simulation_objects_props_darkvalley_1_region.ltx     # ➕ NEW — region-level (Тёмная Долина)
    │   │       ├── mod_simulation_objects_props_yantar_1_region.ltx         # ➕ NEW — region-level (Янтарь)
    │   │       ├── mod_simulation_objects_props_radar_1_region.ltx          # ➕ NEW — region-level (Радар)
    │   │       ├── mod_simulation_objects_props_pripyat_1_region.ltx        # ➕ NEW — region-level (Припять)
    │   │       ├── mod_simulation_objects_props_x10_1_region.ltx            # ➕ NEW (опц.)
    │   │       ├── mod_simulation_objects_props_escape_2_smart.ltx          # ➕ NEW — smart-level (Кордон: Sidorovich/Lis/Fanat/Tolik)
    │   │       ├── mod_simulation_objects_props_garbage_2_smart.ltx         # ➕ NEW — smart-level (Свалка: Bes/Barin/Shustriy)
    │   │       ├── mod_simulation_objects_props_bar_2_smart.ltx             # ➕ NEW — smart-level (Бар NPCs)
    │   │       └── mod_simulation_objects_props_yantar_2_smart.ltx          # ➕ NEW — smart-level (Сахаров; precedence override на region_1)
    │   └── scripts/                                                          # Не используется F5 для simulation_objects_props
    │       └── (no F5 files — see configs/misc/simulation_objects_props/ above per Gemini-F2 CRIT)
    └── scripts/
        ├── warfare_story_gates.script             # ➕ CONDITIONAL — ONLY если QS-1 reveals lazy DLTX не работает
        └── valera_config.script                   # ✏️ EDIT — добавить DEV_F5_VERBOSE = false
```

**Note**: exact smart_terrain IDs определяются в plan-phase quick-scan (QS-3 = D-5 enumeration). Список выше — template. Фактические IDs verify через grep Anthology `configs/scripts/<level>/*.ltx`.

**Note (Gemini-F2 CRIT fix 2026-05-20)**: ALL F5 patches (region-level AND smart-level) placed в `configs/misc/simulation_objects_props/` — this is where `sim_avail` is read from via `system_ini()`. Smart-level patches previously planned в `configs/scripts/<level>/` would be SILENTLY IGNORED by DLTX engine (not loaded into system_ini scope). Alphabetical filename ordering ensures load precedence: `_1_region` loads first, `_2_smart` loads after and wins for dual-covered smart_terrains.

**Structure Decision**: STALKER game mod overlay (single project, junction-mounted в MO2).

- **Один scope**: `mods-source/Z_SoC_1.2_Dev/`. Никаких изменений в `[ANT]`/`[BS]`/других модах.
- **DLTX-patches pattern** (`mod_*.ltx`) — наследуется от F1/F2/F4.
- **0-1 Lua scripts** — conditional fallback only (per CQ4=B).
- **1 edit** в `valera_config.script` — mirror F4 pattern (`DEV_F5_VERBOSE`).
- **Region-level patches** override `sim_avail` для ALL smarts на level.
- **Smart-level patches** override `sim_avail` для specific smart_terrain only.

---

## Phase 0: Outline & Research

См. [research.md](./research.md) для полного списка решений (R-1..R-12) и quick-scan checklist (QS-1..QS-5).

**Резюме**:

| Тема | Решение |
|------|---------|
| R-1 DLTX conditional semantics | `sim_avail = {+<milestone>} true, false` — engine re-evaluates at smart_terrain init |
| R-2 F1↔F5 coexistence | Defense-in-depth — F1 untouched, F5 additive layer (CQ2=A) |
| R-3 Cordon treatment | No region patch — smart-level only (CQ3=A) |
| R-4 Region-level patches | `mod_simulation_objects_props_<level>.ltx` gating ALL smarts per region |
| R-5 Smart-level patches | `mod_<level>_<smart>.ltx` gating individual NPC smart_terrains |
| R-6 Anthology baseline reuse | warfare_levels.script unchanged, sim_avail extended via DLTX |
| R-7 cp1251 encoding | All Russian text in DLTX patches must be cp1251 |
| R-8 Performance budget | ~0% FPS impact — pure DLTX (no per-frame Lua) |
| R-9 Save/load | Engine-delegated via info_portion persistence (FR-020, CQ4=B) |
| R-10 DEV-команды | `dump_warfare_status`, `force_unlock_region <name>` behind DEV_MODE |
| R-11 Lua orchestrator fallback | ~50-80 LOC, ONLY if QS-1 reveals engine doesn't auto-refresh |
| R-12 Test methodology | Manual playtest SC-001..SC-005 (30 min + Dark Valley unlock scenario) |

**Все NEEDS CLARIFICATION закрыты** на уровне defaults (CQ1-CQ4). Quick-scan items (QS-1..QS-5) уточняют engine behavior + concrete IDs — fold-in на implement-фазе.

---

## Phase 1: Design & Contracts

**Outputs** (созданы в этом запуске):

| Артефакт | Описание |
|---------|----------|
| [data-model.md](./data-model.md) | 3 entities: WarfareGate, StoryRegion, ProtectedSmart. State transitions, инварианты, no-pstor note. |
| [contracts/warfare_gate_region.contract.md](./contracts/warfare_gate_region.contract.md) | DLTX template для region-level patches (CQ1=D-B) |
| [contracts/warfare_gate_smart.contract.md](./contracts/warfare_gate_smart.contract.md) | DLTX template для smart-level patches (CQ1=D-C) |
| [contracts/f1_f5_coexistence.contract.md](./contracts/f1_f5_coexistence.contract.md) | F1↔F5 coexistence invariants (CQ2=A) |
| [contracts/warfare_orchestrator_fallback.contract.md](./contracts/warfare_orchestrator_fallback.contract.md) | Lua fallback contract IF QS-1 fails (FR-012 conditional) |
| [quickstart.md](./quickstart.md) | Manual playtest: US-1 (30 min NPC survival) + US-2 (Dark Valley unlock) + US-3 (save/load) + edge cases + cross-section regression |

---

## Post-Design Constitution Re-check

После Phase 1 (data-model + contracts):

| Принцип | Re-check | Note |
|---------|----------|------|
| VI Cross-AI Review Gate | ⏳ Pending /speckit.review | Не блочит plan |
| VII Artifact Versioning | ✅ `plan/005-warfare-story-gated/v1` будет создан в snapshot шаге |
| IX Baseline Reality Check | ✅ Applied — B1-B6 verified, QS-1..QS-5 pending |
| Мод §8 п.1 (только Z_SoC) | ✅ Все файлы в Project Structure под `mods-source/Z_SoC_1.2_Dev/` |
| Мод §8 п.2 (бэкапы) | ✅ N/A — F5 без `.backup` |
| Мод §8 п.3 (DEV_MODE) | ✅ `DEV_F5_VERBOSE` флаг; все DEV-команды гейтнуты |
| Мод §8 п.4 (спавн через лор) | ✅ N/A |
| Мод §8 п.5 (worktree) | ✅ `005-warfare-story-gated` |
| Мод §8 п.6 (новая игра) | ✅ quickstart.md покрывает |
| Мод §8 п.7 (логи) | ✅ QS-1..QS-5 — grep verification commands |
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
