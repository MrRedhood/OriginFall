extends RefCounted
## Presentation only. Reuses camera-local sample and solar calculation.
## No state stored in world saves; no extra sampling or simulation work.
const WEATHER_SHADER=preload("res://weather_particles.gdshader")
const MAX_PARTICLES:=420
var particles:MultiMeshInstance3D
var particle_material:ShaderMaterial

func bind_camera(camera:Camera3D)->void:
	if particles!=null:return
	particles=MultiMeshInstance3D.new()
	particles.name="LocalPrecipitation"
	particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mesh:=QuadMesh.new()
	mesh.size=Vector2.ONE
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=mesh
	batch.instance_count=MAX_PARTICLES
	# The shader relocates each quad in the camera-local volume.
	batch.custom_aabb=AABB(Vector3(-36,-21,-61),Vector3(72,42,42))
	var rng:=RandomNumberGenerator.new()
	rng.seed=92371 # no world RNG or process-wide random state
	for i in MAX_PARTICLES:
		batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	batch.visible_instance_count=0
	particles.multimesh=batch
	particle_material=ShaderMaterial.new()
	particle_material.shader=WEATHER_SHADER
	particles.material_override=particle_material
	camera.add_child(particles)
	particles.hide()

func reset(env:Environment,water:ShaderMaterial)->void:
	env.fog_enabled=false
	env.volumetric_fog_enabled=false
	env.glow_enabled=false
	env.adjustment_enabled=false
	if particles!=null:
		particles.hide()
		particles.multimesh.visible_instance_count=0
	water.set_shader_parameter("sky_reflection_strength",0.0)
	water.set_shader_parameter("sun_glint_strength",0.0)

func apply(profile:String,env:Environment,camera:Camera3D,water:ShaderMaterial,sky:Dictionary,climate:Dictionary)->void:
	# Performance is the original static presentation. Explicit off immediately
	# on camera jump/quality change, so stale weather cannot persist.
	if profile=="low" or sky.is_empty():
		reset(env,water)
		return
	var weather:Dictionary=sky.weather
	var cloud:float=weather.cloud
	var precipitation:float=weather.precipitation_mm_day
	var storm:bool=weather.storm
	var snow:bool=weather.snowy
	var daylight:=smoothstep(-0.14,0.18,float(sky.direction.y))
	var high:=profile=="high"
	# Exponential atmospheric distance fog; not froxel volumetric fog.
	# Thin clear-weather depth cue and naturally stronger storm visibility loss.
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_EXPONENTIAL
	env.fog_density=(0.00018+cloud*0.00045+smoothstep(0.1,18.0,precipitation)*0.00055+(0.00075 if storm else 0.0))
	env.fog_light_color=sky.sky
	env.fog_light_energy=1.0
	env.fog_sun_scatter=0.08*daylight*(1.0-cloud)
	env.fog_sky_affect=0.0
	env.fog_height_density=0.0
	env.volumetric_fog_enabled=false
	# Actual built-in supported Godot 4.8 Compatibility post-processing.
	# Preserve dark night and avoid strong global brightening of the image.
	env.adjustment_enabled=true
	env.adjustment_brightness=lerpf(1.08,1.0,daylight)
	env.adjustment_contrast=lerpf(1.025,1.04,daylight)
	env.adjustment_saturation=lerpf(0.91,1.06,daylight)*(1.0-cloud*0.12)
	env.glow_enabled=high
	env.glow_intensity=0.32
	env.glow_bloom=0.0
	env.glow_hdr_threshold=0.78
	env.glow_hdr_scale=1.5
	env.glow_hdr_luminance_cap=3.0
	# Analytic sky reflection and reflected sunlight. Not a planar geometry
	# reflection, screen-space reflection, or cubemap capture.
	water.set_shader_parameter("sky_reflection_strength",0.62 if high else 0.42)
	water.set_shader_parameter("sky_reflection_color",sky.sky)
	water.set_shader_parameter("sky_reflection_horizon",sky.sky.lerp(sky.ambient_color,0.33*daylight))
	water.set_shader_parameter("sun_reflection_direction",sky.direction)
	water.set_shader_parameter("sun_reflection_color",sky.sun_color)
	water.set_shader_parameter("sun_glint_strength",float(sky.sun_energy)*(0.68 if high else 0.24))
	if precipitation<0.1:
		if particles!=null:
			particles.hide()
			particles.multimesh.visible_instance_count=0
		return
	bind_camera(camera)
	var rate:=smoothstep(0.1,18.0,precipitation)
	var maximum:=MAX_PARTICLES if high else 210
	particles.multimesh.visible_instance_count=roundi(lerpf(float(maximum)*0.28,float(maximum),rate))
	var bearing_raw:Variant=climate.get("wind_bearing_rad",0.0)
	var bearing:float=float(bearing_raw) if (bearing_raw is float or bearing_raw is int) and is_finite(float(bearing_raw)) else 0.0
	var wind:float=clampf(float(weather.wind_m_s),0.0,30.0)
	var world_drift:=Vector3(sin(bearing)*wind*0.55,-3.0 if snow else -15.0,-cos(bearing)*wind*0.55)
	var camera_drift:=camera.global_transform.basis.inverse()*world_drift
	particle_material.set_shader_parameter("drift",camera_drift)
	particle_material.set_shader_parameter("snow",snow)
	particle_material.set_shader_parameter("strength",lerpf(0.38,1.0,rate))
	particle_material.set_shader_parameter("luminance",lerpf(0.30,0.86,daylight))
	particles.show()
