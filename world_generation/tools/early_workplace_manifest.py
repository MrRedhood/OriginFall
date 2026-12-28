"""Exact original exterior pack membership for the small authored extension."""
import json

def load_early_workplaces(project):
    data = json.loads((project / "game/data/early_workplaces.json").read_text())
    ids = {"BLD-000121", "BLD-000130"}
    records = data.get("records", [])
    manifest = data.get("visual_manifest", {})
    if data.get("schema") != 1 or data.get("kind") != "early_workplace_extension" or len(records) != 2 or {r["id"] for r in records} != ids:
        raise ValueError("Early workplace definition membership mismatch")
    expected_file = "Forest_Gathering_013.glb"
    expected_path = "assets/runtime/buildings/" + expected_file
    roles = {"complete":"R1", "near":"R0", "far":"R2", "construction":"frame", "damaged":"damaged"}
    for record in records:
        if record.get("asset_path") != expected_path or record.get("pack_file") != expected_file or record.get("mesh_roles") != roles:
            raise ValueError("Early workplace exterior definition mismatch")
    packs = manifest.get("packs", [])
    if manifest.get("schema") != 1 or manifest.get("kind") != "early_workplace_visual_pack" or manifest.get("model_count") != 2 or manifest.get("required_mesh_count") != 10 or len(packs) != 1:
        raise ValueError("Early workplace visual manifest mismatch")
    pack = packs[0]
    names = {i+"_"+r for i in ids for r in roles.values()}
    if pack.get("file") != expected_file or pack.get("repository_path") != expected_path or pack.get("path") != "res://game/building_assets/"+expected_file or set(pack.get("model_ids", [])) != ids or len(pack.get("model_ids", [])) != 2 or set(pack.get("mesh_names", [])) != names or len(pack.get("mesh_names", [])) != 10:
        raise ValueError("Early workplace mesh membership mismatch")
    if pack.get("bytes") != 2350912 or pack.get("sha256") != "56b2f410394f79eeb1b815dfdbfeac31aa2cac7a062098d92d718a8850c95129" or pack.get("git_blob_sha1") != "aa228fb95204853a1894e303fb2126566ce5d9d2":
        raise ValueError("Early workplace exact repository pack mismatch")
    return data

def load_river_workplace(project):
    """Exact single authored bank-side exterior; do not alter old forest membership."""
    data = json.loads((project / "game/data/river_workplace.json").read_text())
    rid = "BLD-000162"
    name = "Geological_Gathering_017.glb"
    path = "assets/runtime/buildings/" + name
    roles = {"complete":"R1","near":"R0","far":"R2","construction":"frame","damaged":"damaged"}
    records = data.get("records", [])
    manifest = data.get("visual_manifest", {})
    if data.get("schema") != 1 or data.get("kind") != "river_workplace_extension" or len(records) != 1:
        raise ValueError("River workplace definition count mismatch")
    row = records[0]
    if row.get("id") != rid or row.get("asset_path") != path or row.get("pack_file") != name or row.get("mesh_roles") != roles or row.get("site_rule") != "river_pebble_margin" or row.get("era") != "Stone Age":
        raise ValueError("River workplace exact definition mismatch")
    packs = manifest.get("packs", [])
    if manifest.get("schema") != 1 or manifest.get("kind") != "river_workplace_visual_pack" or manifest.get("model_count") != 1 or manifest.get("required_mesh_count") != 5 or len(packs) != 1:
        raise ValueError("River workplace exact manifest mismatch")
    pack = packs[0]
    if pack.get("file") != name or pack.get("repository_path") != path or pack.get("path") != "res://game/building_assets/"+name or pack.get("model_ids") != [rid] or set(pack.get("mesh_names", [])) != {rid+"_"+r for r in roles.values()} or len(pack.get("mesh_names", [])) != 5:
        raise ValueError("River workplace exact visual membership mismatch")
    if pack.get("bytes") != 2158172 or pack.get("sha256") != "8d8f9e74e37b0932f59ebbcb4231236060f9bbaabae19411abba358c28966163" or pack.get("git_blob_sha1") != "302ec08383635e2b2e8e3d69bb9118f1ac9a553d":
        raise ValueError("River workplace exact repository pack mismatch")
    return data
