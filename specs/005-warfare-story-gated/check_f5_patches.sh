#!/bin/bash
# F5: Warfare Story-Gated Progressive Unlock — Offline DLTX Validation
# Feature: 005-warfare-story-gated | Phase 5
# Usage: bash check_f5_patches.sh

set -euo pipefail

BASE="mods-source/Z_SoC_1.2_Dev/gamedata/configs/misc/simulation_objects_props"
ERRORS=0
PASS=0

echo "=== F5 DLTX Patch Validation ==="
echo ""

# Check all 9 files exist
echo "--- File existence ---"
FILES=(
    "mod_simulation_objects_props_escape_2_smart.ltx"
    "mod_simulation_objects_props_garbage_2_smart.ltx"
    "mod_simulation_objects_props_bar_2_smart.ltx"
    "mod_simulation_objects_props_yantar_2_smart.ltx"
    "mod_simulation_objects_props_l04_darkvalley_1_region.ltx"
    "mod_simulation_objects_props_l08_yantar_1_region.ltx"
    "mod_simulation_objects_props_az_radar_1_region.ltx"
    "mod_simulation_objects_props_l11_pripyat_1_region.ltx"
    "mod_simulation_objects_props_l12u_sarcofag_1_region.ltx"
)

for f in "${FILES[@]}"; do
    if [ -f "$BASE/$f" ]; then
        echo "  [OK] $f"
        PASS=$((PASS+1))
    else
        echo "  [FAIL] $f — MISSING"
        ERRORS=$((ERRORS+1))
    fi
done
echo ""

# Check section counts
echo "--- Section counts ---"
declare -A EXPECTED=(
    ["mod_simulation_objects_props_escape_2_smart.ltx"]=4
    ["mod_simulation_objects_props_garbage_2_smart.ltx"]=1
    ["mod_simulation_objects_props_bar_2_smart.ltx"]=2
    ["mod_simulation_objects_props_yantar_2_smart.ltx"]=1
    ["mod_simulation_objects_props_l04_darkvalley_1_region.ltx"]=27
    ["mod_simulation_objects_props_l08_yantar_1_region.ltx"]=20
    ["mod_simulation_objects_props_az_radar_1_region.ltx"]=40
    ["mod_simulation_objects_props_l11_pripyat_1_region.ltx"]=22
    ["mod_simulation_objects_props_l12u_sarcofag_1_region.ltx"]=4
)

for f in "${FILES[@]}"; do
    if [ -f "$BASE/$f" ]; then
        count=$(grep -c '^\!\[' "$BASE/$f" 2>/dev/null || echo 0)
        expected=${EXPECTED[$f]:-0}
        if [ "$count" -eq "$expected" ]; then
            echo "  [OK] $f: $count sections"
            PASS=$((PASS+1))
        else
            echo "  [FAIL] $f: $count sections (expected $expected)"
            ERRORS=$((ERRORS+1))
        fi
    fi
done
echo ""

# Check sim_avail syntax in all files
echo "--- sim_avail syntax ---"
total_sim=$(grep -c "sim_avail" "$BASE"/mod_simulation_objects_props_*.ltx 2>/dev/null | tail -1 | cut -d: -f2 | tr -d ' ')
bad_syntax=$(grep "^sim_avail" "$BASE"/mod_simulation_objects_props_*.ltx 2>/dev/null | grep -c "{+" || true)
total_lines=$(grep -c "^sim_avail" "$BASE"/mod_simulation_objects_props_*.ltx 2>/dev/null | awk -F: '{s+=$2} END{print s}')
bad_count=$((total_lines - bad_syntax))
if [ "$bad_count" -eq 0 ]; then
    echo "  [OK] All sim_avail lines use conditional syntax {+<info>} true, false"
    PASS=$((PASS+1))
else
    echo "  [FAIL] $bad_count sim_avail lines missing conditional syntax"
    ERRORS=$((ERRORS+1))
fi
echo ""

# Check F1 coexistence — F5 files must NOT touch F1 files
echo "--- F1 coexistence ---"
F1_FILES=(
    "mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_sidorovich.ltx"
    "mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_2_12_stalker_fanat.ltx"
    "mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_corps_wounded.ltx"
    "mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_fanat.ltx"
    "mods-source/Z_SoC_1.2_Dev/gamedata/configs/scripts/escape/mod_esc_lager_shustryi.ltx"
)

# Verify F1 files don't contain sim_avail
f1_conflict=0
for f in "${F1_FILES[@]}"; do
    if [ -f "$f" ]; then
        if grep -q "sim_avail" "$f" 2>/dev/null; then
            echo "  [FAIL] $f contains sim_avail — F5/F1 conflict!"
            f1_conflict=$((f1_conflict+1))
        fi
    fi
done
if [ "$f1_conflict" -eq 0 ]; then
    echo "  [OK] F1 files contain no sim_avail — zero conflict with F5"
    PASS=$((PASS+1))
else
    ERRORS=$((ERRORS+1))
fi
echo ""

# Check no Lua orchestrator was created (pure DLTX path)
echo "--- Lua orchestrator check ---"
if [ -f "mods-source/Z_SoC_1.2_Dev/gamedata/scripts/warfare_story_gates.script" ]; then
    echo "  [INFO] warfare_story_gates.script EXISTS — Lua fallback active"
else
    echo "  [OK] No warfare_story_gates.script — pure DLTX confirmed"
    PASS=$((PASS+1))
fi
echo ""

# Summary
echo "=== Validation Summary ==="
echo "  PASS: $PASS"
echo "  FAIL: $ERRORS"
if [ "$ERRORS" -eq 0 ]; then
    echo "  RESULT: ALL CHECKS PASSED ✅"
else
    echo "  RESULT: $ERRORS FAILURES — fix before playtest ❌"
fi
