"""Check visual identities, advertised counts and construction evidence before export."""
import json
import re
import subprocess
from collections import Counter
from pathlib import Path


def require(value, message):
    if not value:
        raise ValueError(message)


def check(root, verify_tree=True):
    data = root / "world_generation/game/data"
    profiles = data / "asset_profiles"
    register = (root / "completed assets.md").read_text(encoding="utf-8")
    status = (root / "docs/assets/asset_status.md").read_text(encoding="utf-8")
    rows = [line for line in register.splitlines() if line.startswith("| ✅ |")]
    ids = [line.split("|")[2].strip() for line in rows]
    primary = set(ids)
    require(len(ids) == len(primary) > 0, "Duplicate or missing primary visual IDs")
    for line, key in zip(rows, ids):
        require(re.search(r"\[[^\]]+\]\([^)]+\)", line), f"Missing source citation for {key}")
    counts = Counter(key.split("-")[0] for key in ids)
    advertised = sum(map(int, re.findall(r"^\| [^|]+ \| (\d+) \|", register, re.M)))
    require(advertised == len(ids) and f"| **TOTAL** | **{len(ids)}** |" in register,
            "Completed assets category sum or advertised total drifted")

    def read(path):
        return json.loads(path.read_text(encoding="utf-8"))

    index = read(profiles / "index.json")
    search = read(profiles / "search_index.json")["rows"]
    known = set()
    for shard, count in index["counts"].items():
        entries = read(profiles / (shard + ".json"))["records"]
        require(len(entries) == count and known.isdisjoint(entries), f"Profile shard drift: {shard}")
        known.update(entries)
    require(len(search) == len(known) and {r[0] for r in search} == known, "Search index drift")
    juvenile = {key for key in known if key.startswith("JUV-")}
    delta = (known - juvenile) ^ primary
    require(not delta, f"Register/profile mismatch: {sorted(delta)[:10]}")
    require(index["primary_count"] == len(ids) and index["age_variant_count"] == len(juvenile),
            "Unverified profile count")
    headline = (f"{len(ids):,} primary visuals including {counts['BLD']:,} BLD and "
                f"{counts['PBL']} PBL, plus {len(juvenile)} separately tracked juvenile variants")
    require(headline in status.splitlines()[2], "Asset status is inconsistent with the register")

    plans = read(data / "building_definitions.json")["records"]
    packs = {p["repository_path"]: p for p in read(data / "building_asset_manifest.json")["packs"]}
    require(len({d["id"] for d in plans}) == len(plans) > 0, "Duplicate or empty construction list")
    tree = {}
    if verify_tree:
        lines = subprocess.check_output(["git", "ls-tree", "-r", "HEAD", "--", "assets/runtime/buildings"],
                                        cwd=root, text=True).splitlines()
        tree = {line.split("\t")[1]: line.split("\t")[0].split()[2] for line in lines}
    for plan in plans:
        key = plan["id"]
        path = plan["asset_path"]
        pack = packs.get(path, {})
        require(key in primary and key in pack.get("model_ids", []) and pack["file"] == plan["pack_file"],
                f"Missing registered construction model {key}")
        if verify_tree:
            require(tree.get(path) == pack["git_blob_sha1"], f"Unverified GLB blob for {key}")
        require(plan["stages"] and all(s["labor_hours"] > 0 for s in plan["stages"]) and
                any(s["materials"] for s in plan["stages"]), f"Missing construction cost for {key}")
    print(f"BUILD_EVIDENCE primary={len(ids)} juvenile={len(juvenile)} base_plans={len(plans)} git_tree={verify_tree}")


if __name__ == "__main__":
    check(Path(__file__).resolve().parents[2])
