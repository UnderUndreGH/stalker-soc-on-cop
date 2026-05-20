# Contract: gar_bes Dialog XML (3 branches + ТЧ-блатной phrasing)

**Feature**: F6 v2 (US-1, US-2)
**Files** (NEW):
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/gameplay/dialogs_garbage_bes.xml`
- `mods-source/Z_SoC_1.2_Dev/gamedata/configs/text/rus/st_dialogs_garbage_bes.xml`

---

## §1. Dialog tree structure

```xml
<!-- dialogs_garbage_bes.xml -->
<game_dialogs>
    <dialog id="gar_bes_main">
        <!-- Gemini-PR9-#4 fix: removed <has_info>actor_enemy_dummy</has_info> —
             `actor_enemy_dummy` is NEVER set on actor in Anomaly base, so this
             precondition would BLOCK the dialog forever (`<has_info>` requires
             actor TO HAVE the info). "Available until game ends" semantics achieved
             via `<dont_has_info>actor_finished_game</dont_has_info>` alone. -->
        <dont_has_info>actor_finished_game</dont_has_info>

        <!-- Phrase 0 — greeting -->
        <phrase_list>
            <phrase id="0">
                <text>gar_bes_greet_0</text>
                <next>10</next>  <!-- to trade -->
                <next>20</next>  <!-- to quest -->
                <next>100</next> <!-- exit -->
            </phrase>

            <!-- Branch 1: Trade (phrases 10-19) — Gemini-PR9-#3 fix.
                 Trade UI opens via engine-level mechanism when [meet@gar_bes].trade_enable=true:
                 break_dialog closes conversation → player returns to NPC interaction
                 floating menu → engine auto-renders Trade button. Adding
                 `dialogs.relocate_money` action here was WRONG — relocate_money is a
                 money-transfer helper, NOT a trade-window opener; would cause Lua
                 error (missing required first/second_speaker args) on phrase select. -->
            <phrase id="10">
                <text>gar_bes_trade_open</text>
                <action>dialogs.break_dialog</action>
            </phrase>

            <!-- Branch 2: Quest (phrases 20-29) -->
            <phrase id="20">
                <text>gar_bes_quest_what</text>
                <next>21</next>
                <next>22</next>
                <next>23</next>
                <next>24</next>
            </phrase>

            <!-- Branch 2.1: Quest available (give) -->
            <phrase id="21">
                <text>gar_bes_quest_give</text>
                <precondition>gar_bes_quest.can_give_quest</precondition>
                <action>gar_bes_quest.action_give_quest</action>
                <next>211</next>
            </phrase>

            <!-- Branch 2.1 response — Gemini-F6: return to greeting (phrase 0) so
                 player can immediately access trade after taking quest без re-open dialog -->
            <phrase id="211">
                <text>gar_bes_quest_given_ack</text>
                <next>0</next>
            </phrase>

            <!-- Branch 2.2: Quest in progress — complete (sufficient artifacts) -->
            <phrase id="22">
                <text>gar_bes_quest_complete</text>
                <precondition>gar_bes_quest.can_complete_quest</precondition>
                <action>gar_bes_quest.action_complete_quest</action>
                <next>221</next>
            </phrase>

            <!-- Branch 2.2 response — return to greeting (player just paid, may want to trade) -->
            <phrase id="221">
                <text>gar_bes_quest_done_ack</text>
                <next>0</next>
            </phrase>

            <!-- Branch 2.3: Quest in progress — insufficient artifacts —
                 return to greeting (player wants trade for ammo before searching) -->
            <phrase id="23">
                <text>gar_bes_quest_partial</text>
                <precondition>gar_bes_quest.can_show_partial</precondition>
                <next>0</next>
            </phrase>

            <!-- Branch 2.4: Quest already completed — return to greeting (trade still works post-quest) -->
            <phrase id="24">
                <text>gar_bes_quest_already_done</text>
                <precondition>gar_bes_quest.is_quest_done</precondition>
                <next>0</next>
            </phrase>

            <!-- Phrase 100 — exit -->
            <phrase id="100">
                <text>gar_bes_farewell</text>
            </phrase>
        </phrase_list>
    </dialog>
</game_dialogs>
```

**Invariants**:

- INV-D1: Все `<precondition>` references → `gar_bes_quest.<func>` defined в `gar_bes_quest.script` (gar_bes_quest.contract.md).
- INV-D2: Все `<action>` references → `gar_bes_quest.<func>` или standard `dialogs.<func>` (engine builtin).
- INV-D3: Все `<text>` references → string ids defined в `st_dialogs_garbage_bes.xml`.
- INV-D4: Quest branches mutually exclusive (preconditions disjoint): only one of 21/22/23/24 visible at any state.
- INV-D5: Trade branch (10) ALWAYS available (no precondition).
- INV-D6 (Gemini-F6): Quest response phrases (211, 221, 23, 24) return to greeting via `<next>0</next>` — NOT to farewell (100). Rationale: player may want to trade after quest take/complete/partial without re-opening dialog (UX friction). Farewell reachable via explicit `<next>100</next>` from greeting.

---

## §2. Russian phrases (st_dialogs_garbage_bes.xml)

```xml
<!-- ТЧ "блатной" style — мелкий бандит-фронт vocabulary -->
<string_table>
    <!-- Greeting -->
    <string id="gar_bes_greet_0">
        <text>Чё, лошарик, прибарахлиться есть желание? Или просто потрепаться о высоком?</text>
    </string>

    <!-- Trade branch -->
    <string id="gar_bes_trade_open">
        <text>Ну, пошарь у меня. Только не мусли долго, я не нянька.</text>
    </string>

    <!-- Quest greeting -->
    <string id="gar_bes_quest_what">
        <text>Дело есть? Ну, говори, чё надо.</text>
    </string>

    <!-- Quest give -->
    <string id="gar_bes_quest_give">
        <text>Слышь, сталкер. Тут такое — мне нужна Кровь Камня, 3 штуки. Платят тут хорошо за них на Большой Земле. Принесёшь — будет тебе по полторы тыщи за каждую. Лады?</text>
    </string>

    <string id="gar_bes_quest_given_ack">
        <text>Заметано. Только не тяни кота за хвост — артефакты на Свалке и Кордоне валяются, иди да собирай.</text>
    </string>

    <!-- Quest complete -->
    <string id="gar_bes_quest_complete">
        <text>Принёс три Крови Камня. Ну так что, договаривались — забирай свои бабки.</text>
    </string>

    <string id="gar_bes_quest_done_ack">
        <text>Молоток, сталкер. Держи, всё как обещал — 4500 деревянных. Если ещё что найдёшь — приноси, гляну.</text>
    </string>

    <!-- Quest partial -->
    <string id="gar_bes_quest_partial">
        <text>Я что, на гадалку похож? Принеси все 3 артефакта, потом будем базар разводить.</text>
    </string>

    <!-- Quest already done -->
    <string id="gar_bes_quest_already_done">
        <text>Спасибо, сталкер, дело сделано. Ты молодец. Не парься больше.</text>
    </string>

    <!-- Farewell -->
    <string id="gar_bes_farewell">
        <text>Ну и катись, сталкер. Не моих делов.</text>
    </string>
</string_table>
```

**Russian style audit checklist** (US-2 acceptance, SC-010):

| Phrase | Style markers (минимум 1 per phrase) |
|--------|--------------------------------------|
| `gar_bes_greet_0` | "лошарик", "прибарахлиться", "потрепаться" |
| `gar_bes_trade_open` | "пошарь", "мусли", "нянька" |
| `gar_bes_quest_what` | "дело", "чё надо" |
| `gar_bes_quest_give` | "слышь", "Большая Земля", "тыща деревянных" (implicit) |
| `gar_bes_quest_given_ack` | "заметано", "не тяни кота за хвост", "валяются" |
| `gar_bes_quest_complete` | "договаривались", "бабки" |
| `gar_bes_quest_done_ack` | "молоток", "деревянные", "гляну" |
| `gar_bes_quest_partial` | "гадалка", "базар разводить" |
| `gar_bes_quest_already_done` | "дело сделано", "не парься" |
| `gar_bes_farewell` | "катись", "не моих делов" |

**Invariants**:

- INV-P1: 80%+ phrases (минимум 8 из 10) MUST содержать explicit "блатной" vocabulary marker per audit checklist выше (10 phrases listed, ≥8 must have markers).
- INV-P2: Phrases НЕ дублируют F4 NPC phrases (Сидорович/Барин/Сахаров/Стрелок — verify через cross-check на implement-фазе).
- INV-P3: All phrases в **русском** (constitution мода language).

---

## §3. Dialog registration

```ini
; system.ltx (или mod_system_dialogs.ltx через DLTX, см. R-10)
; F2 pattern (если direct edit предыдущих features):

[dialogs]
files = ..., dialogs_escape_nimble, dialogs_escape_nimble_freedom, dialogs_garbage_bes
```

**Quick-scan QS-5** определит final mechanism. F2/F4 если использовали direct edit — F6 продолжает. Если switched на DLTX — F6 follows.

---

## §4. Cross-references

| Spec FR | Contract section |
|---------|------------------|
| FR-003 (≥3 dialog branches) | §1 (greeting + trade + quest = 3+ branches) |
| FR-005 (quest activation) | §1 phrase 21 + gar_bes_quest.contract.md |
| FR-050 (Russian "блатной") | §2 |
| FR-051 (80%+ блатной style) | §2 audit checklist + INV-P1 |
| FR-052 (no F4 duplication) | §2 INV-P2 |
| US-2 lore acceptance | §2 SC-010 audit checklist |

---

## §5. Precondition/Action functions

Defined в `gar_bes_quest.script` (gar_bes_quest.contract.md):

- `gar_bes_quest.can_give_quest(actor, npc)` — bool
- `gar_bes_quest.action_give_quest(actor, npc)` — side effect
- `gar_bes_quest.can_complete_quest(actor, npc)` — bool
- `gar_bes_quest.action_complete_quest(actor, npc)` — side effect
- `gar_bes_quest.can_show_partial(actor, npc)` — bool
- `gar_bes_quest.is_quest_done(actor, npc)` — bool

**Invariants**:

- INV-FN1: Все precondition functions MUST return bool (false если condition не выполнено).
- INV-FN2: Все action functions MUST безопасно noop при invalid state (defensive — soc_compat pattern).
- INV-FN3: Action functions MUST pcall-wrap engine calls (FR-013 inherit pattern).
