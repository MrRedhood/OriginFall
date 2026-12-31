extends "res://game/tests/verify_city_regional_session.gd"
const Thermal=preload("res://game/scripts/city_thermal_service.gd")
const Trade=preload("res://game/scripts/city_player_material_trade.gd")
const HeatDesk=preload("res://game/ui/material_trade_panel.gd")
const THERMAL_SAVE="user://qa_thermal_real_session.json"
## Ordinary historical Session, genuine gathered resources and crafted fuel.
## A date-indexed controlled cold front is the only environmental test input.
class ComfortWorld extends V:
	var cold_day:=40000000
	func sample(lat:float,lon:float,day:int=180)->Dictionary:
		var out:Dictionary=super.sample(lat,lon,day)
		out["temp"]=10.0 if day>=180+cold_day else 20.0
		return out

func _near_site(id:String,distances:Array,max_range:float)->Dictionary:
	var p:Array=session.camp.point
	for distance in distances:
		for angle_index in 24:
			var angle:float=angle_index*TAU/24.0
			var loc:Array=world.geodesic(p[0],p[1],float(distance)*cos(angle),float(distance)*sin(angle))
			var q:Dictionary=session.construction.assess(id,loc[0],loc[1],_day(),session.current_techs(),session.current_era())
			if q.ok and world.distance_m(p[0],p[1],q.lat,q.lon)<=max_range:return {"lat":q.lat,"lon":q.lon}
	return {}

func _logs()->bool:
	var phase:=float(posmod(world.world_seed,1000003))*TAU/1000003.0
	var vw=world.render_snapshot();var visited:Dictionary={}
	for z in range(800000,1400000,5000):
		for i in 5:
			var bank:float=(i+.5)*float(world.side_length_m)/5.0+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			var point:Array=world.from_global_meters(bank+100,z)
			vw.set_anchor(point[0],point[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in vw.natural_instances(Vector2i(x,zz),180):
						if visited.has(item.id) or not session.gathering.bindings.has(item.asset):continue
						visited[item.id]=true
						var lanes:Dictionary=session.gathering.bindings[item.asset].lanes
						if lanes.get("wood")!="oak_log":continue
						var r:Dictionary=session.gather_plant(ecology,item,"wood",item.lat,item.lon)
						if r.ok:gather_checks+=1
						if session.production.available("oak_log")>=10:return true
	return false

func _run_job(site:String,recipe:String,workers:int)->bool:
	var run:Dictionary=session.command({"api":1,"action":"start_recipe","instance_id":site,"recipe_id":recipe,"workers":workers},_day())
	if not _require(run.ok,"Actual paid "+recipe+" command "+str(run.get("reason",""))):return false
	for i in range(5):
		if session.production.job(run.job_id).status=="completed":return true
		if not _next():return false
	return _require(session.production.job(run.job_id).status=="completed","Actual named recipe finished "+recipe)

func run()->void:
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(THERMAL_SAVE+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(THERMAL_SAVE+ext))
	var source:=FIXTURES+"schema1_research.json";var read:=Session._read_verified_payload(source)
	if not _require(read.code=="payload" and FileAccess.get_sha256(source)==HASHES.schema1_research,"Exact genuine historical ordinary save"):quit(1);return
	var d:Dictionary=read.data;var seed:=int(str(d.world_seed))
	var fauna:int=Roster.revision_for_saved_digest(d.ecology.get("v1_fauna_roster_sha256"));var flora:int=World.saved_flora_revision(d,seed)
	world=ComfortWorld.new()
	if not _require(world.configure_virtual(seed,C.SIDE_M,fauna,flora),"Actual original seeded V2 terrain; controlled date-based test temperature"):quit(1);return
	session=Session.new();session.configure(world)
	var loaded:Dictionary=session.restore_file(source)
	if not _require(not loaded.is_empty(),"Actual ordinary Session restore, no fixture credits"):quit(1);return
	ecology=loaded.ecology;view=loaded.view;session.set_site_async_generation(false)
	if not _require(_materials() and _logs(),"Actual finite natural resources, logs, food and water"):quit(1);return
	var heat_site:=_near_site(Thermal.HEAT_ID,[7,8,9,10,11],12.0)
	var split_site:=_near_site("BLD-000133",[30,36,42,50],60.0)
	if not _require(not heat_site.is_empty() and not split_site.is_empty(),"Valid near camp heat site and separate farther actual yard"):quit(1);return
	var heater:=_build(Thermal.HEAT_ID,heat_site);var yard:=_build("BLD-000133",split_site)
	if heater.is_empty() or yard.is_empty():quit(1);return
	for i in range(10):
		if session.construction.is_operational(heater) and session.construction.is_operational(yard):break
		if not _next():quit(1);return
	if not _require(session.construction.is_operational(heater) and session.construction.is_operational(yard),"Actual paid authored sites now complete"):quit(1);return
	check(session.production.available(Thermal.FUEL)==0,"No magic heating fuel from built hearth")
	for i in 2:
		if not _run_job(yard,"split_oak_branch",2):quit(1);return
	if not _run_job(heater,"dry_firewood_hearth_small",1):quit(1);return
	var available:int=session.production.available(Thermal.FUEL)
	if not _require(available==5,"Five actual paid produced dry-firewood units before cold front"):quit(1);return
	check(session.production.snapshot().external.values().all(func(row):return row.resource not in ["green_firewood","dry_firewood"]),"No external fixture fuel stock")
	var warm:Dictionary=session.survival.winter_reserve_view(_day())
	check(warm.cold_days==0 and warm.required==0 and warm.available==5 and warm.deficit==0,"Mild seven-day forecast protects no additional fuel")
	world.cold_day=_day()+1
	var before_watch:Dictionary=session.snapshot(ecology)
	var watch:Dictionary=session.survival.winter_reserve_view(_day())
	print("CITY_COLD_READINESS_OUTLOOK ",JSON.stringify(watch))
	check(watch.horizon==7 and watch.cold_days==7 and watch.low==10.0 and watch.hearths>0 and watch.required==7*watch.hearths and watch.available==5 and watch.deficit==watch.required-5 and watch.uncovered>=0 and watch.population==30,"Real occupied-home/camp forecast identifies finite seven-day heat fuel shortage before cold front")
	check(session.survival.winter_reserve_view(_day())==watch and equal_value(session.snapshot(ecology),before_watch),"Repeated readiness projection creates no units, receipts, or assignments")
	check(session.survival.winter_reserve_view(_day()+1).is_empty(),"Future-day forecast requests without a completed city boundary rejected")
	check(session.player_trade._winter_reserve(_day())==watch,"Actual session trade owner bound to current survival outlook")
	var desk:=HeatDesk.new();root.add_child(desk)
	var sent:Array=[]
	# Widget-only transport seam: genuine session outlook and owned stock;
	# the ordinary trade owner regression separately validates atomic keep
	# enforcement. Never claim this fixture makes a merchant transaction.
	var offer:Dictionary={"id":Thermal.FUEL,"name":"Dry firewood","owned":watch.available,"merchant":0,"winter_reserve":watch}
	desk.configure(func(_id):return {"ok":true,"day":watch.day,"serial":1,"player_balance":0,"merchant_balance":12,"rows":[offer]},func(id,kind,resource,units):return {"ok":true,"day":watch.day,"serial":1,"instance_id":id,"kind":kind,"resource":resource,"units":units,"amount":3*units,"unit_price":3},func(raw):sent.append(raw))
	desk.refresh("fixture:market")
	check(desk._winter_floor.visible and desk._winter_floor.custom_minimum_size.y>=48 and desk._history.text.contains("7-day camp forecast") and desk._keep.value==0,"Actual mobile desk offers optional forecast floor without silently changing default")
	desk._winter_floor.pressed.emit();desk.quote_button.pressed.emit()
	check(desk._keep.value==watch.required and desk.confirm_button.disabled and sent.is_empty(),"Explicit floor refuses even a one-unit sale that breaches heat readiness")
	desk._keep.value=3;desk.quote_button.pressed.emit();desk.confirm_button.pressed.emit()
	check(sent.size()==1 and sent[0].keep==3 and sent[0].resource==Thermal.FUEL,"User-adjusted floor is dispatched through existing authoritative trade contract")
	desk.free()
	if not _next():quit(1);return
	var day:=_day();var cover:Dictionary=session.survival.thermal.coverage_site(heater,day)
	if not _require(cover.active and cover.funded and int(cover.served)>0 and int(cover.served)<=15,"Real funded hearth reaches actual residents on cold day"):quit(1);return
	var proof:Dictionary=session.production.reservation("survival:%s:%d"%[str(seed),day])
	var spent:=int(proof.requirements.get(Thermal.FUEL,0))
	check(spent>0 and session.production.available(Thermal.FUEL)==available-spent and proof.status=="consumed","Daily heating is exact normal paid survival receipt, no separate fuel grant")
	var comfortable:=0;var chilly:=0
	for p in session.survival.living_residents():
		var st:Dictionary=session.survival.thermal_status(p.entity_id)
		if st.feels=="comfortable":comfortable+=1
		elif st.feels=="cold":chilly+=1
	check(comfortable>0 and chilly>0 and session.survival.living_count()==30,"Actual mixed measured resident comfort, no instant city-wide heating")
	var prior:Dictionary=session.snapshot(ecology)
	if not _require(session.save(ecology,THERMAL_SAVE,view),"Real checksummed ordinary save with actual paid heat"):quit(1);return
	var peer=Session.new();peer.configure(world);var restored:Dictionary=peer.restore_file(THERMAL_SAVE)
	if not _require(not restored.is_empty(),"Ordinary save reader validates paid heat, actual evidence and stock"):quit(1);return
	check(equal_value(prior,peer.snapshot(restored.ecology)),"Exact actual paid thermal state across real save/resume")
	check(session.survival.winter_reserve_view(day)==peer.survival.winter_reserve_view(day) and int(peer.survival.winter_reserve_view(day).available)==available-spent,"Readiness and updated genuine fuel shortage reconstruct after exact session restore")
	if not _next() or not advance(peer,restored.ecology,_day(),1):quit(1);return
	var own:Dictionary=session.snapshot(ecology)
	check(equal_value(own,peer.snapshot(restored.ecology)),"Actual paid thermal next-day deterministic state budgets128/1")
	check(session.production.audit().valid and session.survival.living_count()==30,"Actual resource conservation and all residents alive")
	print("CITY_THERMAL_SESSION_EVIDENCE ",JSON.stringify({"day":day,"funded":spent,"served":cover.served,"comfortable":comfortable,"cold":chilly,"gathers":gather_checks,"state_sha":JSON.stringify(own.citizen_survival.thermal,"",true,true).sha256_text()}))
	print("CITY_THERMAL_SESSION_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
