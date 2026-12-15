from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
from verify_apple_flows import SUITES, VOICEOVER, verify


def fixture(suite, **outcomes):
    children = [{"nodeType": "Test Case", "name": name + "()",
                 "result": outcomes.get(name, "Passed")} for name in sorted(SUITES[suite])]
    return {"testNodes": [{"nodeType": "Test Suite", "children": children}]}


class FlowResultsTests(unittest.TestCase):
    def test_required_paths(self):
        for suite, count in [("duo", 1), ("ipad", 4), ("voiceover", 1)]:
            self.assertEqual(verify(fixture(suite), suite, "strict"), (count, []))

    def test_only_hosted_ipad_service_can_be_unavailable(self):
        missing = {VOICEOVER: "Skipped"}
        result = fixture("ipad", **missing)
        self.assertEqual(verify(result, "ipad", "hosted"), (3, [VOICEOVER]))
        with self.assertRaises(ValueError):
            verify(result, "ipad", "strict")
        with self.assertRaises(ValueError):
            verify(fixture("voiceover", **missing), "voiceover", "hosted")
        with self.assertRaises(ValueError):
            verify(fixture("ipad", testRecoveryAccessibility="Skipped"), "ipad", "hosted")
        with self.assertRaises(ValueError):
            verify(fixture("ipad", **{VOICEOVER: "Failed"}), "ipad", "hosted")

    def test_missing_extra_and_duplicate_tests(self):
        for report in [{"testNodes": []}, fixture("voiceover"), fixture("ipad")]:
            with self.assertRaises(ValueError):
                verify(report, "duo", "strict")
        report = fixture("duo")
        report["testNodes"] *= 2
        with self.assertRaises(ValueError):
            verify(report, "duo", "strict")
