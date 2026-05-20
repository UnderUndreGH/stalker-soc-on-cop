# Contract: gar_bes Invulnerable Extension (F1 DLTX pattern)

**Feature**: F6 v2 (US-1)
**File** (NEW): `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/garbage/mod_gar_bes.ltx`
**Mod_system_storyids extension**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/mod_system_storyids.ltx` (EDIT)

---

## §1. DLTX patch (F1 pattern reuse)

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/garbage/mod_gar_bes.ltx
; F6 invulnerable extension — Бес mortal-after-quest pattern
; Mirror F4 / F1 invulnerable pattern: invulnerable=true ДО завершения quest,
; false ПОСЛЕ выдачи bes_quest_done info_portion.

![logic@gar_bes]
invulnerable = {+bes_quest_done} false, true
```

**OR-семантика** (как F1/F4):

- `{+bes_quest_done}` info active → `invulnerable = false` (mortal)
- otherwise → `invulnerable = true` (immortal, default)

**Invariants**:

- INV-I1: DLTX `!` prefix overrides base `[logic@gar_bes]` from `gar_bes.ltx` — clean override.
- INV-I2: `bes_quest_done` issued ОДНОКРАТНО через `action_complete_quest` в `gar_bes_quest.script`.
- INV-I3: Until quest completion, **NO weapon/explosion damage** can kill Бес (engine-enforced through invulnerable=true).
- INV-I4: AFTER quest completion, Бес обычный mortal — игрок может убить если хочет (EC-2 acceptance).
- INV-I5: DLTX load order — наш `Z_*` префикс mod loads last → final override.

---

## §2. Story_id extension

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/mod_system_storyids.ltx
; EDIT — добавить Section E ниже Section D Reserved

; ====================================================================
; Section E: F6 NPCs (added 2026-05-19 by F6 v2)
; ====================================================================

gar_bes                    = 200510   ; Бес — трейдер на Свалке (F6 US-1)
```

**Position в файле**: после Section D (Reserved) entries, before EOF.

**Invariants**:

- INV-ID1: Numeric ID `200510` в reserved F4 range `200000..299999` (Section A-D = 200000-200499; Section E = 200500-200600 reserved для F6).
- INV-ID2: `gar_bes` (string) → `200510` (numeric) — both addressable через `xr_logic.story_obj_by_id(200510)` or `xr_logic.story_obj_by_id("gar_bes")` (engine auto-resolves).
- INV-ID3: F1/F2 NPC story_ids — string-based (esc_shustryi, esc_tolik) — NO collision.
- INV-ID4: F4 entries — string-named но numeric range 200000-200299 — NO collision с 200510.

---

## §3. Cross-references

| Spec FR | Contract section |
|---------|------------------|
| FR-030 (invulnerable DLTX) | §1 |
| FR-031 (story_id 200510) | §2 |
| FR-032 (no F1/F2/F4 collision) | §2 INV-ID3, INV-ID4 |
| EC-1 (invulnerable до quest done) | §1 INV-I3 |
| EC-2 (mortal post-quest) | §1 INV-I4 |

---

## §4. Verification approach

В quickstart §3 playtest:

1. Новая игра → дойти до Свалки → найти Бес.
2. **Try kill before quest** → Бес жив (INV-I3).
3. Give quest → принести 3 af_blood → complete quest.
4. **Try kill after quest done** → Бес умирает (INV-I4).
5. Verify через `dump_story_ids` (DEV cmd) — `gar_bes = 200510` listed (INV-ID2).

---

## §5. Anti-pattern guards

DLTX `!` override — clean replace, не append. Если Anthology случайно добавит `[logic@gar_bes]` секцию (unlikely, новый NPC), наш override wins:

- **Anomaly mod load order**: alphabetical → `Z_SoC_1.2_Dev` loads after `[ANT]` → последний override.
- **Constitution мода §8 п.1**: no edits в `[ANT]` базе — соответствует.

Quick-scan QS-5 verifies нет existing `[logic@gar_bes]` секция в Anthology (expected: absent since gar_bes — наш NPC).
