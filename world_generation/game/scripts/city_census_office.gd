extends RefCounted
## V2 developer-only paid site mapped to the exact existing authored census
## model. Compact V1 stage/catalog and all prior definitions stay unchanged.
const ID:="BLD-930005"
const VISUAL:="BLD-006851"
const PACK:="Legacy_Exterior_Buildings_003.glb"
const PACK_BYTES:=1810088
const PACK_SHA256:="8548c8ccbb7539518b4ba718df6a1646f0f03188e2b4208d7be62d3874db9cdd"
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R2"}
const TRIANGLES:={"R0":696,"R1":312,"R2":204}
const GATE:="family_1_industry"
const WIDTH:=10.3
const DEPTH:=8.8
const SITE_WIDTH:=12.0
const SITE_DEPTH:=10.0
static func enabled()->bool:return ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="legacy"
static func has(id:String)->bool:return id==ID
static func definition(id:String)->Dictionary:
	if id!=ID:return {}
	# New explicitly larger paid site: scale the old 78-hour material fixture
	# by 12*10 / (10*8)=1.5, ceiling whole units. Existing gate retained.
	return {"id":ID,"name":"Census and Civil Registry Office · Census Records","era":"Neolithic","role":"civic","gallery_group":"Services","capacity":0,"width_m":WIDTH,"depth_m":DEPTH,"site_width_m":SITE_WIDTH,"site_depth_m":SITE_DEPTH,"max_slope_deg":8,"site_rule":"drained","wear_per_day":5,"techs":[],"stages":[{"name":"Footings","materials":{"cobble":27},"labor_hours":27},{"name":"Structure","materials":{"oak_log":18},"labor_hours":54},{"name":"Finish","materials":{"alluvial_clay":9,"common_reed_thatch":18},"labor_hours":36}],"maintenance":{"oak_log":2},"workstation_tags":[],"notes":"Read actual completed-day census counts and population records; no new administration, research, staffing, resource production or civil record changes. Exact existing exterior, 12 × 10 tile site reserved.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"has_foundation":true,"source":"docs/assets/legacy_priority_buildings_002_004.md","commissioned_visual":VISUAL}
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
	return {"name":d.name,"category":"Services","description":"Original authored BLD-006851 exterior: 10.3 × 8.8 m ground envelope; 12 × 10 tiles reserved. Existing asset, new developer-only paid plan.","use":d.notes,"find":"Complete and maintain the researched building on its actual drained 12 × 10 m reservation; select within 120 m.","acquire":"Research the existing Neolithic Industry family; pay all three 117-crew-hour material stages. No OriginCoin construction cost.","status":"Actual read-only census records, original R0/R1/R2 art; no civil administration or additional research.","era":d.era,"source":d.source,"visual_asset_id":VISUAL}
