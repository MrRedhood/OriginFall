"""Explicit versioned canopy admission; no additional staged pack or source art."""
import json
from pathlib import Path
import shutil
import tempfile
import unittest

from stage_android_preview import manifest_assets
from v1_stage_contract import (
    CORE_PATH,CITIZENS_PATH,OVERLAY_PATHS,GEOMETRY_PLAN_PATH,FAUNA4_PATH,
    FAUNA5_PATH,FAUNA6_PATH,FAUNA7_PATH,selected_assets,
)

PROJECT=Path(__file__).resolve().parents[1]
SOURCE="assets/runtime/flora/Botanical_Herbs_Flora_006.glb"
TARGET="natural_assets/Botanical_Herbs_Flora_006.glb"


class CompactCanopyStage(unittest.TestCase):
    def test_actual_manifest(self):
        selected=manifest_assets(PROJECT,"v1")
        pack=[r for r in selected if r["target"]==TARGET]
        self.assertEqual(len(pack),1)
        self.assertEqual(pack[0]["repo_path"],SOURCE)
        self.assertEqual(pack[0]["expected_bytes"],2409984)
        self.assertEqual(pack[0]["geometry_bytes"],2423676)
        self.assertEqual(pack[0]["geometry_sha256"],"4a5d467c03d1bd9424d8efd4d71e5c572283cd8eb757990c02e6a8ec9fe7839c")
        # Same original source exists in developer/legacy and is not remapped.
        legacy=[r for r in manifest_assets(PROJECT,"legacy") if r["target"]==TARGET]
        self.assertEqual(len(legacy),1)
        self.assertEqual(legacy[0]["repo_path"],SOURCE)
        self.assertNotIn("geometry_repo_path",legacy[0])

    def test_small_exact_cohort(self):
        selected=manifest_assets(PROJECT,"v1")
        source="assets/runtime/flora/Forest_Coastal_Ornamental_Flora_019.glb"
        target="natural_assets/Forest_Coastal_Ornamental_Flora_019.glb"
        pack=[r for r in selected if r["target"]==target]
        self.assertEqual(len(pack),1)
        self.assertEqual(pack[0]["repo_path"],source)
        self.assertEqual(pack[0]["expected_bytes"],2751812)
        self.assertEqual(pack[0]["geometry_bytes"],2786968)
        self.assertEqual(pack[0]["geometry_sha256"],"19e091f1783c8f5bd75ff8d61725dedc6bd69ab843e1e06a13201d0f781e7527")
        legacy=[r for r in manifest_assets(PROJECT,"legacy") if r["target"]==target]
        self.assertEqual(len(legacy),1)
        self.assertNotIn("geometry_repo_path",legacy[0])

    def test_malformed_admission_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            files=(CORE_PATH,CITIZENS_PATH,*OVERLAY_PATHS,GEOMETRY_PLAN_PATH,FAUNA4_PATH,FAUNA5_PATH,FAUNA6_PATH,FAUNA7_PATH)
            for rel in files:
                target=root/rel;target.parent.mkdir(parents=True,exist_ok=True)
                shutil.copyfile(PROJECT/rel,target)
            self.assertFalse(selected_assets(root)[1])
            path=root/OVERLAY_PATHS[0]
            old=path.read_text()
            for field,value in (("mobile_canopy",False),("id","PLT-000056"),("node","PLT-000055_R2"),("triangles",201),("budget",6)):
                doc=json.loads(old)
                p=next(x for x in doc["packs"] if x["repository_path"]==SOURCE)
                p["models"][0][field]=value;path.write_text(json.dumps(doc))
                with self.assertRaises(ValueError):selected_assets(root)
            path.write_text(old)
            # Duplicates, noncanonical order, and an oversized cohort must
            # fail before the source pack is staged.
            for edit in (lambda rows:rows+[rows[0]],lambda rows:list(reversed(rows)),lambda rows:rows[:1]+rows[:1]+rows[1:2]):
                doc=json.loads(old)
                p=next(x for x in doc["packs"] if x["repository_path"].endswith("Forest_Coastal_Ornamental_Flora_019.glb"))
                p["models"]=edit(p["models"]);path.write_text(json.dumps(doc))
                with self.assertRaises(ValueError):selected_assets(root)
            path.write_text(old)
            path=root/GEOMETRY_PLAN_PATH
            doc=json.loads(path.read_text())
            next(x for x in doc["lods"] if x["path"]==SOURCE)["ids"]=["PLT-000056"]
            path.write_text(json.dumps(doc))
            with self.assertRaises(ValueError):selected_assets(root)


if __name__=="__main__":
    unittest.main()
