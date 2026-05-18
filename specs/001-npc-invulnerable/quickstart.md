# Quickstart: F1 NPC Invulnerable — Verification Flow

**Feature**: F1
**Purpose**: Пошаговая инструкция проверки что F1 implementation работает.
**Audience**: тестер / разработчик после `/speckit.implement`

---

## 0. Pre-flight

Что должно быть готово:

- [ ] F0 (cleanup) мёрджен в `main`
- [ ] Ветка `feature/npc-invulnerable` чекаут'ена
- [ ] `/speckit.implement` выполнен (см. контракты в `contracts/`)
- [ ] Файлы созданы в `mods-source/Z_SoC_1.2_Dev/`:
  - `gamedata/configs/scripts/escape/mod_esc_stalker_fox.ltx`
  - `gamedata/configs/scripts/escape/mod_esc_fanat.ltx`
  - `gamedata/configs/scripts/escape/mod_esc_lager_shustryi.ltx`
  - `gamedata/configs/scripts/escape/mod_esc_corps_wounded.ltx`
  - `gamedata/configs/info_portions/info_escape_soc12.xml`
- [ ] `system.ltx` обновлён (добавлен `info_escape_soc12` в `[info_portions] files`)

---

## 1. Launch sequence

### 1.1 Запуск через MO2

```
1. Открыть A.N.T.H.O.L.O.G.Y_2.0/ModOrganizer.exe
2. Убедиться что Z_SoC_1.2_Dev включён (галочка в списке модов)
3. Убедиться что Z_SoC_1.2_Dev в самом низу load order (грузится последним)
4. Нажать "Run" → "AnomalyLauncher.exe"
```

### 1.2 Anomaly Launcher

```
1. Difficulty: Stalker (стандарт)
2. Mode: Story (для тестов F1) — или Warfare для Test 4
3. Faction: Loner (Одиночка) — стандарт для эскейпа
4. Start location: Cordon Loner Camp (Кордон, лагерь одиночек)
5. Кнопка "Begin Journey"
```

### 1.3 DLTX activation check

После загрузки в главное меню или сразу после загрузки игры:

```
1. Открыть _appdata_/logs/xrEngine.log (или последний xray_*.log)
2. Grep по "DLTX" или "mod_esc"
3. Ожидаемо: видим строки вида:
   [DLTX] Loaded mod_esc_stalker_fox.ltx
   [DLTX] Patched section [walker@esc_stalker_fox] from mod_esc_stalker_fox.ltx
   ...
4. Если НЕТ — DLTX не подхватил наши patches. Проверить:
   - Префикс файла = mod_ (обязательно!)
   - Файл в правильной папке
   - AOEngine версия поддерживает DLTX
```

---

## 2. Test cases

### Test 1: Лис переживает атаку собак (CRITICAL)

**Steps**:
1. Новая игра, бежать к лагерю одиночек
2. Через console: `give_info soc_start` (если не выдан автоматически)
3. Через console: `give_info escape_stalker_dog_spawn`
4. Это запустит `esc_dogs_fox_attack.ltx` → собаки заспавнятся
5. Подождать 30 секунд (собаки добегут до Лиса)
6. Бежать к Лису (esc_smart_terrain_8_6)
7. **Expected**: Лис жив. В логах нет `[A-LIFE] esc_fox died`.
8. **Fail mode**: если Лис мёртв → invulnerable не работает в офлайне → добавить scripted protection (см. research.md §4)

### Test 2: Лис смертен после квеста

**Steps**:
1. Console: `give_info escape_stalker_done`
2. Подойти к Лису
3. Выстрелить из стартового pm 3-5 раз
4. **Expected**: Лис умирает. В логах `[A-LIFE] esc_fox died`.

### Test 3: Шустрый выживает в плену

**Steps**:
1. Новая игра, не идти на АТП
2. Подождать 30 минут реального времени (или ускорить через `g_time_factor 10`)
3. Бежать к АТП (esc_smart_terrain_7_11)
4. **Expected**: Шустрый жив, в позе пленника, диалог `escape_shustryi_start` доступен

### Test 4a: Фанат (simulation variant) в Warfare — старт игры (CRITICAL для F1 цели)

> **NPC target**: `esc_2_12_stalker_fanat` — simulation-space Фанат, активен со старта игры.
> Патчится `mod_esc_2_12_stalker_fanat.ltx`. Это **основной** тест — без патча Фанат mortal с первой минуты.

**Steps**:
1. **Перезапустить игру с Warfare режимом** через Anomaly Launcher
2. На главном экране → MCM → Warfare → включить
3. Новая игра
4. Бежать к деревне Новичков (центр Кордона)
5. Через console: спавнить агрессивных бандитов рядом
6. Бандиты атакуют деревню
7. **Expected**: Фанат жив через 10 минут активной перестрелки в деревне
8. **Fail mode**: Фанат мёртв → mod_esc_2_12_stalker_fanat.ltx не активируется или DLTX не подхватывает

**Verification**:
- `_appdata_/logs/xrEngine.log` содержит `DLTX: Loading mod_esc_2_12_stalker_fanat.ltx`
- NPC с профилем Фаната стоит на месте и не падает в бою
- Console: `g_debug 1` → проверить `invulnerable = true` для esc_2_12_stalker_fanat_squad

### Test 4b: Фанат (post-DV variant) в Warfare — после Тёмной Долины

> **NPC target**: `esc_fanat` — респавнится после возвращения из Тёмной Долины.
> Патчится `mod_esc_fanat.ltx`. Secondary test — подтверждает что оба варианта покрыты.

**Steps**:
1. Test 4a PASS + пройти сюжет до возвращения из Тёмной Долины
2. Вернуться на Кордон, Фанат респавнится через `esc_return_from_dv.ltx`
3. Спавнить бандитов через console, дождаться атаки на деревню
4. **Expected**: Фанат жив через 10 минут
5. **Fail mode**: Фанат мёртв → mod_esc_fanat.ltx не работает для post-DV variant

**Verification**:
- `xrEngine.log` содержит `DLTX: Loading mod_esc_fanat.ltx`
- Console: `give_info escape_lager_leader_done` → Фанат становится mortal (both variants)

### Test 5: Толик и wounded-state совместимость

**Steps**:
1. Новая игра, спавн в стартовом домике
2. Проверить визуально что Толик лежит в wounded-анимации (кровь, лежит)
3. Подойти к Толику
4. Должно прозвучать `play_sound(tolik_help_tutor)` (триггер на `on_actor_dist_le = 10`)
5. **Expected**: Толик в wounded-state корректно реагирует на approach
6. Через console: `spawn_section esc_bandit_squad near_actor` (спавнить врагов)
7. Враги атакуют Толика
8. **Expected**: Толик жив, продолжает быть в wounded-state

### Test 6: Save/load consistency

**Steps**:
1. Новая игра, добежать до Лиса, проверить что жив
2. Сохранить (`save_game test_f1_1`)
3. Console: `give_info escape_stalker_done`
4. Выстрелить в Лиса 5 раз — он умирает
5. Загрузить `test_f1_1`
6. **Expected**: Лис снова жив (info_portion исчез из сейва → invulnerable восстановлена)
7. Снова добежать к Лису → жив

### Test 7: 10 часов без вылетов (final acceptance)

**Steps**:
1. Новая игра
2. Играть нормально 10 часов игрового времени (можно ускорить через `g_time_factor 5` для теста)
3. **Expected**: ноль вылетов, ноль ошибок в логах связанных с защищёнными NPC

---

## 3. Acceptance criteria mapping

| Spec SC | Test |
|---------|------|
| SC-001 (Лис жив через 60 мин) | Test 1 |
| SC-002 (Проводник доступен после X-16) | N/A — Проводник DEFER в F4 |
| SC-003 (Бес доступен) | N/A — Бес DEFER в F4 |
| SC-004 (Крот доступен у X-18) | N/A — Крот SKIP (уже защищён в Anthology) |
| SC-005 (NPC умирает после квеста) | Test 2 |
| SC-006 (0 вылетов за 10 часов) | Test 7 |
| SC-007 (Save/load) | Test 6 |

Также F1-specific:
- Test 3 → Шустрый в плену (SC-001 эквивалент для Шустрого)
- Test 4 → Фанат в Warfare (главная цель F1: переопределить Anthology bug)
- Test 5 → Толик wounded compatibility

---

## 4. Failure recovery

Если что-то сломалось:

### 4.1 DLTX не подхватил patches
- Проверить префикс: `mod_*` обязателен
- Проверить путь: `mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/`
- Проверить MO2: Z_SoC_1.2_Dev в самом низу load order

### 4.2 Лис всё равно умирает
- Возможная причина: офлайн a-life cleanup (см. research.md §4)
- Решение: добавить `valera_protector_squad.script` со скриптовым перехватом on_squad_death
- Это **новая задача** в `/speckit.tasks` (T-009) если воспроизводится

### 4.3 Игра вылетает на старте
- Проверить логи: `_appdata_/logs/xrEngine.log` последние строки
- Типичные причины:
  - Синтаксическая ошибка в .ltx файле (опечатка)
  - Невалидный info_portion ID в XML
  - DLTX `!` синтаксис не распознан (старая AOEngine версия)

### 4.4 Rollback to baseline
Полный откат F1:
```powershell
cd D:\Games\A.N.T.H.O.L.O.G.Y.2.0\stalker-soc-on-cop
git switch main
# Файлы F1 не существуют в main → Anthology baseline восстановлен
```

Если нужно сохранить ветку для дебага, но временно отключить:
```powershell
# В MO2 — снять галочку с Z_SoC_1.2_Dev
# Или удалить файлы патчей:
cd mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape
rm mod_esc_*.ltx
```

---

## 5. Sign-off

F1 закрыт когда:
- [ ] Все 7 тестов пройдены (где applicable)
- [ ] Логи xrEngine.log за 10 часов игры — без ошибок про защищаемых NPC
- [ ] Spec SC-001..SC-007 (mapping в §3) — все verified или explicitly N/A
- [ ] roadmap.md обновлён: F1 → ✅ Done
- [ ] Ветка `feature/npc-invulnerable` готова к merge в main
