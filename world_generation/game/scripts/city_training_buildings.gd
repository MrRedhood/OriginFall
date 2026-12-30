extends RefCounted
## Archived apprenticeship building identities and measured R0 footprints.
## V2 uses compact procedural exterior variants, not cold-art import.
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const IDS:=["BLD-000864","BLD-000865","BLD-000869"]
const NAMES:={"BLD-000864":"Carpentry Apprenticeship Workshop","BLD-000865":"Masonry Apprenticeship Workshop","BLD-000869":"Engineering Apprenticeship Workshop"}
const DIMS:={"BLD-000864":Vector2(26,21),"BLD-000865":Vector2(27,22),"BLD-000869":Vector2(30,24)}
static var _meshes:Dictionary={}
static func has(id:String)->bool:return id in IDS
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var dims:Vector2=DIMS[id];var engineering:=id=="BLD-000869";var masonry:=id=="BLD-000865"
	var mats:Dictionary={"river_pebble":36,"oak_branch":64}
	var walls:Dictionary={"oak_plank":48,"common_reed_fiber":40}
	if masonry:walls={"cut_limestone_block":40,"lime_mortar":24,"oak_plank":24}
	if engineering:walls={"fired_brick":72,"lime_mortar":36,"oak_plank":32,"glass_pane":18}
	return {"id":id,"name":NAMES[id],"era":"Industrial" if engineering else "Neolithic","width_m":dims.x,"depth_m":dims.y,"site_width_m":dims.x,"site_depth_m":dims.y,"max_slope_deg":7.0,"role":"training","capacity":8 if engineering else 4,"training_role":"construction","techs":["stone_tools","wood.basic","masonry","industrial_construction"] if engineering else ["stone_tools","wood.basic"],"stages":[{"name":"Survey and frame training workshop","labor_hours":96,"materials":mats},{"name":"Complete workshop exterior","labor_hours":180 if engineering else 96,"materials":walls}],"maintenance":{"oak_branch":6,"river_pebble":3},"wear_per_day":2,"workstation_tags":[],"site_rule":"drained","notes":"An operational construction training site enables the researched specialist construction-method bonus. It does not create workers or research points itself.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_training":true}
static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array:return {}
	var out:=base.duplicate(true);out.compatible_prefix_counts.append(out.records.size())
	for id in IDS:out.records.append(definition(id))
	return out
static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	return {"name":d.name,"category":"Building exterior","description":"%s, %d × %d metre measured archetype site. Compact V2 exterior variant."%[d.name,int(d.width_m),int(d.depth_m)],"use":d.notes,"find":"Clear drained, adequately level terrain.","acquire":"Research construction organization or mechanization, then build with finite materials and crew.","status":"Verified construction blueprint; operational training service enables actual construction bonus.","era":d.era,"source":"docs/production/city_research_upgrades_20261230.md"}
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var d:Vector2=DIMS[id];var x:=d.x/2;var z:=d.y/2
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone:=Color("#afa394");var timber:=Color("#896342");var roof:=Color("#666b64")
	var wall:=Color("#bdad90") if id=="BLD-000865" else Color("#b27752") if id=="BLD-000869" else timber
	Geometry._box(st,Vector3(-x,.0,-z),Vector3(x,.18,z),stone)
	Geometry._box(st,Vector3(-x+.6,.18,-z+.6),Vector3(x-.6,3.7,z-2.8),wall)
	Geometry._box(st,Vector3(-x+.25,3.7,-z+.3),Vector3(x-.25,4.15,z-2.3),roof)
	Geometry._box(st,Vector3(-x+2,4.15,-z+2),Vector3(x-2,4.9,z-4),roof.lightened(.13))
	Geometry._box(st,Vector3(-x+.7,3.2,z-2.8),Vector3(x-.7,3.44,z-.1),roof)
	for offset in [-.75,0.0,.75]:
		var at:=x*float(offset)
		Geometry._box(st,Vector3(at-.17,.18,z-.35),Vector3(at+.17,3.23,z-.1),timber)
		Geometry._box(st,Vector3(at-1.1,1.2,-z+.4),Vector3(at+1.1,2.8,-z+.65),Color("#49696e"))
		Geometry._box(st,Vector3(at-.08,1.2,-z+.35),Vector3(at+.08,2.8,-z+.65),wall)
	st.generate_normals()
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.91
	st.set_material(mat);var result:=st.commit();_meshes[id]=result;return result
