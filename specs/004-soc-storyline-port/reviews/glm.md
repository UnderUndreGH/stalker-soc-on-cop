# SpecKit Review: 004-soc-storyline-port

**Reviewer**: glm
**Reviewed at**: 2026-05-19T12:30:00+03:00
**Commit**: 473c41faf44251564cfe25f783f9341fe295594f
**Artifacts reviewed**: spec.md, plan.md, tasks.md, research.md, data-model.md, contracts/* (6 files), quickstart.md

## Summary

Спецификация F4 — одна из наиболее детальных в проекте. Cross-document traceability (FR→SC→Task→Contract) прослеживается на 95%+ . Quick-scan phase (QS-1..QS-8) — правильный подход к валидации допущений до implementation. Главная слабость: **inconsistent error resilience** — soc_compat защищает legacy-код через pcall, но собственный F4 код (endings dispatcher, DEV-команды) не имеет аналогичной защиты. Вторая проблема: несколько implicit assumptions в contracts, которые не покрыты explicit verification tasks.

## Findings

| ID | Severity | Area | Finding | Recommendation |
|---|---|---|---|---|
| F1 | HIGH | Failure modes | `valera_endings.play_ending` (endings.contract.md §3) вызывает `db.actor:give_info_portion(completion_info)` без pcall-обёртки. Если info_portion name не зарегистрирован в engine XML (typo, missing entry), Lua-ошибка propagates → crash. soc_compat применяет `make_safe_shim`/pcall ко всем legacy-функциям (contract §3), но F4 собственный код такой защиты не имеет. Inconsistent resilience. | Обернуть `db.actor:give_info_portion()` и `db.actor:has_info()` вызовы в `valera_endings.script` в pcall. Добавить guard: `if not ini:r_string_ex("info_portions", ending.completion_info) then log warning; return end` (или engine-equivalent check). Mirror `make_safe_shim` pattern из soc_compat для всех F4 modules. |
| F2 | HIGH | Edge case | Ending sequence timing gap: `play_ending` (endings.contract.md §3) использует `CreateTimeEvent(5s)` для delayed game-over. `CreateTimeEvent` timers **не персистят** в X-Ray save format. Если игрок делает manual save в течение 5-секундного окна (между `completion_info` issuance и game-over), а затем загружает этот save — `completion_info` уже set (idempotency guard срабатывает → `play_ending` returns early), но `CreateTimeEvent` timer не восстановлен. Результат: ending отмечен как played, но game-over screen никогда не наступает. Игрок застрял на ЧАЭС без progression и без game-over. Soft-lock. | Добавить `on_game_start` callback в `valera_endings.script`: проверить если ЛЮБОЙ `completion_info` активен → trigger game-over sequence. Либо заменить `CreateTimeEvent` на `level.add_call` с проверкой каждого frame (меньше elegant но persist-safe через on_game_start re-register). Добавить SC: "Save/load during ending sequence completes to game-over in ≤10s after load." |
| F3 | MEDIUM | Logical consistency | plan.md:95 упоминает "1 patch в `system.ltx`" но ни одна задача в tasks.md явно не покрывает это. T012 создаёт `soc_compat_dev.script` и упоминает "xr_effects registration block" но `system.ltx` registration для `soc_compat_story_ids.ltx` остаётся TBD. Если engine не auto-loads LTX configs из `gamedata/configs/` (а для `story_ids` секции это likely required), story_id mapping будет silently empty. | Добавить explicit subtask в T026 или T003: "Verify `soc_compat_story_ids.ltx` загружается engine (через `dump_story_ids` DEV command — если 0 results → зарегистрировать в `system.ltx` или load из Lua)." Если auto-load работает — закрыть как verified. |
| F4 | MEDIUM | Hidden assumption | DLTX-patches (`mod_esc_sidorovich.ltx` etc.) предполагают что Anthology defines logic sections с **exact names** `logic@esc_sidorovich`, `logic@gar_barin`, `logic@yan_sakharov`, `logic@yan_doctor`, `logic@x10_strelok`. Если Anthology использует другие section names (например `logic@esc_trader` вместо `logic@esc_sidorovich`), DLTX `![logic@esc_sidorovich]` создаст новую секцию вместо override существующей — NPC останется без invulnerable protection. QS-6 (T005) частично покрывает это, но contract не указывает "verify section name match" как QS-6 output. | Добавить в T005 scope: "grep `![logic@<name>]` section names в `[ANT]/gamedata/configs/scripts/<level>/*.ltx` — verify match с expected DLTX section names." Если mismatch — скорректировать section names в DLTX patches. Document verified names в QS-6 output. |
| F5 | MEDIUM | Missing edge case | FR-002 specifies exact starting inventory {ПМ, 2 магазина 9x18, бинт, аптечка, ПДА} но ни одна задача не проверяет/реализует это. Предположение: Anthology baseline обеспечивает точный набор. Если Anthology даёт другой инвентарь (например, ПБ вместо ПМ, или другие расходники), FR-002 violated но verification отсутствует. | Добавить verification step в T007 (US-1 playtest) или T011 (Cordon test): "Check starting inventory matches FR-002. If mismatch → document as known deviation или adjust via `valera_config.script` spawn override." |
| F6 | MEDIUM | Missing edge case | `on_game_start` в `soc_compat.script` (contract §4) не имеет guard против double-registration. X-Ray engine `g_reload_scripts` console command или script error recovery может trigger `on_game_start` повторно. SHIMS — read-only после первого вызова (INV-SC1) но `_G[name] = wrapped_fn` перезаписывает globals каждый раз. Функционально benign (same function re-assigned) но если между вызовами другой мод установил `_G[name]` — soc_compat молча перезапишет. | Добавить guard: `if _G[shim.name] then log("shim '"..shim.name.."' already registered, skipping") ; goto continue end` перед `_G[name] = ...`. Protect against accidental override. |
| F7 | MEDIUM | Performance & scale | `dump_story_ids` (dev_commands.contract.md §1) итерирует 100K IDs (200000→299999). Contract claims `story_obj_by_id` = O(1) hash lookup, total ~10ms. Но X-Ray engine `xr_logic.story_obj_by_id` — это likely linear scan через alife registry, не hash map. Если O(n) где n = total alife objects (~200-500), total = 100K × 200 × overhead ≈ significant. Даже при DEV-only scope, 100K итераций Lua loop + C API calls может занять 1-5 секунд. | Verify performance claim на implement-фазе. Если >500ms — ограничить range до actual used slots (e.g., 200000→200500 based on LTX entry count) вместо full 100K scan. Или использовать `alife():iterate()` для enumerating только objects с story_id в target range. |
| F8 | LOW | Stakeholder clarity | "Soft-lock" используется 12+ раз в spec.md но нигде не определён. Для non-native tester: "soft-lock" = state where player cannot progress but game doesn't crash. | Добавить one-line definition в spec.md §0 Overview или Glossary: "Soft-lock: game state where player cannot progress further in storyline, but engine continues running (no crash)." |
| F9 | LOW | Stakeholder clarity | spec.md и contracts используют mixed RU/EN terminology: "info_portion", "level_changer", "shim", "story_id" на английском; описания на русском. Для non-Russian-speaking contributors — барьер. | LOW — acceptable для RU-team. Если планируется EN-localisation (roadmap Q10) — добавить EN glossary appendix. |
| F10 | LOW | Polish | tasks.md Phase numbering: Phase 3 (US-1) listed before Phase 4-8 но actually runs after them. "Execution note" explains это, но номерация может запутать sequential reader. | Consider: rename Phase 3 → Phase 10 (or Phase "INTEGRATION") чтобы numeric ordering reflects execution order. LOW — current note sufficient. |

## Alternative approaches considered

1. **Preprocessor вместо runtime shim**: Вместо `soc_compat.script` runtime _G registration — build-time Lua preprocessor который переписывает ТЧ-скрипты Anthology: заменяет `give_info(id)` на `db.actor:give_info_portion(id)` и т.д. **Pros**: zero runtime overhead, no global namespace pollution. **Cons**: violates constitution §8 п.1 (modifies `[ANT]` files directly), requires build pipeline, harder to debug. **Verdict**: current runtime shim approach is correct for this project's constraints. Flagging for awareness only.

2. **Event-driven endings вместо info_portion polling**: Anomaly поддерживает `level.add_call` для frame-by-frame callbacks. Endings dispatcher мог бы register per-ending callbacks вместо polling info_portions on level load. **Pros**: instant reaction, no missed triggers. **Cons**: 7 persistent callbacks per frame — minor overhead, more complex cleanup. **Verdict**: current approach (trigger on level load + force_ending override) is simpler and sufficient. But the `CreateTimeEvent` save-safety issue (F2) might make `level.add_call` preferable for the game-over delay.

3. **Single DLTX file вместо 5**: Один `mod_storyline_npc.ltx` со всеми NPC overrides вместо 5 level-specific файлов. **Pros**: fewer files, simpler audit. **Cons**: higher merge conflict risk, breaks level-directory convention. **Verdict**: current 5-file approach is correct — follows F1/F2 convention.

## VERDICT

```yaml
verdict: MEDIUM
reviewer: glm
reviewed_at: 2026-05-19T12:30:00+03:00
commit: 473c41faf44251564cfe25f783f9341fe295594f
critical_count: 0
high_count: 2
medium_count: 5
low_count: 3
```
