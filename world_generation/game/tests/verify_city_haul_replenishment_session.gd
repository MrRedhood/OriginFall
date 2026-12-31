extends "res://game/tests/verify_city_regional_session.gd"
## Same historical ordinary save / finite wilderness acquisition / built
## depot and actual session command boundary as regional freight, but local.
const LOCAL_SAVE="user://qa_local_replenishment_session.json"

func _local_sites()->bool:
	if not _find_sites():return false
	var origin:Array=world.global_meters(source_site.lat,source_site.lon)
	var a:Dictionary=source_site.duplicate(true)
	for dx in [-100,-80,-60,-40,0,40,60,80,100]:
		for dz in [-100,-80,-60,-40,0,40,60,80,100]:
			if abs(dx)+abs(dz)<40 or Vector2(dx,dz).length()>140:continue
			var b:Array=world.from_global_meters(float(origin[0])+dx,float(origin[1])+dz)
			var assessed:Dictionary=session.construction.assess(Assets.TERMINAL,b[0],b[1],_day(),session.current_techs(),session.current_era())
			if not assessed.ok:continue
			var candidate:Dictionary={"lat":assessed.lat,"lon":assessed.lon}
			if session.haul._dry_route(a,candidate,_day()):
				target_site=candidate;return true
	return false

func run()->void:
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(LOCAL_SAVE+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(LOCAL_SAVE+ext))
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
	var assembled:Dictionary=session.command_haul({"api":1,"action":"haul_assemble","depot":source_id,"type":Assets.BARROW,"serial":1},source_site.lat,source_site.lon,_day())
	if not _require(assembled.ok,"Real paid carrier materials"):quit(1);return
	for i in 8:
		if session.haul.vehicles[assembled.vehicle.id].status=="ready":break
		if not _next():quit(1);return
	if not _require(session.haul.vehicles[assembled.vehicle.id].status=="ready","Actual named carrier assembly"):quit(1);return
	for units in [12,5]:
		var cache:Dictionary=session.construction.local_cache_view(source_id,source_site.lat,source_site.lon,_day())
		var stored:Dictionary=session.command_local_cache({"api":1,"action":"cache_deposit","instance_id":source_id,"resource_id":"oak_branch","units":units,"serial":cache.next_serial},source_site.lat,source_site.lon,_day())
		if not _require(stored.ok,"Real source stock deposit "+str(units)):quit(1);return
	var rule:Dictionary=session.command_haul({"api":1,"action":"haul_replenish_set","source":source_id,"destination":target_id,"resource":"oak_branch","target":12,"retain":5},source_site.lat,source_site.lon,_day())
	if not _require(rule.ok and session.haul.jobs.is_empty(),"Ordinary API authorizes policy but no instant cargo"):quit(1);return
	if not _next():quit(1);return
	if not _require(session.haul.jobs.size()==1 and session.haul.jobs["HAUL-00000001"].status=="queued","Completed day queues real source lot"):quit(1);return
	if not _require(session.save(ecology,LOCAL_SAVE,view),"Actual checksummed save with standing policy"):quit(1);return
	var peer=Session.new();peer.configure(world)
	var restored:Dictionary=peer.restore_file(LOCAL_SAVE)
	if not _require(not restored.is_empty(),"Ordinary save reader accepts active policy and queued stock"):quit(1);return
	for i in 5:
		if session.haul.jobs["HAUL-00000001"].status=="delivered":break
		if not _next() or not advance(peer,restored.ecology,_day(),1):quit(1);return
	var job:Dictionary=session.haul.jobs["HAUL-00000001"]
	check(job.status=="delivered" and job.last_workers.size()==2 and session.production.reservation(job.delivery_receipt).requirements=={"oak_branch":12},"Actual named work delivered whole selected lot")
	var own:Dictionary=session.snapshot(ecology);var other:Dictionary=peer.snapshot(restored.ecology)
	check(equal_value(own.local_haul,other.local_haul) and equal_value(own.production,other.production) and equal_value(own.citizen_careers,other.citizen_careers),"Exact normal session post-save continuation at budgets 128/1")
	check(session.haul.storage.haul_unlocked_units(source_id,"oak_branch")==5 and session.haul.storage.haul_unlocked_units(target_id,"oak_branch")==12 and session.production.audit().valid,"Exact retained and delivered stocks")
	check(session.survival.living_count()==30,"All actual residents alive")
	print("CITY_LOCAL_REPLENISH_SESSION_QA checks=",checks," failures=",failures," seed=",world.world_seed," distance=",job.distance_m," cargo_hash=",JSON.stringify(own.local_haul,"",true,true).sha256_text())
	quit(1 if failures else 0)
