"""Run the unittest suite and write test-results.json + test-results.md (stdlib only)."""
import json
import sys
import time
import unittest
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).parent
sys.path.insert(0, str(ROOT / "src"))


class Recorder(unittest.TextTestResult):
    def __init__(self, *a, **kw):
        super().__init__(*a, **kw)
        self.cases, self._t = [], 0.0

    def startTest(self, test):
        self._t = time.perf_counter()
        super().startTest(test)

    def _rec(self, test, status, detail=""):
        self.cases.append({"name": test.id(), "status": status,
                           "time": round(time.perf_counter() - self._t, 4), "detail": detail})

    def addSuccess(self, test): super().addSuccess(test); self._rec(test, "passed")
    def addFailure(self, test, err): super().addFailure(test, err); self._rec(test, "failed", self._exc_info_to_string(err, test))
    def addError(self, test, err): super().addError(test, err); self._rec(test, "error", self._exc_info_to_string(err, test))
    def addSkip(self, test, reason): super().addSkip(test, reason); self._rec(test, "skipped", reason)


def main():
    suite = unittest.defaultTestLoader.discover(str(ROOT / "tests"))
    start = time.perf_counter()
    result = unittest.TextTestRunner(resultclass=Recorder, verbosity=2).run(suite)
    total_time = round(time.perf_counter() - start, 4)
    total = result.testsRun
    bad = len(result.failures) + len(result.errors)
    report = {"testReport": {
        "framework": f"unittest (python {sys.version.split()[0]})",
        "timestamp": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "summary": {"totalTests": total, "totalFailures": len(result.failures),
                    "totalErrors": len(result.errors), "totalSkipped": len(result.skipped),
                    "successRate": round(100 * (total - bad) / total, 1) if total else 0,
                    "totalTime": total_time},
        "testCases": result.cases}}
    (ROOT / "test-results.json").write_text(json.dumps(report, indent=2))
    s = report["testReport"]["summary"]
    rows = "\n".join(f"| {c['name']} | {c['status'].upper()} | {c['time']}s |" for c in result.cases)
    (ROOT / "test-results.md").write_text(
        f"# wordstats test results\n\n**{total - bad}/{total} passed** "
        f"({s['successRate']}%) in {total_time}s\n\n| Test | Status | Time |\n|---|---|---|\n{rows}\n")
    return 0 if result.wasSuccessful() else 1


if __name__ == "__main__":
    raise SystemExit(main())
