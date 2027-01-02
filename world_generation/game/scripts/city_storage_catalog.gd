extends RefCounted
## Existing verified building identities; the Early Trade Warehouse is already
## in the active Storage_Preservation_003.glb. Actual lot ownership always
## belongs to the shared production ledger.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const LiquidReservoir=preload("res://game/scripts/city_liquid_reservoir_catalog.gd")
const MineralHaul=preload("res://game/scripts/city_mineral_haul_catalog.gd")
const MedicalSupply=preload("res://game/scripts/city_medical_supply_variants.gd")
const CoastalDepot=preload("res://game/scripts/city_coastal_debris_depots.gd")
const Sorting=preload("res://game/scripts/city_sorting_storage_aliases.gd")
const ExpandedStores=preload("res://game/scripts/city_owned_storage_variants.gd")
static var _warehouse_mesh:ArrayMesh=null
const ID:="BLD-000030"
const PACK:="Storage_Preservation_003.glb"
const IDS:=["BLD-000021","BLD-000023","BLD-000024","BLD-000027",ID]
# Root Cellar is already an authored visual and an exact historical paid
# exterior definition. Activate only its distinct finite root-stock custody.
# Do not insert, replace or rewrite a previous construction catalog row.
const CELLAR:="BLD-000026"
const CELLAR_CAPACITY:=300
const CELLAR_LOT:=50
const CELLAR_GATE:="family_1_industry" # preserve original generic research family
const CELLAR_RESOURCES:=["potato","carrot","turnip","beetroot","parsnip","radish","onion","garlic","cassava_root","sweet_potato_tuber","yam_tuber","taro_corm"]
const CELLAR_ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R1"}
const CELLAR_TRIANGLES:={"R0":344,"R1":228,"R2":222}
const CELLAR_PACK_BYTES:=2542232
const CELLAR_PACK_SHA256:="2e264251f50d8e6e9ad527f33ab255c5aa5cdb465161e1a56a1ecd50e8d97f97"
static func cellar_matches(d:Dictionary)->bool:
	return d.get("id")==CELLAR and d.get("role")=="exterior" and d.get("era")=="Neolithic" and d.get("exterior_style")=="hall" and float(d.get("site_width_m",0))==10.0 and float(d.get("site_depth_m",0))==8.0 and Exteriors.matches(d)
static func cellar_allows(resource_id:String)->bool:return resource_id in CELLAR_RESOURCES
# Exact historical exterior plans activated as finite stock custody. Keep
# their original paid definition and compact preview untouched for save
# compatibility. These are NOT authored-scale GLB replacements or plants.
const AUX_STORES:={
	"BLD-000028":["Salted-Food Store","Bronze Age",10,8,250,50,["smoked_meat","dried_fruit","camp_dried_wild_forage"],"Finite custody for already-prepared, source-witnessed preserved food only. Salted food, salting, refrigeration, spoilage reduction and new food creation are not implemented."],
	"BLD-000058":["Hay Barn","Neolithic",10,8,250,50,["barley","oats","maize","bread_wheat","millet","azolla_fern_feed_meal","bread_wheat_straw"],"Dry fodder and straw bedding custody only; no hay creation, drying, or automatic feeding."],
	"BLD-000732":["Charcoal Energy Storage Facility","Modern",10,8,250,50,["charcoal"],"Solid charcoal custody only; no energy generation, batteries or fireproofing."],
	"BLD-000781":["Footpath Freight Storage Hub","Industrial",10,8,250,50,["oak_branch","oak_log","river_pebble","common_reed_fiber","dry_firewood","cobble","river_gravel","charcoal"],"Local dry freight escrow and named carrier transfer only; no regional dispatch, vehicle assembly or free cargo."],
	"BLD-001829":["Coastal Reeds Intertidal Storage Shed","Neolithic",5,4,48,12,["common_reed","common_reed_culm","common_reed_fiber","common_reed_thatch","common_reed_leaves"],"Dry-ground reed custody only; no tidal-water construction, harvesting or preservation."],
	"PBL-000076":["Pottery and ceramic market shop","Neolithic",10,8,250,50,["clay_pot","civilian_stock_clay_cooking_pot","civilian_stock_clay_griddle","civilian_stock_clay_water_jar"],"Manual custody of finished owned clay pots, cooking vessels, griddles and water jars only. Retail sales, ceramic manufacturing, autonomous transport and free stock are not implemented."],
	"PBL-000086":["Winter clothing outfitter shop","Neolithic",10,8,250,50,["apparel_scraped_fur_winter_cloak","apparel_fur_lined_sleeping_mantle"],"Manual custody of already-owned winter cloaks and sleeping mantles only; the later Bronze Age garment recipes remain independently required. Retail sales, clothing manufacture, automatic equipment and warmth effects are not implemented here."],
	"PBL-000090":["Rope and net supply shop","Neolithic",10,8,250,50,["hemp_rope","rawhide_cord"],"Manual custody of owned hemp rope and rawhide cord only. Nets, actual sales, manufacturing, automatic distribution and vessel or fishing bonuses are not implemented."],
	"BLD-000131":["Log Sorting Yard","Neolithic",13,11,500,100,["oak_log","pine_log","birch_log","cedar_log","teak_log","beech_log","maple_log","ash_log","elm_log","spruce_log","fir_log","larch_log","mahogany_log","coast_redwood_log"],"Material sorting and separate dry-yard custody of the exact already-owned wood or fibre listed below. Each deposit reserves real stock by material. No log cutting, tree extraction, conversion, automatic delivery, sales or free stock."],
	"BLD-000451":["Oak Sorting Yard","Neolithic",13,11,500,100,["oak_log","oak_branch","oak_bark"],"Material sorting and separate dry-yard custody of the exact already-owned wood or fibre listed below. Each deposit reserves real stock by material. No log cutting, tree extraction, conversion, automatic delivery, sales or free stock."],
	"BLD-000452":["Pine Sorting Yard","Neolithic",13,11,500,100,["pine_log","stone_pine_log"],"Material sorting and separate dry-yard custody of the exact already-owned wood or fibre listed below. Each deposit reserves real stock by material. No log cutting, tree extraction, conversion, automatic delivery, sales or free stock."],
	"BLD-000453":["Birch Sorting Yard","Neolithic",13,11,500,100,["birch_log","birch_bark"],"Material sorting and separate dry-yard custody of the exact already-owned wood or fibre listed below. Each deposit reserves real stock by material. No log cutting, tree extraction, conversion, automatic delivery, sales or free stock."],
	"BLD-000454":["Bamboo Sorting Yard","Neolithic",13,11,500,100,["bamboo_culm"],"Material sorting and separate dry-yard custody of the exact already-owned wood or fibre listed below. Each deposit reserves real stock by material. No log cutting, tree extraction, conversion, automatic delivery, sales or free stock."],
	"BLD-000455":["Cedar Sorting Yard","Neolithic",13,11,500,100,["cedar_log"],"Material sorting and separate dry-yard custody of the exact already-owned wood or fibre listed below. Each deposit reserves real stock by material. No log cutting, tree extraction, conversion, automatic delivery, sales or free stock."],
	"BLD-000456":["Teak Sorting Yard","Neolithic",13,11,500,100,["teak_log"],"Material sorting and separate dry-yard custody of the exact already-owned wood or fibre listed below. Each deposit reserves real stock by material. No log cutting, tree extraction, conversion, automatic delivery, sales or free stock."],
	"BLD-000458":["Willow Sorting Yard","Neolithic",13,11,500,100,["willow_branch","willow_twig","willow_bark_strips"],"Material sorting and separate dry-yard custody of the exact already-owned wood or fibre listed below. Each deposit reserves real stock by material. No log cutting, tree extraction, conversion, automatic delivery, sales or free stock."]
}
# Nine original nodes from the already-staged Starter Market pack; no new
# GLB/card payload or change to historical paid reservations is required.
const AUX_AUTHORED_GATE:="family_1_industry"
const AUX_AUTHORED_PACK:="Priority_Retail_004.glb"
const AUX_AUTHORED_ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R1"}
const AUX_AUTHORED_TRIANGLES:={
	"PBL-000076":{"R0":432,"R1":212,"R2":68},
	"PBL-000086":{"R0":256,"R1":160,"R2":112},
	"PBL-000090":{"R0":248,"R1":176,"R2":92}
}
static func aux_authored(id:String)->bool:return AUX_AUTHORED_TRIANGLES.has(id)
# The new compact timber yard records use the same original researched placement
# entitlement as the authored supply shops. Old empty preview shells remain inert.
const WOOD_SORTING_IDS:=["BLD-000131","BLD-000451","BLD-000452","BLD-000453","BLD-000454","BLD-000455","BLD-000456","BLD-000458"]
static func aux_guarded(id:String)->bool:return aux_authored(id) or id in WOOD_SORTING_IDS or ExpandedStores.has(id) or MineralHaul.has(id) or LiquidReservoir.has(id) or MedicalSupply.has(id) or CoastalDepot.has(id) or Sorting.has(id)
static func aux_gate(id:String)->String:return Sorting.gate(id) if Sorting.has(id) else CoastalDepot.gate(id) if CoastalDepot.has(id) else MedicalSupply.GATE if MedicalSupply.has(id) else LiquidReservoir.GATE if LiquidReservoir.has(id) else MineralHaul.GATE if MineralHaul.has(id) else ExpandedStores.gate(id) if ExpandedStores.has(id) else AUX_AUTHORED_GATE
const AUX_HAUL:="BLD-000781"
static func aux_has(id:String)->bool:return AUX_STORES.has(id) or ExpandedStores.has(id) or MineralHaul.has(id) or LiquidReservoir.has(id) or MedicalSupply.has(id) or CoastalDepot.has(id) or Sorting.has(id)
static func _aux_row(id:String)->Array:return AUX_STORES[id] if AUX_STORES.has(id) else LiquidReservoir.storage_row(id) if LiquidReservoir.has(id) else MineralHaul.storage_row(id) if MineralHaul.has(id) else MedicalSupply.row(id) if MedicalSupply.has(id) else CoastalDepot.row(id) if CoastalDepot.has(id) else Sorting.row(id) if Sorting.has(id) else ExpandedStores.row(id)
static func aux_matches(d:Dictionary)->bool:
	var id:String=str(d.get("id",""))
	if not aux_has(id):return false
	var r:Array=_aux_row(id)
	return d.get("name")==r[0] and d.get("role")=="exterior" and d.get("era")==r[1] and d.get("site_width_m")==r[2] and d.get("site_depth_m")==r[3] and d.get("site_rule")=="drained" and Exteriors.matches(d)
static func aux_capacity(id:String)->int:return int(_aux_row(id)[4]) if aux_has(id) else 0
static func aux_lot(id:String)->int:return int(_aux_row(id)[5]) if aux_has(id) else 0
static func aux_label(id:String)->String:return str(_aux_row(id)[0]) if aux_has(id) else ""
static func aux_resources(id:String)->Array:return _aux_row(id)[6].duplicate() if aux_has(id) else []
static func aux_allows(id:String,resource:String)->bool:return aux_has(id) and resource in _aux_row(id)[6]
static func aux_notes(id:String)->String:return str(_aux_row(id)[7]) if aux_has(id) else ""
## UI search aliases only. Actual availability and research are still
## determined by the existing construction and research owners.
const STORAGE_SEARCH_ALIASES:={
		"BLD-930001":"stockpile open storage yard dry storage starter warehouse alternative",
		"BLD-930002":"starter marketplace barter distribution communal market provisions",
		"BLD-000021":"storage basket cache starter stock",
		"BLD-000022":"underground storage pit dry goods",
		"BLD-000023":"enclosed jar storehouse storage",
		"BLD-000024":"grain storage granary storehouse",
		CELLAR:"root cellar vegetable storage tuber storage",
		"BLD-000027":"communal grain storage granary",
		ID:"enclosed warehouse dry storage depot logistics"
}
static func search_aliases(id:String)->String:return "storage owned stock freight fodder fuel reeds" if aux_has(id) else STORAGE_SEARCH_ALIASES.get(id,"")


static func has(id:String)->bool:return id==ID

static func definition(id:String)->Dictionary:
	if id!=ID:return {}
	# Nominal authored 15×10; actual R0 extent x±7.5, z[-5.16965,6.525].
	# Reserve the full centered overhang with 13.1m site depth (14 tiles).
	return {"id":ID,"name":"Early Trade Warehouse","era":"Classical","role":"storage","capacity":5000,"width_m":15.0,"depth_m":10.0,"site_width_m":15.0,"site_depth_m":13.1,"max_slope_deg":5.0,"site_rule":"drained","wear_per_day":5,"techs":["stone_tools","wood.basic","masonry","fired_ceramics"],"stages":[{"name":"Warehouse footings","labor_hours":160,"materials":{"cut_limestone_block":32,"river_gravel":24}},{"name":"Loading hall and walls","labor_hours":360,"materials":{"fired_brick":100,"oak_log":90,"lime_mortar":28}},{"name":"Roof and cargo racks","labor_hours":240,"materials":{"oak_log":60,"roof_tile":60}}],"maintenance":{"oak_log":8,"roof_tile":4},"workstation_tags":[],"notes":"Reserve owned dry cargo in a local 5,000-unit warehouse; retrieving a lot returns its exact quantity to available stock. No trade income or automatic stock grants.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_storage":true,"source":"assets/qa/storage_preservation_003_manifest.json"}

static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array:return {}
	for row in base.records:
		if row.get("id")==ID:return base.duplicate(true) if row==definition(ID) else {}
	var out:=base.duplicate(true)
	if not out.has("compatible_prefix_counts"):out["compatible_prefix_counts"]=[]
	out.compatible_prefix_counts.append(out.records.size())
	out.records.append(definition(ID))
	return out

static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	return {"name":d.name,"category":"Building exterior","description":"Classical logistics warehouse, capacity 5,000 abstract stock units, 15×10 m nominal, 15×13.1 m reserved overhang.","use":str(d.notes).replace("No trade income or automatic stock grants.","No automatic income or stock grants.")+" The same finite external goods merchant offers the 17 baseline resources plus researched finite metal and equipment imports at this completed Classical warehouse; retrieve held lots into available inventory before selling. Completed warehouses also support local whole-lot cargo within 160 m, using paid carriers assembled at loading depots and actual named worker shifts. Optional replenishment requires an idle carrier at source; no automatic empty returns or regional freight from this warehouse.","find":"Level drained land; keep the loading-area footprint clear.","acquire":"Complete the appropriate research and construction materials, then deposit and retrieve actual owned cargo.","status":"Original exterior GLB preserved; compact measured-footprint runtime exterior and finite local storage and explicit shared finite material trading implemented.","era":d.era,"source":"assets/qa/storage_preservation_003_manifest.json"}

static func mesh(id:String)->ArrayMesh:
	if id!=ID:return null
	if _warehouse_mesh!=null:return _warehouse_mesh
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var darkwood=Color("#644631");var wood=Color("#956f48");var masonry=Color("#b9a38a");var tile=Color("#8d4c37")
	Geometry._box(st,Vector3(-7.5,0,-5.0),Vector3(7.5,.24,6.5),masonry)
	Geometry._box(st,Vector3(-7.25,.24,-4.8),Vector3(7.25,3.3,4.05),wood)
	Geometry._box(st,Vector3(-7.5,3.3,-5.05),Vector3(7.5,3.85,4.35),tile)
	Geometry._box(st,Vector3(-6.75,3.85,-4.45),Vector3(6.75,4.2,3.75),tile.lightened(.08))
	# Front loading apron and multiple visible bay doors.
	for x in [-4.5,0.,4.5]:
		Geometry._box(st,Vector3(x-1.5,.25,4.05),Vector3(x+1.5,2.9,4.18),darkwood)
		Geometry._box(st,Vector3(x-.035,.25,4.18),Vector3(x+.035,2.9,4.22),masonry)
	for x in [-6.7,-2.25,2.25,6.7]:
		Geometry._box(st,Vector3(x-.17,.25,4.1),Vector3(x+.17,3.45,4.42),darkwood)
	Geometry._box(st,Vector3(-6.55,.24,5.1),Vector3(-5.2,1.15,6.2),wood)
	Geometry._box(st,Vector3(5.15,.24,5.1),Vector3(6.55,1.15,6.2),wood)
	st.generate_normals()
	var material:=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true;material.roughness=.92
	st.set_material(material);_warehouse_mesh=st.commit();return _warehouse_mesh
