extends RefCounted
## Exact existing paid Neolithic exterior identities, mineral-specific local
## custody and hauling only. Retain historical definitions/fingerprints.
## Capacity is an abstract game-unit limit, not weight or mineral extraction.
const IDS=["BLD-001071","BLD-001072","BLD-001073","BLD-001074","BLD-001076","BLD-001077"]
const ROWS={
	"BLD-001071":["Flint Haulage Station","flint"],
	"BLD-001072":["Obsidian Haulage Station","obsidian"],
	"BLD-001073":["Limestone Haulage Station","limestone"],
	"BLD-001074":["Granite Haulage Station","granite"],
	"BLD-001076":["Clay Haulage Station","alluvial_clay"],
	"BLD-001077":["Sand Haulage Station","river_sand"]
}
const CAPACITY:=120
const LOT:=24
const GATE:="family_1_industry"
static func has(id:String)->bool:return ROWS.has(id)
static func resource(id:String)->String:return str(ROWS[id][1]) if has(id) else ""
static func storage_row(id:String)->Array:
	if not has(id):return []
	return [ROWS[id][0],"Neolithic",16,13,CAPACITY,LOT,[resource(id)],"Exact already-owned %s custody; deposit reserves inventory. Within 160 m, real paid human-powered carrier and willing named crew transfer held cargo along dry terrain to a compatible local endpoint. No extraction, ore conversion, regional freight or automatic stock creation."%resource(id)]
