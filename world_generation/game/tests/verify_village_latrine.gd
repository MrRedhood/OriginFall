extends "res://game/tests/verify_paid_kiln_sites.gd"
## Actual original paid Neolithic latrine, finite abstract handwashing,
## persistent pit fill and no free reopening. All owned construction,
## water and rations are real opening stock or ordinary gathered/produced
## materials; only research points are a validated old-schema QA balance.
const LAT:="BLD-000034"
const GATE:="family_1_industry"
const PIT_CAP:=36
const PIT_DAILY:=6
const Planning=preload("res://game/scripts/city_planning_coverage.gd")

func find_site(w,s,id:String,camp:Array,day:int)->Array:
	for distance in [20,30,40,50,70,90,110]:
		for direction in 16:
			var angle:=direction*TAU/16.0;var p:Array=w.geodesic(camp[0],camp[1],distance*cos(angle),distance*sin(angle))
			if id==LAT:
				# The same independent conservative site choice can run on
				# the *prior* executable before any new service existed.
				var terrain:Dictionary=w.sample(p[0],p[1],day);var survey:Dictionary=w.assess_site(p[0],p[1],5.5,day)
				if terrain.water!="none" or terrain.freshwater_distance_m<128.0 or survey.submerged or survey.result=="prohibited" or float(survey.get("max_moisture",terrain.get("soil_moisture",INF)))>.70 or float(survey.slope_degrees)>8.0 or terrain.climate.storm:continue
			if s.construction.assess(id,p[0],p[1],day,s.current_techs(),s.current_era()).ok:return p
	return []

func day_to_budget(e,s,target:int,budget:int)->bool:
	while int(e.tick)/E.DAY_TICKS<target:
		var day:int=int(e.tick)/E.DAY_TICKS+1;var loops:=0
		while int(e.tick)/E.DAY_TICKS<day and loops<10000:e.advance_days(day,budget);loops+=1
		if loops>=10000:return false
		loops=0
		while not s.synchronized(day) and loops<10000:
			var result:Dictionary=s.advance(day,budget)
			if not result.ok:printerr(result);return false
			loops+=1
		if loops>=10000:return false
	return s.synchronized(target)

func run()->void:
	var args:=OS.get_cmdline_user_args();var emit:=args.find("--emit-latrine-prior")
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual seeded normal V2 session"):quit(1);return
	s.set_site_async_generation(false)
	var d:Dictionary=s.construction.definition(LAT);var authored:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	ck(d==authored.records.filter(func(row):return row.id==LAT)[0] and d.capacity==0 and d.role=="sanitation" and d.pack_file=="Settlement_Infrastructure_004.glb" and s.definitions.records.size()==(2364+2+int(preload("res://game/scripts/city_census_office.gd").enabled())+int(preload("res://game/scripts/city_grain_elevator.gd").enabled())+int(preload("res://game/scripts/city_manual_reserve_depot.gd").enabled())+int(preload("res://game/scripts/city_glass_workshop.gd").enabled())+int(preload("res://game/scripts/city_segmented_raw_tank.gd").enabled())+int(preload("res://game/scripts/city_seed_bank.gd").enabled())+int(preload("res://game/scripts/city_wood_tool_workshop.gd").enabled())+int(preload("res://game/scripts/city_wood_tub_workshop.gd").enabled())+int(preload("res://game/scripts/city_cobbler_workshop.gd").enabled())) and 2362 in s.definitions.compatible_prefix_counts and 2360 in s.definitions.compatible_prefix_counts,"Exact original authored building, footprint, stages and persistent definition")
	ck(s.research.gates[LAT]==GATE,"Exact existing Neolithic family, no reassigned research")
	if emit<0:
		ck(Playability.building(d,s.catalog,s.construction).effects==["staffed_hygiene"],"Only actual bounded hygiene effect")
		var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,e,s.production)
		ck(profiles.connection_kind(LAT)=="build" and profiles.definition(LAT).use.contains("finite pit closes") and profiles.definition(LAT).find.contains("groundwater flow is not modeled"),"Actual build card and candid site limitation")
	var camp:=find_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and gather_other_stock(w,s,e),"Actual camp and finite owned materials/rations"):quit(1);return
	var hearth:=build_paid(w,s,"BLD-000031",camp,0)
	if not ck(not hearth.is_empty() and day_to(e,s,3) and s.current_era()=="Neolithic" and s.construction.is_operational(hearth.id),"Actual elapsed paid starter hearth"):quit(1);return
	ck(not s.command({"api":1,"action":"research_unlock","research_id":GATE},3).ok,"No free research")
	ck(s.research.restore({"schema":1,"earned":int(s.research.nodes[GATE].cost),"spent":0,"last_day":3,"purchased":{},"legacy":[]},3,s.camp.rank,s.research.starter),"Explicit legal inherited QA point balance")
	if not ck(s.command({"api":1,"action":"research_unlock","research_id":GATE},3).ok and s.research.points()==0,"Actual bought original family"):quit(1);return
	var bundle:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth.id,"recipe_id":"reed_thatch_handbundle","workers":2},3)
	if not ck(bundle.ok and day_to(e,s,4) and s.production.job(bundle.job_id).status=="completed" and s.production.available("common_reed_thatch")==10,"Actual paid reed-thatch stock"):quit(1);return
	var point:=find_site(w,s,LAT,camp,4)
	if not ck(not point.is_empty(),"Actual conservative dry local separated site"):quit(1);return
	var place:Dictionary=s.command({"api":1,"action":"place","definition_id":LAT,"lat":point[0],"lon":point[1],"accept_conditional":true},4)
	if not ck(place.ok and s.command({"api":1,"action":"set_crew","instance_id":place.instance.id,"workers":8},4).ok,"Actual paid original latrine blueprint"):quit(1);return
	var inst:String=place.instance.id
	ck(not s.construction.is_operational(inst),"Unfinished pit cannot serve")
	var day:=4
	for i in range(5,16):
		day=i
		if not ck(day_to(e,s,day),"Actual elapsed paid construction"):quit(1);return
		if s.construction.is_operational(inst):break
	if not ck(s.construction.is_operational(inst),"Original latrine completed actual stages"):quit(1);return
	for i in d.stages.size():
		var receipt:Dictionary=s.production.reservation("build:"+inst+":stage:"+str(i))
		ck(receipt.status=="consumed" and d.stages[i].materials.keys().all(func(k):return int(receipt.requirements.get(k,0))==int(d.stages[i].materials[k])),"Exact paid stage "+str(i))
	var paid:Dictionary=s.construction.get_instance(inst)
	var first_state:=checkpoint(w,s,e,camp)
	if emit>=0:
		ck(s.hygiene.snapshot().schema==1 and s.hygiene.snapshot().history.is_empty(),"Prior executable has no invented latrine service")
		var file:=FileAccess.open(args[emit+1],FileAccess.WRITE)
		if file==null:quit(1);return
		file.store_string(JSON.stringify(first_state,"",true,true));file.close()
		print("LATRINE_PRIOR_QA checks=",checks," failures=",failures," day=",day," sha256=",JSON.stringify(first_state,"",true,true).sha256_text())
		s.close_site_clearance();quit(1 if failures else 0);return
	# Previous executable fixture was actually created after the old paid
	# shell completed, with exact source gathering and no latrine benefits.
	var raw:=FileAccess.get_file_as_string("res://tests/fixtures/village_latrine_pre_activation.json")
	ck(raw.sha256_text()=="e5aa9daf48b4751c2753aeebdb1860ceeeacd75e61111fe717cf3f45342a4722","Pinned real prior paid latrine fixture")
	var historical:Dictionary=JSON.parse_string(raw)
	if not ck(not historical.is_empty() and historical.hygiene_care.schema==1 and historical.hygiene_care.history.is_empty(),"Prior paid site contains no retrospective services"):quit(1);return
	var loaded:=s.load_snapshot(historical)
	if not ck(not loaded.is_empty(),"Prior actual paid latrine snapshot restored"):quit(1);return
	var migrated:=checkpoint(w,s,loaded.ecology,camp)
	var actual_old:Dictionary=historical.construction.buildings.filter(func(r):return r.id==inst)[0]
	ck(migrated.hygiene_care==historical.hygiene_care and s.hygiene.latrine_view(inst,int(historical.construction.day)).used==0 and migrated.construction.buildings.filter(func(r):return r.id==inst)[0]==actual_old,"Old exact instance migrated unchanged, no invented historical fill")
	paid=s.construction.get_instance(inst)
	e=loaded.ecology;day=int(historical.construction.day)
	var before:int=s.production.available("rainwater");var seen_visits:=0;var first_visit:Dictionary={};var closure_day:=0
	for i in range(day+1,day+24):
		day=i
		var prior:Dictionary={}
		for citizen_id in s.survival.states:prior[citizen_id]=int(s.survival.states[citizen_id].sanitation_exposure)
		var prior_water:int=s.production.available("rainwater")
		if not ck(day_to(e,s,day),"Actual elapsed named visit day"):quit(1);return
		var view:Dictionary=s.hygiene.view();var count:=int(view.today.get("latrine",0))
		ck(count>=0 and count<=PIT_DAILY and prior_water-s.production.available("rainwater")==count,"Exact one owned raw-water unit per named visit; no other withdrawals")
		var actual:Array=view.visits.filter(func(v):return v.definition_id==LAT);var seen:Dictionary={}
		ck(actual.size()==count,"No fictitious visit count")
		for visit in actual:
			ck(visit.entity_id not in seen and visit.worker_id!=visit.entity_id and visit.station==inst and s.hygiene.washed_ids().has(visit.entity_id),"Actual distinct named resident and existing abstract handwashing")
			seen[visit.entity_id]=true
			var after:Dictionary=s.survival.states.get(visit.entity_id,{})
			ck(not after.is_empty() and int(after.sanitation_exposure)<=maxi(0,int(prior[visit.entity_id])-2),"Existing game wash exposure mitigation, no clinical claim")
		seen_visits+=count
		var pit:Dictionary=s.hygiene.latrine_view(inst,day)
		ck(pit.used==seen_visits and pit.remaining==PIT_CAP-seen_visits,"Exact receipt-derived cumulative pit fill")
		if count>0:
			ck(view.staff.size()==1 and view.staff[0].entity_id not in seen and s.hygiene.snapshot().schema==2,"Actual one willing named worker and typed history")
			var history:Dictionary=s.hygiene.snapshot().history[str(day)]
			var receipt_id:String=s.hygiene._receipt(day,history);var receipt:Dictionary=s.production.reservation(receipt_id)
			ck(receipt_id.contains(":latrine:") and receipt.status=="consumed" and receipt.requirements=={"rainwater":count},"Actual typed finite stock receipt")
			if first_visit.is_empty():first_visit=checkpoint(w,s,e,camp)
		if pit.closed:
			closure_day=day
			ck(pit.used==PIT_CAP and not pit.available and s.hygiene.report_since(day-1).any(func(event):return str(event.text).contains("1 pits newly full/closed")),"Full pit closes, reports true closure")
			break
	if not ck(closure_day>0 and seen_visits==PIT_CAP and before-s.production.available("rainwater")==PIT_CAP and s.production.audit().valid and s.production.available("potable_water")==0,"Finite actual closure, no water or waste grant"):quit(1);return
	var full:=checkpoint(w,s,e,camp)
	var forged:=full.duplicate(true);forged.hygiene_care.schema=1
	ck(s.load_snapshot(forged).is_empty(),"Cannot downcast actual typed latrine history")
	forged=full.duplicate(true);forged.erase("hygiene_care")
	ck(s.load_snapshot(forged).is_empty(),"Cannot discard fill history and reopen pit")
	forged=full.duplicate(true);forged.hygiene_care.history.erase(str(closure_day))
	ck(s.load_snapshot(forged).is_empty(),"Cannot delete typed receipt history")
	var again:=s.load_snapshot(full)
	if not ck(not again.is_empty() and checkpoint(w,s,again.ecology,camp)==full and s.hygiene.latrine_view(inst,day).closed,"Exact full-pit save restore, no reset"):quit(1);return
	e=again.ecology
	var overlay:=Planning.view(s,[paid.lat,paid.lon],"hygiene",day)
	var sites:Array=overlay.sites.filter(func(row):return row.id==inst)
	ck(overlay.ok and not sites.is_empty() and sites[0].latrine.closed and not sites[0].operational,"Planning layer identifies actually closed non-operational service")
	ck(not s.construction.demolition_quote(inst,s.current_techs()).ok,"No unimplemented waste removal through demolition")
	day+=1
	if not ck(day_to_budget(e,s,day,128) and s.hygiene.washed_ids().is_empty() and s.hygiene.latrine_view(inst,day).used==PIT_CAP,"Later day cannot reopen or serve full pit"):quit(1);return
	var target:=checkpoint(w,s,e,camp)
	var replay:=s.load_snapshot(full)
	if not ck(not replay.is_empty() and day_to_budget(replay.ecology,s,day,1) and checkpoint(w,s,replay.ecology,camp)==target,"Deterministic full-pit continuation across work budgets 128 and 1"):quit(1);return
	# Actual site proximity check with a regular permitted water facility.
	# It changes no waste and cannot make the retired pit operational.
	var water_site:Array=w.geodesic(paid.lat,paid.lon,20,0)
	var basin:Dictionary=s.construction.place("BLD-000032",water_site[0],water_site[1],day,s.current_techs(),true,s.current_era())
	if not basin.ok:
		for direction in 16:
			var angle:=TAU*float(direction)/16.0;water_site=w.geodesic(paid.lat,paid.lon,30*cos(angle),30*sin(angle))
			basin=s.construction.place("BLD-000032",water_site[0],water_site[1],day,s.current_techs(),true,s.current_era())
			if basin.ok:break
	ck(basin.ok and not s.construction.building_view_nearest(paid.lat,paid.lon,64,1,["BLD-000032"]).is_empty(),"Actual nearby water facility is detected by local index")
	var near:Dictionary=s.construction.assess(LAT,paid.lat,paid.lon,day,s.current_techs(),s.current_era())
	ck(not near.ok and near.blockers.has("Latrine must be separated from nearby water facilities"),"Actual neighboring water facility blocks latrine use/placement")
	var bank:Array=Loose.source_point(w,43808683,87559669)
	var wet:Dictionary=s.construction.assess(LAT,bank[0],bank[1],day,s.current_techs(),s.current_era())
	ck(not wet.ok and (wet.blockers.has("Latrine must be separated from surface freshwater") or wet.blockers.has("Latrine service requires dry non-flooded ground without a storm")),"Actual freshwater terrain refuses latrine service")
	# Read-only operation screen on a real current terrain coordinate.
	ck(s.hygiene.latrine_view(inst,day).closed,"Building water facility cannot magically empty pit")
	var final_hash:=JSON.stringify(target,"",true,true).sha256_text()
	print("VILLAGE_LATRINE_QA checks=",checks," failures=",failures," visits=",seen_visits," closed_day=",closure_day," state_sha256=",final_hash)
	s.close_site_clearance();quit(1 if failures else 0)
