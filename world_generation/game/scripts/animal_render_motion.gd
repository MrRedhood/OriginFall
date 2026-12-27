class_name OriginFallAnimalRenderMotion
extends RefCounted
## Bounded, render-only segment interpolation. Published local positions and
## authoritative tick intervals are the sole motion source. No extrapolation,
## invented gait speed, pathfinding, ecology mutation or global time changes.
const SETTLE_M:=.002
const MAX_RENDER_DT:=.1
const TURN_RADIANS_PER_S:=8.0 # visual turn smoothing, not a biological rate
const LOCOMOTION:=["walk","run","flee","swim","fly"]

static func initial(position:Vector3,bearing:float,tick:int)->Dictionary:
	return {"position":position,"start":position,"target":position,"progress":1.0,"tick":tick,"span":1,"bearing":wrapf(bearing,-PI,PI),"in_motion":false}

static func step(track:Dictionary,target:Vector3,bearing:float,tick:int,delta:float,game_speed:float,tick_seconds:float,paused:bool,action:String)->void:
	var previous:Vector3=track.position
	var former_target:Vector3=track.target
	# A new published endpoint starts at the current visual pose, never at
	# an invented older point. The tick span accounts for batched updates.
	if target.distance_squared_to(former_target)>SETTLE_M*SETTLE_M:
		track.start=previous
		track.target=target
		track.progress=0.0
		track.span=maxi(1,tick-int(track.tick))
	elif target!=former_target:
		track.target=target
	track.tick=tick
	# Finish authoritative scheduling independently; a paused display holds
	# its current pose even if a pending tick publishes a newer endpoint.
	if paused:
		track.in_motion=false
		return
	var dt:=clampf(delta,0.0,MAX_RENDER_DT) if is_finite(delta) else 0.0
	var speed:=maxf(game_speed,0.0) if is_finite(game_speed) else 0.0
	var segment_motion:bool=float(track.progress)<1.0 and track.start.distance_squared_to(track.target)>SETTLE_M*SETTLE_M
	var duration:=maxf(.001,tick_seconds*int(track.span))
	var progress:=clampf(float(track.progress)+dt*speed/duration,0.0,1.0)
	var position:Vector3=track.start.lerp(track.target,progress)
	# Snap only the final two millimetres, preventing infinite asymptotic
	# creeping and locomotion that forever plays in place.
	if position.distance_squared_to(track.target)<=SETTLE_M*SETTLE_M:
		position=track.target;progress=1.0
	track.position=position
	track.progress=progress
	track.in_motion=(segment_motion and dt>0.0 and speed>0.0) or position.distance_squared_to(previous)>SETTLE_M*SETTLE_M
	var heading:=wrapf(bearing,-PI,PI)
	if action in LOCOMOTION:
		var horizontal:=Vector2(float(track.target.x)-float(track.start.x),float(track.target.z)-float(track.start.z))
		if horizontal.length_squared()>SETTLE_M*SETTLE_M:
			# Presenter uses clockwise bearing from +Z toward +X.
			heading=atan2(horizontal.x,horizontal.y)
		else:heading=float(track.bearing)
	track.bearing=rotate_toward(float(track.bearing),heading,TURN_RADIANS_PER_S*dt)
