extends RefCounted
## Exact original village cobbler workshop for one existing manual wooden
## clog inventory recipe. Original reference shell stays unchanged.
const ID:="BLD-930013"
const VISUAL:="PBL-000080"
const PACK:="Priority_Retail_004.glb"
const PACK_BYTES:=1256544
const PACK_SHA256:="066e5f4bb0cb07fe929199a9de5a983a2f2a2664aac38babc66a8807bde996ca"
const GATE:="family_7_industry"
const TECH:="wood.beams"
const STATION:="BLD-000158"
const RECIPE:="prepare_civilian_stock_wooden_clogs"
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R1"}
const TRIANGLES:={"R0":304,"R1":196,"R2":136}
const NOTES:="Manual wooden clog inventory production only. One original Industrial recipe consumes 4 oak logs for one owned clog-stock unit; finite craftsmen and elapsed work. No shoe repair, sales, automatically equipped footwear, comfort, speed or injury-protection effects."
static func enabled()->bool:return ProjectSettings.get_setting("application/config/v1_content_tier","legacy") =="legacy"
static func has(id:String)->bool:return id==ID
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	return {"id":ID,"name":"Industrial Village Cobbler Workshop · Wooden clogs","era":"Industrial","role":"processing","gallery_group":"Craft","capacity":0,"width_m":5.0,"depth_m":3.729,"site_width_m":5.0,"site_depth_m":4.0,"max_slope_deg":8,"site_rule":"dry","wear_per_day":9,"techs":[TECH],"stages":[{"name":"Stone footing","materials":{"cobble":8,"river_gravel":4},"labor_hours":14},{"name":"Timber porch workshop","materials":{"oak_log":10,"oak_plank":8},"labor_hours":28},{"name":"Fit craft bench and thatch","materials":{"oak_branch":4,"common_reed_thatch":6},"labor_hours":18}],"maintenance":{"oak_plank":1,"common_reed_thatch":1},"workstation_tags":[],"notes":NOTES,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"has_foundation":false,"source":"assets/qa/priority_retail_004_manifest.json","commissioned_visual":VISUAL,"recipe_station":STATION,"recipe_ids":[RECIPE]}
static func matches(d:Dictionary)->bool:return enabled() and d.get("id")==ID and d==definition(ID)
static func _exact_amounts(raw:Variant,expected:Dictionary)->bool:
	if not raw is Dictionary or raw.size()!=expected.size():return false
	for id in expected:
		var value:Variant=raw.get(id)
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(value)) or float(value)!=float(expected[id]):return false
	return true
static func accepts(r:Dictionary)->bool:
	return enabled() and r.get("id")==RECIPE and r.get("workstation")==STATION and r.get("era")=="Industrial" and r.get("tech")==TECH and _exact_amounts(r.get("inputs"),{"oak_log":4}) and _exact_amounts(r.get("outputs"),{"civilian_stock_wooden_clogs":1}) and r.get("loss_units")==3 and r.get("min_hours")==6 and r.get("labor_hours")==5 and r.get("max_workers")==2
static func expand(base:Dictionary)->Dictionary:
	if not enabled():return base
	if not base.get("records") is Array:return {}
	for d in base.records:
		if d.id==ID:return {}
	var out:=base.duplicate(false)
	out.records=base.records.duplicate()
	out.compatible_prefix_counts=base.get("compatible_prefix_counts",[]).duplicate()
	out.compatible_prefix_counts.append(out.records.size())
	out.records.append(definition(ID))
	return out
static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	return {"name":d.name,"category":"Industry","description":"Original PBL-000080 timber porch cobbler workshop, measured 5 × 3.729 m ground envelope, 5 × 4 tiles reserved. Actual original three mesh tiers.","use":NOTES,"find":"Craft category; Industrial era, dry suitable ground and actual paid clearance.","acquire":"Research Industrial Industry; pay the three material stages totaling 60 crew-hours, then assign actual craftsmen and fund the one existing manual recipe.","status":"Actual manual wooden clog inventory production only, developer tier; no repair, sales, equipment or mobility benefit.","era":d.era,"source":d.source,"visual_asset_id":VISUAL}
