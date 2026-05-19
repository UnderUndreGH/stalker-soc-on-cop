# Contract: Location Manifest (16 ТЧ-локаций status)

**Feature**: F4 (US-3, FR-020..023)

Статус каждой из 16 ТЧ-локаций в Anthology порте. Не Lua/LTX implementation, а **документация для testing** + помощь implement-фазе.

---

## §1. Manifest table

| # | Level name (engine) | Russian name | Status (QS-4 pending) | Critical path | Level changers (in) | Level changers (out) | Key NPCs | Notes |
|---|---------------------|--------------|----------------------|---------------|---------------------|----------------------|----------|-------|
| 1 | `escape` | Кордон | ⏳ assumed `present` | ✓ | (новая игра) | `garbage`, `agroprom` | Сидорович, Шустрый (F2), Толик (F1), Фанат (F1), Лис (F1) | Q2=A: расширенная Anthology геометрия |
| 2 | `garbage` | Свалка | ⏳ `present` | ✓ | `escape`, `agroprom` | `escape`, `agroprom`, `darkvalley` | Барин | F4 NPC: Барин с DLTX patch |
| 3 | `agroprom` | Агропром | ⏳ `present` | ✓ | `escape`, `garbage`, `military` (Дикая) | `garbage`, `agroprom_underground` | — | — |
| 4 | `agroprom_underground` | Подземелья Агропрома | ⚠️ may be `merged_with agroprom` | ✓ partial | `agroprom` | `agroprom` | — | Quick-scan QS-4 verify |
| 5 | `darkvalley` | Тёмная Долина | ⏳ `present` | ✓ | `garbage`, `bar` | `garbage`, `bar`, `x18` | — | — |
| 6 | `x18` | X18 Лаборатория | ⏳ `present` | ✓ | `darkvalley` (story-trigger) | `darkvalley` | Призрак (cutscene) | — |
| 7 | `bar` | Бар "100 рентген" | ⏳ `present` | ✓ | `darkvalley`, `military` | `darkvalley`, `military`, `yantar`, `agroprom` | — | — |
| 8 | `military` | Дикая Территория | ⚠️ may be `merged_with bar` or `missing` | ✗ | `bar`, `agroprom` | `bar`, `agroprom` | — | QS-4 verify; не critical path, OK if merged |
| 9 | `yantar` | Янтарь | ⏳ `present` | ✓ | `bar` | `bar`, `x16` (story-trigger) | Сахаров, Доктор | F4 NPCs: Сахаров (always), Доктор (QS-6 verify) |
| 10 | `x16` | X16 Лаборатория | ⏳ `present` | ✓ | `yantar` (story-trigger) | `yantar` | — | — |
| 11 | `radar` | Радар | ⏳ `present` | ✓ | `bar` (after X16 quest), `cnpp` | `bar`, `x10` (story-trigger) | — | — |
| 12 | `x10` | X10 Лаборатория | ⏳ `present` | ✓ | `radar` (story-trigger) | `radar`, `cnpp` (story-trigger) | Стрелок | F4 NPC: Стрелок |
| 13 | `pripyat` | Припять | ⚠️ may be `merged_with cnpp` | ✗ | `radar` | `cnpp` | — | QS-4 verify; не critical path в minimal scope |
| 14 | `cnpp` | ЧАЭС | ⏳ `present` | ✓ | `radar`, `pripyat`, `x10` | `sarcophagus` | — | Финальная зона перед эндингами |
| 15 | `military_2` | Армсклады | ⚠️ may be `missing` or `merged` | ✗ | `bar`, `darkvalley` | `bar`, `darkvalley` | — | Side-location, OK if missing |
| 16 | `sarcophagus` | Саркофаг | ⏳ `present` | ✓ | `cnpp` (story-trigger) | (финал) | — | Endings dispatcher trigger point |

**Status legend**:

- ✅ `present` — локация полностью в Anthology, jump_to_level работает.
- ⏳ `assumed present` — default assumption, нужен QS-4 verify.
- ⚠️ may be `merged` / `missing` — known risk, fix on implement-фазе.

---

## §2. Critical path locations (11 из 16)

Для US-1 SC-001 (passable plot) обязательны:

1. escape (Кордон)
2. garbage (Свалка)
3. agroprom (Агропром)
4. agroprom_underground (Подземелья Агропрома) — partial OK if merged
5. darkvalley (Тёмная Долина)
6. x18 (X18)
7. bar (Бар)
8. yantar (Янтарь)
9. x16 (X16)
10. radar (Радар)
11. x10 (X10)
12. cnpp (ЧАЭС)
13. sarcophagus (Саркофаг)

**Side locations** (не критичны для US-1):

- military (Дикая Территория)
- pripyat (Припять) — может быть merged with cnpp
- military_2 (Армсклады)

**SC-020 partial pass criteria**:

- Минимум 11/16 (critical path + 3 side) `present` для full pass.
- 8-10/16 = partial pass (US-1 MVP OK, US-3 marked as incomplete).
- <8/16 = fail, требует extra Anthology work (out of F4 scope).

---

## §3. Level changers matrix

Стандартная ТЧ-progression flow (примерные пути, точные level_changers — verify QS-4):

```text
escape ↔ garbage ↔ agroprom ↔ agroprom_underground
  ↑               ↓
  └── (one-way return after agroprom)
garbage ↔ darkvalley ↔ x18 (story-triggered)
darkvalley ↔ bar ↔ yantar ↔ x16 (story-triggered)
bar ↔ military (Дикая)
bar ↔ radar ↔ x10 (story-triggered)
radar ↔ cnpp
cnpp → sarcophagus (one-way, story-triggered, → endings)
```

**One-way transitions** (engine special):

- `agroprom → agroprom_underground` (после quest start)
- `darkvalley → x18` (после quest "Найти проводника")
- `yantar → x16` (после quest "Деактивировать выжигатель")
- `radar → x10` (после quest "Найти Стрелка")
- `cnpp → sarcophagus` (финальная катсцена)

Возврат с этих переходов либо blocked (sarcophagus), либо restricted (только если есть quest item).

---

## §4. Quick-scan QS-4 procedure

На implement-фазе:

1. Open `[ANT]/gamedata/configs/levels.ltx`, list all `[level_<name>]` entries.
2. Cross-reference с manifest table (§1).
3. Update Status column:
   - Найдена entry → `present`
   - Не найдена + check `[level_<other>]` для возможного merge → `merged_with X`
   - Отсутствует полностью → `missing`
4. Update doc, commit, run regression `jump_to_level <name>` test for each "present" location.

**Acceptable findings**:

- 16/16 present → ideal, SC-020 full pass.
- 13-15 present (некоторые merged) → SC-020 partial pass, FR-022 known-limitations note.
- <13 present → escalate, может быть Anthology порт incomplete → review F4 scope.

---

## §5. Cross-references

| Spec FR | Manifest section |
|---------|------------------|
| FR-020 (16 locations) | §1 full table |
| FR-021 (level changers) | §3 matrix |
| FR-022 (missing locations as known limit) | §4 QS-4 protocol |
| FR-023 (jump_to_level DEV cmd) | [dev_commands.contract.md §3](./dev_commands.contract.md) |
| SC-020 (16/16 jumps работают) | §2 partial pass criteria |
| SC-021 (10+ critical path level changers) | §3 critical path subset |
| US-3 acceptance | Full manifest |

---

## §6. Invariants

- INV-LM1: Manifest — статичный document, не Lua код (engine не читает).
- INV-LM2: Каждая локация имеет unique engine `level_name`.
- INV-LM3: Critical path locations (column "Critical path = ✓") MUST быть `present` для US-1 SC-001 pass.
- INV-LM4: Manifest updates через `/speckit.diff` показывают как реальный Anthology порт мaping evolution.
- INV-LM5: Quick-scan QS-4 finalizes manifest перед `/speckit.implement` gate.
