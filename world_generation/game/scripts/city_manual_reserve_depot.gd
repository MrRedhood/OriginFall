extends RefCounted
## Existing PBL-000159 exterior, distinct paid manual custody alias.
## No distribution, refrigeration, treatment or emergency automation.
const ID:="BLD-930007"
const VISUAL:="PBL-000159"
const PACK:="Priority_Resilience_008.glb"
const PACK_BYTES:=473808
const PACK_SHA256:="c3ee9e6fdc0e413c0364a3ad2864d8703d0e11890abaf0e931e6dcc9f97a74ad"
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R2"}
const TRIANGLES:={"R0":272,"R1":224,"R2":152}
const GATE:="family_7_storage"
const CAPACITY:=250
const LOT:=25
const RESOURCES:=["camp_fruit_nut_ration","camp_dried_wild_forage","hazelnut","river_freshwater","lake_freshwater","rainwater"]
const WIDTH:=10.6
const DEPTH:=10.072
const SITE_WIDTH:=11.0
const SITE_DEPTH:=11.0
static func enabled()->bool:return ProjectSettings.get_setting("application/config/v1_content_tier","legacy") in ["legacy","v1"]
static func has(id:String)->bool:return id==ID
static func definition(id:String)->Dictionary:
	if id!=ID:return {}
	# New paid site; original Industrial bill/labor scaled by 121/208, ceiling per line.
	return {"id":ID,"name":"Manual provisions reserve depot","era":"Industrial","role":"storage","gallery_group":"Stores","capacity":CAPACITY,"width_m":WIDTH,"depth_m":DEPTH,"site_width_m":SITE_WIDTH,"site_depth_m":SITE_DEPTH,"max_slope_deg":8,"site_rule":"drained","wear_per_day":5,"techs":[],"stages":[{"name":"Footings","materials":{"limestone":35},"labor_hours":27},{"name":"Structure","materials":{"structural_steel_beam":18},"labor_hours":105},{"name":"Finish","materials":{"fired_brick":27,"glass_pane":9},"labor_hours":35}],"maintenance":{"structural_steel_beam":1},"workstation_tags":[],"notes":"Manually reserve and retrieve exact owned ration and raw freshwater lots, 250 units total / 25 per lot. No automatic distribution, emergency dispatch, cooling, treatment or guaranteed stock. Fixed 11 × 11 tile footprint.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"has_foundation":false,"source":"assets/qa/priority_resilience_008_geometry.json","commissioned_visual":VISUAL}
static func matches(d:Dictionary)->bool:return enabled() and d.get("id")==ID and d==definition(ID)
static func eligible(stock,id:String)->bool:return enabled() and id in RESOURCES and not stock.resource(id).is_empty()
static func expand(base:Dictionary)->Dictionary:
	if not enabled():return base
	if not base.get("records") is Array:return {}
	for d in base.records:
		if d.id==ID:return {}
	var out:=base.duplicate(false)
	out.records=base.records.duplicate()
	out.compatible_prefix_counts=base.get("compatible_prefix_counts",[]).duplicate()
	out.compatible_prefix_counts.append(base.records.size())
	out.records.append(definition(ID))
	return out
static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	return {"name":d.name,"category":"Stores","description":"Existing authored PBL-000159 exterior; fixed 11 × 11 tile reservation. Separate paid manual custody plan in both active content tiers.","use":d.notes,"find":"Complete or repair the drained site and move within 160 m to access lots.","acquire":"Unlock existing Industrial Storage research; pay three material stages totaling 167 crew-hours. No OriginCoin construction fee.","status":"Operational manual exact-owned-lot storage. No auto-distribution, emergency response, clean-water creation or refrigeration.","era":d.era,"source":d.source,"visual_asset_id":VISUAL}
