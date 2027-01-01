extends "res://game/tests/verify_city_communal_leisure_session.gd"
## One original paid building. No appended visual/definition or free service.
const MeetingID:="BLD-000037"
const Gate:="family_1_civic"
const Playability=preload("res://game/scripts/city_playability.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const LEISURE_MARKER:="VILLAGE_MEETING_QA"

func _site_for(w,s,id:String,camp:Array,day:int)->Dictionary:
	for distance in [25,40,55,70,95,115]:
		for i in 16:
			var angle:=i*TAU/16.0
			var p:Array=w.geodesic(camp[0],camp[1],distance*cos(angle),distance*sin(angle))
			var q:Dictionary=s.construction.assess(id,p[0],p[1],day,s.current_techs(),s.current_era())
			if q.get("ok",false):return {"lat":p[0],"lon":p[1]}
	return {}

func _water(s)->int:
	var units:=0
	for id in s.survival._water_ids:units+=s.production.available(id)
	return units

func _stock_ready(s)->bool:
	return s.production.available("alluvial_clay")>=3 and s.production.available("river_gravel")>=8 and s.production.available("oak_log")>=25 and s.production.available("common_reed_culm")>=30 and s.production.available("common_reed_fiber")>=6 and s.survival.ration_food_available()>=450 and _water(s)>=450

func _gather_actual_stock(w,s,e)->bool:
	# Bounded deterministic river-bank and plant-source probes, adapted
	# from the normal regional freight QA. Every credit goes through the
	# same ordinary gathering APIs that validate source identities.
	var phase:=float(posmod(w.world_seed,1000003))*TAU/1000003.0
	var vw=w.render_snapshot();var seen:Dictionary={}
	var receipts:=0
	for z in range(800000,1400000,5000):
		for i in range(5):
			var bank:float=(i+.5)*float(w.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			for dx in range(-128,129,16):
				var p:Array=w.from_global_meters(bank+dx,z);var ij:=Loose.source_indices(w,p[0],p[1]);var d:=Loose.geographic_source(w,ij[0],ij[1])
				if d.is_empty() or seen.has(d.id):continue
				seen[d.id]=true
				if (d.resource_id=="river_gravel" and s.production.available("river_gravel")<8) or (d.resource_id=="alluvial_clay" and s.production.available("alluvial_clay")<3) or (d.resource_id in ["river_freshwater","lake_freshwater"] and _water(s)<450):
					for j in ceili(float(d.capacity)/10.0):
						var r:Dictionary=s.gather_loose(d.id,d.lat,d.lon,0)
						if not r.ok:break
						receipts+=1
			var dry:Array=w.from_global_meters(bank+100,z);vw.set_anchor(dry[0],dry[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in vw.natural_instances(Vector2i(x,zz),180):
						if seen.has(item.id):continue
						var res:=""
						if item.asset=="PLT-000171" and s.production.available("common_reed_fiber")<6:res="common_reed_fiber"
						elif item.asset=="PLT-000171" and s.production.available("common_reed_culm")<30:res="common_reed_culm"
						if not res.is_empty():
							var r:Dictionary=s.gather_selected_loose(e,item,res,item.lat,item.lon)
							if r.ok:receipts+=1;seen[item.id]=true
						elif s.gathering.bindings.has(item.asset):
							var mapping:Dictionary=s.gathering.bindings[item.asset].lanes
							var kind:=""
							if mapping.get("wood")=="oak_log" and s.production.available("oak_log")<25:kind="wood"
							elif mapping.get("edible","") in s.survival._food_ids and s.survival.ration_food_available()<450:kind="edible"
							if not kind.is_empty():
								var r:Dictionary=s.gather_plant(e,item,kind,item.lat,item.lon)
								if r.ok:receipts+=1;seen[item.id]=true
			if _stock_ready(s):
				print("MEETING_ACTUAL_INPUTS receipts=",receipts," food=",s.survival.ration_food_available()," water=",_water(s)," logs=",s.production.available("oak_log")," reed_culm=",s.production.available("common_reed_culm"))
				for id in s.production.snapshot().external:ck(str(id).begins_with("camp:") or str(id).begins_with("loose:") or str(id).begins_with("gather:"),"Proven actual initial or gathered source")
				return true
	print("MEETING_STOCK_SHORT ",s.production.inventory_snapshot())
	return _stock_ready(s)

func _place_paid(w,s,id:String,camp:Array,day:int)->String:
	var site:=_site_for(w,s,id,camp,day)
	if site.is_empty():return ""
	var r:Dictionary=s.command({"api":1,"action":"place","definition_id":id,"lat":site.lat,"lon":site.lon,"accept_conditional":true},day)
	if not r.ok:return ""
	var inst:String=r.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":8},day).ok,"Ordinary requested construction crew")
	return inst

func _assert_visits(s,inst:String,day:int)->void:
	var rows:Array=s.leisure.view().visits_today
	ck(not rows.is_empty() and rows.size()<=20,"Actual named paid meeting shelter visits within exact authored capacity")
	var seen:Dictionary={}
	var occupied:Array=s.careers.occupied_work_ids(day)
	for duty in s.safety.staff_assignments():occupied.append(duty.entity_id)
	for teacher in s.education.teacher_assignments():occupied.append(teacher.entity_id)
	for pupil in s.education.view().attendance:occupied.append(pupil.entity_id)
	for work in s.civic.staff_assignments():occupied.append(work.entity_id)
	occupied.append_array(s.civic.benefits().keys())
	for r in rows:
		ck(r.station==inst and r.definition_id==MeetingID and r.entity_id not in seen and r.entity_id not in occupied and s.leisure.benefits().get(r.entity_id)==1,"One modest named visit; no competing work or care")
		seen[r.entity_id]=true
	ck(s.leisure.report_since(day-1).size()==1 and s.leisure.report_since(day-1)[0].text.length()<=240,"Bounded named citizen journal")

func run()->void:
	var args:=OS.get_cmdline_user_args();var emit:=args.find("--emit-historical")
	var w:=Virtual.new();ck(w.configure_virtual(20261230,1500000,0,9),"Actual V2 seeded geography")
	var e:=Ecology.new();var s:=Session.new()
	ck(e.initialize(w,Plants.new(w.world_seed)) and s.configure(w) and s.ensure_gathering(e),"Normal independent session")
	s.set_site_async_generation(false)
	var camp:=_safe_camp(w)
	if camp.is_empty() or not s.found_camp(camp[0],camp[1]):ck(false,"Actual starting camp");quit(1);return
	var d:Dictionary=s.construction.definition(MeetingID)
	var original:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var row:Dictionary=original.records.filter(func(r):return r.id==MeetingID)[0]
	ck(d==row and d.capacity==20 and d.role=="civic" and d.pack_file=="Settlement_Infrastructure_004.glb" and s.definitions.records.size()==(2364+2+int(preload("res://game/scripts/city_census_office.gd").enabled())+int(preload("res://game/scripts/city_grain_elevator.gd").enabled())+int(preload("res://game/scripts/city_manual_reserve_depot.gd").enabled())+int(preload("res://game/scripts/city_glass_workshop.gd").enabled())+int(preload("res://game/scripts/city_segmented_raw_tank.gd").enabled())+int(preload("res://game/scripts/city_seed_bank.gd").enabled())+int(preload("res://game/scripts/city_wood_tool_workshop.gd").enabled())+int(preload("res://game/scripts/city_wood_tub_workshop.gd").enabled())+int(preload("res://game/scripts/city_cobbler_workshop.gd").enabled())) and 2362 in s.definitions.compatible_prefix_counts and 2360 in s.definitions.compatible_prefix_counts,"Exact original authored definition, real visual, capacity and all 2360 plan IDs unchanged")
	var gate:String=s.research.gates.get(MeetingID,"")
	ck(gate==Gate and int(s.research.nodes[gate].rank)==1 and not s.research.locked_building(MeetingID).is_empty(),"Original Neolithic research gate")
	if emit<0:
		ck(Playability.building(d,s.catalog,s.construction).effects==["communal_leisure"] and not s.research.nodes[gate].buildings.filter(func(r):return r.id==MeetingID and r.playability=="playable").is_empty(),"Normal catalog and research advertise only verified leisure")
		var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction
		var profile:=profiles.definition(MeetingID)
		ck(profile.use.contains("20 voluntary") and profile.use.contains("No governance"),"Exact actual profile, no unsupported benefits")
	if not _gather_actual_stock(w,s,e):ck(false,"Actual finite material, food and water sources");quit(1);return
	var hearth:=_place_paid(w,s,"BLD-000031",camp,0)
	if hearth.is_empty():ck(false,"Actual paid hearth");quit(1);return
	day_to(e,s,3)
	if s.current_era()!="Neolithic" or not s.construction.is_operational(hearth):ck(false,"Actual era milestone after completed hearth");quit(1);return
	ck(not s.command({"api":1,"action":"research_unlock","research_id":gate},3).ok,"No free research")
	var qa_points:int=int(s.research.nodes[gate].cost)
	# Explicit old-schema QA point allocation, validated by the existing
	# migration reader so the later full save is itself fully valid.
	ck(s.research.restore({"schema":1,"earned":qa_points,"spent":0,"last_day":3,"purchased":{},"legacy":[]},3,s.camp.rank,s.research.starter),"Finite accelerated historical QA research entitlement")
	ck(s.command({"api":1,"action":"research_unlock","research_id":gate},3).ok and s.research.points()==0 and s.research.locked_building(MeetingID).is_empty(),"Actual purchased civic entitlement")
	# Real manual thatch work at the completed hearth. All 30 roof
	# units are produced from already-owned reed culms and fibre.
	for day in range(3,6):
		var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"reed_thatch_handbundle","workers":2},day)
		if not job.ok:ck(false,"Real thatch production "+str(job));quit(1);return
		day_to(e,s,day+1)
	ck(s.production.available("common_reed_thatch")==30,"Actual elapsed work produces 30 roof units")
	var inst:=_place_paid(w,s,MeetingID,camp,6)
	if inst.is_empty():ck(false,"Normal paid meeting construction");quit(1);return
	ck(not s.construction.is_operational(inst),"No service from unpaid or unfinished plan")
	var built_day:=0
	for day in range(7,24):
		day_to(e,s,day)
		if not s.synchronized(day):break
		if s.construction.is_operational(inst):built_day=day;break
		ck(s.leisure.benefits().is_empty(),"No attendance before construction completion")
	if built_day==0:ck(false,"Complete paid meeting shelter");quit(1);return
	var paid:Dictionary=s.construction.get_instance(inst)
	ck(paid.stage_index==d.stages.size() and s.production.audit().valid,"All paid construction stages committed; conserved stock")
	for i in d.stages.size():
		var receipt:Dictionary=s.production.reservation("build:"+inst+":stage:"+str(i))
		ck(receipt.status=="consumed" and receipt.requirements.size()==d.stages[i].materials.size() and d.stages[i].materials.keys().all(func(k):return int(receipt.requirements.get(k,0))==int(d.stages[i].materials[k])),"Original exact consumed stage "+str(i))
	var saved:Dictionary=_checkpoint(w,s,e)
	if emit>=0:
		ck(s.leisure.benefits().is_empty(),"Previous executable has no activated meeting service")
		var f:=FileAccess.open(args[emit+1],FileAccess.WRITE)
		ck(f!=null,"Writable actual prior fixture")
		if f!=null:f.store_string(JSON.stringify(saved,"",true,true));f.close()
		print("MEETING_PRIOR_QA checks=",checks," failures=",failures," day=",built_day," construction_fingerprint=",saved.construction.catalog_fingerprint)
		s.close_site_clearance();quit(1 if failures else 0);return
	# This pinned fixture was executed on pre-activation source
	# b84fe4aaad066ae47cfb03f6ff3c7b3ff3a40f33 using the same ordinary
	# source gathers + construction, and has no historical meeting visits.
	var raw:=FileAccess.get_file_as_string("res://tests/fixtures/village_meeting_pre_activation.json")
	ck(raw.sha256_text()=="3e75f9a23ee0df2b3fae2e7d37980ce39f4ef74867c81ccd7132ce702964f333","Pinned actual previous executable fixture")
	var historical:Dictionary=JSON.parse_string(raw)
	ck(historical.communal_leisure.totals.is_empty() and historical.communal_leisure.visits.is_empty() and int(historical.construction.day)==built_day,"Historical meeting shell has no invented visits")
	var old_loaded:Dictionary=s.load_snapshot(historical)
	ck(not old_loaded.is_empty() and s.leisure.benefits().is_empty() and JSON.stringify(s.construction.get_instance(inst),"",true,true)==JSON.stringify(paid,"",true,true),"Actual prior executable checkpoint restores unchanged paid identity, no retroactive visits")
	if old_loaded.is_empty():quit(1);return
	# Exact 649-definition historical prefix also predates creation of
	# the communal-leisure owner. Adapt only the known compatible catalog
	# metadata and remove that nonexistent old owner for migration QA.
	var prior:=s.definitions.duplicate(true);prior.records.resize(649);prior.compatible_prefix_counts=prior.compatible_prefix_counts.filter(func(count):return count<649)
	var prior_stock:=Stock.new(s.catalog);var prior_owner:=Construction.new()
	ck(prior_stock.restore(historical.production) and prior_owner.configure(w,prior_stock,prior,0,2),"Exact old prefix stock/definition authority")
	prior_owner.assign_camp(camp)
	var before_owner:=historical.duplicate(true);before_owner.construction.catalog_fingerprint=prior_owner.catalog_fingerprint()
	ck(prior_owner.restore(before_owner.construction),"Actual historical paid construction record validates unchanged under exact prefix")
	before_owner.construction=prior_owner.snapshot();before_owner.erase("communal_leisure")
	var migrated:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(before_owner,"",true,true)))
	ck(not migrated.is_empty(),"Exact pre-leisure prefix loads")
	if not migrated.is_empty():
		ck(s.leisure.benefits().is_empty() and s.leisure.start_day==built_day,"Pre-leisure no retroactive benefits")
		ck(JSON.stringify(s.construction.get_instance(inst),"",true,true)==JSON.stringify(paid,"",true,true),"Exact paid shell survives migration")
		ck(s.production.snapshot()==prior_stock.snapshot(),"Exact stock survives migration")
	if migrated.is_empty():quit(1);return
	e=migrated.ecology;s.set_site_async_generation(false)
	var live_day:=0
	for day in range(built_day+1,built_day+8):
		day_to(e,s,day)
		if not s.synchronized(day):break
		if not s.leisure.benefits().is_empty():live_day=day;break
	if live_day==0:ck(false,"Actual activated paid shelter attracts visitors");quit(1);return
	_assert_visits(s,inst,live_day)
	saved=_checkpoint(w,s,e)
	var bad:=saved.duplicate(true);bad.erase("communal_leisure")
	ck(s.load_snapshot(bad).is_empty(),"Current paid activated shelter cannot lose service owner")
	bad=saved.duplicate(true);bad.communal_leisure={}
	ck(s.load_snapshot(bad).is_empty(),"Reject empty current service owner")
	bad=saved.duplicate(true);bad.communal_leisure.visits.append(bad.communal_leisure.visits[0])
	ck(s.load_snapshot(bad).is_empty(),"No duplicate attendance in save")
	var loaded:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not loaded.is_empty() and s.leisure.snapshot()==saved.communal_leisure,"Exact actual live visit restoration")
	if loaded.is_empty():quit(1);return
	e=loaded.ecology;day_to(e,s,live_day+1)
	var continued:=JSON.stringify(_checkpoint(w,s,e),"",true,true).sha256_text()
	loaded=s.load_snapshot(saved)
	if loaded.is_empty():ck(false,"Replay start");quit(1);return
	e=loaded.ecology;day_to(e,s,live_day+1)
	ck(JSON.stringify(_checkpoint(w,s,e),"",true,true).sha256_text()==continued,"Deterministic actual paid service continuation")
	print(LEISURE_MARKER," checks=",checks," failures=",failures," built_day=",built_day," first_visit_day=",live_day," visits=",saved.communal_leisure.visits.size()," state_sha256=",continued," original_catalog=",saved.construction.catalog_fingerprint)
	s.close_site_clearance();quit(1 if failures else 0)
