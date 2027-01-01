"""Explicit search-only far-art admission retains every staged target and owner."""
import json
from pathlib import Path
import shutil
import tempfile
import unittest
from stage_android_preview import manifest_assets
from v1_domestic_geometry import DOMESTIC_PATH,DOMESTIC_SPECS,ACTIVE_SPECS,BIRD_SPECS,read_domestic_rows
from v1_stage_contract import selected_assets,CORE_PATH,CITIZENS_PATH,OVERLAY_PATHS,GEOMETRY_PLAN_PATH,FAUNA4_PATH,FAUNA5_PATH,FAUNA6_PATH,FAUNA7_PATH

PROJECT=Path(__file__).resolve().parents[1]


class DomesticFarStage(unittest.TestCase):
    def setup_copy(self, root):
        for rel in (CORE_PATH,CITIZENS_PATH,*OVERLAY_PATHS,GEOMETRY_PLAN_PATH,FAUNA4_PATH,FAUNA5_PATH,FAUNA6_PATH,FAUNA7_PATH,
                    Path("game/data/animal_animation_bindings.json"),Path("game/data/animal_species.json"),Path("game/data/juvenile_model_bindings.json")):
            target=root/rel;target.parent.mkdir(parents=True,exist_ok=True)
            shutil.copyfile(PROJECT/rel,target)

    def test_actual_stage_admission(self):
        selected=manifest_assets(PROJECT,"v1")
        legacy=manifest_assets(PROJECT,"legacy")
        self.assertEqual(len(selected),len({row["target"] for row in selected}))
        self.assertEqual(len([r for r in selected if r.get("domestic_search") is True]),23)
        for id,(filename,size,sha,dsize,dsha,*_) in ACTIVE_SPECS.items():
            target="animal_assets/"+filename
            row,=[r for r in selected if r["target"]==target]
            self.assertEqual((row["ids"],row["sha256"],row["expected_bytes"]),([id],sha,size))
            self.assertEqual((row["geometry_bytes"],row["geometry_sha256"]),(dsize,dsha))
            row,=[r for r in legacy if r["target"]==target]
            self.assertEqual(row["sha256"],sha)
            self.assertNotIn("geometry_repo_path",row)

    def test_all_existing_managed_owners_covered(self):
        species=json.loads((PROJECT/"game/data/animal_species.json").read_text())["records"]
        variants=json.loads((PROJECT/"game/data/juvenile_model_bindings.json").read_text())["variants"]
        native={id for row in json.loads((PROJECT/GEOMETRY_PLAN_PATH).read_text())["lods"] if "/fauna/" in row["path"] for id in row["ids"]}
        managed={r["id"] for r in species if r["management"]=="managed" and r["id"].startswith("PAN-")}
        for id,row in variants.items():
            if row["adult_species_id"] in managed:managed.add(id)
        self.assertEqual(len(managed),41)
        self.assertEqual(len(managed&native),18)
        self.assertEqual(managed-native,set(ACTIVE_SPECS))
        self.assertFalse(set(ACTIVE_SPECS)&native)

    def test_stage_only_replacement(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            self.setup_copy(root)
            self.assertFalse(selected_assets(root)[1])
            before=manifest_assets(root,"v1")
            (root/DOMESTIC_PATH).unlink()
            self.assertFalse(selected_assets(root)[1])
            after=manifest_assets(root,"v1")
            self.assertEqual({x["target"] for x in before},{x["target"] for x in after})
            promoted=[r for r in before if r.get("domestic_search") is True]
            self.assertEqual(len(promoted),23)
            for r in promoted:
                old,=[x for x in after if x["target"]==r["target"]]
                self.assertEqual((old["repo_path"],old["sha256"],old["domestic_search"]),(r["repo_path"],r["sha256"],r["ids"][0]))
                self.assertNotIn("geometry_repo_path",old)

    def test_manifest_tampering(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            self.setup_copy(root)
            path=root/DOMESTIC_PATH;raw=path.read_text()
            for field,value in (("id","PAN-000001"),("node","PAN-000024_R0"),("domestic_search",False),("budget",300),("triangles",149),("r1_triangles",500),("bones",2)):
                doc=json.loads(raw)
                doc["packs"][0]["models"][0][field]=value
                path.write_text(json.dumps(doc))
                with self.assertRaises(ValueError):selected_assets(root)
            for field,value in (("source_sha256","0"*64),("derivative_sha256","0"*64),("bytes",100),("repository_path","assets/runtime/fauna/Other.glb")):
                doc=json.loads(raw)
                doc["packs"][0][field]=value;path.write_text(json.dumps(doc))
                with self.assertRaises(ValueError):selected_assets(root)
            doc=json.loads(raw);doc["packs"].append(doc["packs"][0]);path.write_text(json.dumps(doc))
            with self.assertRaises(ValueError):selected_assets(root)

    def test_original_bird_tier_immutable(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);self.setup_copy(root)
            path=root/DOMESTIC_PATH;raw=path.read_text()
            for key,value in (("node","PAN-000004_R2"),("original_r2_triangles",150),("r0_triangles",400),("domestic_bird",False)):
                doc=json.loads(raw)
                row=next(r for r in doc["packs"] if r["models"][0]["id"]=="PAN-000004")
                row["models"][0][key]=value;path.write_text(json.dumps(doc))
                with self.assertRaises(ValueError):selected_assets(root)

    def test_biological_juvenile_tampering(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);self.setup_copy(root)
            path=root/DOMESTIC_PATH;raw=path.read_text()
            for key,value in (("adult_species_id","PAN-000025"),("domestic_juvenile",False),("node","JUV-PAN-000024_R1")):
                doc=json.loads(raw)
                row=next(r for r in doc["packs"] if r["models"][0]["id"]=="JUV-PAN-000024")
                row["models"][0][key]=value;path.write_text(json.dumps(doc))
                with self.assertRaises(ValueError):selected_assets(root)
            path.write_text(raw)
            bindings=root/"game/data/juvenile_model_bindings.json";doc=json.loads(bindings.read_text())
            doc["variants"]["JUV-PAN-000024"]["adult_species_id"]="PAN-000025"
            bindings.write_text(json.dumps(doc))
            with self.assertRaises(ValueError):manifest_assets(root,"v1")

    def test_owner_tampering_rejected(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);self.setup_copy(root)
            path=root/"game/data/animal_species.json";doc=json.loads(path.read_text())
            row=next(r for r in doc["records"] if r["id"]=="PAN-000024");row["management"]="wild"
            path.write_text(json.dumps(doc))
            with self.assertRaises(ValueError):manifest_assets(root,"v1")

    def test_native_clip_scope(self):
        for row in read_domestic_rows(PROJECT):
            self.assertTrue(row["models"][0]["native_clips"])


if __name__=="__main__":unittest.main()
