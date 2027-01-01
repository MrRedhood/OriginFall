#!/usr/bin/env python3
"""Unit tests for AG-W09 bounded local terrain alteration delta contract."""

from __future__ import annotations

import json
import math
import sys
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "antigravity/tools"))
import ag_w09_terrain_delta as td  # noqa: E402


class TestTerrainDelta(unittest.TestCase):
    def test_cut_fill_balance_and_exact_undo(self) -> None:
        s = td.TerrainDeltaStore()
        s.apply_op("OP-1", "cut", {(100, 200): -2.5, (101, 200): -1.5})
        s.apply_op("OP-2", "fill", {(102, 200): 3.0})
        self.assertEqual(s.total_cut_mm, 4000)
        self.assertEqual(s.total_fill_mm, 3000)
        self.assertEqual(s.net_soil_balance_mm(), 1000)

        s.undo_last()
        self.assertEqual(s.get_delta_mm(102, 200), 0)
        s.undo_last()
        self.assertEqual(s.cell_deltas_mm, {})
        self.assertEqual(s.total_cut_mm, 0)
        self.assertEqual(s.total_fill_mm, 0)

    def test_rejects_out_of_bounds_nonfinite_cap_and_duplicate_op(self) -> None:
        s = td.TerrainDeltaStore()
        with self.assertRaises(ValueError):
            s.apply_op("OOB", "cut", {(-1, 0): -1.0})
        with self.assertRaises(ValueError):
            s.apply_op("OOB2", "cut", {(td.WORLD_SIZE_M, 0): -1.0})
        with self.assertRaises(ValueError):
            s.apply_op("NAN", "fill", {(1, 1): math.nan})
        with self.assertRaises(ValueError):
            s.apply_op("TOO_DEEP", "canal", {(1, 1): -35.0})
        s.apply_op("OK-1", "grade", {(10, 10): 1.0})
        with self.assertRaises(ValueError):
            s.apply_op("OK-1", "grade", {(10, 10): 1.0})

    def test_save_restore_replays_ops_and_rejects_forged_aggregates(self) -> None:
        s = td.TerrainDeltaStore()
        s.apply_op("OP-1", "canal", {(50, 50): -2.0})
        saved = json.loads(json.dumps(s.to_save_dict()))
        restored = td.TerrainDeltaStore.from_save_dict(saved)
        self.assertEqual(restored.get_delta_mm(50, 50), -2000)

        forged = dict(saved)
        forged["total_cut_mm"] = 999999
        with self.assertRaises(ValueError):
            td.TerrainDeltaStore.from_save_dict(forged)


if __name__ == "__main__":
    unittest.main()
