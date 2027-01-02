extends Control
## An original, bounded 3D menu diorama. It is never a saved world, grants no
## resources, consumes no world RNG and contains no gameplay simulation.
## One display viewport, one directional light, at most 15 rendering updates/s.
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const Piles=preload("res://game/scripts/starter_supply_piles.gd")
const ScreenGeometry=preload("res://game/scripts/physical_screen_geometry.gd")
const HOUSING_PACK:="res://game/building_assets/Early_Housing_002.glb"
const COTTAGE_PACK:="res://game/building_assets/Alpine_Stone_Cottages_136.glb"
const TREE_PACK:="res://natural_assets/Fiber_Woodland_Flora_015.glb"
const CROP_PACK:="res://natural_assets/Crop_Field_Orchard_001.glb"
const CROP_ROLES:=["CRP-000164_R1","CRP-000149_R1"]
const TERRAIN_TEXTURE:="res://game/assets/terrain_detail.png"
const EARLY_ROLES:=["BLD-000013_R0","BLD-000016_R0","BLD-000019_R0"]
const COTTAGE_ROLES:=["BLD-001351_R0","BLD-001354_R0","BLD-001355_R0","BLD-001357_R0","BLD-001359_R0","BLD-001360_R0"]
const HOUSING_ROLES:=["BLD-001359_R0","BLD-000016_R0","BLD-001351_R0","BLD-001355_R0","BLD-001354_R0","BLD-000013_R0","BLD-001357_R0","BLD-000019_R0","BLD-001360_R0"]
const TREE_BASE_ROLES:=["PLT-000155","PLT-000156","PLT-000147","PLT-000149"]
const MAX_WIDTH:=960
const MAX_HEIGHT:=540
const MAX_PIXELS:=MAX_WIDTH*MAX_HEIGHT
const UPDATE_SECONDS:=1.0/15.0
# Menu-only render budget. Source R0 near assets keep their full geometry;
# repeated trees use at most eight MultiMesh submissions (four species,
# two authored LODs). No gameplay terrain/citizen renderer is active here.
const MAX_TRIANGLES:=56000
const MAX_MESH_INSTANCES:=30
const MAX_SURFACES:=40
var _viewport:SubViewport
var _display:TextureRect
var _scene:Node3D
var _camera:Camera3D
var _phase:=0.0
var _elapsed:=0.0
var _active:=false
var _generation:=0
var _scheduled:=false
var _prepare_step:=0
var _prepare_wait_frames:=0
var _prepare_generation:=0
var _prepare_houses:Dictionary={}
var _prepare_trees:Dictionary={}
var _prepare_crops:Dictionary={}
var _triangles:=0
var _mesh_instances:=0
var _surfaces:=0
var _authored_instances:=0
var _authored_tree_instances:=0
var _tree_r0:=0
var _tree_r1:=0
var _missing_pack:=false
var _authored_crops:=0
var _path_segments:=0
var _terrain_node:MeshInstance3D
var _terrain_material:ShaderMaterial
var _terrain_season:=-1
var _active_yards:=0
var _active_farms:=0
var _ready_scene:=false
var _render_updates:=0
var _season:=0
var _rng:=RandomNumberGenerator.new()

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	resized.connect(_resize_display)
	visibility_changed.connect(_visibility)
	set_process(false)

func set_active(active:bool,season:int=0)->void:
	_season=clampi(season,0,3)
	if _active==active:
		if active and is_instance_valid(_scene):_apply_season()
		return
	_active=active;_generation+=1
	if not _active:
		_release();return
	if is_inside_tree() and is_visible_in_tree():
		_schedule()

func _visibility()->void:
	if not is_inside_tree() or is_queued_for_deletion():return
	if not is_visible_in_tree():
		_generation+=1;_release()
	elif _active:
		_schedule()

func _schedule()->void:
	if _scheduled or _ready_scene:return
	_scheduled=true
	_prepare_step=0;_prepare_wait_frames=2;_prepare_generation=_generation
	set_process(true)

func _cancel_preparation()->void:
	_scheduled=false;_prepare_step=0;_prepare_wait_frames=0
	_prepare_houses.clear();_prepare_trees.clear();_prepare_crops.clear()

func _advance_preparation()->void:
	# Explicit frame state, not a suspended coroutine: this node may be
	# hidden or freed immediately after any navigation tap. No resumed
	# script, no late installation, no retained pack references.
	if not _active or not is_visible_in_tree() or _prepare_generation!=_generation:
		_cancel_preparation();set_process(false);return
	if _prepare_wait_frames>0:
		_prepare_wait_frames-=1;return
	match _prepare_step:
		0:_prepare_houses=_pack_meshes(HOUSING_PACK,EARLY_ROLES,2000)
		1:_prepare_houses.merge(_pack_meshes(COTTAGE_PACK,COTTAGE_ROLES,2000))
		2:
			var tree_roles:Array=[]
			for role in TREE_BASE_ROLES:
				tree_roles.append(role+"_R0");tree_roles.append(role+"_R1")
			_prepare_trees=_pack_meshes(TREE_PACK,tree_roles,1200)
		3:_prepare_crops=_pack_meshes(CROP_PACK,CROP_ROLES,1000)
		4:
			var houses:=_prepare_houses.duplicate()
			var trees:=_prepare_trees.duplicate()
			var crops:=_prepare_crops.duplicate()
			_cancel_preparation()
			_missing_pack=houses.size()!=HOUSING_ROLES.size() or trees.size()!=TREE_BASE_ROLES.size()*2 or crops.size()!=CROP_ROLES.size() or not ResourceLoader.exists(TERRAIN_TEXTURE,"Texture2D")
			# Preserve original still art if any shipping resource is absent.
			if _missing_pack:set_process(false);return
			_build(houses,trees,crops)
			return
	_prepare_step+=1

func _disconnect_draw_handoff()->void:
	if RenderingServer.frame_post_draw.is_connected(_publish_after_draw):
		RenderingServer.frame_post_draw.disconnect(_publish_after_draw)

func _exit_tree()->void:
	# Children are already leaving the tree, so do not remove/queue them
	# from this notification. The scene owner will free them normally.
	_active=false;_generation+=1
	_cancel_preparation();_disconnect_draw_handoff()
	set_process(false)
	if is_instance_valid(_display):_display.texture=null
	if is_instance_valid(_viewport):_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED

func _release()->void:
	_cancel_preparation();_disconnect_draw_handoff()
	set_process(false)
	_ready_scene=false
	_elapsed=0.0
	if is_instance_valid(_display):_display.texture=null;remove_child(_display);_display.queue_free()
	if is_instance_valid(_viewport):
		_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		remove_child(_viewport);_viewport.queue_free()
	_display=null;_viewport=null;_scene=null;_camera=null;_terrain_node=null;_terrain_material=null;_terrain_season=-1
	_triangles=0;_mesh_instances=0;_surfaces=0;_authored_instances=0;_authored_tree_instances=0;_tree_r0=0;_tree_r1=0;_active_yards=0;_active_farms=0;_authored_crops=0;_path_segments=0;_missing_pack=false

func _resize_display()->void:
	if not is_instance_valid(_viewport):return
	var transform:=ScreenGeometry.screen_from_local(self)
	var area:=Vector2(maxf(1.0,size.x*transform.x.length()),maxf(1.0,size.y*transform.y.length()))
	var factor:=minf(1.0,minf(float(MAX_WIDTH)/area.x,float(MAX_HEIGHT)/area.y))
	var target:=Vector2i(maxi(32,roundi(area.x*factor)),maxi(32,roundi(area.y*factor)))
	if _viewport.size!=target:
		_viewport.size=target
		_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func _mesh_faces(mesh:Mesh)->int:
	var count:=0
	for i in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:continue
		var arrays:=mesh.surface_get_arrays(i)
		if arrays.size()!=Mesh.ARRAY_MAX:continue
		var indices:Variant=arrays[Mesh.ARRAY_INDEX]
		var vertices:Variant=arrays[Mesh.ARRAY_VERTEX]
		count+=int((indices.size() if indices!=null and indices.size()>0 else vertices.size())/3.0)
	return count

func _add_mesh(mesh:Mesh,at:Vector3,scale:Vector3=Vector3.ONE,authored:bool=false)->bool:
	if mesh==null:return false
	var n:=_mesh_faces(mesh)
	if n<=0 or _mesh_instances>=MAX_MESH_INSTANCES or _triangles+n>MAX_TRIANGLES or _surfaces+mesh.get_surface_count()>MAX_SURFACES:return false
	var node:=MeshInstance3D.new()
	node.mesh=mesh;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position=at;node.scale=scale;_scene.add_child(node)
	_triangles+=n;_mesh_instances+=1;_surfaces+=mesh.get_surface_count()
	if authored:_authored_instances+=1
	return true

func _pack_meshes(path:String,roles:Array,maximum:int)->Dictionary:
	var meshes:Dictionary={}
	# Only the required original game meshes survive; the imported scene
	# and non-selected asset pack members are released before building.
	if not ResourceLoader.exists(path,"PackedScene"):return meshes
	var packed:=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed==null:return meshes
	var imported:=packed.instantiate()
	for role in roles:
		var node:=imported.find_child(str(role),true,false) as MeshInstance3D
		if node!=null and node.mesh!=null and _mesh_faces(node.mesh)<=maximum:
			# Preserve the actual source Mesh's original textured surfaces,
			# normal maps and cutout materials, never re-author their color.
			meshes[role]=node.mesh
	imported.free()
	return meshes

func _house(at:Vector3,w:float,d:float,style:int,meshes:Dictionary)->bool:
	# The original mesh's lowest foundation meets the actual rendered
	# terrain; no decorative pad or suspended house footprint.
	at.y=_terrain_height(at.x,at.z)
	var key:String=HOUSING_ROLES[style]
	var mesh:Mesh=meshes[key]
	var bounds:=mesh.get_aabb()
	if bounds.size.x<=0.4 or bounds.size.z<=0.4:return false
	var factor:=minf(w/bounds.size.x,d/bounds.size.z)
	var scale:=Vector3.ONE*factor
	var center:=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
	return _add_mesh(mesh,at-center,scale,true)

func _source_batch(role:String,mesh:Mesh,transforms:Array,tree:bool)->bool:
	var tris:=_mesh_faces(mesh)*transforms.size()
	if tris<=0 or _mesh_instances>=MAX_MESH_INSTANCES or _triangles+tris>MAX_TRIANGLES or _surfaces+mesh.get_surface_count()>MAX_SURFACES:return false
	var batch:=MultiMesh.new();batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=mesh;batch.instance_count=transforms.size()
	for i in transforms.size():batch.set_instance_transform(i,transforms[i])
	var node:=MultiMeshInstance3D.new();node.name=role+("MenuTrees" if tree else "MenuCrops");node.multimesh=batch
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.add_child(node)
	_triangles+=tris;_mesh_instances+=1;_surfaces+=mesh.get_surface_count()
	if tree:
		_authored_tree_instances+=transforms.size()
		if role.ends_with("_R0"):_tree_r0+=transforms.size()
		else:_tree_r1+=transforms.size()
	else:_authored_crops+=transforms.size()
	return true

func _river_center(z:float)->float:return -29.0+2.15*sin(z*.054)+.75*sin(z*.117)
func _river_half_width(z:float)->float:return 3.85+.55*cos(z*.071)
func _river_distance(x:float,z:float)->float:return absf(x-_river_center(z))-_river_half_width(z)

func _terrain_height(x:float,z:float)->float:
	# Flat prepared building foundations in the town, rolling relief only
	# at the landscape edges; continuous riverbanks, not checkerboard tiles.
	var bed:=smoothstep(-1.6,.95,_river_distance(x,z))
	var height:=lerpf(-.34,-.07,bed)
	var outer:=smoothstep(35.0,66.0,Vector2(x,z).length())
	return height+outer*bed*(.42*sin(x*.145+z*.055)+.32*cos(z*.125-x*.087))

func _terrain_color(x:float,z:float)->Color:
	var season_colors:=[Color("#9fba70"),Color("#a6bb74"),Color("#aaa77b"),Color("#c8d3d4")]
	var base:Color=season_colors[_season]
	var patch:=clampf(.5+.22*sin(x*.11+z*.041)+.18*cos(z*.13-x*.036),0.0,1.0)
	base=base.lerp(base.darkened(.10),patch)
	var earth:=Color("#aa9a74") if _season!=3 else Color("#b7b9ad")
	return base.lerp(earth,1.0-smoothstep(.03,3.5,_river_distance(x,z)))

func _terrain_mesh()->ArrayMesh:
	const SIDE:=35
	var vertices:=PackedVector3Array();var colors:=PackedColorArray();var normals:=PackedVector3Array();var uv2:=PackedVector2Array();var indices:=PackedInt32Array()
	for z in SIDE:
		for x in SIDE:
			var px:=float(x-(SIDE-1)/2.0)*5.0;var pz:=float(z-(SIDE-1)/2.0)*5.0
			vertices.append(Vector3(px,_terrain_height(px,pz),pz));colors.append(_terrain_color(px,pz))
			normals.append(Vector3(_terrain_height(px-.1,pz)-_terrain_height(px+.1,pz),.2,_terrain_height(px,pz-.1)-_terrain_height(px,pz+.1)).normalized())
			uv2.append(Vector2(.86 if _season==3 else 0.0,clampf(.64-_river_distance(px,pz)*.009,.27,.72)))
	for z in SIDE-1:
		for x in SIDE-1:
			var a:=z*SIDE+x
			indices.append_array(PackedInt32Array([a,a+SIDE,a+1,a+1,a+SIDE,a+SIDE+1]))
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_COLOR]=colors;arrays[Mesh.ARRAY_TEX_UV2]=uv2;arrays[Mesh.ARRAY_INDEX]=indices
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,_terrain_material)
	return mesh

func _river_mesh()->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(0)
	st.set_color(Color("#70b4c5"))
	for i in 42:
		var z:=-84.0+float(i)*4.0;var next:=z+4.0
		var a:=Vector3(_river_center(z)-_river_half_width(z),.008,z)
		var b:=Vector3(_river_center(z)+_river_half_width(z),.008,z)
		var c:=Vector3(_river_center(next)+_river_half_width(next),.008,next)
		var d:=Vector3(_river_center(next)-_river_half_width(next),.008,next)
		for p in [a,d,b,b,d,c]:st.add_vertex(p)
	st.generate_normals()
	# Original game water shader: animated analytic wavelets, no planar
	# reflection, extra camera or screen capture.
	var material:=ShaderMaterial.new();material.shader=load("res://water_surface.gdshader")
	material.set_shader_parameter("sky_reflection_strength",.22)
	st.set_material(material)
	return st.commit()

func _path_mesh()->ArrayMesh:
	# Use the existing runtime path renderer with actual terrain samples in
	# this display-only settled landscape; merge rendered surfaces into one
	# node. No construction plans, receipts, actors or made-up path owner.
	var paths=load("res://game/scripts/pedestrian_path_catalog.gd")
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material:Material
	var lanes:Array=[
		[Vector2(-24,2.6),Vector2(-18,2.0),Vector2(-8,3.0),Vector2(1,1.6),Vector2(8,2.6),Vector2(15,2.0),Vector2(24,3.1),Vector2(35,1.2)],
		[Vector2(-7,-24),Vector2(-6,-13),Vector2(-7,-7),Vector2(-8,3),Vector2(-6,11),Vector2(-6,18),Vector2(-4,25)],
		[Vector2(8,-24),Vector2(8,-14),Vector2(8,-4),Vector2(8,2),Vector2(8,10),Vector2(7,15),Vector2(9,22)],
		[Vector2(-6,14),Vector2(1,14.5),Vector2(8,15.2),Vector2(16,14),Vector2(23,14.5),Vector2(27,17)]
	]
	for lane in lanes:
		for i in range(lane.size()-1):
			var a:Vector2=lane[i];var b:Vector2=lane[i+1]
			var delta:=b-a;var center:=(a+b)*.5
			var heading:=atan2(delta.x,delta.y)
			var basis:=Basis(Vector3.UP,heading).scaled(Vector3(1.28,1.0,(delta.length()+.18)/8.0))
			var transform:=Transform3D(basis,Vector3(center.x,0,center.y))
			var rows:Array=[]
			for j in 5:
				for k in 3:
					var pos:=transform*Vector3(float(k)-1.0,0,-4.0+float(j)*2.0)
					var color:=Color("#9b9178").lerp(Color("#b1a58c"),float((j*7+k*3+i)%5)/5.0).lerp(_terrain_color(pos.x,pos.z),.32 if k in [0,2] else .12)
					rows.append([_terrain_height(pos.x,pos.z)+.012,color.r,color.g,color.b])
			var mesh:ArrayMesh=paths.mesh_from_samples(rows,paths.ID)
			if mesh==null:return null
			if material==null:material=mesh.surface_get_material(0)
			st.append_from(mesh,0,transform);_path_segments+=1
	st.set_material(material)
	return st.commit()

func _crop_transforms(mesh:Mesh,origin:Vector3,columns:int,rows:int,step:Vector2)->Array:
	var result:Array=[];var bounds:=mesh.get_aabb()
	for z in rows:
		for x in columns:
			var scale:=.85+_rng.randf()*.18
			var basis:=Basis(Vector3.UP,_rng.randf()*TAU).scaled(Vector3.ONE*scale)
			var at:=origin+Vector3((float(x)-(columns-1)*.5)*step.x,0,(float(z)-(rows-1)*.5)*step.y)
			result.append(Transform3D(basis,at-basis*Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)))
	return result

func _build(houses_meshes:Dictionary,tree_meshes:Dictionary,crop_meshes:Dictionary)->void:
	if _ready_scene:return
	_rng.seed=847121 # independent of the player's world seed
	_viewport=SubViewport.new()
	_viewport.name="ScenicViewport"
	_viewport.own_world_3d=true
	_viewport.transparent_bg=false
	_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	_viewport.render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
	add_child(_viewport)
	_scene=Node3D.new();_scene.name="OriginalTownDiorama";_viewport.add_child(_scene)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#8caeae")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e2e9d2");env.ambient_light_energy=.64
	var world:=WorldEnvironment.new();world.environment=env;_scene.add_child(world)
	var sunlight:=DirectionalLight3D.new()
	sunlight.rotation_degrees=Vector3(-58,-32,0);sunlight.light_color=Color("#fff1d2");sunlight.light_energy=1.05
	sunlight.shadow_enabled=false;_scene.add_child(sunlight)
	_camera=Camera3D.new();_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	_camera.size=30.5;_camera.near=.5;_camera.far=190;_scene.add_child(_camera);_camera.current=true
	# Reuse actual game terrain texture/shader on smooth landscape vertices.
	var terrain_tools=load("res://game/scripts/terrain_presentation.gd")
	_terrain_material=terrain_tools.create()
	_terrain_material.set_shader_parameter("planar_phase",true)
	_terrain_material.set_shader_parameter("stylized_valley",false)
	_terrain_material.set_shader_parameter("detail_level",1)
	_terrain_season=_season
	if not _add_mesh(_terrain_mesh(),Vector3.ZERO):_release();_missing_pack=true;return
	_terrain_node=_scene.get_child(_scene.get_child_count()-1) as MeshInstance3D
	_terrain_node.name="OriginalTerrainMaterial"
	if not _add_mesh(_river_mesh(),Vector3.ZERO):_release();_missing_pack=true;return
	if not _add_mesh(_path_mesh(),Vector3.ZERO):_release();_missing_pack=true;return
	var houses:=[[-19.0,-6.0,7.1,5.2],[-12.0,9.0,7.0,5.7],[-15.0,-17.0,8.0,6.0],[1.0,-7.0,7.3,5.8],[15.0,-7.0,7.5,5.5],[15.0,9.0,8.0,6.3],[25.0,9.0,7.0,6.0],[2.0,21.0,8.3,6.5],[25.0,-5.0,7.0,5.4]]
	for i in houses.size():
		var h:Array=houses[i]
		if not _house(Vector3(h[0],0,h[1]),h[2],h[3],i,houses_meshes):
			_release();_missing_pack=true;return
	## The shipping game has these procedural plot assets. One illustrative,
	## non-authoritative dry yard and two actual farm meshes use them directly.
	var yard_at:=Vector3(0,_terrain_height(0,8),8)
	if _add_mesh(Plots.mesh(Plots.STORAGE_YARD,10,8),yard_at):_active_yards+=1
	# Illustrative display-only lots use the actual game's resource shapes.
	var stocks:=[{"resource":"oak_log","units":120},{"resource":"river_pebble","units":80},{"resource":"dry_firewood","units":100},{"resource":"cobble","units":80},{"resource":"oak_branch","units":60},{"resource":"common_reed_fiber","units":120},{"resource":"willow_twig","units":30}]
	_add_mesh(Piles.mesh(stocks,10,8),yard_at+Vector3.UP*.06)
	var field_a:=Vector3(-15,_terrain_height(-15,21.5),21.5)
	var field_b:=Vector3(27,_terrain_height(27,-17),-17)
	if _add_mesh(Plots.mesh("PBL-000115",11,10),field_a):_active_farms+=1
	if _add_mesh(Plots.mesh("PBL-000115",10,9),field_b):_active_farms+=1
	var vegetable:Mesh=crop_meshes[CROP_ROLES[0]]
	var grain:Mesh=crop_meshes[CROP_ROLES[1]]
	if not _source_batch(CROP_ROLES[0],vegetable,_crop_transforms(vegetable,field_a+Vector3.UP*.08,6,6,Vector2(1.60,1.45)),false):_release();_missing_pack=true;return
	if not _source_batch(CROP_ROLES[1],grain,_crop_transforms(grain,field_b+Vector3.UP*.08,8,8,Vector2(1.1,.95)),false):_release();_missing_pack=true;return
	# Preserve source authored LODs. Only the back-left edge, distant
	# throughout the complete camera path, uses the original R1 assets.
	# All foreground and interior trees retain their full R0 geometry.
	var tree_points:=[Vector2(-22,-24),Vector2(-19,-31),Vector2(-8,-25),Vector2(-3,-25),Vector2(7,-27),Vector2(13,-24),Vector2(19,-28),Vector2(30,-26),Vector2(34,-22),Vector2(37,-15),Vector2(38,-6),Vector2(35,5),Vector2(35,18),Vector2(32,28),Vector2(25,29),Vector2(15,28),Vector2(9,32),Vector2(-4,29),Vector2(-24,30),Vector2(-23,24),Vector2(-39,15),Vector2(-39,-7),Vector2(-39,-19),Vector2(-1,-18),Vector2(3,17),Vector2(20,18),Vector2(22,0),Vector2(1,-1),Vector2(-9,-3),Vector2(-10,-12),Vector2(-20,-27),Vector2(-15,-33),Vector2(-5,-30),Vector2(14,-33),Vector2(23,-31),Vector2(35,-28),Vector2(41,-19),Vector2(42,-5),Vector2(38,12),Vector2(37,24),Vector2(20,33),Vector2(-8,34),Vector2(-20,34),Vector2(-42,18)]
	var batches:Dictionary={}
	for i in tree_points.size():
		var p:Vector2=tree_points[i]
		var distant:=p.x<0 and p.y<-23
		var species:=i%4
		# Natural long conifer trunks and broadleaf shapes stay as authored.
		# Use diverse scale and orientation, but never replace foliage meshes.
		var key:String=TREE_BASE_ROLES[species]+("_R1" if distant else "_R0")
		if not batches.has(key):batches[key]=[]
		var tree:Mesh=tree_meshes[key]
		var bounds:=tree.get_aabb()
		var multiplier:=.74+_rng.randf()*.33
		var angle:=_rng.randf()*TAU
		var orientation:=Basis(Vector3.UP,angle).scaled(Vector3.ONE*multiplier)
		var center:=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
		var transform:=Transform3D(orientation,Vector3(p.x,_terrain_height(p.x,p.y),p.y)-orientation*center)
		batches[key].append(transform)
	var tree_keys:Array=batches.keys();tree_keys.sort()
	for key in tree_keys:
		if not _source_batch(str(key),tree_meshes[key],batches[key],true):
			_release();_missing_pack=true;return
	_display=TextureRect.new();_display.name="ScenicCameraView"
	_display.texture=_viewport.get_texture()
	_display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_display.stretch_mode=TextureRect.STRETCH_SCALE
	_display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	# Keep the original still image visible until the actual SubViewport
	# has submitted a frame. A newly allocated, unpainted texture is not
	# a replacement background.
	_display.hide()
	_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(_display)
	_ready_scene=true;_apply_season();_resize_display()
	_update_camera();_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	set_process(true)
	if DisplayServer.get_name()=="headless":_display.show()
	else:RenderingServer.frame_post_draw.connect(_publish_after_draw,CONNECT_ONE_SHOT)

func _publish_after_draw()->void:
	if _active and _ready_scene and is_instance_valid(_display) and is_visible_in_tree():
		_display.show()

func _apply_season()->void:
	if is_instance_valid(_terrain_node) and _terrain_season!=_season:
		_terrain_season=_season
		_terrain_node.mesh=_terrain_mesh() # same vertex/index budget and original material

func _update_camera()->void:
	if not is_instance_valid(_camera):return
	# Long coherent path, no snap/cut or input movement, genuine parallax.
	var angle:=.70+sin(_phase*.035)*.30
	var focus:=Vector3(5.5+sin(_phase*.061)*5.5,1.1,3.0+cos(_phase*.049)*3.5)
	_camera.position=focus+Vector3(sin(angle)*43.0,31.0,cos(angle)*43.0)
	_camera.look_at(focus,Vector3.UP)

func _process(delta:float)->void:
	if _scheduled:
		_advance_preparation();return
	if not _ready_scene or not _active or not is_visible_in_tree():return
	_elapsed=minf(UPDATE_SECONDS*2,_elapsed+maxf(0.0,delta))
	if _elapsed<UPDATE_SECONDS:return
	_phase=fposmod(_phase+_elapsed,TAU*10000.0)
	_elapsed=0.0;_update_camera()
	_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	_render_updates+=1

func metrics()->Dictionary:
	return {"ready":_ready_scene,"active":_active,"triangles":_triangles,"mesh_instances":_mesh_instances,"surfaces":_surfaces,"authored_instances":_authored_instances,"authored_trees":_authored_tree_instances,"tree_r0":_tree_r0,"tree_r1":_tree_r1,"authored_crops":_authored_crops,"path_segments":_path_segments,"terrain_detail":is_instance_valid(_terrain_material),"missing_pack":_missing_pack,"yards":_active_yards,"farms":_active_farms,"viewport_pixels":_viewport.size.x*_viewport.size.y if is_instance_valid(_viewport) else 0,"render_updates":_render_updates,"camera":_camera.position if is_instance_valid(_camera) else Vector3.ZERO}
