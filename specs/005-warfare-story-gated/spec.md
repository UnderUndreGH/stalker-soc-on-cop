# Feature Specification: F5 — Warfare с сюжетной защитой (story-gated progressive unlock)

**Feature ID**: F5 (см. [`docs/roadmap.md`](../../docs/roadmap.md) §3 Phase 5)
**Feature Branch**: `005-warfare-story-gated` (renamed from `005-guides-fast-travel` after F6 KILL 2026-05-20)
**Created**: 2026-05-20
**Status**: 🟢 Ready for `/speckit.review` — specify + clarify (CQ1-CQ4 resolved 2026-05-20) + plan + tasks + analyze (MEDIUM verdict) complete. Implementation pending Principle VI gate (≥2 external reviewer PASS).
**Input**: User description (roadmap §3 Phase 5 F5): "Включить Warfare A-Life Overhaul, прописать `sim_avail = false` для сюжетных смартов, скрипт поэтапной разблокировки войны по info_portion (например, прошёл X-18 → открывается война в Тёмной Долине)"
**Predecessor branch artifacts**: F6 (Бес trader) cancelled 2026-05-20 — KILL evidence preserved in [`_F6-cancelled/`](./_F6-cancelled/) subdir. Includes retrospective with new Constitution Principle IX (Baseline Reality Check) candidate that F5 applies first.

---

## 0. Baseline Reality Check (Principle IX *proposed in F6 retrospective, pending constitution promotion* — F5 applies voluntarily)

> **VOLUNTARILY APPLIED** before any user story is drafted. F6 retrospective identified single-axis grep as anti-pattern → F5 explicitly applies multi-axis baseline check below. NOTE: Principle IX is *candidate* (proposed in F6 retrospective), not yet promoted to constitution.md v1.4.0. Promotion pending via `/speckit.constitution` — F5 applies practice early as proof-of-concept.

### Entities / capabilities this feature asserts about baseline

| ID | Entity / capability | Roadmap claim | Empirical reality (2026-05-20 cp1251-aware grep) |
|----|---------------------|---------------|--------------------------------------------------|
| **B1** | "Warfare A-Life Overhaul" mod (3rd-party / standalone) | "Включить" (implies not enabled) | ✅ **Already in Anthology** — `[ANT]/scripts/warfare_levels.script` (309 LOC, attributed to `-- werejew`). Faction war infrastructure complete. `warfare`-related strings in **265 файлах** (deep integration). |
| **B2** | `sim_avail` property infrastructure | "прописать sim_avail = false для сюжетных смартов" (implies need to add property) | ✅ **Already present** — `sim_avail` property defined в `[ANT]/configs/misc/simulation_objects_props/simulation_objects_props_*.ltx` (88 per-level files). Default value `sim_avail = true`. Need only DLTX overrides for story-critical smart_terrains. |
| **B3** | `is_warfare` condition function | (not in roadmap, but logic prerequisite) | ✅ **Already exists** — used в `[ANT]/configs/scripts/garbage/gar_stalker_hellcar.ltx` (e.g., `invulnerable = {=is_warfare} false, ...`). Available as Lua xr_condition. |
| **B4** | `faction_war` mechanics | (not explicit in roadmap) | ✅ **Already present** — `faction_war` property/condition in 4 core scripts (`sim_squad_scripted.script`, `smart_terrain.script`, `warfare_levels.script`, `xr_conditions.script`). |
| **B5** | Story-staged warfare unlock (info_portion → warfare region enable) | "скрипт поэтапной разблокировки войны по info_portion (например, прошёл X-18 → открывается война в Тёмной Долине)" | ❌ **NOT IN BASELINE** — 0 matches on `warfare_unlock`, `unlock_warfare`, `warfare_enable`, `sim_avail.*info_portion`, `storyline.*sim_avail` patterns. **This is F5 core gap.** |
| **B6** | List of story-critical smart_terrains (smarts that contain story NPCs we must protect) | "сюжетные смарты" (no concrete list in roadmap) | ❓ **Needs enumeration in clarify phase**. Candidates from F4 (SoC storyline NPCs): Сидорович (esc smart), Барин (gar smart), Сахаров (yan smart), Доктор (X16 smart), Стрелок (X10 smart), Бес/`gar_hellcar` (gar smart_3_7), Лис, Фанат, Шустрый, Толик locations. Plus F2 (Шустрый migration target). Need 1-on-1 mapping NPC → smart_terrain ID. |

### Verification commands (cp1251-aware, per proposed Principle IX (F6 retrospective candidate) template)

```powershell
# B1 — Warfare system existence
$enc = [System.Text.Encoding]::GetEncoding(1251)
$root = 'D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop\A.N.T.H.O.L.O.G.Y_2.0\mods'
Get-ChildItem -Path $root -Recurse -Include *.script |
    Where-Object { $_.Name -match 'warfare' } |
    Select-Object -First 10 FullName
# → returns: [ANT]/scripts/warfare_levels.script + ~5 related files

# B2 — sim_avail prevalence
Get-ChildItem -Path $root -Recurse -Include *.ltx | ForEach-Object {
    $t = [System.IO.File]::ReadAllText($_.FullName, $enc)
    if ($t -match 'sim_avail') { $_.FullName }
} | Measure-Object | Select-Object -Expand Count
# → 88 files

# B5 — Staged unlock GAP confirmation
$patterns = @('warfare_unlock', 'unlock_warfare', 'warfare_enable', 'sim_avail.*info_portion')
foreach ($p in $patterns) {
    $hits = (Get-ChildItem -Path $root -Recurse -Include *.script,*.ltx | Where-Object {
        $t = [System.IO.File]::ReadAllText($_.FullName, $enc); $t -match $p
    }).Count
    "$p : $hits files"
}
# → all 4 patterns = 0 matches → CONFIRMED GAP
```

### Scope implications

**Original roadmap estimate**: L (1-2 weeks).
**Post-baseline-check estimate**: **M-L (3-7 dev-days)** — significant reduction because:
- ❌ "Включить Warfare" — already enabled, skip entirely
- ❌ "sim_avail = false" — property infrastructure exists, F5 only adds DLTX overrides (small)
- ✅ Story-staged unlock script — TRULY new (this is most of F5 work)
- ✅ Enumerate + protect ~10-12 story-critical smarts via DLTX patches

**Bonus finding**: F6 was killed for similar root cause (entity already in Anthology); F5 baseline applied AFTER lesson learned avoids that trap.

---

## 1. Overview

**F5 в одной фразе**: Anthology имеет full warfare system из коробки, но он либо on (для всех regions сразу) либо off. F5 добавляет middleware-layer "story progression gates" — войну в конкретном регионе можно "распечатать" через info_portion после прохождения story milestone.

### Зачем

- **Лор**: войны фракций в Зоне эскалируются по мере погружения протагониста в зону. Стрелок в начале — ноль-конфликт у Кордона. Прошёл X-18 → бандиты vs стельи в Тёмной Долине вспыхивают. И т.д.
- **Безопасность сюжета**: до прохождения story milestone, story-critical NPCs могут быть убиты warfare squad'ами (например, рандомный bandit squad на Свалке убивает Бес/`gar_hellcar` до того, как игрок встретит его). F5 ставит `sim_avail = false` на story smart_terrains до их момента в story → A-Life не трогает.
- **Тонкая настройка**: warfare можно "пропустить" целиком (если игрок хочет pure-story experience), либо включить (если хочет sandbox). F5 — это staged opt-in, не binary on/off.

### Known side-effects (per Gemini-F5 MEDIUM acknowledgment 2026-05-20)

`sim_avail = false` blocks **ALL** A-Life simulation activity on the smart_terrain, not just warfare squads. Implications:
- Default mutant spawns в locked smart_terrains — disabled
- Generic stalker patrols routing through locked smarts — re-routed/blocked
- Locked regions/smarts feel "quieter" than Anthology default until unlocked

**Acceptable trade-off**: scope of "warfare protection" implicitly includes side-effect of "general A-Life pause" for those smart_terrains. Alternative considered (`is_warfare`-conditional `sim_avail` или Anthology-specific warfare-only flag) — investigated в plan-phase QS-1, fall back to current design if no warfare-only property exists.

### Зависимости

| ID | Зависимость | Статус |
|----|-------------|--------|
| **D-1** | F0 (`valera_config.DEV_MODE`) | ✅ Готово, в `main` |
| **D-2** | F1 (NPC invulnerable patterns) — F5 переиспользует DLTX-conditional pattern | ✅ Готово |
| **D-3** | F4 (SoC storyline + info_portions enumerated for milestones) | ✅ Готово (см. `mod_system_info_portions.ltx` от F4) |
| **D-4** | Anthology warfare system (`warfare_levels.script` + `sim_avail` infrastructure + `is_warfare` condition) | ✅ Verified in §0 Baseline Reality Check |
| **D-5** | List of story-critical smart_terrains | ❓ Pending clarify phase enumeration |
| **D-6** | List of story milestone info_portions → warfare unlock mapping | ❓ Pending clarify phase mapping |

### Out of scope

- ❌ Создание warfare system (existing Anthology `warfare_levels.script` purchased as-is)
- ❌ Modification `warfare_levels.script` (constitution мода §8 п.1 — only edits in `Z_SoC_1.2_Dev`)
- ❌ Faction relationship rebalance (если bandits перестали ненавидеть стельи — это отдельный mod work)
- ❌ Custom Warfare UI (MCM menu для player control — отдельная feature, e.g., F11)
- ❌ Warfare difficulty scaling (раз войны идут — тогда balance baseline Anthology)

---

## Clarifications

### Session 2026-05-20

- **CQ1 (granularity)**: How should F5 layer story protection — region-level (entire levels gated until milestone), smart-level (specific NPC smart_terrains only), or hybrid?
  → **A**: **D (Hybrid)** — region-level gating for storyline progression regions (Тёмная Долина after X-18 + Янтарь + Радар + Припять) + smart-level protection for individual quest NPCs (Бес/`gar_hellcar`, F1 NPCs) in already-warfare-active regions. Combines roadmap's literal "X-18 → Тёмная Долина" example (region-level unlock) with F1 NPC survival guarantee on Кордон/Свалка/Бар (smart-level protection). Estimated **~15-18 DLTX patches total** (4-5 region-level + 10-12 smart-level). Rejected pure A (heavy, ~88 configs), pure B (leaves F1 NPCs vulnerable in active regions), pure C (doesn't match roadmap example).
- **CQ2 (F1 ↔ F5 layering)**: For the ~4 NPCs where both F1 (`invulnerable=true`) and F5 (`sim_avail=false`) apply to overlapping smart_terrains, how do they layer?
  → **A**: **Option A (Defense-in-depth, оставить оба)** — F1 invulnerable остаётся как было (already merged in main, tested via F1 acceptance criteria); F5 sim_avail добавляется поверх. Two independent layers protect against different threat classes:
    - **F1 protects against**: player direct attack, companion friendly-fire, mutant attacks, grenades — any damage source
    - **F5 protects against**: A-Life squad spawn near NPC (only) — i.e., reduces probability of any encounter
    - Overlapping coverage on A-Life-spawned squad damage (both block) — acceptable redundancy
  Rejected B (delete F1 for these NPCs — exposes them to non-A-Life threats: player/companion/mutant; cross-feature change with regression risk on already-shipped F1). Rejected C (conditional nesting — DLTX readability degrades; doesn't cover non-A-Life threats). Net cost of A: +0 (F1 unchanged, F5 adds ~4 new smart-level DLTX as planned anyway).
- **CQ3 (Кордон special case)**: Should Кордон (starting region) be warfare-locked at game start, or warfare-active per Anthology default?
  → **A**: **Option A (Кордон warfare-active с начала, no special case)** — Anthology default behavior preserved. Story NPCs on Кордоне (Сидорович, F1 NPCs Лис/Фанат/Толик/Шустрый) protected via D-C smart-level patches only. No region-level Кордон patch needed. Игрок с минуты 1 видит warfare squads where Кордон A-Life prescribes. Lor-justification: Кордон в ТЧ-каноне — не safe-zone, а entry-point Зоны; угрозы видны сразу. Rejected B (temporary lock until first quest — adds milestone-trigger complexity for marginal newbie-ramp benefit) и C (permanent safe-zone — meaningfully changes Anthology baseline feel, not requested by roadmap). Net cost A: 0 additional DLTX patches (smart-level NPCs already covered by D-C layer).
- **CQ4 (unlock timing)**: How fast should warfare activate in a region after milestone info_portion fires?
  → **A**: **Option B (Lazy на next level visit)** — Pure DLTX conditional `sim_avail = {+<milestone>} true, false` (e.g., `sim_avail = {+dar_x18_done} true, false` для Тёмной Долины smart_terrains). Engine re-evaluates conditional на smart_terrain init (typically at level load). Player travels to region → finds war erupted. Narrative-paced UX. **Major scope reduction**: potentially **0 Lua orchestrator code** (DLTX-only F5) if engine confirms re-eval works at level load. Lua orchestrator scaffolded as **FALLBACK** option в plan-phase if quick-scan reveals engine doesn't refresh sim_avail post-init (unlikely but worth verifying). Rejected A (Immediate ≤30s — requires Lua orchestrator unconditionally; resharp UX "boom война" less immersive) и C (engine-best-effort — too vague для acceptance criterion). Net cost B: 0-1 Lua scripts (vs 1 Lua mandatory in A); SC-002 acceptance criterion changed from "≤30s after milestone" to "on first level visit after milestone".

### Deferred to /speckit.plan phase (enumeration work, not multi-choice clarifications)

- **D-5 (smart enumeration)**: Точный список story-critical smart_terrains для D-C smart-level patches. **Whitelist approach** confirmed via CQ1=D + CQ2=A — explicit table NPC → smart_terrain_id compiled in plan-phase from F1 spec (Лис/Фанат/Шустрый/Толик) + F4 storyids (Сидорович/Барин/Сахаров/Доктор/Стрелок) + Anthology native (Бес/`gar_hellcar` in `gar_smart_terrain_3_7`) + F2 Nimble migration target. Estimated **~10-12 entries**.
- **D-6 (milestone → region mapping)**: Точная таблица info_portion → list-of-levels для D-B region-level patches. **Examples из roadmap**: `dar_x18_done` → Тёмная Долина. Other milestones (X-16 → Янтарь? X-10 → Радар? post-X10 → Припять?) compiled in plan-phase from F4 storyline + roadmap. Estimated **~4-5 entries**. Each entry → 1 region-level DLTX patch с conditional `sim_avail = {+<info>} true, false`.

### Resolved by CQ1-CQ4 (originally listed in /speckit.specify drafted Q-list)

- ~~Q-orig-3 (save/load resilience)~~ → resolved by CQ4=B (engine-delegated via info_portion persistence; FR-020 revised).
- ~~Q-orig-4 (F1 invulnerable interaction)~~ → resolved by CQ2=A (defense-in-depth, F1 unchanged + F5 layer on top; FR-005 added).

---

## User Scenarios & Testing *(mandatory)*

### User Story 1 — Story-critical NPCs survive warfare-on regions (Priority: P1) 🎯 MVP

Игрок проходит сюжет ТЧ через регионы где warfare уже активен (например, Свалка после Cordon→Garbage travel). Story-critical NPCs (Бес/`gar_hellcar`, Барин, и др.) не подыхают от рандомных bandit/stalker squad'ов потому что их smart_terrains имеют `sim_avail = false` + `is_warfare` invulnerability conditional.

**Why this priority**: критерий приёмки ТЗ §10 — "F1: Лис, Проводник, Бес, Крот выживают до конца своих квестов". F5 закрывает гарантию выживания против warfare squads (F1 invulnerable отдельно покрывает direct-attack survival, F5 покрывает A-Life-level squad spawning).

**Independent Test**: новая игра → enable warfare (через DEV_MODE или после первого milestone) → travel через 3 story-region (Свалка/Бар/Янтарь) → verify все story NPCs alive через `xr_logic.story_obj_by_id()`.

**Acceptance Scenarios**:

1. **Given** warfare active в регионе X, **When** player перемещается через X, **Then** все story-NPC smarts в X have `sim_avail = false` → no warfare squad spawn there.
2. **Given** warfare НЕ активен в регионе Y, **When** player перемещается через Y, **Then** все NPCs (включая story и не-story) живы (default behavior).

---

### User Story 2 — Progressive warfare unlock via story milestones (Priority: P1)

Игрок проходит story milestone (например, X-18 cleared → info_portion `dar_x18_done`). При следующей загрузке Тёмной Долины (player travels there) DLTX conditional `sim_avail = {+dar_x18_done} true, false` evaluates to `true` → smart_terrains региона активируются для warfare → squads начинают spawn'иться согласно `warfare_levels.script` логике.

**Why this priority**: критерий приёмки ТЗ — нужно показать сюжетный effect от прохождения. Без staged unlock, warfare либо везде on с начала (immersion break), либо везде off (no sandbox feeling).

**Independent Test**: новая игра → дойти до X-18 → cleared → travel в Тёмную Долину → проверить через `dump_warfare_status` (DEV cmd) что smart_terrains региона имеют `sim_avail=true` AND visual squad spawn observed в первые 5 min playtime.

**Acceptance Scenarios** (revised per CQ4=B lazy):

1. **Given** игрок только в Кордоне (до X-18), **When** dump_warfare_status, **Then** Тёмная Долина smart_terrains = `sim_avail=false` (warfare-locked).
2. **Given** игрок прошёл X-18 (info_portion `dar_x18_done` issued) BUT ещё НЕ travelled в Тёмную Долину, **When** dump_warfare_status, **Then** Тёмная Долина smart_terrains = `sim_avail=false` (engine hasn't refreshed yet — это lazy expectation, не bug).
3. **Given** игрок прошёл X-18 + travelled в Тёмную Долину (level loaded), **When** dump_warfare_status + 5min playtime, **Then** Тёмная Долина smart_terrains = `sim_avail=true` + warfare squads visible/spawning.

---

### User Story 3 — Save/load resilience (Priority: P2)

Warfare unlock state persists через save/load. Игрок прошёл X-18, сохранился, перезагрузил → Тёмная Долина warfare still active.

**Why this priority**: P2 — engine-standard info_portion behavior гарантирует это, но F5 orchestrator-script на load callback должен re-apply current state to all smart_terrains.

**Independent Test**: новая игра → X-18 cleared → save → exit game → load → verify Тёмная Долина warfare still active.

---

### Edge Cases

- **EC-1**: Player triggers info_portion из console (`give_info dar_x18_done` без actually прохождения X-18) — should still unlock Тёмная Долина (info-driven, не behavior-driven). 
- **EC-2**: Multiple info_portions trigger same warfare region — orchestrator должен handle gracefully (idempotent unlock).
- **EC-3**: Player saves during warfare squad combat in story region — load should restore (engine-managed; F5 не должен сломать).
- **EC-4**: Warfare attempts to spawn squad in story smart_terrain BEFORE unlock milestone — `sim_avail = false` prevents spawn. No error, no log spam.
- **EC-5**: New game from save WITHOUT F5 active (e.g., older save before F5 deployed) — F5 orchestrator should re-validate current info_portions and apply correct state on first load callback.

---

## Requirements *(mandatory — finalized post-CQ1-CQ4)*

### Functional Requirements

#### Region-level story-progression gating (US-1 / US-2 part 1 — D-B layer)

- **FR-001**: F5 MUST create region-level DLTX patches `mod_simulation_objects_props_<level>.ltx` для **storyline-progression регионов** (~4-5 регионов: Тёмная Долина / Янтарь / Радар / Припять / X-19 если есть) overriding `sim_avail = false` for **ALL smart_terrains in that region** at game start. State conditional on milestone info_portion (e.g., `sim_avail = {+dar_x18_done} true, false` для Тёмной Долины).
- **FR-002** (revised per GLM-F8 MEDIUM qualifier 2026-05-20): F5 MUST НЕ create **region-level** sim_avail overrides for non-progression регионов (Кордон/Свалка/Бар/etc.) — these regions remain Anthology warfare-active by default. NOTE: smart-level overrides для specific story-NPC smart_terrains в этих регионах ARE created per FR-003 (D-C layer) — это разные scope. FR-002 specifically prohibits whole-region gating for non-progression регионов; FR-003 allows targeted per-NPC protection.

#### Smart-level individual NPC protection (US-1 part 2 — D-C layer)

- **FR-003**: F5 MUST create smart-level DLTX patches для **specific smart_terrains containing story-critical NPCs** в уже-warfare-активных regions (Кордон/Свалка/Бар/etc., ~10-12 smarts). Each patch sets `sim_avail = false` on the specific smart_terrain conditional on NPC's quest-done info_portion (e.g., `sim_avail = {+bes_quest_done} true, false` для `gar_smart_terrain_3_7` где сидит Бес).
- **FR-004**: F5 MUST НЕ trogat smart_terrains не-критических NPC (random stalker camps, bandit lairs, etc. — default Anthology behavior).
- **FR-005** (per CQ2=A defense-in-depth policy): F5 MUST НЕ modify, replace, или override existing F1 invulnerable DLTX patches for overlapping NPCs (~4 NPCs: Лис/Фанат/Шустрый/Толик). F1 (`invulnerable=true`) и F5 (`sim_avail=false`) DLTX patches MUST coexist как independent defense layers. F1 protects against any damage source; F5 reduces A-Life squad spawn probability. Regression test (FR-092) MUST verify F1 invulnerable behavior unchanged under F5 active.

#### Progressive unlock mechanism (US-2) — REVISED per CQ4=B lazy

- **FR-010** (revised): F5 MUST implement unlock as **DLTX conditional**: every region-level patch (FR-001) uses `sim_avail = {+<milestone_info_portion>} true, false` syntax. Engine re-evaluates conditional at smart_terrain init (typically on level load when player enters region).
- **FR-011** (revised): info_portion → region mapping MUST be expressed declaratively через DLTX conditional in each smart_terrain patch (not via Lua table). Mapping table compiled in plan-phase from F4 storyline + roadmap example (e.g., `dar_x18_done` → Тёмная Долина smart_terrains; verify in plan-phase quick-scan).
- **FR-012** (NEW, replaces orig FR-012): F5 MAY create Lua orchestrator `gamedata/scripts/warfare_story_gates.script` (~50-80 LOC) as **FALLBACK** only if plan-phase quick-scan reveals engine does NOT auto-refresh `sim_avail` after smart_terrain init. If engine auto-refreshes на level load (expected default) → 0 Lua needed.

#### Save/load resilience (US-3) — REVISED per CQ4=B lazy

- **FR-020** (revised): Save/load resilience is **fully delegated to engine** via info_portion persistence + DLTX conditional re-evaluation on level load. F5 has NO explicit save/load hooks. Player saves → info_portions persisted (engine). Player loads + travels to region → DLTX conditional re-evaluates → state restored. No F5 pstor / orchestrator state.

#### Cross-cutting

- **FR-090**: Все F5 edits только в `mods-source/Z_SoC_1.2_Dev/` (constitution мода §8 п.1).
- **FR-091**: Debug prints обёрнуты `if valera_config.DEV_MODE then`.
- **FR-092**: F5 MUST НЕ ломать F0+F1+F2+F3a+F4 acceptance (regression-check).
- **FR-093** (revised B1 analyze finding 2026-05-20): F5 SHOULD поддерживать DEV-команды: `dump_warfare_status`, `force_unlock_region <name>`, `validate_warfare_patches` (per GLM-F6 MEDIUM fix — iterates all F5-patched smart_terrains, verifies each has expected sim_avail value/conditional; reports parse failures or missing sections; gates implement→deploy cycle) — за DEV_MODE гейтом. Required if Lua orchestrator created (T026 не skipped); если pure DLTX path (T026 skipped per CQ4=B) — DEV cmds могут быть отдельным lightweight Lua-helper (~30 LOC) для verification purposes, не блокирует MVP но рекомендуется для test methodology (US-2 Independent Test relies on `dump_warfare_status`). Primary verification path в tasks: visual squad observation + `xr_logic.story_obj_by_id()`; DEV cmds — secondary verification when present. **Warfare-isolated info_portions** (per Gemini-F4 MED fix 2026-05-21): To prevent destructive storyline impact during warfare testing, F5 SHOULD define **separate warfare info_portions** (e.g., `warfare_unlock_darkvalley`, `warfare_unlock_yantar`) granted ALONGSIDE story milestones (e.g., `dar_x18_done` → ALSO grant `warfare_unlock_darkvalley`). DEV cmd `force_unlock_region <name>` toggles ONLY the warfare info_portion (e.g., `give_info warfare_unlock_darkvalley`), safely isolating warfare-state testing from storyline progression. DLTX conditional uses warfare info_portion: `sim_avail = {+warfare_unlock_darkvalley} true, false`. Story milestone serves as trigger for warfare info (via xr_effects or info_portion chaining), keeping concerns separated.
- **FR-094**: FPS ≥30 (standard ТЗ criterion).

---

## Success Criteria *(mandatory)*

- **SC-001** (revised per GLM-F5 MEDIUM clarification 2026-05-20): Запуск новой игры → **0 story NPCs killed by warfare squads** за first 30 минут. **Scope clarification**: F5 covers only warfare-squad-related deaths (A-Life spawn near story NPCs). Out-of-scope: scripted events, anomalies, physics objects, player attacks, mutants entering smart_terrain. F1 invulnerable layer covers non-warfare deaths for overlap NPCs (per CQ2=A defense-in-depth).
- **SC-002** (revised per CQ4=B lazy): После X-18 milestone + player travel в Тёмную Долину (next level load) → warfare становится active в region. Verified via DEV cmd `dump_warfare_status` returning active OR visual squad spawn observation в первые 5 min playtime в region.
- **SC-003**: Save/load preserves warfare unlock state — 1/1 тест.
- **SC-004**: F0+F1+F2+F3a+F4 acceptance не сломаны при F5 active — 0 регрессий.
- **SC-005**: FPS ≥30 maintained при F5 + warfare active.

---

## Project Structure

Полные детали в [`plan.md`](./plan.md) §Project Structure. Шкала:

- **~15-18 DLTX patches total** (per CQ1=D Hybrid decision):
  - **~4-5 region-level patches** `mod_simulation_objects_props_<level>.ltx` for storyline-progression regions (Тёмная Долина / Янтарь / Радар / Припять / X-19) — entire region sim_avail-gated by milestone info_portion via DLTX conditional `sim_avail = {+info} true, false`
  - **~10-12 smart-level patches** `mod_smart_terrain_<smart_id>.ltx` (or per-region DLTX additions) for individual story-NPC smart_terrains in already-active regions (Кордон/Свалка/Бар/Yantar) — conditional on per-NPC quest-done info_portion
- **0-1 Lua scripts** (per CQ4=B lazy decision): F5 DLTX-only by default. `warfare_story_gates.script` (~50-80 LOC) added только as fallback if plan-phase quick-scan reveals engine doesn't refresh sim_avail post-init (FR-012 conditional clause).
- **1 DEV-flag** (`valera_config.DEV_F5_VERBOSE` для logging — only used if Lua orchestrator gets created)
- **0 new assets** (no models / textures / sounds)
- **0 F5 pstor** (per CQ4=B + FR-020: save/load fully delegated to engine info_portion persistence)

---

## Stage tags

- ✅ `spec/005-warfare-story-gated/v1` — этот документ (created 2026-05-20)
- ✅ `clarify/005-warfare-story-gated/v1` — CQ1-CQ4 resolved 2026-05-20
- ✅ `plan/005-warfare-story-gated/v1` — created 2026-05-20 (post-CQ resolution + Baseline Reality Check applied)
- ✅ `tasks/005-warfare-story-gated/v1` — created 2026-05-20 (31 tasks generated)
- ⏳ `analyze/005-warfare-story-gated/v1` — analyze.md verdict MEDIUM (1 HIGH + 4 MEDIUM + 5 LOW, addressable)
- ⏳ `implement/v1` — pending Principle VI gate (analyze PASS after fixes + ≥2 external reviewer PASS)

---

## References

- [`docs/roadmap.md`](../../docs/roadmap.md) §3 Phase 5 F5 entry
- [`_F6-cancelled/retrospective.md`](./_F6-cancelled/retrospective.md) — F6 KILL retrospective + proposed Principle IX (F6 retrospective candidate) rationale
- [`_F6-cancelled/spec.md`](./_F6-cancelled/spec.md) §0.5 — F6 KILL RATIONALE + lessons learned
- Anthology `warfare_levels.script` (309 LOC, werejew) — base warfare system, **read-only reference**
- Anthology `simulation_objects_props_*.ltx` (88 files) — base sim_avail config layer, **DLTX-extended by F5**
