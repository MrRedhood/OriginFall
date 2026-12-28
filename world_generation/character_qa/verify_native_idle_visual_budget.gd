extends SceneTree
const Cover=preload("res://game/scripts/native_decorative_cover.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func frames(n:int=6)->void:
	for i in n:await process_frame
func settled(s:Node)->bool:
	return s.terrain_nodes.size()==s.terrain_stream.wanted.size() and s.terrain_stream.pending.is_empty() and not s.visual_nodes.is_empty() and s.visual_jobs.is_empty() and s.presenter.pending.is_empty() and s.decorative_cover._pending.is_empty() and s.decorative_cover._active.is_empty() and s.decorative_cover.culling_snapshot().pending==0
func wait_ready(s:Node)->bool:
	var deadline:=Time.get_ticks_msec()+90000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		if settled(s):return true
	return false
func any_hidden(s:Node)->bool:
	for node in s.decorative_cover._groups.values():
		if not node.visible:return true
	return false
func all_hidden(s:Node)->bool:
	return not s.decorative_cover._groups.is_empty() and s.decorative_cover._groups.values().all(func(node):return not node.visible)
func same_cover(a:Dictionary,b:Dictionary)->bool:
	# Only visual visibility changes. Exact retained row transforms and
	# counts (even hidden batches) remain available to existing diagnostics.
	return a.rows==b.rows and a.instances==b.instances and a.triangles==b.triangles and a.batches==b.batches
func run()->void:
	root.size=Vector2i(960,600)
	var s:Node=load("res://native_canonical_preview.tscn").instantiate()
	s.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":60})
	root.add_child(s);await frames()
	ck(s.start_world("20261227",true).ok,"Actual canonical founders")
	ck(await wait_ready(s),"Real native terrain, cover and actor assets loaded")
	if failures:quit(1);return
	var hash:String=s.session.last_state.hash
	var q:int=s.session.chunk_queries
	var r:int=s.session.resident_profile_queries
	var old_ui:int=s.ui_updates_applied
	var cover_calls:int=s.cover_schedule_calls
	var cover:Dictionary=s.decorative_cover.view_snapshot()
	ck(cover.instances>0 and not any_hidden(s),"Ordinary strategic landscape retains actual artwork")
	await frames(30)
	ck(s.ui_updates_applied==old_ui and s.cover_schedule_calls==cover_calls,"Stable paused scene performs no repeated HUD/draw-context apply or cover metadata scheduling")
	ck(s.session.chunk_queries==q and s.session.resident_profile_queries==r and s.session.last_state.hash==hash,"Idle work skips no required state and sends no native queries")
	var resident:=str(s.selected_id)
	ck(s.select_citizen(resident) and s.ui_updates_applied>old_ui and s._detail.text.contains(s.rows[resident].display_name),"Explicit selection still immediately refreshes controls")
	var player:AnimationPlayer=s.visual_nodes[resident].get_node_or_null("CitizenMotion")
	ck(player!=null and player.has_animation("clip_00"),"Authored ordinary idle animation retained")
	s._inspect.pressed.emit();await frames(10)
	ck(s.inspect_close and await wait_ready(s),"Actual close camera and R0 actor reconciled")
	ck(same_cover(cover,s.decorative_cover.view_snapshot()),"Close culling preserves exact cover geometry/counts")
	ck(all_hidden(s),"All actual offscreen static cover batches culled in this fixed 8 m close fixture")
	ck(s.decorative_cover.culling_snapshot().max_examined_per_frame<=Cover.CULL_SCAN_PER_FRAME,"Camera cull work bounded at 128 exact AABB tests per frame")
	ck(s.session.last_state.hash==hash and s.session.chunk_queries==q,"Close visual change does not query or mutate native authority")
	player=s.visual_nodes[resident].get_node_or_null("CitizenMotion")
	ck(player!=null and player.has_animation("clip_00"),"Close idle animation retained despite cover cull")
	if player!=null:player.play("clip_00");player.seek(.1,true)
	var animation_before:float=player.current_animation_position if player!=null else -1.0
	await create_timer(.2).timeout
	ck(player!=null and player.is_playing() and not is_equal_approx(player.current_animation_position,animation_before),"Actual close idle pose continues moving while native time paused")
	var cull:Dictionary=s.decorative_cover.culling_snapshot()
	await frames(20)
	ck(s.decorative_cover.culling_snapshot()==cull,"Unchanged close camera performs no repeated AABB scan")
	# Explicit user quality changes retain the existing exact mesh tier and
	# decorative budget; only fully offscreen batches can be hidden.
	s.set_graphics_preferences({"schema":1,"profile":"high","fps_cap":60})
	ck(await wait_ready(s),"Actual Detail cover finishes bounded cull")
	var detail:Dictionary=s.decorative_cover.view_snapshot()
	ck(detail.instances>cover.instances and detail.profile=="high","Detail retains full actual higher cover density")
	ck(all_hidden(s),"High-detail close fixture culls only offscreen batches")
	var bounds_camera:Camera3D=s._camera
	var planes:Array[Plane]=bounds_camera.get_frustum()
	var mid:=bounds_camera.global_position-bounds_camera.global_transform.basis.z*((bounds_camera.near+bounds_camera.far)*.5)
	var signs:=PackedInt32Array()
	for p in planes:signs.append(1 if p.distance_to(mid)>0 else -1)
	ck(not Cover.bounds_outside(AABB(mid-Vector3.ONE,Vector3.ONE*2),planes,signs),"Visible small bounds are never culled")
	ck(not Cover.bounds_outside(AABB(mid-Vector3.ONE*50000,Vector3.ONE*100000),planes,signs),"AABB containing entire frustum is never culled")
	ck(Cover.bounds_outside(AABB(mid+bounds_camera.global_transform.basis.x*10000,Vector3.ONE),planes,signs),"Proven separated bounds can be culled")
	ck(not Cover.bounds_outside(AABB(),[],PackedInt32Array()),"Unavailable frustum fails open")
	# Restore all children synchronously when overview is requested.
	s._overview()
	ck(not s.inspect_close and not any_hidden(s),"Overview immediately restores every culled detailed static batch")
	await frames(10)
	ck(same_cover(detail,s.decorative_cover.view_snapshot()),"No cover data changed when restoring ordinary view")
	ck(s.session.last_state.hash==hash,"All idle/close/quality presentation operations keep authority unchanged")
	# Actual pending-day transitions still update the HUD immediately.
	var partial:Dictionary=s.advance_day(1)
	ck(partial.ok and s.pending_step,"Real pending native work")
	s._pause_native_time(false)
	ck(s._advance.text=="Finish day" and not s._advance.disabled and s._time_toggle.text=="Play","Pending pause immediately enables existing Finish day control")
	var mid_hash:String=s.session.last_state.hash
	old_ui=s.ui_updates_applied
	await frames(10)
	ck(s.ui_updates_applied==old_ui and s.session.last_state.hash==mid_hash,"Paused pending day skips duplicate UI updates but preserves pending native state")
	var r2:Dictionary=s.advance_day(32)
	ck(r2.ok,"Explicit finish-day remains usable")
	for i in 120:
		if not s.pending_step:break
		await process_frame
	ck(not s.pending_step and s.session.last_state.day==1 and s._time_caption.text.contains("Completed day 1"),"Completed real native day updates visible clock")
	await frames(8)
	ck(s._advance.text=="+1 day","Advance caption reconciles after completion")
	print("NATIVE_IDLE_VISUAL_BUDGET checks=",checks," failures=",failures," cull=",JSON.stringify(s.decorative_cover.culling_snapshot()))
	s.queue_free();await frames();quit(1 if failures else 0)
