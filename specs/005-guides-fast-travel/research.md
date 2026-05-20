# Research: F6 v2 — Бес (Свалка) + Anthology guides integration

**Feature**: 005-guides-fast-travel
**Phase**: 0 (Outline & Research)
**Last updated**: 2026-05-19

---

## Цель

Закрыть архитектурные unknowns после scope-reduction. Decisions + Rationale + Alternatives. Quick-scan items (QS-*) — non-blocking, defaults зафиксированы.

---

## R-1: Бес community/faction choice

**Проблема**: ТЧ-канон Бес — мелкий бандит-front, но F4 invulnerable system гарантирует, что Бес жив; faction-warfare bullets могут продолжать его hit-ить (хотя damage=0). Выбор `community` влияет на: (a) NPC reactions to Бес от других сталкеров, (b) faction colors в PDA если Бес там, (c) trade behavior.

**Decision**: `<community>stalker_marginal</community>` (или ближайший Anomaly эквивалент, `stalker` fallback).

**Rationale**:

- `stalker_marginal` — нейтральная фракция в Anomaly mod baseline (если присутствует). Не triggers bandit-warfare AI на Свалке.
- Бес — "мелкий торговец" не "active bandit", lore-fit для marginal/neutral.
- F1 invulnerable обеспечивает physical safety; community choice для AI behavior + UI representation.

**Alternatives considered**:

- **`bandit`** (классический ТЧ): faction-warfare risk — bandits на Свалке могут получать damage от STALKER patrols даже с invulnerable=true; surrounding behavior может break trade interactions. **Rejected**.
- **`stalker`** (default): too generic, не fits "мелкий бандит" lore. **Acceptable fallback** если `stalker_marginal` не доступен в Anomaly.
- **`renegade`**: aggressive faction в Anomaly, even worse than bandit для conflicts. **Rejected**.

**Quick-scan QS-1**: verify `stalker_marginal` существует в `[ANT]/gamedata/configs/creatures/communities.ltx` или эквивалент. Если нет — fallback на `stalker`.

---

## R-2: Свалка neutral safe-spot location

**Проблема**: spec FR-020 Q2=A "neutral safe-spot на Свалке, away from bandit smart_terrains". Конкретные coords (gvid + lvid + position vector) unknown.

**Decision**: Quick-scan QS-2 определит координаты через inspection `[ANT]/gamedata/configs/scripts/garbage/` + `levels.ltx` для Свалка smart_terrain map. Candidate locations:

- **Южный край Свалки** возле level changer Cordon→Garbage (FR-008 EC-3 entry point easy access).
- **Центральный нейтральный угол** между bandit base (северо-восток) и stalker camp (юг) — equidistant.
- **Заброшенный сарай / контейнер** на юго-западе (если есть в Anthology geometry).

**Rationale**:

- Spec FR-021 требует НЕТ faction conflicts → точка away from bandit smart_terrains.
- Player accessibility — точка should быть within walking distance от travel entry points.

**Alternatives considered**:

- **Внутри bandit base**: rejected per Q2 = A.
- **Внутри stalker friendly smart_terrain**: faction conflict риск меньше но Бес теряет character (he's not really "stalker friendly").
- **Заброшенная локация** (типа "Дом" на ТЧ-Свалке если есть): possible, but unknown coords.

**Quick-scan QS-2**: через MO2 + game inspection (DEV_MODE coords print) либо grep `[ANT]/gamedata/configs/scripts/garbage/*.ltx` для smart_terrain mapping. Записать final gvid + lvid + position в `gar_bes.ltx` logic секцию.

---

## R-3: Quest type design

**Проблема**: FR-005 требует "минимум 1 quest". Тип quest (one-shot vs repeatable, fetch vs kill, item vs artifact) — open design.

**Decision**: **One-shot artifact-fetch** — "Принеси 3 артефакта 'Кровь Камня' (`af_blood`), 1500 RU per artifact, total 4500 RU".

**Rationale**:

- **One-shot** проще для v1.0 (нет state machine для repeatable cycles).
- **Artifact-fetch** lore-fit для "мелкий торговец на чёрном рынке" — Бес перепродаёт артефакты.
- **3 артефакта** — challenging но achievable раннее (artifact spawn на Свалке + Кордоне).
- **`af_blood` (Кровь Камня)** — common artifact в Anomaly base, available на ранних локациях.
- **1500 RU per** — mid-tier reward, сравним с базовыми STALKER artifact prices.
- **4500 RU total** — meaningful reward для early-game player (=4.5 guide trips).

**Alternatives considered**:

- **Repeatable artifact-fetch** (бесконечный quest): grindable income, lore OK, но more complex state machine + потенциальный balance issue. **Rejected для v1.0**, considerable для v1.1.
- **Kill quest** ("убей N мутантов"): Бес — торговец, не quest-mission-giver in classic sense. Lore mismatch.
- **Find specific NPC** ("найди Иванова"): требует custom NPC creation, scope creep.
- **Delivery quest** ("доставь предмет X к Y"): requires Y NPC + travel mechanic, scope creep.

**Quick-scan QS-3**: verify `af_blood` exists в Anomaly base + есть spawn локации на ТЧ-картах (Свалка/Кордон). Альтернативные артефакты если нет: `af_stone_blood`, `af_thorn`, `af_medusa`.

---

## R-4: Trade inventory composition

**Проблема**: FR-004 требует **минимум 8 items** в Бес trade inventory с mid-tier tier balance.

**Decision**: **10-item inventory** с категориями:

```text
Ammunition (3 types, mid-tier):
  - ammo_5.45x39_fmj × 60 @ 25 RU each (= 1500 RU per stack)
  - ammo_9x18_fmj × 50 @ 15 RU each (= 750 RU per stack)
  - ammo_12x70_buck × 20 @ 80 RU each (= 1600 RU per stack)

Medkits/healing (2 types):
  - medkit (army) × 5 @ 1500 RU each
  - bandage × 10 @ 200 RU each

Artifacts (2 types — рискованный low-tier):
  - af_blood × 1 @ 5000 RU
  - af_thorn × 1 @ 4500 RU

Misc (3 items):
  - device_torch (фонарик) × 1 @ 800 RU
  - vodka × 3 @ 100 RU
  - bread × 5 @ 30 RU
```

**Rationale**:

- **10 items** > minimum 8 (FR-004), buffer для potential Anthology-availability fallbacks.
- **Mid-tier ammo prices** = ~Sidorovich баланс. Не подрывает Anthology economy.
- **2 artifacts** — sell, не buy. Бес перепродаёт; player может купить как safety net.
- **Misc items** для immersion (трейдер хочет outerwear vodka, bread — "блатной style").
- **Restocking**: каждые 2 game-day reset (стандартный Anomaly trader behavior).

**Alternatives considered**:

- **Только ammo + medkits**: minimum FR-004 compliance, но мало для repeat-customer.
- **High-tier exclusive items** (АК-74, броня): conflicts с Sidorovich tier, scope creep.
- **Unique custom item**: out of scope (FR-001 нет custom assets).

**Quick-scan QS-4**: verify все 10 item_sections существуют в `[ANT]/gamedata/configs/misc/items/`. Если ammo секции имеют другие names в Anomaly (e.g., `ammo_545x39_fmj` без точки) — корректировать.

---

## R-5: Dialog architecture

**Проблема**: FR-003 "**≥3 dialog branches**: greeting, trade, quest". Спецификация structure + ТЧ-блатной phrasing.

**Decision**: **3-branch tree** в `dialogs_garbage_bes.xml`:

```xml
<dialog id="gar_bes_main">
    <phrase_list>
        <!-- greeting (phrase 0): "Чё, лошарик, прибарахлиться?" -->
        <!-- branch 1: trade (phrase 10) -->
        <!-- branch 2: quest (phrase 20) -->
        <!-- exit (phrase 100): "Ну и катись, сталкер." -->
    </phrase_list>
</dialog>
```

**Branches structure**:

- **Greeting** (phrase 0): default entry, отображает Бес greeting.
- **Trade** (phrase 10): always available (no precondition needed since `[meet@gar_bes].trade_enable=true` opens Trade UI via engine button); action — `dialogs.break_dialog` ONLY per Gemini-PR9-#3 (rejected `dialogs.relocate_money` action — это money-transfer helper, не trade-opener; trade UI opens engine-side when meet enables it).
- **Quest** (phrase 20):
  - **20.1**: precondition `not has_alife_info(bes_quest_given)` and `not has_alife_info(bes_quest_done)` → "Слушай, ушлёпок, есть дело... принеси 3 артефакта Кровь Камня." (action: `give_info(bes_quest_given)` + spawn quest task)
  - **20.2**: precondition `has_alife_info(bes_quest_given)` and `not has_alife_info(bes_quest_done)` and `actor:object("af_blood")` count >= 3 → "Принёс? Ну молоток." (action: takes artifacts + pay reward + `give_info(bes_quest_done)`)
  - **20.3**: precondition `has_alife_info(bes_quest_given)` and not enough artifacts → "Я что, на гадалку похож? Принеси все 3."
  - **20.4**: precondition `has_alife_info(bes_quest_done)` → "Спасибо, сталкер, дело сделано. Свободен."
- **Exit** (phrase 100): default farewell.

**Rationale**:

- **3 distinct branches** match FR-003.
- **Conditional branches via precondition** — стандартный X-Ray dialog pattern (как F2 Шустрый).
- **ТЧ-блатной phrasing** — "лошарик/ушлёпок/гадалка" — characteristic vocabulary мелкого бандит-front.
- **PDA quest reflects state** — auto-update через task manifest.

**Alternatives considered**:

- **Single linear dialog** (нет branches): violates FR-003.
- **4+ branches** (e.g., gossip/rumors): scope creep, не required.
- **Speech node tree через `<next>` references вместо preconditions**: more complex graph, harder maintenance.

---

## R-6: F1 invulnerable extension

**Проблема**: FR-030 требует DLTX-patch для F1 invulnerable pattern.

**Decision**: Standard F1 pattern `mod_gar_bes.ltx`:

```ini
; F6 invulnerable extension (mirror F1 + F4 patterns)
![logic@gar_bes]
invulnerable = {+bes_quest_done} false, true
```

**Rationale**:

- Identical pattern as F4 `mod_<level>_<npc>.ltx` patches (Сидорович, Барин, etc).
- `invulnerable = true` до выдачи `bes_quest_done` info_portion.
- После quest completion — Бес становится mortal (player choice если хочет убить trader).

**Alternatives considered**:

- **Always invulnerable**: nullifies player choice. Spec EC-2 explicit "permanent mortal after quest done".
- **Conditional на multiple infos**: overcomplicates simple case.

**Quick-scan QS-5**: verify Anthology base логику for `gar_bes` section name — нет existing `[logic@gar_bes]` секции (это новый NPC). Если Anthology случайно имеет такую — наш DLTX override clean.

---

## R-7: Story IDs extension

**Проблема**: FR-031 расширяет F4 `mod_system_storyids.ltx`. Где конкретно добавить entry?

**Decision**: F4 `mod_system_storyids.ltx` имеет **Section D (Misc / Reserved)**. F6 добавляет new **Section E (F6 NPCs)** ниже Section D:

```ini
; ====================================================================
; Section E: F6 NPCs (added 2026-05-19 by F6)
; ====================================================================

gar_bes                    = 200510   ; Бес — трейдер на Свалке (F6 US-1)
```

**Rationale**:

- Stride 10 between entries (соответствует F4 pattern).
- Reserved range `200500+` exclusive для F6 (200500 free, 200520+ free for future F6 expansion).
- F1/F2/F3a story_ids — string-based, не collide.
- F4 entries в range `200000..200499` (Section A-D), F6 starts at `200500` — clean separation.

**Alternatives considered**:

- **Reuse F4 Section D reserved slot** (`soc_reserved_300 = 200300` → reassign as `gar_bes`): nope, F4 reserved для F4 future use.
- **Range расширение `300000..399999`**: overkill, F4 range has plenty of room.

---

## R-8: Anthology guide integration verification

**Проблема**: Spec FR-040 — F6 MUST verify Anthology native guides работают. Verification approach?

**Decision**: **Two-step verification** в quickstart playtest (T_xxx tasks):

1. **SC-020 Cordon→Garbage travel**: новая игра → дойти до Кордона → найти any default Anthology stalker guide (типичное расположение у Сидоровича camp или возле level changer) → открыть dialog → travel branch доступен → travel to Garbage за 1000 RU → spawn на Garbage в Anthology default safe-spot → verify Бес findable (US-1 acceptance).
2. **SC-021 Blocker check**: тот же guide → попытаться travel на Pripyat / Radar / ЧАЭС → travel option отсутствует в list (Anthology blocked per `tbl_ignore_Locations`).

**Rationale**:

- F6 не модифицирует guide system, поэтому verification — это **integration test**, не functional test.
- Provides regression baseline для future Anthology updates (if guide system breaks — мы поймём).

**Alternatives considered**:

- **Unit test Anthology script directly**: невозможно (Lua not unit-testable в X-Ray).
- **Skip verification**: rejected — F6 spec FR-040 explicit.

---

## R-9: Bес Quest implementation pattern

**Проблема**: How to реализовать Бес quest mechanics — Lua script или pure dialog actions?

**Decision**: **Lua script** `gar_bes_quest.script` (~80 LOC) с functions:

- `gar_bes_quest.can_give_quest(actor, npc)` — precondition для dialog branch 20.1
- `gar_bes_quest.action_give_quest(actor, npc)` — give info + spawn task
- `gar_bes_quest.can_complete_quest(actor, npc)` — precondition для branch 20.2 (counts artifacts)
- `gar_bes_quest.action_complete_quest(actor, npc)` — take artifacts + pay reward + give done info
- `gar_bes_quest.action_partial_complete(actor, npc)` — branch 20.3 reaction

**Rationale**:

- Lua script gives clean separation от XML diaлогов.
- Mirror pattern F2 (Шустрый) `shustriy.script`.
- Easy to extend/test через DEV_MODE commands.

**Alternatives considered**:

- **Pure XML dialog actions** (no Lua): violates info_portion management complexity (multiple branches need shared state checks).
- **Inline в xr_effects extension**: pollutes global namespace, harder to maintain.

---

## R-10: Anthology dialog registration

**Проблема**: `dialogs_garbage_bes.xml` — новый dialog file. Engine should auto-discover через `system.ltx` `[dialogs]` section включения.

**Decision**: **DLTX-patch** `mod_system_dialogs.ltx` (либо update existing один):

```ini
![dialogs]
files = ..., dialogs_garbage_bes
```

Where `dialogs_garbage_bes` (без `.xml`) добавляется к `files` list в `[dialogs]` section.

**Alternative**: если F2 Шустрый dialogs уже added в `system.ltx` через mod-source-direct edit (not DLTX) — F6 продолжает same pattern.

**Quick-scan QS-5 / R-10**: проверить current `system.ltx` state — если уже есть direct edit от F2 (e.g., line 92 mentioned в roadmap §2) — F6 adds line ниже в same fashion. Если же DLTX preferred — switch.

---

## R-11: Performance budget

**Проблема**: Spec FR-094 FPS ≥30.

**Decision**: F6 overhead negligible:

- 1 NPC (gar_bes) — стандартный AI cost.
- 1 dialog open per session interaction — no per-frame cost.
- Quest state check — info_portion lookup O(1).
- No new per-frame callbacks.

**Estimated FPS impact**: <0.1% — non-measurable.

**No regression test required**.

---

## R-12: Quick-scan items

| ID | Что проверить | Где искать | Влияние если не подтверждено |
|----|---------------|------------|-------------------------------|
| QS-1 | `stalker_marginal` community existence в Anomaly base | `[ANT]/gamedata/configs/creatures/communities.ltx` | Fallback на `stalker` community |
| QS-2 | Свалка neutral safe-spot coords (gvid + lvid + position) | MO2 + game DEV_MODE coords print OR `[ANT]/gamedata/configs/scripts/garbage/*.ltx` smart_terrain analysis | Approximate hardcoded coords с risk repositioning |
| QS-3 | `af_blood` artifact section + spawn locations | `[ANT]/gamedata/configs/misc/items/af/` + `spawn_sections_*.ltx` | Fallback на другой common artifact (af_thorn, af_medusa) |
| QS-4 | 10 trade items existence (ammo + medkit + artifact + misc) | `[ANT]/gamedata/configs/misc/items/` | Substitute с Anomaly base equivalents |
| QS-5 | system.ltx dialog registration mechanism (DLTX vs direct) | `mods-source/Z_SoC_1.2_Dev/gamedata/configs/system.ltx` (F0/F2 prior state) | Use whatever pattern previous features used |

**Все QS — non-blocking** для plan/tasks phases. Defaults working на implement.

---

## Резюме решений

| Тема | Решение |
|------|---------|
| R-1 Бес community | `stalker_marginal` (fallback `stalker`) |
| R-2 Свалка location | Quick-scan QS-2 — south/center neutral spot |
| R-3 Quest type | One-shot fetch — 3× `af_blood` × 1500 RU |
| R-4 Trade inventory | 10 items (3 ammo + 2 medkit + 2 artifact + 3 misc) |
| R-5 Dialog architecture | 3 branches (greeting + trade + quest), conditional per info_portion state |
| R-6 F1 invulnerable | DLTX `mod_gar_bes.ltx`: `invulnerable = {+bes_quest_done} false, true` |
| R-7 Story_id | `gar_bes = 200510` в new Section E |
| R-8 Anthology verify | Two-step playtest (travel + blocker check) |
| R-9 Quest impl | Lua `gar_bes_quest.script` (~80 LOC) |
| R-10 Dialog reg | DLTX `mod_system_dialogs.ltx` либо continue F2 direct pattern |
| R-11 Performance | <0.1% impact, no regression test |

**Все NEEDS CLARIFICATION закрыты** на defaults. QS-1..QS-5 — non-blocking, fold-in на implement-фазе.
