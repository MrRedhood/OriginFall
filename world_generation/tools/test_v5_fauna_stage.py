#!/usr/bin/env python3
"""Exact unchanged authored ecology pack and fail-closed stage selection."""
from pathlib import Path
import json
import shutil
import tempfile
import unittest
from v1_stage_contract import (
    FAUNA4_PATH, FAUNA5_PATH, FAUNA6_PATH, FAUNA7_PATH, FAUNA5_IDS, FAUNA5_SOURCE, FAUNA5_BYTES, FAUNA5_SHA256,
    MAX_V1_PACKS, MAX_V1_RAW_BYTES, CORE_PATH, CITIZENS_PATH, OVERLAY_PATHS,
    GEOMETRY_PLAN_PATH, CARDS_PATH, approved_card_pages, selected_assets,
)
from stage_android_preview import manifest_assets, source_paths

PROJECT = Path(__file__).resolve().parents[1]


class OriginalRevision5Stage(unittest.TestCase):
    def test_exact_original_only(self):
        selected, missing = selected_assets(PROJECT)
        self.assertFalse(missing)
        pack = [r for r in selected if r["repo_path"] == FAUNA5_SOURCE]
        self.assertEqual(len(pack), 1)
        p = pack[0]
        self.assertEqual(p["ids"], sorted(FAUNA5_IDS))
        self.assertEqual(p["expected_bytes"], FAUNA5_BYTES)
        self.assertEqual(p["sha256"], FAUNA5_SHA256)
        self.assertTrue(p["original_geometry_verified"])
        self.assertNotIn("geometry_repo_path", p)
        self.assertLessEqual(len(selected), MAX_V1_PACKS)
        self.assertLessEqual(sum(r["expected_bytes"] for r in selected), MAX_V1_RAW_BYTES)
        self.assertIn(FAUNA5_PATH, source_paths(PROJECT, "v1"))
        self.assertIn(FAUNA5_PATH, source_paths(PROJECT, "legacy"))
        legacy = [r for r in manifest_assets(PROJECT, "legacy") if r["repo_path"] == FAUNA5_SOURCE]
        self.assertEqual(len(legacy), 1)
        self.assertNotIn("geometry_repo_path", legacy[0])

    def test_card_index_exact_roster_before_export(self):
        self.assertTrue(approved_card_pages(PROJECT))
        with tempfile.TemporaryDirectory() as tmp:
            project=Path(tmp)
            for rel in (CORE_PATH,CARDS_PATH):
                dst=project/rel
                dst.parent.mkdir(parents=True,exist_ok=True)
                shutil.copyfile(PROJECT/rel,dst)
            data=json.loads((project/CARDS_PATH).read_text())
            data["roster_sha256"]="0"*64
            (project/CARDS_PATH).write_text(json.dumps(data))
            with self.assertRaisesRegex(ValueError,"exact current roster"):
                approved_card_pages(project)

    def test_original_descriptor_tamper_and_missing(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            for rel in (CORE_PATH, CITIZENS_PATH, *OVERLAY_PATHS, FAUNA4_PATH, FAUNA5_PATH, FAUNA6_PATH, FAUNA7_PATH, GEOMETRY_PLAN_PATH):
                dst = project / rel
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(PROJECT / rel, dst)
            self.assertFalse(selected_assets(project)[1])
            original = (project / FAUNA5_PATH).read_text()
            for field, val in [
                ("original_geometry_verified", False),
                ("bytes", FAUNA5_BYTES + 1),
                ("sha256", "f" * 64),
                ("ids", ["PAN-000059"]),
            ]:
                bad = json.loads(original)
                bad["pack"][field] = val
                (project / FAUNA5_PATH).write_text(json.dumps(bad))
                with self.assertRaises(ValueError):
                    selected_assets(project)
            (project / FAUNA5_PATH).unlink()
            with self.assertRaises(ValueError):
                selected_assets(project)


if __name__ == "__main__":
    unittest.main()
