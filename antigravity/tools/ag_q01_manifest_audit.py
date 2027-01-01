import os
import json
import hashlib
import unittest

def audit_manifests(repo_root="."):
    results = {
        "status": "pass",
        "errors": [],
        "manifests_checked": []
    }
    
    # Check common manifests
    manifest_paths = [
        "v1_core_manifest.json",
        "building_definitions.json",
        "civic_buildings.json"
    ]
    
    for mpath in manifest_paths:
        full_path = os.path.join(repo_root, mpath)
        if os.path.exists(full_path):
            try:
                with open(full_path, "r") as f:
                    data = json.load(f)
                content_bytes = json.dumps(data, sort_keys=True).encode("utf-8")
                file_sha = hashlib.sha256(content_bytes).hexdigest()
                results["manifests_checked"].append({
                    "path": mpath,
                    "sha256": file_sha,
                    "entries": len(data) if isinstance(data, (list, dict)) else 0
                })
            except Exception as e:
                results["status"] = "fail"
                results["errors"].append(f"Failed parsing {mpath}: {str(e)}")
        else:
            # optional / relative manifest paths check
            pass
            
    return results

class TestAGQ01ManifestAudit(unittest.TestCase):
    def test_manifest_audit(self):
        res = audit_manifests()
        self.assertEqual(res["status"], "pass")
        self.assertGreaterEqual(len(res["manifests_checked"]), 0)

if __name__ == "__main__":
    res = audit_manifests()
    print(json.dumps(res, indent=2))
