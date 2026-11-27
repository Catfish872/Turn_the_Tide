#!/usr/bin/env bash
set -euo pipefail
VERSION=4.7.2
BASE="https://github.com/godotengine/godot-builds/releases/download/${VERSION}-stable"
ENGINE="Godot_v${VERSION}-stable_linux.x86_64.zip"
TEMPLATES="Godot_v${VERSION}-stable_export_templates.tpz"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
for asset in SHA512-SUMS.txt "$ENGINE" "$TEMPLATES"; do
  curl --fail --location --retry 3 --proto '=https' --tlsv1.2 "$BASE/$asset" -o "$WORK/$asset"
done
python3 - "$WORK" "$ENGINE" "$TEMPLATES" <<'PY'
import hashlib, pathlib, sys
root = pathlib.Path(sys.argv[1])
pinned = {
    'Godot_v4.7.2-stable_linux.x86_64.zip': '9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65',
    'Godot_v4.7.2-stable_export_templates.tpz': 'ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079',
}
checksums = {}
for line in (root / 'SHA512-SUMS.txt').read_text().splitlines():
    parts = line.split()
    if len(parts) == 2:
        checksums[parts[1].lstrip('*')] = parts[0]
for name in sys.argv[2:]:
    expected = checksums.get(name)
    if expected != pinned[name] or hashlib.sha512((root / name).read_bytes()).hexdigest() != expected:
        raise SystemExit('Official SHA512 verification failed: ' + name)
print('Official engine and template SHA512 checks passed')
PY
BIN="$HOME/.local/bin"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${VERSION}.stable"
mkdir -p "$BIN" "$DATA"
unzip -q "$WORK/$ENGINE" -d "$WORK/engine"
install -m 755 "$WORK/engine/Godot_v${VERSION}-stable_linux.x86_64" "$BIN/godot"
unzip -q "$WORK/$TEMPLATES" 'templates/android_debug.apk' 'templates/android_release.apk' -d "$WORK/templates"
install -m 644 "$WORK/templates/templates/"*.apk "$DATA/"
if [[ -n "${GITHUB_PATH:-}" ]]; then printf '%s\n' "$BIN" >> "$GITHUB_PATH"; fi
"$BIN/godot" --headless --version
