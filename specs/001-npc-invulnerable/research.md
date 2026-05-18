# Research: NPC Invulnerable Logic (F1) — Phase 0

**Feature**: F1
**Date**: 2026-05-17
**Researcher**: Валера (Claude)

> "Сперва прочитай чертёж дома — потом долби стены." — Phase 0 = read before write.

---

## 1. Quick-scan D-4: Baseline защита 7 NPC в Anthology

**Method**: прямое чтение файлов `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/configs/scripts/{escape,garbage,darkvalley,agroprom}/` + grep по именам NPC.

### 1.1 Лис (esc_fox)

**File**: `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/configs/scripts/escape/esc_stalker_fox.ltx`

**Baseline protection**: ✅ ЕСТЬ, но с критическим багом:
```ini
invulnerable = {=is_warfare} false, {!actor_true_enemy} true, false
```

**Семантика**:
1. ЕСЛИ режим Warfare включён → `false` (NPC уязвим)
2. ИНАЧЕ если игрок НЕ враг → `true` (NPC бессмертен)
3. ИНАЧЕ → `false` (уязвим если игрок враг)

**Применено ко всем секциям**: `[walker@esc_stalker_fox]`, `[remark@esc_stalker_fox]`, `[camper@esc_stalker_fox]`, `[remark@end_esc_stalker_fox]`, `[kamp@esc_stalker_fox]`.

**Critical issue**: в Warfare-режиме (важно для F5 фичи) — Лис уязвим. Наш Q2-decision (безусловная защита) → надо переопределить.

**Кванты-инфо-портионы** (видны в `[walker@esc_stalker_fox]`):
- `+escape_fox_heal` → переход в `remark@esc_stalker_fox` (после лечения)
- `+escape_stalker_done` → переход в `camper@esc_stalker_fox` (после квеста)
- `+escape_stalker_dog_die` → переход в `remark@end_esc_stalker_fox` (после смерти собак)

**Бонус-открытие**: `[wounded@esc_stalker_fox]` секция указывает что Лис может быть в раненом состоянии (101 HP threshold). Это часть запланированного сценария.

### 1.2 Фанат (esc_fanat) — **ДВА файла в Anthology**

Anthology содержит **ДВА** Фаната с разными squad-ами:

**File 1**: `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/configs/scripts/escape/esc_fanat.ltx`
- Squad: `esc_fanat_squad`
- Когда активен: спавнится по `esc_return_from_dv.ltx` — **после возвращения из Тёмной Долины**
- Baseline protection: ✅ ЕСТЬ — `{=is_warfare} false, {!actor_true_enemy} true, false` (баг)
- Секции: `[walker@esc_fanat]`, `[walker@surge]`, `[sleeper@sleeper_1]`

**File 2**: `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/configs/scripts/escape/esc_2_12_stalker_fanat.ltx`
- Squad: `esc_2_12_stalker_fanat_squad`
- Когда активен: слушается в `simulation_escape.ltx:9`, `offline_combat_simulator.ltx:479`, task companion в `tm_escape_dynamic.ltx` — **активен со старта игры**
- Baseline protection: ✅ ЕСТЬ — тот же `{=is_warfare} false, {!actor_true_enemy} true, false` (баг)
- Секции: `[walker@esc_2_12_stalker_fanat]`, `[walker@surge]`, `[sleeper@sleeper_1]`

**Quick-scan amendment (2026-05-18)**: первоначальный quick-scan упустил File 2 — grep по `*fanat*` не проводился. Обнаружено при code review. **Без патча File 2 Фанат уязвим в Warfare в начале игры.**

### 1.3 Шустрый (esc_shustryi)

**File**: `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/configs/scripts/escape/esc_lager_shustryi.ltx`

**Baseline protection**: ❌ ОТСУТСТВУЕТ.

**Состояние**: пленник (`def_state_campering = prisoner`, `combat_ignore_cond = true`)
**Info portions для прогресса**:
- `+esc_kill_bandits_quest_kill` — переход в `remark@esc_lager_help`
- `+tutorial_wounded_give_info` — переход в `sleeper4@esc_lager`

**Risk**: бандиты на АТП могут убить пленника в офлайне. F1 обязателен.

### 1.4 Толик (esc_tutorial_wounded)

**File**: `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/configs/scripts/escape/esc_corps_wounded.ltx`

**Baseline protection**: ❌ ОТСУТСТВУЕТ.

**Состояние**: тяжело раненый (`wounded@esc_corps_wounded_heavy`)
**Info portions для прогресса**:
- `+tutorial_wounded_help` → переход в `remark@thanks_esc_corps_wounded`
- `+tolik_thanks` — после диалога

### 1.5 Крот (agr_krot)

**File**: `A.N.T.H.O.L.O.G.Y_2.0/mods/[ANT] A.N.T.H.O.L.O.G.Y 2.0/gamedata/configs/scripts/agroprom/agr_krot.ltx`

**Baseline protection**: ✅✅ ИДЕАЛЬНО — `invulnerable = true` БЕЗ условий, применён в шаблонной секции `[walker]` (наследуется всеми состояниями через `:walker` оператор).

**Локация: Агропром**, не Тёмная Долина (как я ошибочно записал в spec). Anthology следует канону ТЧ.

**Conclusion**: Крот не требует работы в F1.

### 1.6 Проводник (provodnik / guide)

**Searched**: `provodnik|guide_soc|nikolay|nikolai` (case-insensitive) по всему `configs/` Anthology.

**Found**: только в `character_desc_soc_escape.xml` (профиль NPC) и `squad_descr_soc_escape.ltx` (squad description). **НЕТ файла логики**.

**Conclusion**: Проводник в Anthology **не реализован** как полноценный NPC. Только профиль и squad. F1 не может его защищать — нечего защищать. Defer в F4/F6.

### 1.7 Бес (bes)

**Searched**: `\bbes\b|gar_bes|garbage_bes` в `configs/` Anthology.

**Found**: только звуковые файлы и NPC в `church/` (другие персонажи).

**Conclusion**: Бес как квестодатель на Свалке **не существует** в Anthology. Defer в F4/F6.

---

## 2. Decision: DLTX patch vs полный override

**Context**: для каждого из 4 защищаемых NPC можем:
- (A) Скопировать весь .ltx-файл Anthology в наш `Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/esc_stalker_fox.ltx` → MO2 наш переопределит → мы правим invulnerable
- (B) Создать DLTX-patch файл `mod_esc_stalker_fox.ltx` который **дополняет/изменяет** только нужные секции

### 2.1 Сравнение

| Критерий | (A) Полный override | (B) DLTX patch |
|----------|---------------------|----------------|
| Сложность написания | 🟢 Простой copy+modify | 🟡 Требует знания DLTX-синтаксиса |
| Совместимость с обновлениями Anthology | 🔴 Ломается при изменении файла | 🟢 Изолирован, патчит только конкретные строки |
| Изоляция изменений | 🔴 Кладёт весь файл, трудно ревьюить diff | 🟢 Сам файл — это diff |
| Поддержка sequential mods | 🟡 Может конфликтовать с другими override-моды | 🟢 DLTX patches stack |
| Размер файла | 🔴 Полный размер (десятки строк) | 🟢 Минимальный (4-10 строк) |
| Документация в STALKER-сообществе | 🟢 Богатая, любой моддер знает | 🟡 Anomaly-специфика, требует AOEngine |

### 2.2 Decision: **(B) DLTX patch**

**Rationale**: совместимость с обновлениями Anthology — критична. У нас нет контроля над обновлениями Anthology, и каждый раз полностью копировать файл = регрессионная мина.

**Alternatives considered**:
- (A) — отвергнут (см. выше)
- Гибрид: DLTX для патчей мелких изменений, полный override для крупной переработки — не нужен для F1, у нас только мелкие изменения

### 2.3 DLTX синтаксис для нашего случая

DLTX (Dynamic LTX от Anomaly AOEngine) поддерживает:
- `!` префикс перед секцией → модифицировать существующую секцию
- `add` / `del` для добавления/удаления строк
- Файлы с префиксом `mod_*` автоматически подхватываются если базовый файл существует

**Пример для Лис** (`mod_esc_stalker_fox.ltx`):
```ini
![walker@esc_stalker_fox]
invulnerable = {+escape_stalker_done} false, true

![remark@esc_stalker_fox]
invulnerable = {+escape_stalker_done} false, true

![camper@esc_stalker_fox]
invulnerable = {+escape_stalker_done} false, true

![remark@end_esc_stalker_fox]
invulnerable = {+escape_stalker_done} false, true

![kamp@esc_stalker_fox]
invulnerable = {+escape_stalker_done} false, true
```

Семантика: до получения `+escape_stalker_done` (когда квест Лиса завершён) — invulnerable = true. После — false.

---

## 3. invulnerable vs immunities

**Question**: блокирует ли `invulnerable = true` ВСЕ виды урона?

**X-Ray engine behavior** (по wiki и опыту сообщества):
- `invulnerable = true` блокирует damage от: пули, ножа, гранаты, мутантов, аномалий (включая psy, radiation, fire, electro, chemical).
- `immunities` секция (отдельная) задаёт **процентные** иммунитеты к damage types (например, `radiation_immunity = 0.5`). НЕ нужна для нашего случая — мы хотим полную защиту.

**Conclusion**: `invulnerable = true` достаточен. Дополнительная `immunities` секция не нужна.

**Source**: STALKER Mod Wiki — Logic, Anomaly engine docs.

---

## 4. Офлайн-защита (a-life resolution)

**Question**: работает ли `invulnerable` когда NPC находится в офлайне (за пределами радиуса актора)?

**Answer**: **частично**.

**Online behavior**:
- NPC активен, исполняет полную логику, `invulnerable` flag активен → урон блокируется.

**Offline behavior**:
- NPC в офлайне переходит под управление a-life simulation.
- `invulnerable` flag в `[logic]` секции **читается a-life**, но...
- ...sim_squad combat resolution может убить NPC через `sim_squad:set_squad_relation` → simulated combat → death. Это движковая логика.

**Mitigation**:
1. Использовать `combat_ignore_cond = true` в логике — не помогает в офлайне.
2. Установить высокий `online_off_distance` в squad_descr — NPC всегда онлайн в большом радиусе. Дорого по производительности.
3. **Скриптовый перехват**: подписаться на `on_squad_death` callback в Lua, перехватить смерть, респавнить NPC.

**Anthology подход**: Anthology использует `combat_ignore_cond = {=is_warfare} false, {=actor_true_enemy =check_enemy_name(actor)} false, false` — это **не защита от смерти**, а только инструкция NPC не вступать в бой. NPC всё ещё может быть убит другими.

**Decision для F1**: пока используем только `invulnerable = true` через DLTX patch. Если quickstart-тест покажет что Лис всё ещё дохнет в офлайне — добавим скриптовый перехват через `valera_protector_squad.script` (новый файл, не путать с `valera_protector.script` который HUD).

**Defer to F1 Phase 4 (testing)**: проверить в quickstart.md что invulnerable работает в офлайне. Если нет — добавить скрипт.

---

## 5. Save/load consistency

**Question**: персистентен ли `invulnerable` flag через save/load?

**Answer**: ✅ Да, потому что мы кладём его в `[logic]` секции (не в runtime).

**Mechanism**:
- При save — X-Ray записывает текущее активное состояние NPC (например `walker@esc_stalker_fox`) и его флаги.
- При load — NPC восстанавливается с теми же флагами.
- `invulnerable = {+escape_stalker_done} false, true` — это **условное выражение**, оценивается каждый кадр на базе текущих info_portions. Persistent через info_portion persistence (info_portions есть в сейве).

**Edge case**: если игрок завершил квест Лиса → загружает сейв ДО завершения → info_portion `+escape_stalker_done` нет в сейве → invulnerable = true (восстановлена защита). Это **правильное** поведение.

**Conclusion**: F1 не требует custom save/load logic.

---

## 6. is_warfare флаг — почему мы его игнорируем

**Context**: Anthology использует `{=is_warfare} false` префикс в invulnerable условиях. Это **дизайнерское решение** Anthology: в Warfare-режиме NPC должны быть смертны для "честной" симуляции войны.

**Function definition** (xr_conditions.script:49):
```lua
function is_warfare(actor, npc)
    return (_G.WARFARE == true)
end
```

Простая проверка глобального флага `WARFARE` (выставляется через MCM меню).

**Q2 decision**: безусловная защита. Это **противоречит** Anthology дизайну.

**Implication**:
- Игрок включил Warfare через MCM → в Anthology ванильная — Лис уязвим (по дизайну)
- В нашем моде — Лис всё равно immortal (потому что F1 переопределил)

**Tradeoff**:
- ✅ Сюжет SoC 1.2 проходим в Warfare-режиме (наш основной use case — мод про сюжет)
- ❌ "Чистый" Warfare-experience без сюжета невозможен в нашем моде

**Acceptable**: SoC 1.2 = сюжетный мод, Warfare = фон, не самоцель. Совпадает с F5 фичей плана.

**Alternative considered**: использовать MCM-флаг "F1 protection" чтобы игрок мог отключить нашу защиту. Отвергнуто — добавляет сложность, нерелевантно для MVP F1.

---

## 7. Summary of decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| **Scope** | 4 NPC (Лис, Фанат, Шустрый, Толик) | Quick-scan показал: Крот защищён, Проводник+Бес не существуют |
| **Approach** | DLTX patch файлы | Изоляция от обновлений Anthology |
| **Mechanism** | `invulnerable` flag (без immunities) | Достаточен для всех видов урона |
| **Release condition** | info_portion per NPC | Стандартный X-Ray паттерн |
| **Offline protection** | Только `invulnerable` initially | Если тест покажет проблему — добавим scripted перехват |
| **Save/load** | Persistent через info_portions | No custom code |
| **is_warfare override** | Игнорируем условие | Мы переопределяем Anthology design |

---

## 8. Open follow-ups (не блокеры для plan)

1. **Verify DLTX**: при первом implementation запуска — убедиться что `mod_*` файлы реально подхватываются. Если нет — fallback на полный override.
2. **Verify Lisa survives dog spawn**: в quickstart-тесте явно проверить что Лис переживает запланированный спавн `esc_fox_dog_squad`.
3. **Fanat new info_portion**: подтвердить что Anthology не имеет `+escape_lager_leader_done` (или его аналога). Если есть — использовать существующий, не создавать новый.
4. **Tolik invulnerable во время wounded**: специальный case — Толик `[wounded@*]` секция. Проверить что invulnerable не ломает wounded-механику.

Эти 4 пункта — для T-007 (testing) в `/speckit.tasks`.
