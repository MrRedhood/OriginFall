extends "res://game/tests/verify_food_field_aliases_session.gd"
const Forage=preload("res://game/scripts/city_forage_worksite_aliases.gd")
const DeskForage=preload("res://game/scripts/construction_panel.gd")
class ForageWorld extends SeedWorld:
	func sample_base(lat:float,lon:float,d:int=0)->Dictionary:
		var b:Dictionary=super.sample_base(lat,lon,d)
		var p:Array=global_meters(lat,lon)
		if absf(float(p[0])-750000)<220 and absf(float(p[1])-750000)<220:
			b["biome"]=5 if p[0]<750000 else 4
			b["temp"]=24.0;b["moisture"]=.56;b["freshwater_distance_m"]=80.0
		return b

func discover_source(id:String)->Array:
	var out:Array=[];var mode:=Forage.mode(id)
	for x in range(749820,750190,32):
		for z in range(749820,750190,32):
			var p:Array=w.from_global_meters(x,z)
			var sid:=Forage.SeedSites.cell_id(w,p[0],p[1])
			var d:Dictionary=s.surface_worksites._source(sid if mode=="seed" else mode+":"+sid)
			if Forage.supports(id,d,w):
				var pt:Array=w.global_meters(d.lat,d.lon)
				var distance:=Vector2(pt[0]-750000,pt[1]-750000).length()
				if distance<=175.0:out.append({"source":d,"distance":distance})
	out.sort_custom(func(a,b):return a.distance<b.distance if a.distance!=b.distance else str(a.source.id)<str(b.source.id))
	return out

func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	# Pick a deterministic actual seed with two distinct savanna cached
	# propagules. Inspect real source definitions, never fabricate a cache.
	var chosen_seed:=0
	for seed in range(20261231,20261280):
		var trial:=ForageWorld.new()
		if not trial.configure_virtual(seed,1500000,0,FieldBinding.LATEST_REVISION):continue
		var n:=0;var ids:Dictionary={}
		for x in range(749830,750000,32):
			for z in range(749830,750180,32):
				var p:Array=trial.from_global_meters(x,z)
				var d:=Forage.SeedSites.definition(trial,Forage.SeedSites.cell_id(trial,p[0],p[1]))
				if Forage.supports("BLD-001678",d,trial):
					var pt:Array=trial.global_meters(d.lat,d.lon)
					if Vector2(pt[0]-750000,pt[1]-750000).length()<=175.0:ids[d.id]=true
		n=ids.size()
		if n>=2:chosen_seed=seed;break
	if not need(chosen_seed>0,"Actual deterministic suitable savanna cache cohort"):quit(1);return
	print("FORAGE_TEST_SEED ",chosen_seed)
	w=ForageWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(chosen_seed,1500000,0,FieldBinding.LATEST_REVISION),"Actual world with explicit habitat fixture"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual independent owner setup"):quit(1);return
	var ids:=Forage.ids()
	var supply:=FoodSupply.new(s.catalog);var scope={"city_v2":true,"flora_revision":FieldBinding.LATEST_REVISION}
	var fingerprint:String=s.construction.catalog_fingerprint()
	for id in ids:
		var d:Dictionary=s.construction.definition(id)
		check(Forage.matches(d) and d.role=="exterior" and str(s.research.gates.get(id,""))==Forage.gate(id) and Classifier.building(d,s.catalog,s.construction).effects==["finite_wilderness_collection"],"Exact original fixed settlement food source site "+id)
		for stage in d.stages:
			for resource in stage.materials:check(supply.describe(resource,s.construction,null,scope).source_chain_witness,"Exact finite construction material source "+id)
		for resource in Forage.resources(id):check(supply.describe(resource,s.construction,null,scope).source_chain_witness,"Exact already-supported natural resource witness "+resource)
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",12,"forage-homes") and s.production.credit_external("hazelnut",60000,"fixture:forage:food") and s.production.credit_external("spring_water",60000,"fixture:forage:water"),"Actual founders and finite explicit stock fixture"):quit(1);return
	for i in 12:
		if not need(not request("BLD-000001",750030+(i%6)*9,750040+floori(float(i)/6.0)*9).is_empty(),"Actual starter houses"):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Actual elapsed settlement founding"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit point pool acceleration"):quit(1);return
	# Reserve rarest source types first; an actual camp/source midpoint and
	# safe local routes are verified before each ordinary fixed placement.
	var order=["BLD-001658","BLD-001678","BLD-001680","BLD-001652","BLD-001672","BLD-001005","BLD-001015","BLD-001660","BLD-001003","BLD-001013"]
	var sites:Dictionary={};var reserved:Dictionary={}
	for id in order:
		if not need(buy_gate(Forage.gate(id)) and seed_bill(id,1,"forage-"+id),"Actual historical knowledge and paid finite materials "+id):quit(1);return
		var candidates:=discover_source(id);var made:=""
		for item in candidates:
			var src:Dictionary=item.source
			if reserved.has(src.id) or not s.construction.vegetation_occupation(src.lat,src.lon,0.0).is_empty():continue
			var pos:Array=w.global_meters(src.lat,src.lon)
			var origin:=Vector2(750000,750000)
			var target:=Vector2(pos[0],pos[1])
			var mid:=origin.lerp(target,.5)
			for iz in range(-2,3):
				for ix in range(-2,3):
					var point:=mid+Vector2(ix*12,iz*12)
					if point.distance_to(origin)>91 or point.distance_to(target)>91 or point.distance_to(target)<18:continue
					var pt:Array=w.from_global_meters(point.x,point.y)
					var quote:Dictionary=s.construction.assess(id,pt[0],pt[1],day,s.current_techs(),s.current_era())
					if not quote.get("ok",false):continue
					if not s.surface_worksites._source_route({"lat":pt[0],"lon":pt[1]},src,day):continue
					made=request(id,point.x,point.y)
					if not made.is_empty():
						reserved[src.id]=true;sites[id]={"inst":made,"source":src.id};break
				if not made.is_empty():break
			if not made.is_empty():break
		if not need(not made.is_empty(),"Actual paid site and genuine local source selected "+id+" candidates "+str(candidates.size())):quit(1);return
		check(s.surface_worksites.view(made,camp[0],camp[1],day,s.current_era()).is_empty(),"Unfinished site cannot bind source")
	if not need(step_with_ecology(120) and sites.values().all(func(row):return paid(row.inst) and s.construction.structurally_ready(row.inst)),"All ten actual paid buildings completed"):quit(1);return
	for id in order:
		var slot:Dictionary=sites[id];var r:Dictionary=s.construction.get_instance(slot.inst)
		var v:Dictionary=s.surface_worksites.view(slot.inst,r.lat,r.lon,day,s.current_era())
		check(v.ready and v.kind=="wilderness_collection","Actual selected source panel adapter "+id)
		var expected:Dictionary=s.surface_worksites._source(slot.source)
		if not need(Forage.supports(id,expected,w),"Exact compatible source and habitat "+id):quit(1);return
		check(not s.command_surface_worksite({"api":1,"action":"surface_bind","instance_id":slot.inst,"source_id":"SITE:fake"},r.lat,r.lon,day).ok,"Arbitrary fake source rejected")
		var q:Dictionary=s.command_surface_worksite({"api":1,"action":"surface_bind","instance_id":slot.inst,"source_id":slot.source},r.lat,r.lon,day)
		if not need(q.ok,"Actual source binding "+id+" "+str(q)):quit(1);return
		check(not s.loose.sites.has(slot.source),"Binding grants no free stock")
	if not need(step_with_ecology(day+1),"Actual named wilderness collection shift"):quit(1);return
	var worked:Dictionary={};var total:=0;var seed_units:=0
	for shift in s.surface_worksites.daily_assignments(day):
		var station:String=shift.station;worked[station]=true;total+=int(shift.units)
		var r:Dictionary=s.construction.get_instance(station)
		var d:Dictionary=s.surface_worksites._source(shift.source_id)
		check(Forage.supports(r.definition_id,d,w) and s.loose.receipts.has(shift.request_id),"Actual exact finite source receipt")
		check(s.careers.view().actual_shifts[shift.entity_id].station==station and s.careers.profile(shift.entity_id).current_role==Forage.profession(r.definition_id),"Actual named specialty on live workforce")
		if d.kind=="wild_seed":
			seed_units+=int(shift.units)
			check(shift.units==d.capacity and s.loose.sites[d.id].remaining==0,"Actual whole finite seed cache exhausted")
	if not need(worked.size()==ids.size() and total>0 and seed_units>0 and s.production.audit().valid,"All ten actual worked local sites and conserved stock"):quit(1);return
	var saved:=checkpoint()
	var loaded:Dictionary=s.load_snapshot(saved)
	if not need(not loaded.is_empty(),"Actual full save restores source work, seed and named professions"):quit(1);return
	e=loaded.ecology
	check(checkpoint()==saved and s.construction.catalog_fingerprint()==fingerprint,"Original construction fingerprint and exact normalized save")
	var missing:Dictionary=s.research.purchased.duplicate(true);missing.erase(Forage.gate("BLD-001658"))
	check(not s.surface_worksites.validate_forage_research(missing),"Unpaid historical forage gate rejected")
	var before_count:int=s.loose.receipts.size()
	if not need(step_with_ecology(day+1),"Actual next daily collection boundary"):quit(1);return
	check(s.loose.receipts.size()==before_count,"No second collection from exhausted seed/forage pools")
	print("FOOD_FORAGE_ALIASES_QA checks=",checks," failures=",failures," sites=",ids.size()," named_sites=",worked.size()," actual_units=",total," seed_units=",seed_units," day=",day)
	quit(int(failures>0))
