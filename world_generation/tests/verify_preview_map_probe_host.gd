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
	# Measure actual Godot emitted bytes, not a synthetic Python dictionary.
	var primary_line:String=p._startup_result_line
	var diagnostic_line:String=p._startup_diagnostic_line
	ck(not primary_line.is_empty() and primary_line.to_utf8_buffer().size()<=p.STARTUP_LOG_MAX_BYTES and not diagnostic_line.is_empty() and diagnostic_line.to_utf8_buffer().size()<=p.STARTUP_LOG_MAX_BYTES,"complete Android-safe startup log receipts <=950 UTF8 bytes")
	var primary=JSON.parse_string(primary_line.trim_prefix(p.STARTUP_MARKER))
	var detail=JSON.parse_string(diagnostic_line.trim_prefix(p.DIAGNOSTIC_MARKER))
	var required:=["schema","ok","elapsed_ms","actual_menu","world_seed","os","renderer","world_contract","world_size_km","virtual_window","v1_citizen_registry_ready","content_tier","missing_packs","chunks","expected_chunks","rendered_animals","workshop_ready"]
	ck(primary is Dictionary and required.all(func(k):return primary.has(k)) and primary.ok and primary.actual_menu and primary.world_seed=="20261227" and primary.world_contract=="originfall.virtual_square.v2" and primary.world_size_km is Array and primary.world_size_km.size()==2 and float(primary.world_size_km[0])==1500.0 and float(primary.world_size_km[1])==1500.0 and primary.renderer=="gl_compatibility","actual exact startup acceptance fields remain in primary JSON")
	ck(primary is Dictionary and primary.virtual_window.keys().size()==5 and p.WINDOW_REQUIRED.all(func(k):return primary.virtual_window.has(k)) and primary.virtual_window.render_window_km==12 and primary.virtual_window.coarse_loaded==36 and primary.virtual_window.coarse_pending==0,"actual complete compact virtual window receipt")
	ck(detail is Dictionary and p.STARTUP_DIAGNOSTICS.all(func(k):return detail.has(k)) and detail.virtual_window_diagnostics.coarse_triangles==18432,"all prior observational metrics separately preserved")
	print("PREVIEW_STARTUP_LOG_BYTES primary=",primary_line.to_utf8_buffer().size()," diagnostics=",diagnostic_line.to_utf8_buffer().size())
	var w:Node=controller.world
	# Exercise the real producer with every actual catalog identity. It
	# must preserve all IDs in ordered, UTF8-bounded transport records.
	var ids:Array=w.workshop.construction.definitions().map(func(d):return str(d.id))
	var receipt:Array[String]=p.catalog_receipt_lines({"state":"All","cards":ids.size()},ids,1)
	var restored:Array=[]
	ck(ids.size()>=153 and receipt.size()==ceili(float(ids.size())/p.CATALOG_IDS_PER_PART)+1,"Catalog receipt includes every actual plan")
	for i in maxi(0,receipt.size()-1):
		var part=JSON.parse_string(receipt[i].trim_prefix(p.CATALOG_IDS_MARKER))
		ck(receipt[i].begins_with(p.CATALOG_IDS_MARKER) and receipt[i].to_utf8_buffer().size()<=p.STARTUP_LOG_MAX_BYTES and part is Dictionary and part.sequence==1 and part.index==i,"Complete bounded ordered catalog ID part")
		if part is Dictionary and part.get("ids") is Array:restored.append_array(part.ids)
	if not receipt.is_empty():
		var last=JSON.parse_string(receipt.back().trim_prefix(p.CATALOG_MARKER))
		ck(receipt.back().begins_with(p.CATALOG_MARKER) and receipt.back().to_utf8_buffer().size()<=p.STARTUP_LOG_MAX_BYTES and last is Dictionary and last.ids_count==ids.size() and last.ids_sha256==JSON.stringify(ids).sha256_text() and restored==ids,"Complete digest-verified catalog summary and exact ID reconstruction")
	ck(p.catalog_receipt_lines({"state":"All","cards":ids.size()+1},ids,2).is_empty() and p.catalog_receipt_lines({"state":"All","cards":2},["same","same"],3).is_empty(),"Invalid catalog count and duplicate ID rejected before publication")
	# Feed the exact producer's wire bytes to the Python consumer in CI.
	for line in receipt:print(line)
	print("PREVIEW_CATALOG_LOG_BYTES parts=",receipt.size()," ids=",ids.size())
	var map=w.map
	var globe:=w.find_child("WorldHUDMap",true,false) as Button
	var origin:Vector2i=w.world.origin_chunk
	var position:Vector3=w.target
	ck(w.world.has_method("virtual_contract") and w.virtual_horizon.resident.size()==36,"actual 12km virtual terrain")
	ck(await click(globe),"real World map")
	ck(await wait_until(func():return map.visible and map.expanded and p._map_sequence>=2,10000),"square overview directly visible")
	var camera:Vector2=map.camera_uv;var accepted:int=map.accepted_points
	ck(root.disable_3d,"actual expanded map disables hidden 3D")
	ck(map.texture.get_size()==Vector2(256,256),"actual bounded square overview texture")
	ck(await click(map.zoom_in),"real zoom")
	ck(await wait_until(func():return map.overview_zoom>1.0,10000),"zoom increased")
	var previous:Vector2=map.center_uv
	await drag(map)
	ck(await wait_until(func():return map.center_uv!=previous,10000),"physical drag changes atlas center")
	ck(map.camera_uv==camera and map.accepted_points==accepted,"no local camera jump or point dispatch")
	ck(await click(map.close_button),"physical Close")
	ck(await wait_until(func():return not map.visible and not root.disable_3d and p._map_probe_done,10000),"returned to same local world and probe stopped")
	ck(map.camera_uv==camera and map.accepted_points==accepted and not w.chunks.is_empty() and w.world.origin_chunk==origin and w.target==position,"world and view retained")
	print("PREVIEW_MAP_PROBE_HOST checks=",checks," failures=",failures)
	current_scene=null;controller.queue_free();await frames();quit(1 if failures else 0)
