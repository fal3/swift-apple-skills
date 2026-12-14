"""Portable tests for the offline xcresulttool summary reader."""
import json
from pathlib import Path
import subprocess
import sys
import unittest

READER = Path(__file__).resolve().parents[1] / "skills/xcode-build-diagnostics/examples/summarize_build.py"


class BuildSummaryTests(unittest.TestCase):
    def read_result(self, data, expected):
        result = subprocess.run([sys.executable, str(READER)], text=True, input=json.dumps(data),
                                capture_output=True, timeout=15)
        self.assertEqual(result.returncode, expected, result.stderr)
        return result.stdout

    def test_success(self):
        self.read_result({"status": "succeeded", "errorCount": 0, "errors": []}, 0)

    def test_source_basename_and_failed_state(self):
        issue = {"issueType": "Swift Compiler Error", "message": "Cannot convert value",
                 "sourceURL": "file:///private/project/Exercise%20A.swift#StartingLineNumber=4"}
        out = self.read_result({"status": "failed", "errorCount": 1, "errors": [issue]}, 1)
        self.assertIn("Exercise A.swift", out)
        self.assertNotIn("/private/project", out)
        self.assertIn("raw log", self.read_result({"status": "notRequested", "errorCount": 0, "errors": []}, 1))

    def test_incomplete_or_inconsistent_input_never_passes(self):
        for data in [None, {}, {"status": "succeeded", "errorCount": False, "errors": []},
                     {"status": "failed", "errorCount": 1, "errors": [{}]}]:
            self.read_result(data, 2)
        self.read_result({"status": "succeeded", "errorCount": 1, "errors": []}, 1)


if __name__ == "__main__":
    unittest.main()
