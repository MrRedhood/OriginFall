extends RefCounted
## Append-only production extension. These existing art identities use small,
## deterministic V2 exteriors so cold authored GLBs do not enter Android RAM.
## Canonical recipe identities, escrow, work durations and station locks remain
## in the existing production engine. A specialized place is NOT a license to
## run every recipe of its legacy station: the allowlist defines exact scope.
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const BASE="res://game/data/building_definitions.json"
# id: [authored name, canonical workstation, earliest era, measured
# R0 width/depth/height (m), source QA manifest, visual form, recipe IDs].
# Dimensions rounded to three decimals from measured game_ready.R0 min/max.
const ROWS:={
	"BLD-000099":["Spinning Hut","BLD-000414","Neolithic",Vector3(3.920,3.969,2.855),"hide_textiles_010","fibre",["wool_yarn"]],
	"BLD-000115":["Oilseed Pressing Hut","BLD-000076","Bronze Age",Vector3(5.340,5.333,3.434),"plant_processing_012","press",["press_soybean_seed","press_groundnut_seed","press_sesame_seed","press_safflower_seed","press_rapeseed_seed","press_sunflower_seed","press_mustard_seed","press_flax_seed"]],
	"BLD-000146":["Firewood Cutting Yard","BLD-000133","Stone Age",Vector3(7.802,4.984,1.088),"fuel_biomass_015","wood",["split_oak_log","split_oak_branch","split_birch_log","split_beech_log","split_maple_log","split_ash_log","split_elm_log","split_willow_branch","split_pine_log","split_spruce_log","split_cedar_log","split_poplar_log","split_hazel_rod","split_bamboo_culm","split_willow_twig","split_fir_log","split_larch_log","split_breadfruit_tree_log","split_oak_log_recover_bark","split_birch_log_recover_bark"]],
	"BLD-000312":["Barley Grinding Mill","BLD-000075","Neolithic",Vector3(12.774,10.193,6.004),"crop_grinding_mills_032","mill",["mill_barley"]],
	"BLD-000320":["Cassava Grinding Mill","BLD-000120","Neolithic",Vector3(13.586,10.478,4.122),"crop_grinding_mills_032","mill",["starch_cassava_root"]],
	"BLD-000321":["Wheat Fermentation House","BLD-000077","Neolithic",Vector3(11.287,8.591,4.171),"fermentation_houses_033","ferment",["sourdough_starter_stock","malt_bread_wheat"]],
	"BLD-000322":["Barley Fermentation House","BLD-000077","Neolithic",Vector3(13.280,10.090,4.867),"fermentation_houses_033","ferment",["malt_barley"]],
	"BLD-000323":["Rye Fermentation House","BLD-000077","Neolithic",Vector3(10.888,9.797,4.626),"fermentation_houses_033","ferment",["malt_rye"]],
	"BLD-000325":["Rice Fermentation House","BLD-000077","Neolithic",Vector3(12.588,10.984,4.483),"fermentation_houses_033","ferment",["rice_koji_stock","vinegar_stock_rice"]],
	"BLD-000332":["Barley Baking House","BLD-000078","Neolithic",Vector3(12.168,9.791,4.138),"crop_baking_houses_034","bakery",["flatbread_barley_flour"]],
	"BLD-000333":["Rye Baking House","BLD-000078","Bronze Age",Vector3(10.698,9.263,5.570),"crop_baking_houses_034","bakery",["flatbread_rye_flour"]],
	"BLD-000337":["Millet Baking House","BLD-000078","Bronze Age",Vector3(9.789,8.490,3.117),"crop_baking_houses_034","bakery",["flatbread_pearl_millet_flour","flatbread_finger_millet_flour"]],
	"BLD-000339":["Buckwheat Baking House","BLD-000078","Bronze Age",Vector3(10.973,8.889,3.921),"crop_baking_houses_034","bakery",["flatbread_buckwheat_flour"]],
	"BLD-000365":["Deer Preservation House","BLD-000085","Neolithic",Vector3(9.882,9.680,5.352),"animal_preservation_houses_037","preserve",["preserve_deer_meat"]],
	"BLD-000366":["Poultry Preservation House","BLD-000085","Neolithic",Vector3(13.590,10.895,4.620),"animal_preservation_houses_037","preserve",["preserve_chicken_meat"]],
	"BLD-000367":["Fish Preservation House","BLD-000064","Neolithic",Vector3(14.380,11.682,4.848),"animal_preservation_houses_037","preserve",["dry_common_carp_meat","dry_rainbow_trout_meat","dry_atlantic_cod_meat","dry_atlantic_salmon_meat","dry_nile_tilapia_meat"]],
	"BLD-000369":["Rabbit Preservation House","BLD-000025","Stone Age",Vector3(9.584,9.091,3.901),"animal_preservation_houses_037","preserve",["camp_preserve_rabbit_meat"]],
	"BLD-000391":["Cattle Byproduct Workshop","BLD-000095","Bronze Age",Vector3(13.084,10.691,4.412),"animal_byproduct_workshops_040","hide",["cord_cattle_hide"]],
	"BLD-000392":["Sheep Byproduct Workshop","BLD-000095","Bronze Age",Vector3(11.892,10.681,4.590),"animal_byproduct_workshops_040","hide",["cord_sheepskin"]],
	"BLD-000393":["Goat Byproduct Workshop","BLD-000095","Bronze Age",Vector3(10.888,9.671,3.356),"animal_byproduct_workshops_040","hide",["cord_goat_hide"]],
	"BLD-000395":["Deer Byproduct Workshop","BLD-000095","Bronze Age",Vector3(10.288,9.989,3.675),"animal_byproduct_workshops_040","hide",["cord_deer_hide"]],
	"BLD-000401":["Flax Fiber Preparation House","BLD-000112","Neolithic",Vector3(12.073,9.992,3.849),"fiber_preparation_houses_041","fibre",["flax_fiber"]],
	"BLD-000406":["Jute Fiber Preparation House","BLD-000112","Neolithic",Vector3(13.282,10.795,5.009),"fiber_preparation_houses_041","fibre",["fiber_jute_stalk"]],
	"BLD-000407":["Ramie Fiber Preparation House","BLD-000112","Neolithic",Vector3(12.081,11.298,4.540),"fiber_preparation_houses_041","fibre",["fiber_ramie_stalk"]],
	"BLD-001663":["Wetland Reeds Plant Sorting Shelter","BLD-000118","Stone Age",Vector3(7.425,6.295,4.539),"plant_sorting_shelter_167","fibre",["basket_hut_sort_whole_reed"]],
	"BLD-001714":["River Gravel Material Grading Yard","BLD-000031","Stone Age",Vector3(7.160,5.570,3.970),"material_grading_yard_172","stone",["starter_hand_grade_river_gravel"]],
	"BLD-001720":["Volcanic Pumice Material Grading Yard","BLD-000031","Stone Age",Vector3(7.722,4.660,4.397),"material_grading_yard_172","stone",["hand_sort_pumice_rough_block","hand_sort_pumice_gravel"]]
}
const IDS:=["BLD-000099", "BLD-000115", "BLD-000146", "BLD-000312", "BLD-000320", "BLD-000321", "BLD-000322", "BLD-000323", "BLD-000325", "BLD-000332", "BLD-000333", "BLD-000337", "BLD-000339", "BLD-000365", "BLD-000366", "BLD-000367", "BLD-000369", "BLD-000391", "BLD-000392", "BLD-000393", "BLD-000395", "BLD-000401", "BLD-000406", "BLD-000407", "BLD-001663", "BLD-001714", "BLD-001720"]
const PROFESSION:={"mill":"Miller","ferment":"Fermentation worker","bakery":"Baker","fibre":"Textile worker","wood":"Woodworker","press":"Oil press operator","preserve":"Food preservation worker","hide":"Leatherworker","stone":"Stone processor"}
static var _base:Dictionary={}
static var _definitions:Dictionary={}
static var _meshes:Dictionary={}
static var _pictures:Dictionary={}

static func has(id:String)->bool:return ROWS.has(id)
static func station(id:String)->String:return str(ROWS[id][1]) if has(id) else id
static func recipe_ids(id:String)->Array:return ROWS[id][6].duplicate() if has(id) else []
static func supports_recipe(id:String,recipe_id:String)->bool:return not has(id) or recipe_id in ROWS[id][6]
static func profession(id:String)->String:return str(PROFESSION[ROWS[id][5]]) if has(id) else ""
static func recipes(id:String,catalog,era:String="")->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	for recipe in catalog.list_recipes(era,station(id)):
		if supports_recipe(id,str(recipe.id)):result.append(recipe)
	return result

static func _load_base()->void:
	if not _base.is_empty():return
	var raw=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not raw is Dictionary or not raw.get("records") is Array:return
	for d in raw.records:_base[d.id]=d

static func definition(id:String)->Dictionary:
	if not has(id):return {}
	if _definitions.has(id):return _definitions[id].duplicate(true)
	_load_base()
	var r:Array=ROWS[id];var original:Dictionary=_base.get(r[1],{})
	if original.is_empty():return {}
	var d:=original.duplicate(true)
	var dims:Vector3=r[3]
	d.id=id;d.name=r[0];d.era=r[2];d.role="processing"
	d.width_m=snappedf(dims.x,.001);d.depth_m=snappedf(dims.y,.001)
	# Round site outwards, not inwards, to preserve measured footprint and
	# integer tile snapping despite float32 Vector3 representation.
	d.site_width_m=ceilf(dims.x*100)/100.0;d.site_depth_m=ceilf(dims.y*100)/100.0
	d.site_width_m=maxf(d.site_width_m,d.width_m);d.site_depth_m=maxf(d.site_depth_m,d.depth_m)
	var multiplier:=clampf((d.width_m*d.depth_m)/(float(original.site_width_m)*float(original.site_depth_m)),1.0,3.0)
	for stage in d.stages:
		stage.labor_hours=ceili(float(stage.labor_hours)*multiplier)
		for material in stage.materials:stage.materials[material]=ceili(float(stage.materials[material])*multiplier)
	for material in d.maintenance:d.maintenance[material]=ceili(float(d.maintenance[material])*multiplier)
	# Preserve exact recipe station kind, source terrain prerequisites,
	# construction technologies and operational services from original.
	d["recipe_station"]=r[1]
	d["recipe_ids"]=r[6].duplicate()
	d["procedural_industry"]=true
	d["industry_profession"]=profession(id)
	d["source"]="assets/qa/"+str(r[4])+"_manifest.json"
	d.asset_path="";d.pack_file="";d.mesh_roles={};d["state_mesh_proxy"]=true
	d.notes="Specialized "+str(profession(id)).to_lower()+" workplace. Uses owned inputs, exact original recipe time/labor and existing finite production ledger. Only the listed recipes are permitted. Compact exterior based on original authored site; archived Blender/GLB art is not loaded."
	_definitions[id]=d
	return d.duplicate(true)

static func expand(base:Dictionary)->Dictionary:
	if not base.get("records") is Array or base.records.is_empty():return {}
	var result:=base.duplicate(true);var present:Dictionary={}
	for row in result.records:present[str(row.id)]=true
	var prefixes:Array=result.get("compatible_prefix_counts",[])
	prefixes.append(result.records.size());result.compatible_prefix_counts=prefixes
	for id in ROWS:
		if present.has(id) or not present.has(station(id)):return {}
		var row:=definition(id)
		if row.is_empty():return {}
		result.records.append(row)
	return result

static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	var r:Array=ROWS[id]
	return {"name":d.name,"category":"Industry","description":"%s · %.2f × %.2f m measured original model footprint."%[d.name,d.width_m,d.depth_m],"use":d.notes,"find":"Build only on an eligible "+str(d.site_rule).replace("_"," ")+" site; collect or deliver the required owned materials.","acquire":"Meet era and shared research prerequisites; provide actual construction materials and workers. Supported recipe IDs: "+", ".join(r[6])+".","status":"Playable production building with compact strategy exterior; original archive artwork preserved.","era":d.era,"source":d.source}

static func _palette(form:String)->Array:
	match form:
		"wood":return [Color("#9d794b"),Color("#614a36"),Color("#c8a66d")]
		"stone":return [Color("#b5a68e"),Color("#626c70"),Color("#8c8982")]
		"fibre":return [Color("#a89166"),Color("#6b7d64"),Color("#dbbc8c")]
		"hide":return [Color("#ad8762"),Color("#785b42"),Color("#9b573a")]
		"bakery":return [Color("#b57b5b"),Color("#8d4b32"),Color("#e2b488")]
		"ferment":return [Color("#a49373"),Color("#66554b"),Color("#916841")]
		"press":return [Color("#b5a585"),Color("#758052"),Color("#cb9c54")]
		"preserve":return [Color("#9b9d85"),Color("#556d66"),Color("#bd8a65")]
		_:return [Color("#bbaa89"),Color("#4d6565"),Color("#a47e51")]

static func _roof(st:SurfaceTool,x:float,z:float,wall:float,ridge:float,color:Color)->void:
	var a:=Vector3(-x,wall,-z);var b:=Vector3(x,wall,-z);var c:=Vector3(x,wall,z);var d:=Vector3(-x,wall,z)
	var e:=Vector3(0,ridge,-z);var f:=Vector3(0,ridge,z)
	st.set_color(color)
	for v in [a,e,b,d,c,f,a,d,f,a,f,e,b,e,f,b,f,c]:st.add_vertex(v)

static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var r:Array=ROWS[id];var dims:Vector3=r[3];var form:String=r[5]
	var x:=dims.x*.5;var z:=dims.y*.5;var h:=dims.z;var p:=_palette(form);var wall:Color=p[0];var roof:Color=p[1];var accent:Color=p[2]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,.12,z),Color("#9a9280"))
	if form=="wood":
		for i in 3:
			var y:=.18+i*.22
			for j in 3:
				var at:float=-x+float(j+1)*x*.5
				Geometry._box(st,Vector3(at-.15,y,-z*.65),Vector3(at+.15,y+.18,z*.55),accent)
		Geometry._box(st,Vector3(-x*.78,.12,-z*.15),Vector3(-x*.3,h,z*.28),wall.darkened(.25))
	else:
		var wall_h:=h*.68;var back:=z*.40
		Geometry._box(st,Vector3(-x*.89,.12,-z*.9),Vector3(x*.89,wall_h,back),wall)
		_roof(st,x*.97,z*.92,wall_h,h,roof)
		Geometry._box(st,Vector3(-x*.17,.12,back),Vector3(x*.17,wall_h*.78,back+.08),Color("#3b3027"))
		for f in [-.6,.6]:
			var at:=x*float(f)
			Geometry._box(st,Vector3(at-x*.1,h*.31,back),Vector3(at+x*.1,h*.51,back+.08),Color("#384e4f"))
		if form=="mill":
			for i in 6:
				var at:=-x*.73+i*x*.26
				Geometry._box(st,Vector3(at,.12,z*.48),Vector3(at+x*.18,h*.23,z*.86),accent)
		elif form in ["ferment","press","bakery"]:
			Geometry._box(st,Vector3(x*.58,.12,z*.46),Vector3(x*.87,h*.28,z*.84),accent)
			Geometry._box(st,Vector3(-x*.76,.12,z*.49),Vector3(-x*.22,h*.2,z*.79),accent)
			if form=="bakery":Geometry._box(st,Vector3(x*.48,wall_h,-z*.64),Vector3(x*.64,h,-z*.38),wall.darkened(.22))
		else:
			for i in 4:
				var at:=-x*.75+i*x*.43
				Geometry._box(st,Vector3(at,.14,z*.48),Vector3(at+x*.26,.14+h*.15,z*.85),accent)
				if form in ["fibre","hide","preserve"]:
					Geometry._box(st,Vector3(at,.12,z*.54),Vector3(at+.10,h*.43,z*.67),wall.darkened(.24))
					Geometry._box(st,Vector3(at,h*.4,z*.53),Vector3(at+x*.26,h*.44,z*.68),accent)
	st.generate_normals()
	var material:=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true;material.roughness=.92
	st.set_material(material)
	var result:=st.commit();_meshes[id]=result;return result

static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _pictures.has(id):return _pictures[id]
	var r:Array=ROWS[id];var form:String=r[5];var p:=_palette(form)
	var a:String=p[0].to_html(false);var b:String=p[1].to_html(false);var c:String=p[2].to_html(false)
	# A small original isometric diagram, not a thumbnail of archived art.
	var dims:Vector3=r[3]
	var width_scale:=clampf((dims.x/maxf(dims.x,dims.y))*.85+.15,.72,1.0)
	var height_scale:=clampf((dims.z/maxf(dims.x,dims.y))*1.8,.62,1.0)
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><rect width="128" height="128" rx="12" fill="#ddd8c8"/><g transform="translate(64 119) scale(%.4f %.4f) translate(-64 -119)"><path fill="#a5a28d" d="M8 88L66 57L121 87L61 119Z"/>'%[width_scale,height_scale]
	if form=="wood":svg+='<path fill="#'+c+'" stroke="#'+b+'" stroke-width="5" d="M28 83L62 61M39 94L73 73M52 104L87 82"/><rect x="91" y="68" width="14" height="19" fill="#'+a+'"/>'
	else:
		svg+='<path fill="#'+a+'" d="M24 50L63 70L63 101L24 81Z"/><path fill="#'+c+'" d="M63 70L100 48L100 80L63 101Z"/><path fill="#'+b+'" d="M18 51L43 23L68 37L106 47L64 74Z"/><path fill="#394748" d="M73 74L84 68L84 91L73 97Z"/>'
		for i in 3:
			var px:=28+i*15
			svg+='<rect x="%d" y="%d" width="10" height="8" fill="#%s"/>'%[px,87+i*5,c]
		if form=="bakery":svg+='<path fill="#'+a+'" d="M79 40V22L87 18V36Z"/>'
		elif form=="mill":svg+='<circle cx="34" cy="73" r="12" fill="#'+c+'" stroke="#'+b+'" stroke-width="3"/><path stroke="#'+b+'" stroke-width="2" d="M22 73H46M34 61V85"/>'
		elif form=="ferment":svg+='<ellipse cx="101" cy="91" rx="8" ry="6" fill="#'+b+'"/>'
		else:svg+='<path stroke="#'+b+'" stroke-width="3" d="M21 93L57 109"/>'
	svg+='</g><text x="64" y="14" fill="#374d43" text-anchor="middle" font-size="9" font-family="sans-serif">'+form.capitalize()+'</text></svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var texture:=ImageTexture.create_from_image(image);_pictures[id]=texture;return texture
