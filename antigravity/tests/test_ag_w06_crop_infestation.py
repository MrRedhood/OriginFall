#!/usr/bin/env python3
"""Unit tests for AG-W06 (v2 hardened) crop infestation & rotation module."""

from __future__ import annotations

import hashlib
import json
import math
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w06_crop_infestation as ci  # noqa: E402


def resign(payload: dict) -> dict:
    clean = {k: v for k, v in payload.items() if k != "digest"}
    clean["digest"] = hashlib.sha256(
        json.dumps(clean, sort_keys=True, separators=(",", ":")).encode("utf-8")
    ).hexdigest()
    return clean


class TestCropInfestationHardened(unittest.TestCase):
    def _make_owner(self) -> ci.CropInfestationOwner:
        o = ci.CropInfestationOwner(known_workers={"W-1", "W-2"}, current_day=1)
        o.register_plot("P-1", 0, 0, "wheat", consecutive_same_family=2, growth_pct=75.0, base_expected_yield=20, infestation=0.5)
        o.register_plot("P-2", 1, 0, "wheat", consecutive_same_family=0, growth_pct=50.0, base_expected_yield=20, infestation=0.0)
        o.register_plot("P-3", 0, 1, "lentil", consecutive_same_family=0, growth_pct=50.0, base_expected_yield=20, infestation=0.0)
        return o

    def test_spatial_bucket_spread_and_authoritative_crop_family(self) -> None:
        o = self._make_owner()
        with self.assertRaises(ValueError):
            o.register_plot("BAD-CROP", 5, 5, "dragonfruit_fake")
        deltas = o.advance_day(season="summer", humidity=0.8, temp_c=24.0)
        self.assertGreater(deltas["P-2"], 0.0)
        self.assertEqual(deltas["P-3"], 0.0)

    def test_no_free_rotation_cycle_and_no_double_clear(self) -> None:
        o = self._make_owner()
        # Cannot rotate an uncleared plot
        with self.assertRaises(RuntimeError):
            o.rotate_plot("ROT-1", "W-1", 1, "P-1", "lentil")

        # Salvage completes cycle -> rotation mitigates carryover
        r = o.early_salvage_harvest("S-1", "W-1", 1, "P-1")
        self.assertGreater(r["salvaged_yield"], 0)
        # Cannot clear an already-cleared plot
        with self.assertRaises(RuntimeError):
            o.clear_and_replant_prep("CLR-DUP", "W-2", 1, "P-1")

        rot = o.rotate_plot("ROT-2", "W-2", 1, "P-1", "lentil")
        self.assertTrue(rot["mitigated"])
        self.assertAlmostEqual(rot["infestation_after"], 0.2)

    def test_rejects_nonfinite_cap_and_recomputed_digest_fraud(self) -> None:
        o = self._make_owner()
        with self.assertRaises(ValueError):
            o.advance_day("summer", math.nan, 20.0)
        with self.assertRaises(ValueError):
            o.register_plot("BIG", 9, 9, "wheat", base_expected_yield=1_000_000)

        o.clear_and_replant_prep("C-1", "W-1", 1, "P-1")
        saved = o.to_save_dict()

        # Forged worker_days_used cleared + recomputed digest
        f1 = json.loads(json.dumps(saved))
        f1["worker_days_used"] = []
        with self.assertRaises(ValueError):
            ci.CropInfestationOwner.from_save_dict(resign(f1))

        # Forged receipt with unknown plot + future day + huge yield + recomputed digest
        f2 = json.loads(json.dumps(saved))
        f2["receipts"]["FAKE"] = {
            "kind": "early_salvage", "receipt_id": "FAKE", "worker_id": "W-2",
            "day": 999, "plot_id": "GHOST", "salvaged_yield": 999_999_999,
        }
        with self.assertRaises(ValueError):
            ci.CropInfestationOwner.from_save_dict(resign(f2))


if __name__ == "__main__":
    unittest.main()
