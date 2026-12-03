#!/usr/bin/env bash
# Fetch all evidence for a build and its artifact with a single GraphQL call.
# Usage: ./fetch-evidence.sh <build-name> <build-number> <repo> <artifact-path> <artifact-name> [out.json]
# Auth (pick one):
#   JF_URL + JF_ACCESS_TOKEN   plain curl, what a custom tool would do
#   JF_SERVER_ID               uses the jf CLI's stored credentials
set -euo pipefail
cd "$(dirname "$0")"
BUILD_NAME=${1:?build name}; BUILD_NUMBER=${2:?build number}; REPO=${3:?repo}
APATH=${4:?artifact path}; ANAME=${5:?artifact name}; OUT=${6:-evidence.json}

BODY=$(jq -n --rawfile q product-evidence.graphql \
  --arg b "$BUILD_NAME/$BUILD_NUMBER" --arg r "$REPO" --arg p "$APATH" --arg n "$ANAME" \
  '{query:$q, variables:{buildId:$b, repo:$r, path:$p, name:$n}}')

if [[ -n "${JF_ACCESS_TOKEN:-}" ]]; then
  curl -sS -X POST "${JF_URL:?set JF_URL}/onemodel/api/v1/graphql" \
    -H "Authorization: Bearer $JF_ACCESS_TOKEN" -H "Content-Type: application/json" -d "$BODY" -o "$OUT"
else
  jf rt curl -s --server-id "${JF_SERVER_ID:?set JF_SERVER_ID or JF_URL+JF_ACCESS_TOKEN}" \
    -X POST "/../onemodel/api/v1/graphql" -H "Content-Type: application/json" -d "$BODY" > "$OUT"
fi
jq -e '.errors | not' "$OUT" >/dev/null || { echo "GraphQL error:"; jq .errors "$OUT"; exit 1; }
echo "Saved $OUT"
