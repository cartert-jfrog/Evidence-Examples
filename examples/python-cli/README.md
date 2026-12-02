# Python CLI build with test evidence

A small, self-contained example of building a Python app from the command line, running its tests, and attaching the test results to the build and the artifact as signed evidence in Artifactory. It runs locally with `jf` (JFrog CLI), with no GitHub Actions needed.

## What's in here

| File | Purpose |
|------|---------|
| `src/wordstats/` | A tiny word-frequency CLI (prints the top 5 words from its input). |
| `tests/test_wordstats.py` | Five `unittest` tests. |
| `run_tests.py` | Runs the tests and writes `test-results.json` and `test-results.md`. Exits non-zero if any test fails. |
| `build-and-attach.sh` | Runs the full flow: test, build, upload, publish build info, attach evidence. |

Only the Python standard library is used, so there is nothing to install.

## Prerequisites

* Python 3.9 or later.
* JFrog CLI (`jf`) with a configured server (`jf config add`). Evidence creation needs a recent version; this was run with 2.135.0.
* A generic local repository to receive the files (default `example-project-generic-dev`).
* A private key for signing evidence, and its public key uploaded to the JFrog Platform under an alias. Without `--key-alias` the evidence is created but is not shown as **verified**.

## Run it

```bash
cd examples/python-cli
JF_SERVER_ID=<jf server id> \
EVD_KEY=/path/to/private.key \
EVD_KEY_ALIAS=<public key alias> \
./build-and-attach.sh
```

| Variable | Required | Default | Description |
|----------|----------|---------|-------------|
| `JF_SERVER_ID` | yes | | Server ID from `jf config show`. |
| `EVD_KEY` | yes | | Path to the private key that signs the evidence. |
| `EVD_KEY_ALIAS` | yes | | Alias of the matching public key in the platform. |
| `BUILD_NAME` | no | `wordstats-python-cli` | Build name in Artifactory. |
| `BUILD_NUMBER` | no | UTC timestamp | Build number. |
| `REPO` | no | `example-project-generic-dev` | Generic repo to upload to. |

## The steps

1. **Test** - `python3 -I run_tests.py`. A failing test stops the script, so a failing build is never published.
2. **Build** - `python3 -m zipapp` packages the app into `dist/wordstats-1.0.0.pyz`, then the script smoke-tests it.
3. **Upload and publish** - `jf rt upload --flat=true` sends the `.pyz` and `test-results.json` to `<REPO>/wordstats/<BUILD_NUMBER>/` and records them in build-info. `jf rt build-publish` then publishes the build. `--flat=true` matters: without it the local `dist/` folder is kept in the path and the evidence step cannot find the artifact.
4. **Evidence** - `jf evd create` runs twice with predicate type `https://jfrog.com/evidence/testing-results/v1`, once on the artifact (`--subject-repo-path`) and once on the build (`--build-name` and `--build-number`). Both use `test-results.json` as the predicate and `test-results.md` as the readable markdown.

## Viewing the evidence in Artifactory

* **Artifact:** browse to `<REPO>/wordstats/<BUILD_NUMBER>/wordstats-1.0.0.pyz` and open the **Evidence** tab.
* **Build:** go to **Builds > wordstats-python-cli > `<BUILD_NUMBER>` > Evidence**.

Each record shows the `testing-results` predicate, the rendered markdown table, and the signing key alias with its verified status.

## Run the tests on their own

```bash
python3 -I run_tests.py
```

This writes `test-results.json` and `test-results.md` next to the script. Generated files (`dist/`, `build/`, `test-results.*`) are git-ignored.
