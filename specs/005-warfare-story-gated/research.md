# Research: F5 — Warfare с сюжетной защитой (story-gated progressive unlock)

**Feature**: 005-warfare-story-gated
**Phase**: 0 (Outline & Research)
**Last updated**: 2026-05-20

---

## Цель

Закрыть все архитектурные unknowns из Technical Context, зафиксировать решения с обоснованием. Decisions + Rationale + Alternatives considered. Quick-scan items (QS-*) — non-blocking уточнения на implement-фазе, defaults зафиксированы per CQ1-CQ4.

---

## R-1: DLTX conditional semantics для sim_avail (CQ4=B, FR-010)

**Проблема**: F5 нужен механизм "warfare locked until milestone info_portion fires". Как выразить это в DLTX?

**Decision**: DLTX conditional syntax `{+<info_portion>} true, false` на `sim_avail` property.

```ini
; Пример: region-level patch для Тёмной Долины
; mod_simulation_objects_props_darkvalley.ltx

![smart_terrain_name]
sim_avail = {+dar_x18_done} true, false

; Семантика:
; - Если info_portion "dar_x18_done" НЕ активен → sim_avail = false (warfare locked)
; - Если info_portion "dar_x18_done" активен → sim_avail = true (warfare unlocked)
; - Engine re-evaluates при smart_terrain init (typically at level load)
```

**Rationale**:

- **Pure DLTX** — 0 Lua код по умолчанию. Максимальная scope reduction (CQ4=B).
- **Engine-native conditional** — X-Ray engine поддерживает `{+info} value, default_value` syntax в LTX files.
- **Declarative** — mapping info_portion → sim_avail выражен прямо в конфиге, легко аудит.
- **Lazy evaluation** — state меняется на next level load, не instantly. Narrative-paced UX.

**Alternatives considered**:

- **Lua orchestrator (unconditional)** — mandatory `warfare_story_gates.script`: **Rejected** per CQ4=B — adds 50-80 LOC Lua, runtime overhead, maintenance burden. Fallback only if QS-1 reveals engine limitation.
- **DLTX with scripted callback** — hybrid approach with Lua on_info_portion callback: **Rejected** — complexity without benefit if engine auto-refreshes.
- **External config file** (`warfare_gates.ltx`) parsed by Lua: **Rejected** — indirect mapping, harder to audit vs inline DLTX conditional.

**Quick-scan dependency**: QS-1 (CRITICAL) — verify engine auto-refreshes sim_avail after smart_terrain init at level load.

**RISK acknowledgment (per Gemini-F1 CRIT 2026-05-20)**: Gemini reviewer flagged предположение что `sim_avail` accepts xr_logic conditional `{+info} true, false` syntax. Standard X-Ray engine reads `sim_avail` via `ini_sys:r_bool_ex()` which expects primitive boolean. DLTX modded engines (Anomaly + Anthology) may or may not extend this reader to accept condlist. **Verification via QS-1 mandatory** — if pure-DLTX conditional не accepted → FR-012 Lua orchestrator fallback автоматически triggers (per CQ4=B contingency).

**Secondary risk**: smart_terrain server objects могут persist в saved game state. Если так — "lazy re-evaluation at level load" предположение неверно (cache from save dominates new info_portion state). QS-1 MUST also verify: load save с issued milestone info_portion → smart_terrain объект уже initialized с prior state? Or fresh re-eval on level load?

**Architectural alternative considered (per Gemini round-3 strengthening 2026-05-21)**:

If QS-1 Steps 1-4 reveal pure DLTX fundamentally broken (sim_avail condlist not parsed by `r_bool_ex`) AND Step 5 reveals SIMBOARD cache refresh unavailable — current F5 architecture (sim_avail manipulation) becomes unviable. **Pivot option**:

**Monkey-patch warfare target selection** (Gemini's recommendation):
- Add hook `valera_protector.is_smart_gated(smart_name)` in `warfare_protector.script` (new file ~30-50 LOC).
- Hook reads static gate table (WARFARE_GATES from data-model.md) + checks current info_portions.
- Hook overrides target selection in `warfare_levels.script` (or `sim_board.script`) — pre-existing functions wrapped via Lua monkey-patch pattern.
- **Pros**: preserves vanilla A-Life (mutants/generic stalkers/patrols not blocked); no DLTX parser assumption; no SIMBOARD cache desync; minimal F5 footprint (1 Lua file + 0 DLTX patches).
- **Cons**: requires monkey-patching engine scripts (precedent: similar pattern in F4 soc_compat shim); contract footprint grows (hook documentation); upgrade-fragility if Anthology updates `warfare_levels.script` internals.

**Decision**: defer pivot until QS-1 empirical result. If pivot required → write architectural amendment doc `specs/005-warfare-story-gated/ARCH-AMENDMENT-v2.md`, regenerate plan/tasks/contracts via /speckit.plan re-run.

---

## R-2: F1 ↔ F5 coexistence — defense-in-depth (CQ2=A, FR-005)

**Проблема**: ~4 NPC (Лис/Фанат/Шустрый/Толик) имеют F1 `invulnerable=true` DLTX patches и одновременно попадают под F5 `sim_avail=false` на их smart_terrains. Как слои взаимодействуют?

**Decision**: **Defense-in-depth** — оба слоя существуют независимо:

- **F1 layer** (`invulnerable = {+<quest_done>} false, true`): protects against any damage source (player attack, companion friendly-fire, mutants, grenades).
- **F5 layer** (`sim_avail = {+<quest_done>} true, false`): protects against A-Life squad spawn near NPC.
- **Overlap**: A-Life-spawned squad damage — blocked by both layers (acceptable redundancy).

```ini
; F1 patch (existing, untouched):
![logic@esc_lager_lis]
invulnerable = {+esc_kill_bandits_quest_kill} false, true

; F5 patch (new, additive):
![esc_smart_terrain_lis]
sim_avail = {+esc_kill_bandits_quest_kill} true, false
```

**Rationale**:

- **F1 untouched** — no regression risk на already-shipped F1 acceptance tests.
- **Independent defense** — F1 и F5 cover different threat classes. Removing F1 would expose NPCs to non-A-Life threats.
- **+0 additional cost** — F5 smart-level patches already planned for these NPCs per CQ1=D-C.

**Alternatives considered**:

- **Delete F1 for overlapping NPCs** (CQ2=B): **Rejected** — exposes NPCs to player/companion/mutant attacks. Cross-feature change with regression risk.
- **Conditional nesting** (`sim_avail = {+info} true, false` + `invulnerable = {=is_warfare} false, true`): **Rejected** — DLTX readability degrades, doesn't cover non-A-Life threats.

**Invariants**: F1 patches MUST NOT be modified, replaced, or deleted by F5. Regression test (FR-092) MUST verify F1 unchanged.

---

## R-3: Cordon treatment — no special case (CQ3=A)

**Проблема**: Кордон — стартовая локация. В Anthology warfare active по умолчанию. Должен ли F5 блокировать warfare на Кордоне?

**Decision**: **Кордон warfare-active с начала**, no region-level patch. Story NPCs (Сидорович, F1 NPCs Лис/Фанат/Толик/Шустрый) protected via smart-level patches only (D-C layer).

**Rationale**:

- **Anthology default preserved** — игрок видит warfare squads с минуты 1 (immersion).
- **0 additional DLTX** — smart-level NPCs already covered by CQ1=D-C layer.
- **Лор**: Кордон в ТЧ-каноне — не safe-zone, а entry-point Зоны. Угрозы видны сразу.

**Alternatives considered**:

- **Temporary lock until first quest** (CQ3=B): **Rejected** — adds milestone-trigger complexity for marginal newbie-ramp benefit.
- **Permanent safe-zone** (CQ3=C): **Rejected** — meaningfully changes Anthology baseline feel, not requested by roadmap.

---

## R-4: Region-level patch structure (CQ1=D-B, FR-001)

**Проблема**: Для storyline-progression регионов (~4-5) нужно блокировать warfare для ВСЕХ smart_terrains на уровне.

**Decision**: Region-level DLTX patch `mod_simulation_objects_props_<level>.ltx` overriding `sim_avail` для каждого smart_terrain на уровне.

**File location convention (F1 analyze finding 2026-05-20)**: Region-level patches `mod_simulation_objects_props_<level>.ltx` MUST be placed в `gamedata/configs/misc/simulation_objects_props/` (same directory as baseline Anthology `simulation_objects_props_*.ltx` files), NOT в `gamedata/configs/scripts/<level>/`. DLTX engine resolves by filename, но convention требует sibling placement для predictability и review clarity.

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/simulation_objects_props/
; mod_simulation_objects_props_darkvalley.ltx
; F5: Тёмная Долина warfare-locked until X-18 cleared

![smart_terrain_dv_1]
sim_avail = {+dar_x18_done} true, false

![smart_terrain_dv_2]
sim_avail = {+dar_x18_done} true, false

; ... для каждого smart_terrain на уровне darkvalley
```

**Rationale**:

- **Whole-region gating** — все smarts на уровне locked/unlocked одновременно. Простой, predictable.
- **Single conditional per region** — один milestone info_portion gates весь регион.
- **Exact smart_terrain IDs** — determined by QS-2 (enumerate all smarts per level from Anthology configs).

**Alternatives considered**:

- **Per-smart conditional с different milestones**: **Rejected** — overcomplicates region-level logic. Region = one milestone.
- **Scripted region lock** (Lua manager): **Rejected** per CQ4=B.

**Quick-scan dependency**: QS-2 — enumerate all smart_terrains for each target region.

---

## R-5: Smart-level patch structure (CQ1=D-C, FR-003)

**Проблема**: Для story-NPC smart_terrains в уже-warfare-активных регионах нужно individual protection.

**Decision**: Per-smart DLTX patch с conditional `sim_avail`:

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/simulation_objects_props/mod_simulation_objects_props_garbage_2_smart.ltx
; F5: Бес/gar_hellcar smart_terrain protected until quest done

![gar_smart_terrain_3_7]
sim_avail = {+gar_bes_quest_done} true, false
```

**Path correction** (per GLM-F6 MED fix 2026-05-21): old R-5 examples showed `configs/scripts/garbage/...` — SUPERSEDED per Gemini-F2 CRIT fix (round 1). All sim_avail-modifying patches MUST be in `configs/misc/simulation_objects_props/` (system_ini scope) с naming `_2_smart` suffix (DLTX precedence per GLM-F1/Gemini-F3 fix round 1).

**Rationale**:

- **Targeted protection** — only affects specific NPC's smart_terrain, not entire region.
- **Per-NPC milestone** — каждый NPC имеет свой quest-done info_portion.
- **F1 coexistence** — F5 sim_avail + F1 invulnerable на same smart (CQ2=A). Both patches independent.

**Alternatives considered**:

- **Region-level lock для all NPC regions**: **Rejected** — would block warfare на Кордоне/Свалке/Баре (CQ3=A violation).
- **Grouped patch per level** (one LTX per level for all NPC smarts): **Considered** but per-smart files cleaner for audit and DLTX merge conflict avoidance.

**Quick-scan dependency**: QS-3 — enumerate NPC → smart_terrain mapping (D-5, ~10-12 entries).

---

## R-6: Anthology baseline reuse (B1-B4, FR-090)

**Проблема**: Какую часть warfare инфраструктуры Anthology F5 реиспользует vs создаёт с нуля?

**Decision**: F5 реиспользует ВСЁ из Anthology baseline:

| Компонент | Anthology | F5 action |
|-----------|-----------|-----------|
| `warfare_levels.script` (309 LOC) | ✅ Full warfare system | **Read-only** — no modification |
| `simulation_objects_props_*.ltx` (88 files) | ✅ sim_avail infrastructure | **DLTX override** — add conditionals |
| `is_warfare` condition function | ✅ Available | **Read-only** — used by F1 already |
| `faction_war` mechanics (4 core scripts) | ✅ Present | **Read-only** |
| Story-staged unlock | ❌ NOT present | **F5 CREATES** via DLTX conditionals |

**Rationale**: Proposed Principle IX (F6 retrospective candidate) compliance — baseline reality check verified BEFORE design. F5 only fills the one gap (B5: story-staged unlock).

---

## R-7: cp1251 encoding handling (FR-090)

**Проблема**: Anthology использует cp1251 encoding. Russian text в DLTX patches должен быть cp1251.

**Decision**: Все DLTX patches с Russian comments должны быть сохранены в cp1251 encoding. English-only patches могут быть UTF-8 (X-Ray tolerates both для pure-ASCII content).

**Rationale**: Standard Anthology convention. cp1251 — Windows-1251, native encoding для Russian Windows systems. X-Ray engine LTX parser expects cp1251 для Cyrillic text.

**Quick-scan dependency**: QS-5 — cp1251 encoding sanity check на generated files.

---

## R-8: Performance budget (~0% FPS impact, FR-094, SC-005)

**Проблема**: FPS ≥30 — критерий приёмки. F5 добавляет warfare gates.

**Decision**: Performance budget анализ:

| Component | Estimated overhead | When | Total |
|-----------|---------------------|------|-------|
| DLTX conditional eval (sim_avail check) | ~1μs per smart_terrain | On smart_terrain init (level load) | ≤100μs per level load |
| Lua orchestrator fallback (IF needed) | ~50μs on level load | On level load callback | ≤50μs per level load |
| Warfare squads (existing Anthology) | Already counted | Continuous | Not F5 overhead |

**Total F5 overhead**: ~150μs per level load (if Lua fallback needed) или ~100μs (pure DLTX). **0% FPS impact** — evaluation happens at load time, not per-frame.

**Rationale**: DLTX conditionals evaluate only during LTX parsing / smart_terrain init. No per-frame code. Warfare squad management — existing Anthology overhead, not F5.

---

## R-9: Save/load resilience — engine-delegated (CQ4=B, FR-020)

**Проблема**: Как F5 state persist через save/load?

**Decision**: **Fully delegated to engine** via info_portion persistence:

1. Player saves → info_portions persisted automatically (engine save format).
2. Player loads + travels to region → DLTX conditional re-evaluates at smart_terrain init.
3. State restored — warfare unlocked if milestone info_portion active.

**No F5 pstor / orchestrator state / explicit save-load hooks.**

```text
Save → info_portions serialized → engine manages
Load → info_portions deserialized → engine manages
Level load → DLTX {+info} re-evaluates → sim_avail updated
```

**Rationale**:

- **0 custom code** for save/load — engine handles natively.
- **No save corruption risk** — F5 doesn't write custom state.
- **Principle of least code** — leverage engine capability, don't reinvent.

**Alternatives considered**:

- **Custom pstor keys**: **Rejected** — unnecessary complexity. Info_portions already persist.
- **Lua on_game_save/on_game_load callbacks**: **Rejected** — adds 30-50 LOC for what engine does for free.

---

## R-10: DEV-команды (FR-093)

**Проблема**: Для тестирования F5 нужны DEV-команды для warfare status inspection и forced unlock.

**Decision**: 2 DEV-команды за `valera_config.DEV_MODE` гейтом:

- **`dump_warfare_status`**: выводит текущие sim_avail status для всех F5-gated smart_terrains (region + smart level). Через `xr_effects` registration.
- **`force_unlock_region <name>`**: принудительно даёт milestone info_portion для указанного региона. Idempotent.

```lua
-- Псевдокод (conditional — only if warfare_story_gates.script created)
function dump_warfare_status(actor, npc, params)
    if not valera_config.DEV_MODE then return end
    printf("VALERA F5 warfare status dump:")
    for _, gate in ipairs(WARFARE_GATES) do
        local has = db.actor and db.actor:has_info(gate.milestone)
        printf("  %s [%s]: %s", gate.target_id, gate.scope,
               has and "UNLOCKED" or "LOCKED")
    end
end
```

**Note**: Если Lua orchestrator fallback не создаётся (pure DLTX), DEV-команды можно реализовать через extension `soc_compat_dev.script` от F4 — no new file needed.

**Rationale**: Same pattern as F4 DEV commands — `xr_effects` registration, DEV_MODE guard, idempotent.

**Alternatives considered**:

- **Console variable** (`g_f5_debug = 1`): **Rejected** — less structured than DEV commands.
- **No DEV commands**: **Rejected** — untestable without inspection mechanism.

**Warfare-isolated info_portions** (per Gemini-F4 MED 2026-05-21): DLTX conditional MUST reference dedicated warfare info_portions (`warfare_unlock_<region>`), NOT story milestones (`<story>_done`). Story milestone triggers warfare info_portion грант via xr_effects (e.g., `on_info = %=give_info(warfare_unlock_darkvalley)%` in F4 X-18 completion script — F4 storyline collaboration required). This isolates DEV testing (`give_info warfare_unlock_darkvalley`) from storyline state (X-18 completion side-effects).

---

## R-11: Lua orchestrator fallback design (FR-012, CONDITIONAL)

**Проблема**: CQ4=B предполагает pure DLTX, но если engine НЕ auto-refreshes sim_avail после smart_terrain init → нужен Lua fallback.

**Decision**: Conditional `warfare_story_gates.script` (~50-80 LOC), created ONLY if QS-1 reveals engine limitation.

```lua
-- warfare_story_gates.script (CONDITIONAL — only if QS-1 fails)
-- ~50-80 LOC fallback orchestrator

local WARFARE_GATES = {
    -- Region-level gates (from R-4)
    {scope = "region", target_id = "darkvalley", milestone = "dar_x18_done"},
    {scope = "region", target_id = "yantar",     milestone = "yan_x16_done"},
    {scope = "region", target_id = "radar",      milestone = "rad_brain_done"},
    {scope = "region", target_id = "pripyat",    milestone = "pri_arrived"},
    -- Smart-level gates (from R-5)
    {scope = "smart",  target_id = "gar_smart_terrain_3_7", milestone = "gar_bes_quest_done"},
    -- ... ~10-12 total entries
}

function on_level_load()
    -- Re-evaluate sim_avail for all gates
    for _, gate in ipairs(WARFARE_GATES) do
        local has = db.actor and db.actor:has_info(gate.milestone)
        -- Set sim_avail via alife() object manipulation
        -- (implementation depends on engine API — QS-1 determines needed)
    end
    if valera_config.DEV_MODE and valera_config.DEV_F5_VERBOSE then
        dump_warfare_status()
    end
end

function on_game_start()
    RegisterScriptCallback("on_level_load", on_level_load)
end
```

**Rationale**:

- **Minimal LOC** — declarative table + one callback. No complex state machine.
- **Idempotent** — re-evaluates on every level load, safe to call multiple times.
- **DEV_MODE gated** — verbose logging only when debugging.
- **Same pattern** as F2 callbacks — predictable.

**Alternatives considered**:

- **Full warfare manager** (200+ LOC): **Rejected** — overkill. F5 only gates, doesn't manage warfare.
- **Per-smart Lua functions**: **Rejected** — no benefit over declarative table.

**Creation condition**: QS-1 result. If engine auto-refreshes → script NOT created, pure DLTX wins.

---

## R-12: Test methodology for SC-001..SC-005

**Проблема**: X-Ray engine не имеет automated tests. Как verify F5 acceptance criteria?

**Decision**: Manual playtest scenarios documented в [quickstart.md](./quickstart.md):

| SC | Test | Duration | Tool |
|----|------|----------|------|
| SC-001 | 30-min NPC survival | 30 min | New game → travel 3 story regions → verify NPCs alive |
| SC-002 | Dark Valley unlock | 15 min | X-18 cleared → travel to Dark Valley → 5 min observation |
| SC-003 | Save/load resilience | 5 min | Save mid-progression → exit → load → verify state |
| SC-004 | Cross-section regression | 30 min | Re-run F0-F4 acceptance scenarios |
| SC-005 | FPS measurement | 5 min | 5 probe points with DEV overlay |

**Rationale**: Same methodology as F4 — manual playtest + DEV commands + log grep. No new infrastructure needed.

---

## QS-1: Engine sim_avail re-evaluation behavior (CRITICAL)

**Что проверить**: Re-evaluates ли X-Ray engine DLTX conditionals (`{+info} true, false`) для `sim_avail` после smart_terrain init at level load?

**Как проверить**:

```powershell
# Гипотеза: engine re-evaluates conditionals при smart_terrain init (level load)
# Тест: дать info_portion, загрузить уровень, проверить sim_avail
# 1. В игре: give_info dar_x18_done (или через console)
# 2. Сохраниться, выйти, загрузить
# 3. Перейти в Тёмную Долину
# 4. Проверить: warfare squads spawn within 5 min?
# 5. DEV cmd: dump_warfare_status → sim_avail=true?
```

**Влияние**:

- Если YES → CQ4=B pure DLTX works. 0 Lua needed. **(expected)**
- Если NO → FR-012 fallback triggers. `warfare_story_gates.script` (~50-80 LOC) created.

**Статус**: ⏳ Pending plan-phase verification.

---

## QS-2: Milestone → region mapping (D-6, ~4-5 entries)

**Что проверить**: Точная таблица info_portion → level для region-level patches.

**Как проверить**:

```powershell
# Ищем F4 storyline info_portions в game storyline configs
$root = "D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop\A.N.T.H.O.L.O.G.Y_2.0\mods"
# Grep info_portion related to storyline milestones
Select-String -Pattern "x18|x16|brain_burner|dar_|pripyat|radar" -Path "$root\*\gamedata\configs\gameplay\info_*.xml"
```

**Предварительная таблица** (defaults from F4 + roadmap):

| Milestone info_portion | Region | Condition |
|----------------------|--------|-----------|
| `dar_x18_done` (или аналог) | darkvalley | X-18 cleared |
| `yan_x16_done` (или аналог) | yantar | X-16 cleared / Brain Burner killed |
| `rad_brain_burner_killed` (или аналог) | radar | Brain Burner deactivated |
| `pri_arrived` (или аналог) | pripyat | Припять reached |
| (опц.) `x10_done` или `sarc_entered` | x10/sarcophagus | Late-game |

**Статус**: ⏳ Pending plan-phase verification.

---

## QS-3: NPC → smart_terrain mapping (D-5, ~10-12 entries)

**Что проверить**: Точная таблица story-NPC → smart_terrain_id для smart-level patches.

**Как проверить**:

```powershell
# Ищем smart_terrain IDs на каждом уровне
$root = "D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop\A.N.T.H.O.L.O.G.Y_2.0\mods"
# Escape (Cordon)
Select-String -Pattern "^\[.+\]" -Path "$root\*\gamedata\configs\scripts\escape\*.ltx"
# Garbage
Select-String -Pattern "^\[.+\]" -Path "$root\*\gamedata\configs\scripts\garbage\*.ltx"
# Cross-reference с F1/F4 NPC names
```

**Предварительная таблица**:

| NPC | Level | Smart (template) | Source |
|-----|-------|-------------------|--------|
| Сидорович | escape | `esc_smart_terrain_sidr` (TBD) | F4 |
| Лис | escape | `esc_lager_lis` (TBD) | F1 |
| Фанат | escape | `esc_lager_fanat` (TBD) | F1 |
| Толик | escape | `esc_lager_tolik` (TBD) | F1 |
| Шустрый | escape/garbage | `esc_lager_shustryi` (TBD) | F1/F2 |
| Бес/`gar_hellcar` | garbage | `gar_smart_terrain_3_7` | spec.md |
| Барин | garbage | `gar_barin` (TBD) | F4 |
| (Bar NPC) | bar | TBD | QS-3 |
| Сахаров | yantar | `yan_sakharov` (TBD) | F4 |

**Статус**: ⏳ Pending plan-phase verification.

---

## QS-4: Cordon story-NPC smarts compatibility

**Что проверить**: Совместимы ли Cordon story-NPC smart_terrains с `sim_avail=false` override? Не ломает ли это NPC behavior (Сидорович лагерь, F1 NPC patrols)?

**Как проверить**:

1. Создать тестовый DLTX patch для одного Cordon smart с `sim_avail = false`.
2. Загрузить игру на Кордоне.
3. Verify: NPC на месте, dialog работает, квесты доступны.
4. Verify: no warfare squads spawn near that smart.
5. Verify: F1 invulnerable still works.

**Статус**: ⏳ Pending plan-phase verification.

---

## QS-5: cp1251 encoding sanity check

**Что проверить**: Все DLTX patches с Russian text сохранены в cp1251. Проверка через hex inspection.

**Как проверить**:

```powershell
# Проверяем что Russian comments корректно отображаются
$file = "mods-source\Z_SoC_1.2_Dev\gamedata\configs\scripts\darkvalley\mod_simulation_objects_props_darkvalley.ltx"
$content = [System.IO.File]::ReadAllText($file, [System.Text.Encoding]::GetEncoding(1251))
$content | Select-String "Тёмная"
```

**Статус**: ⏳ Pending implement-phase verification.

---

## Резюме решений

| Тема | Решение |
|------|---------|
| R-1 DLTX conditional | `sim_avail = {+<milestone>} true, false` — pure DLTX |
| R-2 F1↔F5 coexistence | Defense-in-depth — F1 untouched, F5 additive |
| R-3 Cordon treatment | No region patch — smart-level only |
| R-4 Region-level patches | `mod_simulation_objects_props_<level>.ltx` — ALL smarts gated |
| R-5 Smart-level patches | `mod_<level>_<smart>.ltx` — per-NPC protection |
| R-6 Baseline reuse | warfare_levels.script unchanged, DLTX extends sim_avail |
| R-7 cp1251 encoding | Russian text in DLTX = cp1251 |
| R-8 Performance | ~0% FPS impact — evaluation at load time only |
| R-9 Save/load | Engine-delegated via info_portion persistence |
| R-10 DEV-команды | `dump_warfare_status`, `force_unlock_region <name>` |
| R-11 Lua fallback | CONDITIONAL ~50-80 LOC if QS-1 fails |
| R-12 Test methodology | Manual playtest SC-001..SC-005 |

**Все NEEDS CLARIFICATION закрыты** (CQ1-CQ4). Quick-scan QS-1..QS-5 — fold-in на implement-фазе.
