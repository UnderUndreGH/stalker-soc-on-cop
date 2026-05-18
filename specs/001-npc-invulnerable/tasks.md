# Tasks: F1 NPC Invulnerable Logic

**Feature**: F1 (см. [`docs/roadmap.md`](../../docs/roadmap.md))
**Branch**: `001-npc-invulnerable`
**Spec**: [`spec.md`](spec.md)
**Plan**: [`plan.md`](plan.md)
**Created**: 2026-05-18
**Estimated effort**: 4-6 часов (per plan.md §7)

> "Какое ТЗ — такое и ХЗ." — точные tasks = чистая имплементация.

---

## Tech Context (из plan.md)

- **Engine**: X-Ray 1.6 (Anomaly 1.5.3 Monolith x64)
- **Mod base**: A.N.T.H.O.L.O.G.Y 2.0 (через MO2 overlay)
- **Modification approach**: DLTX patches (mod_*.ltx) через AOEngine
- **File types**: .ltx (X-Ray config) + .xml (info_portions, character_desc)
- **No code execution**: F1 — конфигурация, не Lua-скрипты

---

## Phase 1: Setup

- [ ] T001 [SETUP] Verify pre-flight: (a) main contains F0 commit `e58f269` ✅ already merged; (b) current branch is `001-npc-invulnerable`; (c) `mods-source/Z_SoC_1.2_Dev/gamedata/{configs,scripts}/` structure exists; (d) MO2 sees junction `A.N.T.H.O.L.O.G.Y_2.0/mods/Z_SoC_1.2_Dev/` resolving to mods-source. Output: 4-line confirmation report (or fail list).

## Phase 2: Foundational (info_portion infra)

**Goal**: Создать новый info_portion `escape_lager_leader_done` для Фаната и зарегистрировать его файл в системе.

- [ ] T002 [GAME] Create `mods-source/Z_SoC_1.2_Dev/gamedata/configs/info_portions/info_escape_soc12.xml` defining `escape_lager_leader_done` info_portion (windows-1251 encoding, X-Ray info_portion XML schema, placeholder action block). Include header-comment explaining: portion is created in F1 but auto-triggered only in F4 (task_manager), in F1 — manual via console for tests.

- [ ] T003 [GAME] Register new info_portions file in `mods-source/Z_SoC_1.2_Dev/gamedata/configs/system.ltx`: append `, info_escape_soc12` to the existing `[info_portions] files = ...` comma-separated list (line containing `info_portions, info_upgrades, ...`). Single-line edit, no other changes.

## Phase 3: User Story 1 — Лис переживает атаку собак [P1: most visible bug]

**Goal**: Лис (esc_fox) immortal до завершения квеста; защита переопределяет Anthology's `{=is_warfare} false` bypass; survives запланированный спавн `esc_fox_dog_squad`.

**Independent test**: quickstart.md Test 1 — новая игра, `give_info soc_start` + `give_info escape_stalker_dog_spawn`, бежать к Лису через 30 сек, проверить жив.

- [ ] T004 [GAME] [US1] Create DLTX patch `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_stalker_fox.ltx` per [`contracts/esc_fox.contract.md`](contracts/esc_fox.contract.md). Override 5 sections via `![section]` syntax: `walker@esc_stalker_fox`, `remark@esc_stalker_fox`, `camper@esc_stalker_fox`, `remark@end_esc_stalker_fox`, `kamp@esc_stalker_fox`. New invulnerable expression: `{+escape_stalker_done} false, true` (replaces Anthology's `{=is_warfare} false, {!actor_true_enemy} true, false`). Include header-comment explaining override rationale + link to research.md §6.

## Phase 4: User Story 2 — Фанат жив в Warfare mode [P1: main F1 goal]

**Goal**: Фанат (esc_fanat) immortal even when Warfare режим включён через MCM. Это **основная техническая цель F1** — переопределить design decision Anthology.

**Independent test**: quickstart.md Test 4 — Warfare включён, 10 минут активной перестрелки в деревне Новичков, Фанат жив.

- [ ] T005 [GAME] [US2] Create **two** DLTX patches for Фанат per [`contracts/esc_fanat.contract.md`](contracts/esc_fanat.contract.md):
  - `mod_esc_fanat.ltx` — post-DV respawn variant, override 3 sections: `walker@esc_fanat`, `walker@surge`, `sleeper@sleeper_1`
  - `mod_esc_2_12_stalker_fanat.ltx` — simulation variant (active from game start), override 3 sections: `walker@esc_2_12_stalker_fanat`, `walker@surge`, `sleeper@sleeper_1`
  - Both use expression: `{+escape_lager_leader_done} false, true`. Depends on T002+T003.

## Phase 5: User Story 3 — Шустрый выживает в плену на АТП [P2]

**Goal**: Шустрый (esc_shustryi) immortal в состоянии пленника на АТП до момента когда игрок зачищает АТП и triggerит `+esc_kill_bandits_quest_kill`. Anthology baseline = NONE protection.

**Independent test**: quickstart.md Test 3 — 30 мин real time без посещения АТП, Шустрый жив на месте, диалог `escape_shustryi_start` доступен.

- [ ] T006 [GAME] [US3] Create DLTX patch `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_lager_shustryi.ltx` per [`contracts/esc_shustryi.contract.md`](contracts/esc_shustryi.contract.md). Add invulnerable to 5 sections via `![section]` syntax: `walker@esc_lager_prisoner`, `remark@esc_lager_help`, `remark@esc_shustryi_wait`, `remark@esc_lager_prisoner`, `remark@wait_player_at_lager`. Expression: `{+esc_kill_bandits_quest_kill} false, true`. Include header-comment about coupling with F2 (Nimble trader 2.0) which will extend this protection.

## Phase 6: User Story 4 — Толик защищён в wounded-state [P2: wounded compat CRITICAL]

**Goal**: Толик (esc_tutorial_wounded) immortal в wounded-state до получения `tutorial_wounded_help`. **CRITICAL риск**: invulnerable НЕ должен ломать wounded-state механику (hp_state, wounded animations, dialog trigger).

**Independent test**: quickstart.md Test 5 — спавн в стартовом домике, визуально проверить Толик в wounded-анимации, спавнить через console врагов рядом, Толик жив + wounded-state работает.

- [ ] T007 [GAME] [US4] Create DLTX patch `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_corps_wounded.ltx` per [`contracts/esc_tutorial_wounded.contract.md`](contracts/esc_tutorial_wounded.contract.md). Add invulnerable to 2 LOGIC sections via `![section]` syntax: `walker@wounded_esc_corps_wounded`, `remark@thanks_esc_corps_wounded`. Expression: `{+tutorial_wounded_help} false, true`. **DO NOT** patch `[wounded@esc_corps_wounded_heavy]` section — it defines HP threshold, not logic state. Include header-comment about wounded compatibility risk.

## Phase 7: Polish & Cross-Cutting Concerns (sync barrier — waits T004..T007)

- [ ] T008 [E2E] Execute all 7 verification tests from [`quickstart.md`](quickstart.md) §2: Test 1 (Lis dog attack survival), Test 2 (Lis mortal after quest), Test 3 (Shustryi captive survives), Test 4 (Fanat in Warfare — MAIN F1 GOAL), Test 5 (Tolik wounded-state compat), Test 6 (Save/load consistency), Test 7 (10h gameplay zero crashes). Record DLTX activation evidence from `_appdata_/logs/xrEngine.log`. If failures → document in `specs/001-npc-invulnerable/test-failures.md` for triage; do NOT mark T008 complete until all 7 pass or are explicitly waived with rationale.

- [ ] T009 [DOC] Update `specs/001-npc-invulnerable/spec.md` §13 (mark all sign-off checkboxes complete after T008 PASS). Update `docs/roadmap.md` F1 row: status → ✅ Done, actual effort hours, link to PR/merge commit. Update memory file `project_soc_mod.md` Current state section: "F1 done on branch 001-npc-invulnerable, X/Y tests passed, merge pending".

---

## Dependencies

```
T001 → T002, T004, T006, T007
T002 → T003
T003 → T005
T004 + T005 + T006 + T007 → T008
T008 → T009
```

**Read this graph as**:
- T001 unlocks 4 lanes simultaneously: foundational (T002), Лис (T004), Шустрый (T006), Толик (T007)
- T002 unlocks T003 (single chain inside foundational lane)
- T003 unlocks T005 (Фанат needs the new info_portion file registered)
- T008 starts only when ALL 4 NPC patches are done (fan-in)
- T009 starts after T008

---

## Parallel Lanes

| Lane | Tasks (sequential within lane) | Agent | Start condition | Bottleneck? |
|------|--------------------------------|-------|------------------|-------------|
| **Lane 1 (Setup)** | T001 | [SETUP] | At start | — |
| **Lane 2 (Foundational+Фанат)** | T002 → T003 → T005 (2 files) | [GAME] | After T001 | ✅ Critical path |
| **Lane 3 (Лис)** | T004 | [GAME] | After T001 | — |
| **Lane 4 (Шустрый)** | T006 | [GAME] | After T001 | — |
| **Lane 5 (Толик)** | T007 | [GAME] | After T001 | — |
| **Lane 6 (E2E)** | T008 | [E2E] | After T004 + T005 + T006 + T007 | ✅ Critical path (3-4h testing) |
| **Lane 7 (Docs)** | T009 | [DOC] | After T008 | — |

**Parallelism observation**: Lanes 3, 4, 5 могут идти одновременно с Lane 2. Если работает один разработчик последовательно — то реальный порядок: T001 → T002 → T003 → [T004, T005, T006, T007 в любом порядке] → T008 → T009. Если работает группа агентов — 4 GAME-lane'а параллелизуются.

---

## Agent Summary

| Agent | Task count | Tasks | Notes |
|-------|-----------|-------|-------|
| `[SETUP]` | 1 | T001 | Pre-flight sanity check |
| `[GAME]` | 6 | T002, T003, T004, T005 (2 files), T006, T007 | Основной body работы: .ltx + .xml файлы для X-Ray |
| `[E2E]` | 1 | T008 | Тестинг через запуск Anomaly + новая игра (3-4 часа real time) |
| `[DOC]` | 1 | T009 | Финализация документации (spec amendments + roadmap update) |
| **TOTAL** | **9** | — | — |

**Tag justification**:
- `[GAME]` (conditional): plan.md tech stack включает X-Ray engine (Anomaly), а это **гейм-моддинг**. Тег `[GAME]` подходит лучше всего из стандартного списка. `[BE]` слишком натянуто для .ltx-конфигов.
- `[E2E]`: T008 — это interactive testing через запуск игры. Не unit-тесты Lua (их нет в F1).
- `[DOC]`: T009 — обновление spec/roadmap/memory, чистая документация.

---

## Critical Path

```
T001 → T002 → T003 → T005 → T008 → T009
```

**Длина**: 6 задач (из 9 общих).

**Effort распределение**:
- T001: ~5 мин (verify checks)
- T002: ~15 мин (XML файл + comments)
- T003: ~5 мин (1-строчный edit system.ltx)
- T005: ~20 мин (3 секции DLTX patch + comments)
- T008: **3-4 часа** (interactive testing — главный bottleneck)
- T009: ~30 мин (3 файла update)

**Итого критпуть**: ~4-5 часов (точно совпадает с plan.md effort estimate 4-6ч).

**Параллельность экономит**: T004, T006, T007 (по ~20 мин каждая) идут вместе с T002→T003→T005, не добавляя времени. Без параллелизма было бы ~5.5-6.5 часов.

---

## Implementation strategy

### MVP first

**MVP = T001 → T002 → T003 → T005 → smoke test T004**

То есть:
1. Setup + foundational (T001-T003)
2. Сделать Фаната (T005) — самая принципиальная цель F1 (Warfare переопределение)
3. Сделать Лиса (T004) — самый visible bug в Anthology vanilla
4. Smoke test: запустить игру, проверить Test 1 (Лис) и Test 4 (Фанат) из quickstart
5. Если работает → продолжать остальное

Если smoke test FAILED — STOP, не делать оставшиеся NPC, диагностировать DLTX-проблему.

### Incremental delivery

После smoke test:
- T006 (Шустрый) — easy ADD, низкий риск
- T007 (Толик) — wounded-compat risk, делать **последним** из NPC чтобы изолировать в case проблем

### Parallel agent strategy

Если работает несколько ИИ-агентов одновременно:
- **Lane 2-5 параллельно** после T001 — 4 разных файла, нулевые пересечения
- T002 и T003 — последовательно внутри Lane 2 (T003 правит system.ltx после того как T002 создал файл)
- T008 — нельзя параллелить (один запуск игры = одна сессия тестов)

### Risk-driven order

Если хочется минимизировать **риск открытия больших проблем**:
1. T002+T003 (info_portion infra) — простая проверка что DLTX работает
2. **T007** (Толик) первым — wounded-compat risk самый высокий
3. T005 (Фанат) — Warfare переопределение
4. T004, T006 — easy остальные

---

## Graph self-validation

- [x] Every task ID in Dependencies exists in the task list (T001-T009 все определены)
- [x] No circular dependencies (DAG: T001 → T002 → T003 → T005 → T008 → T009 — линеен; T004/T006/T007 параллельны)
- [x] No orphan task IDs referenced that don't exist
- [x] Fan-in uses `+` only (T004 + T005 + T006 + T007 → T008)
- [x] Fan-out uses `,` only (T001 → T002, T004, T006, T007)
- [x] No chained arrows on a single line

✅ Graph validation PASS.

---

## Format validation

All tasks follow `- [ ] [TaskID] [AGENT] [Story?] Description with file path`:

- [x] T001-T003: NO story label (Setup + Foundational phases)
- [x] T004 [US1], T005 [US2], T006 [US3], T007 [US4]: story labels present
- [x] T008, T009: NO story label (Polish phase)
- [x] All tasks have absolute or relative file paths in description
- [x] All tasks have agent tag in correct position

✅ Format validation PASS.

---

## Suggested MVP scope

**Minimum demonstrable F1**: T001 + T002 + T003 + T005 (Фанат) + T008 Test 4 only.

Это даёт:
- Главную техническую цель F1 (Фанат в Warfare выживает)
- Доказательство что DLTX-подход работает
- Около 1.5 часов работы вместо 4-6

Если smoke test для Фаната PASS — расширять до полного F1. Если FAIL — диагностика DLTX до того как тратить время на остальные 3 NPC.

---

## Snapshot Stage

`.specify/scripts/snapshot-stage.{sh,ps1}` отсутствует в этом репо (см. roadmap §7). Snapshot tag НЕ создаётся. Если хочется — можно вручную:

```powershell
git tag "tasks/001-npc-invulnerable/v1" -m "F1 tasks generated, ready for /speckit.implement"
```

Но это **опционально** и требует ручного действия пользователя.

---

## Next command

После approve этого tasks.md → `/speckit.implement` для автоматического выполнения T001-T009 (или ручного по списку). T008 потребует пользовательского участия (interactive testing в игре).
