import copy
import tempfile
import unittest
from pathlib import Path
from stage_android_preview import sha256
from stage_integrated_android import omit_optional_close_packs

OPTIONAL = [
    "animal_assets/close/African_Elephant_close.glb",
    "animal_assets/close/Bengal_Tiger_close.glb",
    "animal_assets/close/Rabbit_close.glb",
    "animal_assets/close/WildBoar_close.glb",
    "animal_assets/close/Horse_close.glb",
    "animal_assets/close/Deer_close.glb",
]
RETAINED = [
    "animal_assets/close/Cattle_close.glb",
    "animal_assets/close/DomesticGoat_close.glb",
    "animal_assets/close/Sheep_close.glb",
    "animal_assets/Deer_mobile.glb",
    "animal_assets/Deer_juvenile.glb",
    "vehicle_assets/Vehicles_HumanPowered_001.glb",
]

class IntegratedVisualBudget(unittest.TestCase):
    def fixture(self, root):
        project = root / "export"
        sources = root / "source"
        rows = []
        source_hashes = {}
        for i, name in enumerate(OPTIONAL + RETAINED):
            for base in [project, sources]:
                f = base / name
                f.parent.mkdir(parents=True, exist_ok=True)
                f.write_bytes(bytes([i+1]) * (100+i))
            f = project / name
            source_hashes[name] = sha256(sources/name)
            rows.append({"target": name, "repo_path": str(sources / name),
                         "actual_bytes": f.stat().st_size, "actual_sha256": sha256(f)})
        manifest = {"asset_packs": rows, "raw_glb_bytes": sum(row["actual_bytes"] for row in rows), "verified_git_blob_count": len(rows)}
        return project, sources, source_hashes, manifest

    def test_only_checked_optional_export_copies_are_omitted(self):
        with tempfile.TemporaryDirectory() as temp:
            project, sources, hashes, manifest = self.fixture(Path(temp))
            kept = sum((project/name).stat().st_size for name in RETAINED)
            omit_optional_close_packs(project, manifest)
            self.assertEqual(manifest["raw_glb_bytes"], kept)
            self.assertEqual(manifest["verified_git_blob_count"], len(RETAINED))
            self.assertEqual([r["target"] for r in manifest["asset_packs"]], RETAINED)
            self.assertEqual({name: sha256(sources/name) for name in OPTIONAL+RETAINED}, hashes)
            self.assertTrue(all(not (project/name).exists() for name in OPTIONAL))
            self.assertTrue(all(sha256(project/name) == hashes[name] for name in RETAINED))
            self.assertEqual({r["target"] for r in manifest["optional_inspection_packs_omitted"]}, set(OPTIONAL))
            self.assertTrue(all(r["sha256"] == hashes[r["target"]] for r in manifest["optional_inspection_packs_omitted"]))

    def test_late_bad_or_missing_deer_copy_leaves_every_other_copy_and_manifest(self):
        for mode in ("tampered", "missing", "symlink", "duplicate", "missing_row"):
            with self.subTest(mode=mode), tempfile.TemporaryDirectory() as temp:
                project, sources, hashes, manifest = self.fixture(Path(temp))
                deer = project / OPTIONAL[-1]
                if mode == "tampered":
                    deer.write_bytes(b"x"*deer.stat().st_size)
                elif mode == "missing":
                    deer.unlink()
                elif mode == "symlink":
                    deer.unlink()
                    deer.symlink_to(sources/OPTIONAL[-1])
                elif mode == "duplicate":
                    manifest["asset_packs"].append(dict(manifest["asset_packs"][-1]))
                elif mode == "missing_row":
                    manifest["asset_packs"].pop(len(OPTIONAL)-1)
                prior = copy.deepcopy(manifest)
                with self.assertRaises(ValueError):
                    omit_optional_close_packs(project, manifest)
                self.assertEqual(manifest, prior)
                self.assertEqual({name: sha256(sources/name) for name in OPTIONAL+RETAINED}, hashes)
                self.assertTrue(all(sha256(project/name) == hashes[name] for name in OPTIONAL[:-1]+RETAINED))
                if mode == "symlink":
                    self.assertTrue(deer.is_symlink())
                if mode == "tampered":
                    self.assertNotEqual(sha256(deer), hashes[OPTIONAL[-1]])

if __name__ == "__main__":
    unittest.main()
