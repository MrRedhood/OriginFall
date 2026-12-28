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
    "gather_rev6": "data/gather_bindings_rev6.json",
    "gather_rev7": "data/gather_bindings_rev7.json",
    "gather_rev8": "data/gather_bindings_rev8.json",
    "production": "data/production_catalog.json",
    "world": "planet_world.gd",
}
raw = {key: (root / path).read_bytes() for key, path in paths.items()}
assets = json.loads(raw["assets"])
environment = json.loads(raw["environment"])
plants = json.loads(raw["plants"])
gather = json.loads(raw["gather"])["profiles"]
overlay = json.loads(raw["gather_rev6"])
assert overlay["schema"] == 1 and overlay["minimum_flora_revision"] == 6
assert overlay["base_sha256"] == sha256(raw["gather"]).hexdigest()
assert not set(gather).intersection(overlay["profiles"])
gather = {**gather, **overlay["profiles"]}
aquatic_overlay = json.loads(raw["gather_rev7"])
assert aquatic_overlay["schema"] == 1 and aquatic_overlay["minimum_flora_revision"] == 7
assert aquatic_overlay["parent_binding_digest"] == "0833e639f8433f16aa9745c050a1ad72c39acbe5636159b3fa5ad89222066561"
assert not set(gather).intersection(aquatic_overlay["profiles"])
gather = {**gather, **aquatic_overlay["profiles"]}
seed_overlay=json.loads(raw["gather_rev8"])
assert seed_overlay["schema"]==1 and seed_overlay["minimum_flora_revision"]==8
assert seed_overlay["parent_binding_digest"]=="84bbdbb732b83e4c0406e4c3948a10e8060cbedfb1efeb8ab2c3e8fde06e9550"
for asset, addition in seed_overlay["lane_additions"].items():
    assert asset in gather and not set(gather[asset]["lanes"]).intersection(addition["lanes"])
    gather[asset]={"lanes":{**gather[asset]["lanes"],**addition["lanes"]},"evidence":{**gather[asset]["evidence"],**addition["evidence"]}}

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
def exact_rule_ids(name):
    match = re.search(r"const " + re.escape(name) + r"=\[\n(.*?)\n\]", raw["habitats"].decode(), re.S)
    assert match, f"Missing immutable rule table {name}"
    return {int(n) for n in re.findall(r"\[(\d+),\[", match.group(1))}
woodland = exact_rule_ids("SUPPLEMENTAL_FLORA_RULES_REV2")
regional = exact_rule_ids("REGIONAL_TREE_RULES_REV3")
wild_stock = exact_rule_ids("WILD_STOCK_RULES_REV4")
forest_stock = exact_rule_ids("FOREST_STOCK_RULES_REV5")
raw_stock = exact_rule_ids("RAW_STOCK_RULES_REV6")
revision_sets = [supplemental, woodland, regional, wild_stock, forest_stock, raw_stock]
seen = set(pool)
for version, new in enumerate(revision_sets, start=1):
    assert new <= wild.keys() and not new & seen, f"revision {version} overlap or unknown asset"
    seen |= new
assert {f"PLT-{i:06}" for i in raw_stock} == set(overlay["profiles"])
floating = {int(n) for n in re.findall(r"\[(\d+),", raw["habitats"].decode().split("const FLOATING_STOCK_RULES_REV7=[", 1)[1].split("const FLOATING_STOCK_DENSITY", 1)[0])}
assert floating <= wild.keys() and not floating & seen
assert {f"PLT-{i:06}" for i in floating} == set(aquatic_overlay["profiles"])
all_candidates = (pool & rules).union(*revision_sets)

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
        else "freshwater_floating_candidate" if number in floating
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
        "supplemental_revision_3_only": number in regional,
        "supplemental_revision_4_only": number in wild_stock,
        "supplemental_revision_5_only": number in forest_stock,
        "supplemental_revision_6_only": number in raw_stock,
        "freshwater_floating_revision_7": number in floating,
        "earliest_terrestrial_revision": 0 if number in (pool & rules) else next((v for v, ids in enumerate(revision_sets, 1) if number in ids), None),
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
    "revision_3_additions": len(regional),
    "revision_4_additions": len(wild_stock),
    "revision_5_additions": len(forest_stock),
    "revision_6_additions": len(raw_stock),
    "current_possible_terrestrial_ids": len(all_candidates),
    "current_possible_freshwater_floating_ids": len(floating),
    "revision8_added_exact_seed_lanes": len(seed_overlay["lane_additions"]),
    "current_freshwater_floating_mapped_count": sum(bool(r["mapped_lanes"]) and r["freshwater_floating_revision_7"] for r in rows),
    "current_terrestrial_candidates_with_mapped_lanes": sum(bool(r["mapped_lanes"]) and r["earliest_terrestrial_revision"] is not None for r in rows),
    "current_stone_age_mapped_with_terrestrial_candidate": sum(r["earliest_terrestrial_revision"] is not None for r in early),
    "plt_without_any_terrestrial_or_marine_or_supplemental_candidate": len(wild.keys() - pool - floating - set().union(*revision_sets)),
    "terrestrial_candidates_with_mapped_lanes": sum(bool(r["mapped_lanes"]) and r["coverage"] == "terrestrial_pool_and_rule" for r in rows),
    "stone_age_mapped_plt": len(early),
    "stone_age_mapped_with_terrestrial_candidate": sum(r["coverage"] == "terrestrial_pool_and_rule" for r in early),
    "stone_age_mapped_without_terrestrial_candidate": sum(r["coverage"] != "terrestrial_pool_and_rule" for r in early),
    "cultivated_ids": cultivated,
    "entries": rows,
}, indent=2, ensure_ascii=False))
