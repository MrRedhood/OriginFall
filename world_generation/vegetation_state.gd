class_name OriginFallVegetationState
extends RefCounted
## Sparse visual journal. Authoritative ecology/stock owner must accept yield,
## removal and regrowth before calling transition_accepted.
const SCHEMA := 1
const MAX_CHANGED := 200000
const FALL_SECONDS := 4.5
const BINDINGS := "res://data/vegetation_motion_bindings.json"
var bindings: Dictionary = {}
var changes: Dictionary = {}
var world_seed: int
func _init(seed: int = 0) -> void:
	world_seed = seed
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(BINDINGS))
	if parsed is Dictionary: bindings = parsed

func stable_phase(id: String) -> float:
	# Stable across process, camera, and chunk changes; independent of call order.
	return float(posmod(id.hash(), 65521))/65521.0

func state(id: String) -> Dictionary:
	return changes.get(id, {"state":"mature"}).duplicate(true)

func transition_accepted(id: String, asset: String, action: String, now: float, bearing: float = 0.0) -> bool:
	if id.is_empty() or id.length()>160 or (id.begins_with("PLANT:") and not id.begins_with("PLANT:"+str(world_seed)+":")) or not bindings.has(asset) or not is_finite(now) or now<0.0 or not is_finite(bearing):return false
	var current: Dictionary=changes.get(id,{})
	if not current.is_empty() and (current.asset!=asset or now<float(current.time)):return false
	var prior: String=current.get("state","mature")
	if prior=="falling":prior="felled" if now>=float(current.time)+FALL_SECONDS else prior
	var next: String
	match action:
		"fell":
			if not bindings[asset].can_fell or prior not in ["mature","harvested","dead"]:return false
			next="falling"
		"harvest":
			if prior not in ["mature","flowering","vegetative"]:return false
			next="harvested"
		"remove":
			if prior in ["falling","removed"]:return false
			next="removed"
		"dead":
			if prior in ["falling","felled","removed","dead"]:return false
			next="dead"
		"seedling":
			if prior not in ["removed","felled","harvested","dead"]:return false
			next="seedling"
		"mature":
			if prior not in ["seedling","harvested","vegetative","flowering","stressed"]:return false
			next="mature"
		"vegetative","flowering","stressed":
			if action not in bindings[asset].states or prior in ["falling","felled","removed","dead"]:return false
			next=action
		_:return false
	if not changes.has(id) and changes.size()>=MAX_CHANGED:return false
	changes[id]={"asset":asset,"state":next,"time":now,"bearing":fposmod(bearing,TAU)}
	return true

func visual(id: String, asset: String, now: float, lod: String="R1") -> Dictionary:
	var row: Dictionary=changes.get(id,{})
	var current: String=row.get("state","mature")
	if not row.is_empty() and row.asset!=asset:return {"visible":false,"state":"identity_mismatch"}
	var out: Dictionary={"visible":true,"state":current,"mesh":asset+"_"+lod,"fall_angle":0.0,"fall_axis":Vector3.RIGHT}
	if current=="removed":out.visible=false
	elif current=="falling":
		var progress:=clampf((now-float(row.time))/FALL_SECONDS,0.0,1.0)
		var bearing:=float(row.bearing)
		out.fall_axis=Vector3(-cos(bearing),0,-sin(bearing))
		out.fall_angle=PI*0.5*smoothstep(0.0,1.0,progress)
		# Keep fallen trunk/canopy at ground for visible post-cut state until accepted removal.
		out.mesh=asset+"_R1"
		if progress>=1.0:out.state="felled"
	elif current in ["felled"]:out.visible=false
	elif current!="mature":out.mesh=asset+"_"+current
	return out

func should_render(entity_id: String, asset: String, now: float) -> bool:
	return visual(entity_id,asset,now).visible

func harvest(entity_id: String,asset:String,now:float,accepted:bool,full_remove:bool=false,bearing:float=0.0)->bool:
	if not accepted or not bindings.has(asset):return false
	var action:="harvest"
	if full_remove:action="fell" if bindings[asset].can_fell else "remove"
	return transition_accepted(entity_id,asset,action,now,bearing)

func apply_visual(instance: Transform3D, v: Dictionary) -> Transform3D:
	if not v.get("visible",false):return Transform3D(Basis().scaled(Vector3.ZERO),instance.origin)
	var angle: float=v.get("fall_angle",0.0)
	if angle==0.0:return instance
	return Transform3D(Basis(v.fall_axis,angle)*instance.basis,instance.origin)

func snapshot() -> Dictionary:
	return {"schema":SCHEMA,"world_seed":str(world_seed),"changes":changes.duplicate(true)}

func restore(data: Dictionary) -> bool:
	if data.get("schema")!=SCHEMA or data.get("world_seed")!=str(world_seed) or not data.get("changes") is Dictionary:return false
	var incoming: Dictionary=data.changes
	if incoming.size()>MAX_CHANGED:return false
	for id in incoming:
		if not id is String or id.is_empty() or id.length()>160 or (id.begins_with("PLANT:") and not id.begins_with("PLANT:"+str(world_seed)+":")):return false
		var row = incoming[id]
		if not row is Dictionary or not bindings.has(row.get("asset")):return false
		if not row.get("state") in ["mature","seedling","harvested","dead","removed","falling","felled","vegetative","flowering","stressed"]:return false
		if row.state in ["falling","felled"] and not bindings[row.asset].can_fell:return false
		if row.state in ["vegetative","flowering","stressed"] and row.state not in bindings[row.asset].states:return false
		if typeof(row.get("time")) not in [TYPE_INT,TYPE_FLOAT] or typeof(row.get("bearing")) not in [TYPE_INT,TYPE_FLOAT]:return false
		if not is_finite(float(row.time)) or float(row.time)<0 or not is_finite(float(row.bearing)):return false
	changes=incoming.duplicate(true)
	return true
