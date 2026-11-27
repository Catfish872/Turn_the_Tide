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
for suite in test_combat test_content_store test_content_downloader test_content_save_guard; do
    run_godot --script "tests/$suite.gd"
done
for suite in test_content_release test_content_bootstrap test_content_signing; do
    python3 "tests/$suite.py"
done
python3 .github/scripts/test_upload_content_objects.py
