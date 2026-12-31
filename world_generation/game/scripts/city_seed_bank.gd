extends RefCounted
## Existing PBL-000035 seed conservation exterior, distinct Modern paid
## manual vegetable seed custody. No seed generation, preservation effect,
## automatic planting, cooling or new agronomy authority.
const ID:="BLD-930010"
const VISUAL:="PBL-000035"
const PACK:="Priority_Industrial_002.glb"
const PACK_BYTES:=1457080
const PACK_SHA256:="73f8f59cd71ecf363b27fc88a1f6cb44f427d92e7e8b7010ae1c9ca45803725e"
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R1"}
const TRIANGLES:={"R0":140,"R1":80,"R2":56}
const GATE:="family_8_storage"
const CAPACITY:=600
const LOT:=50
## Exact existing vegetable cultivation inputs, each witnessed by the
## current seed-search owner and used by the existing general crop fields.
const SEEDS:=["beetroot_seed","cabbage_seed","carrot_seed","cucumber_seed","eggplant_seed","kale_seed","leek_seed","lettuce_seed","okra_seed","onion_seed","parsnip_seed","pumpkin_seed","radish_seed","spinach_seed","squash_seed","tomato_seed","turnip_seed"]
const NOTES:="Manual custody of already-owned vegetable cultivation seed lots only. Capacity 600 abstract units; whole lot up to 50 units. Normal storage filters and local retrieval. Does not create seeds, protect against spoilage, restore lost varieties, change seed discovery or sow/harvest fields automatically."
static func enabled()->bool:return ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="legacy"
static func has(id:String)->bool:return id==ID
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	# Original authored footprint 13.15 × 9.705 and centered extrema
	# X ±6.575, Z -4.725..4.98, Y 0. Historical primitive 10 × 8 shell
	# is not large enough and is retained separately. Costs are abstract.
	return {"id":ID,"name":"Modern vegetable seed bank · Manual custody","era":"Modern","role":"storage","gallery_group":"Stores","capacity":CAPACITY,"width_m":13.15,"depth_m":9.705,"site_width_m":14.0,"site_depth_m":10.0,"max_slope_deg":5,"site_rule":"drained","wear_per_day":5,"techs":[],"stages":[{"name":"Stable reinforced foundation","materials":{"concrete_mix":24,"steel_rebar":6},"labor_hours":42},{"name":"Enclosed seed storage shell","materials":{"concrete_mix":32,"structural_steel_beam":12,"fired_brick":24},"labor_hours":96},{"name":"Fit manual storage racks","materials":{"fired_brick":12,"oak_plank":8},"labor_hours":42}],"maintenance":{"concrete_mix":2,"oak_plank":2},"workstation_tags":[],"notes":NOTES,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"has_foundation":false,"source":"assets/qa/priority_industrial_002_manifest.json","commissioned_visual":VISUAL}
static func matches(d:Dictionary)->bool:return enabled() and d.get("id")==ID and d==definition(ID)
static func eligible(stock,id:String)->bool:return enabled() and id in SEEDS and not stock.resource(id).is_empty()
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
	return {"name":d.name,"category":"Stores","description":"Exact original PBL-000035 exterior, measured 13.15 × 9.705 m. Separate developer-only paid 14 × 10 tile plan.","use":NOTES+" Accepted seeds: "+", ".join(SEEDS)+".","find":"Drained eligible site; completed paid structure and player within 160 m for manual access.","acquire":"Unlock Modern Storage research; fund the three material stages totaling 180 crew-hours. No OriginCoin construction fee.","status":"Operational finite whole-lot vegetable seed custody only. No automatic conservation, biodiversity or production effect.","era":d.era,"source":d.source,"visual_asset_id":VISUAL}
