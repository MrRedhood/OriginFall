class_name OriginFallVegetationLodPolicy
extends RefCounted
## Only geometrically compatible authored tiers audited from the original
## GLB packs. Default/fail-closed is R1; placement and ecology never change.
const PATH:="res://data/vegetation_lod_policy.json"
const MOBILE_GEOMETRY:="res://game/data/v1_geometry_overlay.json"
var low_far:Dictionary={}
var high_near:Dictionary={}
# Explicit versioned static canopy siblings. Original rejected cards stay
# in the source pack; only the exact compact V1 stage admits these roles.
var mobile_far:Dictionary={}

func _init()->void:
	var data=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary or data.get("schema")!=1:return
	for pair in [["low_far_ids",low_far],["high_near_ids",high_near]]:
		var ids=data.get(pair[0],[])
		if not ids is Array or ids.size()>293:
			low_far.clear();high_near.clear();return
		for id in ids:
			if not id is String or not (id.begins_with("PLT-") or id.begins_with("CRP-")) or pair[1].has(id):
				low_far.clear();high_near.clear();return
			pair[1][id]=true
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":
		_load_mobile_canopy()

func _load_mobile_canopy()->void:
	if not FileAccess.file_exists(MOBILE_GEOMETRY):return
	var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(MOBILE_GEOMETRY))
	if not data is Dictionary or data.get("schema")!=1 or not data.get("packs") is Array:return
	var admitted:Dictionary={}
	for pack in data.packs:
		if not pack is Dictionary or not pack.get("models") is Array:continue
		for role in pack.models:
			if not role is Dictionary or role.get("mobile_canopy")!=true:continue
			var id:String=str(role.get("id",""));var node:String=str(role.get("node",""))
			var count:Variant=role.get("triangles")
			if not str(pack.get("repository_path","")).begins_with("assets/runtime/flora/") or id.length()!=10 or not id.begins_with("PLT-") or not id.trim_prefix("PLT-").is_valid_int() or low_far.has(id) or admitted.has(id) or node!=id+"_R2_mobile_v1" or role.get("budget")!=200 or not (count is int or count is float) or not is_finite(float(count)) or float(int(count))!=float(count) or int(count)<=6 or int(count)>200:
				return
			if admitted.size()>=293:return
			admitted[id]={"node":node,"triangles":int(count),"file":str(pack.repository_path).get_file()}
	mobile_far=admitted

func mesh_name(id:String,tier:String)->String:
	return str(mobile_far[id].node) if tier=="R2" and mobile_far.has(id) else id+"_"+tier

func validate_mobile_mesh(id:String,file:String,mesh:Mesh)->bool:
	if not mobile_far.has(id) or mobile_far[id].file!=file or mesh==null:return false
	var count:=0
	for surface in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(surface)!=Mesh.PRIMITIVE_TRIANGLES:return false
		var arrays:=mesh.surface_get_arrays(surface)
		var indices:Variant=arrays[Mesh.ARRAY_INDEX]
		var verts:Variant=arrays[Mesh.ARRAY_VERTEX]
		if verts==null or verts.is_empty():return false
		var n:int=indices.size() if indices!=null and not indices.is_empty() else verts.size()
		if n%3!=0 or arrays[Mesh.ARRAY_BONES]!=null or arrays[Mesh.ARRAY_WEIGHTS]!=null:return false
		count+=n/3
	return count==int(mobile_far[id].triangles)

static func ring_tier(profile:String,cell:Vector2i,focus:Vector2i,compact:bool=false)->String:
	var d:=cell-focus
	var ring:=maxi(absi(d.x),absi(d.y))
	# Preserve actual authored near trees for every device profile. The
	# central and neighboring chunks may both be directly under the camera.
	# Only the distant Performance ring may choose the audited geometric R2.
	# Balanced and Detail promote one central compact chunk to the validated authored R0.
	if profile=="low" and ring>=2:return "R2"
	if (profile=="high" or compact and profile=="balanced") and ring==0:return "R0"
	return "R1"

func allowed(id:String,tier:String)->bool:
	if tier=="R2":return low_far.has(id) or mobile_far.has(id)
	if tier=="R0":return high_near.has(id)
	return tier=="R1"

func has_variants(id:String)->bool:
	return low_far.has(id) or high_near.has(id) or mobile_far.has(id)

func select(id:String,profile:String,cell:Vector2i,focus:Vector2i,mature:bool,compact:bool=false)->String:
	var tier:=ring_tier(profile,cell,focus,compact)
	if compact and tier=="R2" and not low_far.has(id):return "R1"
	return tier if mature and allowed(id,tier) else "R1"
