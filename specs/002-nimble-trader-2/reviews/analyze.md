# SpecKit Analyze: 002-nimble-trader-2

**Reviewer**: analyze (Claude self-consistency)
**Reviewed at**: 2026-05-18T17:14:20Z
**Commit**: db3ebc263a92473ef92041bdac43d9bfc147430f
**Argument**: `specs\002-nimble-trader-2\reviews` — no-op (path совпадает с дефолтным output-dir; не override)
**Artifacts**: spec.md, plan.md, tasks.md, research.md, data-model.md, quickstart.md, contracts/{shustriy.script,dialogs,invulnerable,tm_quest,pstor}.contract.md
**Stage tags** (Principle VII): ✅ `clarify/.../v1`, `plan/.../v1`, `tasks/.../v1` (verified via `git tag --list`)
**External reviews present**: `reviews/claude.md` (HIGH, 3 HIGH/5 MEDIUM/2 LOW), `reviews/gemini.md` (HIGH, 2 HIGH/2 MEDIUM/0 LOW)

> "Прошёл по трубам второй раз с фонариком — нашёл то, что в первый раз отнёс к 'нормальной капели'. Это не капель, это струйка из-под манжеты." — Valera

---

## Re-evaluation context (важно)

**Предыдущий verdict PASS (2026-05-18T16:33:33Z) пересматривается.** Причины:

1. **Ultrathink directive** в текущем запуске даёт мандат на углублённую проверку — engine-level семантика, которую первый проход относил к "domain внешнего ревьюера", оказывается detectable на artifact-уровне как coverage gaps + cross-contract inconsistencies.
2. **Внешние ревью (Principle VI gate ×2)** независимо нашли 3 HIGH findings (Claude reviewer F1-F3, Gemini reviewer F1/F4) которые **должны были быть** detected на consistency-pass. Reviewer's note: "analyze: PASS вердикт корректен для consistency check, но analyze не проверял engine-level semantics — это domain внешнего ревьюера" — это самооправдание, не оправдание. Cross-contract несоответствия (e.g. `time()` в одном контракте + "game-time seconds" в другом) — это **именно** consistency check'а scope.
3. **H1-H4 фиксы из предыдущей сессии остаются в силе** (verified via grep). Они не отменены этим re-eval.

**Новый verdict отражает то, что ultrathink-pass должен был эмиттить с самого начала**, плюс артефакт-уровневая интерпретация reviewer findings.

---

## Findings

### NEW HIGH findings (ultrathink-pass + reviewer cross-check)

| ID | Category | Severity | Location(s) | Summary | Recommendation |
|----|----------|----------|-------------|---------|----------------|
| E1 | Coverage gap / Inconsistency | HIGH | shustriy.script.contract.md:58 (on_game_start description), tasks.md:54 (T010 pstor), tasks.md:73 (T016 timer callback), spec.md:118 (FR-006) | `on_game_start()` в контракте описан как "no-op если pstor восстановлен из сейва". Но `CreateTimeEvent` **не персистится** в X-Ray save-файл (стандартное поведение engine — time events session-only). Pstor хранит `deadline_at`, но **никакая задача** в tasks.md не имплементирует восстановление `CreateTimeEvent` из pstor при загрузке. После save/load `pending`-заказ остаётся в pstor навсегда — `ready_for_pickup` никогда не наступит. **FR-006 ("save/load preserves orders") частично сломан**: state restored, behavior — нет. SC-013 fails. Claude reviewer F1 + Gemini F4 (related). | Добавить новую задачу `T012a [BE]` между T012 и T013: "Implement `restore_pending_timers()` в `shustriy.on_game_start()`: для каждого `pstor.get_active_orders()` со `status==pending` вычислить `remaining = deadline - game.get_game_time()`; если remaining > 0 → `CreateTimeEvent` с остатком; если ≤ 0 → `mark_order_ready` immediately + send PDA tip." Обновить shustriy.script.contract.md:58 убрав "(no-op если pstor восстановлен)". Если quick-scan покажет что CreateTimeEvent **персистится** в Anomaly fork — задача N/A, но это нужно зафиксировать в research.md R-13/R-14. |
| E2 | Inconsistency / Underspec | HIGH | tasks.md:74 (T017), tasks.md:42 (T009), contracts/shustriy.script.contract.md:147 | T017: "Wire `on_box_use` callback ... через `xr_motivator.on_use_callback` или `bind_inventory_box` (точный API — **confirmed by quick-scan T009**)". Но T009's scope (smart_terrain имя, waypoints, drop-spot координаты, quest_item координата, wpn_groza_nimble existence) **не включает** verify of `on_use` callback на dynamically-spawned `inventory_box`. T017 ссылается на confirmation, которой не существует. Без подтверждённого callback API — невозможно детектировать момент looting → FR-001 (FR-024 для US-3) **не работает end-to-end**. Claude reviewer F2 + Gemini F1 area. | Расширить T009 scope: добавить пункт "(е) подтвердить, что `inventory_box` спавненный через `alife():create(...)` вызывает `on_use` / `on_actor_use` callback в Anomaly. Если нет — оценить альтернативы: (a) `bind_inventory_box` extension с кастомным binder; (b) actor inventory change callback; (c) periodic poll через CreateTimeEvent 5s. Выбранный подход зафиксировать в research.md новой секцией R-14 перед T017." Альтернативно — рассмотреть Gemini's предложение "static world stashes (`inv_box*`)" как fallback. |
| E3 | Inconsistency | HIGH | shustriy.script.contract.md:215 (`time()` в example flow), tasks.md:71 (T014: `time(), time()+timers[cat]`), pstor.contract.md:44-45 (Order fields "game-time seconds"), data-model.md:81 (`Order.deadline_at` "game-seconds") | shustriy.script.contract.md строка 215 использует `time()` для deadline arithmetic: `pstor.create_order(..., time(), time()+3600)`. T014 повторяет: `time(), time()+timers[cat]`. В X-Ray Lua **`time()` = OS time (real-world seconds)**, **`game.get_game_time()` = game time**. CreateTimeEvent работает в game-time. Pstor schema (pstor.contract.md §2, data-model.md) описывает поля как "game-time seconds". Mixing OS time в pstor → данные бессмысленны при сравнении с `game.get_game_time()` в timer-callback → **корруция данных save-файла** на каждом deadline calculation. Claude F3 + Gemini F4. **RESOLVED (2026-05-18, current commit)**: shustriy.script.contract.md:216 уже использует `game.get_game_time()` (verify: line 216 — `pstor.create_order(..., game.get_game_time(), game.get_game_time()+3600)`). Ссылка на :215 устарела (off-by-one после edit). External reviewer gemini-code-assist 2026-05-18 справедливо отметил это расхождение (PR #3 comment 3261082796). | Глобальная замена `time()` → `game.get_game_time()` в:<br>(a) shustriy.script.contract.md:215 + любых других example flows ✅ (done)<br>(b) tasks.md T014 description ✅ (verify в текущем commit)<br>(c) Добавить в pstor.contract.md §2 явную ноту: "**Все number-поля хранят game-time seconds от `game.get_game_time()`. `time()` (OS time) запрещён.**"<br>(d) Добавить в data-model.md (entity Order, Quest) "(units: game-time seconds via `game.get_game_time()`)" на каждом deadline-поле. |

### NEW MEDIUM findings (ultrathink-pass + reviewer cross-check)

| ID | Category | Severity | Location(s) | Summary | Recommendation |
|----|----------|----------|-------------|---------|----------------|
| E4 | Coverage gap | MEDIUM | shustriy_dropbox.contract.md (cleanup_empty_boxes "DEV_MODE / once-per-session"), tasks.md:128 (T036 list) | `cleanup_empty_boxes()` помечен как DEV_MODE-only. В релизной сборке после много заказов пустые `inventory_box` остаются на уровне → save bloat (RISK-2 area) + level clutter. Нет production-mode cleanup task'а. Claude F4 (MEDIUM), Gemini F1 (HIGH — disagreement в severity). | Сделать cleanup production-логикой: либо (a) в `on_box_use` сразу после empty-check → `alife():release`; либо (b) в `on_game_start` обход story_id'шных box'ов + release. Документировать в shustriy_dropbox.contract.md INV-D4. Обновить T017 описание добавив release-step. |
| E5 | Underspec | MEDIUM | research.md:226-229 (R-8 algorithm), tasks.md:55 (T011 pick_drop_spot) | R-8: "Случайный выбор из этой таблицы (без повторов в рамках одного заказа)". Это исключает повтор для ОДНОГО заказа, но **не** исключает координаты уже занятые активными заказами других категорий. Параллельные заказы (EC-3 — pistol + assault) могут попасть на тот же XYZ → physics Z-fighting / explosive interaction. Gemini F2 + Claude F5. | Расширить `pick_drop_spot()` signature до `(level_name, exclude_spot_ids)`. T011 description: "перед выбором фильтровать `drop_spots[level]` исключая `spot_id`-ы из `pstor.get_active_orders()` где `drop_level == level`. Если результирующая список пуст — escalate (fallback к escape pool или error). Обновить R-8 в research.md. |
| E6 | Semantic gap / Underspec | MEDIUM | shustriy_dropbox.contract.md:141 (on_box_use), invariant INV-D3 | `on_box_use` фактически срабатывает при **открытии** inventory_box, не при **изъятии item**. Игрок может открыть → не забрать → marker снят, order закрыт в pstor, item остаётся бесхозный в box. UX-баг + лор-разрыв. Не задокументирован как known limitation. Claude F6 + Gemini F3. | В shustriy_dropbox.contract.md обновить INV-D3: "**on_box_use считается моментом получения заказа.** Если игрок открыл box но не забрал item — order всё равно завершается, item остаётся в box для manual pickup. Known limitation v1.0; альтернатива (take_item_from_box callback) — TBD F2.5." Альтернативно — переключить на actor inventory change callback (item added detection). |
| E7 | Coverage gap | MEDIUM | quickstart.md §1-§4 (нет сценария EC-2), spec.md:97 (EC-2) | EC-2: "Игрок заказал стволы, но между заказом и доставкой Шустрый мигрировал". Cross-US edge case (US-1 + US-2 simultaneously). Quickstart §1 (US-1 в captured-state), §2 (миграция), §4 (full path линейно). Нет сценария "заказать на АТП → freedom-dialog → pickup в новой location". RISK-3 (cross-level map markers) релевантен сюда. Claude F7. | Добавить Scenario E в quickstart §4 (cross-cutting): "Заказать pistol на АТП → подождать ready (1 game-hour) → выполнить freedom-диалог → миграция → подойти к маркеру в location доставки → подтвердить: (а) тайник на месте, (б) маркер на карте отображается из любой location, (в) ветка 'напомни координаты' работает с новой позиции Шустрого в Деревне." Привязать к sign-off EC-2. |
| E8 | Underspec / Engine semantics | MEDIUM | research.md:188-192 (R-7 quest_item), contracts/tm_quest.contract.md:62-63 | R-7: `[quest_item_shustryi_flash_v1]:device_flash` с `quest_item = true, cost = 0`. `quest_item=true` блокирует drop из инвентаря, но **не блокирует продажу через trade UI** в Anomaly (standard behavior — quest_item ≠ cant_sell). Если игрок продаст флешку Сидоровичу/Шустрому в trade-сессии (M5 территория) → квест **необратимо stuck в `accepted`** state. Шустрый invulnerable навсегда. Claude F8. | Добавить в R-7 research.md: "`cost = 0` недостаточно — добавить `cant_sell = true` (если Anomaly engine поддерживает) или использовать `af_*`-base (artefacts по умолчанию не продаются стандартными trader-конфигами). T028 обновить DLTX-патч соответственно." Quick-scan: проверить `cant_sell` flag в Anomaly + behavior `af_*` бaz через trade UI. |

### MEDIUM findings (carry-over from previous analyze, unchanged)

| ID | Category | Severity | Location(s) | Summary | Recommendation |
|----|----------|----------|-------------|---------|----------------|
| M1 | Inconsistency | MEDIUM | data-model.md:166-168, contracts/pstor.contract.md:51-56, contracts/shustriy.script.contract.md:115-117 | `Quest.deadline_at` и `Order(unique).deadline` оба persistятся в pstor; дрейф возможен. | Канонизировать один источник; second derive/drop. |
| M2 | Inconsistency | MEDIUM | data-model.md:131, contracts/pstor.contract.md:34-46 | `DropPoint.safe_spot_id` в entity model, но не в pstor schema. | Add to schema или mark runtime-only. |
| M3 | Ambiguity | MEDIUM | research.md:78-81, contracts/shustriy.script.contract.md:191-198, tasks.md:92 (T022) | Smart terrain switch API — 3 кандидата без выбранного; T009 scope не покрывает. | Расширить T009 пунктом (ж). |
| M4 | Engine semantics | MEDIUM | research.md:84-89, contracts/invulnerable.contract.md:70-71 | `active = {+info} A, B` non-standard X-Ray syntax — flagged quick-scan, но в контракте как definitive. | Заменить на `on_info = {+info} %=switch%` pattern. |
| M5 | Inconsistency | MEDIUM | contracts/invulnerable.contract.md:118-122, spec.md:257 | `trade_enable=true` в village + Out of Scope "no trade" — UX ambiguity. | Решить: trade_enable=false или stub-empty profile. |
| M6 | Underspec | MEDIUM | contracts/tm_quest.contract.md:62-64, tasks.md:42 (T008), tasks.md:114 (T031) | Story_id assignment API не explicit (`cse_alife_object:set_story_id`). | Уточнить T031 explicit API. |
| M7 | Coverage gap | MEDIUM | quickstart.md §1, spec.md:165 (SC-003) | SC-003 (delivery accessible 5 game-hours after ready) — нет playtest сценария. | Add Scenario D §1. |

### LOW findings (carry-over + new)

| ID | Category | Severity | Location(s) | Summary | Recommendation |
|----|----------|----------|-------------|---------|----------------|
| L1 | Ambiguity | LOW | tasks.md:128 (T036) | `level.add_call` cited for console-command registration — wrong API (level.add_call = per-frame). | Use Anomaly console-extension hook. |
| L2 | Engine semantics | LOW | contracts/tm_quest.contract.md:33 | `condlist_2` с `%=effect%` — нестандартное использование. | Перенести в `on_state_change`. |
| L3 | Cosmetic | LOW | spec.md:69 (AS-2), contracts/dialogs.contract.md:201 | "ты свободен" в спеке vs полная реплика в диалоге. | Wording cleanup. |
| L4 | Ambiguity | LOW | contracts/tm_quest.contract.md:44 | `target = $story_id(dynamic)` — re-resolution at task-tick? | Quick-scan + fallback explicit map_marker. |
| L5 | Ambiguity | LOW | tasks.md:111 (T028), research.md:188 | `device_flash` base "(или эквивалент)" — T009 не verify'ит. | Расширить T009 пунктом (з). |
| L6 | Cosmetic | LOW | data-model.md:152, spec.md:152 | Courier entity excluded, но всё ещё в Entities section. | Перенести в Deferred-section. |
| E9 | Cosmetic / Lore | LOW | contracts/dialogs.contract.md:189-198 (phrase 0-1 freedom dialog) | Phrase 0 ("Эй, ты живой?") и phrase 1 (Шустрый рассказывает про побег) не имеют precondition. Игрок видит narrative о побеге даже до зачистки АТП, когда phrase 2 ("Ты свободен") скрыта по precondition. Лор-разрыв. Claude F9. | Добавить precondition на phrase 0: `shustriy.can_see_freedom_dialog` (проверяет `has_info("esc_kill_bandits_quest_kill")`), либо переписать phrase 1 нейтрально ("Живой, сталкер. Спасибо что зашёл."). |
| E10 | UX | LOW | tasks.md:71 (T014), tasks.md:73 (T016), shustriy_config.script (category_labels) | `news_manager.send_tip` использует `drop_label` ("у деревни Новичков") без имени локации. Если игрок на Свалке а drop на Кордоне — непонятно куда идти. RISK-3 mitigates partially (map spot level-local), но текст не помогает. Claude F10. | В T014/T016: при `level.name() ≠ drop_level` дописать имя локации в tip ("Шустрый: заказ готов. Забери на Кордоне, у деревни Новичков"). Добавить хелпер `level_name_to_ru()` в shustriy_config.script. |

**Total findings**: 23 (0 CRITICAL, 3 HIGH, 12 MEDIUM, 8 LOW).

---

## Coverage Summary

| Requirement | Has Task? | Task IDs | Notes |
|-------------|-----------|----------|-------|
| FR-001 (тайник доставки) | ⚠️ | T011, T014, T017 | **E2 — on_use callback API unconfirmed** |
| FR-002 (ПДА + метка) | ✅ | T011, T014 | E10 — cross-level naming gap |
| FR-003 (нет тайм-аута) | ⚠️ implicit + E4 | — | E4 — production cleanup отсутствует; M7 — SC-003 не покрыт |
| FR-004 (блок дубля + remind) | ✅ | T013, T014, T015 | |
| FR-005 (пешая доступность) | ✅ | T009, T011 | E5 — collision filter missing |
| FR-006 (save/load заказов) | ⚠️ | T010 | **E1 — нет timer restoration task; FR-006 partially broken** |
| FR-010 (миграция через диалог) | ✅ | T007, T022, T023 | M3 — smart_terrain API choice |
| FR-011 (на АТП до триггера) | ✅ | T024 | |
| FR-012 (диалог после миграции) | ✅ | T025 | M5 — trade_enable conflict |
| FR-013 (необратимая миграция) | ✅ | T024 | M4 — active-condlist syntax |
| FR-014 (state в сейве) | ⚠️ | T010 | E1 — связан с timer state |
| FR-015 (нейтрально к новичкам) | ✅ | T025 | |
| FR-020 (ветка после миграции) | ✅ | T005, T032 | |
| FR-021 (квест в журнале ПДА) | ✅ | T029, T030 | L4 — dynamic story_id resolution |
| FR-022 (спавн без F4) | ✅ | T009, T028 | L5 — device_flash base unverified |
| FR-023 (handover убирает item) | ⚠️ | T031 | H4 closed; **E8 — quest_item может быть продан через trade UI** |
| FR-024 (тайник-канал для unique) | ⚠️ | T031 | E1+E2 апликейбл и здесь |
| FR-025 (однократный квест) | ✅ | T005, T032 | |
| FR-026 (state квеста в сейве) | ✅ | T010 | M1 — deadline redundancy |
| FR-027 (секционное имя) | ✅ | T027 | |
| FR-030 (только Z_SoC) | ✅ | all task paths | |
| FR-031 (DLTX-патчи) | ✅ | T024, T027 | |
| FR-032 (русский язык) | ✅ | T006, T030 | |
| FR-033 (совместимость с F1) | ✅ | T001, T024 | H1, H3 closed |
| **EC-2** (order + migration) | ❌ | — | **E7 — no quickstart scenario covering cross-US edge case** |

**Coverage**: 24/24 FR formally имеют tasks, но **4 FR помечены ⚠️** из-за E1/E2/E8 (functional gaps) и 1 edge case (EC-2) полностью без покрытия в playtest. Effective coverage: ~80% если считать функциональную полноту, 100% если считать только task→FR mapping.

---

## Constitution Alignment Issues

| Принцип | Compliance | Note |
|---------|-----------|------|
| VI (Cross-AI Review Gate) | ⏳ Partial — **2 external reviewers PASS требуются** | Текущее состояние: claude.md HIGH, gemini.md HIGH → **gate не пройден**. Нужны rework и re-review. |
| VII (Artifact Versioning) | ✅ | Все три stage tags present |

**Mod Constitution (`docs/roadmap.md §8`)**: все 8 пунктов адресованы. После H1-H3 fixes (предыдущая сессия) внутренних противоречий нет.

**Verdict**: Principle VI не блокирует analyze (это первый из трёх gates), но **общий gate-statys для `/speckit.implement` сейчас FAIL** — нужны (1) rework по E1/E2/E3 + (2) ≥2 external PASS verdicts после rework.

---

## Unmapped Tasks

Все 39 задач имеют story label либо принадлежат фазе Setup / Foundational / Polish. Unmapped задач нет.

**Однако**, ultrathink-pass выявил **отсутствующую задачу**:
- **T012a** (proposed) — Implement `restore_pending_timers()` в on_game_start. Без неё FR-006 incomplete. См. E1.

---

## Agent Routing Validation

| Check | Result |
|-------|--------|
| Every task has `[AGENT]` tag | ✅ 39/39 |
| Agent-tag vs file path consistency | ✅ |
| Dependency Graph section | ✅ |
| Dependency syntax (`→` / `+` only) | ✅ |
| Task IDs in deps all exist | ✅ |
| No circular dependencies | ✅ |
| Parallel Lanes table | ✅ |
| Agent Summary table | ✅ (totals match: 3+15+14+1+4+2=39 ✓) |
| Lane assignments match tags | ✅ |
| `[SEC]`/`[E2E]` after impl | ✅ |
| Shared file conflicts | ✅ none |

Routing checks PASS. Но новая задача T012a (E1 fix) должна быть встроена с dep `T011 + T012 → T012a → T013`, и T009 scope расширения (E2) меняют dep `T009 → T010/T011/T017` (T009 теперь блокирует ещё больше).

---

## Metrics

- **Total Functional Requirements**: 24
- **Total Success Criteria**: 13
- **Total Edge Cases**: 8 (EC-1..EC-8)
- **Total Tasks**: 39 (proposed +1 = T012a)
- **Coverage % (FR → ≥1 task, strict)**: 100% (24/24)
- **Coverage % (functional completeness)**: ~80% (E1/E2/E8 + EC-2 уменьшают)
- **Ambiguity count**: 5 (M3 + M4 + L1 + L4 + L5)
- **Duplication count**: 0
- **CRITICAL count**: 0
- **HIGH count**: 3 (E1, E2, E3)
- **MEDIUM count**: 12 (M1-M7 + E4-E8)
- **LOW count**: 8 (L1-L6 + E9, E10)
- **Total findings**: 23
- **Constitution violations**: 0 material direct; VI gate FAIL due to external reviewer HIGH verdicts

---

## VERDICT

```yaml
verdict: HIGH
override_reason: null
reviewer: analyze
reviewed_at: 2026-05-18T17:14:20Z
commit: db3ebc263a92473ef92041bdac43d9bfc147430f
critical_count: 0
high_count: 3
medium_count: 12
low_count: 8
previous_verdict: PASS (2026-05-18T16:33:33Z)
verdict_change_reason: |
  Ultrathink re-evaluation surfaced 3 HIGH artifact-level findings (E1, E2, E3)
  that shallow consistency-pass missed:
  - E1: FR-006 coverage gap (no timer restoration task; on_game_start contradicts pstor semantics)
  - E2: T017 references quick-scan confirmation that T009 doesn't actually do
  - E3: time() vs game.get_game_time() inconsistency across contracts and tasks
  All three are cross-artifact consistency issues — within analyze scope.
  External reviewers (claude.md, gemini.md) independently flagged same.
```

**Reasoning**: 3 HIGH findings → verdict **HIGH** per heuristic ("Multiple HIGH findings — implement should not proceed without rework").

Honest characterization: предыдущий analyze run эмиттил PASS базируясь на узком толковании "consistency check". Cross-contract несоответствия типа `time()` в одном месте + "game-seconds" в другом — это **именно** artifact consistency issue, не engine domain. Ultrathink углубление + external review cross-check показали что pass был неполным.

---

## Next Actions

### Path A — Полная переработка (recommended)

1. **Fix E1-E3** (HIGH) в spec/contracts/tasks. Approximate scope:
   - Добавить новую задачу T012a (timer restoration)
   - Обновить shustriy.script.contract.md:58 (on_game_start description)
   - Глобальный `time()` → `game.get_game_time()` в shustriy.script.contract.md:215, tasks.md T014
   - Расширить T009 scope: пункт (е) "on_use callback verification"
2. **Optional rework** E4-E8 MEDIUM (recommend doing E5 + E7 + E8 — physics collision + cross-US coverage + quest stuck — это malo'й scope batch).
3. **Re-run `/speckit.analyze`** → ожидаемый PASS после E1-E3 fix.
4. **Re-run external reviews** (`/speckit.review` от Codex/Antigravity для third opinion если хочется, или подождать что Claude/Gemini пересмотрят их HIGH verdicts после rework).
5. После ≥2 external PASS → `/speckit.implement`.

### Path B — Override (NOT recommended)

`--override "<reason>"` пропустит этот gate, но **не** обходит Principle VI requirement ≥2 external PASS. Поскольку оба external reviewer'а сейчас HIGH, override на analyze всё равно блокирует implement через VI. Прагматично бесполезно.

### Top-3 findings для приоритизации

1. **E3 (time API)** — самый дешёвый fix, чисто текстовый. ~5 правок. Закрывает Claude F3 + Gemini F4.
2. **E1 (timer restoration)** — требует новой задачи T012a + обновление контракта. ~15-20 минут.
3. **E2 (T009 scope для on_use)** — требует только расширение T009 description; настоящая работа в implement-фазе. ~5 минут.

---

## Optional remediation plan

Хотите, чтобы я подготовил concrete edits для E1+E2+E3 (top-3 HIGH)? Если да — укажу точные точки правки. Без подтверждения **не** буду применять. После apply → user может re-run /speckit.analyze для свежего verdict.

Также: имеет смысл закоммитить текущие 2 внешних ревью **до** rework, чтобы зафиксировать review-history (Principle VI audit trail).
