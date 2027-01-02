extends Control
## An original, bounded 3D menu diorama. It is never a saved world, grants no
## resources, consumes no world RNG and contains no gameplay simulation.
## One display viewport, one directional light, at most 15 rendering updates/s.
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const Piles=preload("res://game/scripts/starter_supply_piles.gd")
const ScreenGeometry=preload("res://game/scripts/physical_screen_geometry.gd")
const HOUSING_PACK:="res://game/building_assets/Early_Housing_002.glb"
const HOUSING_ROLES:=["BLD-000011_R1","BLD-000013_R1","BLD-000016_R1","BLD-000019_R1"]
const MAX_WIDTH:=960
const MAX_HEIGHT:=540
const MAX_PIXELS:=MAX_WIDTH*MAX_HEIGHT
const UPDATE_SECONDS:=1.0/15.0
const MAX_TRIANGLES:=24000
const MAX_MESH_INSTANCES:=18
const MAX_SURFACES:=32
var _viewport:SubViewport
var _display:TextureRect
var _scene:Node3D
var _camera:Camera3D
var _phase:=0.0
var _elapsed:=0.0
var _active:=false
var _generation:=0
var _scheduled:=false
var _static:=SurfaceTool.new()
var _static_triangles:=0
var _triangles:=0
var _mesh_instances:=0
var _surfaces:=0
var _authored_instances:=0
var _active_yards:=0
var _active_farms:=0
var _ready_scene:=false
var _render_updates:=0
var _season:=0
var _ground:StandardMaterial3D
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
	if not is_visible_in_tree():
		_generation+=1;_release()
	elif _active:
		_schedule()

func _schedule()->void:
	if _scheduled or _ready_scene:return
	_scheduled=true
	_build_later.call_deferred(_generation)

func _build_later(current:int)->void:
	# Let the original static art and home buttons paint first.
	await get_tree().process_frame
	_scheduled=false
	if not _active or not is_visible_in_tree():return
	if current!=_generation:_schedule();return
	_build()

func _release()->void:
	set_process(false)
	_ready_scene=false
	_elapsed=0.0
	if is_instance_valid(_display):_display.texture=null;remove_child(_display);_display.queue_free()
	if is_instance_valid(_viewport):
		_viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		remove_child(_viewport);_viewport.queue_free()
	_display=null;_viewport=null;_scene=null;_camera=null;_ground=null
	_static=SurfaceTool.new()
	_static_triangles=0;_triangles=0;_mesh_instances=0;_surfaces=0;_authored_instances=0;_active_yards=0;_active_farms=0

func _resize_display()->void:
	if not is_instance_valid(_viewport):return
	var transform:=ScreenGeometry.screen_from_local(self)
	var area:=Vector2(maxf(1.0,size.x*transform.x.length()),maxf(1.0,size.y*transform.y.length()))
	var factor:=minf(1.0,minf(float(MAX_WIDTH)/area.x,float(MAX_HEIGHT)/area.y))
	var target:=Vector2i(maxi(32,roundi(area.x*factor)),maxi(32,roundi(area.y*factor)))
	if _viewport.size!=target:
		_viewport.size=target
		_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func _tri(a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
	if _static_triangles+_triangles>=MAX_TRIANGLES-1200:return
	_static.set_color(col);_static.add_vertex(a)
	_static.set_color(col);_static.add_vertex(b)
	_static.set_color(col);_static.add_vertex(c)
	_static_triangles+=1

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color)->void:
	_tri(a,b,c,col);_tri(a,c,d,col)

func _tile(center:Vector3,half:Vector2,tint:Color)->void:
	_quad(center+Vector3(-half.x,0,-half.y),center+Vector3(half.x,0,-half.y),center+Vector3(half.x,0,half.y),center+Vector3(-half.x,0,half.y),tint)

func _box(center:Vector3,half:Vector3,tint:Color)->void:
	var v:Array[Vector3]=[]
	for z in [-1,1]:
		for y in [-1,1]:
			for x in [-1,1]:v.append(center+Vector3(x*half.x,y*half.y,z*half.z))
	_quad(v[0],v[1],v[3],v[2],tint.darkened(.10))
	_quad(v[4],v[6],v[7],v[5],tint)
	_quad(v[0],v[2],v[6],v[4],tint.darkened(.19))
	_quad(v[1],v[5],v[7],v[3],tint.darkened(.05))
	_quad(v[0],v[4],v[5],v[1],tint.darkened(.23))
	_quad(v[2],v[3],v[7],v[6],tint.lightened(.07))

func _tree(at:Vector3,height:float,variant:int)->void:
	# A small angular contact footprint, not a shadow draw pass.
	var ground_radius:=height*.26
	for i in 7:
		var a:=float(i)*TAU/7.0;var b:=float(i+1)*TAU/7.0
		_tri(at+Vector3.UP*.025,at+Vector3(cos(a)*ground_radius,.025,sin(a)*ground_radius),at+Vector3(cos(b)*ground_radius,.025,sin(b)*ground_radius),Color("#819966"))
	_box(at+Vector3.UP*height*.19,Vector3(height*.045,height*.19,height*.045),Color("#6b5136"))
	if variant%2==0:
		# Triangular branch whorls form original solid, low-poly pines.
		for n in 3:
			var y:=height*(.27+float(n)*.17)
			var radius:=height*(.31-float(n)*.065)
			var tip:=at+Vector3.UP*(y+height*.55)
			for k in 6:
				var a:=float(k)*TAU/6.0;var b:=float(k+1)*TAU/6.0
				var p:=at+Vector3(cos(a)*radius,y,sin(a)*radius)
				var q:=at+Vector3(cos(b)*radius,y,sin(b)*radius)
				_tri(p,q,tip,Color("#407b51").lightened(.07*float((n+k)%3)))
				_tri(q,p,at+Vector3.UP*y,Color("#355c3e"))
	else:
		# Angular deciduous crowns, with a darker base and sunlit facets.
		var r:=height*.34;var y:=height*.65
		var top:=at+Vector3.UP*height
		var low:=at+Vector3.UP*height*.3
		for i in 7:
			var a:=float(i)*TAU/7.0;var b:=float(i+1)*TAU/7.0
			var p:=at+Vector3(cos(a)*r,y,sin(a)*r)
			var q:=at+Vector3(cos(b)*r,y,sin(b)*r)
			_tri(p,q,top,Color("#83a553").lightened(.075*float(i%3)))
			_tri(q,p,low,Color("#618a47").darkened(.045*float(i%3)))

func _cottage(at:Vector3,w:float,d:float,style:int)->void:
	# Original bounded fallback art for developer fixtures with no GLB pack.
	# Uses the same town scale but never advertises a real completed building.
	var h:=w*.48;var peak:=h+w*.37;var x:=w*.5;var z:=d*.5
	var wall:=Color("#e3c790").lerp(Color("#b9af8a"),float(style%3)*.25)
	var roof:=Color("#ae683b").lerp(Color("#a87947"),float(style%3)*.20)
	_box(at+Vector3.UP*.16,Vector3(x+.18,.15,z+.18),Color("#867e6f"))
	_box(at+Vector3.UP*(h*.5+.16),Vector3(x,h*.5,z),wall)
	for side in [-1,1]:
		var flank:=float(side)
		_tri(at+Vector3(-x,h+.16,flank*z),at+Vector3(x,h+.16,flank*z),at+Vector3(0,peak+.16,flank*z),wall)
		_quad(at+Vector3(flank*(x+.42),h+.06,-z-.45),at+Vector3(flank*(x+.42),h+.06,z+.45),at+Vector3(0,peak+.22,z+.45),at+Vector3(0,peak+.22,-z-.45),roof.lightened(.08 if side==1 else .0))
		# Timber framing and small recessed colored windows.
		for end in [-1,1]:
			_box(at+Vector3(float(end)*(x-.15),h*.5+.16,flank*(z+.04)),Vector3(.13,h*.5,.10),Color("#79563e"))
			_box(at+Vector3(flank*(x+.06),h*.5+.16,float(end)*z*.4),Vector3(.08,.54,.48),Color("#425753"))
		_box(at+Vector3(0,h-.10,flank*(z+.05)),Vector3(x,.12,.10),Color("#79563e"))
	_box(at+Vector3(0,.88,z+.075),Vector3(.49,.72,.08),Color("#74503a"))
	_box(at+Vector3(x*.55,peak-.38,-z*.55),Vector3(.23,.87,.23),Color("#8b7760"))

func _shadow_patch(at:Vector3,w:float,d:float)->void:
	_tile(at+Vector3(.20,.033,.32),Vector2(w*.57,d*.62),Color("#82966a"))

func _fence_line(a:Vector3,b:Vector3)->void:
	var count:=maxi(1,ceili(a.distance_to(b)/2.5))
	for i in range(count+1):
		var p:=a.lerp(b,float(i)/count)
		_box(p+Vector3.UP*.52,Vector3(.075,.52,.075),Color("#7d6547"))
	var mid:=(a+b)*.5;var diff:=b-a
	for y in [.32,.76]:
		_box(mid+Vector3.UP*y,Vector3(absf(diff.x)*.5+.055,.065,absf(diff.z)*.5+.055),Color("#9a7952"))

static func _mesh_faces(mesh:Mesh)->int:
	var count:=0
	for i in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:continue
		var arrays:=mesh.surface_get_arrays(i)
		if arrays.size()!=Mesh.ARRAY_MAX:continue
		var indices:Variant=arrays[Mesh.ARRAY_INDEX]
		var vertices:Variant=arrays[Mesh.ARRAY_VERTEX]
		count+=int((indices.size() if indices!=null and indices.size()>0 else vertices.size())/3.0)
	return count

func _add_mesh(mesh:Mesh,at:Vector3,scale:Vector3=Vector3.ONE,authored:bool=false,static_final:bool=false)->bool:
	if mesh==null:return false
	var n:=_mesh_faces(mesh)
	if n<=0 or _mesh_instances>=MAX_MESH_INSTANCES-(0 if static_final else 1) or _triangles+n+(0 if static_final else _static_triangles)>MAX_TRIANGLES or _surfaces+mesh.get_surface_count()+(0 if static_final else 1)>MAX_SURFACES:return false
	var node:=MeshInstance3D.new()
	node.mesh=mesh;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position=at;node.scale=scale;_scene.add_child(node)
	_triangles+=n;_mesh_instances+=1;_surfaces+=mesh.get_surface_count()
	if authored:_authored_instances+=1
	return true

func _housing()->Dictionary:
	var meshes:Dictionary={}
	# Use one existing asset pack only. IGNORE prevents retaining every
	# unused mesh in a global menu cache once returning to the simulation.
	if not ResourceLoader.exists(HOUSING_PACK,"PackedScene"):return meshes
	var packed:=ResourceLoader.load(HOUSING_PACK,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if packed==null:return meshes
	var imported:=packed.instantiate()
	for role in HOUSING_ROLES:
		var node:=imported.find_child(role,true,false) as MeshInstance3D
		if node!=null and node.mesh!=null and _mesh_faces(node.mesh)<=1600:
			meshes[role]=node.mesh
	imported.free()
	return meshes

func _house(at:Vector3,w:float,d:float,style:int,meshes:Dictionary)->void:
	_shadow_patch(at,w,d)
	var key:String=HOUSING_ROLES[style%HOUSING_ROLES.size()]
	if meshes.has(key):
		var mesh:Mesh=meshes[key]
		var bounds:=mesh.get_aabb()
		if bounds.size.x>0.4 and bounds.size.z>0.4:
			var factor:=minf(w/bounds.size.x,d/bounds.size.z)
			var scale:=Vector3.ONE*factor
			var center:=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)*factor
			if _add_mesh(mesh,at-center,scale,true):return
	_cottage(at,w,d,style)

func _build()->void:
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
	env.ambient_light_color=Color("#e2e9d2");env.ambient_light_energy=.75
	var world:=WorldEnvironment.new();world.environment=env;_scene.add_child(world)
	var sunlight:=DirectionalLight3D.new()
	sunlight.rotation_degrees=Vector3(-58,-32,0);sunlight.light_color=Color("#fff1d2");sunlight.light_energy=.98
	sunlight.shadow_enabled=false;_scene.add_child(sunlight)
	_camera=Camera3D.new();_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	_camera.size=43;_camera.near=.5;_camera.far=190;_scene.add_child(_camera);_camera.current=true
	_static.begin(Mesh.PRIMITIVE_TRIANGLES);_static.set_smooth_group(-1)
	# Small contiguous grassland with a two-tone riverbank, roads and tilled fields.
	for z in range(-10,11):
		for x in range(-10,11):
			var tint:=Color("#a4bc87").lerp(Color("#90ac72"),_rng.randf()*.42)
			_tile(Vector3(x*8,-.05,z*8),Vector2(4,4),tint)
	_box(Vector3(-27,-.02,0),Vector3(6,.045,84),Color("#b8ae84"))
	_box(Vector3(-29,.01,0),Vector3(4,.035,84),Color("#70b4c5"))
	_box(Vector3(-29,.055,3),Vector3(5,.08,1.55),Color("#83684b"))
	for i in 10:
		_box(Vector3(-33+float(i)*.88,.18,3),Vector3(.4,.07,1.48),Color("#b49b76"))
	var road:=Color("#b7a98a")
	_box(Vector3(1,.015,2),Vector3(35,.045,1.25),road)
	_box(Vector3(8,.015,-2),Vector3(1.12,.045,22),road)
	_box(Vector3(-6,.015,1),Vector3(1.0,.045,24),road.lightened(.03))
	_box(Vector3(8,.018,14),Vector3(15,.044,1.02),road)
	var meshes:=_housing()
	var houses:=[[-19.0,-6.0,7.1,5.2],[-12.0,9.0,7.0,5.7],[-15.0,-17.0,8.0,6.0],[1.0,-7.0,7.3,5.8],[15.0,-7.0,7.5,5.5],[15.0,9.0,8.0,6.3],[25.0,9.0,7.0,6.0],[2.0,21.0,8.3,6.5],[25.0,-5.0,7.0,5.4]]
	for i in houses.size():
		var h:Array=houses[i]
		_house(Vector3(h[0],0,h[1]),h[2],h[3],i,meshes)
	## The shipping game has these procedural plot assets. One illustrative,
	## non-authoritative dry yard and two actual farm meshes use them directly.
	var yard_at:=Vector3(0,.08,8)
	if _add_mesh(Plots.mesh(Plots.STORAGE_YARD,10,8),yard_at):_active_yards+=1
	var stocks:=[{"resource":"oak_branch","units":78},{"resource":"river_pebble","units":42},{"resource":"willow_twig","units":30},{"resource":"common_reed_fiber","units":55}]
	_add_mesh(Piles.mesh(stocks,10,8),yard_at+Vector3.UP*.12)
	# Wider, tiered demonstration of visibly stocked open storage; the
	# actual gameplay supplies above are clearly decorative sample counts.
	for i in 4:
		var base_at:=yard_at+Vector3(-3.5+float(i)*2.25,.12,-2.1)
		_box(base_at+Vector3.UP*.08,Vector3(.81,.065,.62),Color("#806648"))
		for layer in 2+(i%2):
			for j in 3:
				for row in 2:
					_box(base_at+Vector3(float(j-1)*.51,.23+float(layer)*.28,(float(row)-.5)*.53),Vector3(.245,.13,.25),Color("#ad8554").lightened(float(layer)*.045) if i<2 else Color("#9faaa1").darkened(float(j%2)*.05))
	_fence_line(Vector3(-21,.06,16),Vector3(-9,.06,16))
	_fence_line(Vector3(-21,.06,16),Vector3(-21,.06,27))
	_fence_line(Vector3(-21,.06,27),Vector3(-9,.06,27))
	_fence_line(Vector3(-9,.06,16),Vector3(-9,.06,27))
	if _add_mesh(Plots.mesh("PBL-000115",11,10),Vector3(-15,.06,21.5)):_active_farms+=1
	if _add_mesh(Plots.mesh("PBL-000115",10,9),Vector3(27,.06,-17)):_active_farms+=1
	for x in 7:
		for z in 6:
			var p:=Vector3(-19.7+x*1.52,.27,17.3+z*1.56)
			_box(p,Vector3(.19,.21,.19),Color("#8e9e4b"))
	for z in 7:
		for x in 5:
			_box(Vector3(23+x*1.7,.25,-21.2+z*1.16),Vector3(.26,.23,.2),Color("#c39d49"))
	# Dense edge groves with exact bounded original silhouettes. Internal
	# clearings are not filled by cosmetic duplicate trees.
	var tree_points:=[Vector2(-22,-24),Vector2(-19,-31),Vector2(-8,-25),Vector2(-3,-25),Vector2(7,-27),Vector2(13,-24),Vector2(19,-28),Vector2(30,-26),Vector2(34,-22),Vector2(37,-15),Vector2(38,-6),Vector2(35,5),Vector2(35,18),Vector2(32,28),Vector2(25,29),Vector2(15,28),Vector2(9,32),Vector2(-4,29),Vector2(-24,30),Vector2(-23,24),Vector2(-39,15),Vector2(-39,-7),Vector2(-39,-19),Vector2(-1,-16),Vector2(3,17),Vector2(20,18),Vector2(22,0),Vector2(1,-1),Vector2(-9,-3),Vector2(-10,-12),Vector2(-20,-27),Vector2(-15,-33),Vector2(-5,-30),Vector2(14,-33),Vector2(23,-31),Vector2(35,-28),Vector2(41,-19),Vector2(42,-5),Vector2(38,12),Vector2(37,24),Vector2(20,33),Vector2(-8,34),Vector2(-20,34),Vector2(-42,18)]
	for i in tree_points.size():
		var p:Vector2=tree_points[i]
		_tree(Vector3(p.x,0,p.y),4.7+_rng.randf()*4.4,i)
	for i in 8:
		var x:float=-17+float(i)*5.4
		var p:=Vector3(x,0,2.0+sin(float(i))*0.6)
		# Tiny decorative silhouettes; no actors, scripts or citizen authority.
		_box(p+Vector3.UP*.40,Vector3(.13,.24,.11),Color("#567484").lerp(Color("#b17b52"),float(i%3)*.35))
		_box(p+Vector3.UP*.72,Vector3(.10,.09,.10),Color("#b88e70"))
	_static.generate_normals()
	_ground=StandardMaterial3D.new()
	_ground.vertex_color_use_as_albedo=true;_ground.roughness=1.0
	_ground.cull_mode=BaseMaterial3D.CULL_DISABLED
	_static.set_material(_ground)
	var mesh:=_static.commit()
	_add_mesh(mesh,Vector3.ZERO,Vector3.ONE,false,true)
	_static=SurfaceTool.new()
	_display=TextureRect.new();_display.name="ScenicCameraView"
	_display.texture=_viewport.get_texture()
	_display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_display.stretch_mode=TextureRect.STRETCH_SCALE
	_display.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(_display)
	_ready_scene=true;_apply_season();_resize_display()
	_update_camera();_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	set_process(true)

func _apply_season()->void:
	if not is_instance_valid(_ground):return
	_ground.albedo_color=[Color(1.0,1.0,.96),Color(1.0,.98,.88),Color(1.0,.95,.86),Color(.88,.95,1.0)][_season]

func _update_camera()->void:
	if not is_instance_valid(_camera):return
	# Long coherent path, no snap/cut or input movement, genuine parallax.
	var angle:=.70+sin(_phase*.035)*.30
	var focus:=Vector3(3.0+sin(_phase*.061)*7.5,0,2.0+cos(_phase*.049)*5.0)
	_camera.position=focus+Vector3(sin(angle)*48.0,47.0,cos(angle)*48.0)
	_camera.look_at(focus,Vector3.UP)

func _process(delta:float)->void:
	if not _ready_scene or not _active or not is_visible_in_tree():return
	_elapsed=minf(UPDATE_SECONDS*2,_elapsed+maxf(0.0,delta))
	if _elapsed<UPDATE_SECONDS:return
	_phase=fposmod(_phase+_elapsed,TAU*10000.0)
	_elapsed=0.0;_update_camera()
	_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	_render_updates+=1

func metrics()->Dictionary:
	return {"ready":_ready_scene,"active":_active,"triangles":_triangles,"mesh_instances":_mesh_instances,"surfaces":_surfaces,"authored_instances":_authored_instances,"yards":_active_yards,"farms":_active_farms,"viewport_pixels":_viewport.size.x*_viewport.size.y if is_instance_valid(_viewport) else 0,"render_updates":_render_updates,"camera":_camera.position if is_instance_valid(_camera) else Vector3.ZERO}
