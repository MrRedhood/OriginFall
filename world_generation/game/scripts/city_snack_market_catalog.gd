extends RefCounted
## Measured authored retail facades. Actual settlement-owned discretionary
## ready-food service only, from already owned stock and real OriginCoin.
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const Tiffin="PBL-000002"
const Sweet="PBL-000005"
const Bakery="PBL-000065"
const Bazaar="BLD-006931"
const IDS:=[Tiffin,Sweet,Bakery,Bazaar]
const Thali="PBL-000001"
const Noodle="PBL-000066"
const Italian="PBL-000068"
const Canteen="PBL-000073"
const African="PBL-000200"
const MEAL_IDS:=[Thali,Noodle,Italian,Canteen,African]
const MEAL_ROWS:={
	Thali:["Indian thali restaurant","Bronze Age",Vector3(7.9,7.615,4.3),Vector2(7.9,8.43),8,"family_3_food",{"dish_rajma_chawal":3,"dish_cholar_dal":2,"dish_baingan_bharta":2,"dish_bajra_rotla":1,"dish_aloo_paratha":2},"priority_commercial_001","727fa723332ff166a16d56d50d5228e1f1e6c80d73b742800b9b272d35ef63bd"],
	Noodle:["Noodle and ramen shop","Bronze Age",Vector3(4,4.984,3.962),Vector2(4,5.068),6,"family_3_food",{"dish_northeastern_thukpa":3},"priority_retail_004","5c31f5a72ddf88547fbe6ac4ae053bfcdbb87ec6312f320e742007e13dedff07"],
	Italian:["Pizza and pasta restaurant","Bronze Age",Vector3(7.6,6.1,4.37),Vector2(7.6,6.1),8,"family_3_food",{"dish_gnocchi":2,"dish_minestrone":2,"dish_bruschetta":2,"dish_risotto_alla_milanese":3},"priority_retail_004","301348b293cd1095fce3ee99b200581fc24dc57aa14087ae01abb81293283563"],
	Canteen:["Community canteen","Neolithic",Vector3(9.3,7.245,3.962),Vector2(9.3,7.29),10,"family_1_food",{"flatbread":1,"grain_porridge":1,"dish_panta_bhat":1,"dish_baguette":2},"priority_retail_004","589378064ba7490a339fd6bfd7aa2fa14cf4ad6ffbc4c0790907669b35f4e40d"],
	African:["African and regional food restaurant","Bronze Age",Vector3(7.63,6.53,3.368),Vector2(7.63,6.53),8,"family_3_food",{"dish_injera":2,"dish_jollof_rice":3,"dish_shiro_wat":2,"dish_fufu":1,"dish_moroccan_couscous":2},"priority_civic_utilities_009","2f789748a6e5f2c7feaed8c8ea0570eb846ebb35572f232211bc21ca831183c3"]
}
const Samosa="PBL-000003"
const Biryani="PBL-000004"
const Tea="PBL-000006"
const SPECIALTY_IDS:=[Samosa,Biryani,Tea]
const SPECIALTY_ROWS:={
	Samosa:["Samosa and kachori shop","Bronze Age",Vector3(5.14,5.40,3.54),Vector2(5.18,6.30),6,"family_3_food",{"dish_potato_samosa":2},"priority_commercial_001","21b30014f2791d1d30e36af8f1ce285e1ff33a33744fbb936a92e5ca9c50ae35"],
	Biryani:["Biryani kitchen and takeaway","Bronze Age",Vector3(7.11,6.12,4.158),Vector2(7.14,6.56),8,"family_3_food",{"dish_vegetable_biryani":3},"priority_commercial_001","7471ad77bba0504058eafa9db1c8d6747ea2d00540c199a768c4cc2fc92e9930"],
	Tea:["Tea and chai stall","Neolithic",Vector3(3.40,3.13,3.08),Vector2(3.40,3.26),4,"family_1_food",{"dish_black_tea":1},"priority_commercial_001","5b775602ea7320941e6092a045abdfc43603bc0a5bb6d791223388d795c463b8"]
}
const SPECIALTY_NOTES:={
	Samosa:"Actual prepared potato samosa only; kachori is not yet supported.",
	Biryani:"Actual prepared vegetable biryani only; no meat dish, separate kitchen production or delivery claim.",
	Tea:"Actual prepared plain black tea only; milk chai is not yet supported. This optional beverage does not replace survival food or water."
}
const MEAL_NOTES:={
	Thali:"Partial prepared Indian menu, not a complete thali platter recipe.",
	Noodle:"Partial noodle menu: actual thukpa soup only; ramen is not yet supported.",
	Italian:"Partial Italian menu: actual cooked gnocchi, soup, bruschetta and risotto; pizza is not yet supported.",
	Canteen:"Optional community dining only, not a free ration hall or universal meal entitlement.",
	African:"Existing selected African and regional dishes only, not every regional cuisine."
}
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
static func has(id:String)->bool:return ROWS.has(id) or MEAL_ROWS.has(id) or SPECIALTY_ROWS.has(id)
static func _row(id:String)->Array:return ROWS.get(id,MEAL_ROWS.get(id,SPECIALTY_ROWS.get(id,[])))
static func gate(id:String)->String:return str(_row(id)[5]) if has(id) else ""
static func capacity(id:String)->int:return int(_row(id)[4]) if has(id) else 0
static func products(id:String)->Dictionary:return _row(id)[6].duplicate() if has(id) else {}
static func price(id:String,resource:String)->int:return int(products(id).get(resource,0))
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var row:Array=_row(id);var dim:Vector3=row[2];var site:Vector2=row[3];var large:=id==Bazaar or id==Canteen or id==Thali or id==Italian or id==African;var late:=id==Sweet
	var stages:Array=[]
	if late:
		stages=[{"name":"Retail foundation","labor_hours":48,"materials":{"river_gravel":16,"cut_limestone_block":12}},{"name":"Shop exterior and counter","labor_hours":72,"materials":{"fired_brick":24,"lime_mortar":8,"oak_plank":10}},{"name":"Roof and frontage","labor_hours":36,"materials":{"roof_tile":12,"glass_pane":6}}]
	else:
		stages=[{"name":"Clear covered retail site","labor_hours":36 if large else 18,"materials":{"river_pebble":16 if large else 8,"alluvial_clay":10 if large else 4}},{"name":"Timber stalls and counter","labor_hours":72 if large else 32,"materials":{"oak_branch":36 if large else 16,"willow_twig":14 if large else 6}},{"name":"Roof and shelving","labor_hours":48 if large else 24,"materials":{"common_reed_thatch":18 if large else 10,"common_reed_fiber":6 if large else 3}}]
	var notes:="Optional settlement-owned ready-food retail. Actual adults voluntarily buy one listed already-owned prepared snack with OriginCoin; real merchant staffing and protected living-cost/ration reserves. No raw food manufacturing, durable inventory, cold chain, private business, price simulation, or free stock."
	if MEAL_ROWS.has(id):notes=notes.replace("prepared snack","prepared meal")+" "+MEAL_NOTES[id]
	if SPECIALTY_ROWS.has(id):notes=notes.replace("prepared snack","prepared item")+" "+SPECIALTY_NOTES[id]
	return {"id":id,"name":row[0],"era":row[1],"role":"civic","capacity":capacity(id),"width_m":snappedf(dim.x,.001),"depth_m":snappedf(dim.y,.001),"site_width_m":maxf(snappedf(dim.x,.001),ceilf(site.x*1000)/1000.0),"site_depth_m":maxf(snappedf(dim.y,.001),ceilf(site.y*1000)/1000.0),"max_slope_deg":8,"site_rule":"drained","wear_per_day":6,"techs":["masonry","industrial_construction"] if late else ["stone_tools","wood.basic"],"stages":stages,"maintenance":{"fired_brick":2,"roof_tile":2} if late else {"common_reed_thatch":2,"oak_branch":2},"workstation_tags":[],"notes":notes,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_snack_market":true,"source":"assets/qa/"+str(row[7])+"_geometry.json","source_mesh_sha256":row[8]}
static func expand(base:Dictionary)->Dictionary:return _expand(base,IDS)
static func expand_meals(base:Dictionary)->Dictionary:return _expand(base,MEAL_IDS)
static func expand_specialty(base:Dictionary)->Dictionary:return _expand(base,SPECIALTY_IDS)
static func _expand(base:Dictionary,ids:Array)->Dictionary:
	if not base.get("records") is Array or base.records.is_empty():return {}
	var out:=base.duplicate(true);var known:Dictionary={}
	for row in out.records:known[row.id]=true
	var prefixes:Array=out.get("compatible_prefix_counts",[]);prefixes.append(out.records.size());out.compatible_prefix_counts=prefixes
	for id in ids:
		if known.has(id):return {}
		out.records.append(definition(id))
	return out
static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	var kinds:Array[String]=[]
	for r in products(id):kinds.append("%s (%d OC)"%[r,price(id,r)])
	return {"name":d.name,"category":"Food","description":"Measured original %.3f × %.3f m exterior; %d possible sales per actual merchant shift."%[d.width_m,d.depth_m,d.capacity],"use":d.notes.replace("living-cost/ration reserves","essential ration reserves")+" No passive living charge or building fee. Listed stock: "+", ".join(kinds)+".","find":"Build a safe local commercial frontage within the settlement.","acquire":"Meet "+d.era+" and research "+gate(id)+", fund and complete the building; currency must be active before optional sales.","status":"Compact strategy exterior, original art archived; real settlement-owned prepared-food retail only.","source":d.source,"era":d.era}
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var dim:Vector3=_row(id)[2];var x:=dim.x*.5;var z:=dim.y*.5;var h:=dim.z
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall:=Color("#b5a78f");var roof:Color={Tiffin:Color("#5d8980"),Sweet:Color("#805e80"),Bakery:Color("#9a7652"),Bazaar:Color("#807e62"),Thali:Color("#a74f3e"),Noodle:Color("#776454"),Italian:Color("#aa7852"),Canteen:Color("#74867c"),African:Color("#b38053"),Samosa:Color("#a66d42"),Biryani:Color("#96513e"),Tea:Color("#566d50")}[id]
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
	var color:String={Tiffin:"60867d",Sweet:"805b80",Bakery:"987551",Bazaar:"88836a",Thali:"a74f3e",Noodle:"776454",Italian:"aa7852",Canteen:"74867c",African:"b38053",Samosa:"a66d42",Biryani:"96513e",Tea:"566d50"}[id]
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><rect width="128" height="128" rx="10" fill="#dfd9c7"/><path fill="#a6a091" d="M8 86L64 55L121 87L61 120Z"/><path fill="#b8aa8e" d="M20 48L61 68L61 98L20 78Z"/><path fill="#9f9279" d="M61 68L105 46L105 76L61 98Z"/><path fill="#'+color+'" d="M15 47L61 26L110 46L61 72Z"/><path fill="#'+color+'" d="M20 68L61 88L61 95L20 75Z"/><path fill="#776654" d="M24 75H29V95H24ZM54 88H59V101H54Z"/><text x="64" y="15" text-anchor="middle" font-size="10" fill="#41584c">Food retail</text></svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var result:=ImageTexture.create_from_image(image);_cards[id]=result;return result
