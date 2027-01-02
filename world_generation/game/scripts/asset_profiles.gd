class_name OriginFallAssetProfiles
extends RefCounted
## Read-only visual catalog. A definition ID is not an instance or ownership ID.
## Load at most three group_ids; do not eagerly load all art or metadata.
const DistrictThermal=preload("res://game/scripts/city_thermal_service.gd")
const WeatherRefuge=preload("res://game/scripts/city_weather_refuge.gd")
const ThermalClothing=preload("res://game/scripts/city_thermal_clothing.gd")
const Connections=preload("res://game/scripts/asset_connections.gd")
const Civic=preload("res://game/scripts/civic_catalog.gd")
const SafetyBuildings=preload("res://game/scripts/city_safety_buildings.gd")
const ExtraHousing=preload("res://game/scripts/city_housing_expansion.gd")
const CivicVariants=preload("res://game/scripts/city_civic_variant_catalog.gd")
const SpecialStorage=preload("res://game/scripts/city_specialized_storage.gd")
const HaulCatalog=preload("res://game/scripts/city_haul_catalog.gd")
const RecipeVariants=preload("res://game/scripts/city_recipe_variants.gd")
const RawWaterCatalog=preload("res://game/scripts/city_raw_water_catalog.gd")
const OilExtras=preload("res://game/scripts/city_oil_fixture_extras.gd")
const SolarLight=preload("res://game/scripts/city_solar_streetlight_catalog.gd")
const Lights=preload("res://game/scripts/city_outdoor_lighting_catalog.gd")
const HygieneCatalog=preload("res://game/scripts/city_hygiene_catalog.gd")
const ResearchSupport=preload("res://game/scripts/city_research_support_catalog.gd")
const PracticalSchool=preload("res://game/scripts/city_practical_school_catalog.gd")
const Forage=preload("res://game/scripts/city_forage_worksite_aliases.gd")
const SurfaceCatalog=preload("res://game/scripts/city_surface_worksite_catalog.gd")
const MetalWorks=preload("res://game/scripts/city_commissioned_metal_stock.gd")
const Census=preload("res://game/scripts/city_census_office.gd")
const Grain=preload("res://game/scripts/city_grain_elevator.gd")
const Segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
const Glass=preload("res://game/scripts/city_glass_workshop.gd")
const WoodTool=preload("res://game/scripts/city_wood_tool_workshop.gd")
const WoodTub=preload("res://game/scripts/city_wood_tub_workshop.gd")
const Cobbler=preload("res://game/scripts/city_cobbler_workshop.gd")
const Reserve=preload("res://game/scripts/city_manual_reserve_depot.gd")
const SeedBank=preload("res://game/scripts/city_seed_bank.gd")
const StarterMarket=preload("res://game/scripts/city_starter_market.gd")
const SnackCatalog=preload("res://game/scripts/city_snack_market_catalog.gd")
const MasonryCatalog=preload("res://game/scripts/city_masonry_workshop_catalog.gd")
const PortableCatalog=preload("res://game/scripts/city_portable_shelter_catalog.gd")
const CommissionedPower=preload("res://game/scripts/city_commissioned_power.gd")
const MaterialTrade=preload("res://game/scripts/city_player_material_trade.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const Memorial=preload("res://game/scripts/city_memorial_ground.gd")
const PreventiveCare=preload("res://game/scripts/city_preventive_care.gd")
const TargetedCare=preload("res://game/scripts/city_targeted_care.gd")
const Ranger=preload("res://game/scripts/city_forest_ranger.gd")
const NoticeBoard=preload("res://game/scripts/city_public_notice_board.gd")
const Winnowing=preload("res://game/scripts/city_winnowing_yard.gd")
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")
const OrchardModules=preload("res://game/scripts/city_orchard_module_aliases.gd")
const FieldAliases=preload("res://game/scripts/city_crop_field_aliases.gd")
const ManualWorkshops=preload("res://game/scripts/city_manual_workshop_variants.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const YardPlots=preload("res://game/scripts/livestock_plot_catalog.gd")
const StorageBuildings=preload("res://game/scripts/city_storage_catalog.gd")
const TrainingBuildings=preload("res://game/scripts/city_training_buildings.gd")
const EarlyWorkplaces=preload("res://game/scripts/early_workplace_catalog.gd")
const RiverWorkplace=preload("res://game/scripts/river_workplace_catalog.gd")
const Footpath=preload("res://game/scripts/pedestrian_path_catalog.gd")
const PaidMetallurgy=preload("res://game/scripts/city_paid_metallurgy.gd")
const PaidKiln=preload("res://game/scripts/city_paid_kiln.gd")
const RecipeReferenceStatus=preload("res://game/scripts/recipe_reference_status.gd")
const BASE = "res://game/data/asset_profiles/"
const CACHE_LIMIT := 3
const AnimalEcology=preload("res://game/scripts/animal_ecology.gd")
const LooseSource=preload("res://game/scripts/loose_sources.gd")
const BindingCatalog=preload("res://game/scripts/gather_binding_catalog.gd")
var _cache:Dictionary={}
var _order:Array[String]=[]
var _index:Dictionary={}
var production_catalog
var construction_catalog:
	set(value):
		construction_catalog=value
		_connections.bind(value,production_catalog,_connection_world,_connection_ecology,_connection_production)
var _connections:=Connections.new()
var _connection_world
var _connection_ecology
var _connection_production
var _gather_bindings:Dictionary={}
var _reference_index:Array=[]
var _reference_index_loaded:=false

func _init(catalog=null)->void:
	production_catalog=catalog
	var parsed=JSON.parse_string(FileAccess.get_file_as_string(BASE+"index.json"))
	if parsed is Dictionary and parsed.get("schema")==1:_index=parsed
	# Static catalog links describe possible newer-world stock, never
	# authorization; the world-specific owner gates the actual mapping.
	var gathered:Dictionary=BindingCatalog.for_revision(BindingCatalog.LATEST_REVISION)
	if gathered.is_empty():gathered=BindingCatalog.for_revision(0)
	_gather_bindings=gathered.get("profiles",{})

func _group(group_id:String)->Dictionary:
	if not _index.get("counts",{}).has(group_id):return {}
	if _cache.has(group_id):
		_order.erase(group_id);_order.append(group_id);return _cache[group_id]
	var p=BASE+group_id+".json"
	if not FileAccess.file_exists(p):return {}
	var doc=JSON.parse_string(FileAccess.get_file_as_string(p))
	if not doc is Dictionary or doc.get("schema")!=1 or not doc.get("records") is Dictionary:return {}
	if doc.records.size()!=int(_index.counts[group_id]):return {}
	while _order.size()>=CACHE_LIMIT:_cache.erase(_order.pop_front())
	_cache[group_id]=doc.records;_order.append(group_id)
	return doc.records

func bind_gameplay_scope(world,ecology,production)->void:
	_connection_world=world;_connection_ecology=ecology;_connection_production=production
	_connections.bind(construction_catalog,production_catalog,world,ecology,production)

func connection_kind(id:String)->String:
	_connections.bind(construction_catalog,production_catalog,_connection_world,_connection_ecology,_connection_production)
	if not _connections._loaded:_connections.load_index(reference_rows())
	return _connections.kind(id)

## One bounded classification pass for a guide page/filter. The actual
## owner remains the only construction, harvest and stock authority.
func reference_connection_kinds()->Dictionary:
	_connections.bind(construction_catalog,production_catalog,_connection_world,_connection_ecology,_connection_production)
	var rows:=reference_rows()
	if not _connections._loaded:_connections.load_index(rows)
	var kinds:Dictionary={}
	for row in rows:kinds[str(row[0])]=_connections.kind(str(row[0]))
	return kinds

func connection_counts()->Dictionary:
	_connections.bind(construction_catalog,production_catalog,_connection_world,_connection_ecology,_connection_production)
	if not _connections._loaded:_connections.load_index(reference_rows())
	return _connections.counts()

func counts()->Dictionary:
	return _index.duplicate(true)

func cache_count()->int:
	return _cache.size()

func definition(asset_id:String)->Dictionary:
	# Namespace is validated against the immutable manifest, so no arbitrary file path.
	if asset_id.length()>40:return {}
	if Grain.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and Grain.matches(construction_catalog.definition(asset_id)):return Grain.profile(asset_id)
	if Segmented.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and Segmented.supported(construction_catalog,construction_catalog.definition(asset_id)):return Segmented.profile(asset_id)
	if Cobbler.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and Cobbler.matches(construction_catalog.definition(asset_id)):return Cobbler.profile(asset_id)
	if WoodTub.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and WoodTub.matches(construction_catalog.definition(asset_id)):return WoodTub.profile(asset_id)
	if WoodTool.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and WoodTool.matches(construction_catalog.definition(asset_id)):return WoodTool.profile(asset_id)
	if Glass.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and Glass.matches(construction_catalog.definition(asset_id)):return Glass.profile(asset_id)
	if Reserve.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and Reserve.matches(construction_catalog.definition(asset_id)):return Reserve.profile(asset_id)
	if SeedBank.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and SeedBank.matches(construction_catalog.definition(asset_id)):return SeedBank.profile(asset_id)
	if Census.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and Census.matches(construction_catalog.definition(asset_id)):return Census.profile(asset_id)
	if MetalWorks.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==MetalWorks.definition(asset_id):return MetalWorks.profile(asset_id)
	if StarterMarket.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==StarterMarket.definition(asset_id):return StarterMarket.profile(asset_id)
	if SafetyBuildings.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==SafetyBuildings.definition(asset_id):return SafetyBuildings.profile(asset_id)
	if TrainingBuildings.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==TrainingBuildings.definition(asset_id):return TrainingBuildings.profile(asset_id)
	if YardPlots.is_storage_yard(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==YardPlots.base_definition(asset_id):
		return {"name":"Open dry storage yard","category":"Storage plot","description":"Drag a 2–50 tile rectangle on drained land. Four units per square metre; completed construction only.","use":"Reserve and retrieve owned durable stone and timber. Completed yards support compatible whole-lot local cargo within 160 m via a paid carrier and actual named shifts. Opt-in replenishment needs a carrier already at source; no empty return, regional freight, fresh food, water or free stock.","find":"Select Stores, survey level dry terrain near the settlement.","acquire":"Paid branches, river pebbles and construction labor scale with size.","status":"Playable procedural gameplay definition; no additional authored visual asset.","era":"Stone Age","source":"Starter raised-basket storage policy BLD-000021; separate open-yard gameplay variant."}
	if StorageBuildings.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==StorageBuildings.definition(asset_id):return StorageBuildings.profile(asset_id)
	if Industry.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==Industry.definition(asset_id):return Industry.profile(asset_id)
	if ExtraHousing.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==ExtraHousing.definition(asset_id):return ExtraHousing.profile(asset_id)
	if CivicVariants.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==CivicVariants.definition(asset_id):return CivicVariants.profile(asset_id)
	if SpecialStorage.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==SpecialStorage.definition(asset_id):return SpecialStorage.profile(asset_id)
	if HaulCatalog.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==HaulCatalog.definition(asset_id):return HaulCatalog.profile(asset_id)
	if RecipeVariants.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==RecipeVariants.definition(asset_id):return RecipeVariants.profile(asset_id)
	if RawWaterCatalog.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==RawWaterCatalog.definition(asset_id):return RawWaterCatalog.profile(asset_id)
	if PortableCatalog.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==PortableCatalog.definition(asset_id):return PortableCatalog.profile(asset_id)
	if MasonryCatalog.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==MasonryCatalog.definition(asset_id):return MasonryCatalog.profile(asset_id)
	if SnackCatalog.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==SnackCatalog.definition(asset_id):return SnackCatalog.profile(asset_id)
	if SurfaceCatalog.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==SurfaceCatalog.definition(asset_id):return SurfaceCatalog.profile(asset_id)
	if PracticalSchool.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==PracticalSchool.definition(asset_id):return PracticalSchool.profile(asset_id)
	if HygieneCatalog.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==HygieneCatalog.definition(asset_id):return HygieneCatalog.profile(asset_id)
	if Lights.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==Lights.definition(asset_id):return Lights.profile(asset_id)
	if asset_id in HaulCatalog.VEHICLES and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(HaulCatalog.LOADING)==HaulCatalog.definition(HaulCatalog.LOADING):return HaulCatalog.vehicle_profile(asset_id)
	# Gameplay-only definition, not a primary art entry or search-index count.
	if Footpath.Paved.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==Footpath.Paved.definition(asset_id):return Footpath.Paved.profile(asset_id)
	if asset_id==Footpath.ID:
		return Footpath.profile() if is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==Footpath.definition() else {}
	if asset_id==Footpath.ROAD_ID and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and construction_catalog.definition(asset_id)==Footpath.road_definition():
		return Footpath.road_profile()
	var group_id=asset_id.get_slice("-",0)
	if group_id in _index.get("sharded_namespaces",[]):
		var number:=asset_id.get_slice("-",1)
		if not number.is_valid_int() or int(number)<0:return {}
		group_id+="_"+str(int(number)/int(_index.get("shard_size",128)))
	var row:Dictionary=_group(group_id).get(asset_id,{})
	var result:=row.duplicate(true)
	var road_blueprint:=Footpath.Paved.blueprint(asset_id)
	if not result.is_empty() and not road_blueprint.is_empty() and is_instance_valid(construction_catalog) and construction_catalog.definition(road_blueprint)==Footpath.Paved.definition(road_blueprint):
		result["functional_blueprint_id"]=road_blueprint
		result["use"]=str(result.get("use",""))+" New paid functional terrain-following road blueprint: "+road_blueprint+". This original historical exterior remains reference-only."
	if not result.is_empty() and is_instance_valid(construction_catalog) and RawWaterCatalog.ManualReceivers.supported(construction_catalog,construction_catalog.definition(asset_id)):
		var receiver:Dictionary=construction_catalog.definition(asset_id)
		result["profile_construction_scope"]="staged_construction"
		result["description"]="Exact original archived receiver identity; historical paid %d × %d m schematic site; capacity %d abstract stock units."%[int(receiver.site_width_m),int(receiver.site_depth_m),RawWaterCatalog.ManualReceivers.capacity(asset_id)]
		result["use"]=RawWaterCatalog.ManualReceivers.NOTES
		result["find"]="Complete the original drained site within 160 m of a rainwater catchment; actual liquid source stock and dry local route required."
		result["acquire"]="Unlock the original research family and pay all construction stages with owned materials and labor. Transfer only already captured basin rainwater."
		result["status"]="Actual finite raw rainwater custody only. Existing schematic exterior and build preview retained; original asset remains archived."
	if not result.is_empty() and asset_id==RawWaterCatalog.TIMBER_ID and is_instance_valid(construction_catalog) and RawWaterCatalog.timber_supported(construction_catalog,construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["description"]="Original authored elevated timber tank exterior, 1.43 × 1.395 m within the historical paid 6 × 6 m reservation. Capacity 16 abstract game units (not measured hydraulic volume)."
		result["use"]=RawWaterCatalog.TIMBER_NOTES
		result["find"]="Complete the original drained site within 160 m of a rainwater catchment; actual liquid source stock and dry local route required."
		result["acquire"]="Unlock the original Neolithic water research family and complete all three existing stages with owned materials and labor. Transfer only already captured basin rainwater."
		var raster:="res://game/ui/"+"developer_card_%s.webp"%asset_id
		var card_scope:="Exact authored R0 build card." if ResourceLoader.exists(raster,"Texture2D") else "Schematic water-card fallback."
		result["status"]="Developer V2 only; exact original tank exterior, finite raw rainwater custody. "+card_scope+" Compact V1 uses reference-only design."
	if not result.is_empty() and asset_id==ExtraHousing.AUX_HOUSE and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and ExtraHousing.aux_matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["description"]="Original authored Small Farmhouse exterior within the historical paid 10 × 8 m reservation; five resident shelter beds."
		result["use"]="Completed operational dry shelter for up to five actual residents. Ordinary housing allocation and upkeep apply; no automatic farming, food, heating or construction income."
		result["find"]="Complete the original drained site within the normal settlement shelter radius."
		result["acquire"]="Unlock the original Neolithic research family and complete all three existing stages with owned construction materials and labor."
		result["status"]="Verified conditional five-bed housing; original archived art and historical compact site preview unchanged."
	if not result.is_empty() and StorageBuildings.aux_has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and StorageBuildings.aux_matches(construction_catalog.definition(asset_id)):
		var actual:Dictionary=construction_catalog.definition(asset_id)
		result["profile_construction_scope"]="staged_construction"
		result["description"]="Original archived exterior identity; historical compact paid %d × %d m site preview; capacity %d abstract stock units (%d units per lot)."%[int(actual.site_width_m),int(actual.site_depth_m),StorageBuildings.aux_capacity(asset_id),StorageBuildings.aux_lot(asset_id)]
		var approved:=PackedStringArray()
		for resource in StorageBuildings.aux_resources(asset_id):
			approved.append(production_catalog.resource_name(resource)+" ("+resource+")" if production_catalog!=null and production_catalog.has_resource(resource) else resource)
		result["use"]=StorageBuildings.aux_notes(asset_id)+" Reserve owned approved goods and retrieve the exact lot. Approved: "+", ".join(approved)+"."
		result["find"]="Complete the original drained site; select within 160 m of the store. No aquatic siting."
		result["acquire"]="Unlock the existing research gate and complete the original stages with owned construction materials and labor, then deposit actually owned stock."
		result["status"]="Finite stock custody implemented; original archived art and historical compact site preview unchanged."
		if StorageBuildings.aux_authored(asset_id):
			result["description"]="Original authored shop exterior and existing gallery card; historical paid %d × %d m site reservation; capacity %d abstract stock units (%d units per lot)."%[int(actual.site_width_m),int(actual.site_depth_m),StorageBuildings.aux_capacity(asset_id),StorageBuildings.aux_lot(asset_id)]
			result["status"]="Actual original R0/R1/R2 exterior and finite owned-stock custody implemented; historical construction costs, research and reservation unchanged."
	if not result.is_empty() and asset_id==StorageBuildings.CELLAR and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and StorageBuildings.cellar_matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["description"]="Original authored cellar exterior, approximately 4.9 × 3.76 m within the historical paid 10 × 8 m reservation. Holds 300 abstract stock units, not kilograms."
		result["use"]="Finite local custody for harvested roots and tubers (300 abstract stock units, 50 units per lot). Store or retrieve actual owned potato, carrot, turnip, beetroot, parsnip, radish, onion, garlic, cassava root, sweet potato tuber, yam tuber or taro corm. No temperature preservation, spoilage suppression or free inventory."
		result["find"]="Complete the original reserved drained site. A cellar holds only approved stocks; grains, meat, seeds and water require other specific stores."
		result["acquire"]="Unlock the original Neolithic Industry family, pay the existing three construction stages, then deposit genuine harvested root crops."
		result["status"]="Verified original authored cellar exterior within unchanged 10 × 8 m paid reservation; finite owned crop storage implemented."
	if not result.is_empty() and asset_id in CommissionedPower.TYPES and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and CommissionedPower.supported(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]=CommissionedPower.equipment_description(asset_id)
		result["acquire"]="Research actual Modern electrical family and the original site gate, fund and complete all three original paid structures, buy limited external components with earned OriginCoin, then confirm exact commissioning in the transformer project panel."
		result["status"]="Conditional one-feeder service; no output from the generic shell or any lab instrumentation."
	if not result.is_empty() and MaterialTrade.LocalVariants.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and MaterialTrade.LocalVariants.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]=MaterialTrade.LocalVariants.notes(asset_id)
		result["find"]="Original paid 10 × 8 m drained site. River house designs need an actual dry approach to real river water; not a boat terminal." if MaterialTrade.LocalVariants.riverside(asset_id) else "Original paid 10 × 8 m drained physical commodity counter." if asset_id==MaterialTrade.LocalVariants.EXCHANGE else "Original paid 10 × 8 m drained community barter site."
		result["acquire"]="Research the original Neolithic Industry family, complete actual paid construction, then use the explicit merchant exchange."
		result["status"]="Conditional playable shared merchant trade; finite purchased stock, no auto-generated income or foreign voyage."
	if not result.is_empty() and asset_id==MaterialTrade.ID and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and MaterialTrade.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["description"]="Original authored building-materials supply yard, 11.65 × 9.85 m geometry within the unchanged paid 13 × 11 m reservation."
		result["use"]="Before currency research, exchange exact whole owned goods for finite merchant goods using value-matched barter; no OriginCoin. After currency research, confirmed purchases and sales use the same shared merchant stock: 17 ordinary materials, fuel, crafted goods and wild apples plus researched finite metal and electrical equipment imports. Twelve ordinary types start with zero merchant stock and only player exchanges supply them. No tax, passive income, automatic sale or restock."
		result["find"]="Completed researched yard on eligible drained ground. Select within 120 m: pre-currency barter, then OriginCoin trade after currency research."
		result["acquire"]="Pay the three historical construction stages and research Neolithic Industry for barter. Research OriginCoin to switch to paid trades; only actual confirmed sales earn player credits."
		result["status"]="Finite player barter and currency goods trading implemented; no global NPC civilizations, merchant circulation or automatic income."
	if not result.is_empty() and asset_id in ["PBL-000179","PBL-000180"] and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and Exteriors.matches(construction_catalog.definition(asset_id)):
		result=result.duplicate(true);result["profile_construction_scope"]="staged_construction";result["use"]="Completed local wastewater route endpoint: connect in Plan to the researched bathhouse and other endpoint using owned ceramic pipe. Finite paid-wash accounting, no stock output or drinking water.";result["status"]="Conditional playable service endpoint; requires a complete installed route. Only installed endpoints of a fully drained, retired route may be demolished; ordinary researched stage salvage only."
	if not result.is_empty() and asset_id==NoticeBoard.ForestSurvey.ID and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and NoticeBoard.ForestSurvey.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]=NoticeBoard.ForestSurvey.notes()
		result["find"]="Complete the original researched hut and inspect nearby materialized woodland."
		result["acquire"]="Pay original materials and labor; unlock original construction research."
		result["status"]="Actual read-only forest source survey; no harvesting, replanting or patrol."
	if not result.is_empty() and OilExtras.has(asset_id) and is_instance_valid(construction_catalog) and OilExtras.matches(construction_catalog.definition(asset_id),construction_catalog):
		result["profile_construction_scope"]="staged_construction";result["use"]=OilExtras.notes(asset_id)
		result["find"]="Dedicated drained historical site, not a wall-mounted or handheld lamp."
		result["acquire"]="Complete original construction, then "+("Neolithic outdoor fire lighting" if asset_id==OilExtras.FAT_ID else "Bronze outdoor oil lighting")+" research and owned installation parts: "+str(OilExtras.bill(asset_id))
		result["status"]="Exact original authored night fixture, daily owned "+OilExtras.fuel(asset_id).replace("_"," ")+", no automatic heat or service."
	if not result.is_empty() and SolarLight.has(asset_id) and is_instance_valid(construction_catalog) and SolarLight.matches(construction_catalog.definition(asset_id),construction_catalog):
		result["profile_construction_scope"]="staged_construction"
		result["use"]=SolarLight.NOTES
		result["find"]="Original drained Modern street site; select within 160m to commission or retire."
		result["acquire"]="Unlock Modern Industry, complete the original finite building stages, then pay the four distinct owned hardware parts."
		result["status"]="Original authored off/lit mobile geometry; paid weather-driven local battery only, no grid."
	if not result.is_empty() and asset_id==DistrictThermal.DISTRICT and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and DistrictThermal.district_matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]=DistrictThermal.spec(asset_id).technology
		result["find"]="Complete the original 10 × 8 m site. Real heat/cooling only within 64 m after Modern Energy research."
		result["acquire"]="Pay the original three material and labor stages, then unlock Modern Energy. Finite firewood or rainwater is needed each active day."
		result["status"]="Actual local daily thermal relief, dry-air evaporative cooling only. Drinking priority, no refrigerant/electric AC, not a pipe network."
	if not result.is_empty() and asset_id==WeatherRefuge.ID and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and WeatherRefuge.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]=WeatherRefuge.notes()
		result["find"]="Paid and maintained covered site within 160m of camp; must remain on dry ground."
		result["acquire"]="Complete original ordered research, all finite construction materials and real crew hours."
		result["status"]="Actual temporary thermal weather refuge for idle homeless residents; no permanent housing capacity or earthquake protection."
	if not result.is_empty() and asset_id==Ranger.ID and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and Ranger.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]=Ranger.notes()
		result["find"]="Complete and maintain the original researched outpost within 160 m of the settlement."
		result["acquire"]="Pay original construction bill and acquire Watch research before staffed forestry duty."
		result["status"]="Actual local named forestry watch and selective-felling protection; no crime or resource bonus."
	if not result.is_empty() and asset_id==NoticeBoard.ID and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and NoticeBoard.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["description"]="Original authored public information board, 3 × 1.8 m exterior within the historical paid 10 × 8 m site."
		result["use"]="Read actual settlement notices, current work requests, trade balance and nearby cargo. Bounded read-only civic information; no new jobs, trade, money or citizen bonuses."
		result["find"]="Complete a researched board on the original drained site; select it within 120 m to read."
		result["acquire"]="Unlock the original Neolithic Industry family and complete its existing three paid construction stages."
		result["status"]="Verified authored board and civic-information interaction; no additional economic simulation."
	if not result.is_empty() and asset_id==Memorial.ID and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and Memorial.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]=Memorial.notes(construction_catalog.definition(asset_id))
		result["find"]="Complete and maintain the original site within 160 m of the settlement."
		result["acquire"]="Original research, paid construction and finite stone/branch stock for each genuine burial."
		result["status"]="Actual deceased citizen memorials and one-time family wellbeing support."
	if not result.is_empty() and asset_id in PreventiveCare.IDS and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and PreventiveCare.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]=PreventiveCare.notes(asset_id)
		result["find"]="Complete and maintain the original site within 160 m of the settlement."
		result["acquire"]="Pay original researched construction materials and labor; acquire the medicine tier and finite rainwater."
		result["status"]="Paid preventive wash visits reduce actual abstract exposure, no medical cure."
	if not result.is_empty() and asset_id in TargetedCare.IDS and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and TargetedCare.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]=TargetedCare.notes(asset_id)
		result["find"]="Complete and maintain the original site within 160 m of the settlement."
		result["acquire"]="Pay original researched construction materials and labor; acquire the exact medicine tier and operating supplies."
		result["status"]="Paid named targeted wellbeing services, not real medical treatment."
	if not result.is_empty() and not NoticeBoard.PublicServices.spec(asset_id).is_empty() and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and NoticeBoard.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]=NoticeBoard.PublicServices.notes(asset_id)
		result["find"]="Complete and maintain the original researched paid exterior; select within 120 m."
		result["acquire"]="Unlock the original era and construction research; pay existing materials and labor."
		result["status"]="Operational local planning reports from actual owners. No other service effect."
	if not result.is_empty() and NoticeBoard.health_has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and NoticeBoard.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]=NoticeBoard.health_description(asset_id)
		result["find"]="Complete and maintain the originally paid medical information site; select within 120 m."
		result["acquire"]="Unlock Advanced Medicine and the original site era; pay existing construction materials and labor."
		result["status"]="Operational read-only surveillance on the historical exterior, not specialty diagnosis."
	if not result.is_empty() and asset_id in NoticeBoard.INFORMATION_OFFICES and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and NoticeBoard.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]="Read actual settlement notices, current job requests, trade balance and nearby cargo. A local civic information terminal only; no automated administration, specialized service, additional employment or passive income."
		result["find"]="Complete and maintain the original researched paid exterior; select it within 120 m to read."
		result["acquire"]="Unlock the original construction research and era, then complete the existing paid stages."
		result["status"]="Verified civic information interaction on the retained simplified exterior; no additional administrative simulation."
	if not result.is_empty() and ManualWorkshops.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and ManualWorkshops.matches(construction_catalog.definition(asset_id)):
		var actual:Dictionary=construction_catalog.definition(asset_id)
		result["profile_construction_scope"]="staged_construction"
		result["description"]="Original archived exterior identity; historical compact paid %d × %d m strategy preview, with actual selected manual recipes."%[int(actual.site_width_m),int(actual.site_depth_m)]
		result["use"]=ManualWorkshops.notes(asset_id)
		result["find"]="Complete the original drained reservation; supply exact owned inputs, the existing recipe method and available named craftsman shifts."
		result["acquire"]="Original research family "+ManualWorkshops.gate(asset_id)+", paid stages with owned materials and labor, then the independently researched selected recipe."
		result["status"]="Actual finite named-worker workshop; original authored geometry remains archived, paid historical construction unchanged."
	if not result.is_empty() and Tailor.has(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and Tailor.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["description"]="Original authored tailor workshop exterior, approximately 4.8 × 4.43 m, within unchanged 10 × 8 tile reservation."
		result["use"]=Tailor.NOTES
		result["find"]="Complete the original drained site; exact actual owned linen cloth and flax yarn, existing weaving knowledge and available craftsman shifts are required."
		result["acquire"]="Unlock original Neolithic Industry, supply the three paid stages with owned construction materials and labor, then choose one exact manual garment recipe."
		result["status"]="Verified original authored R0/R1/R2 exterior and finite named-worker production. Historical paid construction unchanged."
	if not result.is_empty() and asset_id==Winnowing.ID and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled() and Winnowing.matches(construction_catalog.definition(asset_id)):
		result["profile_construction_scope"]="staged_construction"
		result["use"]="Manual cleaning for exact owned bread, durum, einkorn and emmer wheat. Paid elapsed labor produces grain and bran only; straw is credited once by the separate crop-harvest owner, never here. No powered equipment."
		result["find"]="Build the original reserved dry/drained yard near accessible fields; actual raw wheat and trained willing labor are needed."
		result["acquire"]="Complete the existing three-stage paid yard and original Neolithic Industry research; own grain and the existing food.mill method, then select the exact manual job."
		result["status"]="Verified authored 9.05 × 7.85 m exterior within the unchanged 13 × 11 m paid reservation; bounded actual post-harvest production."
	if not result.is_empty() and asset_id==HygieneCatalog.LATRINE and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled():
		var latrine:Dictionary=construction_catalog.definition(asset_id)
		if latrine.get("role")=="sanitation" and latrine.get("pack_file")=="Settlement_Infrastructure_004.glb":
			result["profile_construction_scope"]="staged_construction"
			result["use"]="Voluntary abstract latrine and handwashing visits: up to %d per game day, one willing named service worker and one actual owned raw rainwater unit per visit; finite pit closes after %d visits. No free reopening, sewage treatment, clinical treatment or potable-water guarantee."%[HygieneCatalog.LATRINE_DAILY,HygieneCatalog.LATRINE_CAPACITY]
			result["find"]="Verified dry, non-flooded ground within 160 m of camp and separated from surface freshwater and built water facilities. Game separation only; groundwater flow is not modeled."
			result["acquire"]="Complete the original paid Neolithic latrine after its existing research gate and maintain the structure. Pit filling is tracked separately and repairs do not empty it."
			result["status"]="Actual limited staffed sanitation and handwashing; permanently closed when its finite game pit is full."
	if not result.is_empty() and PaidMetallurgy.has(asset_id) and is_instance_valid(construction_catalog) and production_catalog!=null:
		var foundry:Dictionary=construction_catalog.definition(asset_id)
		if PaidMetallurgy.recipe_ids(asset_id).all(func(rid):return PaidMetallurgy.accepts(foundry,production_catalog.recipe(rid),construction_catalog.tile_placement_enabled())):
			result["profile_construction_scope"]="staged_construction"
			result["use"]=PaidMetallurgy.notes(asset_id)
			if PaidMetallurgy.CivilianMaterials.has(asset_id):
				result["find"]="Complete the original material workshop on its verified terrain and paid research."
				result["acquire"]="Fund original stages and maintenance; supply exact owned recipe stock, labor and elapsed time."
				result["status"]="Actual paid manual material stock; original saved construction definition retained. No powered utilities."
			else:
				result["find"]="Complete the original foundry on suitable dry terrain after actual research."
				result["acquire"]="Fund original stages and maintenance. Supply exact owned metal stock, charcoal and fireclay before paying labor and time."
				result["status"]="Actual paid manual metal stock, original saved construction definition retained."
	if not result.is_empty() and PaidKiln.SPECS.has(asset_id) and is_instance_valid(construction_catalog) and production_catalog!=null:
		var kiln:Dictionary=construction_catalog.definition(asset_id)
		var recipe_id:String=PaidKiln.SPECS[asset_id][0]
		if PaidKiln.accepts(kiln,production_catalog.recipe(recipe_id),construction_catalog.tile_placement_enabled()):
			result["profile_construction_scope"]="staged_construction"
			result["use"]="Manual "+("ceramic pipe and fired brick (exact ball clay)" if asset_id=="BLD-000262" else recipe_id.replace("_"," "))+" production only. Exact finite owned clay and fuel, workers, time and loss are accounted for by the game ledger. General heat/process services and other recipes remain blocked."
			result["find"]="Complete this original kiln on verified dry terrain, after its actual Neolithic construction and research prerequisites."
			result["acquire"]="Fund the original stages, including finite fireclay, and maintain the building. Supply the exact owned recipe inputs before dispatching a worker."
			result["status"]="Actual paid manual kiln recipe; original exterior and saved construction definition retained."
	if not result.is_empty() and asset_id=="BLD-910009" and is_instance_valid(construction_catalog):
		var dispensary:Dictionary=construction_catalog.definition(asset_id)
		if dispensary.get("role")=="civic" and int(dispensary.get("capacity",0))==8:
			result["profile_construction_scope"]="staged_construction"
			result["use"]="Abstract supportive-care visits: up to four eligible citizens per operational day, one willing named care worker and one finite owned plantain leaf per visit. Modest wellbeing support only. No alchemy, spell production, diagnosis, treatment or magical effects are implemented."
			result["find"]="Complete the original dedicated dispensary after Medieval Intermediate Medicine research, on its verified dry site."
			result["acquire"]="Fund the exact original staged building and maintain it; staffing and owned supplies are required. The original dedicated exterior is preserved."
			result["status"]="Actual limited supportive-care owner; alchemy and magic remain unimplemented."
	if not result.is_empty() and asset_id==CivicVariants.BASE_MEETING and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled():
		var meeting:Dictionary=construction_catalog.definition(asset_id)
		if meeting.get("role")=="civic" and int(meeting.get("capacity",0))==20 and meeting.get("pack_file")=="Settlement_Infrastructure_004.glb":
			result["profile_construction_scope"]="staged_construction"
			result["use"]="Up to 20 voluntary local leisure visits per completed game day, subject to eligibility and the shared daily cap. Each visit provides modest wellbeing support. No governance, housing, research points or inventory production."
			result["find"]="Drained, clear, sufficiently level ground within 160 m of the settlement camp, after Neolithic civic research."
			result["acquire"]="Fund and complete the original three construction stages and maintain the shelter. Uses the original authored exterior."
			result["status"]="Actual completed civic service with named citizen visits; verified original paid construction."
	if not result.is_empty() and asset_id in Civic.IDS and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition"):
		var civic:Dictionary=construction_catalog.definition(asset_id)
		if civic.get("pack_file")==Civic.PACK:
			result["profile_construction_scope"]="staged_construction"
			result["use"]=civic.notes
			result["find"]="Choose drained ground with a slope of at most %d°."%civic.max_slope_deg
			result["acquire"]="Open Build → Services in the %s era. Supply each stage and assign a crew."%civic.era
			result["status"]="Construction and maintenance available. Range shows nearby homes."
	if not result.is_empty() and (Industry.is_specialized(asset_id) or asset_id in EarlyWorkplaces.IDS or asset_id in ["BLD-000118","BLD-000132",RiverWorkplace.ID]) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition"):
		var built:Dictionary=construction_catalog.definition(asset_id)
		if built.get("pack_file")==EarlyWorkplaces.PACK and built.get("site_rule")=="forest_edge":
			result["use"]="Dedicated manual branch and named timber processing into green firewood, plus willow repair-stock sorting. Raw stock must already be owned." if asset_id=="BLD-000121" else "Dedicated manual packing of owned dried forage and nuts into abstract ration stock, plus a seed-only recovery route from owned elderberry. No automatic gathering, planting or nutrition."
			result["find"]="Woodland or modeled nearby forest margin; drained, sufficiently level, surveyed clear footprint. Stone Age with existing stone-tool knowledge."
			result["acquire"]="Reserve the exact listed stage materials and perform ordinary manual construction before using its recipe station."
			result["status"]="Verified exterior and actual manual workplace binding; no automatic extraction, housing or storeroom capacity."
		elif asset_id=="BLD-000118" and built.get("pack_file")=="Plant_Processing_012.glb" and built.get("site_rule")=="drained":
			result["use"]="Actual dedicated manual reed sorting, fibre and thatch stock processing with exact other catalog fibres. Finite owned material, assigned manual labor and completed workplace required."
			result["find"]="Clear, sufficiently level dry ground; existing Stone Age stone-tools construction requirement."
			result["acquire"]="Complete the listed staged construction, then select an actual available recipe. No automatic stock, housing or local inventory is granted."
			result["status"]="Verified exterior and actual manual workplace binding; recipes require real materials and time."
		elif asset_id==RiverWorkplace.ID and built.get("pack_file")==RiverWorkplace.PACK and built.get("site_rule")=="river_pebble_margin":
			result["use"]="Dedicated manual grading of already-owned finite river pebble stock into river gravel for actual footpath construction or upkeep. No automatic collection or extraction."
			result["find"]="Clear stable drained site within 96m of an actual procedural river-pebble site along sampled dry terrain, outside marked saturated or flood-exposed terrain. Some stock sites may already be depleted. Stone Age with stone-tools knowledge."
			result["acquire"]="Build the exact verified stages; collect actual loose pebbles, then use the recipe guide at the completed station."
			result["status"]="Verified exterior and actual manual workplace binding; no automatic stock or storage capacity."
		elif asset_id=="BLD-000132" and built.get("pack_file")=="Timber_Sawmills_014.glb" and built.get("site_rule")=="drained":
			result["use"]="Actual manual drying of already-owned green firewood in ordinary or smaller batches. Requires completed shelter, finite stock and elapsed work."
			result["status"]="Verified exterior and actual manual workplace binding; no automatic timber output."
	if not result.is_empty() and ThermalClothing.ASSETS.has(asset_id) and production_catalog!=null and production_catalog.has_resource(ThermalClothing.ASSETS[asset_id]) and is_instance_valid(construction_catalog) and construction_catalog.tile_placement_enabled():
		var garment:String=ThermalClothing.ASSETS[asset_id]
		result["use"]=ThermalClothing.use_text(garment,construction_catalog)
		result["status"]="Actual finite adult garment ownership and daily thermal protection in V2; exterior wearable visual reference, not a rigged wearable model."
	return result

func recipe_lines(resource_id:String)->Array[String]:
	var result:Array[String]=[]
	if production_catalog==null or resource_id.is_empty():return result
	for recipe in production_catalog.recipes_for_output(resource_id):
		var needs:Array[String]=[]
		for id in recipe.inputs:
			var item:Dictionary=production_catalog.resource(id)
			needs.append("%s × %d"%[item.get("name",id),int(recipe.inputs[id])])
		var workstation:Dictionary=production_catalog.workstation(recipe.workstation)
		var tech:Dictionary=production_catalog.technology(recipe.tech)
		var status:=RecipeReferenceStatus.describe(recipe,construction_catalog)
		if not status.is_empty():status=" | "+status
		result.append("%s • %s | %s | %s | %d game hours minimum%s"%[recipe.name,", ".join(needs),workstation.get("name",recipe.workstation),tech.get("name",recipe.tech),int(recipe.min_hours),status])
	return result

# Exact selected managed record, only called by the host at a safe
# authoritative read boundary. No herd enumeration, receipt scan, state
# mutation or claim of clinical treatment; last prepared rations are the
# existing owner row for this record, not an invented retrospective total.
static func managed_livestock_observed(ecology,construction,survival,id:String,stock=null,era:String="")->Dictionary:
	if ecology==null or construction==null or ecology.test_mode:return {}
	var actor:Dictionary=ecology.entities.get(id,{})
	if actor.is_empty():return {}
	var h=ecology.husbandry
	var pen_id:String=h.pen_for(str(actor.get("owner","")))
	if pen_id.is_empty() or not h.pens.has(pen_id):return {}
	var pen:Dictionary=h.pens[pen_id]
	var building:Dictionary=construction.get_instance(pen_id)
	if building.is_empty() or building.get("definition_id")!=pen.get("definition_id"):return {}
	var definition:Dictionary=construction.definition(str(building.definition_id))
	var stage:=str(actor.get("life_stage","unknown"))
	var living:bool=actor.get("alive",false)
	var life:Dictionary=actor.get("lifecycle",{})
	var observed:Dictionary={
		"Managed enclosure":str(definition.get("name",building.definition_id))+" · "+pen_id,
		"Managed life stage":stage.capitalize()+(" · deceased" if not living else ""),
		"Care ledger":("Last prepared day %d, for game day %d" %[h.last_day,h.last_day+1]) if h.last_day>=0 else "No completed preparation recorded"
	}
	observed["Care priority eligible"]=living and construction.structurally_ready(pen_id) and h.members.get(pen_id,{}).has(id)
	observed["Care priority active"]=living and h.care_target(pen_id)==id
	observed["Individual ration priority"]=("First claim on future ordinary pen rations; keeper and stock required" if observed["Care priority active"] else "Ordinary pen allocation order")
	if int(actor.get("represented_count",1))>1:observed["Managed life stage"]+=" · representative group of %d"%int(actor.represented_count)
	var gestation:Dictionary=life.get("gestation",{})
	var pending:Dictionary=life.get("pending_birth",{})
	if not living:observed["Actual reproduction status"]="Not applicable · deceased"
	elif not pending.is_empty():observed["Actual reproduction status"]="Birth or hatch awaiting admission · due day %d"%int(pending.due_day)
	elif not gestation.is_empty():
		var mode:=str(gestation.get("mode",""))
		var label:=str({"egg_incubation":"Incubating","live_birth":"Gestating","male_brood":"Brooding","cohort_reproduction":"Reproduction in progress"}.get(mode,"Reproduction in progress"))
		observed["Actual reproduction status"]="%s · due game day %d"%( [label,int(gestation.due_day)] )
	else:observed["Actual reproduction status"]="No active gestation or pending birth recorded"
	var ration:Dictionary=pen.get("rations",{}).get(id,{})
	if ration.is_empty():observed["Assigned food / water"]="No assigned ration in latest preparation for this record"
	else:
		observed["Assigned food (game units)"]="%d / %d needed · %d remaining · %d local forage"%[int(ration.food_assigned),int(ration.food_need),int(ration.food_left),int(ration.grazed)]
		observed["Assigned water (game units)"]="%d / %d needed · %d remaining"%[int(ration.water_assigned),int(ration.water_need),int(ration.water_left)]
	var keepers:Array=pen.get("keepers",[])
	var names:PackedStringArray=[]
	for keeper in keepers.slice(0,3):
		var resident:Dictionary=survival.resident_profile(keeper) if survival!=null else {}
		names.append(str(resident.get("display_name",keeper)))
	var staff:=(", ".join(names)+(" +%d more"%(keepers.size()-3) if keepers.size()>3 else "")) if not names.is_empty() else "None recorded"
	observed["Last allocated pen shift"]=staff+" · pen-wide, not an individual assignment"
	if stock!=null:
		var day:int=int(ecology.tick)/AnimalEcology.DAY_TICKS
		var readiness:Dictionary=h.production_readiness(actor,ecology,construction,stock,era,day)
		if not readiness.is_empty():
			var rows:PackedStringArray=[]
			for item in readiness.goods:
				var status:=str(item.biological_blocker) if not item.biological_ready else "Biologically eligible at this boundary"
				if not item.resource_available:status+=" · Output resource unavailable in catalog"
				elif not item.era_allowed:status+=" · Requires "+str(item.minimum_era)
				rows.append(str(item.name)+": "+status)
			observed["Production readiness (not a forecast)"]="Game day %d · "%day+("\n".join(rows) if not rows.is_empty() else "No implemented collected goods for this species")
			var ration_status:="Full food and water assigned" if readiness.ration_ready else ("Incomplete food or water assignment" if readiness.ration_recorded else "No assigned ration recorded")
			observed["Production support"]=ration_status+" · "+("pen structurally ready" if readiness.pen_ready else "pen not structurally ready")+" · last pen shift %d keeper(s). Next shift and biology may change."%int(readiness.last_pen_keeper_count)
			var products:PackedStringArray=[]
			for resource in readiness.last_pen_products:
				var meta:Dictionary=stock.catalog.resource(resource)
				products.append(str(meta.get("name",resource))+" × %d"%int(readiness.last_pen_products[resource]))
			observed["Last matching pen products"]=("Prepared day %d · "%int(readiness.last_preparation_day) if int(readiness.last_preparation_day)>=0 else "No completed preparation · ")+(", ".join(products) if not products.is_empty() else "None recorded")+" · pen-wide, not individual credits"
	return observed

## Read-only relation, not a connection promotion or a construction grant.
## Original authored shells remain reference-only. A shortcut may refer
## to a distinct exact paid plan only in the same admitted current owner.
func related_blueprint_id(asset_id:String,authority)->String:
	if asset_id not in [Census.VISUAL,Grain.VISUAL,Reserve.VISUAL,Glass.VISUAL,Segmented.VISUAL,SeedBank.VISUAL,WoodTool.VISUAL,WoodTub.VISUAL,Cobbler.VISUAL,StarterMarket.VISUAL,MetalWorks.PIT_VISUAL,MetalWorks.BLOOM_VISUAL] or not is_instance_valid(authority) or authority!=construction_catalog:return ""
	if not authority.has_method("tile_placement_enabled") or not authority.tile_placement_enabled() or not authority.has_method("definition") or not authority.has_method("research_family"):return ""
	var old:Dictionary=authority.definition(asset_id)
	# A historical visual may itself acquire an exact live operational owner
	# (manual production, storage, education, etc.). Never redirect such a
	# direct blueprint to an older visually related but distinct site.
	# Recompute using the current owner; a cached or stale reference is not
	# proof of a live relation.
	if old.is_empty() or production_catalog==null or not production_catalog.valid or Connections.Playability.building(old,production_catalog,authority).status!=Connections.Playability.REFERENCE:return ""
	# These three owners are admitted in either active content tier. Require
	# exact original reference, exact canonical paid plan, and current gate.
	if asset_id in [StarterMarket.VISUAL,MetalWorks.PIT_VISUAL,MetalWorks.BLOOM_VISUAL]:
		if old.is_empty() or not Exteriors.matches(old):return ""
		if asset_id==StarterMarket.VISUAL:
			return StarterMarket.ID if authority.definition(StarterMarket.ID)==StarterMarket.definition(StarterMarket.ID) and authority.research_family(StarterMarket.ID).is_empty() else ""
		var target:String=MetalWorks.PIT if asset_id==MetalWorks.PIT_VISUAL else MetalWorks.BLOOM
		var gate:String="family_1_energy" if target==MetalWorks.PIT else "family_4_industry"
		return target if authority.definition(target)==MetalWorks.definition(target) and authority.research_family(target)==gate else ""
	if asset_id==SeedBank.VISUAL:
		return SeedBank.ID if not old.is_empty() and Exteriors.matches(old) and SeedBank.matches(authority.definition(SeedBank.ID)) and authority.research_family(SeedBank.ID)==SeedBank.GATE else ""
	if asset_id==Segmented.VISUAL:
		return Segmented.ID if not old.is_empty() and Exteriors.matches(old) and Segmented.supported(authority,authority.definition(Segmented.ID)) and authority.research_family(Segmented.ID)==Segmented.GATE else ""
	if asset_id==Cobbler.VISUAL:
		return Cobbler.ID if not old.is_empty() and Exteriors.matches(old) and Cobbler.matches(authority.definition(Cobbler.ID)) and authority.research_family(Cobbler.ID)==Cobbler.GATE else ""
	if asset_id==WoodTub.VISUAL:
		return WoodTub.ID if not old.is_empty() and Exteriors.matches(old) and WoodTub.matches(authority.definition(WoodTub.ID)) and authority.research_family(WoodTub.ID)==WoodTub.GATE else ""
	if asset_id==WoodTool.VISUAL:
		return WoodTool.ID if not old.is_empty() and Exteriors.matches(old) and WoodTool.matches(authority.definition(WoodTool.ID)) and authority.research_family(WoodTool.ID)==WoodTool.GATE else ""
	if asset_id==Glass.VISUAL:
		return Glass.ID if not old.is_empty() and Exteriors.matches(old) and Glass.matches(authority.definition(Glass.ID)) and authority.research_family(Glass.ID)==Glass.GATE else ""
	if asset_id==Reserve.VISUAL:
		return Reserve.ID if not old.is_empty() and Exteriors.matches(old) and Reserve.matches(authority.definition(Reserve.ID)) and authority.research_family(Reserve.ID)==Reserve.GATE else ""
	if asset_id==Grain.VISUAL:
		if old.is_empty() or not Exteriors.matches(old) or not Grain.matches(authority.definition(Grain.ID)) or authority.research_family(Grain.ID)!=Grain.GATE:return ""
		return Grain.ID
	if old.is_empty() or not Exteriors.matches(old) or not Census.matches(authority.definition(Census.ID)) or authority.research_family(Census.ID)!=Census.GATE:return ""
	return Census.ID

func inspect(asset_id:String,instance_id:String="",observed:Dictionary={})->Dictionary:
	var p:=definition(asset_id)
	if p.is_empty():return {}
	p["asset_id"]=asset_id
	p["instance_id"]=instance_id
	p["contract"]=1
	p["observed"]=observed.duplicate(true)
	connection_kind(asset_id)
	p["gameplay_connection"]=_connections.details(asset_id,p)
	if Footpath.is_route(asset_id) and is_instance_valid(construction_catalog) and construction_catalog.has_method("path_connectivity"):
		var connection:Dictionary=construction_catalog.path_connectivity(instance_id)
		if not connection.is_empty():
			p["observed"]["Touching path segments"]=connection.adjacent.size()
			p["observed"]["Maintained connected component"]=connection.operational_component_size
	var resource_ids:Array[String]=[]
	if not str(p.get("resource_id","")).is_empty():resource_ids.append(str(p.resource_id))
	# Explicit checked shared-appearance aliases only; preserve the old
	# canonical art/resource mapping, and never authorize external stock.
	for alias in p.get("visual_alias_resources",[]):
		if alias is String and production_catalog!=null and production_catalog.has_resource(alias) and alias not in resource_ids:resource_ids.append(alias)
	for id in _gather_bindings.get(asset_id,{}).get("lanes",{}).values():
		if str(id) not in resource_ids:resource_ids.append(str(id))
	# These are the same exact IDs the actual finite loose-source owner accepts.
	var flora_revision:int=int(_connection_world.flora_revision()) if _connection_world!=null and _connection_world.has_method("flora_revision") else 10
	# Preserve existing static profile metadata; the new optional hazel
	# output is shown only in the actual current source policy.
	var resource_revision:=flora_revision if asset_id=="PLT-000027" else 10
	for id in LooseSource.plant_resource_ids(asset_id,resource_revision):
		if id not in resource_ids:resource_ids.append(id)
	if AnimalEcology.CARCASS_RESOURCES.has(asset_id) and (asset_id!=AnimalEcology.CitizenHunting.BOAR_ASSET or _connection_world==null or AnimalEcology.CitizenHunting.enabled(_connection_world)):
		p["carcass_catalog_only"]=true
		p["acquire"]=str(p.get("acquire",""))+" An explicit game-stock collection action is available only on a currently eligible, selected, unowned deceased adult. No stock from live or catalog objects."
		var id:String=AnimalEcology.CARCASS_RESOURCES[asset_id]
		if id not in resource_ids:resource_ids.append(id)
	# Plant profiles contain source-backed catalog intent and separate verified
	# conditional access metadata. Do not infer authorization from an asset ID
	# or overwrite owner-provided observations with biological capacities.
	var recipes:Array[String]=[]
	var uses:Array[String]=[]
	var linked:Array[String]=[]
	if production_catalog!=null:
		for id in resource_ids:
			var meta:Dictionary=production_catalog.resource(id)
			if not meta.is_empty():linked.append(str(meta.get("name",id))+" ("+id+")")
			recipes.append_array(recipe_lines(id))
			for q in production_catalog.recipes_using(id):
				if str(q.name) not in uses:uses.append(str(q.name))
	if production_catalog!=null and (Industry.is_specialized(asset_id) or asset_id in EarlyWorkplaces.IDS or asset_id in ["BLD-000118","BLD-000132",RiverWorkplace.ID]) and is_instance_valid(construction_catalog) and construction_catalog.has_method("definition") and not construction_catalog.definition(asset_id).is_empty():
		for q in Industry.recipes(asset_id,production_catalog):
			var needs:PackedStringArray=[]
			for input in q.inputs:needs.append(production_catalog.resource_name(input)+" × "+str(int(q.inputs[input])))
			var gives:PackedStringArray=[]
			for out in q.outputs:gives.append(production_catalog.resource_name(out)+" × "+str(int(q.outputs[out])))
			recipes.append(str(q.name)+" • "+", ".join(needs)+" → "+", ".join(gives)+" | "+str(int(q.min_hours))+" game hours minimum; "+str(q.era)+"; "+_knowledge_name(str(q.tech)))
	p["recipes"]=recipes
	p["used_in"]=uses.slice(0,30)
	p["linked_resources"]=linked
	# Construction details come only from the actual bound owner, never the
	# appearance catalog. Archive art cannot acquire fabricated mechanics.
	if is_instance_valid(construction_catalog) and construction_catalog.has_method("definition"):
		var built:Dictionary=construction_catalog.definition(asset_id)
		if not built.is_empty():
			var stages:Array=[]
			var totals:Dictionary={}
			var hours:=0
			for stage in built.get("stages",[]):
				var materials:Dictionary={}
				for id in stage.get("materials",{}):
					var label:String=production_catalog.resource_name(id) if production_catalog!=null else str(id)
					var quantity:=int(stage.materials[id])
					materials[label]=quantity
					totals[label]=int(totals.get(label,0))+quantity
				hours+=int(stage.get("labor_hours",0))
				stages.append({"name":stage.get("name",""),"materials":materials,"labor_hours":int(stage.get("labor_hours",0))})
			p["construction_requirements"]={"materials":totals,"stages":stages,"labor_hours":hours,"width_m":built.get("width_m",0),"depth_m":built.get("depth_m",0),"site_width_m":built.get("site_width_m",built.get("width_m",0)),"site_depth_m":built.get("site_depth_m",built.get("depth_m",0)),"era":built.get("era",""),"techs":built.get("techs",[]),"role":built.get("role",""),"capacity":built.get("capacity",0),"workstation_tags":built.get("workstation_tags",[]),"site_rule":built.get("site_rule",""),"max_slope_deg":built.get("max_slope_deg",0)}
			p.construction_requirements["technology_names"]=built.get("techs",[]).map(func(id):return _knowledge_name(str(id)))
	if is_instance_valid(construction_catalog) and construction_catalog.has_method("research_active") and construction_catalog.research_active() and p.has("construction_requirements"):
		var family:String=construction_catalog.research_family(asset_id)
		if not family.is_empty():p["research_family"]=family.replace("_"," ").capitalize()
		var tier:String=preload("res://game/scripts/settlement_research.gd").SCHOOL_TIERS.get(asset_id,"")
		if not tier.is_empty():
			var education=preload("res://game/scripts/settlement_research.gd")
			p["use"]=str(p.get("use",""))+" Education tier: "+str(education.TIER_LABELS[tier])+". One shared point per "+str(education.TIER_YEARS[tier])+" operational game years, regardless of copies."
		var boost:int=preload("res://game/scripts/settlement_research.gd").INSTITUTES.get(asset_id,0)
		if boost>0:p["use"]=str(p.get("use",""))+" Operational institute: +"+str(boost)+"% education research speed. Only strongest institute counts; does not earn points itself."
		if asset_id=="BLD-910003":p["use"]=str(p.get("use",""))+" The Novice Medicine family unlocks this starter clinic; actual construction is still required."
	if p.has("construction_requirements") and is_instance_valid(construction_catalog) and construction_catalog.has_method("tile_placement_enabled") and construction_catalog.tile_placement_enabled():
		var req:Dictionary=p.construction_requirements
		if RawWaterCatalog.ManualReceivers.supported(construction_catalog,construction_catalog.definition(asset_id)):
			req["role"]="water";req["capacity"]=RawWaterCatalog.ManualReceivers.capacity(asset_id)
			if p.gameplay_connection.get("kind")=="build":p.gameplay_connection["reason"]="Actual finite raw rainwater receiver after original research and paid construction; transfer already captured basin stock only."
		if asset_id==RawWaterCatalog.TIMBER_ID and RawWaterCatalog.timber_supported(construction_catalog,construction_catalog.definition(asset_id)):
			req["role"]="water";req["capacity"]=RawWaterCatalog.TIMBER_CAPACITY
			if p.gameplay_connection.get("kind")=="build":p.gameplay_connection["reason"]="Actual raw rainwater receiver, capacity 16 abstract units; owned construction materials and labor, completed local capture and explicit transfer only."
		# The six exact admitted exterior definitions retain raw role/capacity
		# for historical saves. Report their current owner-backed capability,
		# not the old immutable label or an assumed OriginCoin building cost.
		var canonical:Dictionary=construction_catalog.definition(asset_id)
		if asset_id==ExtraHousing.AUX_HOUSE and ExtraHousing.aux_matches(canonical):
			req["role"]="shelter";req["capacity"]=construction_catalog.housing_capacity_for_definition(asset_id)
			if p.gameplay_connection.get("kind")=="build":p.gameplay_connection["reason"]="Actual shelter blueprint in this world; five resident beds after eligible researched construction with owned materials and labor."
		if PracticalSchool.alias_matches(canonical,construction_catalog):
			req["role"]="civic";req["capacity"]=PracticalSchool.seats(asset_id)
			p["use"]=PracticalSchool.alias_description(asset_id)+" One shared point per "+str(preload("res://game/scripts/settlement_research.gd").TIER_YEARS[PracticalSchool.tier(asset_id)])+" staffed game years, regardless of duplicate schools."
			p["status"]="Operational ordinary education in the existing compact exterior; no new specialist qualifications."
			p["find"]="Choose a drained, suitable site with the existing paid footprint and normal clearance. Archived visual envelope is not the reserved runtime footprint."
			p["profile_construction_scope"]="staged_construction";p["era"]=str(canonical.era)
			p["acquire"]="Research "+PracticalSchool.gate(asset_id).replace("_"," ").capitalize()+" before placement, and pay the unchanged finite materials and labor. Existing unentitled shells remain inactive."
			if p.gameplay_connection.get("kind")=="build":p.gameplay_connection["reason"]=PracticalSchool.alias_description(asset_id)
		if ResearchSupport.matches(canonical,construction_catalog):
			req["role"]="civic"
			p["use"]=ResearchSupport.description(asset_id)
			p["status"]="Operational staffed research facilitation in the existing compact exterior; no specialty experiment is simulated."
			p["find"]="Choose a drained site with the unchanged footprint and clearance."
			p["profile_construction_scope"]="staged_construction";p["era"]=str(canonical.era)
			p["acquire"]="Research "+ResearchSupport.gate(asset_id).replace("_"," ").capitalize()+" before placement and pay all original materials and labor."
			if p.gameplay_connection.get("kind")=="build":p.gameplay_connection["reason"]=ResearchSupport.description(asset_id)
		if Forage.supported(canonical,construction_catalog):
			req["role"]="surface_collection"
			p["use"]=Forage.notes(asset_id)
			p["status"]="Operational finite local surface collection." if Forage.is_surface(asset_id) else "Operational finite local wilderness collection."
			p["find"]="Choose suitable terrain/biome and actual nearby eligible source; local safe dry route required."
			p["acquire"]="Pay original construction stages"+(" and purchase "+_knowledge_name("research."+Forage.gate(asset_id)) if not Forage.gate(asset_id).is_empty() else " with basic starter knowledge")+"."
			if p.gameplay_connection.get("kind")=="build":p.gameplay_connection["reason"]=Forage.notes(asset_id)
		if OrchardModules.supported(canonical,construction_catalog):
			req["role"]="farm"
			p["use"]=OrchardModules.notes(asset_id)
			p["status"]="Operational matching perennial orchard planting yard."
			p["find"]="Choose dry fertile nonsaline land in the actual tree habitat; leave a clear crown slot inside the footprint."
			p["acquire"]="Purchase historical "+OrchardModules.gate(asset_id)+" and basic agriculture, pay all original stages and own the exact tree propagule."
			if p.gameplay_connection.get("kind")=="build":p.gameplay_connection["reason"]=OrchardModules.notes(asset_id)
		if FieldAliases.supported(canonical,construction_catalog):
			req["role"]="farm";req["capacity"]=int(req.site_width_m)*int(req.site_depth_m)
			p["use"]=FieldAliases.notes(asset_id)
			p["status"]="Operational seasonal cultivation on the original fixed tile site."
			p["find"]="Choose suitable fertile terrain, weather and available seed; rice requires nearby fresh water."
			p["acquire"]="Purchase the historical construction family "+FieldAliases.gate(asset_id)+" and agriculture family "+FieldAliases.farm_gate(asset_id)+"; pay original construction and seed costs."
			if p.gameplay_connection.get("kind")=="build":p.gameplay_connection["reason"]=FieldAliases.notes(asset_id)
		if YardPlots.PenAliases.supported(canonical,construction_catalog):
			req["role"]="livestock";req["capacity"]=int(req.site_width_m*req.site_depth_m/20)
			p["use"]=YardPlots.PenAliases.notes(asset_id)
			p["status"]="Operational species-specific managed animal enclosure."
			p["find"]="Choose drained terrain and discover eligible animals in wilderness."
			p["acquire"]="Purchase historical construction family "+YardPlots.PenAliases.gate(asset_id)+"; pay original construction stages and finite herd upkeep."
			if p.gameplay_connection.get("kind")=="build":p.gameplay_connection["reason"]=YardPlots.PenAliases.notes(asset_id)
		if ManualWorkshops.matches(canonical):
			req["role"]="processing"
			if p.gameplay_connection.get("kind")=="build":p.gameplay_connection["reason"]="Actual manual production blueprint in this world; original research, owned materials and named work apply."
		if Tailor.matches(canonical):
			req["role"]="processing"
			if p.gameplay_connection.get("kind")=="build":p.gameplay_connection["reason"]="Actual manual tailoring blueprint in this world; original research, owned materials and named work apply."
		if StorageBuildings.aux_matches(canonical):
			req["role"]="storage";req["capacity"]=StorageBuildings.aux_capacity(asset_id)
			req["storage_lot_capacity"]=StorageBuildings.aux_lot(asset_id)
			if p.gameplay_connection.get("kind")=="build":p.gameplay_connection["reason"]="Actual storage blueprint in this world; finite custody after eligible researched construction with owned materials and labor."
		req["tile_footprint"]="%d × %d tiles"%[ceili(float(req.site_width_m)),ceili(float(req.site_depth_m))]
		if preload("res://game/scripts/livestock_plot_catalog.gd").is_plot(asset_id):
			req["tile_footprint"]="%d × %d to 200 × 200 tiles; drag to size"%[preload("res://game/scripts/livestock_plot_catalog.gd").minimum(asset_id),preload("res://game/scripts/livestock_plot_catalog.gd").minimum(asset_id)]
			p["status"]="Buildable variable enclosure: actual site, stock, crew and research rules apply."
			p["use"]="Crop field: owned seeds, seasonal conditions and citizen work required." if preload("res://game/scripts/livestock_plot_catalog.gd").is_farm(asset_id) else "Managed livestock enclosure. Completed plots accept captured compatible animals up to the tile-area capacity. Finite grazing, owned feed/water and idle citizen keepers support breeding, welfare and species-specific goods; empty pens have no output."
			p["acquire"]="Build → Food. Hold and drag terrain, review site, confirm construction."
	# Archive designs with documented dimensions get a reference footprint;
	# no new gameplay authorization or guessed dimensions.
	elif is_instance_valid(construction_catalog) and construction_catalog.has_method("tile_placement_enabled") and construction_catalog.tile_placement_enabled():
		var regex:=RegEx.new()
		if regex.compile("(?i)footprint\\s+([0-9]+(?:\\.[0-9]+)?)\\s*[×x]\\s*([0-9]+(?:\\.[0-9]+)?)\\s*m")==OK:
			var match_size:=regex.search(str(p.get("description","")))
			if match_size!=null:p["reference_tile_footprint"]="%d × %d tiles (design reference only)"%[ceili(match_size.get_string(1).to_float()),ceili(match_size.get_string(2).to_float())]
	if p.gameplay_connection.get("kind")=="reference" and p.has("construction_requirements"):
		p["construction_reference_only"]=true
		p["status"]="Reference only. Historical dimensions and cost estimate; no operational build action."
		p["use"]=str(p.gameplay_connection.reason)+" Design intent (not operational): "+str(p.get("use",""))
		p["acquire"]="Browse as a design reference; not available for new construction in this city menu."
	if asset_id.begins_with("BLD-") and not p.has("construction_requirements"):
		p["construction_reference_only"]=true
	var related:=related_blueprint_id(asset_id,construction_catalog)
	if not related.is_empty() and p.gameplay_connection.get("kind")=="reference" and p.get("construction_reference_only",false):
		p["related_blueprint_id"]=related
		p["related_blueprint_name"]=str(construction_catalog.definition(related).get("name","Related building"))
		p["related_blueprint_scope"]="current_city" if related in [StarterMarket.ID,MetalWorks.PIT,MetalWorks.BLOOM,Reserve.ID,Glass.ID] else "developer_v2"
	return p

func _knowledge_name(id:String)->String:
	var fallback:=id.replace("_"," ").capitalize()
	return str(production_catalog.technology(id).get("name",fallback)) if production_catalog!=null and production_catalog.valid else fallback

func reference_rows()->Array:
	# The compact lookup is loaded only on opening the asset reference.
	# Rich definitions remain in the existing three-shard LRU.
	if _reference_index_loaded:return _reference_index.duplicate(true)
	_reference_index_loaded=true
	var file_path:=BASE+"search_index.json"
	if not FileAccess.file_exists(file_path):return []
	var f:=FileAccess.open(file_path,FileAccess.READ)
	if f==null or f.get_length()>1048576:return []
	var doc:Variant=JSON.parse_string(f.get_as_text())
	if not doc is Dictionary or doc.get("schema")!=1 or not doc.get("rows") is Array:return []
	var expected:=int(_index.get("primary_count",0))+int(_index.get("age_variant_count",0))
	if doc.rows.size()!=expected or expected>20000:return []
	var seen:Dictionary={}
	for row in doc.rows:
		if not row is Array or row.size()!=4:return []
		for value in row:
			if not value is String or value.length()>300:return []
		if row[0].is_empty() or row[0].length()>40 or row[1].is_empty() or row[2].is_empty() or seen.has(row[0]):return []
		seen[row[0]]=true
	_reference_index=doc.rows
	return _reference_index.duplicate(true)
