extends RefCounted
## Rendering-only settings. No world time, simulation budget, ecology, inventory,
## seed or save changes. Quality is explicitly chosen by the player.
const SCHEMA:=1
const AUTO_SCHEMA:=2
const DEFAULT_PROFILE:="balanced"
const PROFILE_ORDER:=["low","balanced","high"]
const FPS_CAPS:=[35,45,60,90,120]
const QUALITY:={
	"low":{"label":"Performance","scale":0.70,"camera_far":1500.0,"animal_near":4,"description":"Reduced 3D resolution, lightweight terrain texture, fewer detailed animal rigs and selected distant flora meshes."},
	"balanced":{"label":"Balanced","scale":0.85,"camera_far":2050.0,"animal_near":8,"description":"Balanced resolution, layered terrain, nearby animals, depth fog, weather and sky reflection."},
	"high":{"label":"Detail","scale":1.0,"camera_far":2500.0,"animal_near":12,"description":"Native resolution, finer nearby dry terrain, detailed life, depth fog, weather, sky reflection and highlight bloom."}
}

static func default_preferences()->Dictionary:
	# Fresh low-end Android installations are adaptive. Existing schema-one
	# manual preferences and desktop defaults retain their explicit choice.
	if OS.get_name()=="Android":return {"schema":AUTO_SCHEMA,"profile":DEFAULT_PROFILE,"fps_cap":60,"auto_quality":true}
	return {"schema":SCHEMA,"profile":DEFAULT_PROFILE,"fps_cap":60}

static func is_valid(raw:Variant)->bool:
	if not raw is Dictionary:return false
	var value:Variant=raw.get("fps_cap")
	var schema:Variant=raw.get("schema")
	if not ((schema is int or schema is float) and (schema==SCHEMA or schema==AUTO_SCHEMA) and raw.get("profile") is String and QUALITY.has(raw.profile) and (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and int(value) in FPS_CAPS):return false
	return (raw.size()==3 and schema==SCHEMA) or (raw.size()==4 and schema==AUTO_SCHEMA and raw.get("auto_quality") is bool)

static func normalize(raw:Variant)->Dictionary:
	if not is_valid(raw):return default_preferences()
	var result:Dictionary={"schema":int(raw.schema),"profile":str(raw.profile),"fps_cap":int(raw.fps_cap)}
	if int(raw.schema)==AUTO_SCHEMA:result["auto_quality"]=raw.auto_quality
	return result

static func automatic(raw:Variant)->bool:
	return is_valid(raw) and int(raw.schema)==AUTO_SCHEMA and raw.get("auto_quality",false)==true

static func with_auto(raw:Variant,enabled:bool)->Dictionary:
	var result:=normalize(raw)
	result.schema=AUTO_SCHEMA;result["auto_quality"]=enabled
	return result

static func describe(id:String)->Dictionary:
	return QUALITY.get(id,QUALITY[DEFAULT_PROFILE]).duplicate(true)

static func apply_preferences(raw:Variant, viewport:Viewport=null, camera:Camera3D=null, animal_presenter:Object=null)->Dictionary:
	if not is_valid(raw):return {"ok":false,"reason":"Invalid graphics preference"}
	var profile:Dictionary=QUALITY[raw.profile]
	var expected_fps:int=int(raw.fps_cap)
	# Only these presentational knobs. Engine.time_scale and world simulation
	# scheduler must remain untouched even if the target FPS is not achieved.
	Engine.max_fps=expected_fps
	var applied:= {"ok":true,"profile":str(raw.profile),"fps_cap":Engine.max_fps,"requested_3d_scale":float(profile.scale),"camera_far":float(profile.camera_far),"near_animal_limit":int(profile.animal_near),"viewport_applied":false,"camera_applied":false,"animal_applied":false}
	if is_instance_valid(viewport):
		viewport.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
		viewport.scaling_3d_scale=float(profile.scale)
		applied.viewport_applied=is_equal_approx(viewport.scaling_3d_scale,float(profile.scale))
	if is_instance_valid(camera):
		camera.far=float(profile.camera_far)
		applied.camera_applied=is_equal_approx(camera.far,float(profile.camera_far))
	if is_instance_valid(animal_presenter) and animal_presenter.has_method("set_detail_limit"):
		animal_presenter.call("set_detail_limit",int(profile.animal_near))
		applied.animal_applied=true
	return applied
