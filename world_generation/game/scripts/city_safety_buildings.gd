extends RefCounted
## Existing watchtower identity plus one original code-authored fixed exterior
## police station. No interiors, armed combat or decorative staffing claims.
const WATCH:="BLD-000036"
const POLICE:="BLD-920010"
const IDS:=[WATCH,POLICE]
static var _meshes:Dictionary={}
static func has(id:String)->bool:return id in IDS
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var police:=id==POLICE
	var w:=12.0 if police else 4.0;var d:=10.0 if police else 4.0
	var stages:Array=[{"name":"Prepare foundation and framing","labor_hours":64 if police else 24,"materials":{"river_pebble":32 if police else 8,"oak_branch":24 if police else 20}}]
	if police:stages.append({"name":"Walls, roof and public entrance","labor_hours":112,"materials":{"fired_brick":44,"lime_mortar":16,"oak_plank":20,"glass_pane":8}})
	else:stages.append({"name":"Observation platform and roof","labor_hours":32,"materials":{"oak_branch":18,"common_reed_fiber":12}})
	return {"id":id,"name":"Community Police Station" if police else "Timber Watchtower","era":"Classical" if police else "Neolithic","width_m":w,"depth_m":d,"site_width_m":w,"site_depth_m":d,"max_slope_deg":6.0 if police else 10.0,"role":"safety","capacity":4 if police else 2,"safety_staff":4 if police else 2,"safety_role":"police" if police else "watch","techs":["stone_tools","masonry"] if police else ["stone_tools","wood.basic"],"stages":stages,"maintenance":{"oak_branch":4 if police else 3,"river_pebble":2},"wear_per_day":2,"workstation_tags":[],"site_rule":"drained","notes":"Operational staffed safety service helps reduce theft risk and recover escrowed stock. Construction alone provides no active staff.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_safety":true}
static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array:return {}
	var out:=base.duplicate(true)
	out.compatible_prefix_counts.append(out.records.size())
	for id in IDS:out.records.append(definition(id))
	return out
static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	return {"name":d.name,"category":"Civilian facility exterior","description":"%s. %d × %d m exterior site; %d trained safety staff capacity."%[d.name,int(d.width_m),int(d.depth_m),int(d.safety_staff)],"use":d.notes,"find":"Build on clear, sufficiently level drained terrain near the settlement.","acquire":"Research safety technology, gather actual construction materials and assign crew.","status":"Buildable V2 safety exterior; operational staffing is required for safety effect.","era":d.era,"source":"docs/production/city_public_safety_20261230.md"}
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var timber:=Color("#855d3c");var stone:=Color("#9e9a87");var roof:=Color("#485d5b")
	if id==WATCH:
		for x in [-1.55,1.55]:
			for z in [-1.55,1.55]:
				_box(st,Vector3(x-.18,0,z-.18),Vector3(x+.18,5.3,z+.18),timber)
				_box(st,Vector3(x-.35,0,z-.35),Vector3(x+.35,.35,z+.35),stone)
		_box(st,Vector3(-1.9,4.6,-1.9),Vector3(1.9,4.9,1.9),timber)
		for z in [-1.8,1.8]:_box(st,Vector3(-1.9,4.9,z-.10),Vector3(1.9,5.75,z+.10),timber)
		for x in [-1.8,1.8]:_box(st,Vector3(x-.10,4.9,-1.9),Vector3(x+.10,5.75,1.9),timber)
		_box(st,Vector3(-1.98,6.45,-1.98),Vector3(1.98,6.75,1.98),roof)
		for i in 12:_box(st,Vector3(-.38,.3+i*.37,1.66),Vector3(.38,.39+i*.37,1.78),timber)
	else:
		_box(st,Vector3(-6,0,-5),Vector3(6,.22,5),stone)
		_box(st,Vector3(-5.65,.22,-4.55),Vector3(5.65,3.5,4.55),Color("#d5ccb4"))
		_box(st,Vector3(-5.9,3.5,-4.8),Vector3(5.9,3.78,4.8),roof)
		_box(st,Vector3(-1.3,.22,-4.65),Vector3(1.3,2.6,-4.5),Color("#364946"))
		for x in [-3.9,3.9]:
			_box(st,Vector3(x-.8,1.2,-4.65),Vector3(x+.8,2.6,-4.47),Color("#526f76"))
			_box(st,Vector3(x-.07,1.2,-4.7),Vector3(x+.07,2.6,-4.48),timber)
		for x in [-1.65,1.65]:_box(st,Vector3(x-.2,.22,-4.9),Vector3(x+.2,3.2,-4.5),stone)
		_box(st,Vector3(-2.1,3.15,-5),Vector3(2.1,3.44,-4.5),roof)
		_box(st,Vector3(-.65,2.7,-4.67),Vector3(.65,3.04,-4.5),Color("#b9a264"))
	st.generate_normals()
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.93
	st.set_material(mat);var result:=st.commit();_meshes[id]=result;return result
static func _box(st:SurfaceTool,a:Vector3,b:Vector3,color:Color)->void:
	var v:=[Vector3(a.x,a.y,a.z),Vector3(b.x,a.y,a.z),Vector3(b.x,b.y,a.z),Vector3(a.x,b.y,a.z),Vector3(a.x,a.y,b.z),Vector3(b.x,a.y,b.z),Vector3(b.x,b.y,b.z),Vector3(a.x,b.y,b.z)]
	st.set_color(color)
	for face in [[0,2,1,0,3,2],[4,5,6,4,6,7],[0,4,7,0,7,3],[1,2,6,1,6,5],[0,1,5,0,5,4],[3,7,6,3,6,2]]:
		for i in face:st.add_vertex(v[i])
