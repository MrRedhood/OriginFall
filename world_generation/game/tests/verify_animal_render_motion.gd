extends SceneTree
const RenderMotion=preload("res://game/scripts/animal_render_motion.gd")
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
var checks:=0
var failures:=0
var player_rows:Array[Dictionary]=[]
func expect(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func motion_tests()->Dictionary:
	var dt:=.1
	var t:=RenderMotion.initial(Vector3.ZERO,PI,0)
	var destination:=Vector3(4,0,0)
	RenderMotion.step(t,destination,PI/2,1,dt,1,4,false,"walk")
	expect(absf(t.position.x-.1)<.0001 and t.in_motion,"Known one simulated tick interpolates over four seconds")
	expect(absf(angle_difference(PI,float(t.bearing)))<=RenderMotion.TURN_RADIANS_PER_S*dt+.0001,"Heading bounded by render delta")
	for i in range(39):RenderMotion.step(t,destination,PI/2,1,dt,1,4,false,"walk")
	expect(t.position==destination and t.progress==1.0,"Arrives exact with no extrapolation")
	RenderMotion.step(t,destination,PI/2,1,dt,1,4,false,"walk")
	expect(not t.in_motion and t.position==destination,"Stationary locomotive track settles")
	# Same time budget with smaller frames produces the same endpoint.
	var b:=RenderMotion.initial(Vector3.ZERO,PI,0)
	for i in range(80):RenderMotion.step(b,destination,PI/2,1,.05,1,4,false,"walk")
	expect(b.position==destination and b.progress==1.0,"Frame partition endpoint parity")
	# Pause halfway, publish a new actual target during the paused boundary,
	# then resume from exactly the held visual pose.
	var p:=RenderMotion.initial(Vector3.ZERO,PI,0)
	for i in range(10):RenderMotion.step(p,destination,PI/2,1,.1,1,4,false,"run")
	var frozen_position:Vector3=p.position
	var frozen_bearing:float=p.bearing
	var next:=Vector3(-2,0,3)
	RenderMotion.step(p,next,-.5,2,.5,0,4,true,"run")
	expect(p.position==frozen_position and p.bearing==frozen_bearing and not p.in_motion and p.target==next,"Pause holds position/heading despite new owner endpoint")
	for i in range(10):RenderMotion.step(p,next,-.5,2,.1,0,4,true,"run")
	expect(p.position==frozen_position and p.bearing==frozen_bearing,"Paused repeated frames exact")
	RenderMotion.step(p,next,-.5,2,.1,1,4,false,"run")
	expect(p.position.distance_to(frozen_position)>0 and p.position.distance_to(next)>0 and p.in_motion,"Resume follows new endpoint without teleport")
	# Speed changes alter only rate of the same segment; no restart.
	var speed_track:=RenderMotion.initial(Vector3.ZERO,0,0)
	RenderMotion.step(speed_track,Vector3(10,0,0),PI/2,1,.1,8,4,false,"walk")
	var old:=float(speed_track.progress)
	RenderMotion.step(speed_track,Vector3(10,0,0),PI/2,1,.1,1,4,false,"walk")
	expect(absf(float(speed_track.progress)-old-.025)<.0001,"User speed change preserves segment progress")
	var batch:=RenderMotion.initial(Vector3.ZERO,0,2)
	RenderMotion.step(batch,Vector3(12,0,0),PI/2,5,.1,8,4,false,"walk")
	expect(batch.span==3 and absf(batch.position.x-.8)<.0001,"Actual delivered three-tick span respected")
	# An excessive render delta cannot jump the segment in one frame.
	var hitch:=RenderMotion.initial(Vector3.ZERO,0,0)
	RenderMotion.step(hitch,Vector3(10,0,0),PI/2,1,5.0,1,4,false,"walk")
	expect(absf(hitch.position.x-.25)<.0001 and hitch.progress<1.0,"Bounded background-resume delta")
	var angle:=RenderMotion.initial(Vector3.ZERO,deg_to_rad(179),0)
	RenderMotion.step(angle,Vector3.ZERO,deg_to_rad(-179),1,.01,1,4,false,"idle")
	expect(absf(angle_difference(deg_to_rad(179),angle.bearing))<.04,"Shortest wrapped heading across ±180 degrees")
	var turn:=RenderMotion.initial(Vector3.ZERO,0,0)
	RenderMotion.step(turn,Vector3.ZERO,PI,1,.01,1,4,false,"idle")
	expect(absf(angle_difference(0,turn.bearing))<=.08+.0001,"No abrupt 180 degree turn")
	# Known synthetic endpoints, compare only CPU work on this Linux host.
	var tracks:Array[Dictionary]=[];var legacy:Array[Vector3]=[]
	for i in range(24):
		tracks.append(RenderMotion.initial(Vector3(i,0,0),0,0));legacy.append(Vector3(i,0,0))
	var frame_dt:=1.0/60.0
	var begin:=Time.get_ticks_usec()
	for frame in range(600):
		var tick:int=frame/30+1
		for i in range(24):
			var target:=Vector3(float(i)+tick*.5,0,float(tick)*.2)
			legacy[i]=legacy[i].lerp(target,clampf(frame_dt*7.0,0,1))
	var legacy_us:=Time.get_ticks_usec()-begin
	begin=Time.get_ticks_usec()
	for frame in range(600):
		var tick:int=frame/30+1
		for i in range(24):
			var target:=Vector3(float(i)+tick*.5,0,float(tick)*.2)
			RenderMotion.step(tracks[i],target,0,tick,frame_dt,8,4,false,"walk")
	var track_us:=Time.get_ticks_usec()-begin
	expect(tracks.size()==24 and tracks[0].position.is_finite(),"Bounded 24 actor render working set")
	return {"actors":24,"frames":600,"legacy_interpolation_us":legacy_us,"new_segment_heading_us":track_us,"legacy_us_per_frame":legacy_us/600.0,"new_us_per_frame":track_us/600.0,"hardware":OS.get_name(),"scope":"Render math only; not physical Android FPS or real animal gait speed"}
func measured_player(p,id:String,desired:String,snap:Dictionary)->void:
	var key:String=snap.id
	expect(p.show_entity(snap,Vector3.ZERO,.4,desired),"Actual imported visual "+id+" "+p.get_last_error())
	var state:Dictionary=p._entities.get(key,{})
	if state.is_empty():return
	var player:=state.animation as AnimationPlayer
	var before:Dictionary=p.get_entity_visual_state(key)
	expect(player!=null and before.playback_speed==1.0 and before.observed_action==desired,"Original clip starts normally "+id)
	if player==null:return
	await create_timer(.12).timeout
	var at:float=player.current_animation_position
	expect(at>0.0,"Real animation process progressed "+id)
	snap.visual_paused=true
	expect(p.show_entity(snap,Vector3.ZERO,.4,desired),"Explicit paused display "+id)
	var paused:Dictionary=p.get_entity_visual_state(key)
	expect(paused.visual_paused and paused.playback_speed==0.0 and paused.clip==before.clip and p._entities[key].animation==player,"Pause preserves player and native/authored clip "+id)
	var held:float=player.current_animation_position
	await create_timer(.16).timeout
	expect(absf(player.current_animation_position-held)<.00001,"Actual automatic playhead froze "+id)
	snap.visual_paused=false;snap.visual_in_motion=true
	expect(p.show_entity(snap,Vector3.ZERO,.4,desired),"Resume actual visual "+id)
	expect(p.get_entity_visual_state(key).playback_speed==1.0 and absf(player.current_animation_position-held)<.00001,"Resume same clip/time without restart "+id)
	await create_timer(.12).timeout
	var resumed:float=player.current_animation_position
	expect(absf(resumed-held)>.001,"Actual automatic playhead resumed "+id)
	snap.visual_in_motion=false
	expect(p.show_entity(snap,Vector3.ZERO,.4,desired),"Stationary actual locomotion "+id)
	var stationary:Dictionary=p.get_entity_visual_state(key)
	var stationary_position:float=player.current_animation_position
	expect(not stationary.visual_paused and stationary.playback_speed==0.0 and stationary.observed_action==desired and stationary.clip==before.clip,"Stationary keeps exact observed/visual action "+id)
	await create_timer(.15).timeout
	expect(absf(player.current_animation_position-stationary_position)<.00001,"Stationary condition froze real locomotion "+id)
	player_rows.append({"id":id,"observed_action":desired,"clip":before.clip,"source":before.source,"before_pause":at,"paused_position":held,"after_resume":resumed,"stationary_position":stationary_position,"final_position":player.current_animation_position})
	p.remove_entity(key);await process_frame
func run()->void:
	Engine.max_fps=60
	var perf:=motion_tests()
	var p=Presenter.new();p.max_entities=4;p.max_near=2;root.add_child(p)
	await measured_player(p,"FAU-000029","walk",{"id":"boar","species_id":"FAU-000029","action_sequence":"walk","visual_paused":false,"visual_in_motion":true})
	await measured_player(p,"FAU-000035","walk",{"id":"croc","species_id":"FAU-000035","taxon_model_id":"FAU-000035","visual_water_depth_m":4.0,"action_sequence":"walk","visual_paused":false,"visual_in_motion":true})
	await measured_player(p,"FAU-000081","swim",{"id":"dolphin","species_id":"FAU-000081","taxon_model_id":"FAU-000081","visual_water_depth_m":20.0,"action_sequence":"swim","visual_paused":false,"visual_in_motion":true})
	await measured_player(p,"FAU-000003","run",{"id":"lion","species_id":"FAU-000003","action_sequence":"run","visual_paused":false,"visual_in_motion":true})
	await measured_player(p,"FAU-000060","fly",{"id":"owl","species_id":"FAU-000060","action_sequence":"fly","visual_paused":false,"visual_in_motion":true})
	# Non-locomotive idle is still alive during an ordinary stationary
	# unpaused moment; explicit pause freezes it just like every other clip.
	var idle={"id":"idle","species_id":"FAU-000029","action_sequence":"idle","visual_in_motion":false}
	expect(p.show_entity(idle,Vector3.ZERO,0,"idle"),"Actual stationary idle")
	var ip:AnimationPlayer=p._entities.idle.animation
	expect(p.get_entity_visual_state("idle").playback_speed==1.0,"Stationary non-locomotion still plays")
	await create_timer(.1).timeout
	var idle_pos:float=ip.current_animation_position
	idle.visual_paused=true
	p.show_entity(idle,Vector3.ZERO,0,"idle")
	await create_timer(.1).timeout
	expect(absf(ip.current_animation_position-idle_pos)<.00001,"Explicit pause also freezes idle")
	p.remove_entity("idle")
	# Unsupported locomotion fallback remains the originally documented idle
	# rather than artificially stopping a non-locomotive standstill clip.
	var fallback={"id":"fallback","species_id":"FAU-000029","visual_in_motion":false}
	expect(p.show_entity(fallback,Vector3.ZERO,0,"swim"),"Unsupported action retains existing fallback")
	var fi:Dictionary=p.get_entity_visual_state("fallback")
	expect(fi.observed_action=="swim" and fi.resolved!="swim" and fi.playback_speed==1.0,"Fallback contract unchanged")
	p.remove_entity("fallback")
	# New one-shot attack retains playhead on pause; default direct calls and
	# static distance LOD still follow original API expectations.
	var attack={"id":"attack","species_id":"FAU-000029","action_sequence":123}
	expect(p.show_entity(attack,Vector3.ZERO,0,"attack"),"Actual one-shot attack")
	var ap:AnimationPlayer=p._entities.attack.animation
	await create_timer(.12).timeout
	var impact:float=ap.current_animation_position
	attack.visual_paused=true;p.show_entity(attack,Vector3.ZERO,0,"attack")
	await create_timer(.12).timeout
	expect(absf(ap.current_animation_position-impact)<.00001,"Paused one-shot holds its actual pose")
	attack.visual_paused=false;p.show_entity(attack,Vector3.ZERO,0,"attack")
	expect(absf(ap.current_animation_position-impact)<.00001 and p.get_entity_visual_state("attack").playback_speed==1.0,"Resume same one-shot sequence without restart")
	p.remove_entity("attack")
	expect(p.show_entity({"id":"original_api","species_id":"FAU-000029"},Vector3.ZERO,0,"walk") and p.get_entity_visual_state("original_api").playback_speed==1.0,"Standalone calls without flags preserve existing rate")
	p.remove_entity("original_api")
	expect(p.show_entity({"id":"far","species_id":"FAU-000029","visual_detail":"far","visual_paused":true},Vector3.ZERO,0,"walk"),"Actual far static LOD")
	var far:Dictionary=p.get_entity_visual_state("far")
	expect(not far.near and far.source=="static_distance_lod" and far.playback_speed==0.0,"Far still no active animation player")
	p.remove_entity("far")
	print("ANIMAL_RENDER_MOTION_QA ",JSON.stringify({"checks":checks,"failures":failures,"actual_player_rows":player_rows,"render_math_benchmark":perf}))
	p.queue_free();await process_frame
	quit(1 if failures else 0)
