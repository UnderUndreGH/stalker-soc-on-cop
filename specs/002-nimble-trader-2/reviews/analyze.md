# SpecKit Analyze: 002-nimble-trader-2

**Reviewer**: analyze (Claude self-consistency)
**Reviewed at**: 2026-05-18T16:33:33Z
**Commit**: 30cbab3b9cb73b2edd62d4aa959c20e047135dec
**Working tree state**: uncommitted H1-H4 remediation edits applied in current session (см. § Remediation history ниже). Future re-clone at commit `30cbab3` без рабочей копии **не** будет содержать фиксы.
**Artifacts**: spec.md, plan.md, tasks.md, research.md, data-model.md, quickstart.md, contracts/{shustriy.script,dialogs,invulnerable,tm_quest,pstor}.contract.md
**Stage tags verified** (Principle VII): `clarify/002-nimble-trader-2/v1`, `plan/002-nimble-trader-2/v1`, `tasks/002-nimble-trader-2/v1` — все три present в `git tag --list`.

> "Трубы продули, течей нет. Что осталось — мелкая капель в стыках, не блокирует поток." — Valera

---

## Remediation history

Previous run (2026-05-18T15:58:29Z, same commit, pre-fix working tree) produced verdict **HIGH** с 4 HIGH findings (H1-H4). Все 4 закрыты в текущей сессии:

| Was | Files changed | Status |
|-----|---------------|--------|
| **H1** invulnerable AND-syntax breaks SC-023/EC-1/EC-7 | research.md (R-5, 2 occurrences + добавлен X-Ray condlist explainer), invulnerable.contract.md (6 строк через replace_all), tasks.md (T024, T025 inline) | ✅ Fixed |
| **H2** Pstor packet size estimate расходится (256/220/500/2500 байт) | plan.md (target → ≤500 байт packed), research.md (RISK-2 обновлён), data-model.md (canonical ref) | ✅ Fixed |
| **H3** spec.md Out of Scope vs research.md R-5 контрадикция про F1 modification | spec.md:264 (перефразировано: F1 mechanism сохраняется, F2 расширяет только predicate) | ✅ Fixed |
| **H4** T031 не митигирует RISK-5 (`quest_item=true` + `actor:remove_item` несовместимы) | tasks.md (T031 explicit drop+release snippet), tm_quest.contract.md:154, shustriy.script.contract.md (complete_handover row) | ✅ Fixed |

Verification: `grep -r '\{\+esc_shustryi_quest_unique_completed \+esc_shustryi_quest_unique_declined\}'` returns no matches; `grep '≤256 байт'` only matches historical context in plan.md (объяснение пересмотра); `grep 'remove_item("quest_item'` returns no matches in tasks/contracts.

---

## Findings

| ID | Category | Severity | Location(s) | Summary | Recommendation |
|----|----------|----------|-------------|---------|----------------|
| M1 | Inconsistency | MEDIUM | data-model.md:166-168, contracts/pstor.contract.md:51-56, contracts/shustriy.script.contract.md:115-117 | `Quest.deadline_at` (data-model) и `Order(unique).deadline` (Order entity) оба persistятся в pstor под разными ключами (`nimble.quest.deadline` и `nimble.orders.unique.deadline`). Один источник правды для одного значения; возможен дрейф если callback обновит один без другого. | Канонизировать: либо `nimble.quest.deadline` (специальный quest-аттрибут), либо `nimble.orders.unique.deadline` (универсальный). Второй — derived/dropped. |
| M2 | Inconsistency | MEDIUM | data-model.md:131, contracts/pstor.contract.md:34-46 | `DropPoint.safe_spot_id` объявлен как атрибут сущности в data-model.md, но в pstor schema его нет → теряется после save/load. Не критично (box_id + drop_label достаточны для UX), но модель и schema разошлись. | Либо добавить `nimble.orders.<cat>.safe_spot_id` в pstor (для DEV_MODE-аналитики), либо помечить как "runtime-only / not persisted" в data-model. |
| M3 | Ambiguity / Underspec | MEDIUM | research.md:78-81, contracts/shustriy.script.contract.md:191-198, tasks.md:92 (T022) | Smart terrain switch механика для миграции — три кандидата API (`set_default_walk_path` / `assign_to_smart` / LTX `active`-cond). T022 description: "конкретный engine API подтверждён quick-scan T009". T009 scope покрывает имя смарт-террейна и waypoints, но НЕ выбор API между тремя candidates. | Расширить T009 scope: добавить пункт (е) "подтвердить engine API для NPC smart-terrain switch — assign_to_smart vs LTX-cond vs set_default_walk_path; выбрать один в research.md R-4 update перед T022 begins". |
| M4 | Engine semantics | MEDIUM | research.md:84-89, contracts/invulnerable.contract.md:70-71, 78 | `active = {+esc_shustryi_freed} esc_village@trader, walker@esc_lager_prisoner` — X-Ray's `active` поле не принимает condlist напрямую (это section name). Switch обычно через `on_info = {+info} %=callback%`. Контракт сам флагает quick-scan ("точная DLTX-нотация — может потребовать iteration"), но синтаксис в § 1.3 представлен как definitive. Риск: implementer возьмёт за чистую монету. | Заменить на standard pattern: `on_info = {+esc_shustryi_freed} %=switch_smart_to_village%` + кастомный effect в `xr_effects.script`/`shustriy_migration.script`. Либо подтвердить, что Anomaly fork парсит condlist в `active`-поле. |
| M5 | Inconsistency | MEDIUM | contracts/invulnerable.contract.md:118-122 (trade_enable=true), spec.md:257 (Out of Scope: расширение торговой системы) | `trade_enable = true` в village logic + `use = self` означает игроку доступны И dialog UI И trade UI. spec.md Out of Scope: "Расширение торговой системы Шустрого за пределы стволов/брони" — не указано, должен ли trade-инвентарь быть пуст / отсутствовать UI / открываться только dialog. | Решить: (a) `trade_enable=false`, оставить только dialog; (b) `trade_enable=true` с пустым trade-профилем (stub). Документировать в invulnerable.contract.md §3 и в quickstart §2 как acceptance check. |
| M6 | Underspec | MEDIUM | contracts/tm_quest.contract.md:62-64, tasks.md:42 (T008), tasks.md:114 (T031) | Регистрация story_id в `system.ltx` (`[story_objects]`) — только декларация. Привязка к runtime-объекту требует engine API (типично `cse_alife_object:set_story_id(id)` после `alife():create`). T031 описывает `присваивая story_id quest_item_shustryi_flash_story` без explicit API call. | Уточнить T031: после `alife():create(item, ...)` → `local se_obj = alife_object(spawned_id); se_obj:set_story_id("quest_item_shustryi_flash_story")` (или эквивалент). То же для dropbox в T034. |
| M7 | Coverage | MEDIUM | quickstart.md §1 (нет сценария для SC-003), spec.md:165 (SC-003) | SC-003: "100% доставок MUST оставаться доступными игроку и через 5 игровых часов после уведомления". quickstart §1 не содержит сценария с явным ≥5 game-hours wait после `ready_for_pickup`. Сценарий A — до подбора, C — save/load. | Добавить Scenario D в quickstart §1: "Заказать → дождаться ready → **НЕ забирать** → подождать 5 game-hours (waste time) → проверить: box ещё на месте, метка не пропала, status=ready_for_pickup". Привязать к sign-off SC-003. |
| L1 | Ambiguity | LOW | tasks.md:128 (T036) | `level.add_call или эквивалентный engine console-hook` — `level.add_call` это per-frame callback registration, не console-command hook. Console-команды в Anomaly обычно через расширения command parser'а или key_press binding. | Уточнить T036: использовать Anomaly-нативный console-extension механизм (если есть) или DEV_MODE key-bind для force-команд. |
| L2 | Engine semantics | LOW | contracts/tm_quest.contract.md:33 | `condlist_2 = {+esc_shustryi_quest_item_delivered} %=set_descr_delivered%` — Anomaly task condlist'ы обычно содержат task-state переходы (`complete`/`fail`/`reversed`), а не произвольные effect'ы. `%=...%` чаще в `on_init` / `on_complete` / `on_state_change`. | Перенести `%=set_descr_delivered%` в `on_state_change` или отдельный hook. Уточнить на real Anomaly tm-конфиге в quick-scan. |
| L3 | Cosmetic | LOW | spec.md:69 (AS-2), contracts/dialogs.contract.md:201 | spec.md AS-2: `"ты свободен" (явный triggering choice)`. dialogs.contract.md phrase 2 text: `"Деревня нормальная. Ты свободен — иди."` Имя сценария ≠ полный текст реплики. | Привести в соответствие или явно указать в спеке "название триггера, а не точный текст реплики". |
| L4 | Ambiguity | LOW | contracts/tm_quest.contract.md:44 (target = $story_id(shustriy_unique_dropbox_story)) | `target = $story_id(<dynamic>)` — dropbox создаётся per-Order и получает story_id в runtime. tm-манифест парсится при загрузке игры. Может ли engine re-resolve dynamic-spawned story_id через target field на каждый task tick — не подтверждено. | Quick-scan: проверить, что Anomaly's task_manager re-resolve'ит `target` continuously, а не один раз при `add_task`. Если нет — использовать explicit `level.map_add_object_spot(box_id, ...)` вместо target-field. |
| L5 | Ambiguity | LOW | tasks.md:111 (T028), research.md:188 (R-7) | `[quest_item_shustryi_flash_v1]:device_flash` — research.md упоминает альтернативу `af_thread`. T028: "DLTX-патч ... (или эквивалент Anomaly)" без явной базы. T009 quick-scan не включает явно verify `device_flash`. | Расширить T009 scope: пункт (ж) "подтвердить существование `device_flash` в Anomaly base; fallback на `af_thread` или другой `quest_item=true` родитель". |
| L6 | Cosmetic | LOW | data-model.md:152 (~~Курьер (courier)~~ excluded), spec.md:152 | Сущность Courier помечена как "исключена из v1.0" но всё ещё присутствует в Entities секции. Шум в модели. | Перенести Courier в отдельный раздел "Deferred entities / F2.5 candidates" в data-model.md, либо удалить полностью. |

**Total findings**: 13 (0 CRITICAL, 0 HIGH, 7 MEDIUM, 6 LOW).

---

## Coverage Summary

| Requirement | Has Task? | Task IDs | Notes |
|-------------|-----------|----------|-------|
| FR-001 (тайник доставки) | ✅ | T011, T014 | spawn_drop_box + action_order |
| FR-002 (ПДА + метка на карте) | ✅ | T011 (add_map_marker), T014 (news_manager) | |
| FR-003 (нет тайм-аута) | ⚠️ implicit | — | дизайн (no state c очисткой по времени); SC-003 не покрыт явным playtest — см. M7 |
| FR-004 (блок дубля + remind) | ✅ | T013, T014, T015 | preconditions + remind_coordinates |
| FR-005 (пешая доступность) | ✅ | T009 (quick-scan координаты), T011 | |
| FR-006 (save/load заказов) | ✅ | T010 (pstor) | |
| FR-010 (миграция через диалог) | ✅ | T007, T022, T023 | smart_terrain API — см. M3 |
| FR-011 (на АТП до триггера) | ✅ | T024 (F1 invariant preserved) | |
| FR-012 (диалог после миграции) | ✅ | T025 (esc_village_shustryi.ltx) | |
| FR-013 (необратимая миграция) | ✅ | T024 (active switch) | active-condlist syntax — см. M4 |
| FR-014 (state в сейве) | ✅ | T010 | |
| FR-015 (нейтрально к новичкам) | ✅ | T025 (combat_ignore_cond) | trade UI ambiguity — см. M5 |
| FR-020 (ветка после миграции) | ✅ | T005 (phrase 50), T032 (can_open_unique_quest) | |
| FR-021 (квест в журнале ПДА) | ✅ | T029 (tm_*), T030 (st_*) | dynamic story_id — см. L4 |
| FR-022 (спавн без F4) | ✅ | T009 (координата Свалки), T028 | quest_item base — см. L5 |
| FR-023 (handover убирает item) | ✅ | T031 (explicit drop+release per RISK-5) | H4 closed |
| FR-024 (тот же тайник-канал) | ✅ | T031 (unique через dropbox) | story_id на dropbox — см. M6 |
| FR-025 (однократный квест) | ✅ | T005 (phrase 80), T032 (is_quest_completed_or_declined) | |
| FR-026 (state квеста в сейве) | ✅ | T010 | deadline redundancy — см. M1 |
| FR-027 (секционное имя + перебаланс) | ✅ | T027 (mod_wpn_unique_nimble.ltx) | |
| FR-030 (только Z_SoC_1.2_Dev) | ✅ | constraint на все пути в tasks.md | |
| FR-031 (DLTX-патчи) | ✅ | T024 (extend F1), T027 (wpn DLTX) | |
| FR-032 (русский язык) | ✅ | T006, T030 | |
| FR-033 (совместимость с F1) | ✅ | T001 (pre-flight), T024 (extend F1 predicate, OR-syntax) | H1, H3 closed |

**Coverage**: 24/24 FR имеют хотя бы один task (100%). 1 FR (FR-003) помечен ⚠️ из-за M7 (нет playtest сценария для SC-003), но сам FR концептуально покрыт design'ом.

---

## Constitution Alignment Issues

**Project Constitution (`clai-helpers`, .specify/memory/constitution.md v1.4.0)**: Принципы I-V, VIII не применимы (F2 — модовая фича в `mods-source/`, не AI-инфра-разработка). plan.md §Constitution Check корректно это документирует. Применимые:

| Принцип | Compliance | Note |
|---------|-----------|------|
| VI (Cross-AI Review Gate) | ⏳ Pending | Текущий /speckit.analyze — первый gate; ≥2 external reviewers ещё требуются перед `/speckit.implement` |
| VII (Artifact Versioning) | ✅ | Все три stage-tag'а present: `clarify/.../v1`, `plan/.../v1`, `tasks/.../v1` (verified via `git tag --list`) |

**Mod Constitution (`docs/roadmap.md §8`)**: все 8 пунктов корректно адресованы в spec.md §Constitution Alignment и plan.md §Constitution Check. После H3 fix внутренних противоречий между spec.md Out of Scope и research.md/contracts больше нет.

**Verdict**: no material constitution violations.

---

## Unmapped Tasks

Все 39 задач имеют story label (`[US1]`/`[US2]`/`[US3]`) либо принадлежат фазе Setup / Foundational / Polish. Unmapped задач нет.

| Phase | Tasks | Justification |
|-------|-------|---------------|
| Setup (T001-T003) | mapped to Phase 1 | Pre-flight + scaffolding |
| Foundational (T004, T010-T012) | mapped to Phase 2 | Blocking prerequisites — служат всем US |
| US-1 (T013-T018) | mapped to FR-001..FR-006 | Покрытие US-1 |
| US-2 (T019-T026) | mapped to FR-010..FR-015 | Покрытие US-2 |
| US-3 (T027-T035) | mapped to FR-020..FR-027 | Покрытие US-3 |
| Polish/Doc (T036-T039) | mapped to cross-cutting (SC-030/SC-031, FR-032) | DEV_MODE + smoke-test + docs |

---

## Agent Routing Validation

| Check | Result |
|-------|--------|
| Every task has `[AGENT]` tag | ✅ 39/39 |
| Agent-tag consistency vs file path | ✅ All `[GAME]` tasks touch xml/ltx/character_desc; `[BE]` touches `*.script`; `[DB]` (T010) touches pstor (Lua persistence module) |
| Dependency Graph section | ✅ exists (tasks.md:137-180) |
| Dependency syntax (only `→`/`+`, no chained arrows) | ✅ verified |
| Every task ID referenced exists in task list | ✅ T001..T039 all defined |
| No circular dependencies | ✅ forward-only через фазы |
| Parallel Lanes table | ✅ exists (tasks.md:238-258, 17 lanes) |
| Agent Summary table | ✅ exists (3 SETUP + 15 BE + 14 GAME + 1 DB + 4 E2E + 2 DOC = 39 ✓) |
| Lane assignments match agent tags | ✅ verified |
| `[SEC]`/`[E2E]` after impl | ✅ T018 after T013-T017; T026 after T019-T025; T035 after T027-T034; T037 after T035 |
| Shared file conflicts (same path × different agents без common SETUP dep) | ✅ none — все touches на `shustriy.script` через `[BE]` sequentially; XML/LTX файлы trouchет 1 задача каждый |

---

## Metrics

- **Total Functional Requirements**: 24 (FR-001..033, гэпы в нумерации преднамеренные)
- **Total Success Criteria**: 13 (SC-001..004, 010..013, 020..023, 030..031)
- **Total Edge Cases**: 8 (EC-1..EC-8)
- **Total Tasks**: 39 (T001-T039)
- **Coverage % (FR → ≥1 task)**: 100% (24/24)
- **Ambiguity count**: 2 (M3 smart-terrain API choice; FR-003 implicit via design)
- **Duplication count**: 0 (нет near-duplicate requirements)
- **CRITICAL count**: 0
- **HIGH count**: 0
- **MEDIUM count**: 7
- **LOW count**: 6
- **Total findings**: 13
- **Constitution violations**: 0 material
- **Quick-scan TODOs** (explicit in artifacts): 7 — smart_terrain name + waypoints + drop_spot координаты (Кордон×2, Свалка×2) + quest_item координата + wpn_groza_nimble существование + device_flash существование + active-condlist syntax confirmation + smart-terrain switch API choice + story_id assignment API. Все в T009 scope (или должны быть после M3/M4/L5 расширений T009).

---

## VERDICT

```yaml
verdict: PASS
override_reason: null
reviewer: analyze
reviewed_at: 2026-05-18T16:33:33Z
commit: 30cbab3b9cb73b2edd62d4aa959c20e047135dec
critical_count: 0
high_count: 0
medium_count: 7
low_count: 6
```

**Reasoning**: 0 CRITICAL и 0 HIGH findings → verdict PASS per analyze severity heuristic ("PASS: Zero CRITICAL findings AND zero HIGH findings").

Все 4 предыдущих HIGH findings (H1-H4) closed. Оставшиеся 7 MEDIUM и 6 LOW — не блокеры для `/speckit.implement`:

- 4 из 7 MEDIUM (M3, M4, M6, плюс L5) — это quick-scan TODOs, которые естественно разрешатся в implement-фазе через расширенный scope T009.
- 2 MEDIUM (M1, M2) — внутренние data-model / pstor schema несогласованности, не влияют на runtime поведение, чистка через рефакторинг.
- 1 MEDIUM (M5) — trade_enable UX ambiguity, требует одного бинарного решения, можно адресовать в US-2 imp.
- 1 MEDIUM (M7) — pure coverage gap в quickstart, дополняется в `[E2E]` фазах.
- LOW (L1-L4, L6) — cosmetic / implementation details для polish-фазы.

---

## Next Actions

1. **Готово к `/speckit.review`**. Запустить от ≥2 distinct external AI tools (Codex Desktop, Antigravity, Gemini CLI, или Copilot) — каждый напишет свой verdict в `specs/002-nimble-trader-2/reviews/<provider>.md`.
2. **Перед review — commit фиксы** (uncommitted edits в working tree): `H1-H4 fixes per analyze 2026-05-18T15:58:29Z`. Без commit'а внешние ревьюеры будут читать pre-fix состояние.
3. **После ≥2 PASS** external verdicts → `/speckit.implement` permitted per Constitution Principle VI.
4. **MEDIUM/LOW remediation** — опционально, на полировке. Рекомендованный батч перед implement: M3 + M4 + M6 (расширить T009 scope явно), M7 (добавить Scenario D в quickstart §1). M1/M2/M5 — нормально решить в implement-фазе как clarification edits.

### Top-3 findings (для контекста ревьюеров)

1. **M4** — `active = {+info} A, B` X-Ray syntax под вопросом. Acknowledged как quick-scan, но contract сейчас представляет как definitive. Высокий риск, что без iteration сломает миграцию.
2. **M3** — Smart terrain switch API не выбран из трёх кандидатов; T009 scope не покрывает явно. Расширить T009 или принять decision в research.md R-4 update.
3. **M1** — Quest.deadline vs Order(unique).deadline двойное хранение в pstor. Канонизировать один источник.

---

## Optional remediation plan

Хотите ли вы, чтобы я предложил concrete edits для top-N MEDIUM findings (M1, M3, M4, M6, M7)? Если да — укажите N (e.g. "M3+M4" или "все семь"). Без подтверждения **не** буду применять — verdict PASS не требует обязательного следующего шага по MEDIUM.
