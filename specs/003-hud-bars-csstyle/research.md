# Research: F3a — HUD-полосы ЧН-стиля

**Feature**: 003-hud-bars-csstyle
**Phase**: 0 (Outline & Research)
**Last updated**: 2026-05-19

---

## Цель

Закрыть все NEEDS CLARIFICATION из Technical Context и зафиксировать архитектурные решения с обоснованием. Каждое решение → Decision + Rationale + Alternatives considered. Где требуется проверка на реальном движке — отмечено как **quick-scan**, fold-in на этапе `/speckit.implement`.

---

## R-1: Slot-independent чтение durability надетого outfit (US-2 FR-011, A-5)

**Проблема**: текущий код `valera_protector.script` v10 строка 128 использует `db.actor:item_in_slot(7)` для outfit. В `mods-source/Z_SoC_1.2_Dev/gamedata/configs/system.ltx:132` явно `slot_active_7 = false` (outfit slot деактивирован). Значит `item_in_slot(7)` либо возвращает `nil`, либо возвращает мусор. Полоска брони всегда показывает 0%, даже когда у игрока надет экзоскелет.

**Decision**: Slot-loop iteration + class filter.

```lua
-- valera_hud_utils.script (псевдокод)
local function find_equipped_outfit(actor)
    if not actor then return nil end
    for slot_idx = 1, 14 do  -- 14 slots по system.ltx, диапазон stable
        local item = actor:item_in_slot(slot_idx)
        if item and IsOutfit(item) then
            return item
        end
    end
    return nil
end
```

`IsOutfit(item)` — стандартная Anomaly utility-функция из `utils_item.script` (или `xr_class_filters`). Возвращает `true` если у `item` class равен одному из outfit-классов (`O_STLK`, `O_LIGHT`, `O_NORM`, `O_HEAVY`, etc.).

**Rationale**:

- **Slot-loop** независим от значения `slot_active_*` в `system.ltx` — `item_in_slot(N)` корректно возвращает item даже для деактивированных slot-ов, если предмет туда положен (`slot_active = false` значит UI не показывает этот slot, но движок может туда класть).
- **IsOutfit** — стандартный фильтр Anomaly. Работает по `ini_file:r_string(section, "kind")` или `class_id`.
- Цикл из 14 итераций — пренебрежимая стоимость на per-frame update (≤14 method calls × ~10ns = <1µs).
- При смене outfit найдётся в первом попавшемся slot-е, где он реально лежит — независимо от `slot_active_*` конфигурации.

**Alternatives considered**:

- **iterate_inventory с filter**: `db.actor:iterate_inventory(function(_, item) if IsOutfit(item) then return item end end, db.actor)`. **Rejected**: итерирует ВЕСЬ инвентарь (рюкзак включительно), будет находить outfit-ы в рюкзаке (которые не надеты). Нужна дополнительная проверка `:is_in_slot()` или `:condition()` ≠ default — добавляет сложности.
- **Event-listener `actor_on_item_take` / `actor_on_item_drop`**: подписаться на смену outfit, кэшировать ссылку. **Rejected**: требует state management в HUD, добавляет риск рассинхрона при load save (callback не вызывается на load, нужен ручной refresh в `actor_on_first_update`). Slot-loop проще.
- **Anomaly-specific helper**: `actor_effects.get_outfit(actor)` (если существует) или эквивалент. **Quick-scan needed**: проверить наличие helper в `[ANT]` базе. Если есть — заменим slot-loop на helper. Если нет — slot-loop остаётся.
- **Активировать `slot_active_7 = true` в нашем `system.ltx`**: **Rejected на этой фазе** — Q11 в roadmap не разрешён, активация может сломать F3b (гибридный UI, который, видимо, использует кастомный slot). F3a должна работать с текущей `slot_active_7 = false` настройкой.

**Quick-scan**: подтвердить точное API `IsOutfit` или эквивалента. Кандидаты для grep в Anomaly базе: `IsOutfit`, `IsArmor`, `outfit_check`, `utils_item.is_outfit`, `actor_effects.get_outfit`.

---

## R-2: Resolution detection и адаптивное позиционирование (US-3 FR-020..023, A-6)

**Проблема**: текущий код `valera_protector.script` v10 строка 56 использует захардкоженные координаты `x=830, y=620, w=190, h=150`. На 16:9 1920×1080 — позиция близко к правому нижнему, но не идеально. На 21:9 3440×1440 — позиция уйдёт от правого края к центру. На 4:3 — может перекрыть счётчик патронов.

**Decision**: Использовать `device():width()` и `device():height()` для получения текущего разрешения. Позиционирование рассчитывается от **правого нижнего угла** через формулу:

```lua
-- valera_hud_utils.script (псевдокод)
local function get_screen_size()
    return device():width(), device():height()
end

-- Логические координаты HUD в base resolution (1920×1080):
local BASE_RES_W = 1920
local BASE_RES_H = 1080
-- Отступы HUD от правого нижнего угла (в пикселях base resolution):
local OFFSET_RIGHT = 250   -- ширина HUD-блока
local OFFSET_BOTTOM = 150  -- высота HUD-блока

local function compute_hud_position()
    local screen_w, screen_h = get_screen_size()
    -- Прижимаем к правому нижнему углу с фиксированным отступом:
    local x = screen_w - OFFSET_RIGHT
    local y = screen_h - OFFSET_BOTTOM
    return x, y
end
```

**Rationale**:

- `device():width()` / `device():height()` — стандартный X-Ray Lua API. Используется в `xr_main_menu`, `ui_options`, `ui_msg_box` повсеместно — гарантированно стабилен.
- Расчёт **от правого нижнего угла** (а не от центра / левого верхнего) гарантирует, что на ультрашироких разрешениях HUD прижимается к правому краю — соответствует FR-022.
- Логические координаты в пикселях (а не в процентах) — потому что X-Ray UI API работает в пикселях, и базовые HUD-элементы Anomaly (счётчик патронов и др.) тоже используют пиксельные координаты с привязкой к углам экрана. Соответствуем стандарту базы.
- Базовое разрешение 1920×1080 (16:9 FHD) — большинство игроков. Для других разрешений (4:3, 16:10, 21:9) автоматически работает через `screen_w - OFFSET_RIGHT`.

**Alternatives considered**:

- **Парсить `get_console():get_string("vid_mode")`**: возвращает строку вида "1920x1080" — нужен `string.match`. **Rejected**: дополнительный парсинг там, где есть прямой API.
- **Использовать `level.get_screen_width()` (если есть)**: **Rejected** — не стандартный API, неизвестная доступность.
- **Хранить координаты в процентах от размера экрана** (0.9 → 90% ширины): **Rejected** — на широких экранах процентное смещение даст разную абсолютную позицию относительно угла. Пиксельный отступ от угла стабильнее.
- **Использовать `SetWndRectScaled()` или эквивалент** (если X-Ray поддерживает auto-scaling): **Quick-scan needed**. Если такой API есть — заменим. Иначе ручной расчёт.

**Quick-scan**: подтвердить точные пиксельные размеры базового счётчика патронов в Anomaly HUD (чтобы рассчитать `OFFSET_BOTTOM` корректно). Кандидаты: `gamedata/configs/ui/ui_actor_menu_16.xml` или `ui_hud_*.xml` в `[ANT]/gamedata/configs/ui/`.

**Note**: На разрешении 4:3 (1024×768) расчёт даёт `x = 1024-250 = 774, y = 768-150 = 618` — HUD остаётся в правом нижнем. Базовый счётчик патронов на 4:3 может перекрыться — допустимый компромисс (4:3 — legacy fallback, не основной target, см. FR-023).

---

## R-3: Hybrid animation — мгновенно вниз, плавно вверх (FR-005, Clarifications Q3)

**Проблема**: текущий код `valera_protector.script` v10 строки 141-156 обновляет `SetWndRect()` мгновенно на каждый `Update()`. Нужна **hybrid анимация**: мгновенно при уменьшении значения, плавно (lerp 200мс) при увеличении.

**Decision**: На уровне класса `Bar` храним два значения — `displayed_value` (то, что рисуется) и `target_value` (актуальное значение из `db.actor`). На каждом frame-update вычисляем дельту. **[Review fix]**: добавлен per-bar `instant_when` policy — для HP/armor/stamina instant при decrease, для radiation instant при increase. Это корректно отражает FR-005 "рост радиации — мгновенное":

```lua
-- SoCHUD:UpdateBar(name, target_value, dt_seconds) (псевдокод)
function SoCHUD:UpdateBar(name, target_value, dt)
    local b = self.bars[name]
    target_value = clamp01(target_value)   -- nil-safe (review fix)
    
    -- Per-bar danger direction (review fix):
    local is_danger
    if b.instant_when == "increase" then
        is_danger = (target_value >= b.displayed_value)  -- radiation: increase is danger
    else
        is_danger = (target_value <= b.displayed_value)  -- HP/armor/stamina: decrease is danger
    end
    
    if is_danger then
        b.displayed_value = target_value  -- instant (danger direction)
    else
        -- Плавная анимация (recovery direction)
        b.displayed_value = lerp_toward(b.displayed_value, target_value, LERP_SPEED * dt, b.instant_when)
    end
    
    -- Применяем displayed_value к UI
    local new_w = math.ceil(b.max_w * b.displayed_value)
    -- ... SetWndRect ...
end
```

**Rationale**:

- **Linear interpolation** простая в реализации, хорошо выглядит для бар-индикаторов (не нужен ease-in-out для UI элементов).
- Скорость lerp 5 unit/sec (= 1.0 за 200мс) соответствует FR-005 "≤200мс ±50мс".
- Хранение `displayed_value` отдельно от `target_value` — стандартный паттерн для анимаций.
- Если `target` < `displayed` (потеря HP) — мгновенно копируем target в displayed: чёткая обратная связь. **[Review fix]**: для радиации — наоборот: если `target` > `displayed` (рост радиации = опасность) — мгновенно. Направление определяется per-bar `instant_when` атрибутом.
- `dt` (delta-time) вычисляется в callback (см. R-5) как `time_global() - last_update_time`, нормализованное в секунды.

**Alternatives considered**:

- **Постоянный lerp в обе стороны** (Q3 опция B, отклонена): **Rejected** — Clarifications Q3=C, маскирует резкие потери HP.
- **Step animation** (квантовое уменьшение по шагам 5%): **Rejected** — не lerp, не соответствует "плавно вверх".
- **Easing function (ease-out)**: **Rejected** — overkill для UI bar, linear выглядит OK.
- **Animation через X-Ray UI API** (если есть `CUIStatic:Animate` или эквивалент): **Quick-scan needed**. Если есть — заменим manual lerp. Иначе manual.

**Edge cases**:

- При load save — `displayed_value` нужно инициализировать сразу актуальным `target_value` (не лерпить от 1.0 → актуальное), иначе будет флэш-анимация (FR-031). Реализация: на `actor_on_first_update` после load — `b.displayed_value = b.target_value` мгновенно.
- При смерти ГГ — анимация остановится в `actor_on_net_destroy` (FR-032).

---

## R-4: Сосуществование с базовым HUD Anomaly (FR-041, EC-8, D-5)

**Проблема**: Anomaly базово рисует свои HP / стамину / радиацию в правом нижнем углу через `bind_stalker.script` + `ui_hud.script`. Наш SoCHUD рисуется через `get_hud():AddDialogToRender(...)` поверх. Если базовый Anomaly HUD имеет свои индикаторы в той же зоне — визуальный конфликт.

**Decision**: На этой фазе **не трогаем** базовый Anomaly HUD. Наш SoCHUD рендерится поверх. Quick-scan на implement-фазе определит конкретные позиции базовых индикаторов и решит:

- Если базовые индикаторы **в той же зоне** (правый нижний над патронами) — скрываем их через конфиг (MCM, ui_*.ltx override) или скриптом (`GameUI:ShowHealth(false)` или эквивалент).
- Если **не пересекаются** — оставляем как есть, наши полоски дополняют базовый HUD.

**Rationale**:

- Anomaly базовый HUD кастомизируем через MCM (Mod Configuration Menu) — игрок может сам отключить индикаторы. Если наш HUD идёт поверх и игрок не отключил базовые — это его выбор, мы не блокируем.
- Скрытие базовых индикаторов через скрипт инвазивно: `GameUI:ShowHealth(false)` ломает saves у других модов (если они полагаются на видимость базовых).
- Лучший паттерн — **смещение нашего HUD** так, чтобы он не перекрывал базовый. Это и есть R-2 (resolution-aware positioning с правильными offset-ами).

**Alternatives considered**:

- **Скрыть весь базовый Anomaly HUD скриптом**: **Rejected на v1.0** — слишком инвазивно. Возможный F3*.x позже.
- **Override `ui_hud.ltx`** в нашем моде: **Rejected** — Anthology имеет свой UI, перезапись сломает другие визуальные элементы.
- **MCM-настройка "скрыть базовые индикаторы"**: **Deferred** — F3a v1 без MCM, можно добавить в Phase 6 (F11.x опциональная).

**Quick-scan на implement-фазе**:

1. Сделать скриншот базового Anomaly HUD на 16:9 1920×1080 без нашего мода (или с DEV-флагом отключения SoCHUD).
2. Идентифицировать координаты базовых индикаторов HP / стамины / рад в правом нижнем.
3. Рассчитать наш `OFFSET_RIGHT`/`OFFSET_BOTTOM` так, чтобы не пересекаться.
4. Зафиксировать решение в `valera_hud_config.script` константами.

---

## R-5: Per-frame HUD update callback (FR-005, FR-031)

**Проблема**: текущий код использует только `GUI_on_show` / `GUI_on_hide` — callbacks для меню. Real-time HUD-обновление требует частого вызова `Update()` (например, 60Гц для плавной анимации).

**Decision**: Использовать `RegisterScriptCallback("actor_on_update", on_actor_update)` — стандартный per-frame callback Anomaly Monolith. Вызывается каждый кадр в `bind_stalker.actor_binder:update(delta)`.

```lua
function on_game_start()
    RegisterScriptCallback("actor_on_net_destroy", actor_on_net_destroy)
    RegisterScriptCallback("actor_on_update", on_actor_update)
    RegisterScriptCallback("GUI_on_show", on_gui_show)
    RegisterScriptCallback("GUI_on_hide", on_gui_hide)
    
    CreateTimeEvent("soc_hud_start", "soc_hud_start", 2.0, function()
        start_hud()
        return true
    end)
end

local last_update_time = nil
function on_actor_update()
    if not hud_instance or not hud_instance:IsVisible() then return end
    local now = time_global() / 1000  -- ms → sec
    local dt = (last_update_time and (now - last_update_time)) or 0.016
    last_update_time = now
    hud_instance:Update(dt)
end
```

**Rationale**:

- `actor_on_update` — Anomaly-родной callback, вызывается каждый кадр. Подтверждено по коду `_g.script`, `bind_stalker.script`.
- Частота 60Гц достаточна для плавности анимации (lerp с 200мс = 12 кадров).
- `time_global()` возвращает game time в миллисекундах — `/ 1000` для секунд, стандарт.
- `delta-time` накапливается между callback-вызовами, lerp работает корректно при любой частоте кадров (30/60/144 fps).

**Alternatives considered**:

- **`CreateTimeEvent` с интервалом 50мс (20Гц)**: **Rejected** — менее плавно, чем 60Гц. Хотя достаточно для бар-индикаторов, на быстрых движениях lerp будет ступенчатым.
- **`bind_stalker.actor_binder:update(delta)`** через override: **Rejected** — инвазивно, может ломать другие моды.
- **`RegisterScriptCallback("on_actor_update")`** (без `actor_` префикса): **Quick-scan needed** — точное имя callback может отличаться между версиями Anomaly. Проверить в `_g.script` / `xr_callback_registry`.

**Quick-scan**: подтвердить точное имя callback (`actor_on_update` vs `on_actor_update`) в Anomaly 1.5.3. Кандидаты: grep `RegisterScriptCallback.*actor` в `[ANT]/gamedata/scripts/`.

**Performance budget**: callback вызывается ~60 раз в секунду. Работа внутри callback:

- 1× `find_equipped_outfit` (slot-loop, 14 итераций × method call ≈ 1µs)
- 4× `Bar.UpdateBar` (lerp + SetWndRect, ≈ 5µs каждый = 20µs)
- Итого ~21µs per frame = 1.3ms per second. Pренебрежимо при 60fps бюджете 16.6ms.

---

## R-6: Bar texture и colored render (FR-003)

**Проблема**: текущий код использует `ui_inGame2_stamina_bar` для всех 4 баров, окрашивая через `SetTextureColor`. Это работает, но визуально может быть не идеально (текстура изначально серая градиентная, окраска через альфа-канал может приглушать цвета).

**Decision**: На v1 **оставляем `ui_inGame2_stamina_bar`** для всех 4 баров. Окраска через `SetTextureColor(GetARGB(255, R, G, B))` корректно работает для серой градиентной текстуры — она ведёт себя как mask, окрашивая в нужный цвет.

```lua
-- Цвета по FR-003:
local COLOR_HP    = GetARGB(255, 255,  50,  50)  -- красный
local COLOR_ARMOR = GetARGB(255,  50,  50, 255)  -- синий
local COLOR_PWR   = GetARGB(255,  50, 200, 255)  -- голубой
local COLOR_RAD   = GetARGB(255, 255, 200,  50)  -- жёлтый
```

**Rationale**:

- `ui_inGame2_stamina_bar` гарантированно есть в Anomaly базе (текущий код использует, работает).
- Серый градиент + SetTextureColor — стандартный паттерн X-Ray UI: текстура работает как `alpha mask`, цвет применяется по альфа-каналу.
- Никаких дополнительных текстурных файлов в нашем моде → меньше места, проще maintenance.

**Alternatives considered**:

- **Каждый бар = собственная текстура** (`ui_inGame2_health_bar` для HP, и т.п.): **Rejected** — Anomaly базовые текстуры для специфичных индикаторов могут иметь built-in цвет, который не перекрашивается чисто. Stamina-текстура серая нейтральная.
- **Создать кастомные текстуры в `Z_SoC_1.2_Dev/gamedata/textures/ui/`**: **Rejected на v1** — добавляет work-load на pixel-art (нужен 1-2 дня дизайна). Может быть в Phase 6 (опциональные доработки).
- **Простые цветные прямоугольники** через `CUIStatic:SetTextureColor` без текстуры: **Quick-scan needed** — некоторые версии X-Ray не позволяют CUIStatic без текстуры. Если можно — заменим, иначе остаёмся на stamina_bar.

---

## R-7: Архитектура модулей и Project Structure (FR-040..FR-044)

**Проблема**: текущий код v10 — монолит в одном файле `valera_protector.script` (156 строк). Для F3a нужно добавить slot-independent outfit reader, resolution adapter, hybrid animation, hide-labels — это удвоит размер. Без модульности файл станет неподдерживаемым.

**Decision**: Разделить F3a на 3 файла, аналогично F2 (`shustriy_*` pattern):

```text
mods-source/Z_SoC_1.2_Dev/gamedata/scripts/
├── valera_protector.script         # ✏️ EDIT — entry point, class SoCHUD, callbacks
├── valera_hud_config.script        # ➕ NEW — константы (цвета, размеры, базовая позиция, lerp_speed)
└── valera_hud_utils.script         # ➕ NEW — helpers: outfit reader, resolution adapter, lerp, clamp
```

**Rationale**:

- **Single Responsibility**: `valera_protector.script` отвечает за рендеринг и UI; `valera_hud_config` — за конфигурацию; `valera_hud_utils` — за вспомогательные функции, которые могут переиспользоваться в F3b/c/d/e.
- **Diff-friendly**: changes в `valera_hud_config` (например, изменение цвета) не трогают рендер. Изменения в renderer не трогают utils.
- **Тестируемость**: utils-функции (например, `find_equipped_outfit`) можно вызвать из console для верификации, не запуская весь HUD.
- **Расширяемость**: F3b/c/d/e могут использовать `valera_hud_utils.compute_hud_position()` без дублирования кода.

**Alternatives considered**:

- **Монолит (один файл)**: **Rejected** — превысит 300 строк, плохо поддерживается. F2 уже показала ценность разделения (5 файлов в `shustriy_*`).
- **Префикс `valera_f3a_*`**: **Rejected** — имена `valera_hud_*` лучше отражают назначение модуля; F3a — внутренняя ID, не должна светиться в именах файлов.
- **Папка `hud/`**: `gamedata/scripts/hud/protector.script` etc. **Rejected** — X-Ray engine требует flat namespace для scripts. Subdirectories не работают для autoload.

**Также `valera_config.script` получит новый флаг**:

```lua
DEV_F3A_VERBOSE = false  -- per-frame HUD log при `valera_config.log()`
```

---

## R-8: Quick-scan checklist для implement-фазы

Все unknowns, помеченные **Quick-scan needed** в R-1..R-6, собраны здесь:

| ID | Что проверить | Где искать | Влияние при не подтверждении |
|----|---------------|------------|-------------------------------|
| QS-1 | Имя utility-функции `IsOutfit` (или эквивалент) в Anomaly базе | `[ANT]/gamedata/scripts/utils_item.script`, `class_filters.script` | Заменим на manual class-id check |
| QS-2 | Helper `actor_effects.get_outfit(actor)` | `[ANT]/gamedata/scripts/actor_effects.script` | Slot-loop остаётся (R-1) |
| QS-3 | Точные пиксельные размеры базового счётчика патронов в HUD | `[ANT]/gamedata/configs/ui/ui_hud_*.xml`, `ui_actor_menu_16.xml` | Подберём `OFFSET_BOTTOM` эмпирически |
| QS-4 | Существование `CUIStatic:Animate` или аналога | grep `Animate` в `[ANT]/gamedata/scripts/*.script` | Manual lerp в R-3 остаётся |
| QS-5 | Точное имя callback per-frame (`actor_on_update` vs `on_actor_update`) | grep `RegisterScriptCallback.*actor` в `[ANT]/gamedata/scripts/` | Если другое имя — заменим в R-5 |
| QS-6 | Базовый HUD позиция: где рисуется HP/стамина в Anomaly Monolith | `[ANT]/gamedata/scripts/ui_hud.script`, `bind_stalker.script` | Сместим наш HUD во избежание перекрытий (R-4) |
| QS-7 | `CUIStatic` без текстуры — поддерживается? | grep `CUIStatic.*nil` в `[ANT]` | Если нет — остаёмся на stamina_bar (R-6) |

**Это не блокеры plan-фазы** — все решения зафиксированы с defaults; quick-scan только уточняет имена API. На implement-фазе любое расхождение fold-in без переписывания contracts.

---

## Резюме решений

| Тема | Решение |
|------|---------|
| R-1 | Slot-loop iteration с `IsOutfit` фильтром для outfit reading |
| R-2 | `device():width()`/`device():height()` + offset от правого нижнего угла |
| R-3 | Manual lerp: мгновенно вниз, plain linear interpolation 200мс вверх |
| R-4 | Не трогаем базовый Anomaly HUD; смещаем свой через `OFFSET_*` константы |
| R-5 | `RegisterScriptCallback("actor_on_update", ...)` 60Гц per-frame |
| R-6 | `ui_inGame2_stamina_bar` + `SetTextureColor` для всех 4 баров |
| R-7 | 3 файла: `valera_protector.script` + `valera_hud_config.script` + `valera_hud_utils.script` |

**Все NEEDS CLARIFICATION закрыты** на уровне defaults. Quick-scan на implement-фазе уточняет имена API без изменения архитектуры.
