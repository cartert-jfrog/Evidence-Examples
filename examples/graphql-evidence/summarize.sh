#!/usr/bin/env bash
# Turn the GraphQL response into a readable evidence report (jq only).
set -euo pipefail
F=${1:-evidence.json}
echo "== Evidence on the BUILD ($(jq '.data.build.searchEvidence.totalCount' "$F") records)"
jq -r '.data.build.searchEvidence.edges[].node |
  "  \(.predicateSlug)\n    type: \(.predicateType)\n    verified: \(.verified)  signed by: \(.signingKey.alias)  created: \(.createdAt) by \(.createdBy)"' "$F"
echo; echo "== Evidence on the ARTIFACT ($(jq '.data.artifact.searchEvidence.totalCount' "$F") records)"
jq -r '.data.artifact.searchEvidence.edges[].node |
  "  \(.predicateSlug)  verified: \(.verified)  signed by: \(.signingKey.alias)\n    subject: \(.subject.repositoryKey)/\(.subject.path)/\(.subject.name)\n    sha256:  \(.subject.sha256)"' "$F"
echo; echo "== Test results (from the signed testing-results predicate)"
jq -r '[.data.build.searchEvidence.edges[].node | select(.predicateSlug=="testing-results")][0].predicate.testReport.summary |
  "  \(.totalTests) tests, \(.totalFailures) failures, \(.totalErrors) errors, success rate \(.successRate)%"' "$F"
echo; echo "== Cross-check: build-facts sha256 vs artifact sha256 stored in Artifactory"
jq -r '
  ([.data.build.searchEvidence.edges[].node | select(.predicateSlug=="build-facts")][0].predicate.sha256) as $claimed |
  ([.data.artifact.searchEvidence.edges[].node.subject.sha256][0]) as $actual |
  "  claimed: \($claimed)\n  actual:  \($actual)\n  match:   \($claimed == $actual)"' "$F"
echo; echo "== Everything verified?"
jq -r '[.data.build.searchEvidence.edges[].node, .data.artifact.searchEvidence.edges[].node] | "  \(all(.[]; .verified))"' "$F"
