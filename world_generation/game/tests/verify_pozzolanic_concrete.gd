extends "res://game/tests/verify_lime_material_chain.gd"
## Actual V2 finite pumice, already-paid lime and stone workshops, and
## a separately gated Industrial abstract concrete stock transformation.
const Pumice=preload("res://game/scripts/pumice_margin_stock.gd")
const Coords=preload("res://game/scripts/virtual_world_coordinates.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const OLD_SHA:="cf518d858c1c9e9db8b9b68b457764abeeb20459709853a35b94a45f1175abc1"
const PUMICE_SITES:=[[43811966,87567607],[43811965,87567606],[43811963,87567607],[43811962,87567606],[43811962,87567607],[43811962,87567608],[43811960,87567607],[43811959,87567607]]
var pumice_total:=0

func gather_extra(w,s,e)->bool:
	var old:=Catalog.new("res://tests/fixtures/production_catalog_846.json")
	if not ck(old.valid and old.digest==OLD_SHA and s.catalog.accepts_save_digest(old.digest) and s.catalog.recipe("concrete")==old.recipe("concrete") and s.catalog.recipe("pumice_aggregate")==old.recipe("pumice_aggregate"),"Exact prior catalog, unchanged Portland concrete and aggregate recipe"):return false
	for id in ["stonework_pumice_aggregate","stonework_pozzolanic_concrete"]:
		ck(not s.catalog.save_recipe_allowed(old.digest,id),"New route cannot impersonate exact historical recipe")
	# An actual pre-concrete catalog session creates a legacy mineral receipt
	# and its owned mineral stock. Restore it against the successor without
	# changing the original resource identity or owned source quantities.
	var history:=Session.new();var history_e:=Ecology.new()
	if not ck(history.configure(w,old) and history_e.initialize(w,Plants.new(w.world_seed),null,false) and history.ensure_gathering(history_e),"Actual historical 846 authority"):return false
	var granite:=Loose.geographic_source(w,43811966,87579011)
	if not ck(granite.get("resource_id")=="granite" and history.gather_loose(granite.id,granite.lat,granite.lon,0).ok,"Known previous granite source still collectible"):return false
	var historical_save:Dictionary=history.snapshot(history_e)
	var historical_point:Array=w.global_meters(granite.lat,granite.lon)
	var historical_regions:=Regions.new();historical_regions.configure(w.world_seed)
	historical_save.view={"lat":granite.lat,"lon":granite.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coords.from_meters(historical_point[0],historical_point[1],w.side_length_m),"virtual_region_state":historical_regions.snapshot()}
	var migrated:=Session.new()
	if not ck(migrated.configure(w),"Actual current successor"):return false
	var history_load:Dictionary=migrated.load_snapshot(JSON.parse_string(JSON.stringify(historical_save,"",true,true)))
	var expected_stock:Dictionary=history.production.snapshot();expected_stock.catalog_digest=s.catalog.digest
	ck(not history_load.is_empty() and migrated.production.snapshot()==expected_stock and migrated.loose.snapshot()==history.loose.snapshot(),"Exact 846 receipt and mineral stock migrated; only catalog digest promoted")
	history.close_site_clearance();migrated.close_site_clearance()
	var replay:=World.new();replay.configure_virtual(w.world_seed)
	var old_map:=World.new();old_map.configure_virtual(w.world_seed,Coords.LEGACY_SIDE_M)
	var first:Dictionary={}
	for ij in PUMICE_SITES:
		var d:=Loose.geographic_source(w,ij[0],ij[1])
		if not ck(d.get("resource_id")=="pumice" and d.evidence.contains(Pumice.POLICY) and Loose.geographic_source(replay,ij[0],ij[1])==d and d.rate==0 and d.interval==0,"Actual finite deterministic V2 source "+str(ij)):return false
		var p:Array=Loose.source_point(w,ij[0],ij[1])
		var base:Dictionary=w.sample(p[0],p[1],180)
		ck(Pumice.candidate(w,ij[0],ij[1],p[0],p[1],base)==d and Pumice.candidate(old_map,ij[0],ij[1],p[0],p[1],base).is_empty(),"Exact V2 policy; legacy virtual world untouched")
		var fake:=base.duplicate(true);fake.water="ocean"
		ck(Pumice.candidate(w,ij[0],ij[1],p[0],p[1],fake).is_empty(),"Reject submerged pumice")
		if first.is_empty():
			first=d
			var distant:Array=w.geodesic(d.lat,d.lon,400,0)
			ck(not s.loose.quote(d.id,distant[0],distant[1],"Stone Age",true).ready,"Cannot collect remotely")
			s.loose.set_wild_seed_occupation_guard(func(_lat:float,_lon:float,_radius:float)->String:return "occupied QA fixture")
			ck(not s.loose.quote(d.id,d.lat,d.lon,"Stone Age",true).ready,"Cannot collect occupied fragment")
			s.loose.set_wild_seed_occupation_guard(Callable(s.construction,"vegetation_occupation"))
		var r:Dictionary=s.gather_loose(d.id,d.lat,d.lon,0)
		if not ck(r.ok and r.resource_id=="pumice" and int(r.units)==3 and s.loose.sites[d.id].remaining==d.capacity-r.units,"Exact capped actual collection"):return false
		pumice_total+=int(r.units);ck(not s.gather_loose(d.id,d.lat,d.lon,0).ok,"No second daily receipt")
	ck(pumice_total==24 and s.production.available("pumice")==24 and s.production.audit().valid,"All 24 pumice units from real finite owned V2 stock")
	for key in s.production.snapshot().external:ck(str(key).begins_with("loose:"),"No fabricated mineral credit")
	# Receipt provenance and physical quantities are validated by the actual
	# authoritative complete session restore, before any construction.
	var saved:Dictionary=s.snapshot(e);var point:Array=w.global_meters(first.lat,first.lon)
	var region:=Regions.new();region.configure(w.world_seed)
	saved.view={"lat":first.lat,"lon":first.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coords.from_meters(point[0],point[1],w.side_length_m),"virtual_region_state":region.snapshot()}
	var check_session:=Session.new()
	if not ck(check_session.configure(w),"Fresh authoritative validator"):return false
	var bad:=saved.duplicate(true);bad.loose.sites[first.id].definition.evidence="forged pumice"
	ck(check_session.load_snapshot(bad).is_empty(),"Reject forged physical-source evidence")
	bad=saved.duplicate(true);bad.loose.sites[first.id].remaining+=1
	ck(check_session.load_snapshot(bad).is_empty(),"Reject minted pumice remainder")
	var loaded:Dictionary=check_session.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not loaded.is_empty() and check_session.loose.snapshot()==s.loose.snapshot() and check_session.production.snapshot()==s.production.snapshot(),"Exact full source/receipt/stock save reconciliation")
	if not loaded.is_empty():ck(not check_session.gather_loose(first.id,first.lat,first.lon,0).ok,"Daily cap survives full reload")
	check_session.close_site_clearance()
	# Actual historic known basalt, granite, and limestone regressions are
	# exercised separately; verify previous volcanic basalt adjacency here.
	var basalt:=false
	for dz in range(-4,5):
		for dx in range(-4,5):
			var near:Array=w.geodesic(first.lat,first.lon,dx*32.0,dz*32.0);var ij:=Loose.source_indices(w,near[0],near[1]);var before:=Loose.geographic_source(w,ij[0],ij[1])
			if before.get("resource_id")=="basalt" and before.evidence=="Actual eligible terrestrial landform; finite loose surface material only" and before.capacity==10+floori(w.lattice(ij[0],ij[1],0,681)*13):basalt=true;break
		if basalt:break
	ck(basalt,"Actual older basalt stock unchanged beside additive pumice")
	return failures==0

func verify_extra(_w,s,owner,instance:String,kiln:String,techs:Array,day:int)->bool:
	var old:=Catalog.new("res://tests/fixtures/production_catalog_846.json")
	var source:=Supply.new(s.catalog)
	var desc:=source.describe("concrete_mix",owner,null,{"city_v2":true})
	# The later paid Concrete Masonry Works now owns both Portland recipes.
	# Guide connectivity is station compatibility, never proof of free material.
	ck(desc.producers.any(func(q):return q.id=="stonework_pozzolanic_concrete" and q.workstation=="BLD-000195" and q.connected) and desc.producers.any(func(q):return q.id=="concrete" and q.workstation=="BLD-000299" and q.connected) and desc.producers.any(func(q):return q.id=="domestic_mix_graded_concrete" and q.workstation=="BLD-000299" and q.connected),"Guide distinguishes paid pozzolanic and later Portland routes at their exact respective stations")
	ck(source.source_routes("pumice",9,true).size()==1 and source.source_routes("pumice",9,true)[0].detail.contains("V2 finite"),"Guide exposes real V2 geography only, no fictional caldera")
	# Actual normal family gates; finite accelerated QA points (not a game grant).
	var research=s.research
	var family:String=""
	for id in research.nodes:
		var n:Dictionary=research.nodes[id]
		if n.recipes.any(func(q):return q.id=="stonework_pozzolanic_concrete" and q.playability=="playable"):family=id;break
	if not ck(not family.is_empty() and int(research.nodes[family].rank)==7 and "masonry.concrete" in research.nodes[family].grants and "masonry.concrete" not in s.current_techs(),"Actual Industrial research family grants exact recipe only after purchase"):return false
	ck(not research.buy(family,7,research.last_day).ok,"Reject skipping predecessor and missing point balance")
	var chain:Array=[];var pointer:=family
	while not pointer.is_empty():
		chain.push_front(pointer);pointer=str(research.nodes[pointer].prior)
	var total_cost:=0
	for id in chain:total_cost+=int(research.nodes[id].cost)
	research.earned=total_cost
	for id in chain:ck(research.buy(id,7,research.last_day).ok,"Actual ordered finite research purchase "+id)
	ck(research.points()==0 and "masonry.concrete" in s.current_techs(),"Actual paid research entitlement, no point duplication")
	# Prior lime chain consumed four of eight units. One Industrial mix
	# therefore consumes the exact four remaining slaked lime units.
	techs.append_array(s.current_techs())
	var p:="pumice_rough_block";var a:="stonework_pumice_aggregate";var c:="stonework_pozzolanic_concrete"
	ck("stone.aggregate" in techs,"Research actually includes aggregate knowledge")
	ck(not owner.recipe_quote(instance,c,techs,"Classical",1).ready and not owner.recipe_quote(instance,c,[],"Industrial",1).ready and not owner.recipe_quote(kiln,c,techs,"Industrial",1).ready and not owner.recipe_quote(instance,"concrete",techs,"Industrial",1).ready,"Industrial era, exact technology and respective recipe station required")
	for i in 2:
		var job:Dictionary=owner.start_recipe(instance,p,techs,"Industrial",1)
		if not ck(job.ok and advance_owner(owner,day+1),"Paid stone workshop prepares owned volcanic stock"):return false
		day+=1
	ck(s.production.available("pumice")==4 and s.production.available("pumice_rough_block")==16,"Exact actual 20 pumice consumed into 16 rough blocks")
	var grade:Dictionary=owner.start_recipe(instance,a,techs,"Industrial",1)
	if not ck(grade.ok and advance_owner(owner,day+1) and s.production.available("pumice_rough_block")==6 and s.production.available("pumice_crushed_aggregate")==7 and s.production.available("pumice_stone_dust")==2,"Actual stone workshop grades finite owned blocks, no self-dependent industrial yard"):return false
	day+=1
	# Finite non-mineral QA river feedstock, explicitly labeled. No arbitrary
	# concrete, aggregate, pumice or lime stock injection.
	ck(s.production.credit_external("river_sand",6,"fixture:concrete:river_sand") and s.production.credit_external("river_freshwater",2,"fixture:concrete:water"),"Finite river feedstock")
	var job:Dictionary=owner.start_recipe(instance,c,techs,"Industrial",1)
	if not ck(job.ok and s.production.available("pumice_stone_dust")==0 and s.production.available("pumice_crushed_aggregate")==0 and s.production.available("slaked_lime")==0 and s.production.available("concrete_mix")==0,"Actual exact inputs reserved; no premature concrete"):return false
	var pending:Dictionary=s.production.snapshot();var restored:=Stock.new(s.catalog)
	ck(restored.restore(pending) and restored.snapshot()==pending,"New pending concrete job roundtrips")
	var fake:=pending.duplicate(true);fake.catalog_digest=old.digest
	ck(not restored.restore(fake) and restored.snapshot()==pending,"Historical digest cannot carry new concrete job")
	if not ck(advance_owner(owner,day+1) and s.production.available("concrete_mix")==18 and s.production.available("portland_cement")==0 and s.production.audit().valid,"18 paid concrete stock units; no Portland cement production claim"):return false
	var saved:Dictionary=s.production.snapshot();var hash:=JSON.stringify(saved,"",true,true).sha256_text()
	ck(restored.restore(saved) and JSON.stringify(restored.snapshot(),"",true,true).sha256_text()==hash,"Exact final paid stock and job history")
	ck(not owner.recipe_quote(instance,c,techs,"Industrial",1).ready,"Cannot repeat exhausted materials")
	print("POZZOLANIC_CONCRETE_QA checks=",checks," failures=",failures," pumice=",pumice_total," concrete=",s.production.available("concrete_mix")," production_sha256=",hash)
	return failures==0
