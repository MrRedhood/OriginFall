class_name OriginFallVegetationLodPolicy
extends RefCounted
## Only geometrically compatible authored tiers audited from the original
## GLB packs. Default/fail-closed is R1; placement and ecology never change.
const PATH:="res://data/vegetation_lod_policy.json"
var low_far:Dictionary={}
var high_near:Dictionary={}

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

static func ring_tier(profile:String,cell:Vector2i,focus:Vector2i)->String:
	var d:=cell-focus
	var ring:=maxi(absi(d.x),absi(d.y))
	if profile=="low" and ring>=2:return "R2"
	if profile=="high" and ring==0:return "R0"
	return "R1"

func allowed(id:String,tier:String)->bool:
	if tier=="R2":return low_far.has(id)
	if tier=="R0":return high_near.has(id)
	return tier=="R1"

func has_variants(id:String)->bool:
	return low_far.has(id) or high_near.has(id)

func select(id:String,profile:String,cell:Vector2i,focus:Vector2i,mature:bool)->String:
	var tier:=ring_tier(profile,cell,focus)
	return tier if mature and allowed(id,tier) else "R1"
