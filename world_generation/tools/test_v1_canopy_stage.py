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

    def test_measured_high_traffic_species(self):
        selected=manifest_assets(PROJECT,"v1")
        original=manifest_assets(PROJECT,"legacy")
        exact={
            "Fiber_Woodland_Flora_015.glb":(2709620,2727464,"b8c967234d8451b619192ae59b182eb3acc4289807b90ce0c41d327eeca050d0",["PLT-000147","PLT-000149"]),
            "Wild_Fruits_Flora_001.glb":(2569924,2580580,"41e9b7831c6b2992381a203d605040572233edec012699f88474f6ca318625e0",["PLT-000001"]),
            "Wild_Fruits_Flora_003.glb":(2612568,2643100,"5f38c8b8012b11a8d8d6fe2b0fc2ed90d006a814a34d05db3df410bb76f48032",["PLT-000026","PLT-000028","PLT-000029"]),
        }
        overlay=json.loads((PROJECT/OVERLAY_PATHS[0]).read_text())
        self.assertEqual(len(selected),179)
        for pack,(source_bytes,geometry_bytes,sha,ids) in exact.items():
            active=[r for r in selected if r["target"]=="natural_assets/"+pack]
            self.assertEqual(len(active),1)
            self.assertEqual(active[0]["repo_path"],"assets/runtime/flora/"+pack)
            self.assertEqual(active[0]["expected_bytes"],source_bytes)
            self.assertEqual(active[0]["geometry_bytes"],geometry_bytes)
            self.assertEqual(active[0]["geometry_sha256"],sha)
            roles=next(r["models"] for r in overlay["packs"] if r["repository_path"]=="assets/runtime/flora/"+pack)
            self.assertEqual([r["id"] for r in roles],ids)
            legacy=next(r for r in original if r["target"]=="natural_assets/"+pack)
            self.assertEqual(legacy["repo_path"],active[0]["repo_path"])
            self.assertNotIn("geometry_repo_path",legacy)
        # The fern proposal was rejected by four-angle silhouette QA; never
        # silently admit it or change the prior exact Willow derivative.
        self.assertFalse(any(r["id"]=="PLT-000052" for row in overlay["packs"] for r in row["models"] if r.get("mobile_canopy")))
        self.assertEqual(sum(r.get("mobile_canopy") is True for row in overlay["packs"] for r in row["models"]),10)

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
