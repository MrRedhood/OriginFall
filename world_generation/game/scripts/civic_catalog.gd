extends RefCounted
## Append only. A save from before civic construction retains its exact
## 115-entry fingerprint, including both route definitions.
const IDS=["PBL-000039","PBL-000040","PBL-000045"]
const PACK="Priority_Civic_003.glb"
const ROLES={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R1"}
static func data()->Dictionary:
	var doc=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/civic_buildings.json"))
	if not doc is Dictionary or doc.get("schema")!=1 or not doc.get("records") is Array or doc.records.size()!=IDS.size():return {}
	var pack:Variant=doc.get("pack")
	if not pack is Dictionary or pack.get("file")!=PACK or pack.get("model_ids")!=IDS or pack.get("repository_path")!="assets/runtime/buildings/priority/"+PACK:return {}
	var names:Array=[]
	for i in IDS.size():
		var d:Variant=doc.records[i]
		if not d is Dictionary or d.get("id")!=IDS[i] or d.get("pack_file")!=PACK or d.get("asset_path")!=pack.repository_path or d.get("mesh_roles")!=ROLES or d.get("state_mesh_proxy")!=true:return {}
		for role in ["R0","R1","R2"]:names.append(IDS[i]+"_"+role)
	return doc if pack.get("mesh_names")==names else {}

static func expand(base:Dictionary)->Dictionary:
	var doc:=data()
	if doc.is_empty() or not base.get("records") is Array or base.records.is_empty():return {}
	var next:=base.duplicate(true)
	next.compatible_prefix_counts.append(base.records.size())
	next.records.append_array(doc.records)
	return next
