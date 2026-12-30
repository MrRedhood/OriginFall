#!/usr/bin/env python3
"""Proof that one approved terrestrial pack enters only the bounded V1 stage."""
from pathlib import Path
import json
import shutil
import tempfile
import unittest
from v1_stage_contract import (
    FAUNA4_IDS, FAUNA4_PATH, FAUNA4_SOURCE, FAUNA4_BYTES, FAUNA5_PATH, FAUNA6_PATH, FAUNA7_PATH, GEOMETRY_PLAN_PATH,
    MAX_V1_PACKS, MAX_V1_RAW_BYTES, CORE_PATH, CITIZENS_PATH, OVERLAY_PATHS,
    selected_assets,
)
from stage_android_preview import manifest_assets, source_paths

PROJECT = Path(__file__).resolve().parents[1]


class ApprovedRevision4Stage(unittest.TestCase):
    def test_actual_selected_pack(self):
        selected, missing = selected_assets(PROJECT)
        self.assertFalse(missing)
        pack = [row for row in selected if row["repo_path"] == FAUNA4_SOURCE]
        self.assertEqual(len(pack), 1)
        self.assertEqual(pack[0]["ids"], sorted(FAUNA4_IDS))
        self.assertEqual(pack[0]["expected_bytes"], FAUNA4_BYTES)
        self.assertEqual(pack[0]["geometry_bytes"], 3989748)
        self.assertEqual(pack[0]["geometry_sha256"], "d545cac89b2fef21a9c1600e01added161246b80f06a5110617405f20f5e19ee")
        self.assertLessEqual(len(selected), MAX_V1_PACKS)
        self.assertLessEqual(sum(row["expected_bytes"] for row in selected), MAX_V1_RAW_BYTES)
        self.assertIn(FAUNA4_PATH, source_paths(PROJECT, "v1"))
        self.assertIn(FAUNA4_PATH, source_paths(PROJECT, "legacy"))
        # Legacy/integrated already staged this same original source. No new
        # pack, no duplicate or geometry derivative is selected for that tier.
        legacy = [row for row in manifest_assets(PROJECT, "legacy") if row["repo_path"] == FAUNA4_SOURCE]
        self.assertEqual(len(legacy), 1)
        self.assertNotIn("geometry_repo_path", legacy[0])

    def test_tampered_or_missing_descriptor_fails_closed(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            for rel in (CORE_PATH, CITIZENS_PATH, *OVERLAY_PATHS, FAUNA4_PATH, FAUNA5_PATH, FAUNA6_PATH, FAUNA7_PATH, GEOMETRY_PLAN_PATH):
                dst = project / rel
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(PROJECT / rel, dst)
            self.assertFalse(selected_assets(project)[1])
            original = (project / FAUNA4_PATH).read_text()
            for field, value in [
                ("bytes", FAUNA4_BYTES + 1),
                ("sha256", "f" * 64),
                ("ids", ["FAU-000037"]),
                ("target", "animal_assets/missing.glb"),
            ]:
                changed = json.loads(original)
                changed["pack"][field] = value
                (project / FAUNA4_PATH).write_text(json.dumps(changed))
                with self.assertRaises(ValueError):
                    selected_assets(project)
            (project / FAUNA4_PATH).unlink()
            with self.assertRaises(ValueError):
                selected_assets(project)


if __name__ == "__main__":
    unittest.main()
