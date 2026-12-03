# Get all the evidence for a product with one GraphQL call

Shows how JFrog Evidence and the OneModel GraphQL API give a custom tool (or a policy engine such as OPA)
everything it needs to know about a build and its artifacts in a single request.
The demo uses the `wordstats-python-cli` build from `../python-cli`.

## Run it

```bash
cd examples/graphql-evidence
JF_SERVER_ID="cartert.jfrog.io server" \
  ./fetch-evidence.sh wordstats-python-cli 20261202194056 \
  example-project-generic-dev wordstats/20261202194056 wordstats-1.0.0.pyz
./summarize.sh
```

A custom tool would not use the `jf` CLI. It would call the endpoint directly:

```bash
JF_URL=https://cartert.jfrog.io JF_ACCESS_TOKEN=<token> ./fetch-evidence.sh ...
# which is just: POST $JF_URL/onemodel/api/v1/graphql   (Authorization: Bearer <token>)
```

## What the one query returns

`product-evidence.graphql` asks for every evidence record on the build and on its artifact:
predicate type, signing key alias, **verified** flag, creator, timestamp, the subject (repo, path, sha256),
and the full predicate (here: the unit-test report and the build facts).
`summarize.sh` turns the JSON into a report and runs two checks with plain `jq`:
the test results show 0 failures, and the sha256 claimed in the `build-facts` evidence matches the
sha256 Artifactory stores for the artifact.

## Talking points

* **One call, one place.** The data otherwise lives in the CI system, the test tool, the scanner and the artifact store.
  Here the build, artifact and their evidence come back from the same API.
* **Signed and verified at the source.** Each record carries `verified` and the signing key alias.
  A tool that builds its own JSON from other systems has to establish that trust itself.
* **Tied to the artifact.** Evidence is attached to the build and artifact by digest, so it cannot drift from what was built.
* **Structured, not scraped.** Predicates are JSON, so a policy can test `successRate == 100` directly.
* **Any evidence type.** Custom predicates (like `build-facts` here) are queried the same way as built-in ones.

## Evidence and OPA together

Evidence is the data and OPA makes decisions, so they are not alternatives. If the customer keeps OPA,
feed it this GraphQL response as `input` and write rules over `data.build.searchEvidence.edges[].node`
(the existing `../../policy/policy.rego` does this for a release bundle). The gain is that the policy
input comes from one signed, verified source instead of being assembled by a custom tool.
