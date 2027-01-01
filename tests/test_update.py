import unittest
from unittest.mock import patch

from scripts import update


SHA = "a" * 40
OTHER = "b" * 40
SOURCE = f'head\n      tag:      "v0.5.0",\n      revision: "{SHA}"\ntail\n'
RELEASE = dict(tag_name="v0.6.0", target_commitish=OTHER, draft=False,
               prerelease=False, published_at="2027-01-01T00:00:00Z")


class TestAgent(unittest.TestCase):
    def test_formula_has_one_pin(self):
        source = update.FORMULA.read_text()
        self.assertEqual(update.update(source, *update.pins(source)), source)

    def test_numeric_bump_and_idempotence(self):
        new = update.update(SOURCE, "v0.10.0", OTHER)
        self.assertEqual(new, SOURCE.replace("v0.5.0", "v0.10.0").replace(SHA, OTHER))
        self.assertEqual(update.update(new, "v0.10.0", OTHER), new)

    def test_reject_moved_tag_downgrade_and_bad_inputs(self):
        for tag, sha in [("v0.5.0", OTHER), ("v0.4.99", OTHER), ("v01.5.0", SHA),
                         ("v0.6.0-rc1", SHA), ("v0.6.0\n", SHA), ("v0.6.0", "bad")]:
            with self.subTest(tag=tag, sha=sha), self.assertRaises(ValueError):
                update.update(SOURCE, tag, sha)

    def test_reject_missing_or_duplicate_pin(self):
        for source in ("", SOURCE * 2):
            with self.assertRaises(ValueError):
                update.update(source, "v0.6.0", OTHER)

    def test_published_release(self):
        with patch.object(update, "api", side_effect=[RELEASE, {"sha": OTHER}]) as api:
            self.assertEqual(update.latest(), ("v0.6.0", OTHER))
            api.assert_called_with("commits/refs/tags/v0.6.0")

    def test_skip_unpublished_and_prerelease(self):
        for bad in (dict(draft=True), dict(prerelease=True), dict(published_at=None),
                    dict(tag_name="v0.6.0-beta")):
            with patch.object(update, "api", return_value=RELEASE | bad) as api:
                with self.assertRaises(ValueError):
                    update.latest()
                api.assert_called_once_with("releases/latest")

    def test_reject_inconsistent_target(self):
        with patch.object(update, "api", side_effect=[RELEASE, {"sha": SHA}]):
            with self.assertRaises(ValueError):
                update.latest()
