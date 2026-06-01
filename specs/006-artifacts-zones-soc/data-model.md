# Data Model: F6 — SoC Total Conversion Overlay

**Feature**: 006-artifacts-zones-soc
**Phase**: 1 (Design & Contracts)

---

## Цель

Зафиксировать сущности feature-level, атрибуты, отношения, инварианты. F6 — **config-driven overlay**: все изменения через XML/LTX/Lua + ассеты (текстуры, аудио). Не создаёт pstor, не вводит runtime state. Всё — статические маппинги, которые движок подхватывает при загрузке. DLTX-патчи и XML-оверрайды — единственный механизм. Детали контрактов — в [contracts/](./contracts/).

---

## Entities

### SoCLocationAudio

Маппинг 18 канонических SoC-локаций → аудиотреки (ambient + combat + safe-zone). Реализуется как Lua-таблица в отдельном скрипте + LTX-конфиг для level-specific music themes.

**Identity**: `level_name` — engine-level имя локации (e.g., `l04_labx18`).

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `level_name` | string | engine | Имя локации (e.g., `escape`, `l04_labx18`) |
| `display_name_rus` | string | manual | Русское имя (e.g., «Кордон») |
| `ambient_track` | string | SoC assets | Путь к SoC ambient-треку (e.g., `music\ambient\esc_day`) |
| `combat_track` | string | SoC assets | Путь к SoC combat-треку (e.g., `music\combat\esc_combat`) |
| `safe_zone_track` | string? | SoC assets | Путь к safe-zone треку, если есть (e.g., Bar music), null если N/A |
| `is_soc_location` | bool | const | `true` — маркер SoC-локации (для fallback logic, FR-015) |
| `disable_combat_music` | bool | const | `true` = combat music suppressed (underground labs), `false` = default. Matches SoC behavior |
| `notes` | string? | manual | Примечания (e.g., «underground — no safe zone») |

**Записи** (18 канонических SoC-локаций):

| level_name | display_name_rus | ambient_track | combat_track | safe_zone_track | disable_combat_music |
|------------|-----------------|---------------|--------------|-----------------|---------------------|
| `escape` | Кордон | `music\ambient\esc_day` * | `music\combat\esc_combat` * | — | — |
| `garbage` | Свалка | `music\ambient\gar_day` * | `music\combat\gar_combat` * | — | — |
| `darkvalley` | Тёмная Долина | `music\ambient\val_day` * | `music\combat\val_combat` * | — | — |
| `agroprom` | Агропром | `music\ambient\agr_day` * | `music\combat\agr_combat` * | — | — |
| `agroprom_underground` | Агропром. Подземелье | `music\ambient\agr_ugnd` * | `music\combat\agr_ugnd_combat` * | — | **true** |
| `yantar` | Янтарь | `music\ambient\yan_day` * | `music\combat\yan_combat` * | — | — |
| `l04_labx18` | Лаборатория X-18 | `music\ambient\x18_amb` * | `music\combat\x18_combat` * | — | **true** |
| `l06_labx16` | Лаборатория X-16 | `music\ambient\x16_amb` * | `music\combat\x16_combat` * | — | **true** |
| `military` | Армейские склады | `music\ambient\mil_day` * | `music\combat\mil_combat` * | — | — |
| `dead_city` | Мёртвый город | `music\ambient\cit_day` * | `music\combat\cit_combat` * | — | — |
| `rostok` | Росток | `music\ambient\ros_day` * | `music\combat\ros_combat` * | `music\safe\bar_music` * | — |
| `limansk` | Лиманск | `music\ambient\lim_day` * | `music\combat\lim_combat` * | — | — |
| `red_forest` | Красный лес | `music\ambient\red_day` * | `music\combat\red_combat` * | — | — |
| `pripyat` | Припять | `music\ambient\pri_day` * | `music\combat\pri_combat` * | — | — |
| `stancia_1` | ЧАЭС | `music\ambient\sta1_amb` * | `music\combat\sta1_combat` * | — | — |
| `stancia_2` | ЧАЭС-2 | `music\ambient\sta2_amb` * | `music\combat\sta2_combat` * | — | — |
| `generators` | Генераторы | `music\ambient\gen_amb` * | `music\combat\gen_combat` * | — | — |
| `sarcophagus` | Саркофаг | `music\ambient\sar_amb` * | `music\combat\sar_combat` * | — | — |

> \* Точные пути к аудиофайлам — TBD plan-phase asset-scan. Пути выше — placeholder по SoC naming convention.

**Invariants**:

- I-LA1: `level_name` уникален (18 записей, no duplicates).
- I-LA2: `ambient_track` и `combat_track` обязательны для каждой SoC-локации (FR-007, FR-008).
- I-LA3: `safe_zone_track` optional — null для большинства локаций (FR-010).
- I-LA4: `is_soc_location = true` для всех 18 записей. Non-SoC локации (Zaton, Jupiter, CoP Pripyat) НЕ входят в таблицу — fallback на Anomaly defaults (FR-015).
- I-LA5: При отсутствии SoC-файла на диске → fallback на Anomaly default + DEV_MODE warning (EC-2, FR-017).
- I-LA6: Audio file existence MUST be cached during script initialization (`on_game_start`). No runtime `io.open` / `getFS():exist()` checks in gameplay callbacks (`on_level_load`, `on_combat_start`, `on_combat_end`). Cache = Lua table keyed by track path. Populated once at startup (EC-2: avoids disk I/O on main thread → no micro-stutters).
- I-LA7: Underground laboratory locations (`agroprom_underground`, `l04_labx18`, `l06_labx16`) MUST have `disable_combat_music = true`. Combat music MUST NOT trigger in these locations — ambient track continues during combat. Matches authentic SoC behavior (horror atmosphere preservation).

---

### SoCMenuAsset

Конфигурация главного меню: фоновое изображение + музыка + layout кнопок. Единичная запись (singleton). Реализуется как DLTX-оверрайд UI XML + LTX.

**Identity**: singleton — `menu_id = "main_menu_soc"`.

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `menu_id` | string | const | `main_menu_soc` — идентификатор конфигурации |
| `background_image` | string | SoC assets | Путь к SoC background texture (e.g., `ui\ui_static_main_menu`) |
| `music_track` | string | SoC assets | Путь к SoC main theme (e.g., `music\theme\soc_main_theme`) |
| `button_layout_config` | string | DLTX/XML | Путь к XML-файлу с SoC-style button layout |
| `transition_animations` | string | DLTX/XML | Описание переходов — keep Anomaly technical enhancements (FR-018) |

**State Machine** (N/A — static config, no transitions).

**Invariants**:

- I-MA1: `background_image` файл существует в textures tree (иначе — fallback + DEV_MODE warning, EC-2).
- I-MA2: `music_track` loopable .ogg (FR-002).
- I-MA3: `button_layout_config` НЕ включает «Warfare» / «Survival» toggles (FR-004).
- I-MA4: «New Game» button → direct SoC storyline start, no mode selection (FR-003).
- I-MA5: Anomaly technical animations preserved unless removal simpler than keeping (FR-018).

---

### SoCLoadingScreen

Маппинг SoC-локация → загрузочный экран. 18 записей (по одной на каноническую SoC-локацию). Реализуется как DLTX-патчи на loading screen LTX configs.

**Identity**: `level_name` — engine-level имя локации.

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `level_name` | string | engine | Имя локации (e.g., `escape`) |
| `loading_texture` | string | SoC assets | Путь к SoC loading screen texture |
| `loading_tip` | string? | manual | Опциональный SoC-стиль tip text (FR-006: no Anomaly tips) |
| `is_soc_location` | bool | const | `true` — маркер для fallback logic |

**Записи** (18 канонических SoC-локаций):

| level_name | loading_texture | loading_tip |
|------------|----------------|-------------|
| `escape` | `ui\ui_load_escape` * | «Кордон — окраина Зоны» * |
| `garbage` | `ui\ui_load_garbage` * | — |
| `darkvalley` | `ui\ui_load_darkvalley` * | — |
| `agroprom` | `ui\ui_load_agroprom` * | — |
| `agroprom_underground` | `ui\ui_load_agroprom_ug` * | — |
| `yantar` | `ui\ui_load_yantar` * | — |
| `l04_labx18` | `ui\ui_load_labx18` * | — |
| `l06_labx16` | `ui\ui_load_labx16` * | — |
| `military` | `ui\ui_load_military` * | — |
| `dead_city` | `ui\ui_load_deadcity` * | — |
| `rostok` | `ui\ui_load_rostok` * | — |
| `limansk` | `ui\ui_load_limansk` * | — |
| `red_forest` | `ui\ui_load_redforest` * | — |
| `pripyat` | `ui\ui_load_pripyat` * | — |
| `stancia_1` | `ui\ui_load_stancia1` * | — |
| `stancia_2` | `ui\ui_load_stancia2` * | — |
| `generators` | `ui\ui_load_generators` * | — |
| `sarcophagus` | `ui\ui_load_sarcophagus` * | — |

> \* Точные пути и tip тексты — TBD plan-phase asset-scan. Пути выше — placeholder.

**Invariants**:

- I-LS1: `level_name` уникален (18 записей).
- I-LS2: `loading_texture` файл существует в textures tree (fallback + DEV_MODE warning при отсутствии, EC-2).
- I-LS3: `loading_tip` НЕ содержит Anomaly-specific контент (FR-006).
- I-LS4: Non-SoC локации (Zaton, Jupiter) сохраняют Anomaly loading screens (FR-015).

---

### MCMCategoryVisibility

Whitelist SoC-релевантных MCM-категорий; все остальные скрыты из UI. Реализуется как чистый Lua-скрипт (`valera_mcm_filter.script`) hook в MCM rendering pipeline. **No DLTX file** — DLTX patches are parsed once at engine load time and cannot be dynamically toggled at runtime, making them incompatible with the "Advanced" restore toggle. Pure Lua handles both hiding AND restoring.

**Identity**: `category_id` — MCM-internal идентификатор категории.

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `category_id` | string | MCM config | Идентификатор MCM-категории (e.g., `hud`, `weapons`, `artifacts`) |
| `display_name` | string | MCM config | Отображаемое имя категории |
| `is_visible` | bool | manual | `true` = показывать, `false` = скрыть из UI |
| `soc_relevance_reason` | string | manual | Почему категория релевантна SoC (для documentation) |

**Записи** (preliminary whitelist, уточняется plan-phase):

| category_id | display_name | is_visible | soc_relevance_reason |
|-------------|-------------|------------|----------------------|
| `hud` | HUD | **yes** | F3a HUD — SoC-relevant |
| `weapons` | Оружие | **yes** | Core gameplay |
| `artifacts` | Артефакты | **yes** | Core SoC mechanic |
| `audio` | Звук | **yes** | F6 audio overlay config |
| `controls` | Управление | **yes** | Input mapping |
| `gameplay` | Геймплей | **yes** | General gameplay settings |
| `graphics` | Графика | **yes** | Render settings |
| `interface` | Интерфейс | **yes** | UI settings |
| `advanced` | Дополнительно (SoC) | **yes** | F6 «Advanced» toggle — restore Anomaly UI (FR-016) |
| `survival` | Режим выживания | **no** | Anomaly-specific, hidden per FR-004 |
| `warfare` | Warfare | **no** | Hidden from UI, active underneath per F5 |
| `(*other*)` | — | **no** | Default: скрыть всё не в whitelist (FR-011) |

> Точный список категорий — TBD plan-phase MCM scan (~50+ категорий в Anomaly).

**Invariants**:

- I-MCM1: Whitelist strategy — всё скрыто по умолчанию, показываем только `is_visible = true` (FR-011).
- I-MCM2: Скрытые категории остаются функциональны (config keys не трогаются) (FR-012, EC-3).
- I-MCM3: Категория `advanced` содержит toggle для восстановления Anomaly UI (FR-016, EC-5).
- I-MCM4: `category_id` уникален.
- I-MCM5: Скрытие — UI-only, не удаляет MCM registration (EC-3).

---

### UISoundMap

Маппинг UI action → SoC sound file. Реализуется как DLTX-оверрайд на sound LTX configs + Lua hooks.

**Identity**: `action_id` — символьное имя UI action.

**Attributes**:

| Field | Type | Source | Description |
|-------|------|--------|-------------|
| `action_id` | string | manual | Идентификатор UI action (e.g., `button_click`, `pda_open`, `quest_notification`) |
| `sound_file` | string | SoC assets | Путь к SoC .ogg файлу |
| `description` | string | manual | Описание действия |
| `original_anomaly_sound` | string | Anomaly assets | Путь к оригинальному Anomaly звуку (для reference/rollback) |

**Записи** (preliminary, уточняется plan-phase):

| action_id | sound_file | description | original_anomaly_sound |
|-----------|-----------|-------------|----------------------|
| `button_click` | `interface\btn_click` * | Клик UI кнопки | `interface\anm_btn_click` * |
| `pda_open` | `interface\pda_beep` * | Открытие PDA | `interface\anm_pda_open` * |
| `pda_close` | `interface\pda_beep` * | Закрытие PDA | `interface\anm_pda_close` * |
| `inventory_open` | `interface\inv_open` * | Открытие инвентаря | `interface\anm_inv_open` * |
| `inventory_close` | `interface\inv_close` * | Закрытие инвентаря | `interface\anm_inv_close` * |
| `quest_notification` | `interface\quest_new` * | Новое задание | `interface\anm_quest_new` * |
| `quest_complete` | `interface\quest_done` * | Задание выполнено | `interface\anm_quest_done` * |
| `map_ping` | `interface\map_ping` * | Метка на карте | `interface\anm_map_ping` * |

> \* Точные пути — TBD plan-phase asset-scan.

**Invariants**:

- I-US1: `action_id` уникален.
- I-US2: `sound_file` .ogg формат (no conversion needed, per assumptions).
- I-US3: `original_anomaly_sound` сохранён для reference — не удаляется (rollback capability).
- I-US4: При отсутствии SoC sound file → fallback на `original_anomaly_sound` + DEV_MODE warning (EC-2).

---

## Реляционная карта

```text
   SoCMenuAsset (singleton)
       ├── background_image ──► SoC textures/ui/
       ├── music_track ───────► SoC sounds/music/
       ├── button_layout_config ──► DLTX/XML override (FR-001)
       └── transition_animations ──► DLTX/XML (FR-018)

   SoCLocationAudio (18 entries)
       ├── level_name ────────► engine level registry
       ├── ambient_track ─────► SoC sounds/music/ambient/
       ├── combat_track ──────► SoC sounds/music/combat/
       └── safe_zone_track ───► SoC sounds/music/safe/

   SoCLoadingScreen (18 entries)
       ├── level_name ────────► engine level registry
       └── loading_texture ───► SoC textures/ui/ui_load_*

   SoCLocationAudio.level_name ◄── 1:1 ──► SoCLoadingScreen.level_name (same 18 locations)

   MCMCategoryVisibility (whitelist)
       └── category_id ──────► MCM registration system

   UISoundMap (8+ entries)
       ├── sound_file ────────► SoC sounds/interface/
       └── original_anomaly_sound ──► Anomaly sounds/interface/ (fallback)

   F4 storyline milestones ──► SoCLocationAudio combat/stinger triggers (FR-009)
   F5 Warfare system ◄────── SoCMenuAsset hides toggle, MCMCategoryVisibility hides category
   F0 DEV_MODE ─────────────► All entities: DEV_F6_VERBOSE gates debug logging (FR-017)
```

---

## Persistence Schema

**N/A** — F6 НЕ использует pstor. Все state — статический конфиг:

1. **XML/LTX files** — DLTX-оверрайды для меню, loading screens, звуки. Движок парсит при загрузке. F6 не хранит runtime state.
2. **Lua config tables** — SoCLocationAudio lookup, MCMCategoryVisibility whitelist, UISoundMap. Определяются в скриптах, не persist в save.
3. **Asset files** — текстуры (.dds), аудио (.ogg). Статические файлы, не state.
4. **MCM toggles** — engine-managed persistence через MCM save mechanism. F6 только фильтрует visibility.

**Loading**: DLTX merges при engine init. Lua tables load при script init. F6 — **stateless**, не имеет post-load init code.

**No save corruption risks** — F6 ничего не пишет в save format. Нет pstor, нет Lua state.

---

## Validation summary

Все требования из spec.md покрыты:

| Spec FR | Entity / Invariant |
|---------|---------------------|
| FR-001 (SoC main menu background + layout) | SoCMenuAsset `background_image` + `button_layout_config` |
| FR-002 (SoC main theme music) | SoCMenuAsset `music_track` + I-MA2 |
| FR-003 (direct SoC storyline start) | SoCMenuAsset I-MA4 (no mode selection) |
| FR-004 (hide Anomaly mode toggles) | SoCMenuAsset I-MA3 + MCMCategoryVisibility |
| FR-005 (SoC loading screen artwork) | SoCLoadingScreen `loading_texture` |
| FR-006 (no Anomaly tips/branding on loading) | SoCLoadingScreen I-LS3 |
| FR-007 (SoC ambient per location) | SoCLocationAudio `ambient_track` + I-LA2 |
| FR-008 (SoC combat music) | SoCLocationAudio `combat_track` + I-LA2 + I-LA7 (suppressed in labs) |
| FR-009 (SoC stinger at F4 milestones) | SoCLocationAudio + F4 milestone dependency (relational map) |
| FR-010 (safe zone ambience) | SoCLocationAudio `safe_zone_track` + I-LA3 |
| FR-011 (MCM whitelist strategy) | MCMCategoryVisibility I-MCM1 |
| FR-012 (hidden MCM categories remain functional) | MCMCategoryVisibility I-MCM2 |
| FR-013 (SoC UI sound effects) | UISoundMap |
| FR-014 (no visible Anomaly branding) | SoCMenuAsset + SoCLoadingScreen + MCMCategoryVisibility (cross-cutting) |
| FR-015 (non-SoC locations keep Anomaly defaults) | SoCLocationAudio I-LA4 + SoCLoadingScreen I-LS4 |
| FR-016 (Advanced toggle for Anomaly UI restore) | MCMCategoryVisibility I-MCM3 |
| FR-017 (DEV_F6_VERBOSE debug logging) | All entities — F0 dependency (relational map) + I-LA6 (cache miss logging) |
| FR-018 (preserve Anomaly technical animations) | SoCMenuAsset I-MA5 |
| FR-019 (simple fade on level transition) | SoCLocationAudio — engine default behavior, no custom crossfade |
| FR-090 (Z_SoC only) | Project Structure constraint, not data model |
| FR-091 (DEV_MODE gate) | F0 `DEV_F6_VERBOSE` — implementation detail |
| FR-092 (regression F0-F5) | Not data model — cross-feature testing |
| FR-094 (FPS ≥30) | Not data model — runtime validation |
| EC-2 (graceful degradation) | SoCLocationAudio I-LA5 (file fallback) + I-LA6 (existence cache at startup) |
