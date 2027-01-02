extends RefCounted
## Explicit V2 flora10 raw aerial biomass lane. Existing plant biology has
## no edible/wood capacity for these species. Herbs and reed/cane strands
## are finite partial material stock, not food, nectar, health treatment or
## a whole-tree harvest. The existing LooseSources owner owns all transfers.
const MIN_REVISION:=10
const POLICY:="v2_botanical_partial_clipping_v1"
const HAZEL_MIN_REVISION:=15
const HAZEL_ASSET:="PLT-000027"
const TREE_MATERIAL_MIN_REVISION:=15
const PINE_RESIN_ASSET:="PLT-000155"
const CORK_BARK_ASSET:="PLT-000166"
const PINE_RESIN_PRODUCT:=["pine_resin",120,2,4]
const CORK_BARK_PRODUCT:=["cork_bark",900,2,4]
const NETTLE_MIN_REVISION:=15
const NETTLE_ASSET:="PLT-000042"
const NETTLE_PRODUCT:=["nettle_fiber",60,2,4]
const HAZEL_PRODUCT:=["hazel_rod",90,3,5]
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
	return world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and world.has_method("flora_revision") and int(world.flora_revision())>=MIN_REVISION

static func products_for_revision(revision:int)->Dictionary:
	if revision<MIN_REVISION:return {}
	var products:=PRODUCTS.duplicate(true)
	if revision>=HAZEL_MIN_REVISION:products[HAZEL_ASSET]=HAZEL_PRODUCT.duplicate()
	if revision>=NETTLE_MIN_REVISION:products[NETTLE_ASSET]=NETTLE_PRODUCT.duplicate()
	if revision>=TREE_MATERIAL_MIN_REVISION:
		products[PINE_RESIN_ASSET]=PINE_RESIN_PRODUCT.duplicate()
		products[CORK_BARK_ASSET]=CORK_BARK_PRODUCT.duplicate()
	return products

static func product(asset:String,revision:int)->Array:
	if revision<MIN_REVISION:return []
	if asset==HAZEL_ASSET and revision>=HAZEL_MIN_REVISION:return HAZEL_PRODUCT
	if asset==NETTLE_ASSET and revision>=NETTLE_MIN_REVISION:return NETTLE_PRODUCT
	if revision>=TREE_MATERIAL_MIN_REVISION:
		if asset==PINE_RESIN_ASSET:return PINE_RESIN_PRODUCT
		if asset==CORK_BARK_ASSET:return CORK_BARK_PRODUCT
	return PRODUCTS.get(asset,[])

static func resources_for(asset:String,revision:int)->Array[String]:
	var out:Array[String]=[]
	var row:=product(asset,revision)
	if not row.is_empty():out.append(str(row[0]))
	return out

static func definition(world,plant_id:String,asset:String,resource:String,lat:float,lon:float)->Dictionary:
	if not enabled(world) or not plant_id.begins_with("PLANT:"+str(world.world_seed)+":") or not world.valid_location(lat,lon):return {}
	var p:=product(asset,int(world.flora_revision()))
	if p.is_empty() or p[0]!=resource:return {}
	var hash_text:String=(POLICY+":"+plant_id+":"+resource).sha256_text()
	var cap:int=int(p[2])+posmod(hash_text.left(8).hex_to_int(),int(p[3])-int(p[2])+1)
	var evidence:="Finite partial aerial leaf/sprig/stem biomass from actual mature named plant. Growth-limited scheduled recovery; not food, nectar, roots or medicine. "
	if asset==PINE_RESIN_ASSET:evidence="Finite raw resin stock from actual mature healthy named pine; slow seasonal recovery, separate from trunk and branches. No whole-tree harvest, adhesive or free passive inventory. "
	if asset==CORK_BARK_ASSET:evidence="Finite raw cork bark stock from actual mature healthy named cork oak; very slow growth-dependent recovery, separate from acorn and trunk stock. No whole-tree harvest, processed insulation or automatic inventory. "
	if asset==NETTLE_ASSET:evidence="Finite raw fibrous aerial stem stock from the actual mature named nettle plant; growth-limited recovery, separate from edible leaf stock. No seed, roots, cloth or automatic gathering. "
	if asset==HAZEL_ASSET:evidence="Finite partial woody shoots from an actual mature named hazelnut bush. Slow growth-limited scheduled recovery; separate from fruit, no whole-trunk harvest or propagated stock. "
	return {"id":"LITTER:"+plant_id+":"+resource,"kind":"plant_cutting","resource_id":resource,"lat":lat,"lon":lon,"capacity":cap,"interval":int(p[1]),"rate":1,"plant_id":plant_id,"evidence":evidence+POLICY}

static func is_clipping(row:Dictionary)->bool:
	return row.get("kind")=="plant_cutting" and str(row.get("evidence","")).ends_with(POLICY)

static func healthy(plant:Dictionary)->bool:
	var habitat:Dictionary=plant.get("habitat",{})
	return not plant.is_empty() and plant.get("stage")=="mature" and int(plant.get("stress",1))==0 and bool(habitat.get("growth_active",false)) and bool(habitat.get("suitable",false))
