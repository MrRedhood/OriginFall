extends SceneTree
## Build-time compiler and regression: all real V2 identities and effects.
## Output stays in test fixtures, not an extra runtime authority or asset pack.
func compiler_inputs(q:Dictionary)->Array:
	var ids:Array=q.inputs.keys()
	if q.id in ["aroma_basil_leaf","aroma_chamomile_flower","aroma_oregano_leaf","aroma_peppermint_leaf","aroma_sage_leaf","aroma_vetiver_root"]:
		ids.append_array(["rainwater","dry_firewood","clay_pot"])
	return ids

const World=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Power=preload("res://game/scripts/city_commissioned_power.gd")
const MaterialTrade=preload("res://game/scripts/city_player_material_trade.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Managed=preload("res://game/scripts/managed_livestock.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const SeedBank=preload("res://game/scripts/city_seed_bank.gd")
const WoodTool=preload("res://game/scripts/city_wood_tool_workshop.gd")
const WoodTub=preload("res://game/scripts/city_wood_tub_workshop.gd")
const Cobbler=preload("res://game/scripts/city_cobbler_workshop.gd")
const Storage=preload("res://game/scripts/city_storage_catalog.gd")
const PracticalSchool=preload("res://game/scripts/city_practical_school_catalog.gd")
const ManualWorkshops=preload("res://game/scripts/city_manual_workshop_variants.gd")
const MANIFEST="res://tests/fixtures/city_playability_manifest.json"
var checks:=0
var failures:=0

func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+message)

func _initialize()->void:call_deferred("run")

func _counts(rows:Dictionary)->Dictionary:
	var out:Dictionary={"playable":0,"reference_only":0}
	for row in rows.values():out[str(row.status)]+=1
	return out

func run()->void:
	var world:=World.new()
	ck(world.configure_virtual(20261230,500000,7,Binding.LATEST_REVISION),"Actual current V3 map")
	var session:=Session.new()
	ck(session.configure(world),"Actual construction and research owners")
	if not session.ready:quit(1);return
	var owner=session.construction
	var catalog=session.catalog
	var definitions:Array=owner.definitions()
	var profiles:=Profiles.new(catalog);profiles.construction_catalog=owner
	profiles.bind_gameplay_scope(world,null,session.production)
	var buildings:Dictionary={}
	var recipes:Dictionary={}
	var resources:Dictionary={}
	var techs:Dictionary={}
	var research:Dictionary={}
	var available:Dictionary={}
	var inputs:Dictionary={}
	var needed:Dictionary={}
	var blocked_count:=0
	for d in definitions:
		var evidence:=Classifier.building(d,catalog,owner)
		ck(not buildings.has(d.id) and evidence.status in ["playable","reference_only"],"Unique classified construction "+str(d.id))
		buildings[d.id]={"status":evidence.status,"definition":true,"effects":evidence.effects}
		if not evidence.livestock_product_ids.is_empty():buildings[d.id]["livestock_product_ids"]=evidence.livestock_product_ids
		if evidence.status=="playable":
			ck(not evidence.effects.is_empty(),"Operational mechanism "+str(d.id))
			for id in evidence.recipe_ids:
				if not recipes.has(id):recipes[id]={"status":"playable","stations":[]}
				recipes[id].stations.append(d.id)
			for tech in d.techs:needed[str(tech)]=true
		else:
			ck(evidence.effects.is_empty(),"No invented effect "+str(d.id))
			if d.role=="exterior":blocked_count+=1
	var actual_count:=buildings.size()
	# Art-only building/utility IDs remain accessible as references.
	for row in profiles.reference_rows():
		var id:String=row[0]
		if id.get_slice("-",0) not in ["BLD","PBL","INF","LGT","WTR","HUT"]:continue
		if not buildings.has(id):buildings[id]={"status":"reference_only","definition":false,"effects":[]}
	var supply:=Supply.new(catalog)
	var source_context:Dictionary={"flora_revision":Binding.LATEST_REVISION,"city_v2":true}
	var runtime_witnesses:Dictionary={}
	var production_before:Dictionary=session.production.snapshot()
	var construction_before:Dictionary=owner.snapshot()
	for id in catalog.resource_ids():
		var direct:Array=supply.source_routes(id,Binding.LATEST_REVISION,true)
		var desc:=supply.describe(id,owner,null,source_context)
		runtime_witnesses[id]=desc.get("source_chain_witness")
		var route_kinds:Array=[]
		var imports:Array=[]
		for route in direct:
			if route.kind not in route_kinds:route_kinds.append(route.kind)
			if route.kind=="finite_external_trade":
				var evidence:Dictionary={"finite_initial_units":route.finite_initial_units,"era":route.era,"research_id":route.research_id,"building_ids":route.building_ids}
				if route.has("additional_research_id"):evidence["additional_research_id"]=route.additional_research_id
				# Preserve exact acquisition restrictions in both the compact
				# ledger and full evidence; never treat terminal purchases as
				# ordinary local opening stock.
				for flag in ["arrival_required","purchase_only"]:
					if route.has(flag):evidence[flag]=route[flag]
				imports.append(evidence)
			var input:String=str(route.get("input_id",""))
			if input.is_empty():available[id]=true
			else:
				if not inputs.has(id):inputs[id]=[]
				if input not in inputs[id]:inputs[id].append(input)
		route_kinds.sort()
		var producers:Array=desc.producers.filter(func(p):return p.connected).map(func(p):return p.id)
		producers.sort()
		var state:="playable" if not direct.is_empty() or not producers.is_empty() else "reference_only"
		ck(desc.playability==state,"Resource and guide classification agree "+id)
		ck(producers.all(func(rid):return recipes.has(rid)),"Resource claims only executable producer binding "+id)
		resources[id]={"status":state,"source_kinds":route_kinds,"producers":producers}
		if not imports.is_empty():resources[id]["finite_external_trade"]=imports
	for id in Managed.output_resources():
		var route:=Classifier.livestock_product_route(id)
		ck(resources.has(id) and resources[id].status=="playable" and "livestock" in resources[id].source_kinds,"Managed output advertises exact catalog resource "+id)
		ck(not route.species.is_empty() and not route.plots.is_empty() and route.plots.all(func(plot):return id in buildings[plot].livestock_product_ids),"Every managed output has exact compatible owner-backed plot "+id)
		ck(not supply.source_routes(id,Binding.LATEST_REVISION,false).any(func(r):return r.kind=="livestock"),"Legacy preview does not claim managed goods "+id)
	ck(Managed.output_resources().size()==33,"Exact managed product policy coverage")
	for plot in Plots.LIVESTOCK_IDS:
		ck("managed_livestock_upkeep" in buildings[plot].effects and "managed_livestock_reproduction" in buildings[plot].effects and not buildings[plot].livestock_product_ids.is_empty(),"Six completed managed plot mechanisms "+plot)
	for q in catalog.list_recipes():
		if not recipes.has(q.id):recipes[q.id]={"status":"reference_only","stations":[]}
		else:
			recipes[q.id].stations.sort()
			needed[str(q.tech)]=true
		for input in compiler_inputs(q):
			ck(resources.has(input),"Known recipe input "+str(input))
		for output in q.outputs:
			ck(resources.has(output),"Known recipe output "+str(output))
			if recipes[q.id].status=="playable":ck(q.id in resources[output].producers,"Executable producer visible for its exact output "+str(output))
	# Conservative abstract reachability witness: source/crop dependencies and
	# actual executable recipes; does not guarantee quantities, site/era,
	# staffing, terrain, or construction material bootstrapping.
	var changed:=true
	while changed:
		changed=false
		for id in inputs:
			if not available.has(id) and inputs[id].any(func(input):return available.has(input)):
				available[id]=true;changed=true
		for q in catalog.list_recipes():
			if recipes[q.id].status!="playable" or not compiler_inputs(q).all(func(input):return available.has(input)):continue
			for output in q.outputs:
				if not available.has(output):available[output]=true;changed=true
	for id in resources:resources[id]["source_chain_witness"]=available.has(id)
	for q in catalog.list_recipes():recipes[q.id]["input_chain_witness"]=compiler_inputs(q).all(func(input):return available.has(input))
	# Independent compiler fixed point remains unchanged. Compare every
	# runtime resource and every recipe against it (including references).
	var gap_resource:=""
	var gap_recipe:=""
	var resource_gaps:=0
	var recipe_gaps:=0
	for id in resources:
		ck(runtime_witnesses[id] is bool and runtime_witnesses[id]==resources[id].source_chain_witness,"Runtime source-chain matches compiler "+id)
		if resources[id].status=="playable" and not available.has(id):
			if gap_resource.is_empty():gap_resource=id
			resource_gaps+=1
	for q in catalog.list_recipes():
		var result:=supply.recipe_source_chain(q.id,owner,source_context)
		var expected_missing:Array=compiler_inputs(q).filter(func(input):return not available.has(input));expected_missing.sort()
		ck(result.input_chain_witness==recipes[q.id].input_chain_witness and result.executable==(recipes[q.id].status=="playable") and result.unresolved_input_ids==expected_missing,"Runtime recipe and exact unresolved IDs match compiler "+q.id)
		if result.executable and not result.input_chain_witness:
			if gap_recipe.is_empty():gap_recipe=q.id
			recipe_gaps+=1
	var extracted:Array=recipes.keys().filter(func(rid):return "BLD-000117" in recipes[rid].stations)
	extracted.sort()
	ck(extracted==["aroma_basil_leaf","aroma_chamomile_flower","aroma_oregano_leaf","aroma_peppermint_leaf","aroma_sage_leaf","aroma_vetiver_root"],"Only the six witnessed extractions")
	for id in extracted:
		ck(recipes[id].input_chain_witness and recipes[id].stations==["BLD-000117"],"Sealed batch supplier witness "+id)
	ck(resources.size()==2729 and recipes.size()==1075 and resource_gaps==142 and recipe_gaps==171 and available.size()==951,"Exact supplier-input gaps after paid postharvest methods, finite V3 rocks, hazel pruning and researched terminal purchases (not ordinary construction gaps)")
	for rid in ["sort_owned_teff_grain","sort_owned_amaranth_grain_seed","recover_owned_coconut_husk"]:
		ck(recipes[rid].status=="playable" and recipes[rid].input_chain_witness and recipes[rid].stations==["BLD-000042"],"Exact paid postharvest recipe "+rid)
	for id in ["teff_grain","amaranth_grain_seed","coconut_husk","amaranth_grain_flour","coconut_coir"]:
		ck(resources[id].source_chain_witness and resources[id].source_kinds.is_empty(),"Real postharvest chain without a fabricated direct source "+id)
	for rid in ManualWorkshops.OreConcentrate.SPECS:
		ck(recipes[rid].status=="playable" and recipes[rid].input_chain_witness and not recipes[rid].stations.is_empty(),"Exact concentrate workshop and actual input chain "+rid)
	ck(resources["spring_water"].status=="playable" and resources["spring_water"].source_kinds==["nearby"],"Exact earned local spring water route with no invented producer or import")
	ck(resources["halite"].status=="playable" and resources["halite"].source_kinds==["nearby"],"Exact finite coastal halite route with no invented producer or import")
	for id in ["gypsum_rock","native_copper","cassiterite"]:
		ck(resources[id].status=="playable" and resources[id].source_kinds==["nearby"] and resources[id].source_chain_witness and resources[id].producers.is_empty(),"Exact finite domestic outcrop route, no fabricated mine or producer "+id)
	for id in ["chert","flint","boar_bone","boar_fat","boar_hide","boar_meat"]:
		var kinds:Array=["nearby"] if id in ["chert","flint"] else (["carcass","hunting"] if id=="boar_meat" else ["hunting"])
		ck(resources[id].status=="playable" and resources[id].source_kinds==kinds and resources[id].producers.is_empty() and resources[id].source_chain_witness,"Exact new finite source with no synthetic maker/import "+id)
		ck(supply.source_routes(id,Binding.LATEST_REVISION,false).is_empty(),"Legacy scope does not advertise new V2 source "+id)
	for id in ["chert_crushed_aggregate","chert_rough_block","chert_stone_dust","flintstone_crushed_aggregate","flintstone_rough_block","flintstone_stone_dust"]:
		ck(resources[id].source_chain_witness and resources[id].source_kinds.is_empty() and not resources[id].producers.is_empty(),"Newly witnessed exact existing processor output "+id)
	for id in ["camp_preserve_boar_meat","chert_aggregate","chert_rough_block","city_grade_chert_rough","city_grade_flint_rough","cord_boar_hide","flintstone_aggregate","flintstone_rough_block","preserve_boar_meat"]:
		ck(recipes[id].status=="playable" and recipes[id].input_chain_witness and not recipes[id].stations.is_empty(),"Newly witnessed existing executable station recipe "+id)
	ck(recipes["leather_boar_hide"].status=="reference_only" and recipes["leather_boar_hide"].input_chain_witness and recipes["leather_boar_hide"].stations.is_empty(),"Available inputs do not invent a leather processor or make the reference recipe playable")
	ck(resources["hazel_rod"].status=="playable" and resources["hazel_rod"].source_kinds==["plant"] and resources["hazel_rod"].producers.is_empty() and resources["hazel_rod"].source_chain_witness and recipes["split_hazel_rod"].status=="playable" and recipes["split_hazel_rod"].input_chain_witness,"Exact finite hazel pruning and existing split recipe; no alternative root")
	var expected_fish: Array=["atlantic_cod_meat","atlantic_salmon_meat","common_carp_meat","rainbow_trout_meat"]
	var actual_fish:Array=MaterialTrade.TERMINAL_IMPORTS.keys();actual_fish.sort()
	ck(actual_fish==expected_fish+["western_honey_bee_honey"],"Exactly four fish and one species-specific honey purchase-only terminal ingredient identities")
	for id in expected_fish:
		var expected_import:Dictionary={"additional_research_id":"family_1_food","building_ids":[MaterialTrade.TERMINAL],"era":"Neolithic","finite_initial_units":10,"research_id":"currency_cloth","arrival_required":true,"purchase_only":true}
		ck(resources[id].status=="playable" and resources[id].source_kinds==["finite_external_trade"] and resources[id].producers.is_empty() and resources[id].source_chain_witness and resources[id].finite_external_trade==[expected_import],"Exact finite researched terminal purchase, actual arrival required, no local fishery or resale "+id)
		ck(supply.source_routes(id,Binding.LATEST_REVISION,false).is_empty(),"Legacy cannot claim terminal-only fish imports "+id)
		for recipe_id in ["camp_dry_"+id,"city_63_smoke_"+id,"dry_"+id,"industrial_package_"+id]:
			ck(recipes[recipe_id].status=="playable" and recipes[recipe_id].input_chain_witness and not recipes[recipe_id].stations.is_empty(),"Existing executable fish recipe gains real finite input witness "+recipe_id)
		var reference_recipe:String="package_"+id
		ck(recipes[reference_recipe].status=="reference_only" and recipes[reference_recipe].input_chain_witness and recipes[reference_recipe].stations.is_empty(),"Imported input alone cannot invent reference-only packaging station "+reference_recipe)
	var expected_honey_import:Dictionary={"additional_research_id":"family_1_food","building_ids":[MaterialTrade.TERMINAL],"era":"Neolithic","finite_initial_units":10,"research_id":"currency_cloth","arrival_required":true,"purchase_only":true}
	var raw_honey:Dictionary=resources["western_honey_bee_honey"]
	ck(raw_honey.status=="playable" and raw_honey.source_kinds==["finite_external_trade"] and raw_honey.producers.is_empty() and raw_honey.source_chain_witness and raw_honey.finite_external_trade==[expected_honey_import] and supply.source_routes("western_honey_bee_honey",Binding.LATEST_REVISION,false).is_empty(),"Exact finite Western honeybee ingredient purchase only, no apiary or legacy route")
	ck(resources["honey"].source_chain_witness and resources["honey"].source_kinds.is_empty() and recipes["city_107_sort_western_honey_bee_honey"].input_chain_witness and recipes["city_107_sort_western_honey_bee_honey"].stations==["BLD-000107","BLD-001027"],"Owned raw species honey traverses exact preexisting sorting station; generic honey is not imported")
	var additional_ids:Array=MaterialTrade.ADDITIONAL_TERMINAL_IMPORTS.keys()
	additional_ids.sort()
	ck(additional_ids==["anise_seed","arabica_coffee_bean","aspergillus_oryzae_spore_culture","black_pepper_peppercorn","bronze_ingot","cayenne_pepper_fruit","copper_ingot","cumin_seed","english_oak_log","groundnut_seed","nile_tilapia_meat","paprika_pepper_fruit","refined_copper","robusta_coffee_bean","scots_pine_log","silver_birch_log","western_red_cedar_log"],"Exact additional finite import roster")
	for id in additional_ids:
		var expected:Dictionary=MaterialTrade.import_detail(id)
		var routes:Array=supply.source_routes(id,Binding.LATEST_REVISION,true)
		ck(resources[id].source_chain_witness and resources[id].status=="playable" and session.research.nodes.has(expected.gate) and session.research.nodes.has(expected.additional_gate),"Exact known imported stock and research gates "+id)
		ck(routes.any(func(r):return r.kind=="finite_external_trade" and r.building_ids==[MaterialTrade.TERMINAL] and r.arrival_required and r.purchase_only and r.finite_initial_units==expected.units),"Only paid exact terminal import claim "+id)
		ck(supply.source_routes(id,Binding.LATEST_REVISION,false).all(func(r):return r.kind!="finite_external_trade"),"No legacy import route "+id)
	for id in ["lithium_ion_battery_cell","led_emitter"]:
		var offer:Dictionary=MaterialTrade.import_detail(id)
		var routes:Array=supply.source_routes(id,Binding.LATEST_REVISION,true)
		ck(offer.units==16 and offer.era=="Modern" and offer.gate=="currency_digital" and offer.additional_gate=="family_8_industry" and offer.buy_only and resources[id].source_chain_witness and resources[id].producers.is_empty(),"Exact finite purchased solar hardware, not domestic or free stock "+id)
		ck(routes.any(func(r):return r.kind=="finite_external_trade" and r.purchase_only and r.finite_initial_units==16),"Guide exposes purchased hardware only "+id)
	for id in ["camp_dry_nile_tilapia_meat","city_63_smoke_nile_tilapia_meat","dry_nile_tilapia_meat","city_134_manual_english_oak_log","city_135_manual_english_oak_log","city_season_english_oak_log","rice_koji_stock","soy_koji_stock","miso_stock","soy_sauce_stock"]:
		ck(recipes[id].status=="playable" and recipes[id].input_chain_witness,"Newly witnessed exact executable chain "+id)
	for id in ["eastern_honey_bee_honey","giant_honey_bee_honey","stingless_bee_melipona_honey"]:
		ck(not resources[id].source_chain_witness and resources[id].source_kinds.is_empty() and not recipes["city_107_sort_"+id].input_chain_witness,"No fabricated substitute species honey or input witness "+id)
	for fruit in ["blackberry","blueberry","raspberry","wild_apple","wild_pear","wild_strawberry"]:
		for recipe_id in ["jam_"+fruit,"industrial_jam_"+fruit]:
			ck(recipes[recipe_id].status=="playable" and recipes[recipe_id].input_chain_witness and not recipes[recipe_id].stations.is_empty(),"Exact existing honey-supplied recipe becomes witnessed "+recipe_id)
	for id in ["fish_sauce_stock_atlantic_cod_meat","fish_sauce_stock_common_carp_meat","fish_sauce_stock_rainbow_trout_meat"]:
		ck(recipes[id].status=="playable" and recipes[id].input_chain_witness and not recipes[id].stations.is_empty(),"Exact existing sauce recipe with finite fish witness "+id)
	for id in ["canned_fish","dried_fish","fish_sauce"]:
		ck(resources[id].source_chain_witness and resources[id].source_kinds.is_empty() and not resources[id].producers.is_empty(),"Exact derived fish product, no direct import claim "+id)
	for id in ["halite","kimchi","lacto_fermented_cucumber","pickled_vegetables","sauerkraut"]:
		ck(resources[id].source_chain_witness,"Exact source-chain witness admitted by coastal halite "+id)
	for id in ["apple_cider_vinegar","barley_malt","canned_beans","coconut_vinegar","fermented_cassava_flour","flatbread","grain_porridge","pasta","rice_vinegar","rye_malt","spring_water","wheat_malt"]:
		ck(resources[id].source_chain_witness,"Exact source-chain witness admitted by spring seep "+id)
	ck(supply._witness_rebuilds==1,"All guide inspections reuse one immutable owner/catalog/revision witness")
	ck(session.production.snapshot()==production_before and owner.snapshot()==construction_before,"All source-chain inspections are read-only across the actual owners")
	ck(supply.describe(gap_resource,null,null,source_context).source_chain_witness==null and supply.recipe_source_chain(gap_recipe,null,source_context).input_chain_witness==null,"Missing owner returns unknown, never reuses a positive/negative stale witness")
	ck(supply.recipe_source_chain("not_a_real_recipe",owner,source_context).is_empty(),"Unknown recipe not classified")
	var old_context:Dictionary={"flora_revision":Binding.LATEST_REVISION-1,"city_v2":true}
	var old_key:=supply._witness_key
	ck(supply.describe(gap_resource,owner,null,old_context).source_chain_witness is bool and supply._witness_rebuilds==2 and supply._witness_key!=old_key,"Generation change invalidates compact witness")
	ck(supply.describe(gap_resource,owner,null,source_context).source_chain_witness==false and supply._witness_rebuilds==3 and supply._witness_key==old_key,"Restored immutable world scope recomputes exact witness")
	var other:=Session.new()
	ck(other.configure(world,catalog) and other.construction!=owner,"Alternate actual construction owner")
	ck(supply.describe(gap_resource,other.construction,null,source_context).source_chain_witness==false and supply._witness_rebuilds==4,"New owner invalidates witness even with identical immutable catalog")
	ck(supply.describe(gap_resource,owner,null,source_context).source_chain_witness==false and supply._witness_rebuilds==5,"Old owner rebound exactly")
	other=null
	# The new finished stock witness is derived only through the real
	# commissioned building's manual recipes and its Industrial branch.
	for rid in ["civilian_yard_steel_stock","civilian_yard_steel_beam","civilian_yard_steel_rebar"]:
		var expected_steel_station_ids:=["BLD-000205","BLD-000215","BLD-930004"] if rid=="civilian_yard_steel_stock" else ["BLD-000245","BLD-930004"]
		ck(recipes[rid].stations==expected_steel_station_ids and recipes[rid].input_chain_witness,"Exact paid yard and source witness "+rid)
		var families:Array=session.research.nodes.values().filter(func(row):return row.recipes.any(func(r):return r.id==rid))
		ck(families.size()==1 and families[0].rank==session.research.ages.find("Industrial") and "metal.civilian_steel" in families[0].grants,"Exact later-era research branch "+rid)
	for rid in ["civilian_kiln_potash_flux","civilian_kiln_small_glass_pane"]:
		var expected_stations:=["BLD-000040","BLD-930008"] if rid=="civilian_kiln_small_glass_pane" and preload("res://game/scripts/city_glass_workshop.gd").enabled() else ["BLD-000040"]
		if rid=="civilian_kiln_potash_flux":expected_stations.append("BLD-000149")
		elif rid=="civilian_kiln_small_glass_pane":expected_stations.append("PBL-000137")
		ck(recipes[rid].stations==expected_stations and recipes[rid].input_chain_witness,"Exact paid handcraft chamber and source witness "+rid)
		var families:Array=session.research.nodes.values().filter(func(row):return row.recipes.any(func(r):return r.id==rid))
		ck(families.size()==1 and families[0].rank==session.research.ages.find("Industrial") and "material.civilian_hand_glass" in families[0].grants,"Exact later-era researched handcraft "+rid)
	for d in definitions:
		var missing:Dictionary={}
		var import_bill:Dictionary={}
		for stage in d.stages:
			for id in stage.materials:
				if not available.has(id):missing[id]=true
				if MaterialTrade.IMPORTS.has(id):import_bill[id]=int(import_bill.get(id,0))+int(stage.materials[id])
		var ids:=missing.keys();ids.sort()
		buildings[d.id]["unwitnessed_material_routes"]=ids
		if not import_bill.is_empty():buildings[d.id]["finite_external_material_requirements"]=import_bill
		if d.id==Power.SOLAR:buildings[d.id]["finite_external_commissioning_requirements"]={"solar_cell":Power.SOLAR_CELLS}
		if d.id==Power.HUB:
			buildings[d.id]["finite_external_commissioning_requirements"]={"transformer_core":Power.CORE_UNITS,"insulated_cable":ceili(Power.Grid.SOURCE_LINK_M/Power.CABLE_METRES)+ceili(Power.Grid.LOAD_LINK_M/Power.CABLE_METRES)}
			buildings[d.id]["commissioned_cable_scope"]="Maximum direct distance-priced cable, actual route may cost less."
		if d.id==Power.LOAD:buildings[d.id]["finite_external_commissioning_requirements"]={"electric_motor":Power.MOTOR_UNITS}
		if d.id==Power.PANEL_PRESS:buildings[d.id]["finite_external_commissioning_requirements"]={"electric_motor":Power.PRESS_MOTOR_UNITS}
	# Explicitly keep import-only provenance and the small finite balance in
	# the source ledger; do not call these domestic production or unlimited.
	for resource in MaterialTrade.IMPORTS:
		var spec:Dictionary=MaterialTrade.IMPORTS[resource]
		ck(resources[resource].source_kinds==["finite_external_trade"] and (resources[resource].producers==["domestic_paid_cast_bronze"] if resource=="cast_bronze" else resources[resource].producers.is_empty()) and resources[resource].finite_external_trade[0].finite_initial_units==spec.units,"Exact finite external import and only witnessed domestic cast bronze exception "+resource)
		ck(session.research.nodes.has(spec.gate) and session.research.nodes[spec.gate].rank<=session.research.ages.find(spec.era),"Exact existing research and later-era import gate "+resource)
		var required:=0
		for d in definitions:
			if buildings[d.id].status=="playable":required+=int(buildings[d.id].get("finite_external_material_requirements",{}).get(resource,0))
		ck(required>0 and required<=int(spec.units),"Opening merchant allotment covers one copy of every current affected operational plan "+resource)
	for resource in MaterialTrade.ELECTRICAL_IMPORTS:
		var offer:Dictionary=MaterialTrade.ELECTRICAL_IMPORTS[resource]
		var required:=0
		for type in [Power.SOLAR,Power.HUB]:required+=int(buildings[type].get("finite_external_commissioning_requirements",{}).get(resource,0))
		# Alternative loads share the single lifetime feeder/hardware lot,
		# never sum mutually exclusive commissioning requirements.
		var load_bill:=0
		for type in Power.LOAD_TYPES:load_bill=maxi(load_bill,int(buildings[type].get("finite_external_commissioning_requirements",{}).get(resource,0)))
		required+=load_bill
		ck(resources[resource].source_kinds==["finite_external_trade"] and resources[resource].producers.is_empty() and resources[resource].finite_external_trade[0].finite_initial_units==offer.units and resources[resource].finite_external_trade[0].additional_research_id==offer.additional_gate and required>0 and required<=int(offer.units),"Exact finite commissioned hardware import only "+resource)
	ck(Power.SUPPORTED_TYPES.all(func(id):return profiles.connection_kind(id)=="build" and str(profiles.definition(id).get("use","")).to_lower().contains("commission")),"Actual build/asset guide exposes only paid conditional feeder endpoints")
	ck(buildings[Power.SOLAR].effects==["commissioned_solar_generation"] and buildings[Power.HUB].effects==["commissioned_transformer_feeder"] and "commissioned_sawmill_power" in buildings[Power.LOAD].effects and "commissioned_plywood_power" in buildings[Power.PANEL_PRESS].effects,"Exact supported conditional commissioning effects")
	if preload("res://game/scripts/city_census_office.gd").enabled():
		ck(buildings["BLD-930005"].effects==["civic_population_information"] and buildings["BLD-930005"].unwitnessed_material_routes.is_empty() and buildings["BLD-006851"].status=="reference_only","Paid larger census alias only, historic reference unchanged")
	ck(buildings[SeedBank.VISUAL].status=="reference_only","Historical seed bank shell remains reference")
	if SeedBank.enabled():
		ck(buildings[SeedBank.ID].effects==["owned_storage"] and buildings[SeedBank.ID].unwitnessed_material_routes.is_empty(),"Only exact witnessed paid seed custody")
		for seed in SeedBank.SEEDS:ck(resources[seed].source_chain_witness and resources[seed].source_kinds==["wild_seed"],"Exact existing wildlife seed discovery witness "+seed)
	else:ck(not buildings.has(SeedBank.ID),"No compact seed bank alias")
	ck(buildings[WoodTool.VISUAL].status=="reference_only","Historical wooden tool shell remains reference")
	if WoodTool.enabled():
		ck(buildings[WoodTool.ID].effects==["manual_recipe"] and buildings[WoodTool.ID].unwitnessed_material_routes.is_empty() and recipes[WoodTool.RECIPE].input_chain_witness and WoodTool.ID in recipes[WoodTool.RECIPE].stations,"Only exact witnessed paid wooden tool recipe")
	else:ck(not buildings.has(WoodTool.ID),"No compact wooden tool alias")
	ck(buildings[WoodTub.VISUAL].status=="reference_only","Historical wooden container shell remains reference")
	if WoodTub.enabled():
		ck(buildings[WoodTub.ID].effects==["manual_recipe"] and buildings[WoodTub.ID].unwitnessed_material_routes.is_empty() and recipes[WoodTub.RECIPE].input_chain_witness and WoodTub.ID in recipes[WoodTub.RECIPE].stations,"Only exact witnessed manual staved-tub stock recipe, not hygiene")
	else:ck(not buildings.has(WoodTub.ID),"No compact tub workshop alias")
	ck(buildings[Cobbler.VISUAL].status=="reference_only","Historical cobbler shell remains reference")
	if Cobbler.enabled():
		ck(buildings[Cobbler.ID].effects==["manual_recipe"] and buildings[Cobbler.ID].unwitnessed_material_routes.is_empty() and recipes[Cobbler.RECIPE].input_chain_witness and Cobbler.ID in recipes[Cobbler.RECIPE].stations,"Only exact witnessed manual wooden-clog inventory, not repair/sales")
	else:ck(not buildings.has(Cobbler.ID),"No compact cobbler workshop alias")
	for id in Power.RECIPE_IDS:ck(recipes[id].stations==[Power.LOAD] and recipes[id].input_chain_witness,"Exact existing named-work powered recipe "+id)
	ck(recipes[Power.PRESS_RECIPE].stations==[Power.PANEL_PRESS] and recipes[Power.PRESS_RECIPE].input_chain_witness,"Exact powered plywood recipe and witnessed manual plank roots")
	var press_definition:Dictionary=owner.definition(Power.PANEL_PRESS)
	var press_recipe:Dictionary=catalog.recipe(Power.PRESS_RECIPE)
	ck(Power.accepts(press_definition,press_recipe,true) and not Power.accepts(press_definition,press_recipe,false),"Only exact independent tile press can execute its canonical recipe")
	for field in ["workstation","id","tech","era","loss_units","labor_hours","min_hours","max_workers"]:
		var forged:=press_recipe.duplicate(true)
		forged[field]="invalid" if forged[field] is String else 99
		ck(not Power.accepts(press_definition,forged,true),"Changed exact press recipe field rejected "+field)
	for field in ["inputs","outputs"]:
		var forged:=press_recipe.duplicate(true)
		forged[field][str(forged[field].keys()[0])]=99
		ck(not Power.accepts(press_definition,forged,true),"Changed exact canonical press bill rejected "+field)
	var blocked_press:=press_definition.duplicate(true);blocked_press.operation_blockers.append("Unverified additional process")
	ck(not Power.accepts(blocked_press,press_recipe,true),"Additional process blocker never silently bypassed")

	for id in Power.REFERENCE_RECIPE_IDS:ck(recipes[id].status=="reference_only","Unwitnessed botanical log input remains reference-only "+id)
	for id in ["insulated_cable","transformer_core","civilian_solar_stock","civilian_motor_stock"]:ck(recipes[id].status=="reference_only","No activation of unimplemented lab instruments "+id)
	for id in session.research.nodes:
		var n:Dictionary=session.research.nodes[id]
		ck(n.get("playability") in ["playable","reference_only"],"Classified research "+str(id))
		var build_count:int=n.buildings.filter(func(b):return buildings[b.id].status=="playable").size()
		var recipe_count:int=n.recipes.filter(func(r):return recipes[r.id].status=="playable").size()
		ck(build_count==n.playable_building_count and recipe_count==n.playable_recipe_count,"Research advertised unlock counts match actual owners "+str(id))
		research[id]={"status":n.playability,"playable_buildings":build_count,"reference_buildings":n.buildings.size()-build_count,"playable_recipes":recipe_count,"reference_recipes":n.recipes.size()-recipe_count,"reason":n.playability_reason}
	for id in catalog.technology_ids():
		techs[id]={"status":"playable" if needed.has(id) or id in Session.TECHS else "reference_only"}
	for rid in ManualWorkshops.OreConcentrate.SPECS:
		ck(techs[ManualWorkshops.OreConcentrate.SPECS[rid].tech].status=="playable","Exact backed concentrate method technology "+rid)
	ck(_counts(research)=={"playable":98,"reference_only":5} and _counts(techs)=={"playable":93,"reference_only":6} and techs["wood.panels"].status=="playable","Direct material, seed, young harvest, inventory reserve and residential allocation methods plus exact owned concentrate tokens; no invented grants")
	for id in ["material_precision_prefab","material_modular_fabrication","agriculture_seed_selection","agriculture_seed_precision","agriculture_young_harvest","production_dual_reserves","residential_allocation"]:
		var method:Dictionary=research[id]
		ck(method.status=="playable" and method.playable_buildings==0 and method.reference_buildings==0 and method.playable_recipes==0 and method.reference_recipes==0 and session.research.nodes[id].grants.is_empty() and id in Classifier.DIRECT_METHODS,"Direct paid research method only, not fabricated building or recipe unlock "+id)
	for id in ["BLD-001827","BLD-001817","BLD-001818","BLD-001819"]:
		ck(buildings[id].effects==["owned_storage","local_cargo_transfer"],"Exact paid marine storage and local cargo "+id)
	for id in ["BLD-000163","BLD-001701","BLD-001702","BLD-001742","BLD-001009","BLD-000168","BLD-001709","BLD-001749"]:
		ck(buildings[id].effects==["finite_surface_collection"],"Exact finite named surface collection "+id)
	for id in ["BLD-001029","BLD-001023","BLD-001026"]:
		ck(buildings[id].effects==["owned_storage","local_cargo_transfer"],"Exact paid material sorting and finite owned custody "+id)
	for id in ["BLD-001741","BLD-001743","BLD-001744","BLD-001746","BLD-001748","BLD-001710","BLD-001750"]:
		ck(buildings[id].effects==["finite_surface_collection"],"Exact hand-tool finite named worksite "+id)
	ck(definitions.filter(func(d):return d.role=="exterior").size()==1507 and blocked_count==(936-int(preload("res://game/scripts/city_raw_water_catalog.gd").timber_tier())) and actual_count==(2366+int(preload("res://game/scripts/city_census_office.gd").enabled())+int(preload("res://game/scripts/city_grain_elevator.gd").enabled())+int(preload("res://game/scripts/city_manual_reserve_depot.gd").enabled())+int(preload("res://game/scripts/city_glass_workshop.gd").enabled())+int(preload("res://game/scripts/city_segmented_raw_tank.gd").enabled())+int(preload("res://game/scripts/city_seed_bank.gd").enabled())+int(preload("res://game/scripts/city_wood_tool_workshop.gd").enabled())+int(preload("res://game/scripts/city_wood_tub_workshop.gd").enabled())+int(preload("res://game/scripts/city_cobbler_workshop.gd").enabled())) and buildings["PBL-000111"].status=="playable" and buildings["PBL-000161"].effects==["civic_information"] and buildings["PBL-000148"].effects==["finite_player_material_trade"] and buildings["BLD-000030"].effects==["owned_storage","local_cargo_transfer","finite_player_material_trade"] and buildings["BLD-000761"].effects==["owned_storage","local_cargo_transfer","finite_player_material_trade"] and buildings["BLD-930003"].status=="playable" and buildings["BLD-930004"].status=="playable" and buildings["BLD-000141"].effects==["manual_recipe"] and buildings["PBL-000177"].status=="reference_only" and buildings["BLD-000026"].status=="playable" and buildings["BLD-930001"].status=="playable" and buildings["BLD-930002"].status=="playable" and buildings["PBL-000075"].effects==["owned_storage","local_cargo_transfer"],"Exact original exterior definitions retained; verified paid yard, existing root cellar, notice board and two wastewater endpoints gain only exact effects")
	var timber_enabled:=preload("res://game/scripts/city_raw_water_catalog.gd").timber_tier()
	ck((buildings["WTR-000023"].effects==["raw_water_storage"] if timber_enabled else buildings["WTR-000023"].status=="reference_only") and buildings["WTR-000027"].status=="reference_only","Exact developer timber raw-water receiver only; ferrocement and compact V1 blocked")
	ck(buildings["BLD-000046"].effects==["housing"] and buildings["BLD-000028"].effects==["owned_storage"],"Exact AG batch1 accepted housing and preserved-food custody, no new farm or salting effect")
	for id in ["PBL-000076","PBL-000086","PBL-000090"]:
		ck(buildings[id].effects==["owned_storage"] and buildings[id].unwitnessed_material_routes.is_empty() and owner.definition(id).role=="exterior","Actual existing paid shop: bounded custody only, no artificial commerce or equipment effects "+id)
	var expected_wood_ids:=["BLD-000131","BLD-000451","BLD-000452","BLD-000453","BLD-000454","BLD-000455","BLD-000456","BLD-000458"]
	ck(Storage.WOOD_SORTING_IDS==expected_wood_ids,"Exactly eight existing wood sorting yard identities")
	for id in expected_wood_ids:
		ck(buildings[id].effects==["owned_storage"] and buildings[id].unwitnessed_material_routes.is_empty() and owner.definition(id).role=="exterior" and session.research.gates.has(id),"Actual existing paid wood yard: witnessed custody only "+id)
		ck(not Storage.aux_resources(id).is_empty() and Storage.aux_resources(id).all(func(resource):return resources.has(resource) and resources[resource].source_chain_witness),"Every accepted wood yard stock has exact acquisition witness "+id)
	var expected_school_ids:Array=["BLD-000856","BLD-000857","BLD-000858","BLD-000859","BLD-000860","BLD-000861","BLD-000862","BLD-000863","BLD-000866","BLD-000867","BLD-000868","BLD-000870","BLD-000876","BLD-000877","BLD-000878","BLD-000879","BLD-000880","BLD-000886","BLD-000887","BLD-000888","BLD-000889","BLD-000890","BLD-003031"]
	var actual_school_ids:Array=PracticalSchool.ALIASES.keys();actual_school_ids.sort()
	ck(actual_school_ids==expected_school_ids,"Exactly twenty-three existing subject school identities")
	for id in expected_school_ids:
		var d:Dictionary=owner.definition(id)
		ck(buildings[id].effects==["education"] and buildings[id].unwitnessed_material_routes.is_empty() and d.role=="exterior" and owner.research_family(id)==PracticalSchool.gate(id) and session.research.gates.has(id) and Classifier.executable_recipes(d,catalog,owner).is_empty(),"Exact paid ordinary grade education only, no specialist recipe or skill effect "+id)
	for id in ["BLD-001071","BLD-001072","BLD-001073","BLD-001074","BLD-001076","BLD-001077","PBL-000075","PBL-000078","PBL-000081","PBL-000083","PBL-000084","PBL-000085","PBL-000087","PBL-000089","PBL-000170"]:
		ck(buildings[id].status=="playable" and "owned_storage" in buildings[id].effects and "local_cargo_transfer" in buildings[id].effects and buildings[id].unwitnessed_material_routes.is_empty(),"Exact paid custody and local cargo endpoint "+id)
	for pair in [["BLD-920002","INF-000004"],["BLD-920003","INF-000007"]]:
		ck(buildings[pair[0]].effects==["route_connectivity"] and buildings[pair[0]].unwitnessed_material_routes.is_empty() and buildings[pair[1]].status=="reference_only","Exact paid functional road alias and preserved original exterior identity "+str(pair[0]))
	var expected_manual_ids:Array=["BLD-000057","BLD-000081","BLD-000082","BLD-000086","BLD-000091","BLD-000092","BLD-000093","BLD-000096","BLD-000097","BLD-000098","BLD-000105","BLD-000111","BLD-000113","BLD-000140","BLD-000141","BLD-000142","BLD-000143","BLD-000144","BLD-000145","BLD-000147","BLD-000148","BLD-000149","BLD-000151","BLD-000152","BLD-000154","BLD-000160","BLD-000201","BLD-000202","BLD-000203","BLD-000204","BLD-000205","BLD-000211","BLD-000212","BLD-000215","BLD-000245","BLD-000252","BLD-000253","BLD-000254","BLD-000255","BLD-000256","BLD-000257","BLD-000258","BLD-000259","BLD-000263","BLD-000264","BLD-000265","BLD-000266","BLD-000267","BLD-000268","BLD-000269","BLD-000273","BLD-000274","BLD-000275","BLD-000276","BLD-000277","BLD-000278","BLD-000279","BLD-000281","BLD-000283","BLD-000284","BLD-000285","BLD-000286","BLD-000287","BLD-000288","BLD-000289","BLD-000291","BLD-000292","BLD-000293","BLD-000294","BLD-000295","BLD-000296","BLD-000297","BLD-000302","BLD-000306","BLD-000307","BLD-000309","BLD-000310","BLD-000324","BLD-000326","BLD-000327","BLD-000328","BLD-000329","BLD-000342","BLD-000343","BLD-000344","BLD-000345","BLD-000346","BLD-000347","BLD-000348","BLD-000349","BLD-000350","BLD-000351","BLD-000352","BLD-000353","BLD-000355","BLD-000356","BLD-000357","BLD-000359","BLD-000361","BLD-000371","BLD-000372","BLD-000373","BLD-000375","BLD-000381","BLD-000382","BLD-000383","BLD-000385","BLD-000386","BLD-000387","BLD-000389","BLD-000396","BLD-000402","BLD-000404","BLD-000408","BLD-000409","BLD-000412","BLD-000416","BLD-000417","BLD-000418","BLD-000419","BLD-000422","BLD-000426","BLD-000427","BLD-000428","BLD-000429","BLD-000431","BLD-000432","BLD-000433","BLD-000434","BLD-000436","BLD-000437","BLD-000438","BLD-000439","BLD-000441","BLD-000442","BLD-000443","BLD-000444","BLD-000446","BLD-000447","BLD-000448","BLD-000449","BLD-000459","BLD-000469","BLD-000471","BLD-000472","BLD-000473","BLD-000474","BLD-000475","BLD-000476","BLD-000478","BLD-000479","BLD-000481","BLD-000482","BLD-000483","BLD-000484","BLD-000485","BLD-000486","BLD-000487","BLD-000488","BLD-000489","BLD-000491","BLD-000492","BLD-000493","BLD-000494","BLD-000495","BLD-000496","BLD-000498","BLD-000499","BLD-000501","BLD-000502","BLD-000503","BLD-000504","BLD-000505","BLD-000506","BLD-000508","BLD-000509","BLD-000561","BLD-000562","BLD-000563","BLD-000564","BLD-000565","BLD-000566","BLD-000567","BLD-000570","BLD-000633","BLD-000634","BLD-001662","BLD-001668","BLD-001774","BLD-001784","BLD-005701","BLD-005771","BLD-005786","BLD-005796","BLD-005806","BLD-005826","BLD-005861","BLD-005916","BLD-005966","BLD-006061","BLD-006066","BLD-006496","BLD-006501","BLD-006971","PBL-000007","PBL-000013","PBL-000015","PBL-000017","PBL-000019","PBL-000021","PBL-000022","PBL-000025","PBL-000028","PBL-000031","PBL-000038","PBL-000067","PBL-000069","PBL-000070","PBL-000091","PBL-000112","PBL-000136","PBL-000137","PBL-000152","PBL-000154","PBL-000156","PBL-000175","PBL-000192"]
	var actual_manual_ids:Array=ManualWorkshops.ids();actual_manual_ids.sort()
	ck(actual_manual_ids==expected_manual_ids,"Exactly 227 existing paid manual workshop identities")
	for id in expected_manual_ids:
		var d:Dictionary=owner.definition(id);var expected_recipes:Array=ManualWorkshops.recipe_ids(id);expected_recipes.sort()
		var actual_recipes:Array=Classifier.executable_recipes(d,catalog,owner);actual_recipes.sort()
		ck(buildings[id].effects==["manual_recipe"] and buildings[id].unwitnessed_material_routes.is_empty() and d.role=="exterior" and owner.research_family(id)==ManualWorkshops.gate(id) and session.research.gates.has(id) and actual_recipes==expected_recipes and not expected_recipes.is_empty(),"Exact paid manual station and no automatic/powered production "+id)
		for recipe_id in expected_recipes:
			var canonical:String=ManualWorkshops.station(id)
			var deliberate_dairy_alias:bool=(id=="BLD-000105" and canonical=="BLD-000103") or (id=="PBL-000025" and canonical=="BLD-000104")
			var dairy_anchors:Dictionary={"BLD-000351":{"station":"BLD-000106","recipes":["yogurt_cow_milk"]},"BLD-000352":{"station":"BLD-000106","recipes":["yogurt_sheep_milk"]},"BLD-000353":{"station":"BLD-000106","recipes":["yogurt_goat_milk"]},"BLD-000361":{"station":"BLD-000104","recipes":["cheese_cow_milk"]},"BLD-000371":{"station":"BLD-000103","recipes":["butter_cow_milk"]},"BLD-000372":{"station":"BLD-000103","recipes":["butter_sheep_milk"]},"BLD-000373":{"station":"BLD-000103","recipes":["butter_goat_milk"]},"BLD-000381":{"station":"BLD-000104","recipes":["cheese_cow_milk"]},"BLD-000382":{"station":"BLD-000104","recipes":["cheese_sheep_milk"]},"BLD-000383":{"station":"BLD-000104","recipes":["cheese_goat_milk"]},"BLD-005966":{"station":"BLD-000104","recipes":["foodlane6_mature_cheese"]}}
			var dairy:Dictionary=dairy_anchors.get(id,{})
			deliberate_dairy_alias=deliberate_dairy_alias or (not dairy.is_empty() and canonical==dairy.station and recipe_id in dairy.recipes and catalog.recipe(recipe_id).workstation==canonical)
			var exact_specialty_anchor:Dictionary={"BLD-000375":{"station":"BLD-000087","recipe":"foodlane4_render_deer_fat"},"BLD-000501":{"station":"BLD-000042","recipe":"foodlane5_select_bread_wheat"},"BLD-000502":{"station":"BLD-000042","recipe":"foodlane5_select_rice"},"BLD-000503":{"station":"BLD-000042","recipe":"foodlane5_select_maize"},"BLD-000504":{"station":"BLD-000042","recipe":"foodlane5_select_barley"},"BLD-000505":{"station":"BLD-000042","recipe":"foodlane5_select_millet"},"BLD-000506":{"station":"BLD-000042","recipe":"foodlane5_select_potato"},"BLD-000508":{"station":"BLD-000042","recipe":"foodlane5_select_cotton_seed"},"BLD-000509":{"station":"BLD-000042","recipe":"foodlane5_select_flax_seed"}}
			var specialty:Dictionary=exact_specialty_anchor.get(id,{})
			var deliberate_specialty:bool=not specialty.is_empty() and canonical==specialty.station and recipe_id==specialty.recipe and catalog.recipe(recipe_id).workstation==canonical and recipes[recipe_id].stations==[id]
			ck(recipes[recipe_id].input_chain_witness and id in recipes[recipe_id].stations and (canonical in recipes[recipe_id].stations or (deliberate_dairy_alias and buildings[canonical].status=="reference_only") or deliberate_specialty),"Exact existing or explicitly owned specialty recipe; canonical-only alias does not grant production "+recipe_id+" "+id)
	var paid_metal=preload("res://game/scripts/city_paid_metallurgy.gd")
	for id in paid_metal.BASE:
		var d:Dictionary=owner.definition(id)
		var exact_recipes:Array=Classifier.executable_recipes(d,catalog,owner);exact_recipes.sort()
		var expected:Array=paid_metal.recipe_ids(id);expected.sort()
		ck(paid_metal.matches(d) and buildings[id].effects==["manual_recipe"] and buildings[id].unwitnessed_material_routes.is_empty() and exact_recipes==expected and owner.research_family(id)==paid_metal.gate(id),"Exact original casting foundry, paid finite fuel and original construction inputs "+id)
		for rid in expected:
			var recipe:Dictionary=catalog.recipe(rid)
			var forged:=recipe.duplicate(true);forged.inputs.charcoal+=1
			ck(paid_metal.accepts(d,recipe,true) and not paid_metal.accepts(d,forged,true) and recipes[rid].input_chain_witness and id in recipes[rid].stations,"Only exact paid original metal method "+rid)
	for rid in ["copper_ingot","bronze_stock","cast_bronze_stock"]:
		ck(recipes[rid].status=="reference_only" and recipes[rid].stations.is_empty(),"Old energy-unaccounted metal recipe stays reference "+rid)
	for id in ["refined_copper","tin_ingot","copper_ingot","bronze_ingot","cast_bronze"]:
		ck(resources[id].source_chain_witness and resources[id].producers.any(func(rid):return paid_metal.SPECS.has(rid)),"Exact domestic producer witness, no invented stock "+id)
	ck(buildings["PBL-000088"].effects==["manual_recipe"] and buildings["PBL-000088"].unwitnessed_material_routes.is_empty() and owner.definition("PBL-000088").role=="exterior","Exact original tailor gains finite existing manual recipes only")
	for id in ["prepare_apparel_linen_shirt","prepare_apparel_early_woven_loincloth","prepare_apparel_breathable_summer_outfit"]:
		ck(recipes[id].stations==["BLD-000421","PBL-000088"] and recipes[id].input_chain_witness,"Exact old and new physical tailoring stations with witnessed materials "+id)
	for id in ["BLD-000046","BLD-000028"]:
		ck(buildings[id].unwitnessed_material_routes.is_empty() and owner.definition(id).role=="exterior","Exact paid historical definition with witnessed stage materials "+id)
	for resource in ["smoked_meat","dried_fruit","camp_dried_wild_forage"]:
		ck(resources[resource].source_chain_witness,"Accepted preserved-food store stock has an actual source chain "+resource)
	for id in ["BLD-000044","BLD-000033","BLD-000029","BLD-000558","BLD-000559","BLD-000734","BLD-000735","BLD-000736","BLD-000737","BLD-000739","BLD-000740","BLD-000752","BLD-000753","BLD-000754","BLD-000755","BLD-000757","BLD-000758","BLD-000759","BLD-000760","BLD-000782","BLD-000783","BLD-000784","BLD-000785","BLD-000787"]:
		ck(buildings[id].status=="reference_only","Unproven AG proposal stays reference-only "+id)
	var exact_pens:Array=Plots.PenAliases.ids();exact_pens.sort()
	ck(exact_pens==["BLD-000051","BLD-000052","BLD-000053","BLD-000054","BLD-000055","BLD-000056","BLD-000551","BLD-000552","BLD-000553","BLD-000554","BLD-000555","BLD-000556","BLD-000557","BLD-000560","BLD-000571","BLD-000572","BLD-000573","BLD-000574","BLD-000575","BLD-000576","BLD-000577","BLD-000580","PBL-000092","PBL-000094","PBL-000095","PBL-000096","PBL-000097","PBL-000202","PBL-000203"], "Exact 29 paid fixed historical livestock housing IDs")
	for id in exact_pens:
		ck(buildings[id].status=="playable" and "managed_animal_assignment" in buildings[id].effects and "managed_livestock_upkeep" in buildings[id].effects and "managed_livestock_reproduction" in buildings[id].effects and buildings[id].unwitnessed_material_routes.is_empty(),"Actual exact managed species housing "+id)

	for id in ["PBL-000179","PBL-000180"]:
		ck(buildings[id].effects==["paid_wastewater_route"] and buildings[id].unwitnessed_material_routes.is_empty(),"Exact conditional live wastewater endpoint with complete material routes "+id)
	ck(resources.size()==catalog.resource_count() and recipes.size()==catalog.list_recipes().size() and research.size()==session.research.nodes.size() and techs.size()==catalog.technology_ids().size(),"All catalog IDs classified exactly once")
	ck(buildings["BLD-003971"].status=="reference_only" and buildings["LGT-000002"].status=="reference_only","Exterior-only design references")
	ck(buildings["BLD-000094"].status=="reference_only" and buildings["BLD-000100"].status=="playable","Blocked tannery excluded; actual conditional felt process retained")
	ck(buildings["BLD-001301"].status=="playable" and buildings["PBL-000039"].status=="playable","Housing and actual supportive care retained")
	ck(buildings["PBL-000040"].status=="reference_only","Ambulance exterior does not claim dispatch")
	ck(buildings["BLD-000929"].status=="playable" and buildings["BLD-000929"].effects==["research_speed_bonus"],"Research institute describes only actual boost")
	ck(profiles.connection_kind("BLD-003971")=="reference" and profiles.connection_kind("BLD-001301")=="build","Reference and operational housing asset guide filters agree")
	var counts:Dictionary={"buildings":_counts(buildings),"resources":_counts(resources),"research":_counts(research),"recipes":_counts(recipes),"technology_tokens":_counts(techs)}
	var report:Dictionary={"schema":1,"scope":"Independent V3 current catalog, conditional owner-backed effects; not guaranteed availability","flora_revision":Binding.LATEST_REVISION,"construction_definitions":actual_count,"exterior_only_definitions":blocked_count,"counts":counts,"buildings":buildings,"resources":resources,"research":research,"recipes":recipes,"technology_tokens":techs}
	var full_raw:=JSON.stringify(report,"",true,true)+"\n"
	# Keep the checked-in fixture compact and reviewable: exact ID lists and
	# deterministic per-domain evidence digests. A full machine report can be
	# written explicitly during developer tooling; neither file is an APK asset.
	var ledger:Dictionary={"schema":1,"scope":report.scope,"flora_revision":Binding.LATEST_REVISION,"construction_definitions":actual_count,"exterior_only_definitions":blocked_count,"counts":counts,"source_chain_witness_count":available.size(),"full_report_sha256":full_raw.sha256_text(),"domains":{}}
	for name in ["buildings","resources","research","recipes","technology_tokens"]:
		var values:Dictionary=report[name]
		var playable:Array=[]
		var reference:Array=[]
		for id in values:
			if values[id].status=="playable":playable.append(id)
			else:reference.append(id)
		playable.sort();reference.sort()
		ledger.domains[name]={"playable_ids":playable,"reference_only_ids":reference,"evidence_sha256":JSON.stringify(values,"",true,true).sha256_text()}
	var raw:=JSON.stringify(ledger,"",true,true)+"\n"
	var args:=OS.get_cmdline_user_args()
	if "--write-manifest" in args:
		var f:=FileAccess.open(MANIFEST,FileAccess.WRITE)
		ck(f!=null,"Writable developer-only manifest")
		if f!=null:f.store_string(raw);f.close()
	else:
		ck(FileAccess.get_file_as_string(MANIFEST)==raw,"Exact checked-in compiler ledger; changes require explicit regeneration and review")
	var full_index:=args.find("--write-report")
	if full_index>=0:
		ck(full_index+1<args.size(),"Full report requested with output path")
		if full_index+1<args.size():
			var full:=FileAccess.open(args[full_index+1],FileAccess.WRITE)
			ck(full!=null,"Writable explicit full report path")
			if full!=null:full.store_string(full_raw);full.close()
	# Actual guide navigation uses the same conditional source table; a
	# resource profile never performs a collection or deposits inventory.
	var guide:=Guide.new();root.add_child(guide)
	guide.asset_catalog=profiles
	guide.bind(catalog)
	guide.bind_workshop(owner,session.production,func():return {"city_v2":true,"flora_revision":Binding.LATEST_REVISION,"camp":true})
	var stock_before:Dictionary=session.production.snapshot()
	ck(guide.open_resource_reference("cow_milk") and guide.detail.text.contains("Managed livestock") and guide.detail.text.contains("Playable route (conditional)") and not guide.gather_button.get_parent().visible,"Managed product guide accurately describes a conditional pen route, not arbitrary Nearby stock")
	var facility_ids:Array=[]
	for i in guide._asset_resource_picker.item_count:
		var link:Dictionary=guide._asset_resource_picker.get_item_metadata(i)
		if link.kind=="asset":facility_ids.append(link.id)
	ck("PBL-000104" in facility_ids and "PBL-000201" in facility_ids,"Milk guide links exact compatible pasture and cattle barn")
	ck(session.production.snapshot()==stock_before,"Viewing animal product route grants no stock")
	ck(guide.detail.text.contains("Abstract acquisition chain witnessed"),"Actual witnessed resource describes conditional abstract source chain")
	ck(guide.open_resource_reference(gap_resource) and guide.detail.text.contains("upstream acquisition route incomplete") and guide.detail.text.contains("Available owned stock: 0"),"Actual resource UI distinguishes executable mechanism from missing source chain")
	ck(guide.open_recipe_reference(gap_recipe) and guide.detail.text.contains("Executable recipe, upstream acquisition route incomplete"),"Actual recipe UI labels missing chain without reclassifying executable recipe")
	var expected_missing:Array=supply.recipe_source_chain(gap_recipe,owner,source_context).unresolved_input_ids
	ck(expected_missing.all(func(id):return guide.detail.text.contains(catalog.resource_name(id))),"Actual recipe screen names every exact unresolved ingredient")
	ck(guide.open_recipe_reference("split_oak_log") and guide.detail.text.contains("Executable recipe; abstract input acquisition chain witnessed"),"Actual executable sourced recipe UI distinguishes full abstract chain")
	ck(guide.open_recipe_reference(Power.REFERENCE_RECIPE_IDS[0]) and guide.detail.text.contains("Reference only: no executable construction route verified"),"Existing blocked recipe remains explicitly reference only")
	for i in 10:guide.refresh_live_readiness()
	ck(guide._supply._witness_rebuilds==1 and session.production.snapshot()==stock_before,"Mobile live refresh does not recompute immutable witness or grant stock")
	# Actual owned stock remains valid regardless of source chain. This
	# finite test-only credit occurs after the no-mutation assertion.
	ck(session.production.credit_external(gap_resource,3,"fixture:owned-unwitnessed-stock"),"Explicit finite QA stock")
	ck(guide.open_resource_reference(gap_resource) and guide.detail.text.contains("Available owned stock: 3") and guide.detail.text.contains("upstream acquisition route incomplete"),"Owning existing stock never fabricates an acquisition witness")
	guide.queue_free()
	var model=session.research
	model.earned=100
	for id in model.nodes:
		if model.nodes[id].playability=="reference_only":
			var result:Dictionary=model.buy(id,model.ages.size()-1,0)
			ck(not result.ok and model.spent==0,"Pure reference research cannot debit actual points "+str(id))
	# The reference marker changes no persisted catalog or purchase history.
	# A formerly purchased terminal reference node remains a valid
	# historical fact, although the new UI cannot spend points on it.
	var legacy_id:="family_10_civic"
	var earlier:Dictionary=model.nodes[legacy_id]
	ck(earlier.playability=="reference_only","Known pure reference family")
	var chain:Array=[]
	var cursor:=legacy_id
	while model.nodes.has(cursor) and cursor not in chain:
		chain.push_front(cursor);cursor=str(model.nodes[cursor].prior)
	# Legacy schema 1 has no tier work constraints, but retains real prices.
	var old_purchases:Dictionary={}
	var old_spent:=0
	for id in chain:
		old_purchases[id]=100
		old_spent+=int(model.nodes[id].legacy_cost)
	var old:Dictionary={"schema":1,"earned":old_spent+10,"spent":old_spent,"last_day":100,"purchased":old_purchases,"legacy":[]}
	ck(model.restore(old,100,model.ages.size()-1,model.starter) and model.purchased.has(legacy_id),"Historical purchased reference-family identity retained")
	print("CITY_PLAYABILITY_QA checks=%d failures=%d counts=%s source_chain=%d manifest_sha256=%s"%[checks,failures,JSON.stringify(counts),available.size(),raw.sha256_text()])
	quit(1 if failures else 0)
