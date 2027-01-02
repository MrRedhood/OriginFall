extends RefCounted
## Read-only capability classification for the current independent city.
## A visual, construction recipe, or role label alone does not prove a
## working service. Use exact owner-backed IDs, real recipe bindings and
## implemented effects; never alter persisted construction definitions.
const Memorial=preload("res://game/scripts/city_memorial_ground.gd")
const PreventiveCare=preload("res://game/scripts/city_preventive_care.gd")
const TargetedCare=preload("res://game/scripts/city_targeted_care.gd")
const OrchardModules=preload("res://game/scripts/city_orchard_module_aliases.gd")
const FieldAliases=preload("res://game/scripts/city_crop_field_aliases.gd")
const DistrictThermal=preload("res://game/scripts/city_thermal_service.gd")
const WeatherRefuge=preload("res://game/scripts/city_weather_refuge.gd")
const Ranger=preload("res://game/scripts/city_forest_ranger.gd")
const PLAYABLE:="playable"
const ResearchSupport=preload("res://game/scripts/city_research_support_catalog.gd")
const PracticalSchool=preload("res://game/scripts/city_practical_school_catalog.gd")
const InventoryReserves=preload("res://game/scripts/city_inventory_reserve_research.gd")
const YoungHarvest=preload("res://game/scripts/city_young_crop_harvest.gd")
const SeedEfficiency=preload("res://game/scripts/city_seed_efficiency.gd")
const REFERENCE:="reference_only"
const Power=preload("res://game/scripts/city_commissioned_power.gd")
const Aromatic=preload("res://game/scripts/city_aromatic_process.gd")
const PaidKiln=preload("res://game/scripts/city_paid_kiln.gd")
const MaterialTrade=preload("res://game/scripts/city_player_material_trade.gd")
const NoticeBoard=preload("res://game/scripts/city_public_notice_board.gd")
const Sewer=preload("res://game/scripts/city_sewer_network.gd")
const Shell=preload("res://game/scripts/city_exterior_plans.gd")
const Winnowing=preload("res://game/scripts/city_winnowing_yard.gd")
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")
const ManualWorkshops=preload("res://game/scripts/city_manual_workshop_variants.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const ExtraHousing=preload("res://game/scripts/city_housing_expansion.gd")
const Civic=preload("res://game/scripts/city_civic_variant_catalog.gd")
const Care=preload("res://game/scripts/city_civic_services.gd")
const Storage=preload("res://game/scripts/city_storage_catalog.gd")
const Grain=preload("res://game/scripts/city_grain_elevator.gd")
const Segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
const Glass=preload("res://game/scripts/city_glass_workshop.gd")
const WoodTool=preload("res://game/scripts/city_wood_tool_workshop.gd")
const WoodTub=preload("res://game/scripts/city_wood_tub_workshop.gd")
const Cobbler=preload("res://game/scripts/city_cobbler_workshop.gd")
const Reserve=preload("res://game/scripts/city_manual_reserve_depot.gd")
const SeedBank=preload("res://game/scripts/city_seed_bank.gd")
const SpecialStorage=preload("res://game/scripts/city_specialized_storage.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const Managed=preload("res://game/scripts/managed_livestock.gd")
const RawWater=preload("res://game/scripts/city_raw_water_catalog.gd")
const Water=preload("res://game/scripts/local_water_service.gd")
const Footpath=preload("res://game/scripts/pedestrian_path_catalog.gd")
const Safety=preload("res://game/scripts/city_safety_buildings.gd")
const Training=preload("res://game/scripts/city_training_buildings.gd")
const Hunt=preload("res://game/scripts/citizen_hunting.gd")
const OilExtras=preload("res://game/scripts/city_oil_fixture_extras.gd")
const SolarLight=preload("res://game/scripts/city_solar_streetlight_catalog.gd")
const Lights=preload("res://game/scripts/city_outdoor_lighting_catalog.gd")
const Hygiene=preload("res://game/scripts/city_hygiene_catalog.gd")
const Forage=preload("res://game/scripts/city_forage_worksite_aliases.gd")
const Surface=preload("res://game/scripts/city_surface_worksite_catalog.gd")
const StarterMarket=preload("res://game/scripts/city_starter_market.gd")
const Market=preload("res://game/scripts/city_snack_market_catalog.gd")
const Haul=preload("res://game/scripts/city_haul_catalog.gd")
const CargoStorage=preload("res://game/scripts/local_basket_storage.gd")
const SCHOOL_TIERS:={"BLD-000860":"starter","BLD-000870":"high","BLD-000880":"elementary","BLD-000890":"high","BLD-000856":"starter","BLD-000857":"starter","BLD-000876":"elementary","BLD-000877":"elementary","BLD-000886":"high","BLD-000887":"high","BLD-000861":"high","BLD-000862":"high","BLD-000863":"high","BLD-000866":"high","BLD-000867":"high","BLD-000868":"high","BLD-003031":"university","BLD-000858":"starter","BLD-000859":"starter","BLD-000878":"elementary","BLD-000879":"elementary","BLD-000888":"high","BLD-000889":"high","BLD-000853":"starter","BLD-000854":"starter","BLD-000855":"starter","BLD-000873":"elementary","BLD-000874":"elementary","BLD-000875":"elementary","BLD-000883":"high","BLD-000884":"high","BLD-000885":"high","BLD-000851":"starter","BLD-000852":"starter","BLD-000871":"elementary","BLD-000872":"elementary","BLD-000881":"elementary","BLD-000882":"elementary","PBL-000046":"university","PBL-000047":"university","BLD-000031":"starter","PBL-000045":"elementary","BLD-910011":"high","BLD-910001":"university","BLD-910015":"university"}
const INSTITUTES:={"BLD-000921":3,"BLD-000922":3,"BLD-000923":3,"BLD-000924":3,"BLD-000925":10,"BLD-000926":10,"BLD-000927":10,"BLD-000928":3,"BLD-910010":10,"BLD-000929":20}

# Only direct effects actually read by existing city owners belong here.
const DIRECT_METHODS:=[
	"currency_cloth","currency_metal","currency_paper","currency_digital",
	"construction_organization","construction_methods","construction_mechanization","residential_allocation",
	"material_efficiency","material_efficiency_advanced","material_precision_prefab","material_modular_fabrication","demolition_salvage",
	"demolition_recovery","demolition_recycling","animal_processing","safety_watch",
	"safety_police","agriculture_basic","agriculture_irrigated","agriculture_specialized",
	SeedEfficiency.SELECTION,SeedEfficiency.PRECISION,YoungHarvest.GATE,InventoryReserves.GATE,
	"education_school","education_advanced","education_university","outdoor_lighting",
	"outdoor_oil_lighting","portable_shelters","surface_collection"
]

## Exact accepted recipes for a definition. A blocked operation is not a
## producer, except for the existing water-delivery implementation of felt.
static func executable_recipes(d:Dictionary,catalog,owner)->Array[String]:
	var out:Array[String]=[]
	if catalog==null or not catalog.valid:return out
	if d.get("role")=="exterior" and not (owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled() and (Winnowing.matches(d) or Tailor.matches(d) or ManualWorkshops.matches(d))):return out
	var id:=str(d.get("id",""))
	if ManualWorkshops.has(id) and (not ManualWorkshops.matches(d) or owner==null or not owner.has_method("tile_placement_enabled") or not owner.tile_placement_enabled()):return out
	if Tailor.has(id) and (not Tailor.matches(d) or owner==null or not owner.has_method("tile_placement_enabled") or not owner.tile_placement_enabled()):return out
	if Glass.has(id) and (not Glass.matches(d) or owner==null or not owner.has_method("tile_placement_enabled") or not owner.tile_placement_enabled()):return out
	if WoodTool.has(id) and (not WoodTool.matches(d) or owner==null or not owner.has_method("tile_placement_enabled") or not owner.tile_placement_enabled()):return out
	if WoodTub.has(id) and (not WoodTub.matches(d) or owner==null or not owner.has_method("tile_placement_enabled") or not owner.tile_placement_enabled()):return out
	if Cobbler.has(id) and (not Cobbler.matches(d) or owner==null or not owner.has_method("tile_placement_enabled") or not owner.tile_placement_enabled()):return out
	var blockers:Array=d.get("operation_blockers",[])
	for recipe in Industry.recipes(id,catalog):
		if blockers.is_empty() or Aromatic.accepts(d,recipe,owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled()) or Power.accepts(d,recipe,owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled()) or PaidKiln.accepts(d,recipe,owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled()) or (id==Water.FELT_TYPE and str(recipe.id)==Water.FELT_RECIPE and blockers==[Water.FELT_BLOCKER] and owner!=null and owner.has_method("local_water_view")):
			out.append(str(recipe.id))
	return out

## Exact managed product policy from the animal owner, not a label-based
## guess. Some admitted species have upkeep/breeding but no product policy.
static func livestock_product_route(resource_id:String)->Dictionary:
	var species:Array[String]=[]
	for table in [Managed.EGGS,Managed.MILK,Managed.MANURE]:
		for key in table:
			if table[key]==resource_id and str(key) not in species:species.append(str(key))
	if resource_id=="sheep_wool" and "sheep" not in species:species.append("sheep")
	species.sort()
	var plots:Array[String]=[]
	for id in Plots.livestock_ids():
		if species.any(func(key):return Plots.supports_species(id,key)):plots.append(id)
	plots.sort()
	return {"species":species,"plots":plots}

static func livestock_plot_products(plot_id:String,catalog)->Array[String]:
	var products:Array[String]=[]
	if not Plots.is_livestock_site(plot_id) or catalog==null or not catalog.valid:return products
	for id in Managed.output_resources():
		if catalog.has_resource(id) and plot_id in livestock_product_route(id).plots:products.append(id)
	return products

## This fixture's four distinct commissioning parts must all have
## researched finite merchant routes. Metadata-only battery/LED resources
## never surface as a working light before their actual import owners land.
static func solar_hardware_routes()->bool:
	for part in SolarLight.BILL:
		if not MaterialTrade.external_import(part):return false
		var offer:Dictionary=MaterialTrade.import_detail(part)
		if int(offer.get("units",0))<int(SolarLight.BILL[part]) or offer.get("era")!="Modern" or offer.get("gate")!="currency_digital" or offer.get("additional_gate")!="family_8_industry":return false
	return true

## Exact current executable station routes, not mere recipe metadata.
static func oil_fixture_routes(catalog,owner)->bool:
	if catalog==null or not catalog.valid or owner==null or not owner.has_method("definition"):return false
	for row in [["press_sesame_seed","BLD-000076","sesame_seed","sesame_oil",10,3],["clay_pot","BLD-000040","alluvial_clay","clay_pot",8,6]]:
		var recipe:Dictionary=catalog.recipe(row[0]);var station:Dictionary=owner.definition(row[1])
		if recipe.get("workstation")!=row[1] or station.is_empty() or int(recipe.get("inputs",{}).get(row[2],0))!=row[4] or int(recipe.get("outputs",{}).get(row[3],0))!=row[5] or row[0] not in executable_recipes(station,catalog,owner):return false
	return catalog.has_resource("limestone") and catalog.has_resource("common_reed_fiber")

static func building(d:Dictionary,catalog,owner=null)->Dictionary:
	var id:=str(d.get("id",""))
	var role:=str(d.get("role",""))
	var capacity:=int(d.get("capacity",0))
	var effects:Array[String]=[]
	var products:Array[String]=[]
	# Exterior-only expansion rows have no effects even when visually named
	# as a hospital, plant or factory.
	if role!="exterior":
		if role=="shelter" and capacity>0:effects.append("housing")
		if role=="storage" and capacity>0 and (id in Storage.IDS or Plots.is_storage_yard(id) or SpecialStorage.has(id) or Civic.is_storage(id) or Haul.has(id)):effects.append("owned_storage")
		if StarterMarket.has(id) and d==StarterMarket.definition(id):effects.append("owned_market_distribution")
		if Footpath.is_route(id):effects.append("route_connectivity")
		if id==Water.BASIN_TYPE:effects.append("rainwater_collection")
		if RawWater.has(id):effects.append("raw_water_storage")
		if Safety.has(id):effects.append("staffed_safety")
		if Training.has(id):effects.append("construction_training")
		if Lights.has(id):effects.append("fuelled_outdoor_lighting")
		if Surface.has(id):effects.append("finite_surface_collection")
		if Market.has(id):effects.append("staffed_retail")
		# Exact existing storage definitions only. The local owner uses
		# actual dynamic area capacity and named paid carrier work.
		var local_storage_endpoint:bool=owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled() and id in CargoStorage.LOCAL_HAUL_ADDITIONS and ((Plots.is_storage_yard(id) and d==Plots.base_definition(id)) or (StarterMarket.has(id) and d==StarterMarket.definition(id)) or (Storage.has(id) and d==Storage.definition(id)))
		if Haul.has(id) or local_storage_endpoint:effects.append("local_cargo_transfer")
		if Care.SPECS.has(id):effects.append("supportive_care")
		if Civic.is_leisure(id) and (id!=Civic.BASE_MEETING or (owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled())):effects.append("communal_leisure")
		if Hygiene.is_service(id) and (id!=Hygiene.LATRINE or (owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled())):effects.append("staffed_hygiene")
		if SCHOOL_TIERS.has(id) and not PracticalSchool.is_alias(id):effects.append("education")
		if INSTITUTES.has(id):effects.append("research_speed_bonus")
		if Plots.is_farm(id):effects.append("seasonal_cultivation")
		elif id in Plots.LIVESTOCK_IDS:
			effects.append_array(["managed_animal_assignment","managed_livestock_upkeep","managed_livestock_reproduction"])
			products=livestock_plot_products(id,catalog)
			if not products.is_empty():effects.append("conditional_livestock_products")
		if id=="BLD-000085":effects.append("specialist_carcass_processing")
		if id=="BLD-000100":effects.append("specialist_feather_collection")
	if FieldAliases.supported(d,owner):effects.append("seasonal_cultivation")
	if OrchardModules.supported(d,owner):effects.append("perennial_orchard_cultivation")
	if Forage.supported(d,owner):effects.append("finite_surface_collection" if Forage.is_surface(id) else "finite_wilderness_collection")
	if Plots.PenAliases.supported(d,owner):
		effects.append_array(["managed_animal_assignment","managed_livestock_upkeep","managed_livestock_reproduction"])
		products=livestock_plot_products(id,catalog)
		if not products.is_empty():effects.append("conditional_livestock_products")
	if PracticalSchool.alias_matches(d,owner):effects.append("education")
	if ResearchSupport.matches(d,owner):effects.append("research_speed_bonus")
	if OilExtras.matches(d,owner):
		if id==OilExtras.FAT_ID:
			if catalog!=null and catalog.valid and catalog.has_resource("deer_fat") and int(Hunt.SPECIAL["FAU-000030"].deer_fat)==2 and not owner.definition(Hunt.FAT_STATION).is_empty() and catalog.has_resource("limestone") and catalog.has_resource("common_reed_fiber"):effects.append("paid_fuelled_fat_fixture")
		elif oil_fixture_routes(catalog,owner):effects.append("paid_fuelled_oil_fixture")
	if SolarLight.matches(d,owner) and solar_hardware_routes():effects.append("paid_offgrid_solar_light")
	if id in [Sewer.LIFT,Sewer.YARD] and Shell.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("paid_wastewater_route")
	if Power.supported(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():
		if id==Power.SOLAR:effects.append("commissioned_solar_generation")
		elif id==Power.HUB:effects.append("commissioned_transformer_feeder")
		elif id==Power.LOAD:effects.append("commissioned_sawmill_power")
		elif id==Power.PANEL_PRESS:effects.append("commissioned_plywood_power")
	if MaterialTrade.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("finite_player_material_trade")
	if DistrictThermal.district_matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("finite_district_thermal_refuge")
	if WeatherRefuge.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("temporary_weather_refuge")
	if Ranger.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("staffed_local_forest_protection")
	if Memorial.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("finite_memorial_burial")
	if PreventiveCare.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("staffed_targeted_preventive_wash")
	if TargetedCare.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("staffed_targeted_supportive_care")
	if NoticeBoard.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("authoritative_forest_survey" if NoticeBoard.ForestSurvey.matches(d) else "health_surveillance" if NoticeBoard.health_has(id) else ("civic_population_information" if NoticeBoard.Census.has(id) else "civic_information"))
	if RawWater.timber_supported(owner,d) or Segmented.supported(owner,d) or RawWater.ManualReceivers.supported(owner,d):effects.append("raw_water_storage")
	if ExtraHousing.aux_matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("housing")
	if Storage.aux_matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():
		effects.append("owned_storage")
		if id==Storage.AUX_HAUL or Storage.MineralHaul.has(id) or Storage.ExpandedStores.has(id) or Storage.MedicalSupply.has(id) or Storage.CoastalDepot.has(id) or Storage.Sorting.has(id):effects.append("local_cargo_transfer")
	if Grain.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("owned_storage")
	if Reserve.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("owned_storage")
	if SeedBank.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("owned_storage")
	if Storage.cellar_matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled():effects.append("owned_storage")
	var recipes:=executable_recipes(d,catalog,owner)
	if not recipes.is_empty():effects.append("manual_recipe")
	var status:=PLAYABLE if not effects.is_empty() else REFERENCE
	var reason:="Implemented capability: "+", ".join(effects).replace("_"," ")+". Site, research, materials, staff and operating prerequisites still apply."
	if status==PLAYABLE and PracticalSchool.alias_matches(d,owner):reason=PracticalSchool.alias_description(id)
	if status==PLAYABLE and ResearchSupport.matches(d,owner):reason=ResearchSupport.description(id)
	if status==PLAYABLE and WeatherRefuge.matches(d):reason=WeatherRefuge.notes()
	if status==PLAYABLE and DistrictThermal.district_matches(d):reason=DistrictThermal.spec(id).technology
	if status==REFERENCE:
		reason="Design reference only; no verified operational effect for this definition."
		if not d.get("operation_blockers",[]).is_empty():reason+=" Unimplemented services: "+", ".join(d.operation_blockers)+"."
	return {"status":status,"effects":effects,"recipe_ids":recipes,"livestock_product_ids":products,"reason":reason}

## Classify research without changing its historical IDs, saved purchases,
## prerequisites or price. A prerequisite-only family is a genuine playable
## gate if it leads to a family with an implemented effect.
static func classify_research(nodes:Dictionary,buildings:Dictionary,recipes:Dictionary,required_techs:Dictionary={})->void:
	for id in nodes:
		var row:Dictionary=nodes[id]
		var count:=0
		var recipe_count:=0
		for b in row.buildings:
			b["playability"]=str(buildings.get(b.id,{}).get("status",REFERENCE))
			if b.playability==PLAYABLE:count+=1
		for r in row.recipes:
			r["playability"]=PLAYABLE if recipes.has(r.id) else REFERENCE
			if r.playability==PLAYABLE:recipe_count+=1
		row["playable_building_count"]=count
		row["playable_recipe_count"]=recipe_count
		var knowledge:bool=row.grants.any(func(tech):return required_techs.has(tech))
		row["playability"]=PLAYABLE if count>0 or recipe_count>0 or knowledge or id in DIRECT_METHODS else REFERENCE
		row["playability_reason"]="Implemented building, recipe, knowledge requirement or direct method." if row.playability==PLAYABLE else "No implemented operational unlock in this family."
	for id in nodes:
		if nodes[id].playability!=PLAYABLE:continue
		var prior:=str(nodes[id].prior)
		var seen:Dictionary={}
		while nodes.has(prior) and not seen.has(prior):
			seen[prior]=true
			if nodes[prior].playability==REFERENCE:
				nodes[prior]["playability"]=PLAYABLE
				nodes[prior]["playability_reason"]="Prerequisite for a family with an implemented effect; no direct operational unlock."
			prior=str(nodes[prior].prior)
