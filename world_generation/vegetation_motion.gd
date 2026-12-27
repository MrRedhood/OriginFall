class_name OriginFallVegetationMotion
extends RefCounted
## Motion mesh per active species/LOD/weather group; never one ShaderMaterial per plant.
const WIND_SHADER=preload("res://vegetation_wind.gdshader")
# A cached mesh can be evicted while a live MultiMesh still references it.
# Weak refs preserve weather updates without retaining evicted geometry.
var _active_motion_meshes:Dictionary={}
const RESPONSE={
	"tree":Vector3(.065,2.8,.014),"palm":Vector3(.13,2.2,.035),
	"shrub":Vector3(.12,1.7,.027),"flexible":Vector3(.29,1.45,.034),
	"herb":Vector3(.21,1.5,.028),"stiff":Vector3(.013,2.6,.002),
	"aquatic":Vector3(.13,1.5,.018)
}
func build_mesh(source: Mesh, binding: Dictionary, lod: String="R1") -> Mesh:
	if source==null or lod=="R2":return source
	var mesh=source.duplicate() as Mesh
	var box: AABB=source.get_aabb()
	var response: Vector3=RESPONSE.get(binding.kind,RESPONSE.herb)
	if binding.form in ["tree_baobab","giant_sequoia","ironroot_tree"]:response.x*=.55
	if binding.form in ["willow","reed","mistcap_reed"]:response.x*=1.25
	var motion_enabled:=false
	for s in range(mesh.get_surface_count()):
		var original=source.surface_get_material(s)
		if not original is StandardMaterial3D:continue
		var mat=ShaderMaterial.new()
		mat.shader=WIND_SHADER
		mat.set_shader_parameter("base_texture",original.albedo_texture)
		mat.set_shader_parameter("base_color",original.albedo_color)
		mat.set_shader_parameter("roughness_value",original.roughness)
		mat.set_shader_parameter("metallic_value",original.metallic)
		mat.set_shader_parameter("vertex_color",original.vertex_color_use_as_albedo)
		mat.set_shader_parameter("cutout",original.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR)
		mat.set_shader_parameter("cutoff",original.alpha_scissor_threshold)
		mat.set_shader_parameter("plant_bottom",box.position.y)
		mat.set_shader_parameter("plant_height",box.size.y)
		mat.set_shader_parameter("flex",response.x)
		mat.set_shader_parameter("response_exponent",response.y)
		mat.set_shader_parameter("flutter",response.z)
		mesh.surface_set_material(s,mat)
		motion_enabled=true
	if motion_enabled:_active_motion_meshes[mesh.get_instance_id()]=weakref(mesh)
	return mesh

func update_weather(mesh: Mesh, weather: Dictionary, visual_seconds: float, enabled:bool=true)->void:
	var wind:=clampf(float(weather.get("wind_m_s",0.0)),0,45)
	var bearing:=float(weather.get("wind_bearing_rad",0.0))
	_apply_weather(mesh,wind,Vector2(sin(bearing),-cos(bearing)),fposmod(visual_seconds,4096.0),enabled)

func update_active_weather(weather: Dictionary, visual_seconds:float, enabled:bool=true)->void:
	# Compute the shared weather/time once, not once per mesh surface.
	var wind:=clampf(float(weather.get("wind_m_s",0.0)),0,45)
	var bearing:=float(weather.get("wind_bearing_rad",0.0))
	var direction:=Vector2(sin(bearing),-cos(bearing))
	var seconds:=fposmod(visual_seconds,4096.0)
	for id in _active_motion_meshes.keys():
		var mesh:=_active_motion_meshes[id].get_ref() as Mesh
		if mesh==null:
			_active_motion_meshes.erase(id)
			continue
		_apply_weather(mesh,wind,direction,seconds,enabled)

func _apply_weather(mesh:Mesh,wind:float,direction:Vector2,seconds:float,enabled:bool)->void:
	for s in range(mesh.get_surface_count()):
		var mat=mesh.surface_get_material(s)
		if not mat is ShaderMaterial or mat.shader!=WIND_SHADER:continue
		mat.set_shader_parameter("wind_direction",direction)
		mat.set_shader_parameter("wind_m_s",wind)
		mat.set_shader_parameter("visual_seconds",seconds)
		mat.set_shader_parameter("moving",enabled)

func prepare_multimesh(mesh: Mesh, items: Array) -> MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=items.size()
	for i in range(items.size()):
		var item: Dictionary=items[i]
		mm.set_instance_transform(i,Transform3D(Basis(Vector3.UP,item.rotation).scaled(Vector3.ONE*item.scale),item.position))
		mm.set_instance_custom_data(i,Color(float(posmod(str(item.id).hash(),65521))/65521.0,0,0,0))
	return mm
