extends RefCounted
## The source catalog remains the signed set of civilian mesh kits.
## These permanent gameplay IDs share only the approved kit and icon.
const NAMES = ["Arcane University","Ley Observatory","Restoration Infirmary","Verdant Conservatory","Tidal Sanctum","Runic Forge","Ward Bastion","Spirit Sanctuary","Alchemical Dispensary","Magitech Institute","Battle Magic Academy","Rift Watchtower","Wildwood Lodge","Solar Temple","University of Applied Science"]
const KITS = [4,21,116,118,32,31,2,1,25,133,3,21,132,31,118]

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
