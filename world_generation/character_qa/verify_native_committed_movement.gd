extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func ready_actor(scene:Node,id:String)->bool:
	for i in 240:
		await process_frame;OS.delay_msec(2)
		if scene.visual_nodes.has(id) and scene.terrain_stream.pending.is_empty() and not scene._camera_view_dirty:return true
	return false
func native_day(session:RefCounted,budget:int=32)->Dictionary:
	var r:Dictionary=session.step(1,budget)
	while r.ok and r.pending_days>0:r=session.step(0,budget)
	return r
func scene_day(scene:Node,budget:int=32)->Dictionary:
	var previous:int=int(scene.session.last_state.day)
	var r:Dictionary=scene.advance_day(budget)
	if not r.ok:return r
	for i in 120:
		if scene.session.last_state.get("pending_days",1)==0:return {"ok":scene.session.last_state.day==previous+1}
		await process_frame
	return {"ok":false,"reason":"Native manual day did not complete"}
func run()->void:
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("20261227").ok and scene.select_citizen("1"),"actual native Om selected")
	ck(await ready_actor(scene,"1"),"actual retained Om rig loaded")
	if not scene.visual_nodes.has("1"):scene.free();quit(1);return
	var actor:Node3D=scene.visual_nodes["1"];var visual_id:=actor.get_instance_id()
	var hash:String=scene.session.last_state.hash
	ck(scene.session.movement_watch_queries==0 and scene.session.movement_trace_queries==0 and not scene.citizen_view.stats().replay_active,"opt-in observer disabled")
	scene._movement_toggle.button_pressed=true;scene._sync_movement_watch()
	ck(scene._motion_watch_id=="1" and scene.session.movement_watch_queries==1 and scene.session.refresh_state().hash==hash,"one actual selected observer, no state mutation")
	for i in 20:scene._sync_movement_watch()
	ck(scene.session.movement_watch_queries==1,"no repeated arm queries")
	ck(not scene.session.committed_movement("1").ok,"no manufactured observation before next day")
	var offer:Dictionary=scene.suggest_selected(Vector2i(-20,0))
	ck(offer.ok and offer.reply==1,"actual autonomous Om accepts travel")
	var partial:Dictionary=scene.session.step(1,1)
	ck(partial.ok and int(partial.get("pending_days",0))>0,"actual partial native simulation")
	var reads:int=scene.session.movement_trace_queries
	ck(not scene.session.committed_movement("1").ok and scene.session.movement_trace_queries==reads,"session avoids pending movement query")
	ck(scene.session._request("movement_trace 1").get("status")==3,"native pending raw query BUSY")
	while partial.ok and partial.get("pending_days",0)>0:partial=scene.session.step(0,32)
	ck(partial.ok and scene.session.last_state.day==1,"actual completed native day")
	ck(scene._refresh_complete(),"actual complete page uses checked observer receipt")
	ck(scene.visual_nodes.has("1") and scene.visual_nodes["1"].get_instance_id()==visual_id,"same retained checked rig used")
	var trace:Dictionary=scene.session.committed_movement("1")
	ck(trace.ok and trace.cells.size()==12 and trace.cells.front()==Vector2i.ZERO and trace.cells.back()==Vector2i(-11,0),"actual 11 occupied native cardinal steps")
	if not trace.ok:print(trace);scene.free();quit(1);return
	for i in trace.cells.size():ck(trace.cells[i]==Vector2i(-i,0),"actual committed occupied cell")
	var marker:Label3D=scene.marker_nodes[Vector2i(-11,0)]
	var final_position:Vector3=scene.render_position(Vector2i(-11,0))
	ck(actor.get_meta("native_cell")==Vector2i(-11,0) and marker.position==final_position+Vector3(0,3,0),"native marker and metadata remain exact final cell")
	ck(scene.citizen_view.stats().replay_active and actor.get_meta("native_motion")=="committed_walk_replay" and actor.position==scene.render_position(Vector2i.ZERO),"actual trace replay begins at exact previous occupied position")
	ck(scene.citizen_view.motion_caption("1").contains("11 committed adjacent steps") and scene.citizen_view.motion_caption("1").contains("marker"),"explicit time-compressed observed replay label")
	ck(scene.citizen_view._checked_occupied_cells({"ok":true,"kind":"native_planned_local_route","world_key":scene.session.world_key,"day":1,"id":"1","cells":trace.cells},scene.session.world_key,1,"1",Vector2i.ZERO,Vector2i(-11,0)).is_empty(),"queued future plan cannot enter occupied replay")
	var wrong:=trace.duplicate(true);wrong.cells[1]=Vector2i(9,9)
	ck(scene.citizen_view._checked_occupied_cells(wrong,scene.session.world_key,1,"1",Vector2i.ZERO,Vector2i(-11,0)).is_empty(),"forged noncardinal movement cannot replay")
	hash=scene.session.last_state.hash
	scene.citizen_view.service_actual_replay(0.1)
	var a:Vector3=scene.render_position(trace.cells[0]);var b:Vector3=scene.render_position(trace.cells[1])
	ck(actor.position.x<a.x and actor.position.x>b.x and is_equal_approx(actor.position.z,a.z),"visual interpolation only along actual first adjacent segment")
	ck(marker.position==final_position+Vector3(0,3,0) and actor.get_meta("native_cell")==Vector2i(-11,0),"authoritative marker/cell unaffected during visual playback")
	for i in 30:scene.citizen_view.service_actual_replay(0.1)
	ck(not scene.citizen_view.stats().replay_active and actor.position==final_position,"bounded visual replay ends at exact native cell")
	ck(scene.session.refresh_state().hash==hash,"actual playback never mutates native state")
	var replay_count:int=scene.citizen_view.stats().committed_replays
	reads=scene.session.movement_trace_queries
	scene._refresh_complete()
	ck(scene.session.movement_trace_queries==reads and scene.citizen_view.stats().committed_replays==replay_count,"same-day page does not replay or query trace")
	# Next actual day while still watching; opening the map must stop any
	# in-progress verified replay without restarting on return.
	var day2:=await scene_day(scene)
	ck(day2.ok and scene.session.last_state.day==2,"next actual native day")
	ck(scene.citizen_view.stats().replay_active,"actual second completed day has retained replay before map open")
	if scene.citizen_view.stats().replay_active:
		ck(scene.open_regional_map(),"map opens during actual playback")
		ck(not scene.citizen_view.stats().replay_active,"modal map cancels actual playback")
		scene.regional_map.close_map()
		ck(not scene.citizen_view.stats().replay_active,"closing map never replays completed movement")
	else:
		ck(scene.open_regional_map(),"map opens without active replay")
		scene.regional_map.close_map()
	# Selection changes replace the one ephemeral watch and discard trace.
	ck(scene.select_citizen("2") and scene._motion_watch_id=="2","selection replaces one observer")
	ck(not scene.session.committed_movement("1").ok,"previous selected trace discarded")
	ck(scene.select_citizen("1") and scene._motion_watch_id=="1","new selected watch")
	replay_count=scene.citizen_view.stats().committed_replays
	reads=scene.session.movement_trace_queries
	# Coalesced native days deliberately not presented in between.
	ck(native_day(scene.session).ok and native_day(scene.session).ok and scene.session.last_state.day==4,"two actual native days without intermediate visible page")
	scene._refresh_complete()
	ck(scene.session.movement_trace_queries==reads and scene.citizen_view.stats().committed_replays==replay_count and not scene.citizen_view.stats().replay_active,"coalesced pages never reconstruct movement")
	hash=scene.session.last_state.hash
	var dir:=ProjectSettings.globalize_path("user://committed_motion_qa")
	ck(scene.save_world(dir).ok,"actual native checkpoint")
	var old_key:String=scene.session.world_key
	ck(scene.load_world(dir).ok and scene.session.world_key!=old_key and scene.session.last_state.hash==hash,"native load exact authority, fresh runtime")
	ck(not scene.session.committed_movement("1").ok and not scene.citizen_view.stats().replay_active,"checkpoint does not contain presentation observer history")
	scene._movement_toggle.button_pressed=false;scene._sync_movement_watch()
	ck(scene._motion_watch_id.is_empty() and not scene.citizen_view.stats().replay_active,"explicit disable")
	scene.free();await process_frame;await process_frame
	print("NATIVE_COMMITTED_MOVEMENT checks=",checks," failures=",failures," occupied=",trace.cells.size()," hash_day4=",hash)
	quit(1 if failures else 0)
