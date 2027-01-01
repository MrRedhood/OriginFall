extends SceneTree
## Host physical input uses the actual developer-stage Android observer and
## coordinates. No direct planning commands or fabricated receipt strings.
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const Camp=preload("res://tests/fixtures/confirm_camp.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(message)
func _initialize()->void:call_deferred("run")
func wait_until(p:Callable,ms:int=30000)->bool:
	var deadline:=Time.get_ticks_msec()+ms
	while not p.call() and Time.get_ticks_msec()<deadline:await create_timer(.05).timeout
	return p.call()
func state(probe)->Dictionary:
	var raw:Variant=pure_json(probe._planning_sig)
	return raw if raw is Dictionary else {}
func pure_json(text:String)->Variant:return JSON.parse_string(text) if not text.is_empty() else {}
func at(point:Array)->bool:
	if point.size()!=2:return false
	var pt:=Vector2(point[0],point[1])
	if not Rect2(Vector2.ZERO,Vector2(root.size)).has_point(pt):return false
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=pt;e.global_position=pt;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		root.push_input(e,false)
	for i in 6:await process_frame
	return true
func click(button:Control)->bool:
	return is_instance_valid(button) and button.is_visible_in_tree() and await at(Geometry.center(button))
func is_state(probe,wanted:String)->bool:return state(probe).get("state","")==wanted
func run()->void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND;root.size=Vector2i(640,320)
	var probe=root.get_node_or_null("PreviewRuntimeProbe")
	ck(probe!=null and probe._map_probe_enabled,"Actual export-only observer enabled")
	if failures:quit(1);return
	var controller=Menu.instantiate();root.add_child(controller);current_scene=controller
	await process_frame
	controller.menu.show_play();controller.menu.seed_editor.text="20261227";controller.menu._start_new()
	ck(await controller.await_world_instance(),"Actual asynchronously selected world scene instantiated")
	if failures:quit(1);return
	var w=controller.world
	ck(await wait_until(func():return probe._reported and w!=null and w.camp_picker!=null,90000),"Actual real world")
	if failures:quit(1);return
	ck(await Camp.place(self,w),"Actual observed camp")
	ck(await wait_until(func():return probe._camp_reported,90000),"Thirty resident settlement receipt")
	if failures:quit(1);return
	ck(await wait_until(func():return is_state(probe,"ready")),"Actual planning control and readiness receipt")
	if failures:quit(1);return
	var ready:=state(probe)
	if not ready.get("paused",false):
		ck(await at(ready.pause),"Actual pause touch")
	ck(await wait_until(func():return state(probe).get("paused",false) and state(probe).get("settled",false)),"Planning at completed paused day")
	ready=state(probe)
	ck(await at(ready.button),"Actual planning dock touch")
	ck(await wait_until(func():return is_state(probe,"opened")),"Actual planning panel receipt")
	if failures:quit(1);return
	var opened:=state(probe)
	ck(int(opened.close_px_height)>=47,"Physical close target at 640×320")
	ck(await at(opened.overlay_tab),"Actual planning overlay tab touch")
	ck(await wait_until(func():return is_state(probe,"overlay")),"Actual coverage tab receipt")
	if failures:quit(1);return
	var overlay:=state(probe)
	ck(int(overlay.refresh_px_height)>=47,"Physical inspect target")
	ck(await at(overlay.refresh),"Actual inspect coverage touch")
	ck(await wait_until(func():return is_state(probe,"coverage")),"Actual world mesh coverage receipt")
	var drawn:=state(probe)
	ck(drawn.get("triangles")==324 and drawn.get("samples")==181 and drawn.get("mode")=="water","Measured real bounded coverage geometry")
	ck(await at(drawn.close),"Actual planning close touch")
	ck(await wait_until(func():return is_state(probe,"closed") and state(probe).get("coverage_hidden",false)),"Actual overlay cleared and world returns")
	print("PLANNING_PROBE_HOST_QA checks=",checks," failures=",failures)
	controller.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
