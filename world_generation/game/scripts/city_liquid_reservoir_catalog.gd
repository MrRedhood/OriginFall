extends RefCounted
## Exact historical paid compact exterior reservoir plans. Each holds one
## actual already-collected liquid in shared stock escrow, not new water.
## No plumbing, treatment, production, hydraulic volume, pumping or shipping.
const IDS=["BLD-000671","BLD-000672","BLD-000675"]
const ROWS={
	"BLD-000671":["River Storage Reservoir","river_freshwater"],
	"BLD-000672":["Lake Storage Reservoir","lake_freshwater"],
	"BLD-000675":["Spring Storage Reservoir","spring_water"]
}
const GATE:="family_1_storage"
const CAPACITY:=96
const LOT:=24
static func has(id:String)->bool:return ROWS.has(id)
static func resource(id:String)->String:return str(ROWS[id][1]) if has(id) else ""
static func storage_row(id:String)->Array:
	if not has(id):return []
	return [ROWS[id][0],"Neolithic",6,6,CAPACITY,LOT,[resource(id)],"Finite manual custody of already collected %s only. Deposit reserves actual communal stock; withdraw exact held lots within 160 m. Frozen site blocks access while conserving all water. Existing small schematic reservoir and paid reservation retained. No potable conversion, pump, flow, automatic distribution or cargo shipment."%resource(id)]
static func liquid(world,row:Dictionary,day:int)->bool:
	if not has(str(row.get("definition_id",""))):return true
	if world==null or not row.has("lat") or not row.has("lon"):return false
	var climate:Dictionary=world.sample(float(row.lat),float(row.lon),180+day).get("climate",{})
	return climate.get("freeze",true)==false
