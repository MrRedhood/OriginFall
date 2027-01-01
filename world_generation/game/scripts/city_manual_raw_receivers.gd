extends RefCounted
## Two exact historical exterior identities: finite raw rainwater receipt only.
## Existing approved paid footprints and construction fingerprints unchanged.
## Original modular asset has 208/180/156 R0/R1/R2 tris in its source pack;
## current compact site keeps existing schematic proxy. No volume engineering.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const IDS=["WTR-000039","BLD-000654"]
const ROWS={
	"WTR-000039":["Modular rectangular tank",6,6,"tank","family_1_industry",32],
	"BLD-000654":["Rainwater Intake Station",16,13,"compound","family_1_water",64]
}
const NOTES="Manual intake of existing collected raw rainwater into an exact finite local receiver, from a completed rainwater basin within 160 m along a dry route. Withdraw arrived whole lots; no passive collection, pumps, pressure, potable service, treatment, pipe service or free stock."
static func has(id:String)->bool:return ROWS.has(id)
static func gate(id:String)->String:return str(ROWS[id][4]) if has(id) else ""
static func capacity(id:String)->int:return int(ROWS[id][5]) if has(id) else 0
static func matches(d:Dictionary)->bool:
	var id:String=str(d.get("id",""))
	if not has(id):return false
	var r:Array=ROWS[id]
	return d.get("name")==r[0] and d.get("era")=="Neolithic" and d.get("role")=="exterior" and int(d.get("capacity",-1))==0 and d.get("site_width_m")==r[1] and d.get("site_depth_m")==r[2] and d.get("exterior_style")==r[3] and d.get("site_rule")=="drained" and Exteriors.matches(d)
static func supported(owner,d:Dictionary)->bool:
	return owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled() and matches(d)
static func admitted(owner,row:Dictionary)->bool:
	var id:String=str(row.get("definition_id",""))
	return has(id) and owner!=null and "research."+gate(id) in row.get("accepted_techs",[]) and supported(owner,owner.definition(id))
