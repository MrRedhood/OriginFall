extends RefCounted
## Measured existing civilian loading facilities and human-carried vehicles.
## Only these two early depots and non-wheeled load carriers are operational.
## No other vehicle, road speed, income, animal power or future service is implied.
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const LOADING="BLD-000751"
const TERMINAL="BLD-000761"
const IDS:=[LOADING,TERMINAL]
const SLEDGE="VEH-000002"
const BARROW="VEH-000004"
const VEHICLES:=[SLEDGE,BARROW]
const CAPACITY:={LOADING:160,TERMINAL:320}
const MAX_LOT:={LOADING:24,TERMINAL:24}
const VEHICLE_ROWS:={
	SLEDGE:{"name":"Drag sledge","era":"Stone Age","techs":["wood.basic"],"materials":{"oak_branch":12,"willow_twig":4,"common_reed_fiber":4},"assembly_days":1,"load":12,"crew":1,"travel_m":60,"r0_triangles":220,"r1_triangles":164},
	BARROW:{"name":"Hand barrow","era":"Neolithic","techs":["wood.basic","fiber.prepare"],"materials":{"oak_branch":16,"willow_twig":8,"common_reed_fiber":8},"assembly_days":2,"load":24,"crew":2,"travel_m":80,"r0_triangles":284,"r1_triangles":92}
}
const VEHICLE_SOURCE:="docs/assets/vehicles/vehicles_humanpowered_001_manifest.json"
const VEHICLE_PACK:="res://vehicle_assets/Vehicles_HumanPowered_001.glb"
static var _meshes:Dictionary={}
static func has(id:String)->bool:return id in IDS
static func can_assemble(id:String)->bool:return id==LOADING
static func capacity(id:String)->int:return int(CAPACITY.get(id,0))
static func lot_limit(id:String)->int:return int(MAX_LOT.get(id,0))
static func vehicle(id:String)->Dictionary:
	if not VEHICLE_ROWS.has(id):return {}
	var row:Dictionary=VEHICLE_ROWS[id].duplicate(true);row["id"]=id
	row["source"]=VEHICLE_SOURCE;row["art_pack"]=VEHICLE_PACK;row["near_node"]=id+"_R0";row["far_node"]=id+"_R1"
	return row
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var loading:=id==LOADING
	var w:=15.0 if loading else 20.0;var d:=13.0 if loading else 16.0
	return {"id":id,"name":"Footpath Loading Depot" if loading else "Footpath Transfer Terminal","era":"Stone Age" if loading else "Neolithic","role":"storage","capacity":capacity(id),"width_m":w,"depth_m":d,"site_width_m":w,"site_depth_m":d,"max_slope_deg":7.0,"site_rule":"drained","wear_per_day":5,"techs":["stone_tools","wood.basic","fiber.prepare"],"stages":[{"name":"Level cargo court","labor_hours":48 if loading else 64,"materials":{"river_pebble":20 if loading else 30,"oak_branch":24 if loading else 32}},{"name":"Fit sheltered loading area","labor_hours":80 if loading else 120,"materials":{"oak_branch":48 if loading else 68,"willow_twig":12 if loading else 20,"common_reed_fiber":20 if loading else 28}}],"maintenance":{"oak_branch":4,"common_reed_fiber":2},"workstation_tags":[],"notes":"Finite local dry cargo storage and human-powered haul endpoint. "+("Assemble paid sledges and hand barrows here." if loading else "Receive and forward whole, reserved cargo lots.")+" No free stock, no powered vehicles or automatic travel.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_haul_endpoint":true,"source":"assets/qa/transport_loading_depots_076_manifest.json" if loading else "assets/qa/transport_transfer_terminals_077_manifest.json"}
static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array or base.records.is_empty():return {}
	var out:=base.duplicate(true)
	var prefixes:Array=out.get("compatible_prefix_counts",[]);prefixes.append(out.records.size());out.compatible_prefix_counts=prefixes
	for id in IDS:
		for record in base.records:
			if record.get("id")==id:return {}
		out.records.append(definition(id))
	return out
static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	return {"name":d.name,"category":"Local logistics","description":"Measured authored %.1f × %.1f m exterior. %d owned-stock units."%[d.width_m,d.depth_m,d.capacity],"use":d.notes+" In the virtual V2 city, a surveyed dry corridor between distinct regions also supports bounded abstract caravan freight."+(" On a genuine regional delivery day this terminal can access the shared finite goods merchant (17 baseline types, researched finite metal and equipment imports, and five exact purchase-only ingredient lots). Retrieve the matching whole delivered lot before selling; the exact fish and Western honey bee honey lots are finite and never restocked. No foreign merchant caravan, local fishery or apiary is simulated." if id==TERMINAL else ""),"find":"Build on clear, drained land near a local endpoint or within a surveyed interregional corridor.","acquire":"Obtain finite construction materials and complete the blueprint with available workers.","status":"Compact strategy exterior; original art preserved. Local dry cargo haul requires real built equipment and voluntary named crew.","era":d.era,"source":d.source}
static func vehicle_profile(id:String)->Dictionary:
	var v:=vehicle(id)
	if v.is_empty():return {}
	return {"name":v.name,"category":"Human-powered transport","description":"Paid civilian load carrier. Whole-lot capacity %d abstract units; %d named workers per travel shift."%[v.load,v.crew],"use":"Carry existing reserved loads between eligible local or regional depots; actual named travel shifts can wait or return. Regional food cargo may spoil.","find":"Assemble at an operating Footpath Loading Depot.","acquire":"Meet "+v.era+" and owned wood/fibre requirements; finish assembly through voluntary worker shifts.","status":"Functional local and bounded regional freight carrier; not motorized traffic, foreign trade or a global pathfinder.","era":v.era,"source":v.source}
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var d:=definition(id);var x:float=float(d.width_m)/2;var z:float=float(d.depth_m)/2
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone:=Color("#aba08c");var wood:=Color("#886343");var roof:=Color("#62705a");var cargo:=Color("#ae946a")
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,.18,z),stone)
	Geometry._box(st,Vector3(-x+.5,.18,-z+.6),Vector3(-x*.30,2.85,z*.35),wood)
	Geometry._box(st,Vector3(-x+.25,2.85,-z+.3),Vector3(-x*.22,3.28,z*.43),roof)
	if id==TERMINAL:
		Geometry._box(st,Vector3(x*.30,.18,-z+.6),Vector3(x-.5,2.85,z*.35),wood)
		Geometry._box(st,Vector3(x*.22,2.85,-z+.3),Vector3(x-.25,3.28,z*.43),roof.lightened(.10))
	Geometry._box(st,Vector3(-x*.24,2.65,-z*.62),Vector3(x*.84,2.91,z*.60),roof)
	for at in [-.18,.76]:
		for zz in [-.55,.54]:
			Geometry._box(st,Vector3(x*at-.12,.18,z*zz-.12),Vector3(x*at+.12,2.7,z*zz+.12),wood.darkened(.1))
	for i in 4:
		var at:float=-x*.75+x*float(i)*.45
		Geometry._box(st,Vector3(at,.18,z*.64),Vector3(at+x*.2,.8,z*.88),cargo)
	st.generate_normals()
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.93;st.set_material(mat)
	var result:=st.commit();_meshes[id]=result;return result

static var _pictures:Dictionary={}
static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _pictures.has(id):return _pictures[id]
	var right_wing:="" if id==LOADING else '<path fill="#9b7853" d="M78 48L107 62V87L78 73Z"/><path fill="#52644e" d="M72 48L87 29L115 48L107 64Z"/>'
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><rect width="128" height="128" rx="12" fill="#ded8c6"/><path fill="#aca48e" d="M8 90L66 61L121 87L62 120Z"/><path fill="#9b7853" d="M20 48L58 67V95L20 77Z"/><path fill="#52644e" d="M15 49L34 24L63 48L58 70Z"/>'+right_wing+'<path fill="#718269" d="M56 52L89 34L112 47L77 67Z"/><path stroke="#775c43" stroke-width="4" d="M58 61V96M78 65V103M108 51V81"/><path fill="#b4996d" stroke="#775c43" d="M34 91L47 86L57 92V101L44 106L34 100ZM65 98L77 93L88 99V108L76 113L65 107Z"/></svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var texture:=ImageTexture.create_from_image(image);_pictures[id]=texture;return texture
