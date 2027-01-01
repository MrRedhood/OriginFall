#!/usr/bin/env python3
"""Unit tests for AG-W04 (v2 hardened) persistent fishery owner — covers all 8 Dot probes."""

from __future__ import annotations

import hashlib
import json
import math
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w04_persistent_fishery as pf  # noqa: E402


def resign(payload: dict) -> dict:
    clean = {k: v for k, v in payload.items() if k != "digest"}
    clean["digest"] = hashlib.sha256(
        json.dumps(clean, sort_keys=True, separators=(",", ":")).encode("utf-8")
    ).hexdigest()
    return clean


class TestPersistentFisheryHardened(unittest.TestCase):
    def _make_owner(self) -> pf.PersistentFisheryOwner:
        o = pf.PersistentFisheryOwner(known_workers={"F-1", "F-2"}, current_day=1)
        o.register_water_body(
            "RIVER-1", kind="river", species_id="rainbow_trout_meat",
            area_m2=12000.0, carrying_capacity=20, min_broodstock=4, base_daily_regen=2, initial_stock=12,
        )
        o.register_water_body(
            "LAKE-1", kind="closed_lake", species_id="common_carp_meat",
            area_m2=8000.0, carrying_capacity=15, min_broodstock=3, base_daily_regen=2, initial_stock=10,
        )
        o.register_catch_zone("Z-R1", "RIVER-1", 10.0, 10.0, 30.0, is_in_active_window=True)
        o.register_catch_zone("Z-R2", "RIVER-1", 25.0, 10.0, 30.0, is_in_active_window=True)
        o.register_catch_zone("Z-OFF", "LAKE-1", 5000.0, 5000.0, 40.0, is_in_active_window=False)
        o.add_owned_gear("fishing_net", 4)
        return o

    def test_overlapping_same_body_shares_stock_and_rejects_cross_body_alias(self) -> None:
        o = self._make_owner()
        self.assertTrue(o.zones_overlap("Z-R1", "Z-R2"))
        with self.assertRaises(ValueError):
            o.register_catch_zone("Z-ALIAS", "LAKE-1", 10.0, 10.0, 30.0, is_in_active_window=True)

        r1 = o.fish_shift("C-1", "F-1", 1, "Z-R1", "fishing_net", 6)
        r2 = o.fish_shift("C-2", "F-2", 1, "Z-R2", "fishing_net", 6)
        self.assertEqual(r1["catch_credited"], 6)
        self.assertEqual(r2["catch_credited"], 2)  # capped by min_broodstock=4
        self.assertEqual(o.water_bodies["RIVER-1"].stock_current, 4)

    def test_rejects_bad_bools_oob_coords_tiny_area_and_closed_winter(self) -> None:
        o = self._make_owner()
        with self.assertRaises(ValueError):
            o.register_catch_zone("Z-STR", "RIVER-1", 200.0, 200.0, 10.0, is_in_active_window="false")  # type: ignore[arg-type]
        with self.assertRaises(ValueError):
            o.register_catch_zone("Z-OOB", "RIVER-1", 5_000_000.0, 10.0, 10.0)
        with self.assertRaises(ValueError):
            o.register_water_body("TINY", "closed_lake", "carp", 0.001, 10, 2, 1)
        with self.assertRaises(ValueError):
            o.register_water_body("NAN", "river", "cod", math.nan, 10, 2, 1)
        with self.assertRaises(RuntimeError):
            o.fish_shift("WIN", "F-1", 1, "Z-R1", "fishing_net", 1, season="winter")

    def test_associative_regeneration(self) -> None:
        a = self._make_owner()
        b = self._make_owner()
        for _ in range(5):
            a.advance_day(1, "autumn")
        b.advance_day(5, "autumn")
        self.assertEqual(a.water_bodies["RIVER-1"].stock_current, b.water_bodies["RIVER-1"].stock_current)
        self.assertEqual(a.water_bodies["RIVER-1"].regen_carry_hundredths, b.water_bodies["RIVER-1"].regen_carry_hundredths)

    def test_rejects_recomputed_digest_fraud_and_bad_chronology(self) -> None:
        o = self._make_owner()
        o.fish_shift("C-1", "F-1", 1, "Z-R1", "fishing_net", 2)
        saved = o.to_save_dict()

        # Forged worker_days_used cleared with recomputed digest
        f1 = json.loads(json.dumps(saved))
        f1["worker_days_used"] = []
        with self.assertRaises(ValueError):
            pf.PersistentFisheryOwner.from_save_dict(resign(f1))

        # Forged last_regen_day < 0 with recomputed digest
        f2 = json.loads(json.dumps(saved))
        f2["water_bodies"]["RIVER-1"]["last_regen_day"] = -999
        with self.assertRaises(ValueError):
            pf.PersistentFisheryOwner.from_save_dict(resign(f2))

        # Forged receipt with unknown zone/body/catch with recomputed digest
        f3 = json.loads(json.dumps(saved))
        f3["receipts"]["FAKE"] = {
            "receipt_id": "FAKE", "worker_id": "F-1", "day": 9999,
            "zone_id": "NOPE", "water_body_id": "NOPE", "species_id": "NOPE",
            "catch_credited": 1_000_000, "stock_after": -500,
        }
        with self.assertRaises(ValueError):
            pf.PersistentFisheryOwner.from_save_dict(resign(f3))


if __name__ == "__main__":
    unittest.main()
