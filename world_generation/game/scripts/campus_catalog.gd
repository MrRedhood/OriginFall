extends RefCounted
## Preserve inherited gameplay kit fields for existing save compatibility.
## Dedicated visual pack and icons are selected separately from simulation.
const NAMES = ["Arcane University","Ley Observatory","Restoration Infirmary","Verdant Conservatory","Tidal Sanctum","Runic Forge","Ward Bastion","Spirit Sanctuary","Alchemical Dispensary","Magitech Institute","Battle Magic Academy","Rift Watchtower","Wildwood Lodge","Solar Temple","University of Applied Science"]
const KITS = [4,21,116,118,32,31,2,1,25,133,3,21,132,31,118]
const VISUAL_PACK := "Dedicated_Campuses_001.glb"

# Visual-only overrides. Do not change exterior() or expand(): their inherited
# kit fields form part of the existing construction/save catalog fingerprint.
static func is_campus(id: String) -> bool:
	if not id.begins_with("BLD-910") or id.length()!=10:return false
	var n:=id.right(3).to_int()
	return n>=1 and n<=NAMES.size() and id=="BLD-%06d" % (910000+n)

static func visual_id(id: String) -> String:
	return id if is_campus(id) else exterior(id)

static func visual_pack(id: String, inherited_pack: String) -> String:
	return VISUAL_PACK if is_campus(id) else inherited_pack

static func exterior(id: String) -> String:
	if id.begins_with("BLD-910") and id.length()==10:
		var n := id.right(3).to_int()
		if n>=1 and n<=KITS.size() and id=="BLD-%06d" % (910000+n):
			return "BLD-%06d" % KITS[n-1]
	return id

static func expand(base: Dictionary) -> Dictionary:
	if not base.get("records") is Array:
		return {}
	var by_id := {}
	for row in base.records:
		if not row is Dictionary or not row.has("id"):
			return {}
		by_id[row.id]=row
	var catalog := base.duplicate(true)
	var prefixes: Array = catalog.get("compatible_prefix_counts",[])
	prefixes.append(base.records.size())
	catalog.compatible_prefix_counts=prefixes
	for i in NAMES.size():
		var id := "BLD-%06d" % (910001+i)
		var kit := exterior(id)
		if not by_id.has(kit) or by_id.has(id):
			return {}
		var campus: Dictionary = by_id[kit].duplicate(true)
		campus.id=id
		campus.name=NAMES[i]
		campus.role="civic"
		campus.capacity=8
		campus.workstation_tags=[]
		campus.notes="Dedicated science workplace" if i==14 else "Dedicated magical workplace"
		campus.stages.append({"name":"Laboratory fittings" if i==14 else "Inscribed focus","labor_hours":16+i,"materials":{"river_pebble":12,"oak_branch":4}})
		catalog.records.append(campus)
	return catalog
