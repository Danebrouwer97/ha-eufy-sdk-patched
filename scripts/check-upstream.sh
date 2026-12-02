#!/usr/bin/env bash
# Compare this integration with the official ha-eufy-sdk release, and test the patch against it.
#
#   check-upstream.sh check    If the latest official release is newer than UPSTREAM_VERSION: apply the
#                              patch to that release, run its tests, and update this repo's files
#                              (custom_components/eufy_sdk, patches/, UPSTREAM_VERSION). Does nothing when
#                              already up to date.
#   check-upstream.sh verify   Apply the patch to the pinned release, run its tests, and check that
#                              custom_components/eufy_sdk is exactly that result. Changes no files. Runs on
#                              every push, so a hand edit can't break the integration unnoticed.
#
# Writes status=uptodate|updated|verified and official=<release> to $GITHUB_OUTPUT when set. Exits
# non-zero when the patch doesn't apply, a test fails, or the integration folder doesn't match.
# Needs: git, curl, python3 (3.14, as Home Assistant 2026.x requires).
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
PATCH=$ROOT/patches/0001-connectivity-follows-liveness.patch
REPO=mega-yfue/ha-eufy-sdk
SUFFIX=patched.1
MODE=${1:-check}
WORK=$ROOT/work
rm -rf "$WORK" && mkdir -p "$WORK"

out() { echo "$1=$2"; if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "$1=$2" >> "$GITHUB_OUTPUT"; fi; }

pinned=$(cat "$ROOT/UPSTREAM_VERSION")
case "$MODE" in
  check)
    auth=()
    if [ -n "${GH_TOKEN:-}" ]; then auth=(-H "Authorization: Bearer $GH_TOKEN"); fi
    official=$(curl -fsSL "${auth[@]}" "https://api.github.com/repos/$REPO/releases/latest" \
      | python3 -c 'import json, sys; print(json.load(sys.stdin)["tag_name"])')
    out official "$official"
    if [ "$official" = "$pinned" ]; then
      echo "Up to date: the official release is $official, and this integration is built on it."
      out status uptodate
      exit 0
    fi
    echo "The official integration moved from $pinned to $official."
    ;;
  verify)
    official=$pinned
    out official "$official"
    ;;
  *) echo "usage: $0 check|verify" >&2; exit 2 ;;
esac
[ -n "$official" ] || { echo "couldn't read the official release" >&2; exit 1; }

echo "::group::Apply the patch to $official"
git clone -q --depth 1 --branch "$official" "https://github.com/$REPO.git" "$WORK/upstream"
git -C "$WORK/upstream" -c user.name=ci -c user.email=ci@localhost am --3way --keep-cr "$PATCH"
# The installed copy says it is patched, so Home Assistant shows which one runs.
python3 - "$WORK/upstream/custom_components/eufy_sdk/manifest.json" "$official+$SUFFIX" <<'PY'
import json, sys
path, version = sys.argv[1:]
manifest = json.load(open(path))
manifest["version"] = version
open(path, "w").write(json.dumps(manifest, indent=2) + "\n")
PY
echo "::endgroup::"

echo "::group::Run the integration's tests with the patch"
python3 -m venv "$WORK/venv"
(
  cd "$WORK/upstream"
  . "$WORK/venv/bin/activate"
  python -m pip install -q -r requirements_common.txt -r requirements_dev.txt pytest
  python -m pytest tests/ -q
)
echo "::endgroup::"

built=$WORK/upstream/custom_components/eufy_sdk
find "$built" -name __pycache__ -prune -exec rm -rf {} +
if [ "$MODE" = check ]; then
  echo "::group::Update the integration to $official"
  # The patch as it now applies to the new release (author and message kept from the original).
  git -C "$WORK/upstream" format-patch -1 --stdout --no-signature > "$PATCH"
  rm -rf "$ROOT/custom_components/eufy_sdk"
  cp -R "$built" "$ROOT/custom_components/eufy_sdk"
  echo "$official" > "$ROOT/UPSTREAM_VERSION"
  echo "::endgroup::"
  out status updated
else
  diff -r "$built" "$ROOT/custom_components/eufy_sdk" \
    || { echo "custom_components/eufy_sdk isn't the official $official plus the patch" >&2; exit 1; }
  out status verified
fi
echo "OK: the patch applies to $official and its tests pass."
