extends SceneTree
const RenderMotion=preload("res://game/scripts/animal_render_motion.gd")
var checks:=0
var failures:=0
func expect(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func moving_near(live)->String:
	for actor in live.actor_snapshots:
		var id:String=actor.id
		if not live.display_tracks.has(id):continue
		var info:Dictionary=live.presenter.get_entity_visual_state(id)
		if info.get("near",false) and info.get("resolved","") in RenderMotion.LOCOMOTION and info.get("playback_speed",0.0)==live.game_speed and live.display_tracks[id].in_motion:return id
	return ""
func current_rows(live)->Dictionary:
	var result:Dictionary={}
	for actor in live.actor_snapshots:
		var id:String=actor.id
		if not live.presenter._entities.has(id) or not live.display_tracks.has(id):continue
		var s:Dictionary=live.presenter._entities[id]
		var info:Dictionary=live.presenter.get_entity_visual_state(id)
		var player=s.animation as AnimationPlayer
		if player==null:continue
		result[id]={"position":live.displays[id],"bearing":live.display_tracks[id].bearing,"player":player.get_instance_id(),"clip":info.clip,"resolved":info.resolved,"observed":info.observed_action,"playhead":player.current_animation_position,"rate":info.playback_speed}
	return result
func wait_owner_idle(live,ms:int=12000)->bool:
	var deadline:=Time.get_ticks_msec()+ms
	while Time.get_ticks_msec()<deadline:
		if live.focus_job==null and live._at_boundary() and live.tick_target<=live.ecology.tick:return true
		await create_timer(.02).timeout
	return false
func run()->void:
	var scene=load("res://planet_preview.tscn").instantiate();root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+150000
	while (scene.living==null or not scene.living.ready_for_life or scene.living.placed_animals==0 or scene.chunks.size()!=25) and Time.get_ticks_msec()<deadline:await create_timer(.05).timeout
	expect(scene.living!=null and scene.living.ready_for_life and scene.living.placed_animals>0 and scene.chunks.size()==25,"Actual seeded preview with imported animals")
	if failures:scene.queue_free();quit(1);return
	var live=scene.living
	live.game_speed=5.0
	var selected:=""
	var move_deadline:=Time.get_ticks_msec()+20000
	while selected.is_empty() and Time.get_ticks_msec()<move_deadline:
		selected=moving_near(live)
		if selected.is_empty():await create_timer(.03).timeout
	expect(not selected.is_empty(),"Actual owner movement and real near locomotion before pause")
	if selected.is_empty():scene.queue_free();quit(1);return
	# This is an actual clock choice, not a fake paused animation fixture.
	var selected_model:String=live.presenter.get_entity_visual_state(selected).species_id
	var before_turn:float=live.display_tracks[selected].bearing
	await process_frame
	expect(live.display_tracks.has(selected),"Actual moving actor remains visible")
	if live.display_tracks.has(selected):
		var real_track:Dictionary=live.display_tracks[selected]
		var point:Vector3=real_track.position;var a:Vector3=real_track.start;var b:Vector3=real_track.target
		expect(absf(angle_difference(before_turn,float(real_track.bearing)))<=RenderMotion.TURN_RADIANS_PER_S*RenderMotion.MAX_RENDER_DT+.0001,"Actual rendered heading change bounded")
		expect(a.distance_to(point)+point.distance_to(b)<=a.distance_to(b)+.01,"Actual rendered position stays on delivered segment")
	live.game_speed=0.0
	await process_frame
	expect(await wait_owner_idle(live),"Previously due owner work reaches boundary")
	await process_frame
	var hash_before:String=live.ecology.state_hash()
	var paused_tick:int=live.ecology.tick
	var visual_before:float=live.visual_seconds
	var paused_rows:=current_rows(live)
	expect(not paused_rows.is_empty(),"Actual near animated actors remain present")
	for id in paused_rows:expect(paused_rows[id].rate==0.0,"All actual paused biological clips freeze "+id)
	await create_timer(.35).timeout
	var later:=current_rows(live)
	var frozen_count:=0
	for id in paused_rows:
		expect(later.has(id),"Paused actor identity remains "+id)
		if not later.has(id):continue
		var a:Dictionary=paused_rows[id];var b:Dictionary=later[id]
		expect(a.position==b.position and a.bearing==b.bearing and a.player==b.player and a.clip==b.clip and absf(a.playhead-b.playhead)<.00001,"Actual paused position/heading/clip/playhead exact "+id)
		frozen_count+=1
	expect(live.ecology.tick==paused_tick and live.ecology.state_hash()==hash_before,"Actual paused owner hash and tick unchanged")
	expect(live.visual_seconds>visual_before,"Independent visual clock remains active")
	# Stop only the host processing in this explicit test fixture; manually
	# render published actual actor records at normal display speed, without
	# advancing authoritative ecology. Existing pending clips must settle.
	live.set_process(false)
	var projection:Array=live.actor_snapshots.duplicate(true)
	live.game_speed=5.0
	for i in range(100):live._present(.1)
	var stationary_count:=0;var settled_rows:=current_rows(live)
	for id in settled_rows:
		var info:Dictionary=live.presenter.get_entity_visual_state(id)
		expect(not info.visual_in_motion and live.display_tracks[id].progress==1.0,"Actual projected segment settles "+id)
		if info.resolved in RenderMotion.LOCOMOTION:
			stationary_count+=1
			expect(info.playback_speed==0.0 and not info.visual_paused,"Unpaused stationary locomotion freezes without changing actual action "+id)
	expect(stationary_count>0,"At least one actual stationary locomotive clip observed")
	var stationary_playheads:=current_rows(live)
	await create_timer(.2).timeout
	for id in stationary_playheads:
		var row:Dictionary=stationary_playheads[id]
		if row.resolved in RenderMotion.LOCOMOTION:
			var now:Dictionary=current_rows(live).get(id,{})
			expect(not now.is_empty() and absf(now.playhead-row.playhead)<.00001,"Actual stationary playhead remains held "+id)
	expect(live.actor_snapshots==projection and live.ecology.state_hash()==hash_before,"Visual interpolation does not touch published or authoritative state")
	# Restore ordinary processing and confirm new real movement starts.
	live.set_process(true)
	var resumed:=""
	var resume_deadline:=Time.get_ticks_msec()+20000
	while resumed.is_empty() and Time.get_ticks_msec()<resume_deadline:
		resumed=moving_near(live)
		if resumed.is_empty():await create_timer(.03).timeout
	expect(not resumed.is_empty(),"Actual authoritative movement resumes normal playback")
	# Explicit multi-day action while Paused is still authoritative and
	# reanchors the visual endpoints, rather than sliding across skipped time.
	live.game_speed=0.0
	expect(await wait_owner_idle(live),"Owner boundary before calendar jump")
	var prior_day:int=live.ecology.tick/21600
	live.request_days(1)
	var until:=Time.get_ticks_msec()+90000
	while live.calendar_target>0 and Time.get_ticks_msec()<until:await create_timer(.05).timeout
	expect(live.calendar_target==0 and live.ecology.tick/21600>=prior_day+1,"Actual manual calendar advancement completes")
	await process_frame
	var final_count:=0
	for actor in live.actor_snapshots:
		if live.displays.has(actor.id):
			expect(live.displays[actor.id]==actor.render_position and live.display_tracks[actor.id].progress==1.0,"Final actual endpoint after explicit calendar discontinuity "+actor.id)
			final_count+=1
	expect(final_count>0,"Real calendar-final visible records")
	var after_calendar:String=live.ecology.state_hash()
	for i in range(5):await process_frame
	expect(live.ecology.state_hash()==after_calendar,"Continued pause after calendar leaves exact owner hash")
	print("LIVE_ANIMAL_RENDER_CLOCK ",JSON.stringify({"checks":checks,"failures":failures,"selected_model":selected_model,"selected_before_pause":selected,"frozen_near_clips":frozen_count,"stationary_locomotive_clips":stationary_count,"paused_tick":paused_tick,"paused_state_hash":hash_before,"after_calendar_state_hash":after_calendar,"resumed_actor":resumed,"calendar_final_displays":final_count,"calendar_final_day":live.ecology.tick/21600}))
	scene.queue_free();await process_frame
	quit(1 if failures else 0)
