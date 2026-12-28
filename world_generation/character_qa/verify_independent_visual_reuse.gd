extends SceneTree
const Scene=preload("res://planet_preview.tscn")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func ready(w:Node)->bool:
	var until:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<until:
		if w.worker==null and w.chunk_worker==null and w.pending.is_empty() and w.terrain_detail_pending.is_empty() and w.decoration_queue.is_empty() and w._flora_lod_swaps.is_empty() and w.pack_requests.is_empty() and w.living.focus_job==null and w.living.ready_for_life and w.workshop!=null and w.workshop.ready and w.chunks.size()==25 and w.living.placed_animals==w.living.actor_snapshots.size() and w.living.placed_animals>0:return true
		await process_frame
	return false
func snapshot(l:Node)->Dictionary:
	var result:Dictionary={}
	for id in l.displays:
		var p:Node=l.presenter;var raw:Dictionary=p._entities.get(id,{})
		if raw.is_empty():continue
		var wrapper:Node3D=raw.wrapper
		var animation:AnimationPlayer=raw.get("animation")
		var skeleton:Skeleton3D=raw.get("skeleton")
		var bones:Array=[]
		if skeleton!=null:
			for i in skeleton.get_bone_count():bones.append(skeleton.get_bone_pose(i))
		result[id]={"token":wrapper.get_instance_id(),"transform":wrapper.transform,"state":p.get_entity_visual_state(id),"playhead":animation.current_animation_position if animation!=null else -1.0,"bones":bones}
	return result
func fingerprints(w:Node)->Array:
	return [w.living.ecology.state_hash(),JSON.stringify(w.living.plants.snapshot()).sha256_text(),JSON.stringify(w.workshop.production.snapshot()).sha256_text(),w.world.atlas_hash()]
func _same_force(l:Node,dt:float)->void:
	# Compare against original full resolution with identical actual observed
	# snapshot and identical initial presentation track. No synthetic actor.
	var tracks:Dictionary=l.display_tracks.duplicate(true);var displayed:Dictionary=l.displays.duplicate()
	l._present(dt)
	var cached:=snapshot(l)
	var after_tracks:Dictionary=l.display_tracks.duplicate(true)
	l.display_tracks=tracks;l.displays=displayed;l._visual_receipts.clear()
	l._present(dt)
	ck(snapshot(l)==cached and l.display_tracks==after_tracks,"exact cached/full normal model, transforms, clip, playhead, bones and tracks")
func run()->void:
	root.size=Vector2i(960,600)
	var w:=Scene.instantiate();w.set_requested_world(20261227,false);w.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":60});root.add_child(w);w.living.game_speed=0.0
	ck(await ready(w),"actual living-world scene fully materialized")
	if failures>0:quit(1);return
	var l:Node=w.living;l.set_process(false)
	var count:int=l.placed_animals;var hashes:=fingerprints(w)
	l._present(.016);var first:=snapshot(l)
	ck(first.size()==count and count>0 and l._visual_receipts.size()==count,"all actual published normal actors retained with bounded receipts")
	var reused:int=l.visual_reuses;var applied:int=l.visual_applications
	for i in 120:l._present(.016)
	ck(l.visual_reuses-reused==count*120 and l.visual_applications==applied,"120 genuine paused frames avoid all unchanged resolver applications")
	ck(snapshot(l)==first,"paused transform, rig, clip and playhead identical")
	ck(fingerprints(w)==hashes,"read-only paused presentation preserves all hashes")
	var cached_samples:Array=[];var full_samples:Array=[]
	for i in 200:
		var began:=Time.get_ticks_usec();l._present(.016);cached_samples.append(Time.get_ticks_usec()-began)
		l._visual_receipts.clear();began=Time.get_ticks_usec();l._present(.016);full_samples.append(Time.get_ticks_usec()-began)
	cached_samples.sort();full_samples.sort()
	print("INDEPENDENT_PAIRED_PRESENT_US cached_p50=",cached_samples[100]," cached_p95=",cached_samples[190]," full_p50=",full_samples[100]," full_p95=",full_samples[190])
	ck(snapshot(l)==first,"paired forced/cached presentation preserves exact scene")
	_same_force(l,.016)
	# Resume actual visual clock while holding authoritative endpoints fixed.
	l.game_speed=8.0;l._present(.016)
	var played:=snapshot(l)
	var active_reuse:int=l.visual_reuses
	for i in 120:l._present(.016)
	ck(l.visual_reuses>active_reuse,"unchanged running poses reuse normal models")
	ck(fingerprints(w)==hashes,"render-only resumed poses never advance native ecology")
	_same_force(l,.016)
	# Actual native clips still advance independently on displayed idle/rest
	# actors; moving tracks are not fabricated when no next point exists.
	var had_playing:=false
	for id in played:
		if played[id].state.playback_speed>0.0 and played[id].playhead>=0:had_playing=true
	for i in 12:await process_frame
	var now:=snapshot(l)
	var advanced:=false
	for id in played:
		if now.has(id) and played[id].state.playback_speed>0.0 and played[id].playhead>=0 and now[id].playhead!=played[id].playhead:advanced=true
	ck(not had_playing or advanced,"authored live animation clock continues when unchanged state skipped")
	# Actual quality change must rebuild/reconcile the exact real near limit.
	l.game_speed=0.0;w.set_graphics_preferences({"schema":1,"profile":"high","fps_cap":60});l.set_process(true)
	ck(await ready(w),"actual Detail quality and async rig changes settle")
	l.set_process(false);l._present(.016)
	ck(l.presenter.get_visual_counts().near<=12 and l._visual_receipts.size()==l.placed_animals,"Detail near budget and exact receipt count")
	_same_force(l,.016)
	# Remove a real wrapper without dropping the host track. Stale receipt
	# cannot suppress recreation, even if position and publication match.
	var id:String=str(l.displays.keys()[0]);var old:int=l.presenter.normal_visual_token(id)
	l.presenter.remove_entity(id);l._present(.016)
	for i in 120:
		if l.displays.has(id) and l.presenter.normal_visual_token(id)!=0:break
		l.visual_seconds+=.02;l._present(.016);await process_frame
	ck(l.presenter.normal_visual_token(id)>0 and l.presenter.normal_visual_token(id)!=old and l._visual_receipts.has(id),"invalid old model token cannot suppress real recreation")
	# Real owner steps (not injected actors) generate fresh snapshots. Check
	# exact force-full parity after each new native observed interpolation.
	l.game_speed=8.0
	var had_move:=false
	for t in range(1,12):
		while l.ecology.tick<t:l.ecology.advance_to(t,24)
		var before:Dictionary=l.displays.duplicate()
		l._publish();_same_force(l,.016)
		for actor_id in l.displays:
			if before.has(actor_id) and before[actor_id]!=l.displays[actor_id]:had_move=true
	ck(l.ecology.tick==11,"real authoritative ecological ticks continue")
	ck(had_move,"real published movement remains interpolated")
	ck(l._visual_receipts.size()<=24 and l.presenter.get_visual_counts().active<=24,"real visible actor and receipt bounds")
	print("INDEPENDENT_VISUAL_REUSE checks=",checks," failures=",failures," paused_actor_count=",count," reuses=",l.visual_reuses," applications=",l.visual_applications," starting_hashes=",hashes," final_hash=",l.ecology.state_hash())
	w.queue_free();await process_frame;quit(0 if failures==0 else 1)
