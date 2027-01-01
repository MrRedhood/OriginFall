extends RefCounted
## Exact paid historic orchard yards use existing perennial tree authority.
## No second biological owner, instant yields or fabricated propagules.
## Full tree crown clearance must fit original tile footprint. Larger
## mango/other unsupported plantation modules remain reference-only.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ROWS:={
	"PBL-000128":["Coffee plantation module","Neolithic",13,11,"yard","family_1_industry","PLT-000133",2.0],
	"PBL-000129":["Cocoa plantation module","Neolithic",13,11,"yard","family_1_industry","PLT-000132",4.0],
	"PBL-000130":["Olive grove module","Neolithic",13,11,"yard","family_1_industry","PLT-000122",4.0],
}
static func has(id:String)->bool:return ROWS.has(id)
static func ids()->Array:return ROWS.keys()
static func gate(id:String)->String:return str(ROWS[id][5]) if has(id) else ""
static func asset(id:String)->String:return str(ROWS[id][6]) if has(id) else ""
static func matches(d:Dictionary)->bool:
	var id:=str(d.get("id",""))
	if not has(id):return false
	var r:Array=ROWS[id]
	return d.get("role")=="exterior" and d.get("name")==r[0] and d.get("era")==r[1] and d.get("site_width_m")==r[2] and d.get("site_depth_m")==r[3] and d.get("exterior_style")==r[4] and d.get("site_rule")=="drained" and Exteriors.matches(d)
static func supported(d:Dictionary,owner)->bool:
	if owner==null or not owner.has_method("tile_placement_enabled") or not owner.tile_placement_enabled() or not matches(d):return false
	var world=owner.get("_world")
	return world!=null and world.has_method("flora_revision") and int(world.flora_revision())>=14
static func admitted(owner,r:Dictionary,tree:String,lat:float,lon:float,radius:float,ready:bool=true)->bool:
	var id:=str(r.get("definition_id",""))
	if not has(id) or not supported(owner.definition(id),owner) or tree!=asset(id) or not is_finite(radius) or radius!=float(ROWS[id][7]) or not r.get("tiles") is Dictionary:return false
	if "research."+gate(id) not in r.get("accepted_techs",[]) or (owner.research_active() and owner.research_family(id)!=gate(id)):return false
	if ready and not owner.structurally_ready(str(r.id)):return false
	if not ready and r.get("status") not in ["complete","repairing"]:return false
	var world=owner.get("_world")
	var p:Array=world.global_meters(lat,lon);var t:Dictionary=r.tiles
	# Strict interior crown margin means no tree can encroach a neighbouring
	# tile reservation. Current owner collision rules still prevent other
	# building footprints; actual natural and planted tree clearance remains.
	var margin:=radius+.1
	return p.size()==2 and p[0]>=float(t.x)+margin and p[0]<=float(t.x+t.width)-margin and p[1]>=float(t.z)+margin and p[1]<=float(t.z+t.depth)-margin
static func notes(id:String)->String:
	if not has(id):return ""
	var species:={"PLT-000133":"coffee shrubs","PLT-000132":"cacao trees","PLT-000122":"olive trees"}
	return "Paid fixed orchard planting yard for "+str(species[asset(id)])+". Use existing Plant controls on a clear spot inside the completed yard, matching the exact propagule. Trees occupy their actual crown space and mature over full suitable calendar years. Existing seasonal harvest, local reach, biological lifespan and active tree limits apply. No automatic seed, fruit, climate manipulation or yield boost; original exterior and art remain intact."
