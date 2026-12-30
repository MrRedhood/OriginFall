extends RefCounted
## Explicit V2 flora10 raw aerial biomass lane. Existing plant biology has
## no edible/wood capacity for these species. Herbs and reed/cane strands
## are finite partial material stock, not food, nectar, health treatment or
## a whole-tree harvest. The existing LooseSources owner owns all transfers.
const MIN_REVISION:=10
const POLICY:="v2_botanical_partial_clipping_v1"
# Exact authored asset and existing raw resource ID, recovery interval,
# min capacity and max capacity. No new resource/stock without mature source.
const PRODUCTS={
	"PLT-000053":["yarrow",30,3,6],
	"PLT-000056":["peppermint_leaf",30,3,6],
	"PLT-000057":["sage_leaf",30,3,6],
	"PLT-000058":["thyme",30,3,6],
	"PLT-000059":["lavender",30,3,6],
	"PLT-000060":["rosemary",30,3,6],
	"PLT-000067":["mugwort",30,3,6],
	"PLT-000168":["rattan_cane",60,3,6],
	"PLT-000173":["papyrus_stalk",60,3,6],
	"PLT-000174":["bulrush_stem",60,3,6]
}

static func enabled(world)->bool:
	return world!=null and world.has_method("virtual_contract") and world.virtual_contract()=="originfall.virtual_square.v2" and world.has_method("flora_revision") and int(world.flora_revision())>=MIN_REVISION

static func resources_for(asset:String,revision:int)->Array[String]:
	var out:Array[String]=[]
	if revision>=MIN_REVISION and PRODUCTS.has(asset):out.append(str(PRODUCTS[asset][0]))
	return out

static func definition(world,plant_id:String,asset:String,resource:String,lat:float,lon:float)->Dictionary:
	if not enabled(world) or not PRODUCTS.has(asset) or PRODUCTS[asset][0]!=resource or not plant_id.begins_with("PLANT:"+str(world.world_seed)+":") or not world.valid_location(lat,lon):return {}
	var p:Array=PRODUCTS[asset]
	var hash_text:String=(POLICY+":"+plant_id+":"+resource).sha256_text()
	var cap:int=int(p[2])+posmod(hash_text.left(8).hex_to_int(),int(p[3])-int(p[2])+1)
	return {"id":"LITTER:"+plant_id+":"+resource,"kind":"plant_cutting","resource_id":resource,"lat":lat,"lon":lon,"capacity":cap,"interval":int(p[1]),"rate":1,"plant_id":plant_id,"evidence":"Finite partial aerial leaf/sprig/stem biomass from actual mature named plant. Growth-limited scheduled recovery; not food, nectar, roots or medicine. "+POLICY}

static func is_clipping(row:Dictionary)->bool:
	return row.get("kind")=="plant_cutting" and str(row.get("evidence","")).ends_with(POLICY)

static func healthy(plant:Dictionary)->bool:
	var habitat:Dictionary=plant.get("habitat",{})
	return not plant.is_empty() and plant.get("stage")=="mature" and int(plant.get("stress",1))==0 and bool(habitat.get("growth_active",false)) and bool(habitat.get("suitable",false))
