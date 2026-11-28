#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
: "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?}" "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?}" "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?}" "${ANDROID_SIGNING_CERT_SHA256:?}" "${ANDROID_HOME:?}"
dest=$(realpath -m "${1:-build}")
mkdir -p "$dest/content"
python3 tools/build/validate_version.py "${RELEASE_TAG:-}"
key=$(mktemp)
previous_dir=$(mktemp -d)
trap 'rm -f "$key"; rm -rf "$previous_dir"' EXIT
java tools/build/SignContent.java public "$key"
cmp data/content_public_key.pem "$key"
python3 tools/build/content_release.py platform .
godot --headless --path . --export-release 'Android Release' "$dest/universal.apk"
rm -f "$dest/universal.apk.idsig"
python3 tools/build/verify_apk.py --sdk "$ANDROID_HOME" --mode release --fingerprint "$ANDROID_SIGNING_CERT_SHA256" "$dest/universal.apk"
python3 tests/test_content_runtime_mount.py "$dest/universal.apk"
BASELINE_APK="$dest/universal.apk" python3 tests/test_content_transfer.py
previous=()
if [[ -n "${GH_TOKEN:-}" ]]; then
  python3 tools/build/reuse_content_manifest.py . "$previous_dir"
  if [[ -f "$previous_dir/previous.json" ]]; then previous=(--previous "$previous_dir/previous.json"); fi
fi
python3 tools/build/content_release.py build "$dest/universal.apk" "$dest/content" --delta-output "$dest" "${previous[@]}"
if [[ -n "${CONTENT_DELTA_BASE_TAG:-}" ]]; then
  test -s "$dest/stable-content-delta.txt" || { echo "Required game update has no compatible delta from $CONTENT_DELTA_BASE_TAG" >&2; exit 1; }
fi
cp "$dest/content/content-manifest.json" "$dest/content-manifest.json"
java tools/build/SignContent.java sign "$dest/content-manifest.json" "$dest/content/content-manifest.sig"
openssl dgst -sha256 -verify data/content_public_key.pem -signature "$dest/content/content-manifest.sig" "$dest/content-manifest.json"
(cd "$dest"; sha256sum universal.apk > SHA256SUMS.txt)
