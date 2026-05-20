# Feature Specification: F6 — Бес (трейдер на Свалке) + Anthology guides integration

**Feature ID**: F6 (см. [`docs/roadmap.md`](../../docs/roadmap.md) §3 Phase 5)
**Feature Branch**: `005-guides-fast-travel`
**Created**: 2026-05-19
**Status**: ❌ **KILLED 2026-05-20** — feature redundant, Anthology 2.0 уже содержит "Бес" полноценно (см. §0.5 KILL RATIONALE ниже). Original spec preserved для historical record per Constitution Principle VII.
**Input**: User description: "F6: Проводники + Fast Travel + создание esc_provodnik (Кордон) + gar_bes (Свалка) с лор-обёрткой, тарификацией и блокировками по info_portion"

---

## 0.5 KILL RATIONALE (2026-05-20)

### Trigger

User question 2026-05-20 ~08:30 GMT+3: "проверь, а беса нет в антолоджи 2? то есть задача не сделана еще в этом аддоне?"

### Empirical finding (filesystem grep on Anthology mods + Anomaly base)

"Бес" **уже существует** в Anthology 2.0 под internal code-name `gar_hellcar` (Russian display name через `gar_hellcar_name` string = "Бес"). 25 файлов across Anthology pack реализуют его:

| Component | Файл | References |
|-----------|------|------------|
| character_desc | `[ANT]/configs/gameplay/character_desc_soc_garbage.xml` L71 (`<specific_character id="gar_hellcar">`) | 5 |
| LTX logic | `[ANT]/configs/scripts/garbage/gar_stalker_hellcar.ltx` | 34 |
| Dialog tree | `[ANT]/configs/gameplay/dialogs_soc_garbage.xml` | 45 |
| Russian localization | `[ANT]/configs/text/rus/st_dialogs_soc_garbage.xml` | 30 |
| Task manifest | `[ANT]/configs/misc/task/task_manager_anthology/tm_soc_garbage.ltx` | 6 |
| Squad descriptor | `[ANT]/configs/misc/squad_descr/squad_descr_soc_garbage.ltx` | 10 |
| Spawn sections | `[ANT]/configs/creatures/spawn_sections_soc_garbage.ltx` | 8 |
| Lua quest effects | `[ANT]/scripts/xr_effects_soc.script` | 9 |
| Smart_terrain binding | `[ANT]/configs/scripts/garbage/smart/gar_smart_terrain_3_7.ltx` | 3 |
| Map markers | `[ANT]/configs/text/eng/string_table_mapspots_garbage.xml` | 1 |
| Voice/sound config | `[ANT]/configs/misc/sound/script_sound_soc_garbage.ltx` | 2 |
| English translation | `[AlzHighMr]/configs/text/eng/st_dialogs_soc_garbage.xml` | 30 |

**Total**: 25 files reference `gar_hellcar` across Anthology + Alzhighmr ENG translation mod.

### Existing Бес profile (verbatim from `character_desc_soc_garbage.xml` L71-106):

```xml
<specific_character id="gar_hellcar" team_default="1">
    <name>gar_hellcar_name</name>            <!-- = "Бес" -->
    <icon>ui_npc_u_stalker_neytral_balon_5</icon>
    <bio>gar_hellcar_bio</bio>
    <class>gar_hellcar</class>
    <community>stalker</community>            <!-- нейтральный сталкер -->
    <rank>20594</rank>
    <reputation>20</reputation>
    <money min="600" max="2000" infinitive="0"/>
    <visual>actors\neytral\stalker_neytral_balon_5</visual>
    <start_dialog>gar_hellcar_start</start_dialog>
</specific_character>
```

### Existing quest (canonical SoC port via Anthology):

```text
Quest: defence-of-Garbage против bandit ambush
  Бес: "Бандитское отродье пытается получить контроль над Свалкой.
        Здесь полчаса назад была драка. Троих уродов мы положили.
        Остальные братки отступили, но явно вот-вот вернутся с подкреплением..."
        "Мы им тут устроили засаду. Они пойдут со стороны НИИ 'Агропром', с запада.
         Если поможешь нам уничтожить их подкрепление, то я в долгу не останусь."

Task chain:
  gar_hellcar_help → gar_help_dymon_task (next quest)
  gar_hellcar_death → fail
```

### Original F6 spec premise rebuttal

| Original claim | Reality |
|---------------|---------|
| "❌ Бес отсутствует в Anthology — нет gar_bes character_desc, нет канонического 'Бес' в text files" | ❌ **FALSE** — exists as `gar_hellcar` (different internal name, same display name "Бес") |
| Создание `gar_bes` с нуля | ⚠ Redundant — `gar_hellcar` уже full profile + logic + dialog + quest + squad |
| Implementation ~1-3 dev-days | ⚠ **0 dev-days** — feature complete by Anthology |
| Travel system creation | ✅ Уже covered (this part was correctly scope-reduced in v2 via `tasks_guide.script` finding) |

### Why quick-scan missed this (lesson learned)

F1 quick-scan на 2026-05-17 grep'ил для `gar_bes` (наше внутреннее имя) в Anthology code — naturally returned 0 matches because Anthology uses `gar_hellcar` as internal name. **Display name** "Бес" не проверялся в localization files (`st_characters_*.xml`, `st_dialogs_*.xml`) с cp1251 encoding awareness.

**Retrospective candidate** для `.specify/memory/constitution.md` или `knowledge/patterns/`:

> **Pattern**: при quick-scan на existence of named entity (NPC/character/location), grep AT LEAST TWO ways:
> 1. Internal code name (e.g., `gar_bes`, `esc_provodnik`)
> 2. Display name across localization files (`st_*.xml` с cp1251 encoding) — `>NameInRussian<` regex
>
> Single-axis grep miss caused 8+ days of speculative spec/plan/tasks/contracts/reviews work на cancelled feature.

### Released artifacts preserved

All git stage tags retained per Principle VII:
- `spec/005-guides-fast-travel/v1`
- `clarify/005-guides-fast-travel/v1`
- `plan/005-guides-fast-travel/v1`
- `tasks/005-guides-fast-travel/v1`

New tag `killed/005-guides-fast-travel/v1` to be added post-edits.

### Original spec preserved below for historical record

Following sections (0..onwards) document the original feature scope as-designed. They are no longer actionable — implementation tasks in `tasks.md` are all marked CANCELLED. Reading them is purely archival.

---

## 0. Overview

F6 — **gameplay enabler post-storyline**. **Scope существенно сокращён** после quick-scan Anthology baseline (2026-05-19):

🎯 **Главный finding**: Anthology уже содержит полноценную систему проводников через `tasks_guide.script` (автор SadBlackFox):

- **14 locations** в graph travel network (Кордон/Свалка/Агропром/Тёмная Долина/Бар/Янтарь/Мёртвый Город/Армсклады/Дикая Территория/Лиманск/Рыжий Лес/Юпитер/Затон/Тёмная Лощина)
- **Fixed pricing**: `stdzarplata = 1000` RU per trip
- **Built-in blockers**: Pripyat / Radar / X18 / X16 / X10 / brainlab / warlab / bunker / ЧАЭС / Саркофаг / Генераторы disabled (story-critical locations требуют пешего прохождения)
- **Bonus**: ЗП-style escort missions через `dialogs_jupiter.script`

❌ **Бес отсутствует** в Anthology — нет `gar_bes` character_desc, нет канонического "Бес" в text files. Создаётся с нуля.

**F6 v2 scope** (post-reduction):

1. **US-1 (P1)** — Создание `gar_bes` (Свалка, трейдер + квестодатель + immortal до завершения его quest).
2. **US-2 (P2)** — Лор-полировка Бес-диалогов в ТЧ "блатном" стиле.

**Out of scope** (closed by Anthology native):

- ~~Создание Проводника (esc_provodnik)~~ — Anthology native covers.
- ~~Fast-travel mechanism~~ — Anthology native.
- ~~Тарификация модель~~ — Anthology native fixed 1000 RU.
- ~~Travel destinations matrix~~ — Anthology native 14-locations graph.
- ~~Storyline блокировки destinations~~ — оставляем native Anthology behavior (Pripyat/Radar/ЧАЭС blocked physically через game graph, не story-info).

**F6 v2 size**: **S/M (1-3 dev-days)** — реduced from original L (5-7d).

Release checklist §10 ("Проводники доступны после спасения, fast travel с тарификацией") — частично закрывается Anthology native + наш F6 добавляет Бес как side-trader/questgiver на Свалке.

---

## 1. Background

### Почему был сокращён scope

Original F6 spec (created 12:46) предполагал создание esc_provodnik с нуля, основываясь на F1 quick-scan finding "Проводник и Бес НЕ существуют в Anthology". Этот finding был **частично неверным** — F1 quick-scan фокусировался на F1 invulnerable roster и не проверял guide systems отдельно.

Glubobokий quick-scan 2026-05-19 показал:

- ✅ `tasks_guide.script` (SadBlackFox) — полноценная fast-travel система
- ❌ `gar_bes` — действительно отсутствует
- ❌ `esc_provodnik` — отсутствует **как named NPC**, но Anthology предоставляет **dynamic guides** через `tasks_guide.script` (NPCs со специальной schema автоматически становятся guides)

Это противоречит roadmap §3 Phase 5 формулировке. Roadmap **обновлён** в той же сессии для reflection нового scope.

### Зависимости F6 v2

```text
F0 (cleanup) ─────┐
F1 (invulnerable) ─┤
F4 (storyline) ───┼─→ F6 v2 (только Бес)
                  │
F2/F3a ───────────┘
```

F4 уже done — все Anthology guides активны post-F4 как expected. F1 invulnerable pattern reused для Бес.

### Что **не** в scope F6 v2

- **Custom guide system** — используем Anthology native целиком.
- **Travel destinations matrix overrides** — Anthology graph принят как-есть (14 locations + their blockers).
- **Storyline-based unlock matrix** для destinations — Anthology current behavior сохранён (Pripyat/Radar/ЧАЭС блокированы через game graph, не story-info).
- **Custom pricing** — Anthology native 1000 RU fixed.
- **esc_provodnik named NPC** — Anthology native generic guides на locations.
- **Multi-tier Бес** (junior/senior, разные inventories) — единый gar_bes.
- **Vehicle/mount travel** — STALKER без vehicles.

---

## Clarifications

### Session 2026-05-19

- Q: F6 scope после Anthology quick-scan finding (есть guides native vs создавать с нуля)? → **A: Сжать до Бес-only**. Anthology native guides via `tasks_guide.script` оставлены без modifications. F6 фокус только на gar_bes creation. Original US-1 (Проводник) / US-3 (тарификация) / US-4 (блокировки) убраны как resolved Anthology native. Размер F6: L (5-7d) → S/M (1-3d).
- Q: Какая модель тарификации проводников (FR-040, roadmap Q5)? → **A: Anthology native — fixed 1000 RU per trip** (`stdzarplata` в `tasks_guide.script`). Custom pricing не нужна. Roadmap Q5 → resolved.
- Q: Местоположение Беса на Свалке — neutral safe-spot vs блокпост бандитов vs south entry? → **A: Neutral safe-spot** — отдельная точка на Свалке (южный край / центр), away from bandit smart_terrains и Anthology main NPCs. Минимизирует faction-conflict risk; accessible от любого entry point. Side-trader positioning. Закреплено в FR-020.

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Бес на Свалке (Priority: P1) 🎯 MVP

Игрок добирается до Свалки (через Anthology native проводник из Кордона или пешком). В обозначенной точке (Q2 — TBD) находит NPC с уникальным именем "Бес". Открывает диалог — Бес приветствует характерной "блатной" ТЧ-фразой ("Чё надо? Может, прибарахлиться есть желание?"). Доступны 2 ветки:

1. **Торговля** — Бес продаёт mid-tier ammunition + medkits + 1-2 уникальных артефакта (по доступности в Anomaly base).
2. **Side-quest** — "Принеси <X>, заплачу <Y>" — простой сбор предметов quest.

**Why this priority**: Это **единственный новый element F6 после scope reduction**. Бес — second-tier trader на Свалке, заполняет пробел между Сидоровичем (Кордон, базовый стартовый) и Барином (Свалка, story-gated через barin_quest). Без Беса в early-game игрок имеет ограниченный choice traders на Свалке.

**Independent Test**: Новая игра → дойти до Свалки → найти Беса в обозначенной точке → открыть диалог → проверка: trade branch работает (можно купить item) + quest branch выдаёт quest.

**Acceptance Scenarios**:

1. **Given** игрок на Свалке, **When** подходит к Бесу в neutral safe-spot (южный/центральный край Свалки per FR-020), **Then** Бес присутствует, открывается диалог приветствия с ТЧ-style "блатной" фразой.
2. **Given** Бес доступен, **When** игрок открывает trade branch, **Then** видит inventory с минимум 5-10 items: ammunition (минимум 3 типа), medkit + бинт, 1-2 артефакта.
3. **Given** trade branch активен, **When** игрок покупает item (например, 30 патронов 5.45 за 1500 RU), **Then** деньги списываются, item появляется в инвентаре актора.
4. **Given** Бес доступен, **When** игрок открывает quest branch, **Then** Бес даёт quest "Принеси N артефактов крови камня (1500 RU за каждый)". Quest активен в PDA, info_portion `bes_quest_given` выдан.
5. **Given** игрок выполнил Бес-quest, **When** возвращается к Бесу с предметами, **Then** Бес платит за каждый принесённый, выдаёт info_portion `bes_quest_done`.
6. **Given** Бес invulnerable до `bes_quest_done`, **When** игрок пытается убить — Бес жив. **When** quest done — попытка снова → mortal.

---

### User Story 2 — Лор-обёртка Бес-диалогов (Priority: P2)

Все диалоги Беса имеют **аутентичный "блатной" ТЧ-style language** (мелкая шпана-чёрный рынок, fronting bravado). Phrases не нейтрально-generic.

**Why this priority**: P2 — polish layer. Trade + quest functionality работает на generic dialog text; лор-wrap = bonus immersion.

**Independent Test**: Прочитать все Бес dialog branches → verify ТЧ-блатной phrasing.

**Acceptance Scenarios**:

1. **Given** игрок открывает приветствие Беса, **When** читает greeting, **Then** видит "блатной" фразу типа "Чё, лошарик, прибарахлиться?".
2. **Given** игрок отказывается купить (close dialog), **When** Бес реагирует, **Then** видит "блатной" farewell типа "Ну и катись, сталкер".
3. **Given** все Бес dialog branches пройдены, **When** аудит фраз, **Then** **минимум 80%** phrases имеют "блатной" styling.

---

### Edge Cases

- **EC-1**: Игрок убивает Беса до завершения его quest. Ожидание: Бес invulnerable через F1-extension; жив до выдачи info `bes_quest_done`.
- **EC-2**: Игрок закончил quest Беса → Бес mortal → игрок убивает Беса → trade больше недоступен. Permanent loss of trader. (Design choice OK — игрок выбрал.)
- **EC-3**: У игрока недостаточно денег для item. Ожидание: trade dialog показывает "недостаточно средств" message либо item disabled.
- **EC-4**: Quest Беса требует артефакта, который игрок ещё не нашёл. Ожидание: quest активен в PDA, есть hints где искать (через PDA description).
- **EC-5**: Игрок принёс Бесу неполный quest (например, 1/3 артефактов). Ожидание: либо Бес принимает по одному с partial reward, либо требует полный — design choice (resolve in plan).
- **EC-6**: Save/load во время Бес trade dialog. Ожидание: state restored корректно (engine-standard dialog save).
- **EC-7** (GLM-F3): Беса физически окружают bandits / mutants. **Дизайн-выбор (intentional)**: Бес **не вступает в combat** (`combat_ignore_cond = always` в logic, trader-pattern mirror Сидоровича в Anomaly). Поведение:
  - **Pre-quest** (invulnerable=true): damage absorbed, Бес стоит на месте, продолжает работать как trader.
  - **Post-quest** (invulnerable=false): mortal + non-combatant → **погибает** если атакован. Realistic design — trader не воюет, риск возвращается после quest. Player выбор: защищать Беса post-quest от внешних угроз для сохранения trade access.
- **EC-8**: Игрок travel-ит на Свалку через Anthology native guide → spawn точка может быть далеко от Беса. Ожидание: Бес присутствует на Свалке независимо от entry point.
- **EC-9** (Gemini-F5): Игрок хранит `af_blood` в Lead/AAM lead-container (стандартный Anomaly anti-radiation pattern → item section меняется на `af_blood_lead_box` или подобный). **v1.0 limitation**: quest logic strictly matches `af_blood` section name — containerized артефакты НЕ распознаются как валидные quest items. **Workaround для игрока**: вынуть `af_blood` из контейнера ПЕРЕД сдачей Бесу (стандартный Anomaly inventory action). **Известное UX-trade-off**, документировано; container-aware matching deferred to v1.1 (требует empty-container return logic).
- **EC-10** (Gemini-F2): Игрок имеет `af_blood` **equipped на belt** (для radiation protection / buff). Ожидание: `can_complete_quest` precondition **не считает** equipped артефакты → branch 22 не активен пока player не unequip. Это prevents ghost-stats/CTD от `alife():release()` на belt-equipped item. Player workaround: снять артефакт с belt → quest branch активен.

---

## Requirements *(mandatory)*

### Functional Requirements

#### Бес NPC creation (US-1)

- **FR-001**: F6 MUST создать NPC profile `gar_bes` через character_desc XML patch с `<community>stalker_marginal</community>` (либо fallback `<community>stalker</community>` если QS-1 определит отсутствие `stalker_marginal` в Anomaly base; см. research.md §R-1 для rationale).
- **FR-002**: F6 MUST создать logic секцию `[logic@gar_bes]` в новом файле `gamedata/configs/scripts/garbage/gar_bes.ltx` с `walker` scheme + smart_terrain binding к обозначенной точке (Q2).
- **FR-003**: F6 MUST создать `dialogs_garbage_bes.xml` с **≥3 dialog branches**: (a) приветствие, (b) trade branch, (c) quest branch.
- **FR-004**: Trade branch MUST показывать inventory с **минимум 8 items**: ammunition (минимум 3 типа: 5.45×39, 9×18, 12-калибр), medkit + бинт (≥2 типа), **1-2 артефакта** (зависит от Anomaly base).
- **FR-005**: Quest branch MUST давать **минимум 1 quest** ("Принеси N артефактов" или "Найди потерянное снаряжение"). Quest активируется через info_portion `bes_quest_given` + появляется в PDA.
- **FR-006**: F6 MUST зарегистрировать `gar_bes` в Anthology character_desc system + smart_terrain так, чтобы NPC автоматически spawn'ился на новой игре.

#### Расположение Беса (Q2)

- **FR-020**: Бес MUST spawn'ится на Свалке в **neutral safe-spot** (resolved 2026-05-19 Q2=A): отдельная точка южного края или центра Свалки, **away** от bandit smart_terrains и Anthology main quest NPCs. Конкретные координаты (gvid + lvid + position) — определяются на quick-scan plan-фазы (D-7).
- **FR-021**: Бес MUST НЕ конфликтовать с Anthology bandit-faction NPCs рядом (story_id collision, smart_terrain over-assign).

#### F1 Invulnerable extension

- **FR-030**: F6 MUST создать DLTX-patch `mod_gar_bes.ltx`: `invulnerable = {+bes_quest_done} false, true` (F1 invulnerable pattern reuse).
- **FR-031**: F6 NPC story_id MUST extends `mod_system_storyids.ltx` (созданный F4) с entry `gar_bes = 200510` (Section E reserved для F6).
- **FR-032**: F6 MUST НЕ конфликтовать с F1+F2+F4 story_ids (`gar_bes = 200510` не используется в F4 range `200000..200499`).

#### Anthology guides integration (verification only)

- **FR-040**: F6 MUST **verify** что Anthology native `tasks_guide.script` работает на Кордоне (Сидоровича смарт-террейн имеет гайда, диалог travel доступен). Если verification fail — escalate as separate bug (not F6 scope to fix).
- **FR-041**: F6 MUST НЕ модифицировать `tasks_guide.script` или `dialogs_jupiter.script` (Anthology native, constitution мода §8 п.1).
- **FR-042**: F6 MAY добавить optional integration test — игрок travelит через Anthology guide на Свалку → проверяет Бес findable.

#### Лор-обёртка (US-2)

- **FR-050**: Все Бес dialog phrases MUST использовать **русский "блатной" ТЧ-style language**.
- **FR-051**: **Минимум 80%** phrases MUST соответствовать "блатной/мелкий бандит" styling.
- **FR-052**: Phrases для Беса MUST НЕ дублировать F4 NPC phrases.

#### Кросс-секционные

- **FR-090**: Все F6 изменения вносятся только в `mods-source/Z_SoC_1.2_Dev/` (constitution мода §8 п.1).
- **FR-091**: Все debug-принты в F6 скриптах обёрнуты `if valera_config.DEV_MODE then` (constitution мода §8 п.3).
- **FR-092**: F6 MUST НЕ ломать F0/F1/F2/F3a/F4 acceptance criteria — все previous-feature playtest scenarios continue to pass with F6 active.
- **FR-093**: F6 MAY поддерживать DEV-команду `force_complete_quest` (single force-skip всего quest cycle, выдаёт оба info_portion + reward atomically) — за DEV_MODE гейтом.
- **FR-094**: F6 MUST обеспечить FPS ≥30 (стандартный criterion ТЗ).

### Key Entities *(include if feature involves data)*

- **gar_bes (Бес NPC)**: NPC на Свалке. Атрибуты: story_id (200510), level_name (garbage), smart_terrain binding (Q2-dependent), community (bandit / stalker_marginal), default_dialog_id (`dialogs_garbage_bes`), invulnerable_guard_info (`bes_quest_done`).
- **Bes Trade Inventory**: список items на продаже. Атрибуты: item_section, quantity_available, price_per_unit, category (ammo / medkit / artifact).
- **Bes Quest**: side-quest от Беса. Атрибуты: quest_section, required_items (list), reward_RU, info_portion_chain (`bes_quest_given` → `bes_quest_done`).

---

## Success Criteria *(mandatory)*

### Measurable Outcomes

#### Для US-1 (Бес)

- **SC-001**: Бес findable на Свалке через `xr_logic.story_obj_by_id(200510)` в 1/1 тесте после нового старта.
- **SC-002**: Trade branch имеет minimum 8 items в inventory с правильными ценами + работающим обменом в 1/1 тесте.
- **SC-003**: Quest branch выдаёт quest, который активен в PDA в 1/1 тесте.
- **SC-004**: При завершении Бес-quest — info_portion `bes_quest_done` выдан, Бес становится mortal в 1/1 тесте.
- **SC-005**: 0 crashes / lua errors при Бес interaction за 30 мин гэмплея с активным F6 (1/1 тест).

#### Для US-2 (Лор)

- **SC-010**: Минимум 80% Бес phrases соответствуют "блатной" ТЧ-канон стилю (per audit checklist в plan-фазе) в 1/1 субъективной проверке.
- **SC-011**: Бес phrases не дублируют F4 NPC phrases — verify через текстовое diff в 1/1 проверке.

#### Anthology integration verification

- **SC-020**: Anthology native guides работают на Кордоне — игрок может travel из Кордона на Свалку через дефолтный guide за 1000 RU в 1/1 тесте.
- **SC-021**: Anthology native blockers работают — попытка travel на Pripyat/Radar/ЧАЭС через дефолтный guide отказана в 1/1 тесте.

#### Кросс-секционные

- **SC-090**: За 2h полного гэмплея с активным F6 — 0 crashes / soft-locks от F6 functionality.
- **SC-091**: F0+F1+F2+F3a+F4 acceptance criteria continue passing при активном F6 — 0 регрессий.
- **SC-092**: FPS ≥30 на минимальных при F6 active (per ТЗ requirement).

---

## Assumptions

| ID | Допущение |
|----|-----------|
| **A-1** | F0+F1+F2+F3a+F4 уже завершены и мёрджнуты в `main`. F4 story IDs system + `mod_system_storyids.ltx` готов. |
| **A-2** | Anthology native `tasks_guide.script` работает out-of-the-box после F4 deployment (verified through SC-020). |
| **A-3** | Anthology stalker models / voice profiles доступны для re-use на Бес (нет custom 3D assets needed). |
| **A-4** | Свалка `garbage` level имеет smart_terrain slots для дополнительного NPC без conflicts с Anthology bandit-faction smart_terrains. |
| **A-5** | F1 invulnerable pattern (DLTX-patches `mod_gar_bes.ltx`) применим для F6 NPC без modifications. |
| **A-6** | Бес trade inventory может использовать standard Anomaly items (нет custom items required для v1.0). Артефакты — из Anomaly base через `af_*` patterns. |
| **A-7** | Тестировщик имеет MO2 + F4 deployed для acceptance testing F6. ≤2h budget для testing. |
| **A-8** | Anthology native dialogs system supports new dialog XMLs registered через `system.ltx` patch (resolved via DLTX `mod_system_*.ltx` pattern из F4). |

---

## Out of Scope

- **Custom guide system** — Anthology native через `tasks_guide.script` (полностью покрывает travel needs).
- **esc_provodnik named NPC** — Anthology native generic guides covers (resolved 2026-05-19).
- **Custom pricing matrix** — Anthology native fixed 1000 RU.
- **Custom 3D models / textures** для Беса — используем Anomaly stock stalker assets.
- **Custom voice acting** — используем stock voice profiles.
- **Multi-tier guides / Бес hierarchy** — единый gar_bes в v1.0.
- **Storyline-based travel unlocks** — Anthology native blockers сохранены без modifications.
- **Vehicle / mount travel** — STALKER без vehicles в Anomaly base.

---

## Dependencies

| ID | Зависимость |
|----|-------------|
| **D-1** | **F0** — cleanup, `valera_config.DEV_MODE` (✅ готово, `main`). |
| **D-2** | **F1** — invulnerable pattern reused для Беса (✅ готово). |
| **D-3** | **F2** — Шустрый 2.0 (✅ готово) — F6 не ломает F2 (FR-092). |
| **D-4** | **F3a** — HUD (✅ готово) — F6 не зависит. |
| **D-5** | **F4** — `mod_system_storyids.ltx` (✅ готово) — F6 расширяет с entry `gar_bes = 200510`. |
| **D-6** | **Anthology 2.0** — `tasks_guide.script` (SadBlackFox) предоставляет guide system. |
| **D-7** | **Quick-scan фаза** в plan-этапе: (а) точная позиция Беса на Свалке (gvid + lvid + position), (б) Anthology smart_terrain conflict check для Q2 selection, (в) verify Anthology dialog registration mechanism. |
| **D-8** | **Q2 ответ** — required перед `/speckit.plan`. |

---

## Acceptance Sign-off Plan

Для F6 v2 считается выполненной, когда:

- [x] Все 3 clarifications (scope-reset, Q1 тарификация, Q2 Бес location) разрешены 2026-05-19 — через `/speckit.clarify`
- [ ] Все Success Criteria (SC-001..SC-092) приняты как verifiable
- [ ] Спека утверждена в `/speckit.analyze` (cross-artifact consistency PASS)
- [ ] Спека прошла `/speckit.review` от ≥2 внешних reviewers (Constitution Principle VI)
- [ ] План фазы `/speckit.plan` завершён с quick-scan-результатами D-7
- [ ] 1 тестовое прохождение Бес + ≥1 travel destinations через Anthology native — без crashes за ≤1h playtime
- [ ] Cross-section regression check (SC-091) — F0+F1+F2+F3a+F4 продолжают работать при F6 active

---

## Constitution Alignment

- **§8 п.1** (Только в Z_SoC_1.2_Dev): FR-090 + FR-041 (no Anthology modifications).
- **§8 п.2** (Бэкапы вне gamedata): не применимо — F6 не создаёт `.backup`.
- **§8 п.3** (DEV_MODE флаг): FR-091 + FR-093 — все debug-принты и DEV-команды обёрнуты.
- **§8 п.4** (Спавн через лор): Бес spawn через character_desc + smart_terrain (Anthology native pattern, no script-spawn). Bes trade items через standard dialog (lore-wrapped).
- **§8 п.5** (Один speckit = один worktree): F6 — отдельная ветка `005-guides-fast-travel`.
- **§8 п.6** (Тестирование = новая игра): SC-001..SC-005 — playthrough от новой игры (A-7).
- **§8 п.7** (Логи >>> предположения): SC-005 (0 lua errors) + DEV log + quick-scan на implement (D-7).
- **§8 п.8** (Мокапы — закон): N/A — F6 не UI-фича.
