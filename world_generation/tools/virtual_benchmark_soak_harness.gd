extends Node
## Exact staged independent V1 world. Headless process observations are not
## display FPS; the same user control is exercised in software GLES CI.
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
const FrameObservation=preload("res://game/scripts/frame_observation.gd")
const Overlay=preload("res://game/scripts/virtual_benchmark_overlay.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _ready()->void:call_deferred("run")
func finish(code:int)->void:
	if OS.get_name()=="Android":
		if code!=0:print("ORIGINFALL_BENCHMARK_ERROR ",JSON.stringify({"reason":"ci_soak_fixture_failed"}))
		# Keep the disposable QA process alive while ADB obtains the last
		# complete receipt and OS counters, then leave it normally.
		await get_tree().create_timer(30.0).timeout
	get_tree().quit(code)
func wait_until(pred:Callable,ms:=45000)->bool:
	var deadline:=Time.get_ticks_msec()+ms
	while Time.get_ticks_msec()<deadline:
		if pred.call():return true
		await get_tree().create_timer(.05).timeout
	return pred.call()

func synthetic_checks()->void:
	# Pure math/validation, not a measured benchmark.
	var obs=FrameObservation.new()
	ck(not obs.begin(0,{"ready":true},999999),"Reject too-short sampling duration")
	ck(not obs.begin(0,{"ready":true},180000001),"Reject unbounded sampling duration")
	ck(obs.begin(0,{"ready":true},60000000),"Bounded one-minute sample")
	for i in range(1,61):obs.sample(i*1000000)
	ck(obs.finish(60000000,{"ready":true},{}) and obs.report.frame_intervals==60 and obs.report.requested_duration_seconds==60.0 and obs.report.p95_interval_ms==1000.0 and obs.report.p99_interval_ms==1000.0,"Exact extended observation math")
	ck(obs.begin(0,{"ready":true},180000000),"Bounded three-minute sample")
	for i in range(1,23000):obs.sample(i*100)
	ck(obs._samples.size()==21600 and obs.finish(2300000,{}, {}) and obs.report.sample_cap_reached,"Bounded sample cap even on repeated calls")
	var v:={"citizen_lod":{"individual_actors":27,"individual_close":4,"crowd_instances":5}}
	ck(Overlay.citizen_counts(v)=={"R0":4,"R1":23,"R2":5,"total":32},"Exact citizen render tier counts")
	ck(Overlay.citizen_counts({"citizen_lod":{"individual_actors":2,"individual_close":4,"crowd_instances":5}}).total==null,"Invalid counter unknown rather than invented citizens")
	ck(Overlay.citizen_allocations({"citizen_lod":{"individual_allocated_close":5,"individual_allocated_actors":31,"individual_allocated_triangles":25000}})=={"R0":5,"actors":31,"triangles":25000},"Visible and allocation counters are separately measured")
	ck(Overlay.citizen_allocations(v).R0==null,"Unavailable allocation counter remains unknown")
	var stats:Dictionary={}
	Overlay.accumulate_counters(stats,{"draw_calls":3,"reported_vram_bytes":null,"active_triangles":10})
	Overlay.accumulate_counters(stats,{"draw_calls":5,"reported_vram_bytes":null,"active_triangles":20})
	var summary:=Overlay.counter_summary(stats)
	ck(summary.draw_calls.count==2 and summary.draw_calls.mean==4.0 and summary.draw_calls.max==5.0 and summary.active_triangles.min==10.0 and summary.reported_vram_bytes==null,"Exact numeric counter summaries and unknown memory")

func fixture_supplies_and_shelters(scene)->bool:
	var session=scene.workshop
	var stock=session.production
	# Explicit finite test-only supplies, recorded by actual transaction owner.
	# This is not a new-game shipment or a claim about player-owned stock.
	ck(stock.credit_external("hazelnut",60000,"test:soak:food") and stock.credit_external("rainwater",60000,"test:soak:water"),"Finite soak rations")
	var definition:Dictionary=session.construction.definition("BLD-000003")
	var supplies:Dictionary={}
	for stage in definition.stages:
		for id in stage.materials:supplies[id]=int(supplies.get(id,0))+int(stage.materials[id])*8
	for id in definition.maintenance:supplies[id]=int(supplies.get(id,0))+int(definition.maintenance[id])*8*600
	for id in supplies:ck(stock.credit_external(str(id),int(supplies[id]),"test:soak:shelter:"+str(id)),"Finite shelter material "+str(id))
	var ids:Array[String]=[]
	var rejected:Dictionary={}
	for radius in [10.0,16.0,22.0,28.0,34.0,42.0,48.0]:
		for angle in range(20):
			var a:=float(angle)*TAU/20.0
			var point:Array=scene.world.geodesic(session.camp.point[0],session.camp.point[1],cos(a)*radius,sin(a)*radius)
			var result:Dictionary=scene._workshop_command({"api":1,"action":"place","definition_id":"BLD-000003","lat":point[0],"lon":point[1],"orientation_deg":0,"accept_conditional":true})
			if not result.get("ok",false):
				var reason:=str(result.get("reason","unknown"))
				rejected[reason]=int(rejected.get(reason,0))+1
				continue
			var id:String=str(result.instance.id)
			var crew:Dictionary=session.construction.set_crew(id,3)
			ck(crew.get("ok",false),"Real worker request for shelter")
			ids.append(id)
			if ids.size()>=8:break
		if ids.size()>=8:break
	ck(ids.size()==8,"Eight actual four-place shelter construction plans: "+str(ids.size())+" rejected="+str(rejected))
	return ids.size()==8

func run()->void:
	synthetic_checks()
	if OS.get_name()=="Android" and (not OS.is_debug_build() or not bool(ProjectSettings.get_setting("originfall/qa/telemetry_soak",false))):
		push_error("Android soak harness is permitted only in the explicitly isolated QA export")
		finish(1);return
	if OS.get_name()!="Android":get_tree().root.size=Vector2i(960,600)
	var controller=Controller.instantiate()
	get_tree().root.add_child(controller)
	get_tree().current_scene=controller
	await get_tree().process_frame
	controller.menu.show_play()
	controller.menu.seed_editor.text="20261227"
	if controller.storage.save_exists(20261227):
		push_error("Soak fixture needs isolated user data, will not overwrite existing game")
		finish(1);return
	controller.menu._start_new()
	ck(await controller.await_world_instance(),"Actual asynchronously selected world scene instantiated")
	if failures:finish(1);return
	var scene=controller.world
	ck(scene!=null and await wait_until(func():return scene.workshop!=null and scene.workshop.ready and scene.camp_picker!=null,60000),"Actual finite virtual world ready")
	if scene==null or scene.workshop==null or scene.camp_picker==null:finish(1);return
	ck(not scene.virtual_benchmark.visible,"Benchmark cannot intercept camp confirmation")
	scene.set_graphics_preferences({"schema":2,"profile":"low","fps_cap":60,"auto_quality":false})
	if not await CampStart.place(get_tree(),scene):
		push_error("Actual camp placement required");finish(1);return
	scene.living.game_speed=0.0
	ck(await wait_until(func():
		var m:Dictionary=scene.settler_view.v1_metrics()
		return scene._benchmark_context().ready and m.visible_total==30 and m.individual_actors==scene.settler_view.V1_PERFORMANCE_ANIMATED_LIMIT and m.crowd_instances==30-m.individual_actors and m.fallback_instances==0 and scene.settler_view._arriving.is_empty(),90000),"Thirty actual rendered residents and settled work window")
	if failures:finish(1);return
	ck(scene.workshop.synchronized(scene._current_game_day()),"Finite test workload starts at authoritative boundary")
	if not fixture_supplies_and_shelters(scene):finish(1);return
	var benchmark=scene.virtual_benchmark
	benchmark.set_open(true)
	if OS.get_name()!="Android":get_tree().root.size=Vector2i(640,320)
	for i in 6:await get_tree().process_frame
	var visible_bounds:=get_tree().root.get_visible_rect().grow(2)
	ck(visible_bounds.encloses(benchmark._toggle.get_global_rect()) and visible_bounds.encloses(benchmark._panel.get_global_rect()),"Benchmark panel stays in compact viewport")
	for button in [benchmark._toggle,benchmark._window_choice,benchmark._duration,benchmark._sample,benchmark._copy_button]:
		ck(button.is_visible_in_tree() and Geometry.window_from_local(button).y.length()*button.size.y>=47.5,"Physical 48px benchmark tap target")
	if OS.get_name()!="Android":get_tree().root.size=Vector2i(960,600)
	for i in 6:await get_tree().process_frame
	var headless:bool=DisplayServer.get_name()=="headless"
	# Opening, resizing and restoring the viewport can cross an async actor
	# publication, while report() returns the last half-second HUD snapshot.
	# Frame counts are not a wall-time or visibility fence. Keep the exact
	# thirty-resident requirement, wait for actual visible tiers and then
	# explicitly sample the same provider used by the user-facing overlay.
	var cached:Dictionary=benchmark.report()
	var before:Dictionary=Overlay.citizen_counts({"citizen_lod":scene.settler_view.v1_metrics()})
	var visible_ready:bool=await wait_until(func():return Overlay.citizen_counts({"citizen_lod":scene.settler_view.v1_metrics()}).total==30,15000)
	benchmark._refresh()
	var initial:Dictionary=benchmark.report()
	var live:Dictionary=Overlay.citizen_counts({"citizen_lod":scene.settler_view.v1_metrics()})
	var count_diagnostics:={"cached_count":cached.get("active_citizens"),"visible_before":before,"visible_now":live,
		"snapshot_count":initial.get("active_citizens"),"snapshot_tiers":[initial.get("citizen_r0"),initial.get("citizen_r1"),initial.get("citizen_r2")],
		"actor_nodes":scene.settler_view.actors.size(),"arriving":scene.settler_view._arriving.size()}
	print("VIRTUAL_BENCHMARK_INITIAL_VISIBILITY ",JSON.stringify(count_diagnostics))
	ck(initial.active_window_km==12 and initial.loaded_chunks>=36 and initial.active_triangles!=null and initial.active_triangles>0,"Real resident geometry and 12km streamed window")
	ck(visible_ready and live.total==30 and initial.active_citizens==30 and initial.citizen_r0==live.R0 and initial.citizen_r1==live.R1 and initial.citizen_r2==live.R2 and initial.citizen_r0+initial.citizen_r1+initial.citizen_r2==30,"Real thirty-resident render count: "+JSON.stringify(count_diagnostics))
	ck((initial.fps==null and initial.draw_calls==null and initial.reported_vram_bytes==null) if headless else initial.fps!=null and initial.draw_calls!=null,"Honest display/headless metric distinction")
	# An actual changed game speed interrupts the sample rather than mixing it.
	benchmark._begin_sample(headless)
	await get_tree().process_frame
	scene.living.game_speed=1.0
	await get_tree().process_frame
	await get_tree().process_frame
	ck(not benchmark._observation.running and benchmark.report().soak_samples.is_empty(),"Changed speed cancels incomplete observation")
	var samples:Array=[]
	for speed in [1.0,8.0,120.0]:
		var picker:OptionButton=scene.hud_layout._speed_picker
		var index:int=scene.hud_layout._speed_values.find(speed)
		picker.select(index);picker.item_selected.emit(index)
		await get_tree().process_frame
		ck(scene.living.game_speed==speed,"Actual speed control selects "+str(speed))
		benchmark._refresh()
		if headless:benchmark._begin_sample(true)
		else:benchmark._sample.pressed.emit()
		ck(benchmark._observation.running,"Actual soak observation starts "+str(speed))
		if not benchmark._observation.running:break
		ck(await wait_until(func():return not benchmark._observation.running,35000),"Bounded soak completion "+str(speed))
		var report:Dictionary=benchmark.report()
		var sample:Dictionary=report.frame_observation
		ck(not sample.is_empty() and sample.start_workload.game_speed==speed and sample.end_workload.game_speed==speed,"Exact stable sample speed "+str(speed))
		if sample.is_empty() or sample.start_workload.game_speed!=speed:break
		ck(sample.duration_seconds>=15.0 and sample.frame_intervals>0 and not sample.sample_cap_reached and sample.p50_interval_ms<=sample.p95_interval_ms and sample.p95_interval_ms<=sample.p99_interval_ms and sample.p99_interval_ms<=sample.max_interval_ms,"Actual ordered process intervals "+str(speed))
		ck(sample.counter_samples>0 and sample.counter_samples<=benchmark.MAX_COUNTER_SAMPLES and sample.counter_summary.active_triangles!=null and sample.counter_summary.active_citizens!=null and sample.counter_summary.background_tick_usec!=null,"Actual bounded counter summaries "+str(speed))
		ck(sample.environment.display_backend==DisplayServer.get_name() and sample.environment.physical_device_verified==false,"No physical-device claim "+str(speed))
		ck(sample.end_workload.game_day>=sample.start_workload.game_day,"Calendar progresses or remains budget-limited without reversal")
		if sample.counter_summary.allocated_citizen_r0!=null:
			ck(sample.counter_summary.citizen_r0.max<=4 and sample.counter_summary.allocated_citizen_r0.max>=sample.counter_summary.citizen_r0.max,"Visible R0 cap and honest allocation peak")
		var lines:Array[String]=benchmark.wire_lines(sample)
		ck(lines.size()==2 and lines.all(func(line):return line.to_utf8_buffer().size()<=benchmark.LOG_LIMIT_BYTES),"Complete bounded Android wire records")
		samples.append(sample)
	# The renderer may legitimately reduce population at accelerated speeds;
	# actual final state and transaction validity remain mandatory.
	ck(samples.size()==3 and benchmark.report().soak_samples.size()==3,"All three requested speed samples retained")
	ck(scene.workshop.production.audit().valid,"Real finite fixture ledger conserved")
	scene.living.game_speed=0.0
	benchmark.set_open(false)
	ck(not benchmark.is_processing() and not benchmark._observation.running,"Closed benchmark stops work")
	print("VIRTUAL_BENCHMARK_SOAK_QA checks=",checks," failures=",failures," samples=",samples.size()," display=",DisplayServer.get_name())
	controller.queue_free();await get_tree().process_frame;await get_tree().process_frame
	finish(1 if failures else 0)
