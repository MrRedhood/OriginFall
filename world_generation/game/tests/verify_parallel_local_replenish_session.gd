extends "res://game/tests/verify_city_haul_replenishment_session.gd"
## Same historical ordinary save / finite wilderness acquisition / built
## depot and actual session command boundary as regional freight, but local.
const PARALLEL_SAVE="user://qa_parallel_local_replenishment_session.json"

func _supply_ready()->bool:
	return super._supply_ready() and session.production.available("oak_branch")>=260

func _materials()->bool:
	var phase:=float(posmod(world.world_seed,1000003))*TAU/1000003.0
	var vw=world.render_snapshot()
	# Real named tree litter and precise finite river surface stock.
	# Sample deterministic river neighbourhoods; natural sources are
	# verified by normal gather API, not inserted into production directly.
	for z in range(800000,1400000,5000):
		for i in range(5):
			var bank:float=(i+.5)*float(world.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			for dx in range(-128,129,16):
				var p:Array=world.from_global_meters(bank+dx,z)
				var ix:=Loose.source_indices(world,p[0],p[1])
				var d:=Loose.geographic_source(world,ix[0],ix[1])
				_gather_source(d)
			var dry:Array=world.from_global_meters(bank+100,z)
			if session.production.available("oak_branch")<260 or session.production.available("willow_twig")<48 or session.production.available("common_reed_fiber")<60 or session.survival.ration_food_available()<540:
				vw.set_anchor(dry[0],dry[1])
				for x in range(-1,2):
					for zz in range(-1,2):
						for item in vw.natural_instances(Vector2i(x,zz),180):
							if seen.has(item.id):continue
							var res:=""
							if item.asset=="PLT-000026" and session.production.available("oak_branch")<260:res="oak_branch"
							elif item.asset=="PLT-000055" and session.production.available("willow_twig")<48:res="willow_twig"
							elif item.asset=="PLT-000171" and session.production.available("common_reed_fiber")<60:res="common_reed_fiber"
							if not res.is_empty():
								var r:Dictionary=session.gather_selected_loose(ecology,item,res,item.lat,item.lon)
								if r.ok:gather_checks+=1;seen[item.id]=true
							elif session.survival.ration_food_available()<540 and session.gathering.bindings.has(item.asset):
								var binding:Dictionary=session.gathering.bindings[item.asset]
								if not binding.get("lanes",{}).get("edible","") in session.survival._food_ids:continue
								var r:Dictionary=session.gather_plant(ecology,item,"edible",item.lat,item.lon)
								if r.ok:gather_checks+=1;seen[item.id]=true
			if _supply_ready():return true
		if z%100000==0:print("SUPPLY ",z," ",session.production.inventory_snapshot()," food=",session.survival.ration_food_available()," water=",_water())
	return _supply_ready()

func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(PARALLEL_SAVE+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(PARALLEL_SAVE+ext))
	var source:=FIXTURES+"schema1_research.json"
	var read:=Session._read_verified_payload(source)
	if not _require(read.code=="payload" and FileAccess.get_sha256(source)==HASHES.schema1_research,"Authentic historical ordinary fixture"):quit(1);return
	world=create_world(read.data)
	session=Session.new()
	if not _require(session.configure(world),"Actual ordinary Session"):quit(1);return
	var loaded:Dictionary=session.restore_file(source)
	if not _require(not loaded.is_empty(),"Real old fixture restore"):quit(1);return
	ecology=loaded.ecology;view=loaded.view;session.set_site_async_generation(false)
	if not _require(session.command({"api":1,"action":"research_unlock","research_id":session.research.gates[Assets.TERMINAL]},_day()).ok,"Spend real old school point"):quit(1);return
	if not _require(_materials(),"Finite real wilderness materials"):quit(1);return
	if not _require(_local_sites(),"Actual local dry construction route"):quit(1);return
	source_id=_build(Assets.LOADING,source_site);target_id=_build(Assets.TERMINAL,target_site)
	if source_id.is_empty() or target_id.is_empty():quit(1);return
	for i in 12:
		if session.construction.is_operational(source_id) and session.construction.is_operational(target_id):break
		if not _next():quit(1);return
	if not _require(session.construction.is_operational(source_id) and session.construction.is_operational(target_id),"Both ordinary depots completed"):quit(1);return
	source_site=session.construction.get_instance(source_id);target_site=session.construction.get_instance(target_id)
	var carrier_ids:Array=[]
	for i in 3:
		var assembled:Dictionary=session.command_haul({"api":1,"action":"haul_assemble","depot":source_id,"type":Assets.SLEDGE,"serial":i+1},source_site.lat,source_site.lon,_day())
		if not _require(assembled.ok,"Real paid carrier " + str(i)):quit(1);return
		carrier_ids.append(assembled.vehicle.id)
	for i in 8:
		if carrier_ids.all(func(id):return session.haul.vehicles[id].status=="ready"):break
		if not _next():quit(1);return
	if not _require(carrier_ids.all(func(id):return session.haul.vehicles[id].status=="ready") and session.haul.lifetime_assignments().size()>=3,"Three genuinely paid carriers assembled by actual named workers"):quit(1);return
	var source_lots:Array=[]
	for units in [12,12,5]:
		var cache:Dictionary=session.construction.local_cache_view(source_id,source_site.lat,source_site.lon,_day())
		var stored:Dictionary=session.command_local_cache({"api":1,"action":"cache_deposit","instance_id":source_id,"resource_id":"oak_branch","units":units,"serial":cache.next_serial},source_site.lat,source_site.lon,_day())
		if not _require(stored.ok,"Actual finite source lot "+str(units)):quit(1);return
		source_lots.append(stored.receipt)
	var rule:Dictionary=session.command_haul({"api":1,"action":"haul_replenish_set","source":source_id,"destination":target_id,"resource":"oak_branch","target":24,"retain":5},source_site.lat,source_site.lon,_day())
	if not _require(rule.ok and session.haul.jobs.is_empty(),"Real opt-in route, no instant handover"):quit(1);return
	var start_day:=_day()
	if not _next():quit(1);return
	var first_day_jobs:int=session.haul.jobs.size()
	print("PARALLEL_LOCAL_QUEUE first_day=",_day()," jobs=",first_day_jobs," incoming=",session.haul._incoming_resource(target_id,"oak_branch"))
	if not _require(first_day_jobs==2 and session.haul.jobs.values().all(func(row):return row.status=="queued" and int(row.requested_day)==start_day+1),"Two paid idle carriers reserve separate lots in same first completed day, no movement yet"):quit(1);return
	check(session.haul.storage.haul_unlocked_units(source_id,"oak_branch")==5 and session.haul._incoming_resource(target_id,"oak_branch")==24 and session.haul.storage.haul_unlocked_units(target_id,"oak_branch")==0,"Exact source floor and destination target, incoming not yet delivered")
	check(session.haul.jobs.values().map(func(row):return row.source_lot)==source_lots.slice(0,2) and session.haul.vehicles[carrier_ids[2]].active_job=="","Two unique source lot locks; unneeded third carrier remains idle")
	check(session.haul.jobs.values().all(func(row):return session.production.reservation(row.source_lot).status=="reserved" and session.production.reservation(session.haul._cargo_receipt(int(row.serial))).is_empty()),"Queued ownership remains in source escrow")
	check(session.haul.advance_day(_day(),[]).replayed and session.haul.jobs.size()==2,"Repeated completed-day call cannot enqueue duplicates")
	check(not session.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":source_id,"lot_id":source_lots[0]},source_site.lat,source_site.lon,_day()).ok,"Locked queued source can't be separately withdrawn")
	if not _require(session.save(ecology,PARALLEL_SAVE,view),"Actual checksummed old-schema policy and two queued physical jobs"):quit(1);return
	var peer=Session.new();peer.configure(world)
	var restored:Dictionary=peer.restore_file(PARALLEL_SAVE)
	if not _require(not restored.is_empty(),"Full ordinary save accepts both queued shipments"):quit(1);return
	var saved:Dictionary=session.snapshot(ecology)
	saved.view=view
	var forged:=saved.duplicate(true)
	forged.local_haul.jobs["HAUL-00000002"].source_lot=forged.local_haul.jobs["HAUL-00000001"].source_lot
	check(peer.load_snapshot(forged).is_empty(),"Duplicated source custody across parallel shipments rejected")
	# Stop future standing work through the public command while preserving
	# every already-committed exact paid shipment.
	var key:String=session.haul._rule_key(source_id,target_id,"oak_branch")
	for target in [session,peer]:
		check(target.command_haul({"api":1,"action":"haul_replenish_remove","rule_id":key},source_site.lat,source_site.lon,_day()).ok,"Explicit stop preserves queued shipment")
	if not _next() or not advance(peer,restored.ecology,_day(),1):quit(1);return
	var assignments:Array=session.haul.daily_assignments(_day()).filter(func(row):return row.action=="haul cargo")
	if not _require(assignments.size()==2 and assignments[0].entity_id!=assignments[1].entity_id and assignments[0].station!=assignments[1].station,"Two distinct actual willing resident haulers perform separate shipments in the same day"):quit(1);return
	for assignment in assignments:
		check(session.careers.view().actual_shifts[assignment.entity_id].role=="hauler" and session.haul.proof(assignment.entity_id,_day())==assignment,"Exact named career and transport history proof")
	var first_work_day:int=_day()
	for i in 6:
		if session.haul.jobs.values().all(func(row):return row.status=="delivered"):break
		if not _next() or not advance(peer,restored.ecology,_day(),1):quit(1);return
	if not _require(session.haul.jobs.values().all(func(row):return row.status=="delivered" and session.production.reservation(row.delivery_receipt).requirements=={"oak_branch":12}),"Both actual paid trips physically finish exact quantities"):quit(1);return
	var own:Dictionary=session.snapshot(ecology);var other:Dictionary=peer.snapshot(restored.ecology)
	check(equal_value(own.local_haul,other.local_haul) and equal_value(own.production,other.production) and equal_value(own.citizen_careers,other.citizen_careers),"Exact normal save replay at budgets 128/1")
	check(session.haul.storage.haul_unlocked_units(source_id,"oak_branch")==5 and session.haul.storage.haul_unlocked_units(target_id,"oak_branch")==24 and session.haul.jobs.size()==2 and session.production.audit().valid and session.survival.living_count()==30,"All finite cargo preserved, no excess third trip or lost resident")
	check(session.haul.vehicles[carrier_ids[0]].location==target_id and session.haul.vehicles[carrier_ids[1]].location==target_id and session.haul.vehicles[carrier_ids[2]].location==source_id,"No teleported or empty returning carriers")
	check(session.save(ecology,PARALLEL_SAVE,view) and not peer.restore_file(PARALLEL_SAVE).is_empty(),"Full completed save reopens")
	print("PARALLEL_LOCAL_REPLENISH_QA checks=",checks," failures=",failures," same_day_jobs=",first_day_jobs," named_workers=",assignments.size()," first_work_day=",first_work_day," completion_day=",_day()," finite_gathers=",gather_checks," retained=5 delivered=24")
	quit(int(failures>0))
