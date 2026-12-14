import json
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import route_local


class LocalRoutingTests(unittest.TestCase):
    suite = {"catalog": {"one": "First skill", "two": "Second skill"},
             "cases": [{"id": "a", "prompt": "A"}, {"id": "b", "prompt": "B"}]}

    def test_optional_review_can_only_remove_choices(self):
        with patch.object(route_local, "ask", side_effect=["one", "none"]) as ask:
            chosen = route_local.predict(self.suite, "fixture")
            self.assertEqual(chosen, {"a": "one", "b": None})
            self.assertEqual(ask.call_count, 2)
        with patch.object(route_local, "ask", return_value=False) as ask:
            verified = route_local.predict(self.suite, "fixture", chosen)
            self.assertEqual(verified, {"a": None, "b": None})
            self.assertEqual(ask.call_count, 1)
            self.assertEqual(json.loads(ask.call_args.args[2]), {"description": "First skill", "request": "A"})

    def test_missing_predictions_unknown_choices_and_invalid_decisions_fail(self):
        with self.assertRaises(ValueError):
            route_local.predict(self.suite, "fixture", {"a": None})
        with patch.object(route_local, "ask", return_value="other"):
            with self.assertRaises(ValueError):
                route_local.predict(self.suite, "fixture")
            with self.assertRaises(ValueError):
                route_local.predict(self.suite, "fixture", {"a": "one", "b": "two"})

    def test_refuses_cloud_before_prompting(self):
        with patch.object(route_local, "post", return_value={"remote_host": "elsewhere"}) as post, \
                patch.object(sys, "argv", ["route_local.py", "test"]):
            with self.assertRaises(SystemExit), patch("sys.stderr"):
                route_local.main()
            post.assert_called_once_with("show", {"model": "test"})


if __name__ == "__main__":
    unittest.main()
