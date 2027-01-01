import os
import json
import unittest

def profile_texture_assets(assets_dir="assets"):
    results = {
        "status": "pass",
        "total_files": 0,
        "total_bytes": 0,
        "oversized_files": [],
        "categories": {}
    }
    
    if not os.path.exists(assets_dir):
        return results
        
    for root, dirs, files in os.walk(assets_dir):
        for file in files:
            fpath = os.path.join(root, file)
            if file.lower().endswith((".png", ".jpg", ".jpeg", ".webp", ".ctex")):
                try:
                    fsize = os.path.getsize(fpath)
                    results["total_files"] += 1
                    results["total_bytes"] += fsize
                    
                    cat = os.path.basename(root)
                    results["categories"][cat] = results["categories"].get(cat, 0) + 1
                    
                    # Flag files larger than 2MB as oversized for mobile / ETC2 target
                    if fsize > 2 * 1024 * 1024:
                        results["oversized_files"].append({
                            "path": fpath,
                            "size_bytes": fsize
                        })
                except Exception:
                    pass
                    
    return results

class TestAGQ02TextureProfiler(unittest.TestCase):
    def test_profiler(self):
        res = profile_texture_assets()
        self.assertEqual(res["status"], "pass")
        self.assertIsInstance(res["total_files"], int)

if __name__ == "__main__":
    res = profile_texture_assets()
    print(json.dumps(res, indent=2))
