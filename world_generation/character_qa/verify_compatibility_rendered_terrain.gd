extends SceneTree
## Optional REAL-renderer diagnostic. Run with graphical GLES Compatibility,
## never --headless. Uses 25 real reference-planet terrain meshes and existing
## solar/material state; does not create a second simulation or edit game time.
const Solar=preload("res://game/scripts/solar_presentation.gd")
const World=preload("res://planet_world.gd")
const Terrain=preload("res://game/scripts/terrain_presentation.gd")
var env:=Environment.new()
var sun:=DirectionalLight3D.new()
var root3d:=Node3D.new()
var material:=Terrain.create()
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func apply_sky(state:Dictionary)->void:
	var axis:=Vector3.FORWARD if absf(state.direction.y)>.99 else Vector3.UP
	sun.look_at_from_position(state.direction*1000,Vector3.ZERO,axis)
	sun.light_energy=float(state.sun_energy);sun.light_color=state.sun_color
	env.background_color=state.sky;env.ambient_light_color=state.ambient_color;env.ambient_light_energy=state.ambient_energy

func capture(name:String)->Dictionary:
	for i in 6:await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var output:=OS.get_environment("ORIGINFALL_RENDER_QA_DIR")
	if not output.is_empty():img.save_png(output.path_join(name+".png"))
	# Fixed interior crop of the diagnostic terrain; not a generic night-world
	# darkness threshold. Quantify failed black pixels without judging art.
	var rect:=Rect2i(Vector2i(80,100),Vector2i(480,200))
	var luma:=0.0;var exact_black:=0;var count:=0
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			var c:=img.get_pixel(x,y)
			luma+=c.r*.2126+c.g*.7152+c.b*.0722
			exact_black+=int(c.r==0 and c.g==0 and c.b==0);count+=1
	return {"mean_luma":luma/count,"black_fraction":float(exact_black)/count,"pixels":count}

func run()->void:
	if DisplayServer.get_name()=="headless":
		push_error("Graphical Compatibility render required; headless pixels are not evidence.")
		quit(1);return
	root.size=Vector2i(640,320)
	root.scaling_3d_scale=.7
	root.add_child(root3d)
	var camera:=Camera3D.new();camera.near=.5;camera.far=1500;camera.fov=52
	root3d.add_child(camera);camera.current=true
	camera.look_at_from_position(Vector3(0,260*.8,260*.78),Vector3.ZERO)
	var environment:=WorldEnvironment.new();environment.environment=env;root3d.add_child(environment)
	env.background_mode=Environment.BG_COLOR;env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	root3d.add_child(sun)
	var w:=World.new()
	ck(w.load_atlas(),"Actual reference world")
	if failures>0:quit(1);return
	# Same deterministic woodland arrival as the independent preview
	# seed 20261227. The climate and vertex colors are queried, not invented.
	var lat:=-0.66111840550861;var lon:=-2.22110600608798
	w.set_anchor(lat,lon)
	var sample:Dictionary=w.local_sample(0,0,180)
	ck(sample.landform=="Temperate woodland" and sample.water=="none","Actual wooded arrival anchor")
	Terrain.apply_anchor(material,w.world_seed,lat,lon,World.RADIUS_M)
	Terrain.apply_quality(material,"low")
	for z in range(-2,3):
		for x in range(-2,3):
			var tile:=Vector2i(x,z)
			var instance:=MeshInstance3D.new();instance.mesh=w.mesh_from_prepared(w.prepare_chunk_data(tile,180,false,false),false)
			instance.material_override=material;instance.position=Vector3(x*World.CHUNK_M,0,z*World.CHUNK_M)
			root3d.add_child(instance)
	var noon_tick:=posmod(roundi(-lon/TAU*Solar.DAY_TICKS),Solar.DAY_TICKS)
	var night:=Solar.state(lat,lon,0,sample.climate)
	var day:=Solar.state(lat,lon,noon_tick,sample.climate)
	ck(night.sun_energy==0 and day.sun_energy>.8 and night.local_hour>3 and night.local_hour<4,"Physical solar direction unchanged")
	apply_sky(night)
	var night_metrics:=await capture("woodland_night")
	apply_sky(day)
	var day_metrics:=await capture("woodland_noon")
	ck(night_metrics.black_fraction<.02 and day_metrics.black_fraction<.02,"Real material drawn, not failed black surface")
	ck(night_metrics.mean_luma>.08 and day_metrics.mean_luma>night_metrics.mean_luma*1.6,"Readable dark night and distinctly brighter daylight")
	ck(RenderingServer.get_current_rendering_method()=="gl_compatibility","Actual Compatibility renderer")
	print("COMPATIBILITY_RENDERED_TERRAIN checks=",checks," failures=",failures," adapter=",RenderingServer.get_video_adapter_name()," night=",JSON.stringify(night_metrics)," noon=",JSON.stringify(day_metrics))
	quit(1 if failures else 0)
