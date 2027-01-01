extends RefCounted
## Exact local pedestrian path and Neolithic dirt road construction definitions.
## Terrain-following runtime mesh is a projection, never an additional primary art asset.
## This appended blueprint uses the ordinary construction/production receipts.
const Paved=preload("res://game/scripts/city_paved_road_variants.gd")
const ID:="BLD-920001"
const ROAD_ID:="BLD-000038"
const ROAD_WIDTH_M:=3.0
const ROAD_LENGTH_M:=100.0
const ROAD_MAX_SLOPE:=8.0
const ROAD_GRID_LONG:=50
const ROAD_POLE_GUARD_RAD:=1024.0/892062058.0763855
const WIDTH_M:=2.0
const LENGTH_M:=8.0
const MAX_SLOPE:=12.0
const SNAP_RADIUS_M:=2.5
const EDGE_TOLERANCE_M:=0.20
const INTERSECTION_EPS_M:=0.02
const GRID_WIDE:=2
const GRID_LONG:=4
const POINT_COUNT:=15
const SURFACE_OFFSET:=0.065
# Cardinal path orientation is singular exactly at a pole; this narrow
# game rule avoids claiming pole-crossing rectilinear route geometry.
const POLE_GUARD_RAD:=32.0/892062058.0763855
static var _shared_material:Material

static func definition()->Dictionary:
	return {"id":ID,"name":"Gravel-assisted pedestrian footpath","era":"Stone Age","width_m":WIDTH_M,"depth_m":LENGTH_M,"site_width_m":WIDTH_M,"site_depth_m":LENGTH_M,"max_slope_deg":MAX_SLOPE,"capacity":0,"role":"path","techs":["stone_tools","stone.aggregate"],"stages":[{"name":"Prepare packed bed","labor_hours":8,"materials":{"river_pebble":6,"river_gravel":4}},{"name":"Dress walking surface","labor_hours":8,"materials":{"river_gravel":8}}],"maintenance":{"river_gravel":2},"wear_per_day":12,"workstation_tags":[],"site_rule":"drained","notes":"Abstract pedestrian path only; no carts, roads, travel speed, traffic or logistics. Stone Age handwork with finite game-stock gravel/pebbles. Existing Neolithic BLD-000038 is not unlocked.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_path":true,"source":"pedestrian_path_catalog_v1"}

static func road_definition()->Dictionary:
	# Canonical 100 × 3 m BLD-000038 exterior dimensions. Existing authored
	# flat art stays in the asset catalog; its gameplay surface must conform
	# to the actual surveyed land. Materials/labor are abstract game balancing
	# values; soil in situ is compacted, not magically credited to inventory.
	return {"id":ROAD_ID,"name":"Dirt Road Segment","era":"Neolithic","width_m":ROAD_WIDTH_M,"depth_m":ROAD_LENGTH_M,"site_width_m":ROAD_WIDTH_M,"site_depth_m":ROAD_LENGTH_M,"max_slope_deg":ROAD_MAX_SLOPE,"capacity":0,"role":"road","techs":["stone_tools","stone.aggregate","wood.basic"],"stages":[{"name":"Prepare and drain roadbed","labor_hours":48,"materials":{"river_pebble":80,"river_gravel":40}},{"name":"Compact earthen surface","labor_hours":48,"materials":{"river_gravel":160}}],"maintenance":{"river_gravel":16},"wear_per_day":18,"workstation_tags":[],"site_rule":"drained","notes":"Canonical BLD-000038 100 × 3 m packed-earth dirt road. Geometry and maintained adjacency only; no vehicle movement, speed, traffic, haulage or logistics systems.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_path":true,"source":"neolithic_road_catalog_v1","art_reference_id":ROAD_ID}

static func is_route(id:String)->bool:return id==ID or id==ROAD_ID or Paved.has(id)
static func is_road(id:String)->bool:return id==ROAD_ID or Paved.has(id)
static func speed_for(id:String)->float:return Paved.speed(id) if Paved.has(id) else 1.5 if id==ROAD_ID else 1.25
static func definition_for(id:String)->Dictionary:
	return definition() if id==ID else road_definition() if id==ROAD_ID else Paved.definition(id)
static func dimensions(id:String)->Vector2:
	return Paved.dimensions(id) if Paved.has(id) else Vector2(ROAD_WIDTH_M,ROAD_LENGTH_M) if id==ROAD_ID else Vector2(WIDTH_M,LENGTH_M)
static func grid_long(id:String)->int:return maxi(2,ceili(Paved.dimensions(id).y/2.0)) if Paved.has(id) else ROAD_GRID_LONG if id==ROAD_ID else GRID_LONG
static func max_slope(id:String)->float:return Paved.slope(id) if Paved.has(id) else ROAD_MAX_SLOPE if id==ROAD_ID else MAX_SLOPE
static func point_count(id:String)->int:return (grid_long(id)+1)*(GRID_WIDE+1)

static func expand_road(base:Dictionary)->Dictionary:
	if not base.get("records") is Array or base.records.is_empty():return {}
	var have_footpath:=false
	for d in base.records:
		if not d is Dictionary or not d.has("id") or d.id==ROAD_ID:return {}
		if d.id==ID:have_footpath=d==definition()
	if not have_footpath:return {}
	var out:=base.duplicate(true)
	var prefixes:Array=out.get("compatible_prefix_counts",[])
	prefixes.append(base.records.size());out.compatible_prefix_counts=prefixes
	out.records.append(road_definition())
	return out

static func road_profile()->Dictionary:
	return {"name":"Dirt Road Segment","category":"Local infrastructure","description":"Canonical Neolithic 100 × 3 m compacted earthen road with drainage preparation and finite pebble/gravel game stock. Original exterior art exists; runtime uses a surveyed ground surface rather than suspending a flat mesh above terrain.","use":"Connect homes and workplaces along maintained edges. Job matching estimates walking at 1.5× speed on dirt roads. No simulated vehicle speed or freight bonus.","find":"Use Build → Roads once the governing simulation provides Neolithic era and required stone/wood knowledge; 8° local slope limit, suitable drained ground, no water or occupied footprints. Roads cannot yet cross water via bridges.","acquire":"Allocate ordinary crew and reserve two material stages after validated era and site assessment. No stock created by placing a road.","status":"Verified original visual identity; independent starting scenario remains Stone Age, so this blueprint stays locked until an authoritative era provider advances.","era":"Neolithic","source":"neolithic_road_catalog_v1"}

static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array or base.records.is_empty():return {}
	for d in base.records:
		if not d is Dictionary or not d.has("id") or d.id==ID:return {}
	var out:=base.duplicate(true)
	var prefixes:Array=out.get("compatible_prefix_counts",[])
	prefixes.append(base.records.size())
	out.compatible_prefix_counts=prefixes
	out.records.append(definition())
	return out

static func profile()->Dictionary:
	return {"name":"Gravel-assisted pedestrian footpath","category":"Local infrastructure","description":"Eight-metre two-metre-wide Stone Age footpath, hand-prepared ground and finite pebble/gravel stock. Derived exterior follows surveyed terrain; not a separate Blender primary.","use":"Connect homes and workplaces along maintained edges. Job matching estimates walking at 1.25× speed on footpaths. Character animation and freight remain unchanged.","find":"Use Build → Paths, assess drained ground and the 12° slope limit; water and occupied foundations are prohibited. Snap to nearby path edges or position manually.","acquire":"Plan a segment, allocate the ordinary work crew, and obtain the displayed materials from the existing resource owner. No instant construction or new stock.","status":"Independent-world verified gameplay-only path; Neolithic dirt road and other transport art remain separate.","era":"Stone Age","source":"pedestrian_path_catalog_v1"}

# Rotate authored local +X east/+Z south into geographic east/north.
static func geo_point(world,lat:float,lon:float,x:float,z:float,orientation:int)->Array:
	var angle:=deg_to_rad(float(orientation))
	return world.geodesic(lat,lon,x*cos(angle)-z*sin(angle),-x*sin(angle)-z*cos(angle))

static func sample_grid(world,lat:float,lon:float,orientation:int,day:int,id:String=ID)->Array:
	if not is_route(id) or world==null or not world.has_method("geodesic") or not world.has_method("sample"):return []
	var dims:=dimensions(id);var length_steps:=grid_long(id)
	var rows:Array=[]
	for j in range(length_steps+1):
		for i in range(GRID_WIDE+1):
			var x:float=dims.x*(float(i)/GRID_WIDE-.5)
			var z:float=dims.y*(float(j)/length_steps-.5)
			var geo:=geo_point(world,lat,lon,x,z,orientation)
			if geo.size()!=2:return []
			var q:Dictionary=world.sample(float(geo[0]),float(geo[1]),day)
			if not q.get("height") is float and not q.get("height") is int:return []
			if not is_finite(float(q.height)) or not q.get("water") is String:return []
			rows.append(q)
	return rows

static func assess_site(world,lat:float,lon:float,orientation:int,day:int,id:String=ID)->Dictionary:
	var pole_guard:=ROAD_POLE_GUARD_RAD if id==ROAD_ID else POLE_GUARD_RAD
	if absf(lat)>PI/2-pole_guard:
		return {"result":"prohibited","slope_degrees":0.0,"submerged":false,"hazards":[],"path_error":"cardinal route orientation is unavailable near a geographic pole (1024 m guard)" if id==ROAD_ID else "cardinal path orientation is unavailable within 32 m of a geographic pole"}
	var dims:=dimensions(id);var length_steps:=grid_long(id)
	var grid:=sample_grid(world,lat,lon,orientation,day,id)
	if grid.size()!=point_count(id):return {"result":"prohibited","slope_degrees":INF,"submerged":false,"hazards":[],"path_error":"path terrain survey unavailable"}
	var center:Dictionary=grid[(length_steps/2)*(GRID_WIDE+1)+GRID_WIDE/2]
	var submerged:=false;var slope:=0.0;var moisture:=0.0
	var hazards:Array=[]
	for j in range(length_steps+1):
		for i in range(GRID_WIDE+1):
			var q:Dictionary=grid[j*(GRID_WIDE+1)+i]
			submerged=submerged or str(q.water)!="none"
			var m:Variant=q.get("soil_moisture",q.get("moisture",0.5))
			if not (m is float or m is int) or not is_finite(float(m)):
				return {"result":"prohibited","slope_degrees":INF,"submerged":submerged,"hazards":[],"path_error":"path soil survey unavailable"}
			moisture=maxf(moisture,float(m))
			for h in q.get("hazards",[]):
				if str(h) not in hazards:hazards.append(str(h))
			# Slope across every adjacent cardinal/diagonal interval, not a square
			# around the path or a long-distance average that misses short ridges.
			for offset in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),Vector2i(-1,1)]:
				var ii:int=i+offset.x;var jj:int=j+offset.y
				if ii<0 or ii>GRID_WIDE or jj>length_steps:continue
				var other:Dictionary=grid[jj*(GRID_WIDE+1)+ii]
				var span:=Vector2(float(offset.x)*dims.x/GRID_WIDE,float(offset.y)*dims.y/length_steps).length()
				slope=maxf(slope,rad_to_deg(atan2(absf(float(q.height)-float(other.height)),span)))
	return {"result":"prohibited" if submerged or slope>max_slope(id) else "conditional" if moisture>.67 or not hazards.is_empty() else "suitable","slope_degrees":slope,"submerged":submerged,"height_m":float(center.height),"max_moisture":moisture,"soil":str(center.get("soil_type",center.get("soil","unknown"))),"landform":str(center.get("landform","terrain")),"water_distance_m":center.get("freshwater_distance_m",INF),"hazards":hazards}

# Read-only terrain projection; one bounded sample from a known route.
# Shared by complete footpath projection and incremental roadbed preparation.
static func surface_sample(world,lat:float,lon:float,orientation:int,day:int,base_height:float,id:String,index:int)->Array:
	if not is_route(id) or index<0 or index>=point_count(id):return []
	var dims:=dimensions(id);var length_steps:=grid_long(id)
	var j:=index/(GRID_WIDE+1);var i:=index%(GRID_WIDE+1)
	var x:float=dims.x*(float(i)/GRID_WIDE-.5);var z:float=dims.y*(float(j)/length_steps-.5)
	var geo:=geo_point(world,lat,lon,x,z,orientation)
	if geo.size()!=2:return []
	var q:Dictionary=world.sample(float(geo[0]),float(geo[1]),day)
	if not (q.get("height") is float or q.get("height") is int) or not is_finite(float(q.height)) or not q.get("water") is String:return []
	var terrain:Color=q.get("surface_color",Color("#80745a"))
	var gravel:=Color("#9b9178").lerp(Color("#b1a58c"),float((j*7+i*3)%5)/5.0)
	if id==ROAD_ID:
		gravel=Color("#86714f").lerp(Color("#a18b65"),float((j*7+i*3)%5)/5.0)
	if Paved.has(id):gravel=Paved.paving_color(id,j,i)
	var color:=gravel.lerp(terrain,0.32 if i==0 or i==GRID_WIDE else 0.12)
	return [float(q.height)-base_height,clampf(color.r,0,1),clampf(color.g,0,1),clampf(color.b,0,1)]

static func surface_samples(world,lat:float,lon:float,orientation:int,day:int,base_height:float,id:String=ID)->Array:
	if not is_route(id):return []
	var rows:Array=[]
	for index in range(point_count(id)):
		var sample:=surface_sample(world,lat,lon,orientation,day,base_height,id,index)
		if sample.is_empty():return []
		rows.append(sample)
	return rows

static func valid_surface(rows:Variant,id:String=ID)->bool:
	if not is_route(id) or not rows is Array or rows.size()!=point_count(id):return false
	for row in rows:
		if not row is Array or row.size()!=4:return false
		for i in range(4):
			var n=row[i]
			if not (n is int or n is float) or not is_finite(float(n)):return false
			if (i==0 and absf(float(n))>2000.0) or (i>0 and (float(n)<0 or float(n)>1)):return false
	return true

static func mesh_from_samples(rows:Array,id:String=ID)->ArrayMesh:
	if not valid_surface(rows,id):return null
	var dims:=dimensions(id);var length_steps:=grid_long(id)
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for j in range(length_steps+1):
		for i in range(GRID_WIDE+1):
			var q:Array=rows[j*(GRID_WIDE+1)+i]
			vertices.append(Vector3(dims.x*(float(i)/GRID_WIDE-.5),float(q[0])+SURFACE_OFFSET,dims.y*(float(j)/length_steps-.5)))
			colors.append(Color(float(q[1]),float(q[2]),float(q[3]),1))
			uv.append(Vector2(float(i)*.5,float(j)))
	for j in range(length_steps):
		for i in range(GRID_WIDE):
			var a:=j*(GRID_WIDE+1)+i
			indices.append_array(PackedInt32Array([a,a+GRID_WIDE+1,a+1,a+1,a+GRID_WIDE+1,a+GRID_WIDE+2]))
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_COLOR]=colors;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_INDEX]=indices
	var surface:=SurfaceTool.new();surface.create_from_arrays(arrays);surface.generate_normals()
	var mesh:=surface.commit()
	if _shared_material==null and ResourceLoader.exists("res://game/assets/terrain_detail.png"):
		var gravel:=ShaderMaterial.new();gravel.shader=preload("res://game/scripts/pedestrian_path_surface.gdshader");gravel.set_shader_parameter("terrain_grain",load("res://game/assets/terrain_detail.png"));_shared_material=gravel
	elif _shared_material==null:
		var fallback:=StandardMaterial3D.new();fallback.vertex_color_use_as_albedo=true;fallback.roughness=.96;fallback.cull_mode=BaseMaterial3D.CULL_DISABLED;_shared_material=fallback
	mesh.surface_set_material(0,_shared_material)
	return mesh
