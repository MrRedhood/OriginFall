#!/usr/bin/env python3
"""Unit tests for AG-W05 standalone finite spring_water extraction owner."""

from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w05_spring_water_source as sw  # noqa: E402


def find_seeded_spring(seed: int = 20270101) -> sw.SpringSite:
    for x in range(0, 200):
        s = sw.evaluate_spring_site(seed, x, 10, elevation_m=120.0, moisture=0.55, on_dry_land=True, current_day=1)
        if s is not None:
            return s
    raise AssertionError("No spring generated in 200 cells")


class TestSpringWaterSource(unittest.TestCase):
    def test_deterministic_and_terrain_gated(self) -> None:
        s1 = find_seeded_spring()
        s2 = sw.evaluate_spring_site(20270101, s1.cell_x, s1.cell_z, 120.0, 0.55, True, current_day=1)
        self.assertEqual(s1, s2)
        self.assertIsNone(sw.evaluate_spring_site(20270101, s1.cell_x, s1.cell_z, 5.0, 0.55, True))
        self.assertIsNone(sw.evaluate_spring_site(20270101, s1.cell_x, s1.cell_z, 120.0, 0.1, True))
        self.assertIsNone(sw.evaluate_spring_site(20270101, s1.cell_x, s1.cell_z, 120.0, 0.55, False))

    def test_conservation_recharge_and_depletion(self) -> None:
        site = find_seeded_spring()
        cap = site.pool_capacity
        owner = sw.SpringWaterOwner([site])
        total = 0
        seq = 0
        while owner.sites[site.site_id].pool_current > 0:
            seq += 1
            r = owner.extract(f"R-{seq}", site.site_id, "CIT-01", day=1, requested_units=6)
            self.assertEqual(r["resource_id"], "spring_water")
            total += r["credited_units"]
        self.assertEqual(total, cap)
        with self.assertRaises(RuntimeError):
            owner.extract("R-DEPLETED", site.site_id, "CIT-01", day=1, requested_units=1)

        recharged = owner.advance_day(day=3, season="spring")
        self.assertGreater(recharged[site.site_id], 0)
        self.assertLessEqual(owner.sites[site.site_id].pool_current, cap)

    def test_rejects_duplicate_forged_and_invalid_claims(self) -> None:
        site = find_seeded_spring()
        owner = sw.SpringWaterOwner([site])
        owner.extract("DUP-1", site.site_id, "CIT-01", day=1, requested_units=2)
        with self.assertRaises(ValueError):
            owner.extract("DUP-1", site.site_id, "CIT-01", day=1, requested_units=2)
        with self.assertRaises(KeyError):
            owner.extract("BAD-SITE", "SPRING:fake:0:0", "CIT-01", day=1, requested_units=1)
        with self.assertRaises(ValueError):
            owner.extract("BAD-QTY", site.site_id, "CIT-01", day=1, requested_units=99)
        with self.assertRaises(ValueError):
            owner.extract("BAD-ZERO", site.site_id, "CIT-01", day=1, requested_units=0)
        with self.assertRaises(ValueError):
            owner.extract("NO-WORKER", site.site_id, "", day=1, requested_units=1)

    def test_save_restore_roundtrip_and_tamper_rejection(self) -> None:
        site = find_seeded_spring()
        owner = sw.SpringWaterOwner([site])
        owner.extract("S-1", site.site_id, "CIT-01", day=1, requested_units=4)
        saved = json.loads(json.dumps(owner.to_save_dict()))
        restored = sw.SpringWaterOwner.from_save_dict(saved)
        self.assertEqual(restored.sites[site.site_id].pool_current, owner.sites[site.site_id].pool_current)
        self.assertEqual(restored.receipts, owner.receipts)

        tampered = dict(saved)
        tampered["sites"] = dict(saved["sites"])
        tampered["sites"][site.site_id] = dict(saved["sites"][site.site_id], pool_current=999)
        with self.assertRaises(ValueError):
            sw.SpringWaterOwner.from_save_dict(tampered)


if __name__ == "__main__":
    unittest.main()
