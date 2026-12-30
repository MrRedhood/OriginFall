#!/usr/bin/env python3
"""Four exact existing rigged wildlife packs; no broad stage increase or source mutation."""
from pathlib import Path
import json
import shutil
import tempfile
import unittest
from v1_stage_contract import (
    FAUNA4_PATH, FAUNA5_PATH, FAUNA6_PATH, FAUNA7_PATH, FAUNA7_PACKS, FAUNA7_IDS,
    MAX_V1_PACKS, MAX_V1_RAW_BYTES, CORE_PATH, CITIZENS_PATH, OVERLAY_PATHS,
    GEOMETRY_PLAN_PATH, selected_assets,
)
from stage_android_preview import manifest_assets, source_paths

PROJECT = Path(__file__).resolve().parents[1]


class Revision7Stage(unittest.TestCase):
    def test_exact_packs_and_derivatives(self):
        selected, missing = selected_assets(PROJECT)
        self.assertFalse(missing)
        picks = [r for r in selected if r["repo_path"] in FAUNA7_PACKS]
        self.assertEqual(len(picks), 4)
        self.assertEqual(set().union(*(set(row["ids"]) for row in picks)), FAUNA7_IDS)
        self.assertEqual(sum(row["expected_bytes"] for row in picks), 6896196)
        self.assertEqual(sum(row["geometry_bytes"] for row in picks), 6966796)
        self.assertLessEqual(len(selected), MAX_V1_PACKS)
        self.assertLessEqual(sum(row["expected_bytes"] for row in selected), MAX_V1_RAW_BYTES)
        for row in picks:
            self.assertEqual(set(row["ids"]),FAUNA7_PACKS[row["repo_path"]][2])
            self.assertEqual(row["sha256"],FAUNA7_PACKS[row["repo_path"]][0])
            self.assertFalse(row["original_geometry_verified"])
        self.assertIn(FAUNA7_PATH, source_paths(PROJECT, "v1"))
        self.assertIn(FAUNA7_PATH, source_paths(PROJECT, "legacy"))
        legacy = [r for r in manifest_assets(PROJECT, "legacy") if r["repo_path"] in FAUNA7_PACKS]
        self.assertEqual(len(legacy), 4)
        self.assertTrue(all("geometry_repo_path" not in row for row in legacy))

    def test_fail_closed_wrong_source_ids_size_or_missing(self):
        with tempfile.TemporaryDirectory() as tmp:
            project=Path(tmp)
            for rel in (CORE_PATH,CITIZENS_PATH,*OVERLAY_PATHS,FAUNA4_PATH,FAUNA5_PATH,FAUNA6_PATH, FAUNA7_PATH,GEOMETRY_PLAN_PATH):
                dst=project/rel;dst.parent.mkdir(parents=True,exist_ok=True)
                shutil.copyfile(PROJECT/rel,dst)
            self.assertFalse(selected_assets(project)[1])
            original=(project/FAUNA7_PATH).read_text()
            for field,val in [("repository_path","assets/runtime/fauna/unapproved.glb"),("bytes",1),("ids",["FAU-000081"]),("sha256","f"*64)]:
                bad=json.loads(original);bad["packs"][0][field]=val
                (project/FAUNA7_PATH).write_text(json.dumps(bad))
                with self.assertRaises(ValueError):selected_assets(project)
            (project/FAUNA7_PATH).unlink()
            with self.assertRaises(ValueError):selected_assets(project)


if __name__=="__main__":unittest.main()
