extends RefCounted
## Presentation of one actual completed-day native chunk weather receipt.
## No independent climate samples, weather simulation, snow inference or sun clock.
const Effects=preload("res://game/scripts/world_effects.gd")
const CLEAR_SKY:=Color("#23313a")
const CLEAR_AMBIENT:=Color("#e3edf3")
const CLEAR_ENERGY:=0.8
const CLEAR_DIRECT:=1.0
const MAX_RAIN_VIEW:=450.0
const MAX_PARTICLES:=420
var environment:Environment
var directional:DirectionalLight3D
var camera:Camera3D
var effects:=Effects.new()
var receipt:Dictionary={}
var query_key:Array=[]
var applied_key:Array=[]
var description:="Native weather unavailable."
var receipt_description:=""
var apply_count:=0

func bind(env:Environment,light:DirectionalLight3D,view:Camera3D)->void:
	environment=env;directional=light;camera=view
	reset()

func reset()->void:
	receipt.clear();query_key.clear();applied_key.clear();receipt_description=""
	description="Native weather unavailable."
	_apply({},"low",false)

static func _integer(value:Variant,lo:int,hi:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and floorf(float(value))==float(value) and value>=lo and value<=hi

static func valid_receipt(value:Dictionary,world:String,day:int,chunk:Vector2i)->bool:
	if not (value.get("ok")==true and value.get("schema")==1 and value.get("world_key")==world and value.get("day")==day and value.get("x")==chunk.x and value.get("y")==chunk.y and _integer(value.get("temperature_deci_c"),-750,650) and _integer(value.get("rainfall_mm"),0,80) and _integer(value.get("wind_kmh"),3,95) and value.get("drought") is bool and value.get("storm") is bool and _integer(value.get("heat_exposure"),0,100) and _integer(value.get("cold_exposure"),0,100)):
		return false
	# Native model semantics: drought has zero rainfall, and a storm's
	# daily rainfall is positive. Reject contradictory observer responses.
	return not (value.drought and (value.rainfall_mm!=0 or value.storm)) and not (value.storm and value.rainfall_mm==0)


## The provider must return an exact completed-day native receipt. An unavailable
## response is not a clear-weather observation and is not repeatedly polled.
func service(provider:Callable,world:String,day:int,chunk:Vector2i,ready:bool,shown:bool,profile:String,display_day:int=-1,source_key:String="")->bool:
	var before:=description
	if not ready or not shown or world.is_empty() or day<0:
		# The actual local scene retains its last completed citizen/terrain
		# page while native work is pending. Preserve only the exact same
		# displayed-day/chunk weather shading; never flash unrelated clear
		# lighting or label old weather as current. No particles during work.
		var display:=day if display_day<0 else display_day
		var keep:bool=not receipt.is_empty() and receipt.get("world_key")==world and receipt.get("day")==display and display<=day and receipt.get("x")==chunk.x and receipt.get("y")==chunk.y and query_key.size()==4 and query_key[3]==source_key
		if keep:
			description=receipt_description
			if not ready:description+="\nDisplayed completed day only; weather updates wait for the local view."
			_apply_if_changed(receipt,profile,shown,false)
		else:
			description="Native weather waits for the completed-day local view." if not world.is_empty() else "Native weather unavailable."
			_apply_if_changed({},profile,shown,false)
		return before!=description
	var key:Array=[world,day,chunk,source_key]
	if key!=query_key:
		query_key=key
		var candidate:Variant=provider.call(chunk) if provider.is_valid() else null
		receipt=candidate.duplicate(true) if candidate is Dictionary and valid_receipt(candidate,world,day,chunk) else {}
		if receipt.is_empty():receipt_description="Native weather unavailable for chunk (%d, %d), day %d. No weather is inferred."%[chunk.x,chunk.y,day]
		else:
			var conditions:Array[String]=[]
			if receipt.storm:conditions.append("Storm")
			if receipt.drought:conditions.append("Drought")
			if conditions.is_empty():conditions.append("Rainfall" if int(receipt.rainfall_mm)>0 else "No recorded rainfall")
			receipt_description="%s · %.1f°C · %d mm rainfall · %d km/h wind\nNative chunk (%d, %d), completed day %d. Heat exposure %d/100 · cold exposure %d/100. Native daily model, not a spherical forecast. No snow phase, wind direction or hourly forecast."%[" / ".join(conditions),float(receipt.temperature_deci_c)*0.1,int(receipt.rainfall_mm),int(receipt.wind_kmh),chunk.x,chunk.y,day,int(receipt.heat_exposure),int(receipt.cold_exposure)]
	description=receipt_description
	_apply_if_changed(receipt,profile,true)
	return before!=description

func _volume_scale()->Vector3:
	# Orthographic native camera uses vertical view size. Keep the existing
	# depth range in front of the ground, but cover the mobile viewport's
	# actual width/height (with shader's gentle volume-edge fade).
	var viewport_size:=camera.get_viewport().get_visible_rect().size
	var aspect:=clampf(viewport_size.x/maxf(viewport_size.y,1.0),1.0,3.0)
	return Vector3(maxf(.04,camera.size*aspect/65.0),maxf(.04,camera.size/37.0),maxf(.04,camera.size/60.0))

func _apply_if_changed(weather:Dictionary,profile:String,shown:bool,particles_allowed:bool=true)->void:
	if not is_instance_valid(camera):return
	# No per-frame shader writes during paused motionless gameplay. Camera
	# orientation is currently fixed; its transform basis only affects rain drift.
	var show_particles:=shown and particles_allowed and camera.size<=MAX_RAIN_VIEW and int(weather.get("rainfall_mm",0))>0 and profile in ["balanced","high"]
	var zoom_scale:=_volume_scale() if show_particles else Vector3.ZERO
	var key:Array=[weather.get("world_key"),weather.get("day"),weather.get("x"),weather.get("y"),weather.get("rainfall_mm"),weather.get("storm"),profile,shown,show_particles,zoom_scale,camera.basis if show_particles else Basis.IDENTITY]
	if key==applied_key:return
	applied_key=key
	_apply(weather,profile,show_particles,shown)

func _apply(weather:Dictionary,profile:String,show_particles:bool,shown:bool=true)->void:
	if not is_instance_valid(environment) or not is_instance_valid(directional) or not is_instance_valid(camera):return
	apply_count+=1
	var rain:=float(weather.get("rainfall_mm",0))
	var storm:bool=weather.get("storm",false)==true
	var rate:=smoothstep(0.0,18.0,rain)
	var shade:=maxf(rate*.66,.92 if storm else 0.0)
	# Light levels are explicitly optical response to a daily rainfall/storm
	# receipt, not a claim of exact cloud coverage, solar angle or time of day.
	environment.background_color=CLEAR_SKY.lerp(Color("#536773"),shade)
	environment.ambient_light_color=CLEAR_AMBIENT.lerp(Color("#c4d3df"),shade*.75)
	environment.ambient_light_energy=lerpf(CLEAR_ENERGY,.62,shade)
	directional.light_energy=lerpf(CLEAR_DIRECT,.42,shade)
	environment.fog_enabled=shown and (rain>0 or storm) and profile in ["balanced","high"]
	environment.volumetric_fog_enabled=false
	if environment.fog_enabled:
		environment.fog_mode=Environment.FOG_MODE_EXPONENTIAL
		environment.fog_density=0.00010+rate*.00035+(.00050 if storm else 0.0)
		environment.fog_light_color=Color("#909fa8") if storm else Color("#a5b5bd")
		environment.fog_light_energy=.7;environment.fog_sun_scatter=0.0;environment.fog_sky_affect=0.0;environment.fog_height_density=0.0
	if rain<=0 or not show_particles or profile not in ["balanced","high"]:
		if is_instance_valid(effects.particles):
			effects.particles.hide();effects.particles.multimesh.visible_instance_count=0
		return
	effects.bind_camera(camera)
	# Existing 420-quad shader. Camera-local screen-relative scale prevents a
	# 60m particle volume falling behind the close camera's actual geometry.
	effects.particles.scale=_volume_scale()
	var maximum:=MAX_PARTICLES if profile=="high" else 210
	effects.particles.multimesh.visible_instance_count=roundi(lerpf(maximum*.28,float(maximum),rate))
	# No wind vector in native model. Vertical rain only; do not invent bearing.
	effects.particle_material.set_shader_parameter("drift",camera.global_transform.basis.inverse()*Vector3(0,-15.0,0))
	effects.particle_material.set_shader_parameter("snow",false)
	effects.particle_material.set_shader_parameter("strength",lerpf(.38,1.0,rate))
	effects.particle_material.set_shader_parameter("luminance",lerpf(.80,.52,shade))
	effects.particles.show()
