#!/usr/bin/env python3
"""Run the unlabeled routing export against an installed, local Ollama model.

The generated JSON goes to stdout. No package dependencies, downloads, remote
endpoints or access to the scorer's labels. Use with public test inputs only.
"""
import argparse
import http.client
import json
from pathlib import Path
import sys

SELECT = ("Select the one most applicable skill for the request, or none if none applies. "
          "Respect exclusions, including unrelated questions and tasks that lack the evidence "
          "a skill needs. Classify using only the descriptions. Return JSON with skill.")
VERIFY = ("Decide if the given skill covers the requested task. A related technology or similar "
          "vocabulary alone is insufficient. Return true only if a positive trigger actually "
          "applies and none of the exclusions apply. If a required condition is missing, return false.")


def post(endpoint, payload):
    conn = http.client.HTTPConnection("127.0.0.1", 11434, timeout=240)
    try:
        conn.request("POST", "/api/" + endpoint, json.dumps(payload), {"Content-Type": "application/json"})
        response = conn.getresponse()
        if response.status != 200:
            raise SystemExit(f"Local inference server returned {response.status}")
        return json.loads(response.read())
    finally:
        conn.close()


def ask(model, instruction, prompt, key, shape):
    schema = {"type": "object", "properties": {key: shape}, "required": [key]}
    reply = post("chat", {"model": model, "stream": False, "think": False,
                          "messages": [{"role": "system", "content": instruction},
                                       {"role": "user", "content": prompt}],
                          "options": {"temperature": 0, "num_predict": 96, "num_ctx": 8192},
                          "format": schema})
    if reply.get("done_reason") != "stop":
        raise SystemExit("Incomplete decision")
    return json.loads(reply["message"]["content"])[key]


def predict(suite, model, previous=None):
    catalog = suite["catalog"]
    cases = suite["cases"]
    if previous is not None and (not isinstance(previous, dict)
                                 or set(previous) != {row["id"] for row in cases}):
        raise ValueError("Previous selections must cover the exported suite exactly")
    instruction = SELECT + "\n" + json.dumps(catalog, ensure_ascii=False)
    result = {}
    for case in cases:
        case_id, prompt = case["id"], case["prompt"]
        if previous is None:
            choice = ask(model, instruction, prompt, "skill", {"type": "string", "enum": [*catalog, "none"]})
            if choice == "none":
                choice = None
            elif choice not in catalog:
                raise ValueError("Invalid skill selection")
        else:
            choice = previous[case_id]
            if choice is not None:
                candidate = json.dumps({"description": catalog[choice], "request": prompt}, ensure_ascii=False)
                keep = ask(model, VERIFY, candidate, "applicable", {"type": "boolean"})
                if not isinstance(keep, bool):
                    raise ValueError("Expected a boolean decision")
                if not keep:
                    choice = None
        result[case_id] = choice
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("model", help="An installed local model with JSON schema support")
    parser.add_argument("--review", type=Path, help="Recheck each proposed skill against its description")
    args = parser.parse_args()
    info = post("show", {"model": args.model})
    if "cloud" in args.model.lower() or info.get("remote_host") or info.get("remote_model") or not info.get("model_info"):
        parser.error("An installed local model is required")
    previous = json.loads(args.review.read_text(encoding="utf-8")) if args.review else None
    print(json.dumps(predict(json.load(sys.stdin), args.model, previous), indent=2))


if __name__ == "__main__":
    main()
