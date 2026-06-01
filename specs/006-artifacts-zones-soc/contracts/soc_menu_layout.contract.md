# Contract: SoC Main Menu Layout Override (Главное меню)

**Feature**: F6 — 006-artifacts-zones-soc
**Scope**: XML DLTX override главного меню → SoC visual identity
**User Story**: US-1 — SoC Main Menu Experience
**Related**: FR-001, FR-002, FR-003, FR-004, FR-018

---

## §1. Purpose / Назначение

Заменить Anomaly main menu layout на SoC-аутентичный: фоновое изображение SoC, SoC main theme музыка, SoC-style кнопки (New Game / Load / Settings / Quit). Без переключателей режимов (Warfare, Survival). Анимации и переходы Anomaly/Anthology 2.0 сохранены (FR-018).

---

## §2. DLTX template

### Файл

```text
mods-source/Z_SoC_1.2_Dev/gamedata/configs/ui/mod_ui_main_menu_soc.xml
```

### XML structure

```xml
<!-- File: mod_ui_main_menu_soc.xml -->
<!-- Feature: F6 — SoC main menu layout override -->
<!-- Scope: US-1, FR-001, FR-002, FR-003, FR-004, FR-018 -->

<w>
    <!-- SoC background texture -->
    <background x="0" y="0" width="1024" height="768">
        <texture x="0" y="0" width="1024" height="768">ui\ui_static_main_menu</texture>
    </background>

    <!-- SoC-style button layout (no mode selection) -->
    <btn_new_game x="..." y="..." width="..." height="...">
        <text font="..." r="..." g="..." b="..." a="...">ui_mm_new_game</text>
        <texture_e>ui_button_main_e</texture_e>
        <texture_t>ui_button_main_t</texture_t>
        <texture_h>ui_button_main_h</texture_h>
    </btn_new_game>

    <btn_load x="..." y="..." width="..." height="...">
        <text ...>ui_mm_load_game</text>
        ...
    </btn_load>

    <btn_settings x="..." y="..." width="..." height="...">
        <text ...>ui_mm_options</text>
        ...
    </btn_settings>

    <btn_quit x="..." y="..." width="..." height="...">
        <text ...>ui_mm_quit</text>
        ...
    </btn_quit>

    <!-- NO btn_warfare, btn_survival, btn_mode_select — removed per FR-004 -->

    <!-- Anomaly/Anthology 2.0 animations preserved per FR-018 -->
    <!-- transition_animations: keep existing Anomaly animation nodes -->
</w>
```

### Музыка

SoC main theme loop через `music_theme` engine infrastructure:

```ini
; File: mod_system_music_theme_soc.ltx
; SoC main menu theme on loop

![main_menu]
music = music\theme\soc_main_theme
```

> Точные координаты кнопок (x, y, width, height), шрифты, цвета — TBD plan-phase из SoC оригинального `ui_main_menu.xml`. Выше — структурный шаблон.

---

## §3. Invariants

| ID | Invariant | Rationale |
|----|-----------|-----------|
| INV-M1 | Нет Warfare/Survival toggle-кнопок в XML | FR-004: режимы скрыты из UI (F5 Warfare активен под капотом) |
| INV-M2 | `background` texture path → файл существует в textures tree | Отсутствие = чёрный экран. Fallback + DEV_MODE warning при отсутствии (EC-2) |
| INV-M3 | `btn_new_game` → direct SoC storyline start, без intermediate screen | FR-003: no mode selection screen |
| INV-M4 | Anomaly transition animations сохранены (не удалены) | FR-018: keep technical enhancements, remove only where simpler |
| INV-M5 | `music_theme` loop = .ogg, loopable | FR-002: SoC main theme plays on loop |

---

## §4. Cross-references

| Ref | Direction | Description |
|-----|-----------|-------------|
| FR-001 | spec → this | SoC background + button layout |
| FR-002 | spec → this | SoC main theme music on loop |
| FR-003 | spec → this | New Game → direct start, no mode selection |
| FR-004 | spec → this | Hide Warfare/Survival toggles |
| FR-018 | spec → this | Preserve Anomaly animations |
| I-MA1 | data-model → this | background_image exists |
| I-MA2 | data-model → this | music_track loopable .ogg |
| I-MA3 | data-model → this | No Warfare/Survival buttons |
| I-MA4 | data-model → this | New Game → direct start |
| I-MA5 | data-model → this | Anomaly animations preserved |
| SoCMenuAsset | data-model → this | Singleton entity definition |
| F5 | dependency | Warfare toggle hidden but system active |

---

## §5. Quick-scan dependencies

| QS ID | Question | Impact on this contract |
|-------|----------|------------------------|
| QS-1 | Does SoC `ui_static_main_menu` texture exist in Anthology baseline? If NO → need porting from SoC installation. Directly fills `background` texture path. Placeholder used until resolved. |
