# Implementation Plan: F6 — SoC Total Conversion Overlay

**Branch**: `006-artifacts-zones-soc` | **Date**: 2026-05-23 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/006-artifacts-zones-soc/spec.md`
**Stage tags**: [`spec/006-artifacts-zones-soc/v1`](./spec.md) → [`clarify/006-artifacts-zones-soc/v1`](./spec.md#clarifications) → `plan/006-artifacts-zones-soc/v1` (этот документ)

---

## Summary

F6 закрывает **SoC Total Conversion Overlay** — L-XL фича (5-10 dev-days), превращающая Anomaly/Anthology 2.0 в визуально-звуковую копию Shadow of Chernobyl. Пять user stories: (US-1) SoC main menu — background + music + button layout, (US-2) SoC loading screens per location, (US-3) SoC ambient/combat/stinger music для 18 canonical locations, (US-4) Anomaly chrome removal — MCM whitelist + branding cleanup, (US-5) SoC UI sound effects. Все 19 FR, 8 SC.

Архитектура — **XML/LTX overrides** для menu layouts + **DLTX patches** для configs (MCM visibility, loading screen assignments) + **Lua scripts** для music/sound management (location-aware ambient track selection, combat triggers, crossfade) + **texture/audio asset porting** из SoC baseline. Бинарные ассеты (DDS/OGG) в репо НЕ попадают — они либо уже в Anthology baseline, либо портируются из SoC installation пользователем. F6 НЕ трогает движок — только overlay слой поверх Anomaly/Anthology.

---

## Technical Context

**Language/Version**: Lua 5.1 (X-Ray engine scripting), LTX (DLTX патчи через `mod_*.ltx` pattern), XML (UI layouts для X-Ray UI system), OGG audio, DDS textures. cp1251 encoding для любых Russian text.

**Primary Dependencies**:

- **X-Ray engine UI system**: XML layout files (`ui_*_main_menu.xml`, `ui_*_loading_screen.xml`) — override pattern через DLTX.
- **X-Ray engine audio**: `sound_theme.script`, `music_theme.script` — engine-native music management. F6 расширяет через Lua overlay.
- **Anomaly MCM (Mod Configuration Manager)**: `mod_system_mcm*.ltx` — ~50+ option groups. F6 добавляет whitelist overlay.
- **Anthology baseline**: existing SoC-era assets (textures, audio) — частично уже портированы Anthology. F6 реиспользует + дополняет.
- **F0 baseline**: `valera_config.script` (DEV_MODE, +DEV_F6_VERBOSE флаг).
- **F4 contract**: SoC storyline milestones — F6 реиспользует info_portion names для music trigger alignment (FR-009).
- **F5 contract**: Warfare story-gated — mode toggle hidden from menu но system active underneath (FR-004).

**Storage**:

- **Persistent**: engine save format Anomaly. MCM preferences persist автоматически через engine.
- **No new pstor** — F6 НЕ создаёт собственных pstor-ключей. Music state = engine-managed через `sound_theme`/`music_theme` infrastructure.
- **Audio/texture assets**: stored in `gamedata/textures/` и `gamedata/sounds/` — either Anthology baseline or user-ported from SoC.

**Testing**:

- **Manual playtest** через MO2: launch → menu verification → new game → travel 5+ locations → 30 min gameplay.
- **DEV_MODE команды**: `dump_soc_audio_status`, `force_play_location_music <level>` — за DEV_MODE гейтом (FR-017).
- **Cross-section regression**: F0-F5 acceptance criteria продолжают выполняться при F6 active (SC-008).
- **Log analysis**: grep `_appdata_/logs/xray_<username>.log` на отсутствие missing-asset warnings.
- **Нет автотестов** — X-Ray engine не поддерживает Lua unit-тесты.

**Target Platform**: Windows x64, Anomaly 1.5.3 (Monolith x64) + Anthology 2.0. X-Ray engine 1.6. Тесты — на дев-машине автора с MO2 junction-конфигурацией.

**Project Type**: STALKER game mod (`mods-source/Z_SoC_1.2_Dev/` оверлей, junction-mounted в MO2 instance).

**Performance Goals**:

- **FPS ≥30** — критерий приёмки ТЗ (SC-007).
- **Audio overhead ≤2% frame budget** — streaming OGG playback via engine = negligible. Lua music manager fires on level-change events only, not per-frame.
- **Loading times**: ≤30 сек (inherits from Anthology base). Texture replacement = same resolution, no loading impact.
- **Memory**: SoC audio ~30 files × ~5MB each ≈ 150MB — within engine budget, streamed not loaded all at once.

**Constraints**:

- **Constitution мода §8 п.1**: правки **только** в `mods-source/Z_SoC_1.2_Dev/`. Никаких изменений в `[ANT]`/`[BS]`/других модов.
- **§8 п.2** (Бэкапы вне gamedata): N/A — F6 не создаёт `.backup`.
- **§8 п.3 DEV_MODE**: все debug-принты и DEV-команды обёрнуты `if valera_config.DEV_MODE then` (FR-017).
- **§8 п.4 Спавн через лор**: N/A — F6 не спавнит предметы.
- **§8 п.6 Тестирование = новая игра**: SC-001..SC-008 — playthrough от новой игры.
- **§8 п.7 Логи >>> предположения**: все quick-scan findings = grep-verified.
- **§8 п.8 Мокапы — закон**: Menu layout changes — XML structure follows SoC originals; visual mockups in spec are reference.
- **No binary assets in repo**: DDS textures и OGG audio files — NOT committed. Reference list in data-model.md; user ports from SoC installation or Anthology baseline provides.

**Scale/Scope**:

- **~20-30 config files** (XML/LTX/Lua):
  - **~3-5 XML UI layouts** (main menu, loading screen, opt. dialog tweaks)
  - **~8-10 DLTX patches** (MCM visibility, loading screen assignments, sound theme overrides)
  - **~2-3 Lua scripts** (music manager, UI sound manager, opt. location audio registry)
  - **~1 edit** в `valera_config.script` (DEV_F6_VERBOSE flag)
- **~30 audio files** ported (18 location ambients + combat tracks + main theme + UI sounds)
- **~20 texture files** ported (18 loading screens + main menu background + opt. button textures)
- **5-10 dev-days** estimated

---

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

> Notes: `.specify/memory/constitution.md` v1.4.0 — constitution `clai-helpers` CLI (upstream repo). Принципы I-V, VIII — N/A для F6 (F6 — модовая фича). Применяются: VI (review-gate), VII (snapshot tags), IX (Baseline Reality Check — promoted in F5 retrospective, now applied).

### Principle VI — Cross-AI Review Gate (NON-NEGOTIABLE)

| Требование | Статус | План |
|------------|--------|------|
| `/speckit.analyze` PASS | ⏳ Pending | После `/speckit.tasks` |
| ≥2 external reviewers PASS | ⏳ Pending | Codex + Antigravity (или Gemini) — после tasks.md |

**Result**: Gate не блочит plan-фазу. План соответствует требованию.

### Principle VII — Artifact Versioning

| Требование | Статус |
|------------|--------|
| `spec/006-artifacts-zones-soc/v1` | ✅ создан (specify snapshot) |
| `clarify/006-artifacts-zones-soc/v1` | ✅ создан (clarifications in spec.md) |
| `plan/006-artifacts-zones-soc/v1` | ⏳ создаётся в конце текущего шага |

**Result**: ✅ PASS.

### Principle IX — Baseline Reality Check

| Baseline finding | Статус | Где в spec.md |
|-----------------|--------|---------------|
| B1: SoC main menu assets PARTIALLY EXIST in Anthology | ✅ Verified | spec.md §0 |
| B2: SoC loading screen textures PARTIALLY EXIST | ✅ Verified | spec.md §0 |
| B3: SoC ambient audio — needs porting from SoC installation | ⚠️ Partial | spec.md §0 |
| B4: MCM infrastructure EXISTS (~50+ option groups) | ✅ Verified | spec.md §0 |
| B5: Anomaly game mode toggles EXIST (Warfare, Survival) | ✅ Verified | spec.md §0 |
| B6: SoC UI sound effects — needs porting from SoC installation | ⚠️ Partial | spec.md §0 |
| B7: X-Ray UI XML layout system EXISTS (menu override pattern) | ✅ Verified | spec.md §0 |
| B8: F4 milestone info_portions EXIST for music trigger alignment | ✅ Verified | spec.md §0 |
| B9: F5 Warfare hidden from menu — EXISTS (predecessor) | ✅ Verified | spec.md §0 |

**Quick-scan items** (QS-1..QS-6) defined in research.md — all non-blocking for plan phase.

**Result**: ✅ PASS — multi-axis baseline check completed BEFORE user stories drafted (Principle IX compliance).

### Constitution мода (docs/roadmap.md §8)

| Пункт | Статус | Где соблюдено |
|-------|--------|---------------|
| §8 п.1 Только в Z_SoC_1.2_Dev | ✅ | Project Structure — все файлы под `mods-source/Z_SoC_1.2_Dev/` |
| §8 п.2 Бэкапы вне gamedata | ✅ N/A | F6 без `.backup`-файлов |
| §8 п.3 DEV_MODE флаг | ✅ | FR-017; `DEV_F6_VERBOSE` flag; все DEV-команды гейтнуты |
| §8 п.4 Спавн предметов через лор | ✅ N/A | F6 не спавнит предметы |
| §8 п.5 Один speckit = один worktree | ✅ | Ветка `006-artifacts-zones-soc` |
| §8 п.6 Тестирование = новая игра | ✅ | SC-001..SC-008 — A-4 new game |
| §8 п.7 Логи >>> предположения | ✅ | QS-1..QS-6 — прямые grep verification commands |
| §8 п.8 Мокапы — закон | ✅ | XML layouts follow SoC originals as reference |

**Result**: ✅ PASS.

### Constitution Check Verdict

✅ **PASS** — нет нарушений. Complexity Tracking пуст. Переход к Phase 0.

---

## Project Structure

### Documentation (this feature)

```text
specs/006-artifacts-zones-soc/
├── spec.md                                       # ✅ Создан (specify + clarify)
├── plan.md                                       # 🔄 Этот файл
├── research.md                                   # 🔄 Phase 0 — R-1..R-14 + QS-1..QS-6
├── data-model.md                                 # 🔄 Phase 1 — 5 entities
├── quickstart.md                                 # 🔄 Phase 1 — playtest scenarios
├── contracts/                                    # 🔄 Phase 1
│   ├── soc_menu_layout.contract.md               # XML template для main menu override
│   ├── soc_loading_screen.contract.md            # LTX template для loading screen assignment
│   ├── soc_location_audio.contract.md            # Lua contract для location music manager
│   ├── mcm_whitelist.contract.md                 # MCM category visibility whitelist
│   ├── ui_sound_map.contract.md                  # UI action → SoC sound mapping
│   └── f4_f6_milestone_alignment.contract.md     # F4↔F6 milestone music trigger invariants
└── tasks.md                                      # 🔄 будет создан в /speckit.tasks
```

### Source Code (repository root) — STALKER mod overlay

```text
mods-source/Z_SoC_1.2_Dev/
└── gamedata/
    ├── configs/
    │   ├── ui/
    │   │   ├── mod_ui_main_menu_soc.xml                         # ➕ NEW — SoC main menu layout override
    │   │   └── mod_ui_loading_screen_soc.xml                    # ➕ NEW — SoC loading screen layout override
    │   ├── misc/
    │   │   ├── mod_system_mcm_whitelist_soc.ltx                 # ➕ NEW — MCM category visibility whitelist
    │   │   ├── mod_system_loading_screens_soc.ltx               # ➕ NEW — loading screen → level mapping
    │   │   └── mod_system_sound_themes_soc.ltx                  # ➕ NEW — UI sound override mappings
    │   └── scripts/
    │       └── (no F6 config scripts here — see gamedata/scripts/ below)
    └── scripts/
        ├── soc_music_manager.script              # ➕ NEW — location-aware ambient/combat/stinger music manager
        ├── soc_ui_sounds.script                  # ➕ NEW — UI sound effect remapping
        ├── soc_location_audio_registry.script    # ➕ NEW — 18 canonical SoC locations → audio track registry
        └── valera_config.script                  # ✏️ EDIT — добавить DEV_F6_VERBOSE = false
```

**Note**: Binary assets (DDS textures, OGG audio) NOT listed — they live in Anthology baseline or are user-ported from SoC installation. F6 references them by path; does not ship them in repo.

**Note (asset paths)**: Exact texture/audio file paths determined in Phase 0 quick-scan (QS-1..QS-3 = verify Anthology baseline has what we need, identify gaps requiring SoC porting). Asset reference list documented in `data-model.md`.

**Structure Decision**: STALKER game mod overlay (single project, junction-mounted в MO2).

- **Один scope**: `mods-source/Z_SoC_1.2_Dev/`. Никаких изменений в `[ANT]`/`[BS]`/других модах.
- **XML/LTX-patches pattern** (`mod_*.xml`, `mod_*.ltx`) — наследуется от F1/F4/F5.
- **~3 Lua scripts** — music manager + UI sounds + location registry.
- **1 edit** в `valera_config.script` — mirror F4/F5 pattern (`DEV_F6_VERBOSE`).
- **Menu layout** — XML override заменяет Anomaly menu structure на SoC-style.
- **MCM whitelist** — DLTX patch hides non-SoC categories from UI, keeps config keys intact (FR-011, FR-012).

---

## Phase 0: Outline & Research

См. [research.md](./research.md) для полного списка решений (R-1..R-14) и quick-scan checklist (QS-1..QS-6).

**Резюме**:

| Тема | Решение |
|------|---------|
| R-1 Menu layout override | XML DLTX override `mod_ui_main_menu_soc.xml` — SoC background + button layout |
| R-2 Main menu music | SoC main theme OGG on loop via `music_theme` engine infrastructure |
| R-3 "New Game" flow | Remove mode selection screen, direct-start SoC storyline (FR-003) |
| R-4 Loading screen artwork | DLTX patch mapping 18 SoC levels → loading screen textures |
| R-5 Location ambient music | Lua `soc_music_manager.script` — level-change event → correct ambient track |
| R-6 Combat music triggers | Hook into engine combat detection → SoC combat tracks |
| R-7 Story stinger music | F4 milestone info_portion → trigger SoC dramatic stingers (FR-009) |
| R-8 MCM whitelist | Pure Lua `valera_mcm_filter.script` — whitelist strategy, hide non-SoC categories at runtime (no DLTX) |
| R-9 UI sound remapping | Lua `soc_ui_sounds.script` — intercept UI events → SoC sound files |
| R-10 Anomaly branding removal | XML/LTX overrides strip Anomaly-specific text/images from UI |
| R-11 Non-SoC location fallback | Locations not in 18-canonical list → keep Anomaly defaults (FR-015) |
| R-12 Audio format compatibility | SoC OGG = Anomaly OGG — no conversion needed |
| R-13 Crossfade on level transition | Simple fade-out current track, new location ambient via engine default (FR-019) |
| R-14 DEV_MODE integration | `DEV_F6_VERBOSE` flag + `dump_soc_audio_status` / `force_play_location_music` commands |

**Все NEEDS CLARIFICATION закрыты** на clarify-этапе. Quick-scan items (QS-1..QS-6) уточняют baseline asset availability + exact file paths — fold-in на implement-фазе.

---

## Phase 1: Design & Contracts

**Outputs** (созданы в этом запуске):

| Артефакт | Описание |
|---------|----------|
| [data-model.md](./data-model.md) | 5 entities: SoCLocationAudio, SoCMenuAsset, SoCLoadingScreen, MCMCategoryVisibility, UISoundMap. State transitions, инварианты, asset reference list. |
| [contracts/soc_menu_layout.contract.md](./contracts/soc_menu_layout.contract.md) | XML template для main menu override (US-1) |
| [contracts/soc_loading_screen.contract.md](./contracts/soc_loading_screen.contract.md) | LTX template для loading screen → level mapping (US-2) |
| [contracts/soc_location_audio.contract.md](./contracts/soc_location_audio.contract.md) | Lua contract для location music manager (US-3) |
| [contracts/mcm_whitelist.contract.md](./contracts/mcm_whitelist.contract.md) | MCM category visibility whitelist (US-4) |
| [contracts/ui_sound_map.contract.md](./contracts/ui_sound_map.contract.md) | UI action → SoC sound mapping (US-5) |
| [contracts/f4_f6_milestone_alignment.contract.md](./contracts/f4_f6_milestone_alignment.contract.md) | F4↔F6 milestone music trigger invariants |
| [quickstart.md](./quickstart.md) | Manual playtest: US-1 (menu verification) + US-2 (3+ location travels) + US-3 (5 location music) + US-4 (30 min chrome check) + US-5 (inventory sound check) + edge cases + cross-section regression |

---

## Post-Design Constitution Re-check

После Phase 1 (data-model + contracts):

| Принцип | Re-check | Note |
|---------|----------|------|
| VI Cross-AI Review Gate | ⏳ Pending /speckit.review | Не блочит plan |
| VII Artifact Versioning | ✅ `plan/006-artifacts-zones-soc/v1` будет создан в snapshot шаге |
| IX Baseline Reality Check | ✅ Applied — B1-B9 verified, QS-1..QS-6 pending |
| Мод §8 п.1 (только Z_SoC) | ✅ Все файлы в Project Structure под `mods-source/Z_SoC_1.2_Dev/` |
| Мод §8 п.2 (бэкапы) | ✅ N/A — F6 без `.backup` |
| Мод §8 п.3 (DEV_MODE) | ✅ `DEV_F6_VERBOSE` флаг; все DEV-команды гейтнуты |
| Мод §8 п.4 (спавн через лор) | ✅ N/A |
| Мод §8 п.5 (worktree) | ✅ `006-artifacts-zones-soc` |
| Мод §8 п.6 (новая игра) | ✅ quickstart.md покрывает |
| Мод §8 п.7 (логи) | ✅ QS-1..QS-6 — grep verification commands |
| Мод §8 п.8 (мокапы) | ✅ XML layouts follow SoC originals |

✅ **Re-check PASS**. Готов к `/speckit.tasks`.

---

## Complexity Tracking

> Fill ONLY if Constitution Check has violations that must be justified.

(пусто — нарушений нет)

---

## Stop here

Команда `/speckit.plan` останавливается после Phase 1.

**Next**: `/speckit.tasks` для генерации `tasks.md` с dependency-графом и agent-routing.
