extends SceneTree
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var scene:Node=load("res://native_mapped_preview.tscn").instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("20261227").ok,"actual mapped seed worker")
	var deadline:=Time.get_ticks_msec()+180000
	while scene._geo_worker!=null and Time.get_ticks_msec()<deadline:
		await process_frame;OS.delay_msec(4)
	ck(scene._geo_worker==null and scene.geo_last_result.get("ok",false) and scene.session.is_local_terrain(),"actual geographic source and relief")
	if not scene.geo_last_result.get("ok",false):scene.free();quit(1);return
	ck(scene.select_citizen("1"),"mapped Om")
	for i in 240:
		await process_frame;OS.delay_msec(2)
		if scene.visual_nodes.has("1") and scene.terrain_stream.pending.is_empty() and not scene._camera_view_dirty:break
	ck(scene.visual_nodes.has("1"),"actual retained mapped rig")
	if not scene.visual_nodes.has("1"):scene.free();quit(1);return
	var actor:Node3D=scene.visual_nodes["1"];var old_id:=actor.get_instance_id()
	scene._movement_toggle.button_pressed=true;scene._sync_movement_watch()
	var offer:Dictionary=scene.suggest_selected(Vector2i(-3,0))
	ck(offer.ok and offer.reply==1,"actual voluntary mapped travel")
	var step:Dictionary=scene.session.step(1,32)
	while step.ok and step.get("pending_days",0)>0:step=scene.session.step(0,32)
	ck(step.ok and scene.session.last_state.day==1,"actual native day")
	ck(scene._refresh_complete(),"actual complete mapped page")
	var r:Dictionary=scene.session.committed_movement("1")
	ck(r.ok and r.cells.size()==4 and r.cells.front()==Vector2i.ZERO and r.cells.back()==Vector2i(-3,0),"actual three committed mapped steps")
	if not r.ok:scene.free();quit(1);return
	ck(scene.visual_nodes["1"].get_instance_id()==old_id and scene.citizen_view.stats().replay_active,"retained mapped playback")
	var final:Vector3=scene.render_position(Vector2i(-3,0))
	var marker:Label3D=scene.marker_nodes[Vector2i(-3,0)]
	ck(marker.position==final+Vector3(0,3,0) and actor.get_meta("native_cell")==Vector2i(-3,0),"mapped marker final")
	var h0:=actor.position.y
	for i in 3:
		scene.citizen_view.service_actual_replay(0.1)
		ck(absf(actor.position.y-scene.presentation_ground_height(actor.position.x,actor.position.z))<0.001,"actual display height at interpolated occupied edge")
	ck(absf(actor.position.y-h0)>0.001,"actual nonflat relief follow")
	for i in 20:scene.citizen_view.service_actual_replay(0.1)
	ck(not scene.citizen_view.stats().replay_active and actor.position==final,"exact mapped final presentation")
	scene.free();await process_frame;await process_frame
	print("NATIVE_MAPPED_COMMITTED_MOVEMENT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
