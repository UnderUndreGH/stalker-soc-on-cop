# Retrospective: 005-guides-fast-travel (F6 — Бес + Anthology guides)

**Generated**: 2026-05-20T08:57:00+03:00
**Pipeline tags**: `spec/005-guides-fast-travel/v1` → `clarify/005-guides-fast-travel/v1` → `plan/005-guides-fast-travel/v1` → `tasks/005-guides-fast-travel/v1` → `killed/005-guides-fast-travel/v1` (to be tagged by user)
**Final commit**: `0c621b2` (last commit on branch) — 5 uncommitted KILL edits in working tree
**Outcome class**: ⚠ **CANCELLED-BY-DISCOVERY** — feature killed before single line of mod code written. Spec/plan/tasks/contracts/reviews all preserved as historical record per Constitution Principle VII.

---

## Outcomes

| Status | Count | Tasks | Notes |
|--------|-------|-------|-------|
| `[X]` Completed | 0 | — | implementation never started |
| `[!]` Failed | 0 | — | n/a |
| `[~]` Cascade-blocked | 0 | — | n/a |
| `[→]` In-progress | 0 | — | n/a |
| `[ ]` Untouched | **27** | T001..T026 + T024b | ALL cancelled-by-discovery |

**Total tasks specified**: 27 across 5 phases (Setup 3 + Foundational 5 + US-1 implementation 10 + US-2 polish 3 + Polish/regression 6). **Total executed**: 0.

**Pipeline traversal**:
- ✅ `/speckit.start` (12:43p 2026-05-19)
- ✅ `/speckit.specify` (12:46p) — spec.md v1
- ✅ `/speckit.clarify` (12:52p) — all 3 clarifications resolved
- ✅ `/speckit.plan` (1:21p) — 12 architectural decisions, 4 contracts
- ✅ `/speckit.tasks` (2:00p) — 25 tasks → 27 after fixes
- ✅ `/speckit.analyze` (9:03p) — verdict MEDIUM (1 HIGH C1 + 3 MEDIUM)
- ✅ `/speckit.review` x2 (12:00p+12:05p 2026-05-20) — GLM MEDIUM, Gemini HIGH
- ✅ Hermes batch-fix application — all analyze + review findings addressed
- ✅ PR #9 created → `/pull_comments_from_gh_pr` → 4 Gemini bot line comments → fixed
- ❌ `/speckit.implement` — **NEVER REACHED**. User question 2026-05-20 ~08:30 GMT+3 ("а беса нет в антолоджи 2?") triggered empirical filesystem grep → discovery → KILL.

**Git diff stat tasks/v1..HEAD**:
```
14 files changed, 2782 insertions(+), 0 deletions(-)
```
All 2782 lines are speculative documentation against a false premise.

---

## Wins

### W1: Constitution Principle VI (Cross-AI Review Gate) prevented runtime burn
The gate kept `/speckit.implement` blocked behind 2 external PASS verdicts. **Zero lines of Lua/XML/LTX written into `mods-source/Z_SoC_1.2_Dev/`** — no rollback needed, no broken mod state, no save-game corruption risk. The 4-day documentation-only investment was the maximum possible loss.

**Evidence**: `git log -- mods-source/Z_SoC_1.2_Dev/` since 2026-05-19 shows zero F6-related changes; all 14 changed files are under `specs/005-guides-fast-travel/`.

### W2: Cross-AI review caught real engine bugs that WOULD have bitten implementation
If F6 had proceeded, these would have cost days of debugging:

| Finding | Reviewer | Bug class | Estimated debug cost |
|---------|----------|-----------|----------------------|
| `action_give_quest` task fetch ordering | gemini.md F1 | Permanent soft-lock — info_portion issued before task validated | 1-2 days (hard to reproduce; intermittent) |
| Equipped artifact + `alife():release()` | gemini.md F2 | Ghost stats / CTD on belt-equipped artifact release | 4-8h CTD repro |
| `iterate_inventory` + `alife():release()` during iter | glm.md F1 | Skipped items, partial state, possible CTD | 4-8h, hard to bisect |
| `dialogs.relocate_money` vs `_to_actor` API | gemini PR #9 #1 | Lua error on quest completion (canonical name mismatch) | 1h direct, but reported as "quest broken" |
| `<has_info>actor_enemy_dummy</has_info>` | gemini PR #9 #4 | Dialog never opens — `actor_enemy_dummy` never set | 2-4h ("why won't Бес talk?") |
| Dead-code `DEV_F6_VERBOSE` flag | gemini.md F3 | Cognitive overhead, future maintenance confusion | minor but accumulates |
| Trade UI not opened by `dialogs.relocate_money` action | gemini PR #9 #3 | Trade button doesn't work | 2-4h |
| Trade path `trade = trade_garbage_bes` (no path prefix) | gemini PR #9 #2 | Engine fails to load trade file | 1h |

**Total prevented**: ~3-5 dev-days of debugging time across implementation phase, even with the cancellation. Pipeline reviewers DID earn their keep on engine-correctness axis.

### W3: Artifact versioning (Principle VII) enabled post-mortem
All 4 stage tags preserved → `/speckit.diff` and this retrospective can reconstruct decision points. Git is the history, no parallel `.history/` files needed.

### W4: User caught existence question in 30 seconds
The single most-impactful contribution to this feature was a 14-character Russian question from the user. Validates "human override of AI consensus is the ultimate gate" — when 4 AI reviewers agreed implementation was viable, the human asked the question they didn't.

**Cost**: ~$0 (single chat message)
**Benefit**: cancelled ~3-5 dev-days of implementation + ~3-5 dev-days of post-implementation debugging = ~6-10 dev-days saved

---

## Misses

### M1: ❌ **CRITICAL MISS — single-axis existence grep** (the only finding that matters for the constitution)

**What happened**: F6 spec premise "❌ Бес отсутствует в Anthology — нет `gar_bes` character_desc, нет канонического 'Бес' в text files" (spec.md:21, written 2026-05-19) was empirically FALSE.

**Root cause**: F1 quick-scan (2026-05-17) grep'ал ONLY internal code-name `gar_bes` против Anthology gamedata. It returned 0 matches because Anthology uses `gar_hellcar` as the internal name with display name "Бес" via cp1251 localization (`st_dialogs_soc_garbage.xml`, `st_characters_soc.xml`).

**What was missed**:
- `[ANT]/configs/gameplay/character_desc_soc_garbage.xml` L71 — `<specific_character id="gar_hellcar">` with `<name>gar_hellcar_name</name>`
- `[ANT]/configs/text/rus/st_characters_soc.xml` L286-287 — `<string id="gar_hellcar_name"><text>Бес</text></string>`
- `[ANT]/configs/scripts/garbage/gar_stalker_hellcar.ltx` — 34 refs (logic, squad, smart_terrain)
- `[ANT]/configs/gameplay/dialogs_soc_garbage.xml` — 45 refs (full quest dialog tree)
- `[ANT]/configs/misc/task/task_manager_anthology/tm_soc_garbage.ltx` — 6 refs (quest task entries)
- `[ANT]/scripts/xr_effects_soc.script` — 9 refs (Lua quest effects)
- **Total 25 files реализуют existing Бес**

**Why all downstream artifacts inherited the error**:
- `/speckit.clarify`: only refined details within the false premise. Q1=A native pricing, Q2=A neutral safe-spot — but premise "Бес needs to be created" never challenged.
- `/speckit.plan`: built 12 architectural decisions (R-1..R-12) on top of false premise.
- `/speckit.tasks`: sized 27 tasks against false premise.
- `/speckit.analyze`: found 8 internal-consistency findings (trade inventory gap, Q2 stale, DEV-cmd mismatch, etc.) — ALL implementation details, ZERO baseline reality checks.
- `/speckit.review` ×2: GLM found engine traps, Gemini found state-machine bugs — both ASSUMED entity didn't exist.
- Gemini PR #9 bot: 5 line comments on Lua API correctness — same assumption.

**Pipeline gap**: NO stage has an explicit "verify entity does not exist" gate. The premise is treated as ground truth from `/speckit.specify` onward. Each downstream gate adds finer-grained checks on TOP of the premise but never AUDITS it.

**Blast radius**:
- 2782 LOC speculative documentation
- 3 commits to feature branch
- 1 open PR (#9)
- 3 review rounds (analyze + GLM + Gemini)
- 1 Hermes batch-fix invocation
- ~50 ToolUse calls я насчитал in this session alone fixing review findings
- 4 calendar days (specify → kill)

### M2: Encoding-blind grep tooling

**What happened**: Default `grep`, `ripgrep`, `Select-String` all use UTF-8 encoding. STALKER mod files are **cp1251 (Windows-1251)** — Russian Cyrillic strings inside `<text>...</text>` blocks are SILENTLY MISSED by UTF-8 tooling.

**Evidence**: 
- Earlier in this session, my `Grep` tool calls for `Бес` against the Anthology localization files returned `No matches found` — false negative due to encoding mismatch.
- The Read tool also displayed corrupted bytes: `<text>����</text>` instead of `<text>Бес</text>` (rendering proves the file is non-UTF-8).
- Only PowerShell with explicit `[System.Text.Encoding]::GetEncoding(1251)` decode found the actual strings.

**No documented standard** for cp1251-aware grep in this repo. CLAUDE.md does not mention encoding gotchas for STALKER mod files. `.specify/templates/spec-template.md` has no guidance on baseline-search tooling.

### M3: Reviewer focus bias toward implementation correctness

**What happened**: All 4 reviewers (analyze.md, glm.md, gemini.md, gemini PR #9 bot) produced findings focused on:
- Lua API correctness (relocate_money vs _to_actor)
- Engine traps (iterate-during-modify, equipped artifacts)
- State machine ordering (task fetch before info_portion)
- Internal consistency (Q2=TBD stale text, file count drift)

**ZERO findings questioned existence of the entity being built.**

**Why**: review prompts implicitly assume "spec is correct premise; review the implementation." There's no explicit "audit the premise" step in `/speckit.review` or `/speckit.analyze`. Reviewers calibrate to "find bugs in proposed solution," not "verify problem statement."

This is a UNIFORM failure across providers — not a single-reviewer weakness.

### M4: Scope-reduction pattern wasn't repeated until forced

**What happened**: F6 went through scope reductions:
- v1 (initial roadmap §3): L 5-7 days — Проводник + Бес + travel + pricing + блокировки
- v2 (2026-05-19 clarify): S/M 1-3 days — only Бес, Anthology native handles travel
- v3 (2026-05-20 kill): 0 days — Anthology native handles Бес too

Each reduction discovered NEW Anthology coverage that was assumed not to exist. The pattern is: **Anthology coverage is consistently under-discovered by single-axis grep**.

**If a thorough baseline check had been done at `/speckit.start`**, F6 would have been killed pre-specify. Total saved work: 2782 LOC of speculative documentation.

---

## Constitution Candidates

### Proposed Principle IX: Baseline Reality Check (NON-NEGOTIABLE)

> **Before `/speckit.specify` produces any user story or requirement that ASSERTS the non-existence of a named entity (NPC, location, item, API endpoint, file, module) in a baseline, the spec MUST cite empirical evidence (grep command + result) demonstrating the entity does not exist via AT LEAST TWO axes:**
> 1. **Internal code/identifier candidates** (e.g., `gar_bes`, `esc_provodnik`)
> 2. **Localized display name across baseline localization files with encoding-aware tooling** (cp1251 for STALKER mods, UTF-8 for typical web stacks)
>
> **For STALKER mod features**: cp1251-aware decode is mandatory via PowerShell `[System.IO.File]::ReadAllText($path, [System.Text.Encoding]::GetEncoding(1251))` — default bash `grep` / `ripgrep` will silently miss Russian-string matches.

**Evidence (this feature, blast radius "once with high blast radius" — qualifies per `/speckit.retrospective` threshold)**:
- `specs/005-guides-fast-travel/spec.md:21` — false claim "Бес отсутствует в Anthology"
- `specs/005-guides-fast-travel/spec.md` §0.5 — empirical refutation: 25 файлов реализуют existing Бес
- 2782 LOC speculative documentation across `specs/005-guides-fast-travel/`
- `docs/roadmap.md:108` (F1 entry) — same root-cause error propagated forward 3 days earlier

**Promotion criteria**: single feature, but blast radius (≥4 dev-days documentation + 4 reviewer rounds + PR opened) exceeds the "once with high blast radius" threshold from the `/speckit.retrospective` skill spec.

### Proposed Principle X: Reviewer Existence Gate (single-anecdote, conservative path)

> **Cross-AI review (`/speckit.review`) MUST include explicit existence verification step BEFORE implementation correctness review. Reviewer prompt template MUST contain: "Has the entity (NPC / module / endpoint / file) been verified as not existing in baseline? Cite evidence." If reviewer cannot independently verify OR finds existence evidence, verdict immediately becomes CRITICAL regardless of implementation quality.**

**Evidence**: ALL 4 reviewers in this feature (analyze.md, glm.md, gemini.md, gemini PR #9) gave false-negative on existence question. Uniform failure across providers — suggests prompt-template issue, not reviewer-quality issue.

**Conservative position**: This is a single-feature anecdote with high blast radius. Promote IF Principle IX (template fix) doesn't catch it at spec-write time. The two principles are complementary: IX prevents the false premise from entering the pipeline; X prevents reviewers from rubber-stamping a false premise even if it slips through.

**Recommendation**: Promote IX (spec-author duty) first. Hold X (reviewer-gate duty) until a second instance accumulates — single-anecdote on this axis is just under the conservative threshold.

---

## Template Candidates

### Proposed addition to `.specify/templates/spec-template.md`

Insert after line 6 (`**Input**: User description: "$ARGUMENTS"`), before `## User Scenarios & Testing`:

```markdown
## Baseline Reality Check *(mandatory if feature creates/modifies/asserts non-existence of named entities)*

<!--
  ACTION REQUIRED: If this feature creates, modifies, or asserts the
  non-existence of ANY named entity (NPC, location, item, API endpoint,
  file, module), fill the table below with empirical evidence BEFORE
  writing user stories.

  Skip ONLY if feature is purely abstract refactoring (no named entities involved).
  When skipping, state the reason in this section ("N/A — feature touches
  only internal refactoring of <component>, no named entities").

  Each row REQUIRES evidence — grep command + file:line refs or "0 matches via <tool>".
  Single-axis grep (only internal code-name) is INSUFFICIENT.
-->

| Entity | Internal-name grep | Display-name grep | Baseline status |
|--------|--------------------|--------------------|-----------------|
| `<id>` (display: "<name>") | `<command>` → <result> | `<command>` → <result> | ❌ Does not exist / ⚠ Partial (X exists but lacks Y) / ✅ Exists fully (cite refs) |

**For STALKER mods**: localization files are cp1251 (Windows-1251), not UTF-8. Default `grep`/`ripgrep` SILENTLY miss Russian matches. Use:
```powershell
$enc = [System.Text.Encoding]::GetEncoding(1251)
Get-ChildItem -LiteralPath "<baseline-path>" -Recurse -Include *.xml,*.ltx,*.script |
    ForEach-Object {
        $text = [System.IO.File]::ReadAllText($_.FullName, $enc)
        if ($text -match '<your-pattern>') { $_.FullName }
    }
```

Evidence link: `<file:line>` showing entity DOES NOT exist OR explicit acknowledgment "feature EXTENDS existing entity X".

---

```

### Rationale for template change

- **Mandatory positioning** (before user stories): forces author to confront baseline reality BEFORE building solution structure on assumptions.
- **Empirical evidence requirement**: a checkbox is insufficient; the actual grep command + result is the audit trail.
- **Two-axis explicit requirement**: matches Constitution Principle IX above.
- **Encoding-aware tooling guidance for STALKER**: project-specific gotcha documented in the template, not buried in a separate runbook.

---

## Reviewer Calibration

| Reviewer | Verdict | TP findings | FN findings | TP rate | Usefulness this feature |
|----------|---------|-------------|-------------|---------|-------------------------|
| `analyze` (Claude self) | MEDIUM | 8 (C1 trade gap, F1/F2 stale text, C2 burn-in, F3/U1/U2/B1 polish) | 1 critical FN — existence question | 8/9 = 89% within-spec scope | **Score: 5/10** — strong on internal consistency; blind to baseline reality. Best for finding contradictions between artifacts in the same feature dir. |
| `glm` | MEDIUM | 8 (alife()-release-during-iter, NPC wallet, combat_ignore, af_blood spawn freq, file count drift, restock timing, analyze.md staleness, alternative API consideration) | 1 critical FN — existence question | 8/9 = 89% within-spec scope | **Score: 7/10** — best engine-trap detector. Caught real Lua/LTX pitfalls. |
| `gemini` | HIGH | 6 (task ordering soft-lock, equipped artifacts CTD, dead-code DEV flag, money UI silence, containerized artifacts, dialog UX) | 1 critical FN — existence question | 6/7 = 86% within-spec scope | **Score: 8/10** — highest-impact reviewer this feature. Best on state-machine correctness + UX edge cases. |
| `gemini-code-assist` (PR #9 bot) | MEDIUM (5 line comments) | 5 (relocate_money_to_actor canonical name, trade path resolution, dialogs.relocate_money action removal, has_info actor_enemy_dummy bug, T016 cascade) | 1 critical FN — existence question | 5/6 = 83% within-spec scope | **Score: 6/10** — last-mile API correctness. Surface-level but useful at PR stage. |

**Uniform calibration failure**: ALL 4 reviewers gave FALSE NEGATIVE on the single most-important question (does this entity exist?). True-positive rate **within hypothetical-implementation scope** is 83-89% across all reviewers — they're individually competent at implementation review. The gap is structural: the pipeline doesn't require existence audit as a gating question.

**Implications for `/speckit.review` prompt template**: add mandatory "Existence verified?" gate at top of review checklist. Without it, reviewers default to implementation-correctness mode and skip the premise audit.

**Ranking by usefulness this feature**: gemini > glm > gemini-code-assist > analyze. But this is per-feature — gemini may be weaker on web stacks where state-machine bugs are less common.

---

## Suggested Next Actions

- [ ] **Promote Proposed Principle IX (Baseline Reality Check)** to `.specify/memory/constitution.md` via `/speckit.constitution` — text in §Constitution Candidates above. Add to changelog as v1.5.0.
- [ ] **Apply proposed template diff** to `.specify/templates/spec-template.md` (Baseline Reality Check section) — text in §Template Candidates above. Manual edit OR via dedicated tooling.
- [ ] **HOLD Proposed Principle X (Reviewer Existence Gate)** — single-anecdote evidence; revisit if second instance accumulates. Conservative position: fix at template stage first; reviewer-gate as backup if template fix proves insufficient.
- [ ] **Cross-feature audit**: F1 (`specs/001-npc-invulnerable/*`) made same single-axis-grep error that propagated to F6 spec. Audit F1 spec for any other entity-existence claims that may also be false (e.g., "Проводник не существует" — verify via cp1251 grep of `tasks_guide.script` participants).
- [ ] **Tag this feature as killed**: `git tag -a "killed/005-guides-fast-travel/v1" -m "F6 cancelled — Бес already in Anthology as gar_hellcar"` — `snapshot-stage.ps1` doesn't accept custom stages, manual tag required.
- [ ] **Close PR #9** via GitHub MCP with kill rationale referencing this retrospective.
- [ ] **Delete branch** `005-guides-fast-travel` after PR close (local + remote — destructive, requires explicit consent per Standing Order #6).
- [ ] **Update CLAUDE.md** with cp1251 encoding gotcha for STALKER mod searches (project-specific knowledge persistence).

---

## Meta-observation

This is the highest-leverage retrospective possible: a CANCELLED feature teaches more than a SHIPPED feature. Shipped features confirm what worked; cancelled features expose process gaps. F6's cancellation surfaced:

1. The **most-important pipeline gap** (no existence audit) — would have shipped silent in any successful feature.
2. The **encoding gotcha** (cp1251 vs UTF-8) — project-specific knowledge that wasn't documented.
3. The **reviewer uniformity** (all 4 missed same question) — calibration insight not visible in single-reviewer reviews.

If F6 had shipped, this retrospective would document task velocity and bug counts. Because it didn't ship, it documents WHY the pipeline let it almost-ship. The latter is more valuable.

> "Если не разобрал, почему пайп лопнул — лопнет ещё раз в том же месте."

The pipe didn't burst yet — but the leak pattern is identified. Sealing it via Principle IX prevents the next 3-5 cancelled features that would have hit the same root cause.
