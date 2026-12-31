extends RefCounted
## Authored civic/storage roster extension. Exact measured R0 identity and
## compact original strategy exterior; original GLB/Blender assets remain in
## the archive. Every accepted record delegates to an existing real owner.
## No disease treatment, specialty credential, independent scientific output,
## refrigeration, spoilage, government or unimplemented utility is invented.
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const BASE="res://game/data/building_definitions.json"
const CIVIC="res://game/data/civic_buildings.json"
# id: [name, construction-cost reference, era, owner kind, service tier,
# research gate, capacity, lot limit, facade form, measured R0 w/d/h, QA source,
# exact stored resource IDs]. Storage and care capacities are the existing
# abstract gameplay units, never an assertion of real kilograms/medical care.
const ROWS:={
	"BLD-000022":["Underground Storage Pit","BLD-000021","Neolithic","storage","dry-food","family_1_storage",60,30,"pit",Vector3(2.300,2.300,0.263),"storage_preservation_003",[]],
	"BLD-000079":["Root Crop Storage Cellar","BLD-000023","Neolithic","storage","specific","family_1_storage",500,100,"cellar",Vector3(6.575,4.904,2.030),"early_water_008",["potato","sweet_potato","sweet_potato_tuber","carrot","turnip","beetroot","parsnip","radish","onion","cassava","cassava_root","yam","yam_tuber","taro_corm","sugar_beet_root"]],
	"BLD-000541":["Wheat Crop Storage Facility","BLD-000027","Classical","storage","specific","family_5_storage",3000,250,"wheat",Vector3(14.182,12.176,4.828),"crop_storage_facilities_055",["bread_wheat","einkorn_wheat","emmer_wheat","durum_wheat","einkorn_wheat_grain","emmer_wheat_grain","spelt_wheat_grain","durum_wheat_grain"]],
	"BLD-000542":["Rice Crop Storage Facility","BLD-000027","Classical","storage","specific","family_5_storage",3000,250,"rice",Vector3(15.190,13.185,4.838),"crop_storage_facilities_055",["rice","wild_rice_grain","black_rice_grain","red_rice_grain","basmati_rice_grain","jasmine_rice_grain","wild_rice_aquatic_grain"]],
	"BLD-000543":["Maize Crop Storage Facility","BLD-000027","Classical","storage","specific","family_5_storage",3000,250,"maize",Vector3(14.189,12.194,5.100),"crop_storage_facilities_055",["maize"]],
	"BLD-000544":["Barley Crop Storage Facility","BLD-000027","Classical","storage","specific","family_5_storage",3000,250,"barley",Vector3(14.195,13.193,3.854),"crop_storage_facilities_055",["barley"]],
	"BLD-000545":["Millet Crop Storage Facility","BLD-000027","Classical","storage","specific","family_5_storage",3000,250,"millet",Vector3(13.185,12.194,3.921),"crop_storage_facilities_055",["millet","pearl_millet_grain","finger_millet_grain","foxtail_millet_grain","proso_millet_grain"]],
	"BLD-000546":["Potato Crop Storage Facility","BLD-000027","Classical","storage","specific","family_5_storage",3000,250,"potato",Vector3(16.185,14.189,2.947),"crop_storage_facilities_055",["potato"]],
	"BLD-000547":["Legume Crop Storage Facility","BLD-000027","Classical","storage","specific","family_5_storage",3000,250,"legume",Vector3(14.188,13.170,4.604),"crop_storage_facilities_055",["lentil","chickpea","pea","fava_bean","soybean","kidney_bean","black_bean","mung_bean","cowpea","pigeon_pea","chickpea_seed","pigeon_pea_seed","mung_bean_seed","urad_bean_seed","adzuki_bean_seed","fava_bean_seed","cowpea_seed","lentil_seed","soybean_seed"]],
	"BLD-000548":["Cotton Crop Storage Facility","BLD-000027","Classical","storage","specific","family_5_storage",3000,250,"cotton",Vector3(15.188,12.181,4.735),"crop_storage_facilities_055",["cotton_boll","cotton_seed","cotton_lint"]],
	"BLD-000549":["Flax Crop Storage Facility","BLD-000027","Classical","storage","specific","family_5_storage",3000,250,"flax",Vector3(17.181,11.166,4.409),"crop_storage_facilities_055",["flax_seed","flax_stalk"]],
	"BLD-000550":["Vegetable Crop Storage Facility","BLD-000027","Classical","storage","specific","family_5_storage",3000,250,"vegetable",Vector3(16.193,13.190,4.367),"crop_storage_facilities_055",["carrot","turnip","beetroot","parsnip","radish","onion","cabbage","lettuce","cucumber","pumpkin","squash","tomato","eggplant","spinach"]],
	"BLD-000801":["Herbal Care Care Shelter","BLD-000116","Stone Age","clinic","clinic","medicine_novice",4,0,"herbal_shelter",Vector3(16.000,14.000,4.383),"care_shelters_081",[]],
	"BLD-000811":["Herbal Care Treatment Clinic","BLD-000023","Neolithic","clinic","clinic","medicine_novice",4,0,"herbal_clinic",Vector3(22.000,18.000,4.779),"treatment_clinics_082",[]],
	"BLD-000851":["Literacy Teaching Shelter","BLD-000116","Stone Age","school","starter","",8,0,"teaching_literacy",Vector3(17.000,15.000,4.177),"teaching_shelters_086",[]],
	"BLD-000852":["Numeracy Teaching Shelter","BLD-000116","Stone Age","school","starter","",8,0,"teaching_numeracy",Vector3(18.000,15.000,4.568),"teaching_shelters_086",[]],
	"BLD-000871":["Literacy Learning Hall","PBL-000045","Classical","school","elementary","education_school",12,0,"hall_literacy",Vector3(26.000,21.000,5.255),"learning_halls_088",[]],
	"BLD-000872":["Numeracy Learning Hall","PBL-000045","Classical","school","elementary","education_school",12,0,"hall_numeracy",Vector3(27.000,22.000,6.819),"learning_halls_088",[]],
	"BLD-000881":["Literacy Technical School","PBL-000045","Classical","school","elementary","education_school",12,0,"school_literacy",Vector3(29.000,23.000,6.224),"technical_schools_089",[]],
	"BLD-000882":["Numeracy Technical School","PBL-000045","Classical","school","elementary","education_school",12,0,"school_numeracy",Vector3(30.000,24.000,7.119),"technical_schools_089",[]],
	"BLD-000921":["Stone Tools Applied Research Laboratory","PBL-000045","Classical","institute","basic","education_advanced",0,0,"lab_stone",Vector3(24.000,19.000,5.077),"applied_research_laboratories_093",[]],
	"BLD-000922":["Fire Management Applied Research Laboratory","PBL-000045","Classical","institute","basic","education_advanced",0,0,"lab_fire",Vector3(25.000,20.000,4.812),"applied_research_laboratories_093",[]],
	"BLD-000923":["Crop Selection Applied Research Laboratory","PBL-000045","Classical","institute","basic","education_advanced",0,0,"lab_crop",Vector3(27.000,22.000,5.235),"applied_research_laboratories_093",[]],
	"BLD-000924":["Animal Breeding Applied Research Laboratory","PBL-000045","Classical","institute","basic","education_advanced",0,0,"lab_animal",Vector3(28.000,23.000,5.070),"applied_research_laboratories_093",[]],
	"BLD-000925":["Metallurgy Applied Research Laboratory","PBL-000039","Industrial","institute","intermediate","education_university",0,0,"lab_metal",Vector3(29.000,23.000,5.394),"applied_research_laboratories_093",[]],
	"BLD-000926":["Mechanics Applied Research Laboratory","PBL-000039","Industrial","institute","intermediate","education_university",0,0,"lab_mechanics",Vector3(30.000,24.000,5.080),"applied_research_laboratories_093",[]],
	"BLD-000927":["Chemistry Applied Research Laboratory","PBL-000039","Industrial","institute","intermediate","education_university",0,0,"lab_chemistry",Vector3(31.000,24.000,5.705),"applied_research_laboratories_093",[]],
	"PBL-000046":["Technical College Campus","PBL-000039","Industrial","school","university","education_university",8,0,"college_technical",Vector3(18.300,14.300,8.120),"priority_civic_003",[]],
	"PBL-000047":["University Research Campus","PBL-000039","Industrial","school","university","education_university",8,0,"college_research",Vector3(20.300,16.300,7.647),"priority_civic_003",[]],
	"PBL-000044":["Council gathering shelter","BLD-000116","Stone Age","leisure","meeting","",6,0,"meeting",Vector3(8.300,8.300,3.692),"priority_civic_003",[]],
	"BLD-007006":["Craft exhibition pavilion","PBL-000045","Classical","leisure","exhibition","family_5_civic",10,0,"exhibition",Vector3(11.900,10.700,3.940),"legacy_exterior_buildings_004",[]],
	"BLD-007011":["Village open-air theatre","PBL-000045","Classical","leisure","theatre","family_5_civic",12,0,"theatre",Vector3(13.000,12.100,3.700),"legacy_exterior_buildings_004",[]],
	"BLD-003066":["Public library","PBL-000039","Modern","leisure","library","family_8_civic",12,0,"library",Vector3(18.000,14.000,4.940),"late_era_exterior_buildings_004",[]],
	"BLD-007026":["Open civic sports arena","PBL-000039","Modern","leisure","sports","family_8_civic",16,0,"sports",Vector3(18.400,14.800,4.660),"legacy_exterior_buildings_004",[]],
	"BLD-007021":["Museum exterior","PBL-000039","Modern","leisure","museum","family_8_civic",12,0,"museum",Vector3(14.800,11.900,6.660),"legacy_exterior_buildings_004",[]],
	"PBL-000194":["Public assembly plaza","PBL-000045","Classical","leisure","assembly","family_5_civic",12,0,"assembly",Vector3(13.630,11.630,2.067),"priority_civic_utilities_009",[]]
}
const IDS:=["BLD-000022","BLD-000079","BLD-000541","BLD-000542","BLD-000543","BLD-000544","BLD-000545","BLD-000546","BLD-000547","BLD-000548","BLD-000549","BLD-000550","BLD-000801","BLD-000811","BLD-000851","BLD-000852","BLD-000871","BLD-000872","BLD-000881","BLD-000882","BLD-000921","BLD-000922","BLD-000923","BLD-000924","BLD-000925","BLD-000926","BLD-000927","PBL-000046","PBL-000047"]
## Existing paid original 95-definition asset, not a variant and not an
## appended definition. Its original capacity, exterior, stage costs and
## historical construction fingerprints remain authoritative.
const BASE_MEETING:="BLD-000037"
const BASE_MEETING_GATE:="family_1_civic"
const LEISURE_IDS:=["PBL-000044","BLD-007006","BLD-007011","BLD-003066","BLD-007026"]
const PUBLIC_LEISURE_IDS:=["BLD-007021","PBL-000194"]
const PUBLIC_LEISURE_HASHES:={"BLD-007021":"49bf91224bc48eeb637323ce8094faefa348cea88e7b92a133de91cf8a01a6e5","PBL-000194":"7d489e42f606c27a78d61f5350306dc6e6f73e6ca0503fe21c1a690024d08cf8"}
static var _base:Dictionary={}
static var _definitions:Dictionary={}
static var _meshes:Dictionary={}
static var _pictures:Dictionary={}

static func has(id:String)->bool:return ROWS.has(id)
static func kind(id:String)->String:return str(ROWS[id][3]) if has(id) else ""
static func tier(id:String)->String:return str(ROWS[id][4]) if has(id) else ""
static func gate(id:String)->String:return BASE_MEETING_GATE if id==BASE_MEETING else (str(ROWS[id][5]) if has(id) else "")
static func school_tier(id:String)->String:return tier(id) if kind(id)=="school" else ""
static func institute_bonus(id:String)->int:return (3 if tier(id)=="basic" else 10) if kind(id)=="institute" else 0
static func is_leisure(id:String)->bool:return id==BASE_MEETING or kind(id)=="leisure"
static func leisure_relief(id:String)->int:return (1 if id==BASE_MEETING or tier(id)=="meeting" else 2) if is_leisure(id) else 0
static func is_clinic(id:String)->bool:return kind(id)=="clinic"
static func is_storage(id:String)->bool:return kind(id)=="storage"
static func storage_capacity(id:String)->int:return int(ROWS[id][6]) if is_storage(id) else 0
static func storage_lot(id:String)->int:return int(ROWS[id][7]) if is_storage(id) else 0
static func storage_label(id:String)->String:return str(ROWS[id][0]) if is_storage(id) else ""
static func storage_resources(id:String)->Array:return ROWS[id][11].duplicate() if is_storage(id) else []
static func storage_allows(id:String,resource_id:String)->bool:return is_storage(id) and tier(id)=="specific" and resource_id in ROWS[id][11]

static func _load_base()->void:
	if not _base.is_empty():return
	for path in [BASE,CIVIC]:
		var raw=JSON.parse_string(FileAccess.get_file_as_string(path))
		if not raw is Dictionary or not raw.get("records") is Array:
			_base.clear();return
		for d in raw.records:_base[d.id]=d

static func definition(id:String)->Dictionary:
	if not has(id):return {}
	if _definitions.has(id):return _definitions[id].duplicate(true)
	_load_base()
	var r:Array=ROWS[id];var original:Dictionary=_base.get(r[1],{})
	if original.is_empty():return {}
	var d:=original.duplicate(true);var dims:Vector3=r[9]
	d.id=id;d.name=r[0];d.era=r[2];d.role="storage" if kind(id)=="storage" else "civic"
	d.capacity=int(r[6]);d.width_m=snappedf(dims.x,.001);d.depth_m=snappedf(dims.y,.001)
	d.site_width_m=maxf(d.width_m,ceilf(dims.x*100)/100.0);d.site_depth_m=maxf(d.depth_m,ceilf(dims.y*100)/100.0)
	# A compact visual is not a free building. Scale existing finite recipe
	# material bills and labor by area, capped to a practical mobile-game bill.
	var multiplier:=clampf((d.width_m*d.depth_m)/(float(original.site_width_m)*float(original.site_depth_m)),1.0,3.0)
	for stage in d.stages:
		stage.labor_hours=ceili(float(stage.labor_hours)*multiplier)
		for material in stage.materials:stage.materials[material]=ceili(float(stage.materials[material])*multiplier)
	for material in d.maintenance:d.maintenance[material]=ceili(float(d.maintenance[material])*multiplier)
	d.workstation_tags=[];d.erase("operation_blockers")
	if id=="BLD-000022":
		d.site_rule="dry"
		d.techs=["stone_tools"]
		d.stages=[{"name":"Pit base and sealed clay lining","labor_hours":36,"materials":{"alluvial_clay":12,"river_gravel":8}},{"name":"Dry cover and supports","labor_hours":24,"materials":{"oak_branch":6,"willow_twig":4}}]
		d.maintenance={"alluvial_clay":2,"oak_branch":2}
	elif id=="PBL-000044":
		d.site_rule="drained"
		d.stages=[{"name":"Drain and mark communal clearing","labor_hours":12,"materials":{"river_pebble":10}},{"name":"Timber posts and roof frame","labor_hours":24,"materials":{"oak_branch":18,"willow_twig":8}},{"name":"Leaf roof and fiber ties","labor_hours":24,"materials":{"oak_leaf":12,"common_reed_fiber":3}}]
		d.maintenance={"oak_leaf":2,"willow_twig":2}
	elif id=="PBL-000194":
		d.site_rule="drained"
		d.stages=[{"name":"Level and drain courtyard","labor_hours":48,"materials":{"river_pebble":30,"river_gravel":24}},{"name":"Pave public gathering site","labor_hours":72,"materials":{"fired_brick":36,"lime_mortar":12}},{"name":"Set boundary benches and speaker platform","labor_hours":36,"materials":{"oak_plank":18,"cut_limestone_block":12}}]
		d.maintenance={"fired_brick":3,"oak_plank":2}
	elif r[1]=="BLD-000116":
		d.site_rule="drained"
		d.stages[2].name="Roof and simple furnishings"
	elif kind(id) in ["school","institute","leisure"]:
		for i in d.stages.size():
			d.stages[i].name=["Foundation and drainage","Building envelope","Roof and learning furnishings"][mini(i,2)]
	d["procedural_civic_variant"]=true
	d["civic_kind"]=r[3];d["civic_tier"]=r[4];d["civic_gate"]=r[5]
	d["source"]="assets/qa/"+str(r[10])+"_manifest.json"
	d.asset_path="";d.pack_file="";d.mesh_roles={};d["state_mesh_proxy"]=true
	match kind(id):
		"storage":d.notes="Finite local storage of owned "+("dry edible grain and food" if tier(id)=="dry-food" else "the specified crop stock")+". Deposits reserve exact shared inventory; retrieval releases the same receipt. No spoilage, refrigeration, automatic transport or resource grant."
		"clinic":d.notes="Up to four supportive wellbeing visits per willing named staff shift, consuming one owned plantain leaf per visit. No disease diagnosis, clinical treatment, birth service or mortality change."
		"school":d.notes="Actual "+tier(id)+" education attendance and graduation with voluntary named teaching staff and local seats. Shares one research clock for the entire tier; no specialized credential, boarding or automatic skill unlock."
		"leisure":d.notes="Bounded voluntary communal leisure visits at a completed local building. Modest wellbeing relief only; no politics, credentials, research output, or paid attendance. Actual capacity and citizen availability apply."
		"institute":d.notes="Operational institute gives up to "+str(institute_bonus(id))+"% acceleration of the existing active education research-point clocks. Strongest institute applies once; no field-specific scientific experiment, researcher profession, or independent point grant."
	if PUBLIC_LEISURE_HASHES.has(id):
		d["source_mesh_sha256"]=PUBLIC_LEISURE_HASHES[id]
		if id=="BLD-007021":d.notes+=" Quiet exhibition visit only; no curated collections or historical discoveries."
		else:d.notes+=" Voluntary public gathering only; no elections, voting, government or laws."
	_definitions[id]=d
	return d.duplicate(true)

static func expand(base:Dictionary)->Dictionary:return _expand(base,IDS)
static func expand_leisure(base:Dictionary)->Dictionary:return _expand(base,LEISURE_IDS)
static func expand_public_leisure(base:Dictionary)->Dictionary:return _expand(base,PUBLIC_LEISURE_IDS)
static func _expand(base:Dictionary,ids:Array)->Dictionary:
	if not base.get("records") is Array or base.records.is_empty():return {}
	var result:=base.duplicate(true);var present:Dictionary={}
	for row in result.records:present[str(row.id)]=true
	var prefixes:Array=result.get("compatible_prefix_counts",[])
	prefixes.append(result.records.size());result.compatible_prefix_counts=prefixes
	for id in ids:
		if present.has(id):return {}
		var d:=definition(id)
		if d.is_empty():return {}
		result.records.append(d)
	return result

static func profile(id:String)->Dictionary:
	var d:=definition(id)
	if d.is_empty():return {}
	var r:Array=ROWS[id];var category:=str({"storage":"Stores","school":"Education","clinic":"Medical","institute":"Research","leisure":"Services"}[kind(id)])
	var usage:String=d.notes
	if is_leisure(id):usage+=" Up to %d visits per day; relief %d."%[d.capacity,leisure_relief(id)]
	if is_storage(id):usage+=" Capacity %d units; up to %d units per lot."%[storage_capacity(id),storage_lot(id)]
	if tier(id)=="specific" and is_storage(id):usage+=" Accepted stock: "+", ".join(storage_resources(id))+"."
	return {"name":d.name,"category":category,"description":"%s · %.3f × %.3f m measured original R0 footprint."%[d.name,d.width_m,d.depth_m],"use":usage,"find":"Use a verified suitable "+str(d.site_rule)+" site with the full exterior footprint available.","acquire":"Meet the building era and research requirements, reserve real construction materials and use willing workers. "+("No separate technology-point unlock." if gate(id).is_empty() else "Research gate: "+gate(id)+".") ,"status":"Implemented existing bounded service with compact strategy exterior; original authored GLB/Blender art remains archived and is not loaded.","era":d.era,"source":d.source}

static func _palette(id:String)->Array:
	match kind(id):
		"clinic":return [Color("#d6cbb5"),Color("#506e61"),Color("#a6a380")]
		"school":return [Color("#b69f81"),Color("#705743"),Color("#c5a46b")]
		"leisure":return [Color("#bcb09b"),Color("#66795f"),Color("#b69b60")]
		"institute":return [Color("#b2bab8"),Color("#455d68"),Color("#829b9c")]
		_:return [Color("#a89069"),Color("#745e45"),Color("#c5aa76")]

static func _roof(st:SurfaceTool,c:Vector2,x:float,z:float,wall:float,ridge:float,color:Color)->void:
	var a:=Vector3(c.x-x,wall,c.y-z);var b:=Vector3(c.x+x,wall,c.y-z)
	var d:=Vector3(c.x-x,wall,c.y+z);var e:=Vector3(c.x+x,wall,c.y+z)
	var f:=Vector3(c.x,ridge,c.y-z);var g:=Vector3(c.x,ridge,c.y+z)
	st.set_color(color)
	for v in [a,f,b,d,e,g,a,d,g,a,g,f,b,f,g,b,g,e]:st.add_vertex(v)

static func _tower(st:SurfaceTool,c:Vector2,rx:float,rz:float,base:float,top:float,roof:float,color:Color,cap:Color)->void:
	for i in 8:
		var a:=float(i)*TAU/8;var b:=float(i+1)*TAU/8
		var v:=Vector3(c.x+cos(a)*rx,base,c.y+sin(a)*rz)
		var w:=Vector3(c.x+cos(b)*rx,base,c.y+sin(b)*rz)
		var x:=Vector3(v.x,top,v.z);var y:=Vector3(w.x,top,w.z)
		st.set_color(color)
		for p in [v,w,y,v,y,x]:st.add_vertex(p)
		st.set_color(cap)
		st.add_vertex(x);st.add_vertex(y);st.add_vertex(Vector3(c.x,roof,c.y))

static func _hall(st:SurfaceTool,c:Vector2,x:float,z:float,ground:float,h:float,wall:Color,roof:Color,accent:Color)->void:
	var wall_h:=h*.68
	Geometry._box(st,Vector3(c.x-x*.94,ground,c.y-z*.94),Vector3(c.x+x*.94,wall_h,c.y+z*.94),wall)
	_roof(st,c,x,z,wall_h,h,roof)
	Geometry._box(st,Vector3(c.x-x*.16,ground,c.y+z*.94),Vector3(c.x+x*.16,wall_h*.78,c.y+z*.95),Color("#51443a"))
	for off in [-.59,.59]:
		var at:=c.x+x*float(off)
		Geometry._box(st,Vector3(at-x*.09,wall_h*.4,c.y+z*.94),Vector3(at+x*.09,wall_h*.68,c.y+z*.95),accent.darkened(.18))

static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var r:Array=ROWS[id];var dims:Vector3=r[9];var form:String=r[8]
	var x:=dims.x*.5;var z:=dims.y*.5;var h:=dims.z;var ground:=minf(.12,h*.12)
	var p:=_palette(id);var wall:Color=p[0];var roof:Color=p[1];var accent:Color=p[2]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,ground,z),Color("#99937f"))
	if form=="pit":
		_tower(st,Vector2.ZERO,x*.75,z*.75,ground,h*.65,h,wall,roof)
	elif form in ["cellar","potato"]:
		_hall(st,Vector2(-x*.23,0),x*.67,z*.75,ground,h,wall,Color("#78805a"),accent)
		if form=="potato":_hall(st,Vector2(x*.57,-z*.12),x*.36,z*.6,ground,h*.8,wall,Color("#78805a"),accent)
	elif form=="millet":
		for off in [-.57,0.,.57]:_tower(st,Vector2(x*float(off),-z*.17),x*.26,z*.43,ground,h*.57,h,wall,roof)
	elif form in ["rice","flax","cotton","barley","vegetable","legume","wheat","maize"]:
		var long:=form in ["rice","flax","cotton"]
		_hall(st,Vector2(-x*.12,-z*.17),x*.82,z*.63,ground,h*(.82 if form in ["wheat","maize"] else 1.0),wall,roof,accent)
		if form in ["wheat","maize"]:_tower(st,Vector2(x*.66,-z*.31),x*.23,z*.28,ground,h*.72,h,wall.lightened(.15),roof)
		elif form=="legume":_hall(st,Vector2(x*.59,z*.53),x*.35,z*.37,ground,h*.58,wall,roof,accent)
		for i in (4 if long else 2):
			var at:=-x*.7+float(i)*x*.34
			Geometry._box(st,Vector3(at,ground,z*.50),Vector3(at+x*.22,ground+h*.12,z*.83),accent)
	elif form=="assembly":
		Geometry._box(st,Vector3(-x*.8,ground,-z*.8),Vector3(x*.8,h*.14,z*.8),wall)
		Geometry._box(st,Vector3(-x*.40,h*.14,-z*.72),Vector3(x*.40,h*.30,-z*.45),accent)
		for side in [-.73,.73]:
			Geometry._box(st,Vector3(x*side-x*.08,h*.14,-z*.60),Vector3(x*side+x*.08,h*.26,z*.58),roof)
			Geometry._box(st,Vector3(x*side-x*.05,h*.26,-z*.74),Vector3(x*side+x*.05,h,-z*.64),accent)
	elif form=="meeting":
		_tower(st,Vector2.ZERO,x*.86,z*.86,ground,h*.52,h,wall,roof)
	elif form in ["theatre","sports"]:
		for i in 4:
			var a:=-z*.8+i*z*.25
			Geometry._box(st,Vector3(-x*.85,ground,a),Vector3(x*.85,ground+h*.11*(4-i),a+z*.2),wall)
		Geometry._box(st,Vector3(-x*.8,ground,z*.45),Vector3(x*.8,h*.2,z*.94),accent)
		_roof(st,Vector2(0,z*.72),x*.82,z*.21,h*.65,h,roof)
	elif form.begins_with("teaching") or form=="herbal_shelter":
		# Open roof supported by visible posts with an adjacent small closed hut.
		for xx in [-.78,.05]:
			for zz in [-.72,.12]:
				var at:=Vector3(x*float(xx),ground,z*float(zz))
				Geometry._box(st,at,Vector3(at.x+.12,h*.65,at.z+.12),accent.darkened(.2))
		_roof(st,Vector2(-x*.38,-z*.30),x*.48,z*.5,h*.65,h,roof)
		_hall(st,Vector2(x*.53,-z*.08),x*.4,z*.55,ground,h*.78,wall,roof,accent)
		for i in 3:
			var at:=-x*.72+i*x*.36
			Geometry._box(st,Vector3(at,ground,z*.45),Vector3(at+x*.24,h*.14,z*.63),accent)
	elif form=="herbal_clinic":
		_hall(st,Vector2(-x*.2,-z*.17),x*.72,z*.62,ground,h,wall,roof,accent)
		_hall(st,Vector2(x*.60,z*.32),x*.32,z*.56,ground,h*.75,wall,roof,accent)
		Geometry._box(st,Vector3(x*.4,ground,z*.8),Vector3(x*.76,h*.16,z*.95),accent)
	elif "numeracy" in form or form in ["lab_stone","lab_chemistry"]:
		_tower(st,Vector2(-x*.38,-z*.11),x*.53,z*.69,ground,h*.65,h,wall,roof)
		_hall(st,Vector2(x*.50,-z*.11),x*.41,z*.57,ground,h*.76,wall,roof,accent)
	else:
		_hall(st,Vector2(-x*.30,-z*.11),x*.61,z*.71,ground,h,wall,roof,accent)
		_hall(st,Vector2(x*.56,-z*.17),x*.38,z*.56,ground,h*(.76 if kind(id)=="school" else .62),wall,roof,accent)
		if kind(id)=="institute":
			Geometry._box(st,Vector3(x*.44,ground,z*.50),Vector3(x*.80,h*.17,z*.84),accent)
		else:
			for i in 3:
				var at:=-x*.68+i*x*.29
				Geometry._box(st,Vector3(at,ground,z*.68),Vector3(at+x*.18,h*.14,z*.86),accent)
	st.generate_normals()
	var material:=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true;material.roughness=.92
	st.set_material(material)
	var result:=st.commit();_meshes[id]=result;return result

static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _pictures.has(id):return _pictures[id]
	var p:=_palette(id);var a:String=p[0].to_html(false);var b:String=p[1].to_html(false);var c:String=p[2].to_html(false)
	var form:=str(ROWS[id][8]);var label:=str({"storage":"Storage","clinic":"Care","school":"School","institute":"Research","leisure":"Community"}[kind(id)])
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><rect width="128" height="128" rx="12" fill="#ddd8c8"/><path fill="#a5a28d" d="M8 88L66 57L121 87L61 119Z"/>'
	# These two starter shelters share one teaching-service owner and the
	# actual post-supported canopy + adjacent hut mesh form. Distinguish
	# their existing names and measured envelope, not invented curricula.
	if id in ["BLD-000851","BLD-000852"]:
		var dims:Vector3=ROWS[id][9]
		label="Literacy" if id=="BLD-000851" else "Numeracy"
		svg+='<g transform="translate(64 84) scale(%.4f %.4f) translate(-64 -84)">'%[dims.x/18.0,dims.z/4.568]
		svg+='<path fill="#'+a+'" d="M70 55L95 67V92L70 80Z"/><path fill="#'+c+'" d="M95 67L112 56V80L95 92Z"/><path fill="#'+b+'" d="M65 55L84 36L117 56L95 72Z"/><path fill="#51443a" d="M97 72L105 67V86L97 91Z"/>'
		svg+='<path stroke="#'+c+'" stroke-width="3" d="M19 60V89M64 72V102M40 49V76M80 60V86"/><path fill="#'+b+'" d="M12 59L32 31L83 55L64 77Z"/><path fill="#'+c+'" d="M22 87L34 80L43 85L31 92ZM38 94L50 87L59 92L47 99ZM54 101L66 94L75 99L63 106Z"/></g>'
		# Vector badge is legible even when a platform SVG decoder cannot
		# rasterize text; it identifies the existing plan title only.
		svg+='<circle cx="15" cy="15" r="11" fill="#374d43"/>'
		if id=="BLD-000851":svg+='<path d="M8 9Q12 8 15 11Q18 8 22 9V21Q18 20 15 23Q12 20 8 21Z M15 11V23" fill="none" stroke="#fff7de" stroke-width="1.5" stroke-linejoin="round"/>'
		else:svg+='<path d="M9 10V21M13 10V21M17 10V21M21 10V21M7 18L23 13" fill="none" stroke="#fff7de" stroke-width="1.6" stroke-linecap="round"/>'
	elif form=="assembly":svg+='<path fill="#'+a+'" d="M19 74L64 47L109 74L64 102Z"/><path fill="#'+b+'" d="M25 72L63 52L68 57L31 78ZM64 95L104 74L98 69L59 90Z"/><path fill="#'+c+'" d="M43 56L65 43L83 53L63 66Z"/>'
	elif form=="pit":svg+='<ellipse cx="64" cy="81" rx="37" ry="18" fill="#'+a+'"/><ellipse cx="64" cy="76" rx="31" ry="15" fill="#'+b+'"/><path stroke="#'+c+'" stroke-width="3" d="M41 73L84 82M44 66L88 75"/>'
	else:
		svg+='<path fill="#'+a+'" d="M20 53L62 73L62 101L20 81Z"/><path fill="#'+c+'" d="M62 73L96 52L96 80L62 101Z"/><path fill="#'+b+'" d="M14 53L43 28L68 39L103 50L62 76Z"/><path fill="#394748" d="M72 75L83 69L83 90L72 96Z"/>'
		if kind(id)=="storage":svg+='<path stroke="#'+b+'" stroke-width="4" d="M21 91L42 101M34 87L55 97"/>'
		elif kind(id)=="clinic":svg+='<path stroke="#58826a" stroke-width="5" d="M43 57V75M34 66H52"/>'
		elif kind(id)=="institute":svg+='<rect x="86" y="53" width="17" height="30" rx="2" fill="#'+a+'"/><path stroke="#'+b+'" stroke-width="2" d="M90 60H99M90 66H99"/>'
		else:svg+='<path fill="#'+a+'" d="M87 48L108 60L108 82L87 72Z"/><path fill="#'+b+'" d="M83 49L95 36L113 59L106 64Z"/>'
	svg+='<text x="64" y="15" fill="#374d43" text-anchor="middle" font-size="10" font-family="sans-serif">'+label+'</text></svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var texture:=ImageTexture.create_from_image(image);_pictures[id]=texture;return texture


# Release only cold generated card textures, never placed geometry or data.
static func picture_cache_count()->int:return _pictures.size()
static func trim_pictures(keep:int)->void:
	while _pictures.size()>maxi(0,keep):
		_pictures.erase(_pictures.keys()[0])
