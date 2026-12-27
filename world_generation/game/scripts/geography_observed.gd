extends RefCounted
## Read-only bridge from the existing exact named atlas to visible world-feature
## inspection. A procedural deposit estimate is not surveyed or extractable stock.
static func inspect(catalog,instance_id:String,asset_id:String,seed:int)->Dictionary:
	if catalog==null or not catalog.is_bound() or catalog.seed()!=seed:return {}
	if not (instance_id.begins_with("DEP-") or instance_id.begins_with("CAV-") or instance_id.begins_with("RCK-")):return {}
	var d:Dictionary=catalog.detail(instance_id)
	if d.is_empty() or d.get("source_id")!=instance_id or d.get("seed")!=seed or not d.get("developer_only",false):return {}
	var k:Dictionary=d.known
	if k.get("asset_id")!=asset_id:return {}
	var out:Dictionary={"Named geographic feature":str(d.name),"Registered feature ID":instance_id,"Geographic region":str(d.environment_province_name),"Observation scope":"Developer atlas reference for this actual visible feature; not discovered private knowledge or inventory."}
	match str(d.group):
		"deposit":
			out["Deposit type"]=str(k.deposit_type)
			out["Geology"]=str(k.geology)
			out["Generated atlas estimate"]="Grade %.2f%%; depth %.0f m (game-world estimate, not surveyed ore)."%[float(k.grade_fraction)*100,float(k.depth_m)]
			out["Availability"]="No verified recoverable stock, extraction rights, tools or mining operation established here."
		"cave":
			out["Generated entrance width"]="%.1f m"%float(k.entrance_width_m)
			out["Availability"]="Exterior entrance only; interiors and extractable stocks are not simulated."
		"rock":
			out["Generated relief"]="Height %.0f m; radius %.0f m"%[float(k.height_m),float(k.radius_m)]
			out["Availability"]="Geographic terrain relief, not a loose gatherable stock."
		_:return {}
	return out
