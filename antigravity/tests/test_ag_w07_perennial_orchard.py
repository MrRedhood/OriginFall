#!/usr/bin/env python3
"""Unit tests for AG-W07 (v2 hardened) perennial orchard module — covers all 8 Dot probes."""

from __future__ import annotations

import hashlib
import json
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w07_perennial_orchard as po  # noqa: E402


def resign(payload: dict) -> dict:
    clean = {k: v for k, v in payload.items() if k != "digest"}
    clean["digest"] = hashlib.sha256(
        json.dumps(clean, sort_keys=True, separators=(",", ":")).encode("utf-8")
    ).hexdigest()
    return clean


class TestPerennialOrchardHardened(unittest.TestCase):
    def _make_owner(self) -> po.PerennialOrchardOwner:
        o = po.PerennialOrchardOwner(known_workers={"O-1", "O-2"}, current_day=0)
        o.add_saplings("apple_tree", 2)
        o.plant_tree("P-1", "O-1", 0, "OT-1", "apple_tree")
        return o

    def test_atomic_planting_and_authoritative_species(self) -> None:
        o = po.PerennialOrchardOwner(known_workers={"O-1"}, current_day=0)
        o.add_saplings("apple_tree", 2)
        # Unknown species rejected without debiting apple saplings
        with self.assertRaises(ValueError):
            o.plant_tree("BAD", "O-1", 0, "OT-BAD", "magic_bean")
        self.assertEqual(o.saplings["apple_tree"], 2)

        # Duplicate tree_id fails atomically without debiting second sapling
        o.plant_tree("P-1", "O-1", 0, "OT-1", "apple_tree")
        self.assertEqual(o.saplings["apple_tree"], 1)
        with self.assertRaises(ValueError):
            o.plant_tree("P-2", "O-1", 0, "OT-1", "apple_tree")
        self.assertEqual(o.saplings["apple_tree"], 1)

    def test_calendar_season_and_associative_disease_and_age_clamp(self) -> None:
        a = self._make_owner()
        b = self._make_owner()
        # Associative disease progression (5 x 1 day == 1 x 5 day)
        for _ in range(5):
            a.advance_days(1, daily_disease_bp=2000)
        b.advance_days(5, daily_disease_bp=2000)
        self.assertEqual(a.trees["OT-1"].disease_bp, b.trees["OT-1"].disease_bp)
        self.assertEqual(a.trees["OT-1"].stage, "dead")

        # Age strictly clamped at lifespan on batch overshoot
        c = self._make_owner()
        c.advance_days(9999)
        self.assertEqual(c.trees["OT-1"].age_days, po.AUTHORITATIVE_ORCHARD_SPECIES["apple_tree"]["lifespan_days"])
        self.assertEqual(c.trees["OT-1"].stage, "dead")

        # Winter day 184 cannot harvest fruit
        d = self._make_owner()
        d.advance_days(1095 + 184)  # mature, day-of-year 184 (winter)
        self.assertEqual(po.season_for_day(d.current_day), "winter")
        with self.assertRaises(RuntimeError):
            d.harvest_fruit("H-WIN", "O-1", d.current_day, "OT-1")

    def test_no_healthy_removal_and_rejects_recomputed_digest_fraud(self) -> None:
        o = self._make_owner()
        o.advance_days(1095)  # mature, day-of-year 0 (autumn)
        # Healthy mature tree cannot be removed for timber
        with self.assertRaises(RuntimeError):
            o.remove_and_recover_timber("REM-HEALTHY", "O-1", 1095, "OT-1")

        r = o.harvest_fruit("H-1", "O-1", 1095, "OT-1")
        self.assertEqual(r["credited_units"], 12)
        saved = o.to_save_dict()

        # Forged worker_days_used cleared + recomputed digest
        f1 = json.loads(json.dumps(saved))
        f1["worker_days_used"] = []
        with self.assertRaises(ValueError):
            po.PerennialOrchardOwner.from_save_dict(resign(f1))

        # Forged negative age + disease > 10000 + recomputed digest
        f2 = json.loads(json.dumps(saved))
        f2["trees"]["OT-1"]["age_days"] = -500
        with self.assertRaises(ValueError):
            po.PerennialOrchardOwner.from_save_dict(resign(f2))


if __name__ == "__main__":
    unittest.main()
