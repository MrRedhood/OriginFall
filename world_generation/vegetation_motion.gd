class_name OriginFallVegetationMotion
extends RefCounted
## Motion mesh per active species/LOD/weather group; never one ShaderMaterial per plant.
const WIND_SHADER=preload("res://vegetation_wind.gdshader")
# A cached mesh can be evicted while a live MultiMesh still references it.
# Weak refs preserve weather updates without retaining evicted geometry.
var _active_motion_meshes:Dictionary={}
# Pre-index only materials created by this motion owner. Both registry lists
# are weak, so a dropped mesh/texture set is never retained by presentation.
var _motion_materials:Dictionary={}
var _weather_dirty:Dictionary={} # new or explicitly overridden live meshes
var _last_wind:float=-INF
var _last_direction:=Vector2(INF,INF)
var _last_enabled:Variant=null
var _last_season:=Vector2(-1,-1)
const AUTUMN_PIGMENT={
	"gold":Vector3(1.42,.82,.24),"copper":Vector3(1.38,.53,.20),"red":Vector3(1.62,.39,.22)
}
const RESPONSE={
	"tree":Vector3(.065,2.8,.014),"palm":Vector3(.13,2.2,.035),
	"shrub":Vector3(.12,1.7,.027),"flexible":Vector3(.29,1.45,.034),
	"herb":Vector3(.21,1.5,.028),"stiff":Vector3(.013,2.6,.002),
	"aquatic":Vector3(.13,1.5,.018)
}
func build_mesh(source: Mesh, binding: Dictionary, lod: String="R1", geometric_r2:bool=false) -> Mesh:
	# Baked crosscards remain static. Explicitly audited, same-material
	# geometric R2 receives the existing exact wind/phenology shader.
	if source==null or (lod=="R2" and not geometric_r2):return source
	var mesh=source.duplicate() as Mesh
	var box: AABB=source.get_aabb()
	var response: Vector3=RESPONSE.get(binding.kind,RESPONSE.herb)
	if binding.form in ["tree_baobab","giant_sequoia","ironroot_tree"]:response.x*=.55
	if binding.form in ["willow","reed","mistcap_reed"]:response.x*=1.25
	var motion_materials:Array[WeakRef]=[]
	for s in range(mesh.get_surface_count()):
		var original=source.surface_get_material(s)
		if not original is StandardMaterial3D:continue
		var mat=ShaderMaterial.new()
		mat.shader=WIND_SHADER
		# A null spatial sampler may read black on the Compatibility
		# driver. Untextured material uses its original albedo/vertex color.
		mat.set_shader_parameter("has_base_texture",original.albedo_texture!=null)
		if original.albedo_texture!=null:mat.set_shader_parameter("base_texture",original.albedo_texture)
		mat.set_shader_parameter("base_color",original.albedo_color)
		mat.set_shader_parameter("roughness_value",original.roughness)
		mat.set_shader_parameter("metallic_value",original.metallic)
		mat.set_shader_parameter("vertex_color",original.vertex_color_use_as_albedo)
		var cutout:bool=original.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.set_shader_parameter("cutout",cutout)
		var solid:bool=source.get_meta("originfall_solid_canopy",false)
		mat.set_shader_parameter("solid_canopy",solid)
		var seasonal:bool=(cutout or solid) and binding.get("phenology","")=="temperate_deciduous"
		mat.set_shader_parameter("seasonal_canopy",seasonal)
		mat.set_shader_parameter("canopy_fraction",1.0)
		mat.set_shader_parameter("autumn_amount",0.0)
		if seasonal:
			mat.set_shader_parameter("autumn_pigment",AUTUMN_PIGMENT.get(binding.get("autumn_palette","gold"),AUTUMN_PIGMENT.gold))
			if _last_season.x>=0.0:
				mat.set_shader_parameter("canopy_fraction",_last_season.x)
				mat.set_shader_parameter("autumn_amount",_last_season.y)
		mat.set_shader_parameter("cutoff",original.alpha_scissor_threshold)
		mat.set_shader_parameter("plant_bottom",box.position.y)
		mat.set_shader_parameter("plant_height",box.size.y)
		mat.set_shader_parameter("flex",response.x)
		mat.set_shader_parameter("response_exponent",response.y)
		mat.set_shader_parameter("flutter",response.z)
		mesh.surface_set_material(s,mat)
		motion_materials.append(weakref(mat))
	if not motion_materials.is_empty():
		var identity:=mesh.get_instance_id()
		_active_motion_meshes[identity]=weakref(mesh)
		_motion_materials[identity]=motion_materials
		_weather_dirty[identity]=true # new material set has not seen shared wind
	return mesh

# Local-year day is a render input calculated by the existing deterministic
# hemisphere climate, not an ecology update or a persisted simulation field.
# Wet/dry tropical slots intentionally leave these materials at summer baseline.
static func seasonal_appearance(weather:Dictionary)->Vector2:
	var slot:int=int(weather.get("season_slot",-1))
	if slot<0 or slot>3:return Vector2(1.0,0.0)
	if not weather.has("local_year_day"):
		return Vector2(0.0,0.0) if slot==3 else Vector2(1.0,.8 if slot==2 else 0.0)
	var d:=int(posmod(int(weather.local_year_day),365))
	var cover:=smoothstep(52.0,105.0,float(d))*(1.0-smoothstep(252.0,307.0,float(d)))
	var pigment:=smoothstep(220.0,270.0,float(d))
	return Vector2(cover,pigment)

func update_weather(mesh: Mesh, weather: Dictionary, visual_seconds: float, enabled:bool=true)->void:
	var wind:=clampf(float(weather.get("wind_m_s",0.0)),0,45)
	var bearing:=float(weather.get("wind_bearing_rad",0.0))
	var season:=seasonal_appearance(weather)
	var direction:=Vector2(sin(bearing),-cos(bearing))
	# The rare explicit per-mesh update retains the old full behavior. Mark
	# an override dirty so the next common pass restores exact shared wind
	# even when the global weather itself did not change.
	_apply_weather(mesh,wind,direction,fposmod(visual_seconds,4096.0),enabled,season,true)
	if mesh!=null:
		var identity:=mesh.get_instance_id()
		if _active_motion_meshes.has(identity) and _active_motion_meshes[identity].get_ref()==mesh:
			if wind!=_last_wind or direction!=_last_direction or enabled!=_last_enabled:_weather_dirty[identity]=true
			else:_weather_dirty.erase(identity)
	if season!=_last_season:_last_season=Vector2(-1,-1)

func update_active_weather(weather: Dictionary, visual_seconds:float, enabled:bool=true,freeze_static_time:bool=false)->void:
	# Compute the shared weather/time once, not once per mesh surface.
	var wind:=clampf(float(weather.get("wind_m_s",0.0)),0,45)
	var bearing:=float(weather.get("wind_bearing_rad",0.0))
	var direction:=Vector2(sin(bearing),-cos(bearing))
	var seconds:=fposmod(visual_seconds,4096.0)
	var season:=seasonal_appearance(weather)
	var season_changed:=season!=_last_season
	var direction_changed:=direction!=_last_direction
	var wind_changed:=wind!=_last_wind
	var enabled_changed:bool=enabled!=_last_enabled
	_last_season=season;_last_direction=direction;_last_wind=wind;_last_enabled=enabled
	# Most rendered frames only advance the existing explicit shader clock.
	# No per-mesh comparison, surface material lookup, or unchanged uniform
	# write is needed until shared weather or a dirty/new mesh changes.
	var time_only:=not (direction_changed or wind_changed or enabled_changed or season_changed) and _weather_dirty.is_empty()
	for id in _active_motion_meshes.keys():
		if _active_motion_meshes[id].get_ref()==null:
			_active_motion_meshes.erase(id);_motion_materials.erase(id);_weather_dirty.erase(id)
			continue
		var materials:Array=_motion_materials[id]
		if time_only:
			# Explicit mobile Performance mode keeps the live phenology and
			# weak registry, but the disabled vertex clock is unobservable.
			# Preserve exact timing of the existing public/default path.
			if freeze_static_time and not enabled:continue
			for ref in materials:
				var mat:=ref.get_ref() as ShaderMaterial
				if mat!=null:mat.set_shader_parameter("visual_seconds",seconds)
			continue
		var dirty:=_weather_dirty.has(id)
		for ref in materials:
			var mat:=ref.get_ref() as ShaderMaterial
			if mat==null:continue
			if dirty or direction_changed:mat.set_shader_parameter("wind_direction",direction)
			if dirty or wind_changed:mat.set_shader_parameter("wind_m_s",wind)
			# Never suppress visual time, including when simulation is paused.
			mat.set_shader_parameter("visual_seconds",seconds)
			if dirty or enabled_changed:mat.set_shader_parameter("moving",enabled)
			if season_changed and mat.get_shader_parameter("seasonal_canopy"):
				mat.set_shader_parameter("canopy_fraction",season.x)
				mat.set_shader_parameter("autumn_amount",season.y)
		if dirty:_weather_dirty.erase(id)

func _apply_weather(mesh:Mesh,wind:float,direction:Vector2,seconds:float,enabled:bool,season:Vector2,season_changed:bool)->void:
	if mesh==null:return
	for s in range(mesh.get_surface_count()):
		var mat=mesh.surface_get_material(s)
		if not mat is ShaderMaterial or mat.shader!=WIND_SHADER:continue
		mat.set_shader_parameter("wind_direction",direction)
		mat.set_shader_parameter("wind_m_s",wind)
		mat.set_shader_parameter("visual_seconds",seconds)
		mat.set_shader_parameter("moving",enabled)
		if season_changed and mat.get_shader_parameter("seasonal_canopy"):
			mat.set_shader_parameter("canopy_fraction",season.x)
			mat.set_shader_parameter("autumn_amount",season.y)

# Read-only transform projection; juvenile size matches the old pre-adjusted
# rows without allocating or mutating any source item or its nested metadata.
static func instance_transform(item:Dictionary,base_height:float=-1.0,selected_height:float=0.01)->Transform3D:
	var scale:float=item.scale
	var growth:float=item.get("growth_scale",1.0)
	if growth<.999 and base_height>=0.0:
		scale*=clampf(base_height*growth/selected_height,.08,6.0)
	return Transform3D(Basis(Vector3.UP,item.rotation).scaled(Vector3.ONE*scale),item.position)

func prepare_multimesh(mesh: Mesh, items: Array, base_mesh:Mesh=null, selected_mesh:Mesh=null) -> MultiMesh:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=items.size()
	# Same AABB source heights as the old presentation loop, looked up
	# once per authored group instead of once per growing plant.
	var base_height:float=base_mesh.get_aabb().size.y if base_mesh!=null and selected_mesh!=null else -1.0
	var selected_height:float=maxf(.01,selected_mesh.get_aabb().size.y) if selected_mesh!=null else .01
	for i in range(items.size()):
		var item: Dictionary=items[i]
		mm.set_instance_transform(i,instance_transform(item,base_height,selected_height))
		mm.set_instance_custom_data(i,Color(float(posmod(str(item.id).hash(),65521))/65521.0,0,0,0))
	return mm
