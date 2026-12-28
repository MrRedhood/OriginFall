extends SceneTree
## Real physical UI navigation in actual generated mode; no direct pressed calls.
const Generated=preload("res://native_generated_geographic_preview.tscn")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const SOURCE="8d3d80e8672477444fe194bed26a236bfee59fea4589ac1e47b364cea4b73691"
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:=12)->void:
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
func settle(w:Node,day:int,schema:int)->bool:
	var deadline:=Time.get_ticks_msec()+240000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		OS.delay_msec(3)
		if w._geo_worker==null and w.session.local_terrain_schema==schema and w.session.last_state.get("day",-1)==day and w.session.last_state.get("pending_days",1)==0 and w.terrain_stream.pending.is_empty() and not w.terrain_nodes.is_empty():return true
	return false
func run()->void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size=Vector2i(640,320)
	var w:=Generated.instantiate();root.add_child(w);await frames()
	w._seed.text="42891"
	ck(await click(w._new_founders),"physical Generate & start")
	if not await settle(w,0,1):ck(false,"actual generated start");quit(1);return
	ck(w.session.local_terrain_hash==SOURCE,"exact 9.6km source")
	ck(await click(w._advance),"physical day one")
	if not await settle(w,1,1):ck(false,"actual day one");quit(1);return
	var before=w.session.last_state.duplicate(true)
	var old_key:String=w.session.world_key
	ck(await click(w._save),"physical initial checkpoint")
	ck(w.last_checkpoint_receipt.get("hash","")==before.hash,"actual 9.6km save")
	var d=w.management_panel
	if not d.panel.visible:ck(await click(d.open_button),"physical Manage")
	else:ck(true,"management drawer already open")
	ck(await click(d.tabs[2]),"physical Terrain tab")
	for i in 16:
		if d.scroll.get_global_rect().has_point(w._expand_button.get_global_rect().get_center()):break
		var p:=Geometry.point(d.scroll,d.scroll.size*.5)
		var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_WHEEL_DOWN;e.pressed=true
		root.push_input(e,false);await frames(4)
	ck(d.scroll.get_global_rect().has_point(w._expand_button.get_global_rect().get_center()),"expand visible inside scrolling drawer")
	ck(await click(w._expand_button),"physical Expand")
	if not await settle(w,1,2):ck(false,"actual source extension");quit(1);return
	ck(w.geographic_binding.metadata.parent_sha256==SOURCE and w.geographic_binding.allowed.size()==25 and w.session.world_key==old_key,"same world and exact expanded parent")
	ck(w.session.last_state.humans==before.humans and w.session.last_state.records==before.records,"founders retained")
	var hash:String=w.session.local_terrain_hash
	var h:String=w.session.last_state.hash
	var grid:String=w._mapped_relief.snapshot().grid_sha256
	ck(hash!=SOURCE and w._mapped_relief.snapshot().sample_count==6561,"actual expanded grid")
	ck(await click(w._save),"physical 16km Save")
	ck(w.last_checkpoint_receipt.get("hash","")==h and w.last_checkpoint_receipt.get("source_digest","")==hash,"exact separate expanded receipt")
	ck(await click(w._advance),"physical day two")
	if not await settle(w,2,2):ck(false,"actual expanded day two");quit(1);return
	ck(w.session.last_state.hash!=h,"actual day two state moved")
	ck(await click(w._load_wide_button),"physical Load 16 km")
	if not await settle(w,1,2):ck(false,"actual expanded restore");quit(1);return
	ck(w.session.last_state.hash==h and w.session.local_terrain_hash==hash and w._mapped_relief.snapshot().grid_sha256==grid,"exact expanded native state and rendered relief restored")
	print("NATIVE_EXPANSION_TOUCH checks=",checks," failures=",failures," expanded_source=",hash," grid=",grid," state=",h," viewport=",root.size)
	w.queue_free();await frames();quit(1 if failures else 0)
