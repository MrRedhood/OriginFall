extends RefCounted
## Exact coastal custody sites. Actual marine dry-shore approach and original
## research/paid construction required, even when restoring historical shells.
const Coast=preload("res://game/scripts/coastal_debris_stock.gd")
const IDS:=["BLD-001735","BLD-001828"]
const ROWS:={
 "BLD-001735":["Beach Pebbles Drying & Stockpile Shelter","Neolithic",10,8,120,24,[Coast.PEBBLE],"Dry-shore shelter holds only already collected exact coastal beach pebble stock. Marine approach within 160 m required; no drying conversion, river-pebble proxy, construction material bonus or automatic stock. Named local sledge/barrow carriers move approved lots only.","family_1_industry"],
 "BLD-001828":["Driftwood Intertidal Storage Shed","Neolithic",5,4,60,12,[Coast.DRIFTWOOD],"Dry marine-margin shed holds only the exact already collected coastal driftwood stock. Marine approach within 160 m required; no river-driftwood proxy, live-tree removal, automatic fuel conversion or free stock. Named local sledge/barrow carriers move approved lots only.","family_1_storage"]
}
static func has(id:String)->bool:return ROWS.has(id)
static func row(id:String)->Array:return ROWS.get(id,[])
static func gate(id:String)->String:return str(ROWS[id][8]) if has(id) else ""
static func site_admitted(world,record:Dictionary)->bool:
 var id:=str(record.get("definition_id",""))
 return not has(id) or Coast.shore_access(world,float(record.get("lat",INF)),float(record.get("lon",INF)),160.0)
