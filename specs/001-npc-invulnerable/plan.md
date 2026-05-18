# Implementation Plan: NPC Invulnerable Logic (F1)

**Feature**: F1 NPC invulnerable
**Branch**: `feature/npc-invulnerable`
**Created**: 2026-05-17
**Status**: Ready for `/speckit.tasks`

> "Обкашляю вопросик." — план уровня технической постановки задач.

---

## 1. Spec Amendment (после quick-scan D-4)

Quick-scan базы Anthology выявил необходимость **сужения** F1-ростера. См. [`research.md`](research.md) §1 для деталей.

| Было в spec.md (§6) | Реальность Anthology | F1 действие |
|---------------------|----------------------|-------------|
| 7 NPC: Лис, Проводник, Бес, Крот, Шустрый, Толик, Фанат | 4 защищаемых + 1 уже защищён + 2 не существуют | Ростер сжат до **4 NPC** |

**Финальный F1 ростер (после amendment)**:
- esc_fox (Лис, Кордон)
- esc_fanat (Фанат, Кордон)
- esc_shustryi (Шустрый, АТП Кордон)
- esc_tutorial_wounded (Толик, стартовый домик)

**Defer из F1**:
- agr_krot — уже защищён в Anthology без условий, F1 не нужен
- esc_provodnik — не существует в Anthology. Создание NPC = scope F4 (Перенос квестов ТЧ) или новая фича F6 (Проводники)
- gar_bes — не существует в Anthology. Аналогично F4/F6

Spec.md §6 будет обновлён сразу после plan-фазы (см. §10 Sign-off).

---

## 2. Technical Context

### 2.1 Target Engine

- **Movement**: X-Ray 1.6 (Monolith Engine x64) через Anomaly 1.5.3
- **Modding interface**: MO2 overlay приоритет `Z_*` (наш мод грузится **последним**)
- **DLTX support**: ✅ установлен в Anthology (`[ANT]_STALKER-DLTX_AOEngine—engine_game`)
- **Source code base**: Anthology 2.0 со встроенным портом сюжета ТЧ (`_soc_` префикс файлов)

### 2.2 Modification Approach (выбор decision-tree)

Для каждой группы NPC выбран подход:

| NPC | Подход | Обоснование |
|-----|--------|-------------|
| Лис, Фанат (PATCH) | **DLTX section modifier** (`![section]` syntax) | Минимальный override, изоляция от обновлений Anthology |
| Шустрый, Толик (ADD) | **DLTX section modifier** | То же — добавляем строку invulnerable в существующую секцию |

**Альтернатива**: полный override .ltx-файла. Отвергнута — придётся синхронизировать с обновлениями Anthology.

См. [`research.md`](research.md) §2 для глубокого сравнения DLTX vs полный override.

### 2.3 Info Portion Naming

| NPC | Info portion для release защиты | Источник |
|-----|----------------------------------|----------|
| esc_fox | `escape_stalker_done` | Уже определён в Anthology, выдаётся `tm_soc_escape.ltx` после завершения квеста с Лисом |
| esc_fanat | `escape_lager_leader_done` | **СОЗДАТЬ в F1** (Anthology не выдаёт явный portion для Фаната — нужен новый) |
| esc_shustryi | `esc_kill_bandits_quest_kill` + `tutorial_wounded_give_info` | Уже определён, выдаётся при освобождении АТП |
| esc_tutorial_wounded | `tutorial_wounded_help` | Уже определён в `esc_corps_wounded.ltx` |

⚠ Для Фаната придётся завести **новый** info_portion в `gamedata/configs/info_portions/info_escape_soc12.xml` или подобном.

### 2.4 Файлы которые трогаем

```
mods-source/Z_SoC_1.2_Dev/gamedata/
├── configs/
│   ├── scripts/
│   │   └── escape/
│   │       ├── mod_esc_stalker_fox.ltx        ← NEW: DLTX patch для Лиса
│   │       ├── mod_esc_fanat.ltx              ← NEW: DLTX patch для Фаната (post-DV variant)
│   │       ├── mod_esc_2_12_stalker_fanat.ltx  ← NEW: DLTX patch для Фаната (simulation variant)
│   │       ├── mod_esc_lager_shustryi.ltx     ← NEW: DLTX patch для Шустрого
│   │       └── mod_esc_corps_wounded.ltx      ← NEW: DLTX patch для Толика
│   └── info_portions/
│       └── info_escape_soc12.xml              ← NEW: новый info portion для Фаната
```

**5 NEW файлов** (включая 2 варианта Фаната), 1 модификация (`system.ltx`).

### 2.5 Constitution Check

См. [`docs/roadmap.md`](../../docs/roadmap.md) §7 Принципы разработки:

| Принцип | F1 соблюдает? | Комментарий |
|---------|---------------|-------------|
| 1. Только в Z_SoC_1.2_Dev | ✅ | Все 4 новых файла — в `mods-source/Z_SoC_1.2_Dev/` |
| 2. Бэкапы вне gamedata | ✅ | F1 не создаёт бэкапов |
| 3. DEV_MODE флаг | N/A | F1 не использует scripts (только .ltx) |
| 4. Спавн через лор | N/A | F1 не спавнит предметов |
| 5. Один speckit = одна фича | ✅ | F1 = только защита, не диалоги/квесты |
| 6. Тестирование = новая игра | ✅ | Acceptance в `quickstart.md` |
| 7. Логи >>> предположения | ✅ | Quick-scan уже выполнен, не догадки |

Также CLAUDE.md Standing Orders:
- #6 (никаких destructive команд) ✅
- #8 (не лезть в `package.json#version`) ✅ N/A
- #9 (не редактировать сгенерированные файлы) ✅ N/A

**Verdict**: 7/7 принципов соблюдены. Gate PASS.

---

## 3. Phase 0: Outline & Research

Phase 0 артефакт: [`research.md`](research.md)

Содержит:
- §1 Quick-scan результаты (D-4): baseline-защита 7 NPC
- §2 DLTX vs полный override (technical decision)
- §3 invulnerable vs immunities (механика урона)
- §4 Офлайн-защита (a-life resolution через sim_squad)
- §5 Save/load consistency
- §6 is_warfare флаг и почему мы его игнорируем

**Status**: ✅ Phase 0 complete.

---

## 4. Phase 1: Design & Contracts

Phase 1 артефакты:
- [`data-model.md`](data-model.md) — 4 NPC entities с полями (id, ltx_file, sections, info_portion)
- [`contracts/`](contracts/) — 4 файла-контракта, по одному на NPC
- [`quickstart.md`](quickstart.md) — verification flow (как проверить F1 после implementation)

**Status**: ✅ Phase 1 complete.

---

## 5. Phase 2 (next): Tasks generation

Следующий шаг — `/speckit.tasks` для генерации `tasks.md`. Этот документ опишет последовательность задач с явными зависимостями и параллельными "lane"-ами.

Ожидаемая структура `tasks.md` для F1:
- T-001 [DOMAIN]: Создать `info_escape_soc12.xml` с новым `escape_lager_leader_done` portion
- T-002 [DOMAIN]: Создать `mod_esc_stalker_fox.ltx` (DLTX patch для Лиса)
- T-003 [DOMAIN]: Создать `mod_esc_fanat.ltx` + `mod_esc_2_12_stalker_fanat.ltx` (DLTX patches для обоих вариантов Фаната)
- T-004 [DOMAIN]: Создать `mod_esc_lager_shustryi.ltx` (DLTX patch для Шустрого)
- T-005 [DOMAIN]: Создать `mod_esc_corps_wounded.ltx` (DLTX patch для Толика)
- T-006 [DOMAIN]: Зарегистрировать новый info_portions файл в `system.ltx [info_portions]`
- T-007 [TEST]: Запустить ванильную новую игру, проверить SC-001..SC-007 из spec
- T-008 [DOCS]: Обновить spec.md (amendment) и roadmap.md (F1 closed)

T-002..T-005 могут идти **параллельно** (4 разных файла, никаких пересечений). T-001 и T-006 — последовательно перед ними. T-007 — после всех T-001..T-006. T-008 — после T-007.

---

## 6. Risk Matrix

| Риск | Вероятность | Удар | Митигация |
|------|-------------|------|-----------|
| DLTX `!` синтаксис не работает для conditional invulnerable | 🟡 Средняя | 🟡 Fallback на полный override | Verify DLTX поведения в quickstart перед закрытием F1 |
| Anthology выкатит обновление с правкой `esc_stalker_fox.ltx` → DLTX патч сбойнёт | 🟡 Средняя | 🟢 Только нужно re-test | Pin DLTX-patch на конкретные имена секций. Версия Anthology зафиксирована в repo |
| Лис всё равно умирает от спавна собак в `esc_dogs_fox_attack.ltx` | 🟡 Средняя | 🔴 F1 не работает | Test SC-001 в quickstart явно с этим спавном; если не работает — добавить scripted protection |
| Игрок никогда не получает info_portion для release защиты | 🟢 Низкая | 🟡 NPC immortal вечно | Acceptable trade-off (Q2 решение = безусловная защита) |
| Шустрый-плен info_portions конфликтуют с F2 будущей логикой | 🟡 Средняя | 🟡 F2 переписывает поверх | F1 использует уже существующие portions из Anthology, F2 наследует |

---

## 7. Estimated Effort

| Этап | Время |
|------|-------|
| Phase 0 (research, scan) | ✅ Выполнено сейчас (~30 мин) |
| Phase 1 (design) | ✅ Выполнено сейчас (~30 мин) |
| Phase 2 (`/speckit.tasks`) | ~10 мин |
| Phase 3 (`/speckit.implement` — 4 DLTX файла + 1 info_portion file) | ~1-2 часа |
| Phase 4 (testing новой игры, проверка SC-001..007) | ~2-3 часа |
| **Итого F1** | **~4-6 часов** |

Это **в 2 раза меньше** чем roadmap-оценка (1-2 дня) благодаря сокращению ростера 7→4.

---

## 8. Dependencies

| ID | Зависимость | Статус |
|----|-------------|--------|
| D-1 | Anomaly 1.5.3 + Anthology 2.0 база | ✅ Установлена |
| D-2 | F0 (cleanup) мёрджен в main до implementation F1 | ⚠ F0 на ветке `feature/cleanup-z-soc-dev`, **НЕ мёрджен**. Действие: merge F0 → main перед стартом T-001 |
| D-3 | Info_portion инфра в Anthology — известна | ✅ Подтверждено в research.md §1 |
| D-4 | Quick-scan 7 NPC | ✅ Выполнен в research.md |

**BLOCKER pre-implementation**: D-2 — нужен merge F0 в main.

---

## 9. Out of Scope (повторно для plan)

- Создание Проводника (NPC + диалоги + квест) — F4/F6
- Создание Беса — F4/F6
- Удаление `esc_dogs_fox_attack.ltx` спавнера — это часть сценария Anthology, не баг (но F1 защищает от его эффекта)
- Защита NPC других локаций (Бар, Янтарь, Тёмная Долина) — F1 покрывает только Кордон+Агропром (а Агропром уже защищён без нас)
- Изменение `xr_conditions.is_warfare()` функции — мы её обходим через переопределение invulnerable условий, а не патчим функцию
- HUD-индикация "этот NPC защищён" — не нужно для геймплея

---

## 10. Acceptance Sign-off

Plan закрыт когда:
- [x] Quick-scan (D-4) выполнен с задокументированными результатами в research.md
- [x] Technical Context описан (engine, files, info_portions, approach)
- [x] Constitution Check пройден (7/7 принципов)
- [x] data-model.md, contracts/, quickstart.md созданы
- [x] Risk Matrix задокументирован
- [x] Effort estimation дан
- [ ] **TODO**: Spec.md amendment (обновить §6 Key Entities на 4 NPC, добавить §14 Amendments)
- [ ] **TODO**: Roadmap.md amendment (F1 effort 1-2 дня → 4-6 часов; Проводник+Бес отложены)

**Status**: Plan готов к `/speckit.tasks` после spec/roadmap amendments.

---

## 11. References

- Spec: [`specs/001-npc-invulnerable/spec.md`](spec.md)
- Research: [`specs/001-npc-invulnerable/research.md`](research.md)
- Data Model: [`specs/001-npc-invulnerable/data-model.md`](data-model.md)
- Contracts: [`specs/001-npc-invulnerable/contracts/`](contracts/)
- Quickstart: [`specs/001-npc-invulnerable/quickstart.md`](quickstart.md)
- Project Roadmap: [`docs/roadmap.md`](../../docs/roadmap.md)
- Anthology xr_conditions: `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/scripts/xr_conditions.script:49`
