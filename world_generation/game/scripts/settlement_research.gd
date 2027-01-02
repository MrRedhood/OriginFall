extends RefCounted
## One research ledger, one payment per technology family. Grants actual
## construction and recipe prerequisites; age, stock, labor and site checks
## remain in the workshop. No automatic technology grants from age alone.
const EarlyCraft=preload("res://game/scripts/city_early_hide_food_workshops.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const InventoryReserves=preload("res://game/scripts/city_inventory_reserve_research.gd")
const YoungHarvest=preload("res://game/scripts/city_young_crop_harvest.gd")
const SeedEfficiency=preload("res://game/scripts/city_seed_efficiency.gd")
const SolarLight=preload("res://game/scripts/city_solar_streetlight_catalog.gd")
const Lights=preload("res://game/scripts/city_outdoor_lighting_catalog.gd")
const NoticeBoard=preload("res://game/scripts/city_public_notice_board.gd")
const ResearchSupport=preload("res://game/scripts/city_research_support_catalog.gd")
const PracticalSchool=preload("res://game/scripts/city_practical_school_catalog.gd")
const SurfaceCatalog=preload("res://game/scripts/city_surface_worksite_catalog.gd")
const MetalWorks=preload("res://game/scripts/city_commissioned_metal_stock.gd")
const Census=preload("res://game/scripts/city_census_office.gd")
const SnackCatalog=preload("res://game/scripts/city_snack_market_catalog.gd")
const MasonryCatalog=preload("res://game/scripts/city_masonry_workshop_catalog.gd")
const PortableCatalog=preload("res://game/scripts/city_portable_shelter_catalog.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const STARTER_SCHOOL:="BLD-000031" # historical communal hearth, open-air learning circle
# Each level earns on one shared clock regardless of duplicate buildings.
const SCHOOL_TIERS=Playability.SCHOOL_TIERS
const INSTITUTES=Playability.INSTITUTES
const MAX_BONUS:=20
const WORK_PER_DAY:=100
const TIER_YEARS:={"starter":35,"elementary":30,"high":25,"university":15}
const TIER_LABELS:={"starter":"Starter school","elementary":"Elementary school","high":"High school / academy","university":"University"}
const DAYS_PER_YEAR:=365
const FALLBACK_YEARS:=250
const FALLBACK_INTERVAL:=FALLBACK_YEARS*DAYS_PER_YEAR*WORK_PER_DAY
const MAX_NODES:=20000
const MAX_BRANCHES:=500
const MAX_PAGE:=200
# Bounded display; the exact path count and price include all missing steps.
const MAX_PATH_PREVIEW:=8
const PATH_MEMO_STRIDE:=32
const BRANCH_PURPOSE:={
	"housing":"Housing, shelter and settlement capacity.",
	"residential":"Road-front residential parcels allocate actual paid homes to unmet household needs.",
	"food":"Food production, preservation and agricultural processing.",
	"water":"Water supply, treatment and management.",
	"transport":"Movement, roads, paths and transport infrastructure.",
	"storage":"Material storage and distribution.",
	"medicine":"Care, recovery and public health.",
	"energy":"Fuel, heating and energy infrastructure.",
	"civic":"Community services and institutions.",
	"industry":"Craft, processing and manufacturing methods.",
	"production":"Workshop scheduling and protected input reserves.",
	"education":"Education institutions and research productivity.",
	"agriculture":"Field, irrigation and specialized crop methods.",
	"animal":"Animal-resource processing and recovery.",
	"safety":"Community protection and crime prevention.",
	"construction":"Specialized builders and faster construction.",
	"material":"Material-saving construction methods from early planning to precision fabrication.",
	"demolition":"Recovery of materials from completed buildings.",
	"currency":"OriginCoin exchange mediums; settlements use goods and barter before currency.",
	"lighting":"Fueled outdoor lighting and oil fixtures. Actual owned fuel supports visual night emission.",
	"surface":"Finite surface-material worksites; actual local stock and named collection shifts."
}
const StockGroups=preload("res://game/scripts/settlement_stock_categories.gd")
const SPECIAL:={"BLD-000873":"education_school","BLD-000874":"education_school","BLD-000875":"education_school","BLD-000883":"education_advanced","BLD-000884":"education_advanced","BLD-000885":"education_advanced","BLD-000801":"medicine_novice","BLD-000811":"medicine_novice","BLD-000871":"education_school","BLD-000872":"education_school","BLD-000881":"education_school","BLD-000882":"education_school","PBL-000046":"education_university","PBL-000047":"education_university","BLD-000921":"education_advanced","BLD-000922":"education_advanced","BLD-000923":"education_advanced","BLD-000924":"education_advanced","BLD-000925":"education_university","BLD-000926":"education_university","BLD-000927":"education_university","BLD-000864":"construction_organization","BLD-000865":"construction_organization","BLD-000869":"construction_mechanization","BLD-910003":"medicine_novice","BLD-000116":"medicine_novice","BLD-910009":"medicine_intermediate","BLD-000841":"medicine_intermediate","BLD-000821":"medicine_intermediate","PBL-000039":"medicine_advanced","PBL-000040":"medicine_advanced","PBL-000045":"education_school","BLD-910001":"education_advanced","BLD-910011":"education_advanced","BLD-910015":"education_university","BLD-000928":"education_university","BLD-000929":"education_university","PBL-000115":"agriculture_basic","PBL-000114":"agriculture_irrigated","PBL-000113":"agriculture_irrigated","PBL-000208":"agriculture_specialized","PBL-000209":"agriculture_specialized","PBL-000119":"agriculture_specialized","BLD-000036":"safety_watch","BLD-920010":"safety_police"}
# Bronze Age energy was an independent branch in schema 4. Added
# Neolithic fuel workshops are optional related techniques, not a retroactive
# prerequisite which would invalidate already-valid owned research.
const HISTORIC_GENERIC_PRIORS:={"family_3_energy":""}
const LEGACY_MAX_DAILY:=24
var nodes:Dictionary={}
var gates:Dictionary={}
var technology_names:Dictionary={}
var starter:Array=[]
var ages:Array=[]
var purchased:Dictionary={}
# Legacy purchases retain their original prices and predecessor policy.
var historical_purchases:Dictionary={}
var legacy:Array=[]
var earned:=0
var spent:=0
var last_day:=0
var previous_earned:=0
var fallback_work:=0
var branches:Dictionary={}
var node_order:Array=[]
var category_order:Dictionary={}
var branch_order:Dictionary={}
var branch_ids:Array=[]
var category_ids:Array=["All"]
var search_index:Dictionary={}
var catalog_valid:=true
var tier_work:Dictionary={"starter":0,"elementary":0,"high":0,"university":0}

func _family(name:String,role:String,tech:String="")->String:
	var s:=(name+" "+tech).to_lower()
	if role=="shelter" or s.contains("housing"):return "housing"
	if role in ["livestock","farm"]:return "food"
	if role=="water" or s.contains("water"):return "water"
	if role in ["road","path"] or s.contains("transport") or s.contains("road"):return "transport"
	if role=="storage" or s.contains("storage"):return "storage"
	for word in ["food","farm","fish","bread","crop","fruit","oil","grain","dairy","ferment","smok","agri"]:
		if s.contains(word):return "food"
	for word in ["medicine","medical","herbal","health","clinic","hospital","pharma"]: 
		if s.contains(word):return "medicine"
	if role=="civic" and s.contains("theatre"):return "civic"
	for word in ["electric","energy","power","fuel","heat"]:
		if s.contains(word):return "energy"
	if role=="civic" or s.contains("school") or s.contains("research") or s.contains("science"):return "civic"
	return "industry"

func _node(id:String,title:String,rank:int,cost:int,prior:String="")->Dictionary:
	# Deterministic advancement/rarity pricing. The legacy catalog cost
	# serves only as migration evidence, never as the new purchase charge.
	@warning_ignore("integer_division")
	var new_cost:=clampi(1+rank/2,1,5)
	if not id.begins_with("family_"):new_cost=clampi(new_cost+(1 if cost>=6 else 0),1,5)
	if not nodes.has(id):nodes[id]={"id":id,"name":title,"rank":rank,"cost":new_cost,"prior":prior,"legacy_cost":cost,"legacy_prior":prior,"grants":[],"buildings":[],"categories":[],"recipes":[],"methods":[]}
	return nodes[id]
func _tag(row:Dictionary,category:String)->void:
	if not category.is_empty() and category not in row.categories:row.categories.append(category)
func _tag_asset_domains(row:Dictionary)->void:
	# Connect actual family subjects to the same broad categories as the
	# asset guide. Natural species/people themselves are never research locks.
	for category in row.categories.duplicate():
		if category in ["Housing","Civic","Education","Medical"]:_tag(row,"People")
		if category in ["Water","Energy"]:_tag(row,"Utilities")
		if category in ["Timber","Stone","Minerals","Goods","Advanced"]:_tag(row,"Materials")
		if category in ["Industry","Craft"]:_tag(row,"Tools")
		if category=="Aquatic":_tag(row,"Animals")
		if category in ["Transport","Water","Stone"]:_tag(row,"Landscape")
func _grant(node:Dictionary,tech:String,catalog)->void:
	if tech.is_empty() or tech in starter or tech in node.grants:return
	node.grants.append(tech)
	var info:Dictionary=catalog.technology(tech)
	technology_names[tech]=str(info.get("name",tech))

func bind(owner,catalog,base:Array)->void:
	nodes.clear();gates.clear();technology_names.clear();starter=base.duplicate();ages=owner.ERA_ORDER.duplicate()
	_node("medicine_novice","Novice Medicine",0,3).methods.append("Staff researched care shelters for eligible expectant residents, mothers, children and recovering residents with owned supportive supplies.")
	_node("medicine_intermediate","Intermediate Medicine",ages.find("Medieval"),8,"medicine_novice").methods.append("Open researched targeted treatment clinics with four paid supportive visits per available named care shift.")
	_node("medicine_advanced","Advanced Medicine",ages.find("Industrial"),16,"medicine_intermediate").methods.append("Open researched targeted specialist centers with six paid-support visits; use owned plantain leaf and linen cloth per patient.")
	_node("education_school","Elementary Education",ages.find("Classical"),6).methods=["One point per 30 game years while at least one elementary school is operational; duplicates do not increase output."]
	_node("education_advanced","High School & Advanced Education",ages.find("Classical"),10,"education_school").methods=["One point per 25 game years while at least one high school or academy is operational; duplicates share a single clock."]
	_node("education_university","University & Applied Research",ages.find("Industrial"),18,"education_advanced").methods=["One point per 15 game years while at least one university is operational.", "Research institutes accelerate only operational education clocks: strongest institute applies 3%, 10% or 20%; no stacking."]
	# Modern support is a real new research-family gate, not a free age
	# unlock or an independent point producer. Legacy purchases are retained.
	if not owner.definition("BLD-000900").is_empty() and ResearchSupport.matches(owner.definition("BLD-000900"),owner):
		_node(ResearchSupport.ADVANCED_GATE,"Advanced Research Facilitation",ages.find("Modern"),20,"education_university").methods=["Staff one operational modern research facility with a willing prior high-school graduate. Up to 20% acceleration replaces weaker institutes; no independent point or specialty recipe grant."]
	if not owner.definition("BLD-000910").is_empty() and ResearchSupport.matches(owner.definition("BLD-000910"),owner):
		_node(ResearchSupport.SPACE_GATE,"Terrestrial Space Studies",ages.find("Space Age"),20,ResearchSupport.ADVANCED_GATE).methods=["Enable actual land-based research study facilities, staffed by willing previously graduated high-school mentors. Maximum +20% existing education clock only; no actual orbital facility, spacecraft or travel."]
	# Currency has one ordered ladder. The authoritative economy keeps a
	# single OriginCoin ledger, switching representation without creating
	# money on unlock. Currency is optional; barter remains available.
	var currencies:Array=[
		["currency_cloth","OriginCoin · Cloth Currency","Stone Age",1,"","Enable OriginCoin in cloth form. No money existed before this research; currency does not grant free resources."],
		["currency_metal","OriginCoin · Metal Coins","Copper Age",2,"currency_cloth","Convert the existing OriginCoin currency form to metal coins without changing balances. In Bronze Age or later, unlock paid purchase of limited cast bronze at a completed researched trade site; no free stock."],
		["currency_paper","OriginCoin · Paper Notes","Classical",3,"currency_metal","Convert the same OriginCoin balances to paper currency."],
		["currency_digital","OriginCoin · Digital Currency","Modern",5,"currency_paper","Enable digital OriginCoin after cloth, metal and paper research. Existing balances remain conserved. In Modern or later, unlock paid purchase of limited aluminum ingot at a completed researched trade site; no passive replenishment. Modern industry research additionally opens four finite electrical hardware offers used for one commissioned feeder."]
	]
	for entry in currencies:
		var currency:=_node(str(entry[0]),str(entry[1]),ages.find(entry[2]),int(entry[3]),str(entry[4]))
		currency["cost"]=int(entry[3]);currency["legacy_cost"]=0
		currency.methods=[entry[5]]
		_tag(currency,"Currency");_tag(currency,"Economy");_tag(currency,"Goods")
	if not owner.definition("BLD-000085").is_empty():
		var method:=_node("animal_processing","Animal Processing Methods",ages.find("Neolithic"),3)
		method.methods=["Specialist fat, bone and sinew recovery at a Smoke-Curing Hut; owned stone blanks required.","Feather collection after Bronze Age with an operational Felt-Making Workshop and owned stone blank."]
		_tag(method,"Animals");_tag(method,"Tools");_tag(method,"Materials");_tag(method,"Clothes")
	if not owner.definition("BLD-000036").is_empty():
		var watch:=_node("safety_watch","Community Safety & Watch",ages.find("Neolithic"),3)
		watch.methods=["Staffed watchtower, organized watch officers and stronger theft prevention."]
		var police:=_node("safety_police","Police & Public Safety",ages.find("Classical"),5,"safety_watch")
		police.methods=["Operational police station, police-officer duty, stronger deterrence and stolen stock recovery."]
	if not owner.definition("PBL-000115").is_empty():
		_node("agriculture_basic","Field Cultivation Methods",ages.find("Neolithic"),3)
		_node("agriculture_irrigated","Irrigated Crop Methods",ages.find("Neolithic"),3,"agriculture_basic")
		_node("agriculture_specialized","Specialized Fibre & Oilseed Crops",ages.find("Copper Age"),5,"agriculture_basic")
		# These are new actual field methods, not retroactively required
		# prerequisites for previously purchased agriculture or farm plans.
		if YoungHarvest.supported(owner,catalog):
			var young:=_node(YoungHarvest.GATE,"Selective Young Crop Harvest",ages.find(YoungHarvest.ERA),0,"agriculture_basic")
			young.methods=["Harvest carrots, turnips, beetroot, radishes, lettuce, spinach, parsnips and kale where available from 40% suitable growth instead of 60%. Useful when a poor season threatens your harvest. Remaining growth is sacrificed; no extra seeds or yield, no grain or fruit bonus."]
			_tag(young,"Food");_tag(young,"Plants")
		var seed_selection:=_node(SeedEfficiency.SELECTION,"Seed Grading & Spacing",ages.find(SeedEfficiency.SELECTION_ERA),0,"agriculture_basic")
		seed_selection.methods=["Reduce owned field propagation stock required for future sowings by up to 10%; whole-unit rounding, one-unit minimum, original crop labor, weather, seasons and yield remain."]
		var seed_precision:=_node(SeedEfficiency.PRECISION,"Precision Seed Allocation",ages.find(SeedEfficiency.PRECISION_ERA),0,SeedEfficiency.SELECTION)
		seed_precision.methods=["Reduce owned field propagation stock by up to 20%, replacing the earlier rate (no stacking). Manual/automatic sowing and seed-reserve estimates use the same exact cost; earlier paid cycles remain unchanged."]
	# Mechanical effects are executed by the construction authority; these
	# entries unlock real methods, not additional copies of the same assets.
	var construction_levels:Dictionary={
		"construction_organization":[ "Organized Construction", "Neolithic", 3, "", "Unlock construction apprenticeship buildings and specialist builder profession; an operational training workplace enables up to 5% faster construction."],
		"construction_methods":[ "Advanced Construction Methods", "Classical", 6, "construction_organization", "Up to 10% faster construction; specialist builder bonus requires operational training; total capped at 20%."],
		"construction_mechanization":[ "Construction Mechanization", "Industrial", 12, "construction_methods", "Up to 20% faster construction and engineering apprenticeship; total speed bonus capped at 20%."],
		"material_efficiency":[ "Material Efficiency", "Copper Age", 4, "", "Reduce construction material requirements by up to 5%."],
		"material_efficiency_advanced":[ "Advanced Material Efficiency", "Industrial", 10, "material_efficiency", "Reduce construction material requirements by up to 10%."],
		"material_precision_prefab":[ "Precision Prefabrication", "Modern", 0, "material_efficiency_advanced", "Reduce new construction material requirements by up to 15% through standardized components; existing paid plans keep their original accepted costs."],
		"material_modular_fabrication":[ "Modular Fabrication", "Space Age", 0, "material_precision_prefab", "Reduce new construction material requirements by up to 20%; whole-unit rounding and minimum one unit per required material prevent free construction."],
		"demolition_salvage":[ "Demolition Salvage", "Neolithic", 3, "", "Recover 20% of a completed building's consumed construction materials."],
		"demolition_recovery":[ "Organized Demolition Recovery", "Classical", 6, "demolition_salvage", "Recover 35% of a completed building's consumed construction materials."],
		"demolition_recycling":[ "Demolition Recycling", "Industrial", 12, "demolition_recovery", "Recover up to 50% of a completed building's consumed construction materials."]
	}
	for id in construction_levels:
		var level:Array=construction_levels[id]
		var method:=_node(id,level[0],ages.find(level[1]),level[2],level[3])
		method.methods=[level[4]]
		_tag(method,"Buildings");_tag(method,"Materials");_tag(method,"Industry");_tag(method,"Tools")
		if id.begins_with("construction_"):_tag(method,"People")
	if not owner.definition("LGT-000006").is_empty():
		var lighting:=_node("outdoor_lighting","Outdoor Fire Lighting",ages.find("Neolithic"),3)
		lighting.methods=["Build actual funded outdoor fire fixtures. Each lit night consumes owned fuel.","Install the historical stationary stone lamp with separately paid stone/wick. Each funded night requires an owned deer fat game-stock unit."];_tag(lighting,"Lighting")
		var oil:=_node("outdoor_oil_lighting","Outdoor Oil Lighting",ages.find("Bronze Age"),5,"outdoor_lighting")
		oil.methods=["Fund actual oil lanterns with owned sesame oil. No electricity or automatic fuel.","Install the separately paid original clay wick lamp and stationary ceramic urn after completing their own historical sites."];_tag(oil,"Lighting")
	if not owner.definition("BLD-001341").is_empty():
		_node("family_1_industry","Neolithic Industry",ages.find("Neolithic"),5)
		var portable:=_node("portable_shelters","Portable Fabric Shelters",ages.find("Neolithic"),5,"family_1_industry")
		portable.methods=["Pack, carry and re-erect the same owned shelter through actual named builder shifts."];_tag(portable,"Housing")
	if not owner.definition("BLD-001703").is_empty():
		var surface:=_node("surface_collection","Specialized Surface Collection",ages.find("Neolithic"),3)
		surface.methods=["Work a selected finite local geological source using available willing named collectors. No deep mining."];_tag(surface,"Materials")
	for d in owner.definitions():
		var rank:=maxi(0,ages.find(Camp.required(d,ages,true)))
		var gate:String=SPECIAL.get(d.id,"")
		if EarlyCraft.NEW_GATES.has(str(d.id)):
			var grant:Array=EarlyCraft.NEW_GATES[str(d.id)]
			gate=str(grant[0]);_node(gate,str(grant[1]),int(grant[2]),int(grant[3]))
		if PracticalSchool.alias_matches(d,owner):gate=PracticalSchool.gate(str(d.id))
		if ResearchSupport.matches(d,owner):gate=ResearchSupport.gate(str(d.id))
		if SolarLight.matches(d,owner):
			gate=SolarLight.GATE
			_node(gate,"Modern Industry",ages.find("Modern"),19)
		if NoticeBoard.health_has(str(d.id)) and NoticeBoard.matches(d):gate=NoticeBoard.health_gate(str(d.id))
		if Census.has(str(d.id)):
			gate=Census.GATE
			_node(gate,"Neolithic Industry",ages.find("Neolithic"),5)
		if d.id==MetalWorks.PIT:
			gate="family_1_energy"
			_node(gate,"Neolithic Fuel",ages.find("Neolithic"),5)
		if PortableCatalog.has(str(d.id)):gate="portable_shelters"
		if MasonryCatalog.has(str(d.id)):
			gate="family_1_industry" if str(d.id) in ["BLD-000251","BLD-000271"] else str(gates.get(MasonryCatalog.station(str(d.id)),"family_1_industry"))
			_node(gate,"Neolithic Industry",ages.find("Neolithic"),5)
		if SnackCatalog.has(str(d.id)):
			gate=SnackCatalog.gate(str(d.id))
			_node(gate,str(ages[rank])+" Food",rank,3+rank*2)
		if SurfaceCatalog.has(str(d.id)) and "research.surface_collection" in d.techs:gate="surface_collection"
		if Lights.has(str(d.id)):
			if "research.outdoor_oil_lighting" in d.techs:gate="outdoor_oil_lighting"
			elif "research.outdoor_lighting" in d.techs:gate="outdoor_lighting"
		# Same production family grants all its genuinely supported variant
		# blueprints; each variant still respects its own minimum building era.
		if bool(d.get("procedural_industry",false)) or bool(d.get("procedural_recipe_variant",false)):gate=str(gates.get(d.get("recipe_station",""),gate))
		if gate.is_empty():
			var needed:=false
			for tech in d.techs:
				if tech not in starter:needed=true
			if rank==0 and not needed:continue
			var domain:=_family(str(d.name),str(d.role))
			gate="family_%d_%s"%[rank,domain]
			_node(gate,str(ages[rank])+" "+domain.capitalize(),rank,3+rank*2)
		var row:Dictionary=nodes[gate]
		_tag(row,"Buildings")
		_tag(row,"Education" if gate.begins_with("education_") else ("Medical" if gate.begins_with("medicine_") else _family(str(d.name),str(d.role)).capitalize()))
		var display_name:String=str(d.name)
		if d.id=="BLD-910003":display_name="Starter Clinic · Restoration Infirmary"
		elif d.id=="PBL-000045":display_name="Elementary School · Schoolhouse"
		elif d.id=="BLD-910011":display_name="High School · Academy"
		gates[d.id]=gate;row.buildings.append({"id":d.id,"name":display_name,"era":Camp.required(d,ages,true)})
		for tech in d.techs:_grant(row,str(tech),catalog)
	for rank in ages.size():
		for recipe in catalog.list_recipes(ages[rank]):
			# Commissioned routes belong only to their actual station and own
			# era. A historical catalog prefix without that new station must
			# not grow phantom later families or alter old prerequisites.
			if MetalWorks.has(str(recipe.workstation)) and (not gates.has(str(recipe.workstation)) or str(recipe.era)!=str(ages[rank])):continue
			var tech:String=str(recipe.tech)
			if tech in starter:continue
			var gate:String=str(gates.get(recipe.workstation,""))
			# Research the whole family, never one building at a time. A
			# later-era recipe still needs its genuine later-era branch.
			if gate.is_empty() or int(nodes[gate].rank)<rank:
				var domain:=_family(str(recipe.name),"",tech)
				gate="family_%d_%s"%[rank,domain]
				_node(gate,str(ages[rank])+" "+domain.capitalize(),rank,3+rank*2)
			_grant(nodes[gate],tech,catalog)
			# Catalog list_recipes includes earlier eras; index each recipe on
			# its own actual era only, without changing existing grant IDs.
			if str(recipe.era)==str(ages[rank]):
				var row:Dictionary=nodes[gate]
				row.recipes.append({"id":recipe.id,"name":recipe.name})
				for output in recipe.outputs:
					var output_category:String=str(catalog.resource(str(output)).get("category",""))
					var category:String=StockGroups.MAP.get(output_category,"")
					_tag(row,category)
					if output_category=="Textile products":_tag(row,"Clothes")
				_tag(row,"Craft")
	for id in nodes:
		var row:Dictionary=nodes[id]
		if id.begins_with("medicine_"):_tag(row,"Medical")
		if id.begins_with("education_"):_tag(row,"Education")
		if id.begins_with("safety_"):_tag(row,"Safety");_tag(row,"People")
		if id.begins_with("agriculture_"):
			_tag(row,"Plants");_tag(row,"Food")
			if id=="agriculture_specialized":_tag(row,"Materials");_tag(row,"Clothes")
		for b in row.buildings:
			if b.id in INSTITUTES:_tag(row,"Education")
		_tag_asset_domains(row)
		row.categories.sort()
	# Each advancing generic technology domain requires its preceding
	# available tier; explicit special branches use their own predecessors.
	var preceding:Dictionary={}
	for rank in ages.size():
		for id in nodes:
			if not str(id).begins_with("family_") or int(nodes[id].rank)!=rank:continue
			var domain:=_branch(str(id))
			nodes[id].prior=HISTORIC_GENERIC_PRIORS.get(id,preceding.get(domain,""))
			preceding[domain]=id
	if owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled() and nodes.has("construction_mechanization") and not owner.definition("BLD-000016").is_empty() and not owner.definition("BLD-000019").is_empty():
		var allocation:=_node("residential_allocation","Residential Allocation",ages.find("Industrial"),0,"construction_mechanization")
		allocation.methods=["Enable explicitly reviewed road-front housing parcels. Real shelter shortages and available supplies may authorize one ordinary paid home construction at a time. No free homes or automatic residents."]
		_tag(allocation,"Housing");_tag(allocation,"Buildings");allocation.categories.sort()
	if nodes.has(InventoryReserves.PRIOR) and InventoryReserves.supported(owner,catalog):
		var reserves:=_node(InventoryReserves.GATE,"Inventory Reserve Planning",ages.find(InventoryReserves.ERA),0,InventoryReserves.PRIOR)
		reserves.methods=["Protect two different recipe ingredients in each workshop repeat rule. Automated batches wait whenever either retained stock floor would be crossed. Manual crafting remains an explicit choice; no free goods or faster production."]
		_tag(reserves,"Industry");_tag(reserves,"Goods");_tag(reserves,"Craft");_tag(reserves,"Storage");reserves.categories.sort()
	var building_status:Dictionary={}
	var supported_recipes:Dictionary={}
	var required_techs:Dictionary={}
	for d in owner.definitions():
		var evidence:=Playability.building(d,catalog,owner)
		building_status[d.id]=evidence
		if evidence.status!=Playability.PLAYABLE:continue
		for tech in d.techs:required_techs[tech]=true
		for recipe in evidence.recipe_ids:supported_recipes[recipe]=true
	for id in supported_recipes:
		var q:Dictionary=catalog.recipe(id)
		if not q.is_empty():required_techs[q.tech]=true
	Playability.classify_research(nodes,building_status,supported_recipes,required_techs)
	if building_status.get("PBL-000147",{}).get("status")==Playability.PLAYABLE and nodes.has("family_8_energy"):nodes["family_8_energy"].methods.append("Operate paid local district heat and dry-air evaporative cooling after construction; protects drinking water first.")
	_reindex()
	if owner.has_method("set_research_gates"):owner.set_research_gates(gates)

func techs()->Array:
	var result:=starter.duplicate()
	var seen:Dictionary={}
	for tech in starter:seen[tech]=true
	for tech in legacy:
		if not seen.has(tech):result.append(tech);seen[tech]=true
	for id in purchased:
		var token:="research."+str(id)
		if not seen.has(token):result.append(token);seen[token]=true
		for tech in nodes[id].grants:
			if not seen.has(tech):result.append(tech);seen[tech]=true
	return result
func points()->int:return earned-spent
func locked_building(id:String)->String:
	var gate:String=gates.get(id,"")
	return "" if gate.is_empty() or purchased.has(gate) else str(nodes[gate].name)
## Exact read-only gate identity for a genuinely operational building.
## A named family may also contain decorative reference rows; those must
## never be advertised as unlockable construction by a UI shortcut.
func locked_playable_building_family(id:String)->String:
	if not catalog_valid:return ""
	var family:=str(gates.get(id,""))
	if not nodes.has(family) or purchased.has(family):return ""
	var row:Dictionary=nodes[family]
	if row.get("playability")!=Playability.PLAYABLE:return ""
	return family if row.buildings.any(func(b):return b.id==id and b.get("playability")==Playability.PLAYABLE) else ""

func active_tiers(owner,population:int,practical_staffed:Array=[])->Dictionary:
	var active:Dictionary={}
	if population<=0:return active
	for record in owner.list_instances():
		if PracticalSchool.requires_mentor(str(record.definition_id)) and record.id not in practical_staffed:continue
		if PracticalSchool.is_alias(str(record.definition_id)) and not PracticalSchool.alias_entitled(owner,record):continue
		var tier:String=SCHOOL_TIERS.get(record.definition_id,"")
		if not tier.is_empty() and not active.has(tier) and owner.is_operational(record.id):active[tier]=true
	return active
func institute_bonus(owner,population:int,staffed:Array=[])->int:
	if population<=0:return 0
	var bonus:=0
	for record in owner.list_instances():
		if INSTITUTES.has(record.definition_id) and owner.is_operational(record.id):
			bonus=maxi(bonus,int(INSTITUTES[record.definition_id]))
			if bonus>=MAX_BONUS:return MAX_BONUS
		elif str(record.id) in staffed and ResearchSupport.entitled(owner,record) and owner.is_operational(record.id) and ResearchSupport.observation_eligible(owner,record,owner.current_day()):
			bonus=maxi(bonus,ResearchSupport.bonus(str(record.definition_id)))
	return bonus
func advance_day(day:int,owner,population:int,practical_staffed:Array=[])->void:
	if day!=last_day+1:return
	var active:=active_tiers(owner,population,practical_staffed)
	var bonus:=institute_bonus(owner,population,practical_staffed)
	for tier in TIER_YEARS:
		if not active.has(tier):continue
		var interval:int=int(TIER_YEARS[tier])*DAYS_PER_YEAR*WORK_PER_DAY
		var before:int=tier_work[tier]
		tier_work[tier]+=WORK_PER_DAY+bonus
		@warning_ignore("integer_division")
		earned+=int(tier_work[tier])/interval-before/interval
	if active.is_empty() and population>0:
		var before:int=fallback_work
		fallback_work+=WORK_PER_DAY
		@warning_ignore("integer_division")
		earned+=fallback_work/FALLBACK_INTERVAL-before/FALLBACK_INTERVAL
	last_day=day
func tier_view(owner,population:int,practical_staffed:Array=[])->Array:
	var active:=active_tiers(owner,population,practical_staffed)
	var rows:Array=[]
	var speed:=WORK_PER_DAY+institute_bonus(owner,population,practical_staffed)
	for tier in TIER_YEARS:
		var interval:int=TIER_YEARS[tier]*DAYS_PER_YEAR*WORK_PER_DAY
		var progress:int=int(tier_work[tier])%interval
		rows.append({"id":tier,"name":TIER_LABELS[tier],"years":TIER_YEARS[tier],"active":active.has(tier),"progress_days":float(progress)/WORK_PER_DAY,"remaining_days":ceili(float(interval-progress)/speed)})
	var fallback_progress:int=fallback_work%FALLBACK_INTERVAL
	rows.append({"id":"fallback","name":"Unaided discovery","years":FALLBACK_YEARS,"active":population>0 and active.is_empty(),"progress_days":float(fallback_progress)/WORK_PER_DAY,"remaining_days":ceili(float(FALLBACK_INTERVAL-fallback_progress)/WORK_PER_DAY)})
	return rows
# Presentation arithmetic only. The real 180-second civil month calendar
# has variable day lengths; avoid counting days in a large forecast loop.
static func _clock_position_1x(day:int)->float:
	var date:=Calendar.date(day)
	var ordinal:=(int(date.year)-1)*12+int(date.month)
	return float(ordinal)*Calendar.MONTH_SECONDS+float(int(date.day)-1)*Calendar.MONTH_SECONDS/float(date.month_days)

# Report the next earned point if the current active clocks remain
# unchanged. One daily survival receipt is a conditional lower-bound
# workload, not a predicted rate: other transactions/owner caps may stop
# progress sooner. No simulation state, ledger or research balance changes.
static func horizon_summary(tiers:Array,day:int,receipt_remaining:int)->Dictionary:
	var best:=-1;var names:Array[String]=[]
	for tier in tiers:
		if not bool(tier.get("active",false)):continue
		var remaining:=int(tier.get("remaining_days",0))
		if remaining<=0:continue
		if best<0 or remaining<best:best=remaining;names.clear();names.append(str(tier.name))
		elif remaining==best:names.append(str(tier.name))
	var slots:=maxi(0,receipt_remaining)
	if best<0:return {"active":false,"as_of_day":day,"receipt_remaining":slots}
	return {"active":true,"as_of_day":day,"tier_names":names,"remaining_days":best,"real_seconds_1x":maxf(0.0,_clock_position_1x(day+best)-_clock_position_1x(day)),"receipt_remaining":slots,"other_receipts_if_daily_survival":slots-best}

func buy(id:String,rank:int,day:int)->Dictionary:
	if not catalog_valid:return {"ok":false,"reason":"Research catalog is invalid"}
	if not nodes.has(id) or purchased.has(id):return {"ok":false,"reason":"Unknown or already researched family"}
	var row:Dictionary=nodes[id]
	if row.get("playability")==Playability.REFERENCE:return {"ok":false,"reason":"Reference-only research; no implemented operational unlock"}
	if day!=last_day or rank<int(row.rank):return {"ok":false,"reason":"Requires "+str(ages[row.rank])+" and a completed day"}
	if not str(row.prior).is_empty() and not purchased.has(row.prior):return {"ok":false,"reason":"Requires "+str(nodes[row.prior].name)}
	if points()<int(row.cost):return {"ok":false,"reason":"Not enough research points"}
	spent+=int(row.cost);purchased[id]=day
	return {"ok":true,"reason":str(row.name)+" researched","buildings":int(row.get("playable_building_count",row.buildings.size())),"reference_buildings":row.buildings.size()-int(row.get("playable_building_count",row.buildings.size())),"grants":row.grants.size(),"methods":row.methods.size()}
func _branch(id:String)->String:
	if id.begins_with("family_"):return id.get_slice("_",2)
	if id.begins_with("outdoor_"):return "lighting"
	return id.get_slice("_",0)

var _grant_count:=0
var _recipe_count:=0
var _playable_count:=0
func _reindex()->void:
	var grant_ids:Dictionary={}
	var recipe_ids:Dictionary={}
	branches.clear();node_order.clear();category_order.clear();branch_order.clear();branch_ids.clear();category_ids.clear();search_index.clear();_playable_count=0
	# Build once rather than sorting and deep-copying the full catalog on
	# every HUD refresh. Stable rank/name/id ordering supports pagination.
	node_order=nodes.keys()
	node_order.sort_custom(func(a,b):
		var na:Dictionary=nodes[a];var nb:Dictionary=nodes[b]
		if na.rank!=nb.rank:return int(na.rank)<int(nb.rank)
		if na.name!=nb.name:return str(na.name)<str(nb.name)
		return str(a)<str(b))
	for id in node_order:
		var row:Dictionary=nodes[id]
		var branch:=_branch(str(id))
		var purpose:String=BRANCH_PURPOSE.get(branch,"Settlement development and production methods.")
		if not branches.has(branch):
			branches[branch]={"id":branch,"name":branch.capitalize(),"purpose":purpose,"count":0,"playable_count":0,"reference_count":0}
		branches[branch].count+=1
		if not branch_order.has(branch):branch_order[branch]=[]
		branch_order[branch].append(id)
		if row.get("playability")==Playability.PLAYABLE:
			branches[branch].playable_count+=1;_playable_count+=1
		else:branches[branch].reference_count+=1
		row["branch_id"]=branch
		row["description"]=purpose+" Research this family once to unlock supported buildings, recipes and methods; reference designs remain non-operational. Era, resources and labor may still be required."
		row["unlock_technologies"]=[]
		for grant in row.grants:
			grant_ids[grant]=true
			row.unlock_technologies.append({"id":grant,"name":technology_names.get(grant,grant)})
		for category in row.categories:
			if not category_order.has(category):category_order[category]=[]
			category_order[category].append(id)
		var words:PackedStringArray=[row.name,row.description,str(id),str(ages[row.rank])," ".join(row.categories)]
		for b in row.buildings:words.append(str(b.name)+" "+str(b.id))
		for r in row.recipes:
			recipe_ids[r.id]=true
			words.append(str(r.name)+" "+str(r.id))
		for method in row.methods:words.append(str(method))
		for technology in row.unlock_technologies:words.append(str(technology.name)+" "+str(technology.id))
		search_index[id]=" ".join(words).to_lower()
	branch_ids=branches.keys();branch_ids.sort()
	category_ids=category_order.keys();category_ids.sort();category_ids.push_front("All")
	_grant_count=grant_ids.size()
	_recipe_count=recipe_ids.size()
	catalog_valid=nodes.size()<=MAX_NODES and branches.size()<=MAX_BRANCHES
	if not catalog_valid:push_error("Research catalog exceeds documented capacity")

## Classify using the same actual conditions as the purchase command; do not
## copy large node descriptions until the status/branch/search page matches.
func _research_status(id:String,row:Dictionary,rank:int,balance:int)->String:
	if purchased.has(id):return "researched"
	if row.get("playability")==Playability.REFERENCE:return "reference"
	if rank<int(row.rank) or (not str(row.prior).is_empty() and not purchased.has(row.prior)) or balance<int(row.cost):return "locked"
	return "ready"

## Single-row lookup needs no shared cache. Accumulate once on the
## backward walk and retain only eight IDs from its earliest steps.
func _single_path_totals(id:String)->Array:
	var seen:Dictionary={}
	var at:=id
	var steps:=0;var cost:=0;var highest_rank:=0
	var first:Array[String]=[]
	while not at.is_empty() and not purchased.has(at):
		if seen.has(at) or not nodes.has(at) or nodes[at].get("playability")==Playability.REFERENCE:return []
		seen[at]=true
		var row:Dictionary=nodes[at]
		steps+=1;cost+=int(row.cost);highest_rank=maxi(highest_rank,int(row.rank))
		first.append(at)
		if first.size()>MAX_PATH_PREVIEW:first.pop_front()
		at=str(row.prior)
	first.reverse()
	return [steps,cost,highest_rank,first]

## One sparse projection cache per page query: [steps, cost, highest
## required rank, earliest <= 8 step IDs]. Cache the requested node and
## every 32nd ancestor, bounding extra allocations while allowing nearby
## paths to reuse the exact same ancestor proof. Never retain a cache
## across purchases, restored owners or HUD queries.
func _path_totals(id:String,memo:Variant)->Array:
	if not nodes.has(id) or nodes[id].get("playability")==Playability.REFERENCE:return []
	if purchased.has(id):return [0,0,0,[]]
	if memo==null:return _single_path_totals(id)
	var base:Array=[0,0,0,[]]
	var trail:Array[String]=[]
	var seen:Dictionary={}
	var at:=id
	while not at.is_empty() and not purchased.has(at):
		if memo.has(at):
			base=memo[at];break
		if seen.has(at) or not nodes.has(at) or nodes[at].get("playability")==Playability.REFERENCE:
			base=[];break
		seen[at]=true;trail.append(at);at=str(nodes[at].prior)
	if base.is_empty():
		for key in trail:memo[key]=[]
		return []
	var steps:=int(base[0]);var cost:=int(base[1]);var highest_rank:=int(base[2])
	var first:Array=base[3]
	for i in range(trail.size()-1,-1,-1):
		var key:=trail[i]
		var step:Dictionary=nodes[key]
		steps+=1;cost+=int(step.cost);highest_rank=maxi(highest_rank,int(step.rank))
		if first.size()<MAX_PATH_PREVIEW:
			first=first.duplicate();first.append(key)
		if i%PATH_MEMO_STRIDE==0 or i==trail.size()-1:memo[key]=[steps,cost,highest_rank,first]
	return [steps,cost,highest_rank,first]

## Compute the genuinely still-unpaid chain. Stop at a paid predecessor:
## historical purchases may legitimately have skipped a now-required tier.
## This is a read-only projection, never a multi-family purchase.
func _remaining_path(id:String,rank:int,balance:int,memo:Variant=null)->Dictionary:
	var totals:=_path_totals(id,memo)
	if totals.is_empty():return {}
	var first:Array[Dictionary]=[]
	for key in totals[3]:
		var step:Dictionary=nodes[key]
		first.append({"id":str(key),"name":str(step.name),"era":str(ages[step.rank]),"cost":int(step.cost)})
	var count:=int(totals[0]);var cost:=int(totals[1]);var required_rank:=int(totals[2])
	return {"remaining_steps":count,"total_cost":cost,"shortfall":maxi(0,cost-balance),"era":str(ages[required_rank]) if required_rank>rank else "","next_steps":first,"omitted_steps":count-first.size()}

## Exact ID navigation does not scan the catalog. Branch/category queries use
## the smallest sorted index and apply any remaining intersection below.
## The source order stays identical to node_order.
func _query_source(category:String,branch:String,exact_id:String,exact:bool)->Array:
	if exact:return [exact_id] if nodes.has(exact_id) else []
	var by_category:Array=node_order if category=="All" else category_order.get(category,[])
	if branch.is_empty():return by_category
	var by_branch:Array=branch_order.get(branch,[])
	return by_branch if by_branch.size()<by_category.size() else by_category

func query(owner,rank:int,population:int,category:String="All",offset:int=0,limit:int=MAX_PAGE,search:String="",branch:String="",practical_staffed:Array=[],status_filter:String="all")->Dictionary:
	var rows:Array=[]
	var categories:Array=category_ids.duplicate()
	var branch_rows:Array=[]
	# Static playable totals come from bind-time classification. Recount
	# only the paid families, never traverse the whole catalog for each branch.
	var paid_branches:Dictionary={};var paid_playable:=0
	for id in purchased:
		if not nodes.has(id) or nodes[id].get("playability")!=Playability.PLAYABLE:continue
		var key:=str(nodes[id].branch_id)
		paid_branches[key]=int(paid_branches.get(key,0))+1;paid_playable+=1
	for key in branch_ids:
		var row:Dictionary=branches[key].duplicate()
		row["purchased_playable_count"]=int(paid_branches.get(key,0));branch_rows.append(row)
	var needle:=search.to_lower().strip_edges().left(128)
	# The mobile prerequisite button uses an exact stable identity. General
	# player searches still match descriptions, names, grants and buildings.
	var exact_id:=needle.substr(3) if needle.begins_with("id:") else ""
	var source:=_query_source(category,branch,exact_id,needle.begins_with("id:"))
	var begin:=maxi(0,offset);var page_limit:=clampi(limit,1,MAX_PAGE);var total:=0
	var status_counts:Dictionary={"all":0,"ready":0,"locked":0,"researched":0,"reference":0}
	var balance:=points()
	var path_memo:Variant=null if needle.begins_with("id:") or page_limit==1 else {}
	if catalog_valid:
		for id in source:
			if not branch.is_empty() and nodes[id].branch_id!=branch:continue
			if category!="All" and category not in nodes[id].categories:continue
			if not needle.is_empty() and not needle.begins_with("id:") and not str(search_index[id]).contains(needle):continue
			var status:=_research_status(str(id),nodes[id],rank,balance)
			status_counts.all+=1;status_counts[status]+=1
			if status_filter!="all" and status!=status_filter:continue
			if total>=begin and rows.size()<page_limit:
				var n:Dictionary=nodes[id].duplicate(true)
				n["era"]=ages[n.rank];n["unlocked"]=purchased.has(id)
				n["prerequisite"]=str(nodes[n.prior].name) if not str(n.prior).is_empty() else ""
				# Navigation only: an already researched family, or a terminal
				# reference, must not offer a misleading unlock shortcut.
				n["missing_prerequisite_id"]=str(n.prior) if status=="locked" and not str(n.prior).is_empty() and not purchased.has(n.prior) else ""
				var missing:=PackedStringArray()
				if not n.unlocked:
					if n.get("playability")==Playability.REFERENCE:missing.append("Reference only — no implemented operational unlock")
					if rank<int(n.rank):missing.append("Reach "+str(n.era))
					if not str(n.prior).is_empty() and not purchased.has(n.prior):missing.append("Research "+str(n.prerequisite))
					var shortfall:=int(n.cost)-balance
					if shortfall>0:missing.append("Earn %d more RP"%shortfall)
				n["requirements_left"]=missing
				n["ready"]=not n.unlocked and missing.is_empty()
				n["status"]=status
				n["remaining_path"]=_remaining_path(str(id),rank,balance,path_memo)
				n["paid_cost"]=int(n.legacy_cost) if historical_purchases.has(id) else (int(n.cost) if n.unlocked else 0)
				n["legacy_cost_preserved"]=historical_purchases.has(id)
				n.erase("legacy_cost");n.erase("legacy_prior")
				rows.append(n)
			total+=1
	return {"points":points(),"earned":earned,"spent":spent,"tiers":tier_view(owner,population,practical_staffed),"institute_bonus":institute_bonus(owner,population,practical_staffed),"categories":categories,"branches":branch_rows,"nodes":rows,"starter_school":STARTER_SCHOOL,"total":total,"offset":begin,"next_offset":begin+rows.size() if begin+rows.size()<total else -1,"purchased_count":purchased.size(),"grant_count":_grant_count,"recipe_count":_recipe_count,"gated_building_count":gates.size(),"node_count":nodes.size(),"playable_node_count":_playable_count,"reference_node_count":nodes.size()-_playable_count,"purchased_playable_count":paid_playable,"branch_count":branches.size(),"max_nodes":MAX_NODES,"max_branches":MAX_BRANCHES,"catalog_valid":catalog_valid,"status_counts":status_counts,"status_filter":status_filter}

func view(owner,rank:int,population:int,practical_staffed:Array=[])->Dictionary:
	return query(owner,rank,population,"All",0,MAX_PAGE,"","",practical_staffed)

func snapshot()->Dictionary:return {"schema":4,"earned":earned,"spent":spent,"last_day":last_day,"purchased":purchased.duplicate(true),"legacy":legacy.duplicate(),"previous_earned":previous_earned,"tier_work":tier_work.duplicate(true),"fallback_work":fallback_work,"historical_purchases":historical_purchases.duplicate(true)}
func _integer(value:Variant,low:int,high:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and int(value)>=low and int(value)<=high
func restore(raw:Variant,day:int,rank:int,old_skills:Array)->bool:
	if raw==null:
		# Preserve skills already obtained before research existed; no retroactive points.
		last_day=day
		for tech in old_skills:
			if tech not in starter and tech not in legacy:legacy.append(tech)
		return true
	if not raw is Dictionary or not _integer(raw.get("schema"),1,4) or raw.size()!=(6 if raw.schema==1 else (8 if raw.schema==2 else (9 if raw.schema==3 else 10))) or not _integer(raw.get("last_day"),day,day) or not _integer(raw.get("earned"),0,day*LEGACY_MAX_DAILY) or not _integer(raw.get("spent"),0,int(raw.earned)) or not raw.get("purchased") is Dictionary or not raw.get("legacy") is Array:return false
	var inherited:int=int(raw.earned)
	var restored_work:Dictionary={"starter":0,"elementary":0,"high":0,"university":0}
	var restored_fallback:=0
	if raw.schema>=2:
		if not _integer(raw.get("previous_earned"),0,int(raw.earned)) or not raw.get("tier_work") is Dictionary or raw.tier_work.size()!=TIER_YEARS.size():return false
		inherited=int(raw.previous_earned)
		var total:int=inherited
		for tier in TIER_YEARS:
			if not _integer(raw.tier_work.get(tier),0,day*(WORK_PER_DAY+MAX_BONUS)):return false
			restored_work[tier]=int(raw.tier_work[tier])
			@warning_ignore("integer_division")
			total+=int(restored_work[tier])/(int(TIER_YEARS[tier])*DAYS_PER_YEAR*WORK_PER_DAY)
		if raw.schema>=3:
			if not _integer(raw.get("fallback_work"),0,day*WORK_PER_DAY):return false
			restored_fallback=int(raw.fallback_work)
			@warning_ignore("integer_division")
			total+=restored_fallback/FALLBACK_INTERVAL
			# Fallback never runs on a day any tier advances. Each school
			# clock earns at most 120 work/day on the remaining days.
			@warning_ignore("integer_division")
			var available_days:=day-restored_fallback/WORK_PER_DAY
			if restored_fallback%WORK_PER_DAY!=0:return false
			for tier in TIER_YEARS:
				if int(restored_work[tier])>available_days*(WORK_PER_DAY+MAX_BONUS):return false
		if total!=int(raw.earned):return false
	var sum:=0
	var restored_historical:Dictionary={}
	if raw.schema==4:
		if not raw.get("historical_purchases") is Dictionary:return false
		for id in raw.historical_purchases:
			if not raw.purchased.has(id) or not nodes.has(id) or not _integer(raw.historical_purchases[id],int(nodes[id].legacy_cost),int(nodes[id].legacy_cost)) or int(nodes[id].legacy_cost)<=0:return false
			restored_historical[id]=int(raw.historical_purchases[id])
	for id in raw.purchased:
		if not nodes.has(id) or not _integer(raw.purchased[id],0,day) or int(nodes[id].rank)>rank:return false
		if raw.schema<4:
			if int(nodes[id].legacy_cost)<=0:return false
			restored_historical[id]=int(nodes[id].legacy_cost)
		var historical:=restored_historical.has(id)
		var prior:String=nodes[id].legacy_prior if historical else nodes[id].prior
		if not prior.is_empty() and (not raw.purchased.has(prior) or int(raw.purchased[prior])>int(raw.purchased[id])):return false
		sum+=int(nodes[id].legacy_cost) if historical else int(nodes[id].cost)
	if sum!=int(raw.spent) or raw.legacy.size()>256:return false
	var restored_legacy:Array=[]
	for tech in raw.legacy:
		if not tech is String or tech not in old_skills or tech in starter or tech in restored_legacy:return false
		restored_legacy.append(tech)
	legacy=restored_legacy;historical_purchases=restored_historical
	earned=int(raw.earned);spent=sum;last_day=day;previous_earned=inherited;tier_work=restored_work;fallback_work=restored_fallback;purchased.clear()
	for id in raw.purchased:purchased[id]=int(raw.purchased[id])
	return true
