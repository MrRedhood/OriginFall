import tempfile
import unittest
from pathlib import Path
from stage_android_preview import sha256
from stage_integrated_android import omit_optional_close_packs

class IntegratedVisualBudget(unittest.TestCase):
    def test_only_checked_optional_export_copies_are_omitted(self):
        names = ["animal_assets/close/African_Elephant_close.glb",
                 "animal_assets/close/Bengal_Tiger_close.glb",
                 "animal_assets/close/Rabbit_close.glb",
                 "animal_assets/close/WildBoar_close.glb",
                 "animal_assets/close/Horse_close.glb",
                 "vehicle_assets/Vehicles_HumanPowered_001.glb"]
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            project = root / "export"
            sources = root / "source"
            rows = []
            for i, name in enumerate(names):
                for base in [project, sources]:
                    f = base / name
                    f.parent.mkdir(parents=True, exist_ok=True)
                    f.write_bytes(bytes([i+1]) * (100+i))
                f = project / name
                rows.append({"target": name, "repo_path": str(sources / name),
                             "actual_bytes": f.stat().st_size, "actual_sha256": sha256(f)})
            manifest = {"asset_packs": rows, "raw_glb_bytes": sum(row["actual_bytes"] for row in rows), "verified_git_blob_count": len(rows)}
            omit_optional_close_packs(project, manifest)
            self.assertEqual(manifest["raw_glb_bytes"], 105)
            self.assertEqual(manifest["verified_git_blob_count"], 1)
            self.assertEqual([r["target"] for r in manifest["asset_packs"]], names[5:])
            self.assertTrue(all((sources / name).is_file() for name in names))
            self.assertTrue(all(not (project/name).exists() for name in names[:5]))
            self.assertTrue((project / names[5]).is_file())
            self.assertEqual(len(manifest["optional_inspection_packs_omitted"]), 5)
if __name__ == "__main__":
    unittest.main()
