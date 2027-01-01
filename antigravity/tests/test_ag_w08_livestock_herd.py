#!/usr/bin/env python3
"""Unit tests for AG-W08 standalone livestock movement/split-herd & care contract."""

from __future__ import annotations

import hashlib
import json
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w08_livestock_herd as lh  # noqa: E402


def resign(payload: dict) -> dict:
    clean = {k: v for k, v in payload.items() if k != "digest"}
    clean["digest"] = hashlib.sha256(
        json.dumps(clean, sort_keys=True, separators=(",", ":")).encode("utf-8")
    ).hexdigest()
    return clean


class TestLivestockHerd(unittest.TestCase):
    def _make_owner(self) -> lh.LivestockHerdOwner:
        o = lh.LivestockHerdOwner(known_workers={"H-1", "H-2"}, current_day=10)
        o.register_pen("PEN-A", "sheep", 32)  # 4 heads max
        o.register_pen("PEN-B", "sheep", 16)  # 2 heads max
        o.register_pen("PEN-C", "cattle", 40) # 2 heads max
        o.admit_animal("S-1", "sheep", "female", 400, "PEN-A")
        o.admit_animal("S-2", "sheep", "male", 400, "PEN-A")
        o.add_supply("feed", 20)
        o.add_supply("water", 20)
        o.add_supply("medicine", 2)
        return o

    def test_atomic_transfer_zero_duplication_and_species_gate(self) -> None:
        o = self._make_owner()
        # Wrong species target rejected atomically
        with self.assertRaises(ValueError):
            o.transfer_animals("T-BAD", "H-1", 10, ["S-1"], "PEN-C")
        self.assertEqual(len(o.pen_population("PEN-A")), 2)

        r = o.transfer_animals("T-OK", "H-1", 10, ["S-1"], "PEN-B")
        self.assertEqual(r["target_pen_id"], "PEN-B")
        self.assertEqual(len(o.pen_population("PEN-A")), 1)
        self.assertEqual(len(o.pen_population("PEN-B")), 1)
        self.assertEqual(len(o.animals), 2)

    def test_breeding_requires_male_and_vet_care_works(self) -> None:
        o = self._make_owner()
        # Move female alone to PEN-B -> cannot breed without male
        o.transfer_animals("T-1", "H-1", 10, ["S-1"], "PEN-B")
        with self.assertRaises(RuntimeError):
            o.attempt_breeding("B-FAIL", "H-2", 10, "PEN-B", "S-1")

        # Move male to PEN-B next day -> breeding succeeds
        o.feed_and_advance_day()
        o.transfer_animals("T-2", "H-1", 11, ["S-2"], "PEN-B")
        b = o.attempt_breeding("B-OK", "H-2", 11, "PEN-B", "S-1")
        self.assertEqual(b["gestation_days"], 150)

        # Drain supplies -> deprivation causes sickness -> treat with medicine
        o.supplies["feed"] = 0
        o.feed_and_advance_day()
        self.assertTrue(o.animals["S-1"].sick)
        o.treat_sick_animal("V-1", "H-1", 12, "S-1")
        self.assertFalse(o.animals["S-1"].sick)
        self.assertEqual(o.supplies["medicine"], 1)

    def test_rejects_tampered_worker_days_after_rehash(self) -> None:
        o = self._make_owner()
        o.transfer_animals("T-1", "H-1", 10, ["S-1"], "PEN-B")
        saved = o.to_save_dict()
        restored = lh.LivestockHerdOwner.from_save_dict(saved)
        self.assertEqual(restored.animals["S-1"].pen_id, "PEN-B")

        forged = json.loads(json.dumps(saved))
        forged["worker_days_used"] = []
        with self.assertRaises(ValueError):
            lh.LivestockHerdOwner.from_save_dict(resign(forged))


if __name__ == "__main__":
    unittest.main()
