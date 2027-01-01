#!/usr/bin/env python3
"""Unit tests for AG-W09 (v2 hardened) bounded local terrain delta contract."""

from __future__ import annotations

import hashlib
import json
import math
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w09_terrain_delta as td  # noqa: E402


def resign(payload: dict) -> dict:
    clean = {k: v for k, v in payload.items() if k != "digest"}
    clean["digest"] = hashlib.sha256(
        json.dumps(clean, sort_keys=True, separators=(",", ":")).encode("utf-8")
    ).hexdigest()
    return clean


class TestTerrainDeltaHardened(unittest.TestCase):
    def test_sign_semantics_locality_and_finite_soil(self) -> None:
        s = td.TerrainDeltaStore(world_seed=42, world_size_m=1_500_000, terrain_revision=2, initial_soil_mm=0)
        # cut with positive delta rejected
        with self.assertRaises(ValueError):
            s.apply_op("BAD-CUT", "cut", {(10, 10): 1.0})
        # fill with negative delta rejected
        with self.assertRaises(ValueError):
            s.apply_op("BAD-FILL", "fill", {(10, 10): -1.0})
        # disjoint world-edge cells in one local op rejected
        with self.assertRaises(ValueError):
            s.apply_op("DISJOINT", "canal", {(0, 0): -1.0, (1_499_999, 1_499_999): -1.0})
        # fill without available soil rejected
        with self.assertRaises(RuntimeError):
            s.apply_op("NO-SOIL", "fill", {(10, 10): 2.0})

        # Cut first credits finite soil, then fill consumes it
        s.apply_op("CUT-1", "cut", {(10, 10): -3.0})
        self.assertEqual(s.available_soil_mm, 3000)
        s.apply_op("FILL-1", "fill", {(11, 10): 2.5})
        self.assertEqual(s.available_soil_mm, 500)

    def test_undo_retires_op_id_and_supports_v1_world_size(self) -> None:
        s = td.TerrainDeltaStore(world_seed=7, world_size_m=1_000_000, terrain_revision=1, initial_soil_mm=0)
        s.apply_op("OP-1", "cut", {(100, 100): -1.0})
        s.undo_last()
        self.assertEqual(s.get_delta_mm(100, 100), 0)
        with self.assertRaises(ValueError):
            s.apply_op("OP-1", "cut", {(100, 100): -1.0})

        # Non-finite and bad world size rejected
        with self.assertRaises(ValueError):
            s.apply_op("NAN", "cut", {(10, 10): math.nan})
        with self.assertRaises(ValueError):
            td.TerrainDeltaStore(world_size_m=999)

    def test_rejects_forged_per_op_totals_after_rehash(self) -> None:
        s = td.TerrainDeltaStore(world_seed=42, world_size_m=1_500_000, terrain_revision=2, initial_soil_mm=0)
        s.apply_op("OP-1", "canal", {(50, 50): -2.0})
        saved = s.to_save_dict()
        restored = td.TerrainDeltaStore.from_save_dict(saved)
        self.assertEqual(restored.get_delta_mm(50, 50), -2000)

        forged = json.loads(json.dumps(saved))
        forged["ops"][0]["cut_mm_total"] = 999_999_999
        with self.assertRaises(ValueError):
            td.TerrainDeltaStore.from_save_dict(resign(forged))


if __name__ == "__main__":
    unittest.main()
