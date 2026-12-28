extends RefCounted
## Add one original Stone Age river-side exterior after all published
## runtime definitions. Existing 114-record prefix never changes.
const PATH="res://game/data/river_workplace.json"
const ID="BLD-000162"
const PACK="Geological_Gathering_017.glb"
const PACK_SHA="8d8f9e74e37b0932f59ebbcb4231236060f9bbaabae19411abba358c28966163"
const ROLES={"complete":"R1","near":"R0","far":"R2","construction":"frame","damaged":"damaged"}
static func data()->Dictionary:
	var doc=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not doc is Dictionary or doc.get("schema")!=1 or doc.get("kind")!="river_workplace_extension" or not doc.get("records") is Array or doc.records.size()!=1 or not doc.get("visual_manifest") is Dictionary:return {}
	var r:Variant=doc.records[0]
	if not r is Dictionary or r.get("id")!=ID or r.get("pack_file")!=PACK or r.get("asset_path")!="assets/runtime/buildings/"+PACK or r.get("mesh_roles")!=ROLES or r.get("site_rule")!="river_pebble_margin" or r.get("era")!="Stone Age":return {}
	var visual:Dictionary=doc.visual_manifest
	if visual.get("schema")!=1 or visual.get("kind")!="river_workplace_visual_pack" or visual.get("model_count")!=1 or visual.get("required_mesh_count")!=5 or not visual.get("packs") is Array or visual.packs.size()!=1:return {}
	var pack:Variant=visual.packs[0]
	if not pack is Dictionary or pack.get("file")!=PACK or pack.get("repository_path")!="assets/runtime/buildings/"+PACK or pack.get("path")!="res://game/building_assets/"+PACK or pack.get("bytes")!=2158172 or pack.get("sha256")!=PACK_SHA or pack.get("git_blob_sha1")!="302ec08383635e2b2e8e3d69bb9118f1ac9a553d" or pack.get("model_ids")!=[ID] or not pack.get("mesh_names") is Array or pack.mesh_names.size()!=ROLES.size():return {}
	var names:Dictionary={}
	for role in ROLES.values():names[ID+"_"+role]=true
	for name in pack.mesh_names:
		if not name is String or not names.has(name):return {}
		names.erase(name)
	return doc if names.is_empty() else {}
static func expand(base:Dictionary)->Dictionary:
	var doc:=data()
	if doc.is_empty() or not base.get("records") is Array or base.records.is_empty():return {}
	for r in base.records:
		if not r is Dictionary or r.get("id")==ID:return {}
	var out:=base.duplicate(true)
	var prefixes:Array=out.get("compatible_prefix_counts",[])
	prefixes.append(base.records.size())
	out.compatible_prefix_counts=prefixes
	out.records.append_array(doc.records)
	return out
