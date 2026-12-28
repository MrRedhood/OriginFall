extends RefCounted
## Append after previously expanded campus + footpath + road catalogs. This
## preserves every historical runtime definition and exact old fingerprint.
const PATH="res://game/data/early_workplaces.json"
const IDS=["BLD-000121","BLD-000130"]
const PACK="Forest_Gathering_013.glb"
const PACK_SHA="56b2f410394f79eeb1b815dfdbfeac31aa2cac7a062098d92d718a8850c95129"
const ROLES={"complete":"R1","near":"R0","far":"R2","construction":"frame","damaged":"damaged"}
static func data()->Dictionary:
	var doc=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not doc is Dictionary or doc.get("schema")!=1 or doc.get("kind")!="early_workplace_extension" or not doc.get("records") is Array or doc.records.size()!=IDS.size() or not doc.get("visual_manifest") is Dictionary:return {}
	var seen:Dictionary={}
	for r in doc.records:
		if not r is Dictionary or r.get("id") not in IDS or seen.has(r.id) or r.get("pack_file")!=PACK or r.get("asset_path")!="assets/runtime/buildings/"+PACK or r.get("mesh_roles")!=ROLES:return {}
		seen[r.id]=true
	var visual:Dictionary=doc.visual_manifest
	if visual.get("schema")!=1 or visual.get("kind")!="early_workplace_visual_pack" or visual.get("model_count")!=2 or visual.get("required_mesh_count")!=10 or not visual.get("packs") is Array or visual.packs.size()!=1:return {}
	var pack:Variant=visual.packs[0]
	if not pack is Dictionary or pack.get("file")!=PACK or pack.get("repository_path")!="assets/runtime/buildings/"+PACK or pack.get("path")!="res://game/building_assets/"+PACK or pack.get("bytes")!=2350912 or pack.get("sha256")!=PACK_SHA or not pack.get("model_ids") is Array or pack.model_ids.size()!=2 or not pack.get("mesh_names") is Array or pack.mesh_names.size()!=10:return {}
	var names:Dictionary={}
	for id in IDS:
		if id not in pack.model_ids:return {}
		for role in ROLES.values():names[id+"_"+role]=true
	for name in pack.mesh_names:
		if not name is String or not names.has(name):return {}
		names.erase(name)
	if not names.is_empty():return {}
	return doc
static func expand(base:Dictionary)->Dictionary:
	var doc:=data()
	if doc.is_empty() or not base.get("records") is Array or base.records.is_empty():return {}
	for r in base.records:
		if not r is Dictionary or r.get("id") in IDS:return {}
	var out:=base.duplicate(true)
	var prefixes:Array=out.get("compatible_prefix_counts",[])
	prefixes.append(base.records.size())
	out.compatible_prefix_counts=prefixes
	out.records.append_array(doc.records)
	return out
