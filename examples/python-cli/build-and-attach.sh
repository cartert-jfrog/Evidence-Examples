#!/usr/bin/env bash
# Local CLI build -> test -> publish -> evidence for the wordstats Python app.
# Required env: JF_SERVER_ID (jf config id), EVD_KEY (path to private key), EVD_KEY_ALIAS
# Optional env: BUILD_NAME, BUILD_NUMBER, REPO (generic repo)
set -euo pipefail
cd "$(dirname "$0")"

: "${JF_SERVER_ID:?set JF_SERVER_ID}"; : "${EVD_KEY:?set EVD_KEY}"; : "${EVD_KEY_ALIAS:?set EVD_KEY_ALIAS}"
BUILD_NAME="${BUILD_NAME:-wordstats-python-cli}"
BUILD_NUMBER="${BUILD_NUMBER:-$(date -u +%Y%m%d%H%M%S)}"
REPO="${REPO:-example-project-generic-dev}"
APP="dist/wordstats-1.0.0.pyz"
TARGET="$REPO/wordstats/$BUILD_NUMBER/"
JF="jf"; SID=(--server-id "$JF_SERVER_ID")

echo "== 1. Test"
python3 -I run_tests.py            # exits non-zero on failure, so we never publish a failing build

echo "== 2. Build (stdlib zipapp)"
rm -rf dist build && mkdir -p dist build && cp -R src/wordstats build/
python3 -m zipapp build -m "wordstats:main" -p "/usr/bin/env python3" -o "$APP"
echo "hello hello world" | python3 "$APP"    # smoke test of the built artifact

echo "== 3. Upload artifact + test results, recording them in build-info"
$JF rt upload "$APP" "$TARGET" --flat=true "${SID[@]}" --build-name "$BUILD_NAME" --build-number "$BUILD_NUMBER"
$JF rt upload test-results.json "$TARGET" --flat=true "${SID[@]}" --build-name "$BUILD_NAME" --build-number "$BUILD_NUMBER"
$JF rt build-collect-env "$BUILD_NAME" "$BUILD_NUMBER"
$JF rt build-add-git "$BUILD_NAME" "$BUILD_NUMBER" 2>/dev/null || true
$JF rt build-publish "$BUILD_NAME" "$BUILD_NUMBER" "${SID[@]}"

echo "== 4. Evidence: test results on the artifact and on the build"
$JF evd create "${SID[@]}" --subject-repo-path "${TARGET}$(basename "$APP")" \
  --predicate test-results.json --predicate-type https://jfrog.com/evidence/testing-results/v1 \
  --markdown test-results.md --key "$EVD_KEY" --key-alias "$EVD_KEY_ALIAS"

$JF evd create "${SID[@]}" --build-name "$BUILD_NAME" --build-number "$BUILD_NUMBER" \
  --predicate test-results.json --predicate-type https://jfrog.com/evidence/testing-results/v1 \
  --markdown test-results.md --key "$EVD_KEY" --key-alias "$EVD_KEY_ALIAS"

echo "== Done. View in Artifactory:"
echo "   Artifact: $REPO/wordstats/$BUILD_NUMBER/$(basename "$APP")  (Evidence tab)"
echo "   Build:    Builds > $BUILD_NAME > $BUILD_NUMBER > Evidence"
