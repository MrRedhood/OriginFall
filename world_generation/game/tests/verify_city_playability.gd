extends SceneTree
## Build-time compiler and regression: all real V2 identities and effects.
## Output stays in test fixtures, not an extra runtime authority or asset pack.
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
	ck(world.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION),"Actual current V2 world")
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
	for id in catalog.resource_ids():
		var direct:Array=supply.source_routes(id,Binding.LATEST_REVISION,true)
		var desc:=supply.describe(id,owner,null,{"flora_revision":Binding.LATEST_REVISION,"city_v2":true})
		var route_kinds:Array=[]
		var imports:Array=[]
		for route in direct:
			if route.kind not in route_kinds:route_kinds.append(route.kind)
			if route.kind=="finite_external_trade":
				var evidence:Dictionary={"finite_initial_units":route.finite_initial_units,"era":route.era,"research_id":route.research_id,"building_ids":route.building_ids}
				if route.has("additional_research_id"):evidence["additional_research_id"]=route.additional_research_id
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
		for input in q.inputs:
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
			if recipes[q.id].status!="playable" or not q.inputs.keys().all(func(input):return available.has(input)):continue
			for output in q.outputs:
				if not available.has(output):available[output]=true;changed=true
	for id in resources:resources[id]["source_chain_witness"]=available.has(id)
	for q in catalog.list_recipes():recipes[q.id]["input_chain_witness"]=q.inputs.keys().all(func(input):return available.has(input))
	# The new finished stock witness is derived only through the real
	# commissioned building's manual recipes and its Industrial branch.
	for rid in ["civilian_yard_steel_stock","civilian_yard_steel_beam","civilian_yard_steel_rebar"]:
		ck(recipes[rid].stations==["BLD-930004"] and recipes[rid].input_chain_witness,"Exact paid yard and source witness "+rid)
		var families:Array=session.research.nodes.values().filter(func(row):return row.recipes.any(func(r):return r.id==rid))
		ck(families.size()==1 and families[0].rank==session.research.ages.find("Industrial") and "metal.civilian_steel" in families[0].grants,"Exact later-era research branch "+rid)
	for rid in ["civilian_kiln_potash_flux","civilian_kiln_small_glass_pane"]:
		ck(recipes[rid].stations==["BLD-000040"] and recipes[rid].input_chain_witness,"Exact paid handcraft chamber and source witness "+rid)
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
	# Explicitly keep import-only provenance and the small finite balance in
	# the source ledger; do not call these domestic production or unlimited.
	for resource in MaterialTrade.IMPORTS:
		var spec:Dictionary=MaterialTrade.IMPORTS[resource]
		ck(resources[resource].source_kinds==["finite_external_trade"] and resources[resource].producers.is_empty() and resources[resource].finite_external_trade[0].finite_initial_units==spec.units,"Exact finite external import only "+resource)
		ck(session.research.nodes.has(spec.gate) and session.research.nodes[spec.gate].rank<=session.research.ages.find(spec.era),"Exact existing research and later-era import gate "+resource)
		var required:=0
		for d in definitions:
			if buildings[d.id].status=="playable":required+=int(buildings[d.id].get("finite_external_material_requirements",{}).get(resource,0))
		ck(required>0 and required<=int(spec.units),"Opening merchant allotment covers one copy of every current affected operational plan "+resource)
	for resource in MaterialTrade.ELECTRICAL_IMPORTS:
		var offer:Dictionary=MaterialTrade.ELECTRICAL_IMPORTS[resource]
		var required:=0
		for type in Power.TYPES:required+=int(buildings[type].get("finite_external_commissioning_requirements",{}).get(resource,0))
		ck(resources[resource].source_kinds==["finite_external_trade"] and resources[resource].producers.is_empty() and resources[resource].finite_external_trade[0].finite_initial_units==offer.units and resources[resource].finite_external_trade[0].additional_research_id==offer.additional_gate and required>0 and required<=int(offer.units),"Exact finite commissioned hardware import only "+resource)
	ck(Power.TYPES.all(func(id):return profiles.connection_kind(id)=="build" and str(profiles.definition(id).get("use","")).to_lower().contains("commission")),"Actual build/asset guide exposes only paid conditional feeder endpoints")
	ck(buildings[Power.SOLAR].effects==["commissioned_solar_generation"] and buildings[Power.HUB].effects==["commissioned_transformer_feeder"] and "commissioned_sawmill_power" in buildings[Power.LOAD].effects,"Only three exact conditional commissioning effects")
	for id in Power.RECIPE_IDS:ck(recipes[id].stations==[Power.LOAD] and recipes[id].input_chain_witness,"Exact existing named-work powered recipe "+id)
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
	ck(definitions.filter(func(d):return d.role=="exterior").size()==1507 and blocked_count==1475 and actual_count==2364 and buildings["PBL-000111"].status=="playable" and buildings["PBL-000161"].effects==["civic_information"] and buildings["PBL-000148"].effects==["finite_player_material_trade"] and buildings["BLD-000030"].effects==["owned_storage","local_cargo_transfer","finite_player_material_trade"] and buildings["BLD-000761"].effects==["owned_storage","local_cargo_transfer","finite_player_material_trade"] and buildings["BLD-930003"].status=="playable" and buildings["BLD-930004"].status=="playable" and buildings["BLD-000141"].status=="reference_only" and buildings["PBL-000177"].status=="reference_only" and buildings["BLD-000026"].status=="playable" and buildings["BLD-930001"].status=="playable" and buildings["BLD-930002"].status=="playable" and buildings["PBL-000075"].status=="reference_only","Exact original exterior definitions retained; verified paid yard, existing root cellar, notice board and two wastewater endpoints gain only exact effects")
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
	var report:Dictionary={"schema":1,"scope":"Independent V2 current catalog, conditional owner-backed effects; not guaranteed availability","flora_revision":Binding.LATEST_REVISION,"construction_definitions":actual_count,"exterior_only_definitions":blocked_count,"counts":counts,"buildings":buildings,"resources":resources,"research":research,"recipes":recipes,"technology_tokens":techs}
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
