"""Read-only coverage audit of current approved procedural plant inputs.

Does not change seeds, geometry, pools, ecology, resources or saves.
Emits machine-readable evidence to stdout for future versioned habitat work.
"""
from collections import Counter
from hashlib import sha256
import json
from pathlib import Path
import re

root = Path(__file__).resolve().parents[1]
paths = {
    "assets": "data/natural_asset_bindings.json",
    "environment": "data/environment_profiles.json",
    "habitats": "habitats.gd",
    "plants": "data/plant_ecology_profiles.json",
    "gather": "data/gather_bindings.json",
    "production": "data/production_catalog.json",
    "world": "planet_world.gd",
}
raw = {key: (root / path).read_bytes() for key, path in paths.items()}
assets = json.loads(raw["assets"])
environment = json.loads(raw["environment"])
plants = json.loads(raw["plants"])
gather = json.loads(raw["gather"])["profiles"]
resources = json.loads(raw["production"])["resources"]
wild = {int(row["id"][4:]): row for row in assets if row["id"].startswith("PLT-")}
cultivated = [row["id"] for row in assets if row["id"].startswith("CRP-")]
assert len(wild) + len(cultivated) <= len(assets)
assert all(row["id"] in plants for row in wild.values())
rules_text = raw["habitats"].decode().split("const FLORA_RULES=", 1)[1].split("func flora_eligible", 1)[0]
rules = {int(n) for ids in re.findall(r"\[\[([\d,]+)\]", rules_text) for n in ids.split(",")}
pool = {i for row in environment for i in row["flora"]}
supplemental_text = raw["habitats"].decode().split("const SUPPLEMENTAL_FLORA_RULES=", 1)[1].split("const SUPPLEMENTAL_DENSITY", 1)[0]
supplemental = {int(n) for n in re.findall(r"\[(\d+),\[", supplemental_text)}
assert supplemental <= wild.keys() and not supplemental & pool
woodland_text=raw["habitats"].decode().split("const SUPPLEMENTAL_FLORA_RULES_REV2=",1)[1].split("static func supplemental_contract",1)[0]
woodland={int(n) for n in re.findall(r"\[(\d+),\[",woodland_text)}
assert woodland<=wild.keys() and not woodland&(pool|supplemental)

assert pool <= wild.keys() and rules <= wild.keys()
world = raw["world"].decode()
marine_text = world.split("func aquatic_vegetation_candidate", 1)[1]
marine_match = re.search(r"if id in \[([\d,]+)\]:marine\.append", marine_text)
assert marine_match, "Audit needs review of marine candidate mechanism"
marine = {int(n) for n in marine_match.group(1).split(",")}
assert marine <= pool
assert not (set(cultivated) & {row["id"] for row in wild.values()})
rows = []
for number, row in sorted(wild.items()):
    asset_id = row["id"]
    lanes = gather.get(asset_id, {}).get("lanes", {})
    assert all(x in resources for x in lanes.values())
    coverage = (
        "terrestrial_pool_and_rule" if number in pool & rules
        else "marine_candidate_only" if number in marine
        else "missing_pool" if number not in pool
        else "pool_without_rule"
    )
    rows.append({
        "asset_id": asset_id,
        "name": row["name"],
        "coverage": coverage,
        "supplemental_revision_1": number in supplemental,
        "supplemental_revision_2_only": number in woodland,
        "provinces": [
            {"id": prov["id"], "name": prov["name"]}
            for prov in environment if number in prov["flora"]
        ],
        "mapped_lanes": lanes,
        "mapped_stone_age_lane": any(resources[x]["era"] == "Stone Age" for x in lanes.values()),
    })
counts = Counter(r["coverage"] for r in rows)
early = [r for r in rows if r["mapped_stone_age_lane"]]
assert len(rows) == sum(counts.values())
print(json.dumps({
    "audit_scope": "Static approved candidate eligibility; not measured actual occurrence or player stock availability. Loose plant partial-harvest mappings are separate.",
    "input_sha256": {paths[key]: sha256(value).hexdigest() for key, value in raw.items()},
    "natural_asset_bindings": len(assets),
    "plt_visual_entries": len(wild),
    "crp_cultivated_bindings": len(cultivated),
    "other_nonplant_asset_bindings": len(assets) - len(wild) - len(cultivated),
    "environment_pool_ids": len(pool),
    "terrestrial_rule_ids": len(rules),
    "coverage_counts": dict(counts),
    "supplemental_revision_1_additions": len(supplemental),
    "revision_1_possible_terrestrial_ids": len((pool & rules) | supplemental),
    "revision_2_additions":len(woodland),
    "revision_2_possible_terrestrial_ids":len((pool&rules)|supplemental|woodland),
    "plt_without_any_terrestrial_or_marine_or_supplemental_candidate": len(wild.keys() - pool - supplemental - woodland),
    "terrestrial_candidates_with_mapped_lanes": sum(bool(r["mapped_lanes"]) and r["coverage"] == "terrestrial_pool_and_rule" for r in rows),
    "stone_age_mapped_plt": len(early),
    "stone_age_mapped_with_terrestrial_candidate": sum(r["coverage"] == "terrestrial_pool_and_rule" for r in early),
    "stone_age_mapped_without_terrestrial_candidate": sum(r["coverage"] != "terrestrial_pool_and_rule" for r in early),
    "cultivated_ids": cultivated,
    "entries": rows,
}, indent=2, ensure_ascii=False))
