extends "res://game/tests/verify_city_regional_session.gd"
const MATERIAL_PRIORITY_SAVE="user://qa_material_priority_city.json"

func _pebbles_for_priority()->bool:
	# Exact bounded deterministic real source search. Test begins with an
	# actual old city and gathers only enough stock to fund one or two stages.
	var phase:=float(posmod(world.world_seed,1000003))*TAU/1000003.0
	for z in range(800000,1400000,5000):
		for i in 5:
			var bank:float=(i+.5)*float(world.side_length_m)/5.0+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			for dx in range(-128,129,16):
				var p:Array=world.from_global_meters(bank+dx,z);var ix:=Loose.source_indices(world,p[0],p[1]);var d:=Loose.geographic_source(world,ix[0],ix[1])
				if d.get("resource_id")!="river_pebble" or seen.has(d.id):continue
				seen[d.id]=true
				var r:Dictionary=session.gather_loose(d.id,d.lat,d.lon,_day())
				if r.ok:gather_checks+=1
				if session.production.available("river_pebble")>=6:return true
	return false

func _priority_site()->Dictionary:
	var camp:Array=session.camp.point
	for radius in [10,14,18,25,35,45,60,80,100]:
		for i in 24:
			var angle:=i*TAU/24.0
			var p:Array=world.geodesic(camp[0],camp[1],float(radius)*cos(angle),float(radius)*sin(angle))
			var q:Dictionary=session.construction.assess("BLD-000001",p[0],p[1],_day(),session.current_techs(),session.current_era())
			if q.ok:return {"lat":q.lat,"lon":q.lon}
	return {}

func run()->void:
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(MATERIAL_PRIORITY_SAVE+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(MATERIAL_PRIORITY_SAVE+ext))
	var source:=FIXTURES+"schema1_research.json";var read:=Session._read_verified_payload(source)
	if not _require(read.code=="payload" and FileAccess.get_sha256(source)==HASHES.schema1_research,"Authentic older city fixture"):quit(1);return
	world=create_world(read.data);session=Session.new();session.configure(world)
	var loaded:Dictionary=session.restore_file(source)
	if not _require(not loaded.is_empty(),"Ordinary historical city restore"):quit(1);return
	ecology=loaded.ecology;view=loaded.view;session.set_site_async_generation(false)
	if not _require(_pebbles_for_priority(),"Real bounded gathered stone material"):quit(1);return
	var supplied:int=session.production.available("river_pebble")
	var funded:int=supplied/6;var count:int=funded+1
	if not _require(funded>=1 and count<=5,"Real finite stock permits fewer stages than planned projects: "+str(supplied)):quit(1);return
	if not _require(session.command({"api":1,"action":"research_unlock","research_id":"currency_cloth"},_day()).ok and session.money.active() and session.money.public_balance==0,"Spend actual saved research point; no public money from activation"):quit(1);return
	var initial_coins:Dictionary=session.money.audit()
	var ids:Array=[]
	for i in count:
		var loc:=_priority_site()
		if not _require(not loc.is_empty(),"Actual surveyed build footprint"):quit(1);return
		var q:Dictionary=session.command({"api":1,"action":"place","definition_id":"BLD-000001","lat":loc.lat,"lon":loc.lon,"accept_conditional":true},_day())
		if not _require(q.ok,"Free-to-plan actual material-built shelter"):quit(1);return
		var id:String=q.instance.id;ids.append(id)
		check(session.command({"api":1,"action":"set_crew","instance_id":id,"workers":1},_day()).ok,"Actual requested single crew")
		var rank:int=0 if i==0 else 2
		check(session.command({"api":1,"action":"set_work_priority","work_id":id,"priority":rank,"day":_day(),"expected_priority":1},_day()).ok,"Actual explicit project queue selection")
	check(session.money.audit()==initial_coins and session.production.available("river_pebble")==supplied,"Blueprints and priorities create no charges or early material debit")
	var before_forecast:Dictionary=session.snapshot(ecology)
	var low:Dictionary=session.construction.material_queue_forecast(ids[0],_day())
	check(low.ok and int(low.earlier_affordable)==funded and low.available_now=={"river_pebble":supplied} and low.available_after_earlier=={"river_pebble":supplied-funded*6} and low.missing_after_earlier=={"river_pebble":6-(supplied-funded*6)},"Real older city's conditional forecast exposes actual material competition")
	for id in ids.slice(1):
		var high:Dictionary=session.construction.material_queue_forecast(id,_day())
		check(high.ok and high.missing_after_earlier.is_empty(),"Every genuinely affordable higher request has sufficient conditional stock")
	check(equal_value(session.snapshot(ecology),before_forecast),"Actual ordinary city forecast mutates neither materials, workers nor coins")
	check(session.save(ecology,MATERIAL_PRIORITY_SAVE,view),"Actual checksummed save before prioritized workday")
	var peer:=Session.new();peer.configure(world);var re:Dictionary=peer.restore_file(MATERIAL_PRIORITY_SAVE)
	if not _require(not re.is_empty(),"Ordinary reader restored actual preferences"):quit(1);return
	var current_day:=_day()
	if not _next() or not advance(peer,re.ecology,current_day+1,1):quit(1);return
	var own:Dictionary=session.snapshot(ecology);var other:Dictionary=peer.snapshot(re.ecology)
	check(equal_value(own,other),"Exact real city priority replay budgets128/1")
	var work:Dictionary=session.careers.view().actual_shifts
	for id in ids.slice(1):
		var receipt:Dictionary=session.production.reservation("build:"+str(id)+":stage:0")
		check(receipt.status=="consumed" and receipt.requirements=={"river_pebble":6} and work.values().any(func(row):return row.station==id and row.role=="builder"),"Actual higher-priority site funded with exact named shift and material receipt")
	check(session.production.reservation("build:"+str(ids[0])+":stage:0").is_empty() and session.construction.get_instance(ids[0]).stage_index==0,"Older Low site waits for unavailable material")
	check(session.production.available("river_pebble")==supplied-funded*6 and session.production.audit().valid,"Conserved exact gathered stock and actual stage costs")
	check(session.money.audit()==initial_coins and session.survival.living_count()==30,"All residents survive; no blueprint fee, salary, tax or other unrelated coin flow")
	check(session.save(ecology,MATERIAL_PRIORITY_SAVE,view),"Actual completed prioritized workday save")
	var recovered:Dictionary=peer.restore_file(MATERIAL_PRIORITY_SAVE)
	check(not recovered.is_empty() and equal_value(peer.snapshot(recovered.ecology),own),"Actual prioritized workday exact checked file round trip")
	print("CONSTRUCTION_MATERIAL_PRIORITY_SESSION_EVIDENCE ",JSON.stringify({"gathers":gather_checks,"units_before":supplied,"funded":funded,"plans":count,"prioritized_ids":ids.slice(1),"waiting":ids[0],"state_sha256":JSON.stringify(own,"",true,true).sha256_text()}))
	print("CONSTRUCTION_MATERIAL_PRIORITY_SESSION_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
