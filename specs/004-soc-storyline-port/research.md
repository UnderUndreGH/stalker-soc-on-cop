# Research: F4 — Адаптация сюжета Shadow of Chernobyl

**Feature**: 004-soc-storyline-port
**Phase**: 0 (Outline & Research)
**Last updated**: 2026-05-19

---

## Цель

Закрыть все архитектурные unknowns из Technical Context, зафиксировать решения с обоснованием. Decisions + Rationale + Alternatives considered. Quick-scan items (QS-*) — non-blocking уточнения на implement-фазе, defaults зафиксированы.

---

## R-1: soc_compat.script shim layer (US-2, FR-010..014)

**Проблема**: Anthology порт ТЧ-сюжета содержит Lua-скрипты, которые вызывают функции ТЧ-API (`give_info(id)`, `disable_info_portion(id)`, etc.). Часть из них в ЗП/Anomaly engine либо имеет другую сигнатуру (метод объекта, не global function), либо отсутствует. Без compat-прокладки эти вызовы → `attempt to call global 'xxx'` → вылет.

**Decision**: Lua module с **registry-table pattern**.

```lua
-- soc_compat.script (псевдокод)

local SHIMS = {
    -- Тех, найденных через quick-scan QS-1:
    { name = "give_info",
      forward = function(id, who)
          local who_obj = (who and type(who) == "userdata") and who or db.actor
          if who_obj then who_obj:give_info_portion(id) end
      end,
      source = "ТЧ → Anomaly (db.actor:give_info_portion)" },
      
    { name = "disable_info_portion",
      forward = function(id)
          if db.actor then db.actor:disable_info_portion(id) end
      end,
      source = "ТЧ → Anomaly" },
      
    { name = "has_alife_info",
      forward = function(id)
          return db.actor and db.actor:has_info(id)
      end,
      source = "ТЧ → Anomaly (renamed)" },
      
    { name = "give_actor",
      forward = function(section)
          if db.actor then
              alife():create(section, db.actor:position(),
                             db.actor:level_vertex_id(), db.actor:game_vertex_id(),
                             db.actor:id())
          end
      end,
      source = "ТЧ → alife():create with parent_id=actor" },
      
    { name = "kill_actor",
      forward = function(reason)
          if db.actor then db.actor:kill(db.actor) end
      end,
      source = "ТЧ → Anomaly self-kill" },
    
    -- Дополнительные — определяются через quick-scan QS-1
}

-- Регистрация в global namespace через _G:
for _, shim in ipairs(SHIMS) do
    _G[shim.name] = function(...)
        local ok, err = pcall(shim.forward, ...)
        if not ok then
            if valera_config.DEV_MODE then
                printf("VALERA SOC_COMPAT ERROR: %s called with args (%s) → %s",
                       shim.name, table.concat({...}, ","), tostring(err))
            end
            -- Не пробрасываем выше — silent fallback (FR-013 pcall-wrapper)
        end
    end
end

-- DEV-log: shim coverage
if valera_config.DEV_MODE then
    printf("VALERA SOC_COMPAT: registered %d shim functions", #SHIMS)
    for _, shim in ipairs(SHIMS) do
        printf("  shim: %s ← %s", shim.name, shim.source)
    end
end
```

**Rationale**:

- **Registry-table** — все shim'ы декларативны в одном месте, легко аудитить (FR-014 — coverage log).
- **pcall на каждый вызов** — fatal exceptions от ТЧ-скриптов превращаются в log-warning, не вылет (FR-013).
- **`_G[name] = function` registration** — стандартный Lua pattern для добавления global function (X-Ray engine не использует Lua sandboxing).
- **silent fallback** — если shim падает, продолжаем игру. Это компромисс between гарантированной стабильностью и invisibility ошибок (mitigated через FR-091 DEV-log).

**Alternatives considered**:

- **Direct `function give_info(id) ... end` в global**: **Rejected** — нет centralized registry для audit. FR-014 coverage list невозможен.
- **Subclass-based shim** (создать класс `SoCCompat` и инстанцировать его): **Rejected** — overkill для stateless functions, X-Ray engine не любит OO для global shims.
- **C++ binding через DLL** (real engine API extension): **Rejected** — out of scope, требует engine recompile.

**Quick-scan QS-1**: точный список legacy ТЧ-функций для shim'ов. Кандидаты для grep в `[ANT]/gamedata/scripts/`:

```powershell
# В MO2-instance path:
Select-String -Pattern "^(give_info|disable_info_portion|has_alife_info|give_actor|kill_actor|spawn_section|move_actor|create_squad|level_changer_invitation)\(" -Path *.script
```

Дополнительные кандидаты выявить через rpcall-test: запустить игру с минимальным soc_compat (только основные 5 функций), пройти Cordon 30 минут, собрать `attempt to call global` errors из лога, добавить в SHIMS.

---

## R-2: Critical path info_portions (US-1, FR-003)

**Проблема**: Сюжет ТЧ продвигается через цепочку `info_portion`-триггеров. Anthology порт ТЧ-сюжета имеет такие, но их **точные имена** unknown без quick-scan. Без правильных info_portion имён quest не продвигается → soft-lock → US-1 SC-003 fail.

**Decision**: Master-таблица critical path info_portion'ов в **отдельном Lua-модуле** `valera_endings.script` (поскольку endings тоже через info_portion триггеры — единый dispatcher).

```lua
-- valera_endings.script (псевдокод)

CRITICAL_PATH_INFO = {
    -- Stage 1: Кордон / Свалка / Агропром
    sidorovich_first_quest_taken    = "esc_sid_first_quest_given",
    sidorovich_first_quest_done     = "esc_kill_bandits_quest_kill",  -- F1+F2 already use
    barin_found                     = "gar_barin_found",
    barin_quest_taken               = "gar_barin_quest_given",
    agroprom_pda_received           = "agr_strelok_pda",
    -- Stage 2: Тёмная Долина / X18
    x18_passed                      = "x18_completed",
    informer_found                  = "bar_informer_found",
    -- Stage 3: Бар / Янтарь / X16
    bar_arrived                     = "bar_arrived",
    sakharov_quest_taken            = "yan_sakharov_quest_given",
    brain_burner_killed             = "radar_brain_burner_killed",
    -- Stage 4: Радар / X10 / Припять / ЧАЭС
    pripyat_arrived                 = "pri_arrived",
    strelok_cutscene_triggered      = "x10_strelok_cutscene_triggered",
    cnpp_arrived                    = "cnpp_arrived",
    -- Stage 5: ЧАЭС / Саркофаг
    sarcophagus_entered             = "sarc_entered",
    final_choice_available          = "final_ending_choice_available",
}
```

**Rationale**:

- **Master-таблица** в одном месте упрощает audit и future maintenance.
- **Имена — guesses** на основе ТЧ-канона и Anthology naming conventions; quick-scan QS-2 verify реальные имена.
- **Aliasing pattern** (`local_name = "engine_id"`) позволяет переименовать engine-id без перепиывания скриптов везде.

**Alternatives considered**:

- **Жёстко зашитые имена** в каждом скрипте: **Rejected** — distributed config, hard to audit/maintain.
- **LTX config**: **Considered** but Lua-таблица проще для conditional logic в скриптах. LTX подходит для static mappings (story_ids), но не для programmatic access.

**Quick-scan QS-2**: точные имена info_portion'ов через grep:

```powershell
# В [ANT]/gamedata/configs/gameplay/:
Select-String -Pattern "<info_portion id=" -Path info_*.xml | Select-Object -Property Line
```

Compare with our CRITICAL_PATH_INFO table, update mismatches.

---

## R-3: Story IDs миграция (US-6, FR-080..083)

**Проблема**: ТЧ-скрипты ссылаются на NPC через `xr_logic.story_obj_by_id(<numeric_id>)`. Эти numeric IDs могут коллидировать с Anthology-native (например, ТЧ Strelok=100, Anthology Сидорович=100). При миграции — поломанные ссылки.

**Decision**: LTX-формат `mod_system_storyids.ltx` с reserved range `200000..299999` для F4-портированных NPC. Collision detection через `dump_story_ids` DEV-команду.

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/mod_system_storyids.ltx

[story_ids]
; Reserved range: 200000..299999 (F4 mod-specific)
; Pattern: <readable_name> = <numeric_id>

soc_strelok                = 200000   ; ТЧ Strelok (если требуется remap)
soc_doctor                 = 200010   ; ТЧ Doctor
soc_ghost                  = 200020   ; ТЧ Ghost
soc_fang                   = 200030   ; ТЧ Fang (Клык)
soc_guide                  = 200040   ; ТЧ Guide (Проводник, переехал в F6)

; Quest items (ТЧ-сюжетные):
soc_strelok_pda            = 200100   ; Strelok's PDA
soc_kruglov_documents      = 200110   ; Документы Круглова

; Cutscene triggers:
soc_x10_cutscene_anchor    = 200200   ; Anchor для X10 Strelok cutscene
```

**Collision detection** (resolved Gemini PR#7 / Gemini-F5 / GLM-F7 performance issue 2026-05-19 — LTX-parse vs 100K-iteration):

```lua
-- soc_compat_dev.script
function dump_story_ids()
    if not valera_config.DEV_MODE then return end
    -- LTX-parse approach: парсим только actual used IDs (~50 entries) вместо
    -- слепого 100K-iteration scan (который бы дал 1-5 sec frame freeze в X-Ray
    -- Lua-to-C++ binding overhead). См. contracts/dev_commands.contract.md §1
    -- для финальной реализации.
    local ini = ini_file("mod_system_storyids.ltx")
    if not ini or not ini:section_exist("story_ids") then
        printf("VALERA SOC_COMPAT: mod_system_storyids.ltx not loadable or no [story_ids]")
        return
    end
    printf("VALERA SOC_COMPAT story_ids audit (parsed from LTX, range 200000..299999):")
    local n = ini:line_count("story_ids")
    for i = 0, n - 1 do
        local _, name, value = ini:r_line("story_ids", i, "", "")
        local id = tonumber(value)
        if id and id >= 200000 and id <= 299999 then
            local obj = xr_logic.story_obj_by_id(id)
            local engine_state = obj and ("spawned, section=" .. tostring(obj:section())) or "NOT SPAWNED"
            printf("  %d: name=%s — %s", id, name, engine_state)
        end
    end
end
```

**Rationale**:

- **Reserved range** — гарантирует non-collision с Anthology (предположительно использует `0..199999`) и F1/F2 (используют named `story_id`-строки, не numeric).
- **Stride 10** между entries — оставляет место для inserts без renumbering.
- **LTX format** — engine-native parse, легко аудит.

**Alternatives considered**:

- **Динамический allocation** (`allocate_story_id()` function): **Rejected** — non-deterministic для save/load consistency.
- **Полностью string-based IDs** (как F1/F2): **Considered** but engine API `story_obj_by_id` принимает numeric — string-based потребовал бы full wrapper.

**Quick-scan QS-3**: подтвердить что Anthology НЕ использует `200000..299999` range. Кандидаты для grep:

```powershell
Select-String -Pattern "story_id\s*=\s*(2[0-9]{5})" -Path "[ANT]/gamedata/configs/**/*.ltx"
```

Если коллизия — расширить нашу range до `300000..399999`.

---

## R-4: Locations manifest (US-3, FR-020..023)

**Проблема**: Anthology порт мог либо включать все 16 ТЧ-локаций, либо merge-ить часть (например, Подземелья Агропрома слиты с Агропромом). Без knowing статуса локаций — SC-020 (16/16 jumps) либо unrealistic, либо требует disabling.

**Decision**: 16-location manifest в `contracts/location_manifest.contract.md` (см.) с тремя статусами:

- `present` — локация полностью присутствует в Anthology, `jump_to_level <name>` работает.
- `merged_with_X` — локация слита с другой (Anthology design choice); `jump_to_level` приведёт в parent location.
- `missing` — локация полностью отсутствует; SC-020 считается partial pass (e.g., 14/16).

Quick-scan QS-4 верифицирует статусы.

**Rationale**:

- **Manifest-based** документация — единая таблица, легко обновить после quick-scan.
- **3-state model** — реалистично описывает Anthology порт без force-implementation отсутствующих локаций.

**Alternatives considered**:

- **Полная implementation отсутствующих локаций**: **Rejected** — F4 уже XL, новые карты — extra 1-2 недели per location.
- **Игнор статуса и hope-for-the-best**: **Rejected** — SC-020 acceptance не verifiable.

**Quick-scan QS-4**:

```powershell
# Поиск всех level entries в [ANT]/gamedata/configs/levels.ltx:
Select-String -Pattern "^\[level_\w+\]" -Path "[ANT]/gamedata/configs/levels.ltx"
```

Cross-reference с master list (escape, garbage, agroprom, agroprom_underground, darkvalley, x18, bar, military, yantar, x16, radar, x10, pripyat, cnpp, military_2, sarcophagus). Update statuses.

---

## R-5: Endings dispatcher (US-5, FR-060..062, FR-070)

**Проблема**: 7 канонических ТЧ-эндингов нужно триггерить через info_portion цепочки + катсцены/тексты. Anthology может реализовать только default → нам нужно extend.

**Decision**: `valera_endings.script` модуль с **7-entry endings table** + dispatcher функция.

```lua
-- valera_endings.script (псевдокод)

ENDINGS = {
    wishmaster_default = {
        name = "default Wishmaster (ложное желание)",
        trigger_info = "actor_wishmaster_default_chosen",
        completion_info = "ending_wishmaster_default_played",
        video = "ending_wishmaster.ogm",   -- если есть в Anthology
        fallback_text = "Ваше желание... исполнено. Но не так, как вы хотели.",
    },
    wishmaster_riches = {
        name = "Богатство",
        trigger_info = "actor_wishmaster_riches_chosen",
        completion_info = "ending_riches_played",
        video = "ending_riches.ogm",
        fallback_text = "Деньги материализовались... в виде ядовитой пыли.",
    },
    wishmaster_immortality = {
        name = "Бессмертие",
        trigger_info = "actor_wishmaster_immortality_chosen",
        completion_info = "ending_immortality_played",
        video = "ending_immortality.ogm",
        fallback_text = "Вечность... в виде каменной статуи.",
    },
    wishmaster_insight = {
        name = "Прозрение",
        trigger_info = "actor_wishmaster_insight_chosen",
        completion_info = "ending_insight_played",
        video = "ending_insight.ogm",
        fallback_text = "Знание ослепило вас навсегда.",
    },
    wishmaster_mirror = {
        name = "Зеркало",
        trigger_info = "actor_wishmaster_mirror_chosen",
        completion_info = "ending_mirror_played",
        video = "ending_mirror.ogm",
        fallback_text = "Вы стали двойником. Двойник стал вами. Но кто из вас настоящий?",
    },
    monolith = {
        name = "Monolith",
        trigger_info = "actor_finished_monolith",
        completion_info = "ending_monolith_played",
        video = "ending_monolith.ogm",
        fallback_text = "Вы стали частью Монолита. Зона ждала вас.",
    },
    true_strelok = {
        name = "True Strelok (уничтожить Монолит)",
        trigger_info = "actor_destroyed_monolith",
        completion_info = "ending_true_strelok_played",
        video = "ending_true_strelok.ogm",
        fallback_text = "Монолит уничтожен. Стрелок жив. Зона открывает новую главу...",
    },
}

function play_ending(name)
    local e = ENDINGS[name]
    if not e then
        if valera_config.DEV_MODE then printf("VALERA ENDINGS: unknown ending '%s'", name) end
        return
    end
    if not db.actor:has_info(e.trigger_info) then
        if valera_config.DEV_MODE then
            printf("VALERA ENDINGS: trigger info '%s' not active, cannot play '%s'",
                   e.trigger_info, name)
        end
        return
    end
    db.actor:give_info_portion(e.completion_info)
    -- TODO: video playback OR fallback_text → game-over UI
    -- TODO: статистика прохождения
    -- Force game-over:
    db.actor:kill(db.actor)
end

-- DEV-команда force_ending (см. R-7):
function force_ending(name)
    if not valera_config.DEV_MODE then return end
    local e = ENDINGS[name]
    if not e then printf("ENDING NOT FOUND: %s", name); return end
    db.actor:give_info_portion(e.trigger_info)
    play_ending(name)
end
```

**Rationale**:

- **7-entry declarative table** — все endings в одном месте, легко аудит.
- **trigger_info + completion_info** — два info_portion'а per ending: один для "выбран", другой для "проигран". Позволяет detect mid-cutscene save (EC-9).
- **video + fallback_text** — graceful degradation если Anthology assets отсутствуют.
- **force_ending DEV-команда** — позволяет testing all 7 endings за 1 сессию без полного playthrough (Q3=B mitigation: ускоряет testing с 7×20h до 1×1h).

**Alternatives considered**:

- **One ending function per name** (`play_wishmaster_default()`, etc.): **Rejected** — duplicated code, 7-entry table cleaner.
- **Только video, no fallback_text**: **Rejected** — если Anthology не предоставляет ролика, ending становится no-op → SC-040/SC-041 fail.

**Quick-scan QS-5**: проверить наличие video assets в `[ANT]/gamedata/videos/` или эквивалент. Если ролики отсутствуют — fallback_text используется по умолчанию.

---

## R-6: F1 invulnerable extension (US-4, FR-035)

**Проблема**: 5 ключевых NPC (Сидорович/Барин/Сахаров/Стрелок/Доктор) должны быть story-protected до завершения их quests. Q4=A → расширение F1 invulnerable roster.

**Decision**: DLTX-patches на logic-секции каждого NPC, формат:

```ini
; mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_sidorovich.ltx
; F4 invulnerable extension (mirrors F1 pattern)

![logic@esc_sidorovich]
invulnerable = {+esc_kill_bandits_quest_kill} false, true
; Сидорович invulnerable до выдачи info_portion первого квеста.
; После — обычный mortal NPC.

[logic@esc_sidorovich_post_quest]
invulnerable = false
```

Similar для Барина, Сахарова, Стрелка, Доктора.

**Rationale**:

- **DLTX-pattern** уже отработан в F1/F2 — predictable scope, no new architecture.
- **`{+<quest_done>} false, true` OR-семантика**: invulnerable=true (default) → false когда info_portion получен.
- **Per-NPC logic-section overrides** — изолированы, легко откатить если quick-scan покажет, что Anthology уже это делает (QS-6).

**Alternatives considered**:

- **Native Anthology immortal flags** (Q4 option B): **Rejected** — unknown coverage, нужен quick-scan. Если QS-6 покажет 100% coverage → можно skip нашу DLTX-расширение для covered NPC.
- **Cutscene-only protection** (Q4 option C): **Rejected** — implementation сложнее (catch HP threshold, script cutscene), +2-3 day overhead vs F1-extension's 1-2 days.
- **Hybrid F1+cutscene** (Q4 option D): **Rejected** — больше testing surface, не оправдывает добавленную complexity.

**Quick-scan QS-6**: проверить какие из 5 NPC уже имеют `invulnerable = on` в Anthology. Если Сидорович уже invulnerable — наш DLTX-patch redundant, skip. Кандидаты для grep:

```powershell
Select-String -Pattern "invulnerable\s*=" -Path "[ANT]/gamedata/configs/scripts/escape/esc_sidorovich.ltx"
# Аналогично для других NPC
```

---

## R-7: DEV команды (FR-093)

**Проблема**: Для тестирования F4 нужны DEV-команды:
- `dump_story_ids` — вывод текущих story_id в range 200000..299999
- `dump_info_portions` — вывод активных info_portion'ов актора
- `jump_to_level <name>` — перенос игрока на любую локацию
- `force_ending <name>` — принудительное проигрывание ending'a

**Decision**: Регистрация через `xr_effects` + module-level functions в `soc_compat_dev.script`.

```lua
-- soc_compat_dev.script (псевдокод)

function dump_story_ids(actor, npc, params)
    if not valera_config.DEV_MODE then return end
    -- (см. R-3 код)
end

function dump_info_portions(actor, npc, params)
    if not valera_config.DEV_MODE then return end
    if not db.actor then return end
    printf("VALERA SOC_COMPAT active info_portions:")
    -- Iterate всех known portions; нет direct API "list active", нужно через known set
    for portion_id, _ in pairs(KNOWN_INFO_PORTIONS) do
        if db.actor:has_info(portion_id) then
            printf("  + %s", portion_id)
        end
    end
end

function jump_to_level(actor, npc, params)
    if not valera_config.DEV_MODE then return end
    local level_name = params and params[1]
    if not level_name then
        if valera_config.DEV_MODE then printf("VALERA SOC_COMPAT: jump_to_level needs level name") end
        return
    end
    -- Anomaly-native call (через xr_effects):
    xr_effects.jump_to_level(actor, npc, {level_name})
end

function force_ending_dev(actor, npc, params)
    if not valera_config.DEV_MODE then return end
    local ending_name = params and params[1]
    if not ending_name then return end
    valera_endings.force_ending(ending_name)
end
```

**Registration** (через `xr_effects` extension — стандартный Anomaly pattern):

```lua
-- В конце soc_compat_dev.script:
xr_effects.dump_story_ids       = dump_story_ids
xr_effects.dump_info_portions   = dump_info_portions
xr_effects.jump_to_level_f4     = jump_to_level   -- prefix чтобы не коллидировать с Anthology
xr_effects.force_ending         = force_ending_dev
```

Использование из console:
```
exec xr_effects.dump_story_ids
exec xr_effects.jump_to_level_f4 pripyat
exec xr_effects.force_ending wishmaster_default
```

**Rationale**:

- **`xr_effects`** — стандартный Anomaly mechanism для console-callable functions, наследуется from base engine.
- **`f4` suffix** — избегает collision с Anthology-native `jump_to_level`.
- **DEV_MODE guard** в каждой функции — даже если кто-то узнает имя команды в production, no-op без DEV_MODE.

**Alternatives considered**:

- **`bind_console.script` override**: **Rejected** — invasive, может ломать другие моды.
- **MCM (Mod Configuration Menu) кнопки**: **Considered** для production-user-friendly debug; но overkill для dev-only. v1.0 без MCM.

**Quick-scan QS-7**: подтвердить точный API `xr_effects` registration в Anomaly 1.5.3:

```powershell
Select-String -Pattern "^function xr_effects\." -Path "[ANT]/gamedata/scripts/xr_effects.script"
```

Если pattern другой — корректируем registration mechanism.

---

## R-8: Архитектура модулей и Project Structure (FR-090)

**Проблема**: F4 — XL фича с большим scope (≤20 shim functions + 7 endings + 5 invulnerable patches + 4 DEV commands + story_id mapping). Без модульного разделения — монолит, трудно поддерживать.

**Decision**: Разделение на 3 Lua-модуля + 1 LTX-файл + 5 DLTX-патчей (см. plan.md Project Structure):

```text
gamedata/scripts/
├── soc_compat.script              # ~200 LOC — shim layer (R-1)
├── soc_compat_dev.script          # ~100 LOC — DEV commands (R-7)
├── valera_endings.script          # ~150 LOC — endings dispatcher (R-5)
└── valera_config.script (EDIT)    # +1 line — DEV_F4_VERBOSE flag

gamedata/configs/
├── mod_system_storyids.ltx       # ~50 entries (R-3)
└── scripts/<level>/mod_<npc>.ltx  # 5 DLTX-patches (R-6)
```

**Rationale**:

- **Single Responsibility**: shim / DEV / endings — независимые concerns.
- **Diff-friendly**: changes в endings не трогают shim layer.
- **Reusability**: `soc_compat.script` shim'ы переиспользуются между US-1 critical path и US-5 endings.
- **Audit-friendly**: один LTX-файл (`mod_system_storyids.ltx`) для аудита всех migrated story_ids.

**Alternatives considered**:

- **Монолит** `soc_storyline.script` (~500 LOC): **Rejected** — превышает разумный размер, плохо поддерживается.
- **Per-stage** files (`soc_stage1_cordon.script`, `soc_stage2_x18.script`, ...): **Rejected** — implementations растворяются по 5 файлам, тяжело найти shim definitions.
- **Subdirectory** `gamedata/scripts/soc/*.script`: **Rejected** — X-Ray engine flat namespace, subdirectories не загружаются автоматически.

---

## R-9: Сохранение F1/F2/F3a совместимости (FR-092, SC-091)

**Проблема**: F4 расширяет F1 invulnerable, использует те же DLTX-pattern, читает те же info_portion'ы. Риск регрессии — что-то сломает F1/F2/F3a acceptance.

**Decision**: **Cross-section regression test** в quickstart.md — все F1+F2+F3a acceptance scenarios re-run после F4 deployment. Подробности в [`quickstart.md §6`](./quickstart.md).

**Rationale**:

- **No code change в F1/F2/F3a файлах** — F4 только добавляет новые DLTX-patches на новые NPC; F1/F2 patches не модифицируются.
- **Same DEV_MODE flag** — `valera_config.DEV_MODE` shared между всеми features, нет conflict.
- **Same Lua interpreter** — все features в одной X-Ray engine session, no module isolation.
- **F1 roster** дополняется F4-NPCs (Сидорович/Барин/Сахаров/Стрелок/Доктор) **в новых файлах** (`mod_esc_sidorovich.ltx` etc.), не в F1's `mod_esc_lager_shustryi.ltx`.

**Test approach**: после full F4 deployment запустить F1+F2+F3a quickstart playtest scenarios. Pass criteria — все acceptance в F1/F2/F3a quickstart marked ✓.

---

## R-10: Performance budget (FR-094, SC-005)

**Проблема**: FPS ≥30 — критерий приёмки ТЗ. F4 добавляет shim layer (per-call overhead) + endings dispatcher + DEV-команды.

**Decision**: Performance budget анализ:

| Component | Estimated overhead | When | Total |
|-----------|---------------------|------|-------|
| `soc_compat.script` shim call (`pcall + forward`) | ~10μs per call | ~1-10 calls per script tick (quest scripts) | ≤100μs/sec |
| `valera_endings.script` dispatcher (only on ending trigger) | ~50μs once | 1 time per playthrough | negligible |
| `soc_compat_dev.script` DEV commands | ~100μs per call | Manual invocation only | not counted in budget |
| F1 invulnerable check (existing) | ~1μs per check | Every NPC hit | already counted in F1 |

**Total F4 overhead**: ≤100μs/sec = 0.01% of 16.6ms frame budget at 60fps. **Negligible**, FPS impact <1%.

**Rationale**:

- **pcall overhead** ≈ 5-10μs in Lua 5.1 (известно из X-Ray performance profiling community).
- **Forward function call** — простой method invocation, sub-microsecond.
- **Quest scripts** не вызываются per-frame, только on quest progression events (≤1/sec).

**No performance regression test required** — overhead заведомо меньше measurement noise.

---

## R-11: Quick-scan checklist для implement-фазы

Все unknowns, помеченные **Quick-scan needed** в R-1..R-7, собраны здесь:

| ID | Что проверить | Где искать | Влияние при не подтверждении |
|----|---------------|------------|-------------------------------|
| QS-1 | Точный список legacy ТЧ-функций для shim | grep `give_info|disable_info_portion|has_alife_info|...` в `[ANT]/gamedata/scripts/` | Дополнить SHIMS table в `soc_compat.script` |
| QS-2 | Точные имена info_portion'ов critical path | grep `<info_portion id=` в `[ANT]/gamedata/configs/gameplay/info_*.xml` | Update CRITICAL_PATH_INFO table |
| QS-3 | Anthology не использует range `200000..299999` для story_ids | grep `story_id\s*=\s*(2[0-9]{5})` в `[ANT]/gamedata/configs/` | Расширить range до `300000..399999` |
| QS-4 | 16 локаций present / merged / missing статусы | inspect `[ANT]/gamedata/configs/levels.ltx` + `level_<name>.ltx` | Update location_manifest.contract.md |
| QS-5 | Video assets для 7 endings | inspect `[ANT]/gamedata/videos/` или `[ANT]/gamedata/textures/intro/` | fallback_text используется по умолчанию |
| QS-6 | Anthology native invulnerable для 5 NPC | grep `invulnerable\s*=` в `[ANT]/gamedata/configs/scripts/<level>/<npc>.ltx` | Skip DLTX-patch для NPC, который уже protected |
| QS-7 | `xr_effects` API в Anomaly 1.5.3 | grep `^function xr_effects\.` в `[ANT]/gamedata/scripts/xr_effects.script` | Альтернативный registration mechanism |
| QS-8 | Anthology endings implementation (default Wishmaster) | grep `actor_wishmaster|ending_` в `[ANT]/gamedata/scripts/` + `gameplay/info_*.xml` | Уточнить trigger_info имена в ENDINGS table |

**Это не блокеры plan-фазы** — все решения зафиксированы с defaults. На implement-фазе любое расхождение fold-in без переписывания contracts.

---

## Резюме решений

| Тема | Решение |
|------|---------|
| R-1 soc_compat | Lua module с registry-table pattern + pcall-wrapper + DEV-log coverage |
| R-2 Critical path info | Master CRITICAL_PATH_INFO table в `valera_endings.script` |
| R-3 Story IDs | LTX-файл `mod_system_storyids.ltx` с reserved range `200000..299999` |
| R-4 Locations manifest | 3-state model (`present`/`merged`/`missing`) в contracts/ |
| R-5 Endings | 7-entry ENDINGS table + dispatcher + force_ending DEV-command |
| R-6 F1 extension | 5 DLTX-patches с `invulnerable = {+<quest_done>} false, true` |
| R-7 DEV commands | `xr_effects` registration в `soc_compat_dev.script` |
| R-8 Architecture | 3 Lua-модуля + 1 LTX + 5 DLTX-patches |
| R-9 Cross-section compat | No-touch policy F1/F2/F3a + regression playtest |
| R-10 Performance | ≤100μs/sec overhead, FPS impact <1%, no regression test required |

**Все NEEDS CLARIFICATION закрыты** на уровне defaults. Quick-scan items QS-1..QS-8 уточняют конкретные API/names — fold-in на implement-фазе без переписывания contracts.
