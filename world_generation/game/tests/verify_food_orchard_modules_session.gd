extends "res://game/tests/verify_food_field_aliases_session.gd"
const Modules=preload("res://game/scripts/city_orchard_module_aliases.gd")
const TreeOwner=preload("res://game/scripts/city_orchards.gd")
const CultureOwner=preload("res://game/scripts/cultivation.gd")
class OrchardModuleWorld extends SeedWorld:
	func sample_base(lat:float,lon:float,d:int=0)->Dictionary:
		var b:Dictionary=super.sample_base(lat,lon,d)
		var p:Array=global_meters(lat,lon)
		if p[0]>=750095 and p[0]<750155 and p[1]>=750080 and p[1]<750180:b["biome"]=1
		return b
	# Explicit sterile cleared QA construction yard. No natural source is
	# invented or removed in shipped world generation.
	func render_snapshot():return self
	func natural_instances(_chunk:Vector2i,_day:int=0,_only_floating:bool=false)->Array[Dictionary]:return []

func lower_day(target:int)->bool:
	var finished:=false
	for attempt in 100:
		var q:Dictionary=s.construction.advance_calendar(target,1000)
		if not q.ok:printerr("LOWER_CALENDAR ",q);return false
		if not q.pending:finished=true;break
	if not finished:return false
	for attempt in 20:
		if s.cultivation.advance_budget(target,128).complete:return true
	return false

func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	w=OrchardModuleWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,FieldBinding.LATEST_REVISION),"Actual compatible world with explicit cleared mixed-habitat test yard"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual normal settlement and orchard owner"):quit(1);return
	var ids:=Modules.ids();var fingerprint:String=s.construction.catalog_fingerprint()
	var scope={"city_v2":true,"flora_revision":FieldBinding.LATEST_REVISION};var supply:=FoodSupply.new(s.catalog)
	for id in ids:
		var d:Dictionary=s.construction.definition(id);var a:=Modules.asset(id);var row:Array=s.cultivation.orchards.species[a]
		check(Modules.matches(d) and Modules.supported(d,s.construction) and s.research.gates[id]==Modules.gate(id) and Classifier.building(d,s.catalog,s.construction).effects==["perennial_orchard_cultivation"],"Exact historical paid orchard role "+id)
		check(supply.describe(row[0],s.construction,null,scope).source_chain_witness and supply.describe(row[1],s.construction,null,scope).source_chain_witness,"Original genuine propagation and harvest routes "+a)
		for stage in d.stages:
			for resource in stage.materials:check(supply.describe(resource,s.construction,null,scope).source_chain_witness,"Actual finite construction material "+id)
	check(not Modules.has("PBL-000126"),"Mango full crown does not fit 13x11 historical footprint, no false promotion")
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",12,"orchard-module-homes") and s.production.credit_external("hazelnut",60000,"fixture:orchardmodule:food") and s.production.credit_external("spring_water",60000,"fixture:orchardmodule:water"),"Actual founders and explicit finite fixture stock"):quit(1);return
	for i in 12:
		if not need(not request("BLD-000001",750030+(i%6)*9,750030+floori(float(i)/6.0)*9).is_empty(),"Actual paid housing"):quit(1);return
	if not need(step_with_ecology(20),"Actual elapsed early civilization"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter) and buy_gate("agriculture_basic"),"Explicit point fixture and actual prior agriculture research"):quit(1);return
	var sites:Dictionary={};var i:=0
	for id in ids:
		if not need(buy_gate(Modules.gate(id)) and seed_bill(id,1,"orchard-module-"+id),"Actual paid historical gate and materials"):quit(1);return
		var inst:=request(id,750115+25*i,750115,2)
		if not need(not inst.is_empty(),"Actual original fixed orchard yard "+id):quit(1);return
		sites[id]=inst;i+=1
		var r:Dictionary=s.construction.get_instance(inst);var a:=Modules.asset(id);var radius:float=s.cultivation.orchards.species[a][6]
		check(not Modules.admitted(s.construction,r,a,r.lat,r.lon,radius),"Unfinished yard cannot accept a tree")
	if not need(step_with_ecology(60) and sites.values().all(func(id):return paid(id) and s.construction.structurally_ready(id)),"Actual completed three paid original sites"):quit(1);return
	while CAL.season_slot(day)!=0:
		if not need(step_with_ecology(day+1),"Actual spring planting season"):quit(1);return
	var planted:Dictionary={}
	for id in ids:
		var inst:String=sites[id];var r:Dictionary=s.construction.get_instance(inst);var a:=Modules.asset(id);var species:Array=s.cultivation.orchards.species[a]
		if not need(s.production.credit_external(str(species[0]),2,"fixture:orchardmodule:propagules:"+a),"Explicit finite existing tree propagule stock"):quit(1);return
		check(Modules.admitted(s.construction,r,a,r.lat,r.lon,float(species[6])),"Exact full crown fits its paid footprint")
		var wrong:String=Modules.asset(ids[(ids.find(id)+1)%ids.size()])
		check(not s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":wrong},r.lat,r.lon,day).ok,"Unrelated tree rejected within dedicated yard")
		var edge:Array=w.from_global_meters(float(r.tiles.x)+.1,float(r.tiles.z)+.1)
		check(not s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":a},edge[0],edge[1],day).ok,"Tree crown that crosses plot boundary refused")
		var q:Dictionary=s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":a},r.lat,r.lon,day)
		if not need(q.ok and s.production.available(species[0])==1 and s.cultivation.orchards.rows[q.id].module==inst,"Actual ordinary one-propagule debit into exact yard "+id+" "+str(q)):quit(1);return
		planted[id]=q.id
		check(not s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":a},r.lat,r.lon,day).ok,"Duplicate crown planting rejected")
		check(not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":q.id},r.lat,r.lon,day).ok,"No instantaneous juvenile crop")
		var near:Dictionary=s.cultivation.view(r.lat,r.lon,day,s.current_era(),s.current_techs())
		check(near.plots.any(func(row):return row.id==q.id and row.module_id==inst and row.state=="growing"),"Actual orchard panel identifies paid module and juvenile state")
	var active:=checkpoint();var loaded:Dictionary=s.load_snapshot(active)
	if not need(not loaded.is_empty(),"Actual active full normal settlement save with dedicated orchard trees"):quit(1);return
	e=loaded.ecology
	check(checkpoint()==active and s.construction.catalog_fingerprint()==fingerprint,"Exact old construction fingerprint and normalized orchard save")
	var forged:=active.duplicate(true)
	forged.cultivation.orchards.rows[planted[ids[0]]].module=sites[ids[1]]
	check(s.load_snapshot(forged).is_empty() and checkpoint()==active,"Wrong paid module identity rejected in actual full-save validator")
	var history:Dictionary=s.research.purchased.duplicate(true);history.erase(Modules.gate(ids[0]))
	check(not s.cultivation.orchards.validate_module_research(history),"Unpaid actual historical module gate rejected")
	# Long-horizon compact component continuation from the actual planted
	# settlement. Real production and construction calendar, real orchard
	# biology and harvest transaction; do not invent a mature tree snapshot.
	var harvested:Dictionary={};var quantities:Dictionary={};var start:=day
	while harvested.size()<ids.size() and day<start+8000:
		day+=1
		if not need(lower_day(day),"Actual lower production/construction/orchard day"):quit(1);return
		for id in ids:
			if harvested.has(id):continue
			var tid:String=planted[id];var tree:Dictionary=s.cultivation.orchards.rows[tid]
			if not s.cultivation.orchards._weather_cache.has(tid):continue
			if not s.cultivation.orchards._ready(tree,day,s.cultivation.orchards._weather_cache[tid]):continue
			var got:Dictionary=s.cultivation.harvest(tid,tree.lat,tree.lon,day)
			if not need(got.ok and got.units==TreeOwner.harvest_units(tree.asset),"Actual full juvenile and seasonal fruit maturity harvest "+id+" "+str(got)):quit(1);return
			harvested[id]=true;quantities[got.resource_id]=got.units
			check(s.production.available(got.resource_id)==got.units and s.cultivation.orchards.rows[tid].harvests.size()==1,"Exact finite produced stock and persistent tree "+id)
	if not need(harvested.size()==3 and s.production.audit().valid,"All actual orchard module biological harvests completed"):quit(1);return
	var final_state:Dictionary=normalized(s.cultivation.snapshot());var owner:=CultureOwner.new(w,s.production,s.construction,s.water_service)
	if not need(owner.restore(final_state,day,normalized(s.production.snapshot()),day),"Actual lower owner long-horizon harvested tree/module receipts validate"):quit(1);return
	check(normalized(owner.snapshot())==final_state,"Exact long-horizon orchard owner save restored")
	print("FOOD_ORCHARD_MODULES_QA checks=",checks," failures=",failures," sites=",ids.size()," actual_harvests=",harvested.size()," quantities=",quantities," day=",day," lower_owner_only_after_full_active_save=true")
	quit(int(failures>0))
