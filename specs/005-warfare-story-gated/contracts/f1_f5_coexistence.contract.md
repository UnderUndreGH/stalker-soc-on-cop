# Contract: F1 ↔ F5 Coexistence (Defense-in-Depth, CQ2=A)

**Feature**: F5 — 005-warfare-story-gated
**Scope**: Invariants для совместимости F1 (NPC invulnerable) и F5 (sim_avail gating) на overlapping smart_terrains
**CQ2 ref**: A (Defense-in-depth — оба слоя активны)
**Related**: FR-005, FR-092, CQ2=A

---

## §1. F1 patches (invulnerable layer)

F1 уже merged в main. Патчи устанавливают `invulnerable = true` (или `invulnerable = {=is_warfare} false, true`) для ~4 story NPCs:

| NPC | story_id | F1 patch property | Location |
|-----|----------|-------------------|----------|
| Лис | `esc_lis` | `invulnerable = true` (or warfare-conditional) | Кордон |
| Фанат | `esc_fanat` | `invulnerable = true` (or warfare-conditional) | Кордон |
| Шустрый | `esc_shustriy` | `invulnerable = true` (or warfare-conditional) | Кордон / Свалка |
| Толик | `esc_tolik` | `invulnerable = true` (or warfare-conditional) | Кордон |

**F1 protects against**: player direct attack, companion friendly-fire, mutant attacks, grenades — any damage source. Full damage immunity.

**F1 DLTX location**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/` (already merged).

---

## §2. F5 patches (sim_avail layer)

F5 добавляет `sim_avail = {+<milestone>} true, false` на **те же** smart_terrains (для overlapping NPCs):

| NPC | story_id | F5 patch property | Scope |
|-----|----------|-------------------|-------|
| Лис | `esc_lis` | `sim_avail = {+lis_quest_done} true, false` | smart-level |
| Фанат | `esc_fanat` | `sim_avail = {+fanat_quest_done} true, false` | smart-level |
| Шустрый | `esc_shustriy` | `sim_avail = {+shustriy_quest_done} true, false` | smart-level |
| Толик | `esc_tolik` | `sim_avail = {+tolik_quest_done} true, false` | smart-level |

**F5 protects against**: A-Life squad spawn near NPC. Reduces probability of any encounter from warfare system.

**F5 DLTX location**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/` (new files).

---

## §3. Invariants

| ID | Invariant | Rationale |
|----|-----------|-----------|
| INV-C1 | **F1 DLTX-патчи НЕ модифицируются F5** | F1 already merged + tested. F5 additive only (CQ2=A core principle) |
| INV-C2 | **F5 DLTX-патчи — additive поверх F1** | F5 добавляет `sim_avail` override в отдельных DLTX-секциях или файлах. Не трогает `invulnerable` property |
| INV-C3 | **Оба слоя активны одновременно** для overlapping NPCs | F1 blocks damage, F5 blocks squad spawn. Independent threat classes |
| INV-C4 | **DLTX load order не критичен** | F1 и F5 патчат разные properties (`invulnerable` vs `sim_avail`). Нет conflict по DLTX merge semantics |
| INV-C5 | **Удаление F5 не ломает F1** | F5 — optional layer. Если F5 патчи removed, F1 invulnerable продолжает работать |
| INV-C6 | **Удаление F1 не ломает F5** | Обратная совместимость: F5 sim_avail продолжает блокировать squad spawn даже без F1 invulnerable |

### Threat class coverage matrix

| Threat | F1 (invulnerable) | F5 (sim_avail=false) | Combined |
|--------|:-:|:-:|:-:|
| Player direct attack | ✅ blocked | ❌ no effect | ✅ |
| Companion friendly-fire | ✅ blocked | ❌ no effect | ✅ |
| Mutant attack | ✅ blocked | ❌ no effect | ✅ |
| Grenade/explosion | ✅ blocked | ❌ no effect | ✅ |
| A-Life warfare squad spawn | ✅ blocked (invuln) | ✅ blocked (no spawn) | ✅ redundant |
| A-Life warfare squad damage | ✅ blocked | ❌ (already spawned) | ✅ |

---

## §4. Regression test requirements (FR-092)

### FR-092: F0+F1+F2+F3a+F4 acceptance не сломаны при F5 active

**Test protocol**:

1. **F1 NPC survival**: Загрузить save с F5 active → проверить `invulnerable` status для Лис/Фанат/Шустрый/Толик через `xr_conditions.is_invulnerable()` или DEV-команду → **expected**: invulnerable = true (F1 unchanged).
2. **F5 sim_avail active**: Там же → проверить `sim_avail` для тех же NPC smart_terrains → **expected**: sim_avail = false (до milestone) или true (после).
3. **F0 DEV_MODE**: Проверить `valera_config.DEV_MODE` functionality → **expected**: unaffected by F5.
4. **F2 (Шустрый migration)**: Загрузить save на этапе F2 квеста → Шустрый на месте → **expected**: F5 не влияет на F2 quest progression.
5. **F3a (трейдеры)**: Проверить trader functionality → **expected**: unaffected.
6. **F4 (storyline)**: Пройти key story milestones → info_portions fire → **expected**: F4 storyline progression unaffected.

**Regression PASS criteria**: 0 regressions across all F0-F4 acceptance criteria when F5 DLTX patches are active.

### Automated check (DEV_MODE)

```lua
-- DEV command: verify_f1_f5_coexistence
-- Checks INV-C1 through INV-C6 for overlapping NPCs
-- Returns: PASS/FAIL per NPC + overall
```

> Детальная реализация DEV-команды — в plan/implementation phases.
