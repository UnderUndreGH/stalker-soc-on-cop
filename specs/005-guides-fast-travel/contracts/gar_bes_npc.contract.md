# Contract: gar_bes NPC (character_desc + logic + smart_terrain binding)

**Feature**: F6 v2 (US-1)
**Files** (NEW):
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/creatures/mod_character_desc_garbage.xml`
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/garbage/gar_bes.ltx`

---

## §1. character_desc XML structure

```xml
<!-- mods-source/Z_SoC_1.2_Dev/gamedata/configs/creatures/mod_character_desc_garbage.xml -->
<!-- F6 DLTX-patch: Бес profile on Свалка -->

<character id="gar_bes">
    <class>gar_bes</class>
    <specific_character>gar_bes</specific_character>
    <community>stalker_marginal</community>  <!-- R-1 fallback `stalker` if QS-1 fails -->
    <name>gar_bes_name</name>
    <bio>gar_bes_bio</bio>
    <terrain_sect>stalker_terrain</terrain_sect>
    <icon>ui_inGame2_Bes</icon>
    <rank>experienced</rank>
    <reputation>0</reputation>
    <money min="5000" max="8000" infinitive="0"/>  <!-- GLM-F2 + Gemini-PR9-#1: min ≥ QUEST_REWARD_RU (4500) so dialogs.relocate_money_to_actor() never partial-pays. infinitive=0 preserves trade-economy balance (finite wallet for player sells) — mirrors Сидорович Anomaly convention; rejected infinitive=1 alternative (breaks economy on sales). -->
    <visual>actors\stalker_neutral\stalker_neutral_1</visual>  <!-- stock Anomaly model -->
    <crouch_type>-1</crouch_type>
    <supplies>
        <!-- Initial inventory; trade inventory via dialog separately -->
        [spawn] \n
        wpn_pm \n
        ammo_9x18_fmj \n
        vodka \n
    </supplies>
    <actor_dialog>gar_bes_main</actor_dialog>
    <!-- ! Optional: dynamic_animations refs to Anomaly defaults -->
</character>
```

**Russian strings** (in `st_dialogs_garbage_bes.xml` or `st_characters_garbage.xml` extension):

```xml
<string id="gar_bes_name">
    <text>Бес</text>
</string>
<string id="gar_bes_bio">
    <text>Мелкий торговец на Свалке. Зашёл в Зону за длинным рублём, но повыше нос задирать нечего. Знающие люди говорят — он перепродаёт артефакты бандитам и сталкерам наобум.</text>
</string>
```

**Invariants**:

- INV-NPC1: `<class>gar_bes</class>` MUST match logic section name `[logic@gar_bes]`.
- INV-NPC2: `<community>stalker_marginal</community>` — fallback `stalker` if QS-1 определит отсутствие.
- INV-NPC3: `<actor_dialog>gar_bes_main</actor_dialog>` MUST match XML id в `dialogs_garbage_bes.xml`.
- INV-NPC4 (GLM-F2 + Gemini-PR9-#1): `<money>` min=5000 max=8000 infinitive=0 — `min ≥ QUEST_REWARD_RU (4500)` guarantees full payment via `dialogs.relocate_money_to_actor(npc, actor, 4500)` без partial-pay risk. Finite (`infinitive=0`) preserves trade economy — rejected alternative `infinitive=1` (breaks balance on player sells). Mirrors Сидорович convention.
- INV-NPC5: `<visual>` MUST be valid stock Anomaly stalker model path (verified via QS-1/QS-2).

---

## §2. LTX logic section

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/garbage/gar_bes.ltx
; F6 NPC logic — Бес на Свалке (neutral safe-spot)

[logic@gar_bes]
active = walker@gar_bes

[walker@gar_bes]
path_walk = gar_bes_walk           ; waypoints в smart_terrain Свалки (QS-2)
path_look = gar_bes_look           ; opt., look-points
meet = meet@gar_bes
combat_ignore_cond = always         ; Бес НЕ участвует в combat (trader behavior)
combat_ignore_keep_when_attacked = true

; Trade enable (engine standard)
gather_items_enabled = false
help_wounded_enabled = false
corpse_detection_enabled = false

[meet@gar_bes]
meet_state = 0 | {=actor_enemy} reject
meet_state_wpn = 0 | {=actor_enemy} reject
meet_dialog = gar_bes_main
abuse = false                         ; Бес не реагирует на bumping
trade_enable = true                   ; Trading enabled
trade        = scripts\garbage\trade_garbage_bes.ltx  ; F6 trade inventory (10 items) — Gemini-PR9-#2: full path from gamedata/configs/ root with backslash X-Ray convention; file at gamedata/configs/scripts/garbage/trade_garbage_bes.ltx (T026)

; Default if Anthology smart_terrain не подхватывает — fallback на dummy
[smart_terrains]
none = true
```

**Smart_terrain binding** (via Anthology smart_terrain config или direct):

```ini
; Если Свалка has appropriate "neutral_trader" smart_terrain slot
[gar_smart_terrain_neutral]
... (existing Anthology config; we add F6 NPC to it through job spawn)

; OR alternative — Бес standalone:
; Direct spawn в specific position via levels.ltx или through spawn_section.ltx
```

**Quick-scan QS-2 определяет**:

1. Точные `path_walk` waypoint coords (smart_terrain way_point graph)
2. Smart_terrain slot для gar_bes (если existing slot reusable) OR создать standalone spawn

**Invariants**:

- INV-LTX1: `[logic@gar_bes]` section name MUST match `<class>gar_bes</class>` в character_desc.
- INV-LTX2: `meet_dialog = gar_bes_main` MUST match `<actor_dialog>` в character_desc.
- INV-LTX3: `combat_ignore_cond = always` — trader не fights. Faction conflicts mitigated через neutral position (FR-021).
- INV-LTX4: `trade_enable = true` — Anomaly engine standard для traders.
- INV-LTX5: `walker@gar_bes` MUST reference valid `path_walk` / `path_look` waypoints в Свалка smart_terrain network. Defined via QS-2.

---

## §3. Smart_terrain integration

Свалка `l02_garbage` имеет multiple smart_terrains (bandit, stalker camp, etc.). Quick-scan QS-2 уточнит:

- **Option A**: Use existing "neutral" smart_terrain slot (если есть в Anthology).
- **Option B**: Создать новый smart_terrain "gar_neutral_trader" с position в neutral safe-spot (Q2=A).
- **Option C**: Spawn Бес напрямую через `levels.ltx` overrides без smart_terrain (less integrated, но simplest).

**Default decision pending QS-2**: Option B (новый smart_terrain) — preserves modularity + scalability.

---

## §4. Cross-references

| Spec FR | Contract section |
|---------|------------------|
| FR-001 (NPC profile) | §1 character_desc XML |
| FR-002 (LTX logic) | §2 logic section |
| FR-006 (auto-spawn) | §3 smart_terrain integration |
| FR-020 (neutral safe-spot) | §2 path_walk waypoints + §3 smart_terrain location |
| FR-021 (no faction conflict) | §2 community + combat_ignore_cond + §3 neutral smart_terrain |
| FR-004 (≥8 trade items) | §2 logic.trade reference → trade_garbage_bes.ltx (separate file, T026) |
| FR-031 (story_id) | mod_system_storyids.ltx — separately в gar_bes_invulnerable.contract.md |

---

## §5. Quick-scan QS-1 / QS-2 dependencies

- **QS-1**: verify `stalker_marginal` community valid → fallback к `stalker` if missing.
- **QS-2**: find Свалка neutral safe-spot smart_terrain (existing or new) + walk/look path coords.

Both deferred to implement-фазе, defaults в this contract working.
