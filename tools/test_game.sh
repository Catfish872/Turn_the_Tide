#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
log=$(mktemp)
trap 'rm -f "$log"' EXIT
run_godot() {
    timeout 45 godot --headless --path . "$@" > "$log" 2>&1 || { cat "$log"; return 1; }
    cat "$log"
    ! grep -E '(^ERROR:|SCRIPT ERROR:)' "$log"
}
run_godot --editor --import
run_godot --quit-after 10
for suite in test_game_audio test_harbor_inventory test_loot_grid test_void_rift_salvage_art test_actor_presentation test_gear_catalog test_forge_materials test_enhancement capture_salvage test_reward_loop test_combat test_mobile_input test_transition_input test_knight_trial test_full_body_motion test_awakening_cutin test_salvage_journal test_supplies test_character_stats test_room_plates test_adventure test_commissions test_economy test_towns_v012 test_progress_roundtrip test_dungeon_depth test_dungeon_rank_runtime test_regional_abyss test_endurance test_forest test_forge test_snow test_abbey test_front test_end_rework test_corridors test_abyss_lance test_content_store test_content_downloader test_content_save_guard; do
    run_godot --script "tests/$suite.gd"
done
for suite in test_content_release test_content_bootstrap test_content_signing; do
    python3 "tests/$suite.py"
done
python3 .github/scripts/test_upload_content_objects.py
