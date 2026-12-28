extends SceneTree
# Developer-stage actual physical input, no direct map callback.
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func frames(n:=8)->void:
	for i in n:await process_frame
func click(c:Control)->bool:
	if not is_instance_valid(c) or not c.is_visible_in_tree() or (c is Button and c.disabled):return false
	var p:=Geometry.point(c,c.size*.5)
	if not Rect2(Vector2.ZERO,Vector2(root.size)).has_point(p):return false
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		root.push_input(e,false)
	await frames()
	return true
func wait_until(pred:Callable,ms:=180000)->bool:
	var finish:=Time.get_ticks_msec()+ms
	while Time.get_ticks_msec()<finish:
		await process_frame
		OS.delay_msec(5)
		if pred.call():return true
	return false
func drag(c:Control)->void:
	var start:=Geometry.point(c,c.size*Vector2(.55,.55))
	var finish:=Geometry.point(c,c.size*Vector2(.32,.48))
	var press:=InputEventMouseButton.new();press.position=start;press.global_position=start;press.button_index=MOUSE_BUTTON_LEFT;press.pressed=true
	root.push_input(press,false);await frames(2)
	var motion:=InputEventMouseMotion.new();motion.position=finish;motion.global_position=finish;motion.relative=finish-start;motion.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion,false);await frames(2)
	press=InputEventMouseButton.new();press.position=finish;press.global_position=finish;press.button_index=MOUSE_BUTTON_LEFT;press.pressed=false
	root.push_input(press,false);await frames(8)
func run()->void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size=Vector2i(640,320)
	var p:=root.get_node_or_null("PreviewRuntimeProbe")
	ck(p!=null and p._map_probe_enabled,"exact stage probe enabled")
	if failures:quit(1);return
	var controller:=Controller.instantiate();root.add_child(controller);current_scene=controller;await frames()
	ck(await click(controller.menu.find_child("PlayButton",true,false)),"real Play")
	var seed:=controller.menu.find_child("WorldSeed",true,false) as LineEdit
	seed.text="20261227";seed.text_changed.emit(seed.text)
	ck(await click(controller.menu.find_child("StartNewButton",true,false)),"real Start New")
	ck(await wait_until(func():return p._reported and p._map_sequence>0),"actual stable independent scene and initial map probe")
	if failures:quit(1);return
	var w:Node=controller.world
	var map=w.map
	var globe:=w.find_child("WorldHUDMap",true,false) as Button
	ck(await click(globe),"real Planet map")
	ck(await wait_until(func():return map.visible and not map.expanded and p._map_sequence>=2,10000),"split atlas visible but local 3D enabled")
	var camera:Vector2=map.camera_uv;var accepted:int=map.accepted_points
	ck(await click(map.expand_button),"physical Expand")
	ck(await wait_until(func():return map.expanded and root.disable_3d,10000),"actual expanded map disables hidden 3D")
	ck(map.texture.get_size()==Vector2(1000,500),"real equal-area atlas texture")
	ck(await click(map.zoom_in),"real zoom")
	ck(await wait_until(func():return map.overview_zoom>1.0,10000),"zoom increased")
	var previous:Vector2=map.center_uv
	await drag(map)
	ck(await wait_until(func():return map.center_uv!=previous,10000),"physical drag changes atlas center")
	ck(map.camera_uv==camera and map.accepted_points==accepted,"no local camera jump or point dispatch")
	ck(await click(map.close_button),"physical Close")
	ck(await wait_until(func():return not map.visible and not root.disable_3d and p._map_probe_done,10000),"returned to same local world and probe stopped")
	ck(map.camera_uv==camera and map.accepted_points==accepted and not w.chunks.is_empty(),"world and view retained")
	print("PREVIEW_MAP_PROBE_HOST checks=",checks," failures=",failures)
	current_scene=null;controller.queue_free();await frames();quit(1 if failures else 0)
