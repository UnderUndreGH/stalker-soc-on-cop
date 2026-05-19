# Contract: mod_system_storyids.ltx (Story ID Migration via DLTX)

**Feature**: F4 (US-6)
**File**: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/mod_system_storyids.ltx` (NEW)

**Resolved Gemini-F1 / GLM-F3 (2026-05-19)**: Anomaly X-Ray engine **не auto-discovers** standalone `.ltx` files в `gamedata/configs/` — секция `[story_ids]` читается через `system.ltx` includes. Standalone `soc_compat_story_ids.ltx` (старая версия) engine бы проигнорировал → `xr_logic.story_obj_by_id(soc_strelok)` всегда возвращал бы nil → soft-lock. Switched to **DLTX-pattern** через `mod_system_*.ltx` prefix + `![story_ids]` section override — engine auto-merges DLTX-patches в global `[story_ids]` namespace без необходимости `system.ltx` includes.

---

## §1. File structure (DLTX-format)

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/mod_system_storyids.ltx
; F4 story_id migration table via DLTX override pattern
;
; Reserved range: 200000..299999 (mod-specific, не пересекается с Anthology/Anomaly native)
; Pattern: <readable_name> = <numeric_id>
;
; DLTX-механика: `!` prefix в section name делает override-merge с base [story_ids]
; section (определённой в `system.ltx` через standard includes). Anomaly engine
; auto-merges все mod_*.ltx с DLTX-syntax при загрузке config tree.
;
; F1/F2/F3a story_ids живут в string-namespace (esc_shustryi, esc_tolik и т.д.) — не конфликтуют.

![story_ids]

; ====================================================================
; Section A: Сюжетные NPC ТЧ-канона
; ====================================================================

; Stride 10 between entries — allows insertion without renumbering

soc_strelok                = 200000   ; ТЧ Strelok (Стрелок); cutscene на X10
soc_doctor                 = 200010   ; ТЧ Doctor; Янтарь, lab
soc_ghost                  = 200020   ; ТЧ Ghost (Призрак); X18 quest
soc_fang                   = 200030   ; ТЧ Fang (Клык); side quest
soc_kruglov               = 200040   ; ТЧ Kruglov; Янтарь, side quest

; ====================================================================
; Section B: Quest items (ТЧ-сюжетные)
; ====================================================================

soc_strelok_pda            = 200100   ; PDA Стрелка (US-1 critical path item)
soc_kruglov_documents      = 200110   ; Документы Круглова
soc_x18_documents          = 200120   ; X18 артефакты-документы
soc_x16_documents          = 200130   ; X16 artifacts
soc_decoder                = 200140   ; Decoder Outfit/чип (X10 quest)

; ====================================================================
; Section C: Cutscene triggers / anchor points
; ====================================================================

soc_x10_cutscene_anchor    = 200200   ; X10 Strelok cutscene anchor (level vertex / NPC trigger)
soc_sarcophagus_endings    = 200210   ; Финальная точка endings dispatcher
soc_cnpp_final             = 200220   ; ЧАЭС final cutscene anchor

; ====================================================================
; Section D: Misc (deprecated entries, не используются в v1.0, reserved для v1.1)
; ====================================================================

soc_guide                  = 200900   ; Гид/Проводник — moved to F6 (создание Беса)
soc_reserved_300           = 200300   ; reserved для future quests
soc_reserved_400           = 200400   ; reserved
```

---

## §2. Engine integration (DLTX auto-merge)

ТЧ-скрипты обращаются к этим IDs через `xr_logic.story_obj_by_id(<numeric_id>)`:

```lua
local strelok = xr_logic.story_obj_by_id(200000)
if strelok then
    -- ...
end
```

Это standard X-Ray API, работает в Anomaly 1.5.3.

**Engine loading (DLTX auto-merge)**: file `mod_system_storyids.ltx` обнаруживается engine'ом автоматически при scan'е `gamedata/configs/*.ltx` благодаря **DLTX prefix `mod_*`**. Секция `![story_ids]` (с `!` prefix) override-мерджится с base `[story_ids]` section в `system.ltx` инклюдах. Никаких manual `ini_file()` вызовов или ручной регистрации не требуется — engine делает это transparently.

**No-manual-load**: соответственно, **TBD из plan.md** (опциональный `system.ltx` edit) — **NOT NEEDED** при DLTX-pattern. Этот finding закрыт автоматически через DLTX auto-merge.

```lua
-- Lua-side usage остаётся прежним — engine merge invisible:
-- xr_logic.story_obj_by_id(200000) работает прозрачно после auto-merge.
```

---

## §3. Collision detection (DEV-cmd)

`dump_story_ids` DEV-команда выводит все active story_id'ы в reserved range — проверка коллизий с Anthology.

См. [dev_commands.contract.md §1](./dev_commands.contract.md) для full implementation.

```lua
-- Pseudo-code
function dump_story_ids()
    if not valera_config.DEV_MODE then return end
    printf("VALERA SOC_COMPAT story_id audit (range 200000..299999):")
    for id = 200000, 299999 do
        local obj = xr_logic.story_obj_by_id(id)
        if obj then
            printf("  %d: section=%s name=%s", id, obj:section(), obj:name())
        end
    end
    printf("VALERA SOC_COMPAT story_id audit complete.")
end
```

**Acceptable output**: только наши NPC/items (Section A + B + C entries). Если найдено что-то в `200000..200099` (Section A range), что НЕ соответствует нашим entries → коллизия с Anthology → бэкап-план: расширить range до `300000..399999`.

---

## §4. NPC LTX binding

Каждый NPC, требующий story_id, в его logic-секции (в Anthology или нашем DLTX-patch) указывает:

```ini
; Например, mod_x10_strelok.ltx (F4 DLTX-patch):
![logic@x10_strelok]
story_id = 200000   ; soc_strelok

; Или через named binding (если engine поддерживает):
story_id = soc_strelok   ; engine резолвит через story_ids ini
```

**Quick-scan QS-7**: проверить engine support для **named** story_id через ini (vs. только numeric). Если только numeric — используем `200000` напрямую, mapping `soc_strelok = 200000` — для документации/audit.

---

## §5. F1/F2/F3a non-collision (FR-083, SC-091)

F1/F2 (NPC invulnerable) и F3a (HUD) используют **string-based** story_ids — `esc_shustryi`, `esc_tolik`, etc. — не collidируют с numeric range.

**Verification**: после deploy F4 на implement-фазе:

1. Run F2 acceptance scenario (Шустрый migration).
2. Run F1 acceptance scenario (Толик/Фанат/Лис invulnerability).
3. Open log → ensure нет `story_id collision` warnings.
4. Confirm SC-091 ✓.

---

## §6. Migration semantics (save/load)

**Save format**: engine хранит story_id ↔ object mapping в save file (`.scop`). Когда player save'ится — все mapped objects записаны.

**Load behavior**: 

1. Engine читает save, реконструирует objects.
2. story_id reapplied automatically — `xr_logic.story_obj_by_id(<id>)` continues to work.
3. F4 LTX-таблица `mod_system_storyids.ltx` — **static** (DLTX auto-merge при engine startup), не пишется в save. Live даже если save был made до F4 deployment? Нет — save файлы pre-F4 не будут иметь mapped objects в range `200000..299999`. Это означает **F4 НЕ совместима с pre-F4 saves** (A-4 — требуется новая игра).

**Acceptable**: F4 spec phase A-4 явно говорит "сейв-совместимость с ванильным ТЧ не поддерживается". Equivalent применимо к pre-F4 saves в нашем моде.

---

## §7. Invariants

- INV-SI1: `[story_ids]` section — single section в файле; нет дубликатов sections.
- INV-SI2: Каждая `<name> = <id>` line — unique name AND unique id в range.
- INV-SI3: ID range `[200000, 299999]` (FR-081, V-SI1 in data-model).
- INV-SI4: Stride 10 между entries (insertion-friendly).
- INV-SI5: Comments — Russian (constitution мода language).
- INV-SI6: Section labels (A, B, C, D) — для audit readability.
- INV-SI7: `[story_ids]` section — final authority. Если engine native использует тот же ID, наш override срабатывает (через mod load order: `Z_*` last + DLTX `!` prefix).
- INV-SI8 (added Gemini-F1 fix 2026-05-19): Filename **MUST** иметь `mod_*` префикс для DLTX auto-discovery. `soc_compat_story_ids.ltx` (без `mod_` префикса) **не работает** — engine не auto-merges. Renamed to `mod_system_storyids.ltx`.
