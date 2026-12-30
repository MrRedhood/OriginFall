extends RefCounted
## Measured authored retail facades. Actual settlement-owned discretionary
## ready-food service only, from already owned stock and real OriginCoin.
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const Tiffin="PBL-000002"
const Sweet="PBL-000005"
const Bakery="PBL-000065"
const Bazaar="BLD-006931"
const IDS:=[Tiffin,Sweet,Bakery,Bazaar]
# Name, era, measured W/D/H, centered conservative W/D site, per-shift
# sales cap, food research family, exact existing prepared products/prices,
# source geometry proof. Prices are fixed abstract game credits.
const ROWS:={
	Tiffin:["South Indian tiffin shop","Bronze Age",Vector3(5.45,5.75,3.54),Vector2(5.45,6.84),6,"family_3_food",{"dish_idli":2,"dish_plain_dosa":2,"dish_masala_dosa":3,"dish_upma":2,"dish_uttapam":3,"dish_sambar":2},"priority_commercial_001","9b73e2dc750afd91f81b94f7313a496529e947890d3563db3e8f5c4f940cf1d7"],
	Sweet:["Sweet and mithai shop","Industrial",Vector3(5.86,5.17,3.17),Vector2(5.86,5.88),6,"family_7_food",{"dish_jalebi":3,"dish_puran_poli":3,"dish_thekua":3,"dish_sel_roti":3},"priority_commercial_001","56a6bed03ea5bdba71aaec4124a487e54c1344d4f03b8ca727e255544779547d"],
	Bakery:["Bakery and pastry shop","Neolithic",Vector3(6.1,5.274,3.962),Vector2(6.1,5.448),6,"family_1_food",{"flatbread":1,"leavened_bread":2,"dish_baguette":2,"dish_cornbread":2,"dish_nordic_rye_bread":2},"priority_retail_004","a74340294ea72e6d6236df782734a109e1c0eac82a43abbd78b1dc5f640ac32a"],
	Bazaar:["Covered historical bazaar","Neolithic",Vector3(14.1,11,5.504),Vector2(14.1,11),10,"family_1_food",{"camp_dried_wild_forage":1,"dried_fruit":1,"flatbread":1,"leavened_bread":2,"dish_baguette":2},"legacy_exterior_buildings_003","96a8884363eaacb0b754618d83480917f07dc4203626e076360d390345dc066f"]
}
static var _meshes:Dictionary={}
static var _cards:Dictionary={}
static func has(id:String)->bool:return ROWS.has(id)
static func gate(id:String)->String:return str(ROWS[id][5]) if has(id) else ""
static func capacity(id:String)->int:return int(ROWS[id][4]) if has(id) else 0
static func products(id:String)->Dictionary:return ROWS[id][6].duplicate() if has(id) else {}
static func price(id:String,resource:String)->int:return int(products(id).get(resource,0))
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var row:Array=ROWS[id];var dim:Vector3=row[2];var site:Vector2=row[3];var large:=id==Bazaar;var late:=id==Sweet
	var stages:Array=[]
	if late:
		stages=[{"name":"Retail foundation","labor_hours":48,"materials":{"river_gravel":16,"cut_limestone_block":12}},{"name":"Shop exterior and counter","labor_hours":72,"materials":{"fired_brick":24,"lime_mortar":8,"oak_plank":10}},{"name":"Roof and frontage","labor_hours":36,"materials":{"roof_tile":12,"glass_pane":6}}]
	else:
		stages=[{"name":"Clear covered retail site","labor_hours":36 if large else 18,"materials":{"river_pebble":16 if large else 8,"alluvial_clay":10 if large else 4}},{"name":"Timber stalls and counter","labor_hours":72 if large else 32,"materials":{"oak_branch":36 if large else 16,"willow_twig":14 if large else 6}},{"name":"Roof and shelving","labor_hours":48 if large else 24,"materials":{"common_reed_thatch":18 if large else 10,"common_reed_fiber":6 if large else 3}}]
	var notes:="Optional settlement-owned ready-food retail. Actual adults voluntarily buy one listed already-owned prepared snack with OriginCoin; real merchant staffing and protected living-cost/ration reserves. No raw food manufacturing, durable inventory, cold chain, private business, price simulation, or free stock."
	return {"id":id,"name":row[0],"era":row[1],"role":"civic","capacity":capacity(id),"width_m":snappedf(dim.x,.001),"depth_m":snappedf(dim.y,.001),"site_width_m":maxf(snappedf(dim.x,.001),ceilf(site.x*1000)/1000.0),"site_depth_m":maxf(snappedf(dim.y,.001),ceilf(site.y*1000)/1000.0),"max_slope_deg":8,"site_rule":"drained","wear_per_day":6,"techs":["masonry","industrial_construction"] if late else ["stone_tools","wood.basic"],"stages":stages,"maintenance":{"fired_brick":2,"roof_tile":2} if late else {"common_reed_thatch":2,"oak_branch":2},"workstation_tags":[],"notes":notes,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_snack_market":true,"source":"assets/qa/"+str(row[7])+"_geometry.json","source_mesh_sha256":row[8]}
static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array or base.records.is_empty():return {}
	var out:=base.duplicate(true);var known:Dictionary={}
	for row in out.records:known[row.id]=true
	var prefixes:Array=out.get("compatible_prefix_counts",[]);prefixes.append(out.records.size());out.compatible_prefix_counts=prefixes
	for id in IDS:
		if known.has(id):return {}
		out.records.append(definition(id))
	return out
static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	var kinds:Array[String]=[]
	for r in products(id):kinds.append("%s (%d OC)"%[r,price(id,r)])
	return {"name":d.name,"category":"Food","description":"Measured original %.3f × %.3f m exterior; %d possible sales per actual merchant shift."%[d.width_m,d.depth_m,d.capacity],"use":d.notes+" Listed stock: "+", ".join(kinds)+".","find":"Build a safe local commercial frontage within the settlement.","acquire":"Meet "+d.era+" and research "+gate(id)+", fund and complete the building; currency must be active before optional sales.","status":"Compact strategy exterior, original art archived; real settlement-owned prepared-food retail only.","source":d.source,"era":d.era}
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var dim:Vector3=ROWS[id][2];var x:=dim.x*.5;var z:=dim.y*.5;var h:=dim.z
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall:=Color("#b5a78f");var roof:Color={Tiffin:Color("#5d8980"),Sweet:Color("#805e80"),Bakery:Color("#9a7652"),Bazaar:Color("#807e62")}[id]
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,.12,z),Color("#a49b88"))
	if id==Bazaar:
		for side in [-.55,.55]:
			Geometry._box(st,Vector3(x*side-x*.35,.12,-z*.75),Vector3(x*side+x*.35,h*.67,z*.25),wall)
		Geometry._box(st,Vector3(-x*.9,h*.7,-z*.82),Vector3(x*.9,h,z*.47),roof)
	else:
		Geometry._box(st,Vector3(-x*.85,.12,-z*.85),Vector3(x*.85,h*.7,z*.3),wall)
		Geometry._box(st,Vector3(-x*.94,h*.7,-z*.94),Vector3(x*.94,h,z*.38),roof)
	Geometry._box(st,Vector3(-x*.87,h*.60,z*.22),Vector3(x*.87,h*.72,z*.88),roof)
	for off in [-.72,.72]:
		Geometry._box(st,Vector3(x*off-.06,.12,z*.75),Vector3(x*off+.06,h*.60,z*.84),Color("#7a6951"))
	Geometry._box(st,Vector3(-x*.73,.12,z*.40),Vector3(x*.73,h*.25,z*.71),Color("#9f8767"))
	st.generate_normals();var material:=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true;material.roughness=.92;st.set_material(material)
	var result:=st.commit();_meshes[id]=result;return result
static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _cards.has(id):return _cards[id]
	var color:String={Tiffin:"60867d",Sweet:"805b80",Bakery:"987551",Bazaar:"88836a"}[id]
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><rect width="128" height="128" rx="10" fill="#dfd9c7"/><path fill="#a6a091" d="M8 86L64 55L121 87L61 120Z"/><path fill="#b8aa8e" d="M20 48L61 68L61 98L20 78Z"/><path fill="#9f9279" d="M61 68L105 46L105 76L61 98Z"/><path fill="#'+color+'" d="M15 47L61 26L110 46L61 72Z"/><path fill="#'+color+'" d="M20 68L61 88L61 95L20 75Z"/><path fill="#776654" d="M24 75H29V95H24ZM54 88H59V101H54Z"/><text x="64" y="15" text-anchor="middle" font-size="10" fill="#41584c">Food retail</text></svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var result:=ImageTexture.create_from_image(image);_cards[id]=result;return result
