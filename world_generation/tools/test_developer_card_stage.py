"""Fail-closed, developer-only exact authored card staging."""
from pathlib import Path
import shutil
import tempfile
import unittest

from stage_android_preview import DEVELOPER_CARD_ART, developer_card_paths, source_paths

PROJECT = Path(__file__).resolve().parents[1]
CARDS = set(map(Path, DEVELOPER_CARD_ART))


class DeveloperCardsStage(unittest.TestCase):
    def test_exact_source_and_scope(self):
        self.assertEqual(sum(size for _, size in DEVELOPER_CARD_ART.values()), 19700)
        self.assertEqual(set(developer_card_paths(PROJECT)), CARDS)
        self.assertEqual(CARDS & set(source_paths(PROJECT, "legacy")), CARDS)
        self.assertFalse(CARDS & set(source_paths(PROJECT, "v1")))

    def test_v1_does_not_require_or_open_developer_images(self):
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(developer_card_paths(Path(d), "v1"), [])
            with self.assertRaises(ValueError):
                developer_card_paths(Path(d), "unrecognized")

    def test_missing_or_mutated_exact_image_fails_closed(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            for rel in CARDS:
                dst = root / rel
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(PROJECT / rel, dst)
            self.assertEqual(set(developer_card_paths(root)), CARDS)
            for rel in CARDS:
                dst = root / rel
                original = dst.read_bytes()
                dst.unlink()
                with self.assertRaises(ValueError):
                    developer_card_paths(root)
                dst.write_bytes(bytes([original[0] ^ 1]) + original[1:])
                with self.assertRaises(ValueError):
                    developer_card_paths(root)
                dst.write_bytes(original[:-1])
                with self.assertRaises(ValueError):
                    developer_card_paths(root)
                dst.unlink()
                dst.symlink_to(PROJECT / rel)
                with self.assertRaises(ValueError):
                    developer_card_paths(root)
                dst.unlink()
                dst.write_bytes(original)
            self.assertEqual(set(developer_card_paths(root)), CARDS)


if __name__ == "__main__":
    unittest.main()
