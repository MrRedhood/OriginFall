extends RefCounted
## Two paid gameplay-only commissioning plans mapped to original verified
## exterior visuals. Old reference shell IDs/definitions remain immutable.
## All quantities are abstract game stock; this is not engineering, actual
## industrial process guidance, safety certification, or a steel industry.
const PIT:="BLD-930003"
const BLOOM:="BLD-930004"
const IDS:=[PIT,BLOOM]
const PIT_VISUAL:="BLD-000141"
const BLOOM_VISUAL:="PBL-000177"
const PIT_PACK:="Fuel_Biomass_015.glb"
const BLOOM_PACK:="Priority_Civic_Utilities_009.glb"
const PIT_ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"frame","damaged":"damaged"}
const BLOOM_ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R2"}
const PIT_RECIPE:="primitive_pit_charcoal_stock"
const BLOOM_RECIPE:="bloomery_wrought_iron_stock"
static func has(id:String)->bool:return id in IDS
static func visual_id(id:String)->String:return PIT_VISUAL if id==PIT else BLOOM_VISUAL if id==BLOOM else ""
static func pack(id:String)->String:return PIT_PACK if id==PIT else BLOOM_PACK if id==BLOOM else ""
static func roles(id:String)->Dictionary:return PIT_ROLES.duplicate(true) if id==PIT else BLOOM_ROLES.duplicate(true) if id==BLOOM else {}
static func geometry(id:String)->Array:return ["R0","R1","R2","frame","damaged"] if id==PIT else ["R0","R1","R2"] if id==BLOOM else []
static func definition(id:String)->Dictionary:
	if id==PIT:
		# Original canon clay/soil cover and stones. Intentional shallow
		# depression minY -0.18 m, not accidental pivot drift.
		return {"id":id,"name":"Primitive Charcoal Pit","era":"Neolithic","role":"processing","capacity":0,"width_m":4.624,"depth_m":3.705,"site_width_m":5.0,"site_depth_m":4.0,"max_slope_deg":6,"site_rule":"dry","wear_per_day":7,"techs":["stone_tools","fuel.charcoal"],"stages":[{"name":"Prepare stone-lined site","labor_hours":20,"materials":{"cobble":8}},{"name":"Commission clay-lined pit","labor_hours":36,"materials":{"alluvial_clay":12,"river_gravel":4}}],"maintenance":{"alluvial_clay":3,"cobble":2},"workstation_tags":["charcoal_pit"],"notes":"Paid primitive pit for abstract owned dry firewood to charcoal stock. Losses are abstract ledger units; no emissions, fire safety or engineering claims.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":false,"has_foundation":true,"source":"docs/buildings/originfall_buildings_batch_004.md","commissioned_visual":PIT_VISUAL}
	if id==BLOOM:
		# Actual authored brick and dark yard; no unavailable steel or glass
		# in this preindustrial paid commissioning bill. No structural
		# performance claim; fireclay and fired bricks are existing paid stock.
		return {"id":id,"name":"Iron Bloomery and Charcoal Yard","era":"Iron Age","role":"processing","capacity":0,"width_m":9.03,"depth_m":7.43,"site_width_m":10.0,"site_depth_m":8.0,"max_slope_deg":5,"site_rule":"drained","wear_per_day":8,"techs":["stone_tools","metal.bloomery"],"stages":[{"name":"Site and stone base","labor_hours":40,"materials":{"cobble":16,"river_gravel":12}},{"name":"Paid brick and clay lining","labor_hours":80,"materials":{"fired_brick":16,"fireclay":12}},{"name":"Commission protected yard","labor_hours":40,"materials":{"oak_log":8,"alluvial_clay":8}}],"maintenance":{"fired_brick":4,"fireclay":3},"workstation_tags":["bloomery"],"notes":"Paid abstract production of workable wrought-iron stock with exact owned river magnetite sand and charcoal. No pig iron, steel, electric generation or engineering claim.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"source":"docs/assets/priority_commercial_status_009_010.md","commissioned_visual":BLOOM_VISUAL}
	return {}
static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array:return {}
	for d in base.records:
		if has(str(d.get("id",""))):return {}
	var out:=base.duplicate(false)
	out.records=base.records.duplicate()
	out.compatible_prefix_counts=base.get("compatible_prefix_counts",[]).duplicate()
	out.compatible_prefix_counts.append(base.records.size())
	for id in IDS:out.records.append(definition(id))
	return out
static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	var use:String=d.notes
	if id==BLOOM:use="Paid wrought-iron preparation. Later Industrial civilian stock research enables abstract steel, beam and reinforcement work and exact separately researched sorted iron-ore concentrate stock using owned inputs. No pig iron, electricity or engineering claim."
	return {"name":d.name,"category":"Building exterior","description":"Paid commissioned gameplay plan using preserved original exterior "+visual_id(id)+". Not a new visual asset.","use":use,"find":"Eligible dry, clear terrain; pay the exact construction and maintenance stages.","acquire":"Reach "+str(d.era)+", unlock exact research, fund real construction, reserve finite owned recipe inputs and complete named labor.","status":"Operational abstract stock production; original visual and historical reference shell retained. No actual industrial engineering or safety claim.","era":d.era,"source":d.source,"visual_asset_id":visual_id(id)}
