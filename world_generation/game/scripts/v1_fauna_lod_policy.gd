extends RefCounted
## Pure visual LOD policy. Distance is metres relative to the currently
## published visual focus. Zoom is the actual camera distance parameter.
## Legacy charts keep their existing binary 230m rule; virtual V1 starts
## ordinary play in R1, switches to animated R0 only at close zoom, and
## uses ultra-small rest R2 when the camera backs out or the actor is far.
const NEAR_ENTER_ZOOM:=110.0
const NEAR_EXIT_ZOOM:=145.0
const NEAR_ENTER_DISTANCE:=65.0
const NEAR_EXIT_DISTANCE:=90.0
const MID_ENTER_ZOOM:=450.0
const MID_EXIT_ZOOM:=550.0
const MID_ENTER_DISTANCE:=380.0
const MID_EXIT_DISTANCE:=460.0

# Actual canonical selected R1 meshes for these five fauna have no skin.
# Their low-poly city rendering stays a static R1/R2 instance, rather than
# silently loading expensive R0. All other 30 V1 adult/juvenile roles have
# an audited skinned R1 (198–490 triangles).
const Roster=preload("res://game/scripts/v1_roster_policy.gd")
const STATIC_R1_ONLY := ["FAU-000061","FAU-000092","FAU-000093","FAU-000095","FAU-000116"]
static func static_only(model_id:String)->bool:
	return STATIC_R1_ONLY.has(model_id) or Roster.shared_revision(model_id) in [2,3,4,5,6]

static func choose(v1:bool,zoom:float,distance:float,previous:String="",compact:bool=false)->String:
	if not is_finite(distance) or distance<0.0:return "far"
	if not v1:return "near" if distance<230.0 else "far"
	if not is_finite(zoom) or zoom<=0.0:return "far"
	if compact:
		if previous=="near" and zoom<=105.0 and distance<=65.0:return "near"
		if zoom<=80.0 and distance<=45.0:return "near"
		if previous in ["near","mid"] and zoom<=320.0 and distance<=260.0:return "mid"
		if zoom<=240.0 and distance<=190.0:return "mid"
		return "far"
	# Hysteretic exits avoid repeatedly replacing rigs for small gestures.
	if previous=="near" and zoom<=NEAR_EXIT_ZOOM and distance<=NEAR_EXIT_DISTANCE:
		return "near"
	if zoom<=NEAR_ENTER_ZOOM and distance<=NEAR_ENTER_DISTANCE:
		return "near"
	if previous in ["near","mid"] and zoom<=MID_EXIT_ZOOM and distance<=MID_EXIT_DISTANCE:
		return "mid"
	if zoom<=MID_ENTER_ZOOM and distance<=MID_ENTER_DISTANCE:
		return "mid"
	return "far"
