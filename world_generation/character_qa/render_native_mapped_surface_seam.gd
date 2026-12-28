extends SceneTree
## Real GLES fixture only: actual sampled dry source mesh rendered under two
## different class labels, not a gameplay world or claim of sampled class mix.
const Relief=preload("res://game/scripts/native_geographic_relief.gd")
const Generated=preload("res://game/scripts/originai_generated_geographic_binding.gd")
const SurfaceShader=preload("res://native_terrain_surface.gdshader")
const Tex=preload("res://game/assets/terrain_detail.png")
func _initialize()->void:call_deferred("run")
func run()->void:
	root.size=Vector2i(640,360)
	var verified:=Relief.enrich(Generated.generate.bind("42891",Generated.Cancellation.new()))
	var relief:=Relief.new()
	if not verified.ok or not relief.bind(verified,verified.digest) or relief.surface_snapshot().masked!=0:quit(1);return
	verified.clear()
	var p:=Node3D.new();root.add_child(p)
	var env:=WorldEnvironment.new();env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR;env.environment.background_color=Color(0.1,0.1,0.1)
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.environment.ambient_light_color=Color.WHITE;env.environment.ambient_light_energy=0.65
	p.add_child(env)
	var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-48,-25,0);light.light_energy=0.85;p.add_child(light)
	var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=600;cam.far=6000
	p.add_child(cam);cam.position=Vector3(3200,520,2100);cam.look_at(Vector3(3200,0,1600));cam.current=true
	var texture:=Tex.get_image()
	if not texture.has_mipmaps():texture.generate_mipmaps()
	var detail:=ImageTexture.create_from_image(texture)
	var materials:Array[ShaderMaterial]=[]
	for c in [Vector2i.ZERO,Vector2i(1,0)]:
		var node:=MeshInstance3D.new();node.mesh=relief.mesh(c)
		node.position=Vector3(c.x*3200+1600,0,c.y*3200+1600)
		var material:=ShaderMaterial.new();material.shader=SurfaceShader
		material.set_shader_parameter("chunk_phase",Vector4(posmod(c.x*3200+1600,720),posmod(c.y*3200+1600,720),2,5))
		material.set_shader_parameter("detail_texture",detail);node.material_override=material;materials.append(material);p.add_child(node)
	var dir:=OS.get_environment("RELIEF_RENDER")
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var same:=root.get_texture().get_image()
	same.save_png(dir.path_join("seam_same_native_class.png"))
	var phase:Vector4=materials[1].get_shader_parameter("chunk_phase");phase.z=1
	materials[1].set_shader_parameter("chunk_phase",phase)
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	var mixed:=root.get_texture().get_image()
	mixed.save_png(dir.path_join("seam_test_distinct_classes.png"))
	var identical:=same.get_data()==mixed.get_data()
	print("MAPPED_SURFACE_SEAM shader_fixture=true actual_source=",relief.digest()," pixels_exact=",identical," resolution=",same.get_size())
	p.queue_free();await process_frame;quit(0 if identical else 1)
