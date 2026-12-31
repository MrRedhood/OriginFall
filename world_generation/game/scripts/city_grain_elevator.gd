extends RefCounted
## Developer-only exact append. Original INF-000097 is a historical
## reference, with an invalid primitive-era bill; never rewrite its row.
const ID:="BLD-930006"
const VISUAL:="INF-000097"
const PACK:="Infrastructure_Civilian_Logistics_004.glb"
const PACK_BYTES:=849732
const PACK_SHA256:="8974ff4553845ebedcebf97fed9affaef6c2d8f2927a619f9ba235c048b486e2"
const GATE:="family_8_storage"
const SOURCE_MIN_Y:=0.025 # older exact source base; runtime position correction only
const CAPACITY:=96 # abstract whole-grain units, not measured volume
const LOT:=24
const GRAINS:=["bread_wheat","barley","maize","oats","millet","rice","rye","sorghum"]
# No authored R2. Explicitly use existing R1 at distance; no generated art.
const ROLES:={"complete":"R1","near":"R0","far":"R1","construction":"R1","damaged":"damaged"}
const TRIANGLES:={"R0":564,"R1":240,"damaged":228}
const NOTES:="Finite custody for already-owned whole bread wheat, barley, maize, oats, millet, rice, rye and sorghum only. Manual whole-lot deposit/retrieval within 160 m; normal storage filters. No automatic harvesting, grain processing, power, drying, spoilage effect, wagon/rail freight, local hauling or merchant access."
static func enabled()->bool:return ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="legacy"
static func has(id:String)->bool:return id==ID
static func allows(id:String)->bool:return id in GRAINS
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	return {"id":ID,"name":"Modern Grain Elevator · Whole Grain Custody","era":"Modern","role":"storage","gallery_group":"Stores","capacity":CAPACITY,"width_m":3.1,"depth_m":2.43,"site_width_m":4.0,"site_depth_m":3.0,"max_slope_deg":5,"site_rule":"drained","wear_per_day":5,"techs":[],"stages":[{"name":"Concrete and reinforced base","materials":{"concrete_mix":4,"steel_rebar":2},"labor_hours":12},{"name":"Steel storage shell","materials":{"structural_steel_beam":4},"labor_hours":24},{"name":"Closed head house","materials":{"fired_brick":6},"labor_hours":12}],"maintenance":{"steel_rebar":1},"workstation_tags":[],"notes":NOTES,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"has_foundation":false,"source":"docs/assets/infrastructure_status.md","commissioned_visual":VISUAL}
static func matches(d:Dictionary)->bool:return enabled() and d.get("id")==ID and d==definition(ID)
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
	return {"name":d.name,"category":"Storage","description":"Original modern INF-000097 exterior, 3.1 × 2.43 m ground envelope, 4 × 3 tile placement reservation. Existing R0/R1/damaged geometry; R1 reused at distance, no authored R2.","use":NOTES,"find":"Stores; Modern era, drained ground and normal placement clearance; select within 160 m.","acquire":"Research Modern Storage; pay concrete mix, steel reinforcement and beams, fired bricks and 48 crew-hours. No OriginCoin construction cost.","status":"Actual 96-unit, 24-unit-lot finite local whole-grain custody. Original developer-only visual, no freight or production.","era":d.era,"source":d.source,"visual_asset_id":VISUAL}
