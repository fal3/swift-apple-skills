"""Check the actual XCTest names and outcomes, including the hosted speech probe."""

import json
import sys

VOICEOVER = "testVoiceOverReadsRecovery"
SUITES = {
    "duo": {"testDuoEditor"},
    "ipad": {"testCompactAndExpandedEditor", "testLargeTextRetry", "testRecoveryAccessibility", VOICEOVER},
    "voiceover": {VOICEOVER},
}


def cases(nodes):
    for node in nodes:
        if node["nodeType"] == "Test Case":
            yield node["name"].removesuffix("()"), node["result"]
        else:
            yield from cases(node.get("children", []))


def verify(report, suite, probe):
    results = list(cases(report["testNodes"]))
    expected = SUITES[suite]
    if len(results) != len(expected) or set(dict(results)) != expected:
        raise ValueError(f"Expected {sorted(expected)}. Got {results}")
    skipped = []
    for name, result in results:
        if result == "Passed":
            continue
        if (suite, probe, name, result) == ("ipad", "hosted", VOICEOVER, "Skipped"):
            skipped.append(name)
        else:
            raise ValueError(f"{name} did not pass ({result})")
    return len(results) - len(skipped), skipped


if __name__ == "__main__":
    passed, skipped = verify(json.load(sys.stdin), sys.argv[1], sys.argv[2])
    print(f"Verified {passed} passing simulator tests.")
    if skipped:
        print("::warning::VoiceOver service unavailable on native controls. Spoken order remains unverified.")
