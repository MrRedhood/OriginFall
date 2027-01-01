extends SceneTree
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const FrameObservation=preload("res://game/scripts/frame_observation.gd")
const Controller=preload("res://game/ui/world_menu_controller.tscn")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func click(c:Control)->void:
	var point:=Geometry.point(c,c.size*.5)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		root.push_input(e,false)
	for i in 5:await process_frame
func run()->void:
	var math=FrameObservation.new()
	ck(not math.begin(0,{"ready":false}),"Cannot test an initializing world")
	ck(math.begin(0,{"ready":true,"chunks":25}),"Explicit test start")
	ck(not math.begin(1,{"ready":true}),"Concurrent observation refused")
	# Deterministic mathematical fixture only, not reported real performance.
	for i in range(1,16):math.sample(i*1000000)
	ck(math.finish(15000000,{"ready":true},{"display_backend":"fixture"}) and math.report.frame_intervals==15 and math.report.p95_interval_ms==1000.0 and math.report.observed_intervals_per_second==1.0,"Exact interval statistics from synthetic timing fixture")
	ck(not math.finish(15000000,{},{}),"One completion")
	ck(math.begin(1,{"ready":true}),"Second explicit test")
	math.sample(1001);math.interrupt()
	ck(not math.running and math.report.is_empty() and math.status.contains("interrupted"),"Interrupted observations are not reported as performance")
	root.size=Vector2i(960,600)
	var menu=Controller.instantiate();root.add_child(menu);await process_frame
	menu.menu.find_child("PlayButton",true,false).pressed.emit()
	var seed:LineEdit=menu.menu.find_child("WorldSeed",true,false)
	seed.text="20261227";seed.text_changed.emit(seed.text)
	menu.menu.find_child("StartNewButton",true,false).pressed.emit()
	await menu.await_world_instance()
	if not await CampStart.place(self,menu.world):
		push_error("Start New must accept the campfire before gameplay");quit(1);return
	var deadline:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<deadline:
		if menu.world!=null and menu.world._frame_observation_snapshot().ready:break
		await create_timer(.05).timeout
	ck(menu.world!=null and menu.world._frame_observation_snapshot().ready,"Actual reference scene ready")
	if menu.world==null or not menu.world._frame_observation_snapshot().ready:quit(1);return
	var scene=menu.world
	var hud=scene.hud_layout
	scene.living.game_speed=0.0
	var stock_hash:String=JSON.stringify(scene.workshop.production.snapshot()).sha256_text()
	await click(hud._status_button)
	ck(hud._details.visible and hud._detail_text.text.contains("Frame observation"),"Actual Status dialog offers local benchmark")
	await click(hud._start_observation_button)
	ck(hud.frame_observation.running and not hud._details.visible,"Actual button starts observation and closes modal")
	var finish_at:=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<finish_at and hud.frame_observation.running:await create_timer(.1).timeout
	var report:Dictionary=hud.frame_observation.report
	ck(not hud.frame_observation.running and not report.is_empty(),"Actual real-time observation completed")
	if report.is_empty():quit(1);return
	ck(report.duration_seconds>=15 and report.frame_intervals>0 and report.p95_interval_ms>=report.p50_interval_ms and report.p99_interval_ms>=report.p95_interval_ms,"Measured wall intervals, not simulated game time")
	ck(report.start_workload.world_seed=="20261227" and report.end_workload.world_seed=="20261227" and report.start_workload.quality==scene.graphics_preferences.profile,"Actual scenario workload and settings")
	ck(report.environment.display_backend==DisplayServer.get_name() and report.environment.physical_device_verified==false,"Actual headless/display distinction and no invented device credentials")
	ck(report.interpretation.contains("not GPU timing"),"Correct measurement limitation")
	ck(stock_hash==JSON.stringify(scene.workshop.production.snapshot()).sha256_text(),"Benchmark did not grant/consume workshop stock")
	await click(hud._status_button)
	ck(hud._detail_text.text.contains("p95") and not hud._copy_observation_button.disabled,"Actual result readable and Copy report enabled")
	# User clipboard is untouched in headless QA. Report JSON remains local.
	print("FRAME_OBSERVATION checks=",checks," failures=",failures," display=",report.environment.display_backend," intervals=",report.frame_intervals," elapsed=",report.duration_seconds)
	menu.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
