extends RefCounted
## Gameplay-only local path definition. No new primary art or road capability.
## This appended blueprint uses the ordinary construction/production receipts.
const ID:="BLD-920001"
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
	return {"name":"Gravel-assisted pedestrian footpath","category":"Local infrastructure","description":"Eight-metre two-metre-wide Stone Age footpath, hand-prepared ground and finite pebble/gravel stock. Derived exterior follows surveyed terrain; not a separate Blender primary.","use":"Connect adjoining maintained pedestrian footpath segments. Connectivity is a local geometric graph, not NPC pathfinding, traffic, transport throughput or road speed.","find":"Use Build → Paths, assess drained ground and the 12° slope limit; water and occupied foundations are prohibited. Snap to nearby path edges or position manually.","acquire":"Plan a segment, allocate the ordinary work crew, and obtain the displayed materials from the existing resource owner. No instant construction or new stock.","status":"Independent-world verified gameplay-only path; Neolithic dirt road and other transport art remain separate.","era":"Stone Age","source":"pedestrian_path_catalog_v1"}

# Rotate authored local +X east/+Z south into geographic east/north.
static func geo_point(world,lat:float,lon:float,x:float,z:float,orientation:int)->Array:
	var angle:=deg_to_rad(float(orientation))
	return world.geodesic(lat,lon,x*cos(angle)-z*sin(angle),-x*sin(angle)-z*cos(angle))

static func sample_grid(world,lat:float,lon:float,orientation:int,day:int)->Array:
	if world==null or not world.has_method("geodesic") or not world.has_method("sample"):return []
	var rows:Array=[]
	for j in range(GRID_LONG+1):
		for i in range(GRID_WIDE+1):
			var x:float=WIDTH_M*(float(i)/GRID_WIDE-.5)
			var z:float=LENGTH_M*(float(j)/GRID_LONG-.5)
			var geo:=geo_point(world,lat,lon,x,z,orientation)
			if geo.size()!=2:return []
			var q:Dictionary=world.sample(float(geo[0]),float(geo[1]),day)
			if not q.get("height") is float and not q.get("height") is int:return []
			if not is_finite(float(q.height)) or not q.get("water") is String:return []
			rows.append(q)
	return rows

static func assess_site(world,lat:float,lon:float,orientation:int,day:int)->Dictionary:
	if absf(lat)>PI/2-POLE_GUARD_RAD:
		return {"result":"prohibited","slope_degrees":0.0,"submerged":false,"hazards":[],"path_error":"cardinal path orientation is unavailable within 32 m of a geographic pole"}
	var grid:=sample_grid(world,lat,lon,orientation,day)
	if grid.size()!=POINT_COUNT:return {"result":"prohibited","slope_degrees":INF,"submerged":false,"hazards":[],"path_error":"path terrain survey unavailable"}
	var center:Dictionary=grid[(GRID_LONG/2)*(GRID_WIDE+1)+GRID_WIDE/2]
	var submerged:=false;var slope:=0.0;var moisture:=0.0
	var hazards:Array=[]
	for j in range(GRID_LONG+1):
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
				if ii<0 or ii>GRID_WIDE or jj>GRID_LONG:continue
				var other:Dictionary=grid[jj*(GRID_WIDE+1)+ii]
				var span:=Vector2(float(offset.x)*WIDTH_M/GRID_WIDE,float(offset.y)*LENGTH_M/GRID_LONG).length()
				slope=maxf(slope,rad_to_deg(atan2(absf(float(q.height)-float(other.height)),span)))
	return {"result":"prohibited" if submerged or slope>MAX_SLOPE else "conditional" if moisture>.67 or not hazards.is_empty() else "suitable","slope_degrees":slope,"submerged":submerged,"height_m":float(center.height),"max_moisture":moisture,"soil":str(center.get("soil_type",center.get("soil","unknown"))),"landform":str(center.get("landform","terrain")),"water_distance_m":center.get("freshwater_distance_m",INF),"hazards":hazards}

# Read-only terrain projection; 15 height/color samples, no material production.
static func surface_samples(world,lat:float,lon:float,orientation:int,day:int,base_height:float)->Array:
	var grid:=sample_grid(world,lat,lon,orientation,day)
	if grid.size()!=POINT_COUNT:return []
	var rows:Array=[]
	for j in range(GRID_LONG+1):
		for i in range(GRID_WIDE+1):
			var q:Dictionary=grid[j*(GRID_WIDE+1)+i]
			var terrain:Color=q.get("surface_color",Color("#80745a"))
			var gravel:=Color("#9b9178").lerp(Color("#b1a58c"),float((j*7+i*3)%5)/5.0)
			var color:=gravel.lerp(terrain,0.32 if i==0 or i==GRID_WIDE else 0.12)
			rows.append([float(q.height)-base_height,clampf(color.r,0,1),clampf(color.g,0,1),clampf(color.b,0,1)])
	return rows

static func valid_surface(rows:Variant)->bool:
	if not rows is Array or rows.size()!=POINT_COUNT:return false
	for row in rows:
		if not row is Array or row.size()!=4:return false
		for i in range(4):
			var n=row[i]
			if not (n is int or n is float) or not is_finite(float(n)):return false
			if (i==0 and absf(float(n))>2000.0) or (i>0 and (float(n)<0 or float(n)>1)):return false
	return true

static func mesh_from_samples(rows:Array)->ArrayMesh:
	if not valid_surface(rows):return null
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for j in range(GRID_LONG+1):
		for i in range(GRID_WIDE+1):
			var q:Array=rows[j*(GRID_WIDE+1)+i]
			vertices.append(Vector3(WIDTH_M*(float(i)/GRID_WIDE-.5),float(q[0])+SURFACE_OFFSET,LENGTH_M*(float(j)/GRID_LONG-.5)))
			colors.append(Color(float(q[1]),float(q[2]),float(q[3]),1))
			uv.append(Vector2(float(i)*.5,float(j)))
	for j in range(GRID_LONG):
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
