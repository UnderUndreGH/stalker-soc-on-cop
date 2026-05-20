# SpecKit Analyze: 005-guides-fast-travel

**Reviewer**: analyze (Claude self-consistency)
**Reviewed at**: 2026-05-19T20:57:00+03:00
**Commit**: 26ac68fae8a5e4850a476e08eb41c76fa29f5e4e
**Artifacts**: spec.md, plan.md, tasks.md, research.md, data-model.md, contracts/* (4 files), quickstart.md
**Constitution**: v1.4.0 (Principles VI + VII apply; I-V, VIII N/A for game-mod scope per plan.md note); mod-constitution `docs/roadmap.md §8` (8 points) checked separately

---

## Findings

| ID | Category | Severity | Location(s) | Summary | Recommendation |
|----|----------|----------|-------------|---------|----------------|
| C1 | Coverage Gap | HIGH | spec.md:FR-004 + data-model.md §Bes Trade Inventory (10 items) + contracts/gar_bes_npc.contract.md §1 (`<supplies>` 3 items only) + tasks.md:T010 + plan.md §Project Structure (no `trade_*.ltx`) | 10-item trade inventory (3 ammo + 2 medkit + 2 artifact + 3 misc) prescribed by R-4 / data-model / quickstart §1.B, но T010 `<supplies>` ограничен 3-4 baseline items (ПМ + 9×18 + водка). Нет ни task для `trade_garbage_bes.ltx`, ни inclusion `trade = ...` reference в T011 `gar_bes.ltx`. SC-002 acceptance (≥8 items + working trade) недостижима без manual fix. | Add T010b [GAME] [US1] либо (a) expand `<supplies>` в `mod_character_desc_garbage.xml` до 10 items с quantities, либо (b) создать `trade_garbage_bes.ltx` с `[trader_buy]/[trader_sell]` filters + добавить `trade = trade_garbage_bes.ltx` в `[meet@gar_bes]` (T011). Update plan.md Project Structure accordingly. |
| F1 | Inconsistency | MEDIUM | spec.md L105 (US-1 Acceptance Scenario 1) vs L87 Clarifications + FR-020 | "(Q2 = TBD)" stale в Acceptance Scenario 1 после Clarifications resolved Q2=A neutral safe-spot и FR-020 закрепил. Читатель видит conflicting status. | В spec.md L105 заменить "(Q2 = TBD)" → "(neutral safe-spot на южном/центральном крае Свалки, per FR-020)". |
| F2 | Inconsistency | MEDIUM | spec.md:FR-093 vs contracts/gar_bes_quest.contract.md §1 vs tasks.md:T016 | spec FR-093 обещает 2 DEV-команды (`give_bes_quest`, `complete_bes_quest`); contract + T016 implement только 1 (`force_complete_quest`). Spec и implementation расходятся в 2 раза по API surface. | Либо (a) расширить T016 + contract §1 — добавить отдельные `give_bes_quest()` и `complete_bes_quest()` (split force-cmd), либо (b) переписать spec FR-093 → "MAY поддерживать DEV-команду `force_complete_quest` за DEV_MODE гейтом". |
| C2 | Coverage Gap | MEDIUM | spec.md:SC-090 vs tasks.md T018 (≤1h) + T023 (smoke check) | SC-090 = "За 2h полного гэмплея с активным F6 — 0 crashes / soft-locks". Ни один task explicitly schedules 2h burn-in playtest. T018 caps ≤1h, T023 = smoke check. Acceptance Sign-off (quickstart §7) включает SC-090 checkbox без покрытия. | Расширить T018 budget до 2h в polish phase (либо отдельная задача T024b [E2E] "2h burn-in playtest for SC-090") — combined ≥2h continuous gameplay with F6 active. |
| F3 | Inconsistency | LOW | spec.md:FR-001 ("`bandit` ИЛИ `stalker_marginal`") vs research.md:R-1 (resolved `stalker_marginal`, fallback `stalker`) | Spec FR-001 still presents binary choice; research R-1 + data-model I-N2 уже закрепили `stalker_marginal` (+ QS-1 fallback `stalker`). Spec может create reader confusion about scope status. | Tighten spec FR-001 → "F6 MUST создать NPC profile `gar_bes` с `<community>stalker_marginal</community>` (либо fallback `stalker` per QS-1)". |
| U1 | Underspecification | LOW | tasks.md:T005 vs contracts/gar_bes_npc.contract.md §3 (3 smart_terrain options A/B/C) | T005 (QS-2) описание только про "neutral safe-spot coords (gvid + lvid + position)"; не упоминает выбор между Option A (existing slot reuse) / B (new smart_terrain `gar_neutral_trader`) / C (direct spawn). Contract default = B, но T005 не делает explicit decision. | Update T005 description: "...определить точные coords AND выбрать smart_terrain integration approach (Option A reuse / B new / C direct) per contract §3 default B". |
| U2 | Underspecification | LOW | spec.md:FR-032 vs tasks.md (no explicit verification task) | FR-032: "F6 MUST НЕ конфликтовать с F1+F2+F4 story_ids". T009 description claims collision-free, но нет grep-verification task ("grep `200510` или `gar_bes` в `mod_system_storyids.ltx` post-edit"). | Add explicit verification step in T009: "после edit, grep `^gar_bes\|=\s*200510` в `mod_system_storyids.ltx` — verify exactly one entry, no F1/F2/F4 collision". |
| B1 | Ambiguity | LOW | contracts/gar_bes_dialog.contract.md §2 audit checklist (5 phrases listed) vs INV-P1 (≥80% of 10 phrases = 8 phrases minimum) | Audit checklist в контракте перечисляет markers для **5** phrases, но INV-P1 требует **≥8** phrases с markers. T019 task description "минимум 1 marker per phrase из: ...список...". Несоответствие создаёт ambiguity — должны ли auditor проверять 5 checklisted phrases или все 10. | Расширить checklist в contract §2 до 10 phrases (gar_bes_trade_open, gar_bes_quest_what, gar_bes_quest_given_ack, gar_bes_quest_complete, gar_bes_quest_done_ack, gar_bes_quest_already_done тоже включить с markers). |

---

## Coverage Summary

| Requirement Key | Has Task? | Task IDs | Notes |
|-----------------|-----------|----------|-------|
| FR-001 npc-profile-character-desc | ✓ | T010 | Community wording drift (F3 LOW) |
| FR-002 logic-section-walker-smart-terrain | ✓ | T011 + T005 (coords) | OK |
| FR-003 dialog-three-branches | ✓ | T013 + T015 (register) | OK |
| FR-004 trade-inventory-min-8-items | ⚠ partial | T010 (3 supplies only), T013 (action) | **C1 HIGH** — 10-item config gap |
| FR-005 quest-min-one-with-info-portion | ✓ | T013 + T016 + T017 | OK |
| FR-006 auto-spawn-via-anthology-system | ✓ | T010 + T011 | OK |
| FR-020 spawn-neutral-safe-spot | ✓ | T005 + T011 | F1 MEDIUM stale spec text |
| FR-021 no-bandit-faction-conflict | ✓ | T011 (combat_ignore + position) | OK |
| FR-030 invulnerable-dltx-extension | ✓ | T012 | OK |
| FR-031 story-id-200510 | ✓ | T009 | OK |
| FR-032 no-f1-f2-f4-story-id-collision | ⚠ implicit | T009 description claim | **U2 LOW** — no grep verify |
| FR-040 verify-anthology-native-guides | ✓ | T022 | OK |
| FR-041 no-anthology-modifications | ✓ | T022 (diff check) | OK |
| FR-042 optional-integration-test | ✓ | T022 | OK |
| FR-050 russian-blatnoy-style | ✓ | T014 | OK |
| FR-051 min-80pct-blatnoy-markers | ✓ | T014 + T019 | B1 LOW checklist scope |
| FR-052 no-f4-phrase-duplication | ✓ | T020 | OK |
| FR-090 only-z-soc-1.2-dev-scope | ✓ | all tasks (paths) | OK |
| FR-091 dev-mode-debug-wrap | ✓ | T003 + T016 | OK |
| FR-092 no-f0-f4-regression | ✓ | T023 | OK |
| FR-093 dev-commands-give-and-complete | ⚠ partial | T016 (force_complete only) | **F2 MEDIUM** scope mismatch |
| FR-094 fps-min-30 | ✓ | T024 | OK |
| SC-001 bes-findable | ✓ | T018 Scenario A | OK |
| SC-002 trade-8-items-working | ⚠ | T018 Scenario B | Blocked by C1 |
| SC-003 quest-active-pda | ✓ | T018 Scenario C | OK |
| SC-004 quest-complete-info-portion | ✓ | T018 Scenario D | OK |
| SC-005 no-lua-errors-30min | ✓ | T018 (log scrutiny) | OK |
| SC-010 blatnoy-style-audit | ✓ | T019 + T021 | OK |
| SC-011 no-f4-phrase-dups | ✓ | T020 + T021 | OK |
| SC-020 cordon-garbage-travel | ✓ | T022 Scenario A | OK |
| SC-021 anthology-blockers-active | ✓ | T022 Scenario B | OK |
| SC-090 2h-playtest-no-crashes | ⚠ | T018 ≤1h + T023 smoke | **C2 MEDIUM** — no 2h burn-in |
| SC-091 f0-f4-no-regression | ✓ | T023 | OK |
| SC-092 fps-30-maintained | ✓ | T024 | OK |
| EC-1 bes-invulnerable-pre-quest | ✓ | T018 Scenario F | OK |
| EC-2 bes-mortal-post-quest | ✓ | T018 Scenario F | OK |
| EC-3 insufficient-money | — implicit | engine-standard | Not blocking |
| EC-4 pda-hints | ✓ | T017 (descr) | OK |
| EC-5 partial-quest-reject | ✓ | T018 Scenario E | OK |
| EC-6 save-load-during-trade | — implicit | engine-standard | Not blocking |
| EC-7 surrounded-by-bandits | — implicit | invulnerable + combat_ignore | Not blocking |
| EC-8 reachable-any-entry-point | ✓ | T018 (acceptance check) | OK |

**Coverage tally**: 22/22 FRs have ≥1 task (100%); 2 partial (FR-004, FR-093). 12/12 SCs have task; 1 incomplete (SC-090). 5/8 ECs explicitly covered; 3 rely on engine-standard behavior.

---

## Constitution Alignment Issues

**Project constitution v1.4.0** (Principles VI + VII apply, per plan.md §Constitution Check note):

- ✅ **Principle VI (Cross-AI Review Gate)**: tasks.md acknowledges (Phase 5 "/speckit.review pending"). Not violated — gate enforced at `/speckit.implement`.
- ✅ **Principle VII (Artifact Versioning)**: tags `spec/005-guides-fast-travel/v1`, `clarify/005-guides-fast-travel/v1`, `plan/005-guides-fast-travel/v1`, `tasks/005-guides-fast-travel/v1` created (verified via `git tag`).

**Mod constitution `docs/roadmap.md §8`** (8 points, project-internal):

- ✅ §8.1 (Только в Z_SoC_1.2_Dev): All tasks paths under `mods-source/Z_SoC_1.2_Dev/`. FR-090 + FR-041 enforce.
- ✅ §8.2 (Бэкапы вне gamedata): N/A — F6 не создаёт `.backup`.
- ✅ §8.3 (DEV_MODE флаг): T003 adds `DEV_F6_VERBOSE`; T016 wraps все debug prints.
- ✅ §8.4 (Спавн через лор): NPC через character_desc + smart_terrain (Anthology native pattern); quest item spawn через standard mechanics.
- ✅ §8.5 (Один speckit = один worktree): branch `005-guides-fast-travel`.
- ✅ §8.6 (Тестирование = новая игра): quickstart §0 specifies; T018 + T022 use new game.
- ✅ §8.7 (Логи >>> предположения): T004..T007 quick-scans (verify vs assume); SC-005 enforces 0 lua errors.
- ✅ §8.8 (Мокапы — закон): N/A — F6 не UI.

**Zero constitution violations.** No CRITICAL findings from this section.

---

## Unmapped Tasks

(Tasks without clear requirement mapping — empty section means all tasks tied to FR/SC/process need.)

- All 25 tasks (T001..T025) map to at least one FR, SC, EC, or process need (pre-flight, sign-off, docs). No truly orphan tasks.

---

## Agent Routing Validation

| Check | Status | Notes |
|-------|--------|-------|
| Every task has `[AGENT]` tag | ✅ | All 25 tasks tagged |
| Agent ↔ file path consistency | ✅ | [BE] for `.script` (T016), [GAME] for XML/LTX/DLTX (T009-T015, T017, T019-T020), [E2E] for playtest (T018, T021-T023), [PERF] for FPS (T024), [DOC] for docs (T008, T025), [SETUP] for scaffolding (T001-T003) |
| Story labels correct | ✅ | Phase 1 + Phase 2 + Phase 5 no story label; Phase 3 all `[US1]`; Phase 4 all `[US2]` |
| Dependency Graph present | ✅ | Section present, 14 dep lines |
| Dependency syntax (only → and +) | ✅ | No chained arrows on single line |
| All task IDs in deps exist | ✅ | T001..T025 all referenced |
| No circular dependencies | ✅ | Topological order valid |
| Parallel Lanes table | ✅ | 11 lanes |
| Agent Summary table | ✅ | 6 agents listed |
| Lane ↔ agent tag match | ✅ | Consistent |
| `[E2E]` depends on impl (not vice versa) | ✅ | T018 ← (T010+T011+T012+T013+T014+T015+T016+T017); T021 ← T019+T020 |
| Shared file conflicts | ✅ | `mod_system_storyids.ltx` (T009 only), `system.ltx`/`mod_system_dialogs.ltx` (T015 only), `valera_config.script` (T003 only) — all single-writer |

**Zero agent-routing issues.**

---

## Metrics

- Total Requirements (FRs): 22
- Total Success Criteria (SCs): 12
- Total Edge Cases (ECs): 8
- Total Tasks: 25
- Coverage % (FRs with ≥1 task): 100% (22/22), with 2 partials (FR-004, FR-093)
- Coverage % (SCs with task): 100% (12/12), with 1 incomplete (SC-090)
- Coverage % (ECs explicit): 62.5% (5/8); 3 rely on engine-standard (EC-3, EC-6, EC-7)
- Ambiguity count: 1 (B1)
- Duplication count: 0
- Inconsistency count: 3 (F1, F2, F3)
- Underspecification count: 2 (U1, U2)
- Coverage Gap count: 2 (C1, C2)
- CRITICAL count: 0
- HIGH count: 1
- MEDIUM count: 3
- LOW count: 4

---

## VERDICT (superseded by KILL 2026-05-20)

```yaml
verdict: OVERRIDDEN
override_reason: "F6 feature KILLED 2026-05-20 — Anthology 2.0 уже содержит 'Бес' полноценно as gar_hellcar (25 файлов реализуют). F6 spec premise empirically FALSE. All previous findings (C1/F1/F2/C2/F3/U1/U2/B1 + GLM + Gemini + Gemini-PR9 — total ~22 findings across 3 review rounds) moot — implementation never happens. See spec.md §0.5 KILL RATIONALE."
reviewer: analyze
reviewed_at: 2026-05-19T20:57:00+03:00
commit: 26ac68fae8a5e4850a476e08eb41c76fa29f5e4e
critical_count: 0
high_count: 1
medium_count: 3
low_count: 4
killed_at: 2026-05-20T08:40:00+03:00
```

**Original rationale** (preserved для historical record): 1 HIGH finding (C1 — 10-item trade inventory coverage gap blocks SC-002 acceptance) + 3 MEDIUM (stale Q2 text, DEV-cmd API mismatch, missing 2h burn-in task). Zero CRITICAL. Per heuristic: `MEDIUM` verdict.

**Kill supersedes**: After spec/plan/tasks/contracts editing rounds (12 analyze findings → 14 review findings GLM+Gemini → 4 PR #9 line comments → all fixed), user request 2026-05-20 ~08:30 GMT+3 prompted empirical filesystem grep of Anthology 2.0 mod pack. Discovery: "Бес" exists as `gar_hellcar` (different internal name, identical display name "Бес" via cp1251 localization). Original feature scope already fulfilled by Anthology native + previously-confirmed `tasks_guide.script` (travel system). Feature redundant. Per Constitution Principle VII (Artifact Versioning) — all artifacts preserved via git tags, but no further work performed. See [spec.md §0.5 KILL RATIONALE](../spec.md#05-kill-rationale-2026-05-20) для full evidence chain.
