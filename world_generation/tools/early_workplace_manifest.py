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
