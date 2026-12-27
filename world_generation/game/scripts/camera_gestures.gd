extends RefCounted
## Observe all raw contacts before GUI dispatch, accept scene gestures only from
## unhandled events. Never owns camera, world, gameplay state or a scene node.
const TAP_SLOP:=12.0
const MIN_PINCH_SPAN:=8.0
const MAX_INDEX:=32
var raw:Dictionary={}
var accepted:Dictionary={}
var tap_index:=-1
var tap_origin:=Vector2.ZERO
var pan_started:=false
var prepared:Dictionary={}
var mouse_raw:=false
var mouse_active:=false
var mouse_origin:=Vector2.ZERO
var mouse_last:=Vector2.ZERO
var mouse_pan_started:=false

func reset(clear_raw:bool=false)->void:
	accepted.clear();tap_index=-1;pan_started=false;prepared.clear()
	mouse_active=false;mouse_pan_started=false
	if clear_raw:raw.clear();mouse_raw=false

func reconcile()->void:
	# Releases consumed by GUI never arrive at unhandled_input. Disarm after
	# dispatch (and before the next event), without synthesizing a tap.
	for index in accepted.keys():
		if not raw.has(index):
			accepted.erase(index);tap_index=-1;pan_started=not accepted.is_empty()
	if not mouse_raw:mouse_active=false

func observe(e:InputEvent)->void:
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	reconcile()
	prepared.clear()
	if e is InputEventScreenTouch:
		if e.index<0 or e.index>=MAX_INDEX:reset();return
		if not e.position.is_finite():raw.erase(e.index);reset();return
		if e.pressed and not e.canceled:
			if raw.has(e.index):accepted.erase(e.index);tap_index=-1
			raw[e.index]=e.position;mouse_active=false
			if raw.size()>1:tap_index=-1;pan_started=true
		else:
			raw.erase(e.index)
			if e.canceled:tap_index=-1
	elif e is InputEventScreenDrag:
		if not raw.has(e.index):return
		if not e.position.is_finite():reset();return
		raw[e.index]=e.position
		if not accepted.has(e.index):return
		var prior:Vector2=accepted[e.index]
		accepted[e.index]=e.position
		# GUI-consumed motion still advances the baseline, so eventual return
		# to uncovered viewport never applies a stale multi-frame jump.
		if tap_index==e.index and tap_origin.distance_to(e.position)>=TAP_SLOP:tap_index=-1
		if raw.size()!=accepted.size():tap_index=-1;pan_started=true;return
		var pan:=Vector2.ZERO
		var factor:=1.0
		if accepted.size()==1:
			if not pan_started:
				if tap_origin.distance_to(e.position)<TAP_SLOP:return
				pan_started=true;pan=e.position-tap_origin
			else:pan=e.position-prior
		elif accepted.size()==2:
			tap_index=-1;pan_started=true
			var other:=Vector2.ZERO
			for index in accepted:
				if index!=e.index:other=accepted[index];break
			pan=(e.position-prior)*.5
			var old_span:=other.distance_to(prior)
			var new_span:=other.distance_to(e.position)
			if old_span>=MIN_PINCH_SPAN and new_span>=MIN_PINCH_SPAN:factor=old_span/new_span
		else:tap_index=-1;pan_started=true;return
		prepared={"event":e.get_instance_id(),"pan":pan,"factor":clampf(factor,.2,5.0)}
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			mouse_raw=true;mouse_active=false
		else:mouse_raw=false
	elif e is InputEventMouseMotion and mouse_active:
		if not e.position.is_finite():mouse_active=false;return
		var prior:=mouse_last;mouse_last=e.position
		var pan:=Vector2.ZERO
		if not mouse_pan_started:
			if mouse_origin.distance_to(e.position)<TAP_SLOP:return
			mouse_pan_started=true;pan=e.position-mouse_origin
		else:pan=e.position-prior
		prepared={"event":e.get_instance_id(),"pan":pan,"factor":1.0}

func accept(e:InputEvent)->Dictionary:
	# Never route touch-generated emulated mouse through the 3D viewport.
	# Godot's UI still gets first opportunity to consume it normally.
	if e.device==InputEvent.DEVICE_ID_EMULATION:return {}
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled and raw.has(e.index):
			accepted[e.index]=e.position
			if raw.size()==1 and accepted.size()==1:
				tap_index=e.index;tap_origin=e.position;pan_started=false
			else:tap_index=-1;pan_started=true
			return {"consumed":true}
		if not e.pressed and accepted.has(e.index):
			var tap:bool=not e.canceled and tap_index==e.index and not pan_started and raw.is_empty() and tap_origin.distance_to(e.position)<TAP_SLOP
			accepted.erase(e.index);tap_index=-1;pan_started=not accepted.is_empty()
			return {"consumed":true,"tap":e.position} if tap else {"consumed":true}
		return {}
	if e is InputEventScreenDrag:
		if not accepted.has(e.index):return {}
		if prepared.get("event")==e.get_instance_id():return {"consumed":true,"pan":prepared.pan,"factor":prepared.factor}
		return {"consumed":true}
	if e is InputEventMagnifyGesture:
		if not raw.is_empty() or not is_finite(e.factor) or e.factor<=0:return {}
		mouse_active=false;tap_index=-1
		return {"consumed":true,"factor":clampf(1.0/e.factor,.2,5.0)}
	if e is InputEventMouse and not raw.is_empty():return {}
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			return {"consumed":true,"factor":.88 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.12} if e.pressed else {}
		if e.button_index!=MOUSE_BUTTON_LEFT:return {}
		if e.pressed and mouse_raw and e.position.is_finite():
			mouse_active=true;mouse_origin=e.position;mouse_last=e.position;mouse_pan_started=false
			return {"consumed":true}
		if not e.pressed and mouse_active:
			var tap:bool=not mouse_pan_started and mouse_origin.distance_to(e.position)<TAP_SLOP
			mouse_active=false
			return {"consumed":true,"tap":e.position} if tap else {"consumed":true}
	if e is InputEventMouseMotion and mouse_active:
		if prepared.get("event")==e.get_instance_id():return {"consumed":true,"pan":prepared.pan,"factor":1.0}
		return {"consumed":true}
	return {}
