extends SceneTree
const World=preload("res://planet_world.gd")
const Solar=preload("res://game/scripts/solar_presentation.gd")
const Effects=preload("res://game/scripts/world_effects.gd")
const Preview=preload("res://planet_preview.gd")
var checks:=0
var failures:=0
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(message)
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var world:=World.new()
	if not world.load_atlas():
		push_error("reference planet unavailable")
		quit(1);return
	var preview=Preview.new()
	# Do not add preview to tree or start generator. Use its actual water
	# material, profile switching and effects helper, with a bounded camera.
	preview.world=world
	preview._configure_water_materials()
	preview.sky_environment=Environment.new()
	preview.camera=Camera3D.new()
	root.add_child(preview.camera)
	preview.camera.position=Vector3(0,80,90)
	preview.camera.look_at(Vector3.ZERO)
	var env:Environment=preview.sky_environment
	var water:ShaderMaterial=preview.animated_water_material
	var fx=preview.world_effects
	var initial_hash:=world.atlas_hash()
	var env_hash:=world.environment_hash()
	var fixtures:Dictionary={}
	# Find actual modeled clear/rain/snow/storm, plus a dry place with
	# standing snow (not active falling snow).
	for i in range(0,world.environment.provinces.size(),17):
		var coord:=world.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var sample:=world.sample(coord[0],coord[1],180)
		var weather:=Solar.weather(sample.climate)
		var kind:String=weather.kind
		if kind in ["clear","rain","snow","storm","snowstorm","snow_cover"] and not fixtures.has(kind):
			fixtures[kind]={"coord":coord,"sample":sample}
		if fixtures.has("clear") and fixtures.has("rain") and fixtures.has("snow") and fixtures.has("storm") and fixtures.has("snow_cover"):break
	ck(fixtures.has("clear") and fixtures.has("rain") and fixtures.has("snow") and fixtures.has("storm") and fixtures.has("snow_cover"),"actual weather coverage")
	for kind in fixtures:
		var coord:Array=fixtures[kind].coord
		var sample:Dictionary=fixtures[kind].sample
		var climate:Dictionary=sample.climate
		var tick:=int(fposmod(-coord[1]/TAU,1.0)*Solar.DAY_TICKS)
		# Tick zero climate sample reused exactly; solar day/hour affects
		# luminance, not the already sampled climate or authoritative state.
		var sky:=Solar.state(coord[0],coord[1],tick,climate)
		var active:bool=climate.precipitation_mm_day>=0.1
		preview.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":35})
		fx.apply("low",env,preview.camera,water,sky,climate)
		ck(not env.fog_enabled and not env.glow_enabled and not env.adjustment_enabled and not env.volumetric_fog_enabled,"low effects disabled "+kind)
		ck(water.get_shader_parameter("sky_reflection_strength")==0.0,"low reflection disabled")
		ck(fx.particles==null or not fx.particles.visible,"low no visible particles")
		for profile in ["balanced","high"]:
			preview.set_graphics_preferences({"schema":1,"profile":profile,"fps_cap":60})
			fx.apply(profile,env,preview.camera,water,sky,climate)
			ck(env.fog_enabled and env.fog_mode==Environment.FOG_MODE_EXPONENTIAL and env.fog_density<0.003,"bounded depth fog "+kind)
			ck(not env.volumetric_fog_enabled,"no unsupported volumetric flag")
			ck(env.adjustment_enabled and env.adjustment_saturation>0.7,"actual grading")
			ck(env.glow_enabled==(profile=="high"),"actual native glow only detail")
			ck(water.get_shader_parameter("sky_reflection_strength")>0.0 and water.get_shader_parameter("sky_reflection_color")==sky.sky,"actual reflected sky color")
			ck((fx.particles!=null and fx.particles.visible)==active,"actual precipitating condition "+kind)
			if active:
				ck(fx.particles.get_parent()==preview.camera and preview.camera.get_child_count()==1,"exact single camera-local draw batch")
				ck(fx.particles.multimesh.visible_instance_count>0 and fx.particles.multimesh.visible_instance_count<=(420 if profile=="high" else 210),"bounded instances")
				ck(fx.particle_material.get_shader_parameter("snow")==sky.weather.snowy,"separate snow/rain phase")
				ck(fx.particles.multimesh.instance_count==Effects.MAX_PARTICLES,"fixed particle allocation")
				ck(fx.particles.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no particle shadow cost")
			else:
				ck(fx.particles==null or fx.particles.multimesh.visible_instance_count==0,"dry no instances")
			ck(world.sample(coord[0],coord[1],180)==sample,"actual world sample unchanged")
		print("EFFECTS fixture=",kind," mm_day=",climate.precipitation_mm_day," fog=",env.fog_density," particles=",fx.particles.multimesh.visible_instance_count if fx.particles!=null else 0)
	# Profile changes must synchronously disable the prior weather to avoid
	# stale rainy visuals while asynchronous scene location work is ongoing.
	preview.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":35})
	ck(not env.fog_enabled and not env.adjustment_enabled and not env.glow_enabled and not fx.particles.visible,"profile reset immediate")
	var storm_fixture:Dictionary=fixtures.get("storm",{})
	if not storm_fixture.is_empty():
		var q:Array=storm_fixture.coord
		var c:Dictionary=storm_fixture.sample.climate
		var night:=Solar.state(q[0],q[1],int(fposmod(.5-q[1]/TAU,1.0)*Solar.DAY_TICKS),c)
		fx.apply("high",env,preview.camera,water,night,c)
		ck(night.direction.y<0.0 and water.get_shader_parameter("sun_glint_strength")==0.0,"no sun glint during night")
		fx.reset(env,water)
		ck(not env.glow_enabled and not fx.particles.visible,"jump reset immediate")
	ck(world.atlas_hash()==initial_hash and world.environment_hash()==env_hash,"authority hashes unchanged")
	preview.camera.free()
	preview.free()
	print("WORLD EFFECTS checks=",checks," failures=",failures," fixtures=",fixtures.size())
	quit(1 if failures else 0)
