extends SceneTree
## Real rendered shader fixtures, not native terrain or weather mutation.
## Optional OLD_GROUND_SHADER is the exact previous revision for matched pixels.
const Relief=preload("res://game/scripts/native_geographic_relief.gd")
const Generated=preload("res://game/scripts/originai_generated_geographic_binding.gd")
const SurfaceShader=preload("res://native_terrain_surface.gdshader")
const Tex=preload("res://game/assets/terrain_detail.png")
var checks:=0
var failures:=0
var materials:Array[ShaderMaterial]=[]
var terrain_nodes:Array[MeshInstance3D]=[]
var camera:Camera3D
func ck(value:bool,label:String)->void:
	checks+=1
	if not value:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func image()->Image:
	for _i in 3:await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()
func frame_median_us()->int:
	# Software host latency observation only, not a physical Android benchmark.
	var samples:Array[int]=[]
	for _i in 24:
		var start:=Time.get_ticks_usec()
		await process_frame
		await RenderingServer.frame_post_draw
		samples.append(Time.get_ticks_usec()-start)
	samples.sort()
	return samples[samples.size()/2]
func phase(mat:ShaderMaterial,encoded:float,terrain:float)->void:
	var p:Vector4=mat.get_shader_parameter("chunk_phase");p.z=terrain;p.w=encoded
	mat.set_shader_parameter("chunk_phase",p)
func run()->void:
	root.size=Vector2i(640,360)
	Engine.max_fps=0;DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var verified:=Relief.enrich(Generated.generate.bind("42891",Generated.Cancellation.new()))
	var relief:=Relief.new()
	ck(verified.ok and relief.bind(verified,verified.digest) and relief.surface_snapshot().masked==0,"actual full dry source")
	if failures:quit(1);return
	verified.clear()
	var p:=Node3D.new();root.add_child(p)
	var env:=WorldEnvironment.new();env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(.1,.1,.1)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=.65;p.add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-48,-25,0);sun.light_energy=.85;p.add_child(sun)
	camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=16;camera.far=6000;p.add_child(camera)
	var texture:=Tex.get_image()
	if not texture.has_mipmaps():texture.generate_mipmaps()
	ck(texture.has_mipmaps(),"existing original mipmapped texture")
	var detail:=ImageTexture.create_from_image(texture)
	for c in [Vector2i.ZERO,Vector2i(1,0)]:
		var n:=MeshInstance3D.new();n.mesh=relief.mesh(c)
		n.position=Vector3(c.x*3200+1600,0,c.y*3200+1600)
		var m:=ShaderMaterial.new();m.shader=SurfaceShader
		m.set_shader_parameter("chunk_phase",Vector4(posmod(c.x*3200+1600,720),posmod(c.y*3200+1600,720),2,6))
		m.set_shader_parameter("detail_texture",detail);n.material_override=m
		p.add_child(n);materials.append(m);terrain_nodes.append(n)
	var x:=3200.0
	var z:=1600.0
	var y:=relief.height_at(x,z)
	camera.position=Vector3(x,y+12,z+12);camera.look_at(Vector3(x,y,z));camera.current=true
	var exact:=await image()
	for c in [1,3,4,7,8,9]:
		phase(materials[1],6,c)
		var different:=await image()
		ck(exact.get_data()==different.get_data(),"same actual valid dry source and Detail shader pixels across artificial class label %d"%c)
	phase(materials[1],6,2)
	var output:=OS.get_environment("GROUND_OPTICAL_RENDER")
	if not output.is_empty():exact.save_png(output.path_join("seam_actual_source_detail.png"))
	var previous:=OS.get_environment("OLD_GROUND_SHADER")
	if not previous.is_empty():
		var old:=Shader.new();old.code=FileAccess.get_file_as_string(previous)
		ck(not old.code.is_empty(),"exact prior shader supplied")
		for encoded in [0,1,2,4,5,6]:
			for m in materials:phase(m,encoded,2)
			var current:=await image()
			var current_us:=await frame_median_us() if encoded==6 else -1
			for m in materials:
				var held:Vector4=m.get_shader_parameter("chunk_phase");m.shader=old;m.set_shader_parameter("chunk_phase",held);m.set_shader_parameter("detail_texture",detail)
			var earlier:=await image()
			if encoded==6:
				var previous_us:=await frame_median_us()
				var previous_second:=await frame_median_us()
				# Reverse order across two adjacent runs to expose shared CPU
				# load fluctuations instead of treating one interval as GPU proof.
				for m in materials:
					var held:Vector4=m.get_shader_parameter("chunk_phase");m.shader=SurfaceShader;m.set_shader_parameter("chunk_phase",held);m.set_shader_parameter("detail_texture",detail)
				await image()
				var current_second:=await frame_median_us()
				print("GROUND_DETAIL_HOST_MEDIAN_US prior=",[previous_us,previous_second]," current=",[current_us,current_second]," viewport=",root.size)
				ck(current.get_data()!=earlier.get_data(),"mapped Detail actual close changes")
			else:
				ck(current.get_data()==earlier.get_data(),"prior shader pixels bit identical mode %d"%encoded)
			for m in materials:
				var held:Vector4=m.get_shader_parameter("chunk_phase");m.shader=SurfaceShader;m.set_shader_parameter("chunk_phase",held);m.set_shader_parameter("detail_texture",detail)
			if not output.is_empty() and encoded==6:
				current.save_png(output.path_join("new.png"));earlier.save_png(output.path_join("prior.png"))
	print("NATIVE_GROUND_DETAIL_OPTICS checks=",checks," failures=",failures," source=",relief.digest()," actual_backend=",RenderingServer.get_video_adapter_name())
	p.queue_free();await process_frame;quit(1 if failures else 0)
