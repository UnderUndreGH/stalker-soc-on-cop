# SpecKit Review: 002-nimble-trader-2

**Reviewer**: claude
**Reviewed at**: 2026-05-18T17:06:05Z
**Commit**: db3ebc263a92473ef92041bdac43d9bfc147430f
**Artifacts reviewed**: spec.md, plan.md, tasks.md, data-model.md, research.md, quickstart.md, contracts/{shustriy.script,dialogs,invulnerable,tm_quest,pstor}.contract.md

## Summary

Солидная спецификация — детальная, с проработанными контрактами и state-машинами. Три архитектурных риска не закрыты: (1) нет логики восстановления volatile-таймеров после save/load — если X-Ray не персистит CreateTimeEvent, половина US-1 мертва; (2) механизм детекции вскрытия inventory_box не подтверждён для generic-спавна; (3) `time()` vs `game.get_game_time()` в deadline-арифметике может сломать pstor-восстановление. Мелкие щели: коллизия drop-точек, box-open ≠ item-looted, отсутствие кросс-US тест-сценария (EC-2).

## Findings

| ID | Severity | Area | Finding | Recommendation |
|---|---|---|---|---|
| F1 | HIGH | Logic gap — timer restoration | **CreateTimeEvent не персистится в save-файл** (standard X-Ray behavior). После save/load активный `pending`-заказ теряет таймер — delivery никогда не станет `ready_for_pickup`. PSTOR хранит `deadline_at`, но НИКАКОЙ task не восстанавливает `CreateTimeEvent` из pstor при загрузке. `on_game_start()` описан как "no-op если pstor восстановлен" — это прямо противоречит FR-006. Если engine действительно не персистит time events — ломает FR-001, FR-002, FR-006 одновременно. Затронуты: `shustriy.script.contract.md:58` (on_game_start), `tasks.md:73` (T016), `tasks.md:54` (T010). | Добавить явную задачу (между T012 и T013): "Implement `restore_pending_timers()` в `on_game_start()` — для каждого `pstor.get_active_orders()` со `status == pending` вычислить `remaining = deadline - game.get_game_time()`; если remaining > 0 → CreateTimeEvent с остатком; если remaining ≤ 0 → немедленно mark_order_ready. Если CreateTimeEvent ПЕРСИСТИТСЯ engine (проверить quick-scan) — задача не нужна, но это нужно явно задокументировать." |
| F2 | HIGH | Engine API uncertainty | **Детекция вскрытия `inventory_box`** (T017, `shustriy_dropbox.contract.md:141`) — callback `on_box_use` через `xr_motivator.on_use_callback` или `bind_inventory_box` заявлен без подтверждения. Generic `inventory_box` спавнится через `alife():create("inventory_box", ...)` — такой объект использует стандартный binder `bind_inventory_box`, который в Anomaly **может не иметь** `on_use` callback, доступного скриптам. Если callback недоступен — невозможно детектировать момент подбора заказа → US-1 не работает. | Расширить T009 quick-scan: добавить пункт "подтвердить, что `inventory_box` спавненный через `alife():create` вызывает `on_use` / `on_actor_use` callback в Anomaly. Если нет — протестировать альтернативы: (a) `bind_inventory_box` extension с кастомным binder, (b) actor inventory change callback (detect item added), (c) periodic poll (НЕ per-frame — через CreateTimeEvent 5-секундный интервал). Выбранный подход зафиксировать в research.md перед T017." |
| F3 | HIGH | Engine semantics — time API | `shustriy.script.contract.md:215` использует `time()` в example flow для deadline arithmetic. В X-Ray Lua `time()` = OS time (real-world seconds), `game.get_game_time()` = game time. `CreateTimeEvent` работает в game-time. Если pstor хранит `deadline = time() + 3600` (OS), но восстановление сравнивает с game time → значение бессмысленно → FR-006 ломается. Gemini F4 тоже это отметил — подтверждаю и усиливаю: это не просто code quality, это потенциальный data corruption в save-файле. | (a) Явно указать во ВСЕХ контрактах и tasks: использовать ТОЛЬКО `game.get_game_time()` для deadline arithmetic и pstor. (b) Добавить guard в pstor.contract.md §2: "Все number-поля хранят game-time seconds от `game.get_game_time()`. `time()` (OS time) запрещён." (c) T014 description обновить: `game.get_game_time()` вместо `time()`. |
| F4 | MEDIUM | Box cleanup — production gap | `cleanup_empty_boxes()` в `shustriy_dropbox.contract.md:142` помечен как "DEV_MODE / once-per-session". В релизной сборке пустые `inventory_box` накапливаются на уровне. Gemini F1 поставил HIGH — считаю MEDIUM (не ломает функционал, но засоряет save). | Сделать cleanup production-логикой: при `on_game_start()` → проход по всем box с `category` tag → если empty → `alife():release`. Либо при `on_box_use` сразу `alife():release` после подтверждения empty. |
| F5 | MEDIUM | Physics — drop spot collision | `pick_drop_spot()` (T011, R-8) выбирает случайную точку без исключения занятых. Параллельные заказы могут попасть на один XYZ → Z-fighting / physics explosion (Gemini F2 — подтверждаю). | `pick_drop_spot` должен принимать optional `exclude_ids` list и фильтровать точки, где уже есть активный `inventory_box`. Реализация: перед выбором проверить `pstor.get_active_orders()` на совпадение `drop_spot.id`. |
| F6 | MEDIUM | Logic — box open ≠ item looted | `on_box_use` (T017, T034) срабатывает при открытии inventory_box, НЕ при изъятии конкретного item. Игрок может открыть коробку, не забрать товар → order очищен, маркер снят, item бесхозный. Gemini F3 — подтверждаю. Два варианта: (a) принять как v1.0 limitation; (b) переключить на item-take detection. | Для v1.0: явно задокументировать в `shustriy_dropbox.contract.md` INV-D3: "on_box_use считается моментом получения заказа. Если игрок открыл box но не забрал item — order всё равно завершается, item остаётся в box для manual pickup. Это known limitation v1.0." Это честнее и предотвращает баг-репорты. |
| F7 | MEDIUM | Coverage gap — EC-2 untested | EC-2: "Игрок заказал до миграции, забирает после". Ни один quickstart-сценарий не покрывает заказ на АТП → миграцию → pickup в новом location. Drop_point привязан к `level.name()` на момент заказа — если Шустрый переехал, а игрок на другой локации, маркер может не отображаться (RISK-3). Это кросс-US edge case без тест-покрытия. | Добавить Scenario E в quickstart §1 или §4: "Заказать ствол на АТП → выполнить freedom-диалог → миграция → дождаться ready_for_pickup → подтвердить: маркер на карте, тайник доступен, диалог 'напомни координаты' работает из нового location Шустрого". |
| F8 | MEDIUM | Edge case — quest_item sale | `quest_item = true` блокирует drop, но в Anomaly торговля с NPC может позволить продажу quest_item. Если игрок продаёт флешку торговцу → квест невыполним → stuck в `accepted` state навсегда. | Quick-scan: проверить, блокирует ли `quest_item = true` продажу через trade UI в Anomaly. Если нет — добавить `cant_sell = true` или использовать `af_*` базовый класс (artefacts не продаются стандартно). Зафиксировать в R-7 research.md. |
| F9 | LOW | Dialog — premature freedom topic exposure | `dialogs_escape_nimble_freedom.xml` phrase 0-1 не имеют precondition. Игрок видит "Эй, ты живой?" всегда, даже до зачистки АТП. Шустрый отвечает "Живый, сталкер... Эти твари совсем меня загнобили" — но phrase 2 "Ты свободен" скрыта. NPC рассказывает про побег, но опция побега невидима — лор-разрыв. | Добавить precondition на phrase 0: `shustriy.can_see_freedom_dialog` (проверяет `has_info("esc_kill_bandits_quest_kill")`), либо убрать narrative о побеге из phrase 1, оставив нейтральное "Живой, сталкер. Спасибо что зашёл." |
| F10 | LOW | PDA notification — missing level name | `news_manager.send_tip` в T014/T016 включает `drop_label` ("у деревни Новичков") но не имя локации. Если игрок на Свалке, а drop на Кордоне — непонятно, куда идти. RISK-3 частично покрывает (map spot level-local), но текстовое уведомление не помогает. | В T014/T016: если `level.name() ≠ drop_level`, добавить имя локации в tip: "Шустрый: заказ готов. Забери на Кордоне, у деревни Новичков." Использовать `shustriy_config.category_labels` + `level_name_to_ru()` хелпер. |

## Alternative approaches considered

1. **Static world stashes instead of dynamic inventory_box** (Gemini предложил). Идея: использовать существующие `inv_box*` точки в мире, помещать item в ближайший пустой. Плюсы: нет physics collision, нет cleanup, нет on_use detection проблемы (static boxes уже имеют binders). Минусы: нужно искать empty stash (race condition с другими stash-системами), координаты фиксированы, сложнее управлять. Worth considering как fallback если F2 (on_use detection) не подтвердится.

2. **Direct item-spawn without container**: spawn item на ground через `alife():create` без box. Аномалия может cleanup'ить loose items через A-Life, но `story_id` привязка может предотвратить. Быстрее, проще, но ломает "тайник" narrative. Отклонено в R-1 — остаётся валидной причиной.

3. **Quest state as info_portion flags** вместо pstor: каждое состояние = один info_portion. Плюс: engine-native persistence. Минус: не масштабируется для Order attributes (box_id, item_section, deadline). Но для Quest state machine (5 states) — вполне достаточно и надёжнее pstor. Рассмотреть для Quest, оставив pstor только для Orders.

## VERDICT

```yaml
verdict: HIGH
reviewer: claude
reviewed_at: 2026-05-18T17:06:05Z
commit: db3ebc263a92473ef92041bdac43d9bfc147430f
critical_count: 0
high_count: 3
medium_count: 5
low_count: 2
```

**Reasoning**: 3 HIGH findings → verdict HIGH per review heuristic ("Multiple HIGH findings — implement should not proceed without rework"). F1 (timer restoration) — potentially CRITICAL if CreateTimeEvent is session-only, which is the standard X-Ray behavior. F2 (on_box_use detection) blocks the entire delivery feedback loop. F3 (time API) corrupts save data on every deadline calculation. Все три — addressable до implement через quick-scan extension (F2) и explicit code guidance (F1, F3), но требуют явных решений перед тем как T013+ начнётся.

**Disagreements with existing reviews**:
- **Gemini F1 severity**: Оцениваю как MEDIUM (не HIGH). Накопление пустых boxes — UX/polish issue, не функциональный блокер. Не ломает core flow.
- **Gemini verdict HIGH**: Согласен с вердиктом, но мои HIGH findings (F1-F3) — другие, более фундаментальные архитектурные риски. Gemini's findings F1/F2 — это implementation quality, мои — design gaps.
- **Analyze**: PASS вердикт корректен для consistency check, но analyze не проверял engine-level semantics (timer persistence, callback availability) — это domain внешнего ревьюера.
