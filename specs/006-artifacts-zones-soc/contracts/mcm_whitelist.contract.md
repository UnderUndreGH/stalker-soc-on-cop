# Contract: MCM Category Visibility Whitelist (Фильтрация MCM)

**Feature**: F6 — 006-artifacts-zones-soc
**Scope**: MCM category whitelist — UI-only hiding, config untouched
**User Story**: US-4 — Anomaly Chrome Removal
**Related**: FR-011, FR-012, FR-016

---

## §1. Purpose / Назначение

Whitelist-стратегия фильтрации MCM категорий: показываем только SoC-релевантные категории, все остальные скрыты из UI. Config keys не трогаются — скрытие UI-only (FR-012). Категория "Advanced" позволяет восстановить Anomaly UI (FR-016).

---

## §2. Whitelist table

| category_id | display_name | soc_relevance_reason |
|-------------|-------------|----------------------|
| `hud` | HUD | F3a HUD — SoC-relevant |
| `weapons` | Оружие | Core SoC gameplay |
| `artifacts` | Артефакты | Core SoC mechanic |
| `audio` | Звук | F6 audio overlay config |
| `controls` | Управление | Input mapping |
| `gameplay` | Геймплей | General gameplay settings |
| `graphics` | Графика | Render settings |
| `interface` | Интерфейс | UI settings |
| `advanced` | Дополнительно (SoC) | F6 "Advanced" toggle — restore Anomaly UI (FR-016) |

**Deny-by-default**: все category_id НЕ в whitelist → скрыты из UI (FR-011).

> Точный список категорий — TBD plan-phase MCM scan (~50+ категорий в Anomaly). Выше — preliminary whitelist из data-model.md.

---

## §3. Hiding mechanism

### Lua callback

```lua
-- File: mods-source/Z_SoC_1.2_Dev/gamedata/scripts/soc_mcm_whitelist.script

local WHITELIST = {
    hud = true,
    weapons = true,
    artifacts = true,
    audio = true,
    controls = true,
    gameplay = true,
    graphics = true,
    interface = true,
    advanced = true,
}

function on_mcm_init()
    -- Iterate all registered MCM categories
    -- For each category_id NOT in WHITELIST:
    --   Set category visibility = false (UI-only)
    -- Do NOT remove/modify config keys (INV-W2)
    -- If "Advanced" toggle in 'advanced' category is ON:
    --   Restore all hidden categories (FR-016, EC-5)
end
```

### Mechanism details

1. **Hook timing**: `on_mcm_init` fires after MCM registers all categories → F6 iterates and hides non-whitelisted.
2. **UI-only**: hiding sets `visible = false` on MCM category node. Config registration remains intact.
3. **Advanced toggle**: `advanced` category contains boolean toggle `restore_anomaly_ui`. When `true` → all categories restored to visible.
4. **Pure Lua**: no DLTX file is used for MCM hiding. DLTX patches are parsed once at load time and cannot be dynamically toggled at runtime. The Lua `on_mcm_init` callback handles both hiding and restoring, enabling the Advanced toggle to work correctly.

---

## §4. Invariants

| ID | Invariant | Rationale |
|----|-----------|-----------|
| INV-W1 | Deny-by-default: всё НЕ в whitelist скрыто | FR-011: whitelist strategy — explicit opt-in |
| INV-W2 | Config keys не трогаются — только UI visibility | FR-012: hidden categories remain functional (EC-3) |
| INV-W3 | Категория `advanced` содержит toggle для восстановления Anomaly UI | FR-016, EC-5: users can opt back in |
| INV-W4 | Скрытие = UI-only, не удаляет MCM registration | EC-3: other mods may depend on MCM categories |

---

## §5. Cross-references

| Ref | Direction | Description |
|-----|-----------|-------------|
| FR-011 | spec → this | Whitelist strategy for MCM categories |
| FR-012 | spec → this | Hidden categories remain functional |
| FR-016 | spec → this | Advanced toggle to restore Anomaly UI |
| FR-004 | spec → this | Hide Warfare/Survival mode toggles |
| I-MCM1..I-MCM5 | data-model → this | MCMCategoryVisibility entity invariants |
| F5 | dependency | Warfare category hidden but system active underneath |
| EC-3 | spec → this | Other mods may depend on MCM categories |

---

## §6. Quick-scan dependencies

| QS ID | Question | Impact on this contract |
|-------|----------|------------------------|
| QS-5 | What is the full list of MCM category_ids registered in Anomaly 1.5.3? Directly fills the deny-list (everything NOT in whitelist). Need grep of `mod_system_mcm*.ltx` files. |
