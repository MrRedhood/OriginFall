extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const ConstructionUI=preload("res://game/scripts/construction_panel.gd")
const Water=preload("res://game/scripts/local_water_service.gd")
var checks:=0
var failures:=0
func ck(v:bool,m:String)->void:
	checks+=1
	if not v:failures+=1;push_error(m)
func _initialize()->void:call_deferred("run")
func credit_materials(s,definition_id:String,prefix:String)->void:
	var req:Dictionary={}
	for stage in s.construction.definition(definition_id).stages:
		for id in stage.materials:req[id]=int(req.get(id,0))+int(stage.materials[id])
	for id in req:ck(s.production.credit_external(id,req[id],"fixture:"+prefix+":"+id),"Finite construction stock "+id)
func advance(s,e,day:int,budget:int=48)->bool:
	var guard:=0
	while int(e.tick)/Ecology.DAY_TICKS<day:
		e.advance_days(day,64);guard+=1
		if guard>10000:return false
	guard=0
	while not s.synchronized(day):
		var r:Dictionary=s.advance(day,budget);guard+=1
		if not r.ok:print("ADVANCE_ERROR ",r);return false
		if guard>10000:return false
	return true
func find_sites(w,s)->Dictionary:
	# Real flat-ish drained/dry land, actual clear geometry, real seasonal
	# precipitation. No fixture world/weather overrides.
	var tries:=0
	for i in range(0,w.environment.provinces.size(),137):
		var p:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		if absf(p[0])>.5:continue
		var sample:Dictionary=w.sample(p[0],p[1],180)
		if sample.water!="none" or sample.get("soil_moisture",1.0)>.65:continue
		var rain:=0.0
		for d in range(5,70,4):
			var c:Dictionary=w.sample(p[0],p[1],180+d).climate
			if not c.freeze:rain+=float(c.precipitation_mm_day)
		if rain<25:continue
		tries+=1
		for x in [-70,0,70]:
			for z in [-70,0,70]:
				var basin:Array=w.geodesic(p[0],p[1],x,z)
				var a:Dictionary=s.construction.assess(Water.BASIN_TYPE,basin[0],basin[1],0,Session.TECHS,Session.ERA)
				if not a.ok or a.result=="prohibited":continue
				for delta in [Vector2(40,0),Vector2(-40,0),Vector2(0,40),Vector2(0,-40)]:
					var felt:Array=w.geodesic(basin[0],basin[1],delta.x,delta.y)
					var b:Dictionary=s.construction.assess(Water.FELT_TYPE,felt[0],felt[1],0,["stone_tools","fiber.felt"],"Bronze Age")
					if b.ok and b.result!="prohibited":
						print("WATER_QA site tries=",tries," predicted rainfall sample sum=",rain," basin=",basin," felt=",felt)
						return {"basin":basin,"felt":felt}
		if tries>=40:break
	return {}
# Exact blocked station/reason/recipe inventory, excluding only the local
# felt station that this raw-water service may actually commission.
func unrelated_blockers(s)->Dictionary:
	var rows:Dictionary={}
	for d in s.construction.definitions():
		if d.id==Water.FELT_TYPE or d.get("operation_blockers",[]).is_empty():continue
		var recipes:Array=[]
		for r in s.catalog.list_recipes("",d.id):recipes.append(r.id)
		recipes.sort()
		rows[d.id]={"reasons":d.operation_blockers.duplicate(true),"recipes":recipes}
	return rows

func run()->void:
	var w=World.new();print("WATER_QA actual reference atlas")
	if not w.load_atlas():quit(1);return
	var s=Session.new(true);ck(s.configure(w),"QA explicit fixture owner with actual spherical definitions")
	var initial_blockers:=unrelated_blockers(s)
	# Later paid V2 workshops do not automatically enable these recipes in
	# this actual legacy spherical context. Pin newly introduced recipe IDs,
	# not a stale global count from an older catalog release.
	ck(initial_blockers.get("BLD-000104",{}).get("recipes",[]).has("foodlane6_mature_cheese") and initial_blockers.get("BLD-000298",{}).get("recipes",[]).has("domestic_form_gypsum_wall_panel") and initial_blockers.get("BLD-000299",{}).get("recipes",[]).has("domestic_mix_graded_concrete") and initial_blockers.get("BLD-000299",{}).get("recipes",[]).has("domestic_mix_reclaimed_concrete"),"Actual unrelated legacy dairy and masonry recipes remain gated")
	var e=Ecology.new();e.initialize(w,Plants.new(w.world_seed),null,false)
	ck(s.ensure_gathering(e),"Real ecology/site/gathering owners")
	s.set_site_async_generation(false)
	ck(s.site_clearance.valid and "stone_tools" in Session.TECHS and Session.ERA=="Stone Age","Actual site adapter and preview-only basic manual entitlement")
	var sites:=find_sites(w,s)
	ck(not sites.is_empty(),"Actual suitable clear nearby basin and felt site")
	if sites.is_empty():quit(1);return
	var basin_pos:Array=sites.basin;var felt_pos:Array=sites.felt
	ck(not s.water_service.basin_quote("BUILD-00000001",basin_pos[0],basin_pos[1],0).ok,"No imaginary water before actual facility")
	var placement:Dictionary=s.command({"api":1,"action":"place","definition_id":Water.BASIN_TYPE,"lat":basin_pos[0],"lon":basin_pos[1],"accept_conditional":true},0)
	ck(placement.ok,"Actual public Stone Age catchment placement")
	if not placement.ok:print(placement);quit(1);return
	var basin:String=placement.instance.id
	# No material grants; planned site remains incomplete without inputs.
	ck(advance(s,e,1,8) and s.construction.get_instance(basin).status!="complete" and s.water_service.basins.is_empty(),"Material shortage cannot create completed water source")
	credit_materials(s,Water.BASIN_TYPE,"rain")
	# Public game command must retain its Stone Age entitlement; direct
	# Bronze-era construction is QA-only explicit fixture access.
	var denied:Dictionary=s.command({"api":1,"action":"place","definition_id":Water.FELT_TYPE,"lat":felt_pos[0],"lon":felt_pos[1],"accept_conditional":true,"era":"Bronze Age","techs":["stone_tools","fiber.felt"]},1)
	ck(not denied.ok,"Public preview cannot unlock Bronze felt by submitted fields")
	credit_materials(s,Water.FELT_TYPE,"felt")
	var felt_site:Dictionary=s.construction.assess(Water.FELT_TYPE,felt_pos[0],felt_pos[1],1,["stone_tools","fiber.felt"],"Bronze Age")
	ck(felt_site.ok and felt_site.result!="prohibited","Actual entitled Bronze fixture site still validated")
	var placed:Dictionary=s.construction.place(Water.FELT_TYPE,felt_pos[0],felt_pos[1],1,["stone_tools","fiber.felt"],true,"Bronze Age")
	ck(placed.ok,"Explicit entitled Bronze fixture construction")
	if not placed.ok:print(placed);quit(1);return
	var felt:String=placed.instance.id
	var day:=1;var commissioned:=-1;var rainfall_days:=0
	while day<120:
		day+=1
		var old_captured:int=s.water_service.basins.get(basin,{}).get("captured",0)
		ck(advance(s,e,day,12),"Synchronized actual daily construction/weather")
		if s.water_service.basins.has(basin):
			var row:Dictionary=s.water_service.basins[basin]
			if commissioned<0:
				commissioned=day
				ck(s.construction.get_instance(basin).status=="complete" and int(row.registered_day)==day and row.remaining==0 and row.captured==0,"Commission day no retrospective rain")
			if int(row.captured)>old_captured:
				var c:Dictionary=s.water_service._climate(basin,day)
				rainfall_days+=1
				ck(float(c.precipitation_mm_day)>0 and not c.freeze and int(row.captured)-old_captured<=Water.MAX_CATCH_PER_DAY,"Captured only actual finite nonfrozen precipitation")
			if s.construction.is_operational(felt) and row.remaining>=24:break
	ck(commissioned>1 and rainfall_days>0 and s.construction.is_operational(felt) and s.water_service.basins.get(basin,{}).get("remaining",0)>=24,"Actual finite weather stock and complete labor/material structures")
	if not s.water_service.basins.has(basin) or not s.construction.is_operational(felt):quit(1);return
	# A genuine old schema-3 snapshot with buildings but no utility field
	# must restore without retroactive water, preserving exact owner stocks.
	var old:Dictionary=s.snapshot(e);old.schema=Session.LEGACY_SCHEMA;old.erase("water_service")
	var old_peer=Session.new(true);old_peer.configure(w)
	var old_restore:Dictionary=old_peer.load_snapshot(old)
	ck(not old_restore.is_empty() and old_peer.water_service.basins[basin].remaining==0 and old_peer.water_service.basins[basin].registered_day==day,"Legacy existing basin commissions empty at migration")
	var before:int=s.water_service.basins[basin].remaining
	var far:Array=w.geodesic(basin_pos[0],basin_pos[1],500,0)
	ck(not s.command_local_water({"api":1,"action":"collect_rainwater","instance_id":basin,"lat":basin_pos[0],"lon":basin_pos[1],"units":999},far[0],far[1],day).ok and s.water_service.basins[basin].remaining==before,"Spoofed coordinates/units ignored; trusted remote denied")
	var context={"lat":far[0],"lon":far[1],"day":day,"techs":Session.TECHS,"era":Session.ERA}
	var panel=ConstructionUI.new();root.add_child(panel)
	ck(panel.bind(s.construction,s.production,func()->Dictionary:return context.duplicate(true),func(cmd:Dictionary)->Dictionary:return s.command_local_water(cmd,float(context.lat),float(context.lon),int(context.day))),"Actual construction panel with trusted utility dispatcher")
	ck(panel.select_building_instance(basin) and panel._collect_water.visible and panel._collect_water.disabled,"Actual completed basin selected; far collect button disabled")
	context.lat=basin_pos[0];context.lon=basin_pos[1];panel.refresh()
	ck(panel._water_label.visible and panel._water_label.text.contains("not potable") and panel._water_label.text.contains(str(before)+" / 64") and not panel._collect_water.disabled,"Actual nearby finite stock/available amount shown")
	panel._collect_water.pressed.emit()
	var collected_units:int=mini(Water.MAX_TRANSFER,before)
	ck(panel.shown_state().ok and panel.shown_state().message.contains("not potable") and s.production.available("rainwater")==collected_units and s.production.available("potable_water")==0 and s.water_service.basins[basin].remaining==before-collected_units,"Actual UI click finite raw debit/credit only")
	panel.queue_free();await process_frame
	var repeated:Dictionary=s.water_service.collect(basin,collected_units,basin_pos[0],basin_pos[1],day,1)
	ck(repeated.ok and repeated.replayed and s.production.available("rainwater")==collected_units,"Collection retry does not duplicate")
	ck(not s.water_service.collect(basin,collected_units-1,basin_pos[0],basin_pos[1],day,1).ok,"Conflicting receipt denied")
	ck(s.production.credit_external("sheep_wool",30,"fixture:felt-feedstock"),"Finite entitled fixture wool")
	var techs=["fiber.felt","stone_tools"]
	ck(not s.construction.recipe_quote(felt,Water.FELT_RECIPE,techs,"Bronze Age",1).ready,"No free workshop water despite wool")
	var haul:Dictionary=s.haul_rainwater(basin,felt,basin_pos[0],basin_pos[1],day,6)
	ck(haul.ok and haul.status=="in_transit" and s.water_service.stations[felt].remaining==0 and not s.construction.recipe_quote(felt,Water.FELT_RECIPE,techs,"Bronze Age",1).ready,"Real one-day haul, no teleportation/free processing")
	if not haul.ok:print(haul);quit(1);return
	var extra:Dictionary=s.haul_rainwater(basin,felt,basin_pos[0],basin_pos[1],day,2)
	ck(extra.ok and s.cancel_water_haul(extra.id,basin_pos[0],basin_pos[1],day).ok,"Cancellation returns finite held water")
	ck(not s.cancel_water_haul(extra.id,basin_pos[0],basin_pos[1],day).ok,"Cancellation can't duplicate")
	# Save while delivery is in transit, then continue independent budgets.
	var path="user://qa_local_water_service.json"
	for suffix in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	ck(s.save(e,path),"Combined actual water source and transit save "+str(s.save_status))
	var p=Session.new(true);p.configure(w)
	var restored:Dictionary=p.restore_file(path)
	ck(not restored.is_empty() and p.water_service.snapshot()==s.water_service.snapshot(),"Transit exact combined restore")
	if restored.is_empty():print(p.save_status);quit(1);return
	var pe=restored.ecology
	# Next day: save exactly mid-utility work, after basin rainfall was
	# applied but before the scheduled physical haul arrived.
	day+=1
	while int(e.tick)/Ecology.DAY_TICKS<day:e.advance_days(day,64)
	var guard:=0
	while not s.water_service.pending and not s.synchronized(day) and guard<1000:
		s.advance(day,1);guard+=1
	ck(s.water_service.pending and s.water_service.cursor==1 and s.water_service.deliveries[haul.id].status=="in_transit","Actual partial utility queue before haul arrival")
	var partial_path=path+".partial"
	for suffix in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(partial_path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(partial_path+suffix))
	ck(s.save(e,partial_path),"Mid-utility atomic save: "+str(s.save_status))
	var partial:Dictionary=p.restore_file(partial_path)
	ck(not partial.is_empty() and p.water_service.snapshot()==s.water_service.snapshot(),"Exact pending utility cursor restored")
	if partial.is_empty():print(p.save_status);quit(1);return
	pe=partial.ecology
	ck(advance(s,e,day,1) and advance(p,pe,day,64),"Actual delivered day, both budgets")
	for suffix in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(partial_path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(partial_path+suffix))
	ck(s.water_service.snapshot()==p.water_service.snapshot() and s.water_service.stations[felt].remaining==6 and s.water_service.deliveries[haul.id].status=="delivered","Exact deterministic water arrival")
	ck(s.construction.recipe_quote(felt,Water.FELT_RECIPE,techs,"Bronze Age",1).ready,"Supplied actual manual felt workshop eligible")
	var available:int=s.water_service.stations[felt].remaining
	ck(s.water_service.begin_felt("qa:rollback",felt),"Service provisional escrow")
	s.water_service.finish_felt("qa:rollback",false)
	ck(s.water_service.stations[felt].remaining==available and not s.water_service.felt_receipts.has("qa:rollback"),"Rejected production rollback exact")
	var started:Dictionary=s.construction.start_recipe(felt,Water.FELT_RECIPE,techs,"Bronze Age",1)
	var started_peer:Dictionary=p.construction.start_recipe(felt,Water.FELT_RECIPE,techs,"Bronze Age",1)
	ck(started.ok and started_peer.ok and s.water_service.stations[felt].remaining==4 and s.water_service.stations[felt].spent==2,"One accepted felt operation consumes actual supplied water")
	ck(not s.construction.start_recipe(felt,Water.FELT_RECIPE,techs,"Bronze Age",1).ok and s.water_service.stations[felt].spent==2,"Busy/rejected job cannot double consume")
	ck(s.water_service.summary().conserved and s.production.audit().valid,"Both resource owners conserved")
	# Save a real running job with its spent-water proof, reject missing proof.
	ck(s.save(e,path),"Combined active felt service proof: "+str(s.save_status))
	var loaded:Dictionary=p.restore_file(path)
	ck(not loaded.is_empty() and p.production.job(started.job_id).status=="running" and p.water_service.felt_receipts.has(started.job_id),"Running felt job accepted only with validated service proof")
	if loaded.is_empty():print(p.save_status);quit(1);return
	pe=loaded.ecology
	var good:Dictionary=s.snapshot(e)
	var bad:Dictionary=good.duplicate(true);bad.erase("water_service")
	ck(p.load_snapshot(bad).is_empty(),"New schema without utility cannot silently migrate as old")
	bad=good.duplicate(true);bad.water_service.felt_receipts.clear()
	ck(p.load_snapshot(bad).is_empty(),"Missing felt service proof rejected")
	bad=good.duplicate(true);bad.water_service.basins[basin].remaining+=1
	ck(p.load_snapshot(bad).is_empty(),"Forged basin quantity rejected")
	bad=good.duplicate(true);bad.water_service.basins[basin].rain_potential+=100;bad.water_service.basins[basin].overflowed+=100
	ck(p.load_snapshot(bad).is_empty(),"Balanced but weather-impossible historical runoff rejected")
	bad=good.duplicate(true);bad.water_service.basins[basin].last_event.opening+=1
	ck(p.load_snapshot(bad).is_empty(),"Corrupted latest weather/stock witness rejected")
	bad=good.duplicate(true);bad.water_service.collections.clear()
	ck(p.load_snapshot(bad).is_empty(),"Orphan utility source receipt rejected")
	bad=good.duplicate(true);bad.water_service.deliveries[haul.id].units+=1
	ck(p.load_snapshot(bad).is_empty(),"Forged haul ownership rejected")
	# Existing public session stays Stone Age even with actual supplied station.
	ck(not s.command({"api":1,"action":"start_recipe","instance_id":felt,"recipe_id":Water.FELT_RECIPE,"workers":1,"era":"Bronze Age","techs":techs},day).ok,"Public preview never receives Bronze entitlement")
	day+=1
	ck(advance(s,e,day,1) and advance(p,pe,day,64),"Actual elapsed felt job labor/day")
	ck(s.production.available("felt_sheet")==8 and s.production.snapshot()==p.production.snapshot() and s.water_service.snapshot()==p.water_service.snapshot(),"Exact felt8 output and water2 sink, deterministic")
	# Cancellation after service already spent has no free water refund.
	var cancel_job:Dictionary=s.construction.start_recipe(felt,Water.FELT_RECIPE,techs,"Bronze Age",1)
	ck(cancel_job.ok and s.construction.cancel_recipe(cancel_job.job_id).ok and s.water_service.stations[felt].spent==4 and s.water_service.stations[felt].remaining==2,"Accepted washing service remains spent on later cancellation")
	# Actual station maintenance delays a local delivery; held water is not
	# lost, duplicated or teleported to a repairing facility.
	var waiting:Dictionary=s.haul_rainwater(basin,felt,basin_pos[0],basin_pos[1],day,4)
	ck(waiting.ok,"Second local haul scheduled")
	for rid in s.construction.definition(Water.FELT_TYPE).maintenance:
		ck(s.production.credit_external(rid,s.construction.definition(Water.FELT_TYPE).maintenance[rid],"fixture:repair:"+rid),"Explicit finite repair stock")
	ck(s.construction.request_repair(felt).ok,"Actual station repair begins")
	day+=1
	ck(advance(s,e,day,8) and s.water_service.deliveries[waiting.id].status=="waiting" and s.water_service.stations[felt].remaining==2,"Damaged/repairing destination holds actual water in transit")
	day+=1
	ck(advance(s,e,day,8) and s.construction.is_operational(felt) and s.water_service.deliveries[waiting.id].status=="delivered" and s.water_service.stations[felt].remaining==6,"Repair completes; waiting haul delivered once")
	var cap_haul:Dictionary=s.haul_rainwater(basin,felt,basin_pos[0],basin_pos[1],day,10)
	ck(cap_haul.ok and cap_haul.units==10,"Exact local station capacity reserved in transit")
	var old_remaining:int=s.water_service.basins[basin].remaining
	ck(not s.water_service.haul(basin,felt,1,basin_pos[0],basin_pos[1],day,s.water_service.delivery_serial+1).ok and s.water_service.basins[basin].remaining==old_remaining,"No overbooking of finite station capacity")
	ck(s.cancel_water_haul(cap_haul.id,basin_pos[0],basin_pos[1],day).ok,"Reserved capacity and returned water released")
	# Real weather eventually fills basin. Never exceed its stored capacity.
	var limit:=day+180
	while s.water_service.basins[basin].overflowed==0 and day<limit:
		day+=1
		if not advance(s,e,day,64):ck(false,"Long climate continuation");break
		ck(s.water_service.basins[basin].remaining<=Water.BASIN_CAPACITY and s.water_service.summary().conserved,"Bounded actual daily catchment stock")
	ck(s.water_service.basins[basin].overflowed>0 and s.water_service.basins[basin].remaining==Water.BASIN_CAPACITY,"Actual rainfall overflows finite basin without unlimited stored water")
	ck(s.save(e,path) and not p.restore_file(path).is_empty(),"Longer weather history and full basin save/reload")
	# Construction adapter is a weak back-reference: no RefCount cycle.
	var lifetime=Session.new(true)
	ck(lifetime.configure(w),"Independent utility lifetime fixture")
	var lifetime_construction=lifetime.construction
	var service_ref=weakref(lifetime.water_service)
	ck(service_ref.get_ref()!=null,"Session owns utility service")
	lifetime=null
	ck(service_ref.get_ref()==null and lifetime_construction.local_water_view("BUILD-00000001",0.0,0.0,0).is_empty(),"Released session leaves no retained utility and construction fails closed")
	# Final conservation and blocked unrelated services.
	ck(s.water_service.summary().conserved and s.production.audit().valid and s.production.available("potable_water")==0,"Final exact conserved non-potable service")
	var final_blockers:=unrelated_blockers(s)
	var expected_blocked:=0
	for row in final_blockers.values():expected_blocked+=row.recipes.size()
	ck(expected_blocked==103 and final_blockers==initial_blockers,"All 103 unrelated station recipe IDs and exact blocker reasons unchanged by local water commissioning")
	for suffix in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	s.close_site_clearance();p.close_site_clearance();old_peer.close_site_clearance()
	print("WATER_QA checks=",checks," failures=",failures," commissioned=",commissioned," final_day=",day," rainfall_days=",rainfall_days," state=",s.water_service.summary()," other_blocked=",expected_blocked)
	quit(1 if failures else 0)
