extends RefCounted
## Distinct paid Industrial raw rainwater receiver using WTR-000027 art.
## Historical Neolithic reference stays unchanged. Abstract game-unit
## costs and capacity, not a physical ferrocement engineering design.
const ID:="BLD-930009"
const VISUAL:="WTR-000027"
const PACK:="Water_Sources_Storage_001.glb"
const PACK_BYTES:=896728
const PACK_SHA256:="bea3134c9f4c4a7d22dd2535d58e884fc5e44cee206520818e22a8f67ab95d08"
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R1"}
const TRIANGLES:={"R0":344,"R1":196,"R2":148}
const GATE:="family_7_water"
const CAPACITY:=20
const SOURCE_MIN_Y:=0.01 # exact original base; visual-only ground correction
const WIDTH:=1.925
const DEPTH:=1.844
const SITE_WIDTH:=3.0
const SITE_DEPTH:=3.0
const NOTES:="Finite raw rainwater receiving/storage only: transfer existing collected basin stock over an eligible dry local route and withdraw exact arrived lots. 20 abstract units, not physical volume. No passive water generation, potable water, pumps, pressure, pipes, treatment or staffed hauling."
static func enabled()->bool:return ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="legacy"
static func has(id:String)->bool:return id==ID
static func definition(id:String)->Dictionary:
	if id!=ID:return {}
	return {"id":ID,"name":"Segmented Industrial raw-water receiver","era":"Industrial","role":"water","gallery_group":"Water","capacity":CAPACITY,"width_m":WIDTH,"depth_m":DEPTH,"site_width_m":SITE_WIDTH,"site_depth_m":SITE_DEPTH,"max_slope_deg":5,"site_rule":"drained","wear_per_day":5,"techs":[],"stages":[{"name":"Stable base","materials":{"river_gravel":6,"concrete_mix":4},"labor_hours":12},{"name":"Reinforced storage shell","materials":{"steel_rebar":4},"labor_hours":24},{"name":"Covered raw receiver","materials":{"concrete_mix":8},"labor_hours":24}],"maintenance":{"concrete_mix":1},"workstation_tags":[],"notes":NOTES,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"has_foundation":false,"source":"docs/assets/water_status.md","commissioned_visual":VISUAL}
static func matches(d:Dictionary)->bool:return enabled() and d.get("id")==ID and d==definition(ID)
static func supported(owner,d:Dictionary)->bool:return owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled() and matches(d)
static func admitted(owner,row:Dictionary)->bool:return row.get("definition_id")==ID and "research."+GATE in row.get("accepted_techs",[]) and supported(owner,owner.definition(ID))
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
	return {"name":d.name,"category":"Water","description":"Original modular ferrocement tank WTR-000027 exterior, 1.925 × 1.844 m measured envelope and containing 3 × 3 tile site. New developer-only paid Industrial plan.","use":NOTES,"find":"Complete on drained terrain within 160 m of a paid raw rainwater catchment with dry eligible route.","acquire":"Unlock Industrial Water research and pay three material stages totaling 60 crew-hours using owned concrete mix, steel rebar and river gravel. No OriginCoin construction charge.","status":"Verified manual finite raw-rainwater storage only. Exact authored R0/R1/R2 appearance; no engineered physical volume or pressure claims.","era":d.era,"source":d.source,"visual_asset_id":VISUAL}
