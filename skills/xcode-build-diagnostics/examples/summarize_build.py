"""Read xcresulttool get build-results JSON. Keep output local until reviewed."""
import json
from pathlib import PurePosixPath
import sys
from urllib.parse import unquote, urlsplit


def summarize(data):
    if not isinstance(data, dict):
        raise ValueError("expected a build object")
    status, count, issues = data["status"], data["errorCount"], data["errors"]
    if (not isinstance(status, str) or not status or type(count) is not int or count < 0
            or not isinstance(issues, list)):
        raise ValueError("invalid summary fields")
    lines = [f"{status}, {count} reported errors"]
    for issue in issues[:5]:
        if not isinstance(issue, dict) or not all(isinstance(issue[k], str) for k in ("message", "issueType")):
            raise ValueError("invalid issue")
        source = issue.get("sourceURL") or ""
        if not isinstance(source, str):
            raise ValueError("invalid source")
        name = PurePosixPath(unquote(urlsplit(source).path)).name or "no location"
        lines.append(f"{issue['issueType']} ({name}) — {issue['message']}")
    ok = status == "succeeded" and count == 0 and not issues
    if not ok and not issues:
        lines.append("Check the original command and raw log for a failure before compilation.")
    return lines, 0 if ok else 1


if __name__ == "__main__":
    try:
        report, code = summarize(json.load(sys.stdin))
    except (KeyError, ValueError, TypeError):
        sys.exit(2)
    print(*report, sep="\n")
    sys.exit(code)
