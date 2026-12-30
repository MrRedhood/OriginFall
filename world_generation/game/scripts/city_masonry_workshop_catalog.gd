extends RefCounted
## Authored Adobe Clay Preparation Yard, unfired Adobe Brickworks, and
## Fired Clay Brickworks' exact existing clay-to-fired-brick specialization.
## Game resources, reservations and elapsed labor only; no process instructions.
const PATH:="res://game/data/city_masonry_workshops.json"
const IDS:=["BLD-000251","BLD-000271","BLD-000272"]
const PREP:="BLD-000251"
const ADOBE:="BLD-000271"
const FIRED:="BLD-000272"
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
static var _rows:Dictionary={}
static var _data:Dictionary={}
static var _loaded:=false
static var _meshes:Dictionary={}
static var _cards:Dictionary={}
static func _sha(v:Variant)->bool:
	if not v is String or v.length()!=64:return false
	for c in v:
		if c not in "0123456789abcdef":return false
	return true
static func _num(v:Variant,lo:float,hi:float)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)>=lo and float(v)<=hi
static func _load()->bool:
	if _loaded:return _rows.size()==IDS.size()
	_loaded=true
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not doc is Dictionary or doc.get("schema")!=1 or doc.get("policy")!="originfall.masonry_workshops.v1" or not doc.get("records") is Array or doc.records.size()!=IDS.size() or not doc.get("audit") is Array or doc.audit.size()!=50 or not doc.get("source_sha256") is Dictionary:return false
	var rows:Dictionary={}
	var stations:=[PREP,ADOBE,"BLD-000040"];var recipes_list:=["prepare_adobe_mix","cure_adobe_brick","brick_from_clay"]
	for i in IDS.size():
		var r:Variant=doc.records[i]
		if not r is Dictionary or r.get("id")!=IDS[i] or r.get("station")!=stations[i] or r.get("recipe")!=recipes_list[i] or not r.get("name") is String or r.get("style") not in ["adobe_mix","adobe_brick","fired_brick"] or not r.get("source") is String or not _sha(doc.source_sha256.get(r.source)) or not _sha(r.get("source_mesh_sha256")):return false
		for key in ["width_m","height_m","depth_m","site_width_m","site_depth_m"]:
			if not _num(r.get(key),1,50):return false
		for key in ["r0_min_mm","r0_max_mm"]:
			if not r.get(key) is Array or r[key].size()!=3:return false
			for v in r[key]:
				if not _num(v,-50000,50000) or floorf(float(v))!=float(v):return false
		var ext:=Vector3((r.r0_max_mm[0]-r.r0_min_mm[0])/1000.0,(r.r0_max_mm[1]-r.r0_min_mm[1])/1000.0,(r.r0_max_mm[2]-r.r0_min_mm[2])/1000.0)
		if r.site_width_m<r.width_m or r.site_depth_m<r.depth_m or absf(ext.x-float(r.width_m))>.02 or absf(ext.y-float(r.height_m))>.02 or absf(ext.z-float(r.depth_m))>.02:return false
		if absf(float(r.site_width_m)-2.0*maxf(absf(float(r.r0_min_mm[0])),absf(float(r.r0_max_mm[0])))/1000.0)>.03 or absf(float(r.site_depth_m)-2.0*maxf(absf(float(r.r0_min_mm[2])),absf(float(r.r0_max_mm[2])))/1000.0)>.03:return false
		rows[r.id]=r
	var seen:Dictionary={};var counts:={"mapped":0,"existing":0,"blocked":0}
	for a in doc.audit:
		if not a is Array or a.size()!=3 or not a[0] is String or seen.has(a[0]) or not counts.has(a[1]) or not a[2] is String:return false
		seen[a[0]]=true;counts[a[1]]+=1
		if a[1]=="mapped" and (not rows.has(a[0]) or rows[a[0]].recipe!=a[2]):return false
	if counts.mapped!=3 or counts.existing!=4 or counts.blocked!=43:return false
	_rows=rows;_data=doc;return true
static func has(id:String)->bool:return _load() and _rows.has(id)
static func station(id:String)->String:return str(_rows[id].station) if has(id) else id
static func recipe_ids(id:String)->Array:return [str(_rows[id].recipe)] if has(id) else []
static func supports_recipe(id:String,rid:String)->bool:return not has(id) or rid==str(_rows[id].recipe)
static func profession(id:String)->String:return {"BLD-000251":"Adobe material worker","BLD-000271":"Adobe brickmaker","BLD-000272":"Fired brickmaker"}.get(id,"")
static func recipes(id:String,catalog,era:String="")->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	if not has(id):return result
	for r in catalog.list_recipes(era,station(id)):
		if supports_recipe(id,r.id):result.append(r)
	return result
static func summary()->Dictionary:return _data.get("counts",{}).duplicate(true) if _load() else {}
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var r:Dictionary=_rows[id];var stages:Array;var techs:Array;var maintenance:Dictionary
	if id==PREP:
		stages=[{"name":"Prepare ground and clay beds","labor_hours":32,"materials":{"river_gravel":12,"alluvial_clay":16}},{"name":"Complete shelter and empty fittings","labor_hours":48,"materials":{"oak_log":16,"common_reed_thatch":20,"oak_branch":10}}]
		techs=["stone_tools","masonry.adobe"];maintenance={"alluvial_clay":3,"oak_branch":2}
	elif id==ADOBE:
		stages=[{"name":"Prepare stable bed","labor_hours":40,"materials":{"river_gravel":16,"oak_branch":12}},{"name":"Complete work shade and empty curing racks","labor_hours":60,"materials":{"oak_log":20,"common_reed_thatch":24,"willow_twig":12}}]
		techs=["stone_tools","masonry.adobe"];maintenance={"oak_branch":4,"willow_twig":2}
	else:
		stages=[{"name":"Foundation","labor_hours":90,"materials":{"river_gravel":18}},{"name":"Brickworks exterior","labor_hours":195,"materials":{"alluvial_clay":60,"river_pebble":24}},{"name":"Final shelter","labor_hours":90,"materials":{"oak_branch":24,"common_reed_thatch":30}}]
		techs=["stone_tools","fired_ceramics"];maintenance={"alluvial_clay":12,"river_pebble":6}
	var notes:="Finite game material transformation with existing production escrow, elapsed hours and actual assigned work. "
	if id==PREP:notes+="Prepare only adobe mix from owned stock; no curing or free resources."
	elif id==ADOBE:notes+="Cure only owned adobe mix into unfired adobe brick stock. Not a kiln; no fuel or firing."
	else:notes+="Run only the existing fired-clay brick recipe; no adobe processing or other ceramics."
	return {"id":id,"name":r.name,"era":"Neolithic","role":"processing","capacity":0,"width_m":float(r.width_m),"depth_m":float(r.depth_m),"site_width_m":float(r.site_width_m),"site_depth_m":float(r.site_depth_m),"max_slope_deg":8,"site_rule":"drained","wear_per_day":4 if id!=FIRED else 9,"techs":techs,"stages":stages,"maintenance":maintenance,"workstation_tags":["masonry.adobe"] if id!=FIRED else ["pottery_kiln","kiln"],"notes":notes,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_masonry_workshop":true,"recipe_station":r.station,"recipe_ids":[r.recipe],"industry_profession":profession(id),"source":r.source,"has_foundation":false}
static func expand(base:Dictionary)->Dictionary:
	if not _load() or not base.get("records") is Array:return {}
	var known:Dictionary={}
	for row in base.records:
		if not row is Dictionary or known.has(row.get("id")):return {}
		known[row.id]=row
	var out:=base.duplicate(true);var added:Array=[]
	for id in IDS:
		var d:=definition(id)
		if known.has(id):
			if known[id]!=d:return {}
		else:
			if id==FIRED and (not known.has("BLD-000040") or known["BLD-000040"].get("role")!="processing"):return {}
			added.append(d)
	if not added.is_empty():
		if not out.has("compatible_prefix_counts"):out.compatible_prefix_counts=[]
		out.compatible_prefix_counts.append(out.records.size());out.records.append_array(added)
	return out
static func profile(id:String)->Dictionary:
	if not has(id):return {}
	var d:=definition(id)
	return {"name":d.name,"category":"Industry","description":"Measured original %.2f × %.2f m exterior; compact Android ground envelope and source-specific form."%[d.width_m,d.depth_m],"use":d.notes,"find":"Complete on suitable dry ground with finite inputs.","acquire":"Unlock actual linked research, complete all construction stages, then run listed recipe "+str(_rows[id].recipe)+".","status":"Verified actual owned-stock processing; no new process claimed beyond listed recipe.","era":d.era,"source":d.source}
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var r:Dictionary=_rows[id];var x:=float(r.width_m)*.5;var z:=float(r.depth_m)*.5;var h:=float(r.height_m)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood:=Color("#96744e");var clay:=Color("#b79470");var roof:=Color("#777752")
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,h*.035,z),clay)
	if id==FIRED:
		Geometry._box(st,Vector3(-x*.86,h*.035,-z*.83),Vector3(x*.3,h*.72,z*.78),Color("#955f49"))
		Geometry._box(st,Vector3(-x*.95,h*.72,-z*.92),Vector3(x*.38,h*.88,z*.89),Color("#765c4c"))
		Geometry._box(st,Vector3(-x*.76,h*.88,-z*.7),Vector3(x*.2,h,z*.67),Color("#765c4c"))
		for zz in [-.65,.65]:Geometry._box(st,Vector3(x*.78,h*.035,z*zz-z*.035),Vector3(x*.87,h*.72,z*zz+z*.035),wood)
		Geometry._box(st,Vector3(x*.38,h*.72,-z*.85),Vector3(x*.95,h*.8,z*.85),roof)
	else:
		# Two empty preparation beds or empty curing racks. No fake product.
		for xx in [-.85,-.05]:
			for zz in [-.76,.76]:Geometry._box(st,Vector3(x*xx-x*.035,h*.035,z*zz-z*.055),Vector3(x*xx+x*.035,h*.85,z*zz+z*.055),wood)
		Geometry._box(st,Vector3(-x*.95,h*.84,-z*.88),Vector3(x*.08,h*.92,z*.88),roof)
		Geometry._box(st,Vector3(-x*.8,h*.92,-z*.65),Vector3(-x*.04,h,z*.65),roof.lightened(.12))
		for zz in [-.49,.49]:
			Geometry._box(st,Vector3(x*.13,h*.04,z*zz-z*.26),Vector3(x*.88,h*.13,z*zz-z*.21),wood)
			Geometry._box(st,Vector3(x*.13,h*.04,z*zz+z*.21),Vector3(x*.88,h*.13,z*zz+z*.26),wood)
		if id==ADOBE:Geometry._box(st,Vector3(x*.1,h*.79,-z*.88),Vector3(x*.85,h*.86,-z*.40),roof)
	st.generate_normals()
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.94;st.set_material(mat)
	var result:=st.commit();_meshes[id]=result;return result
static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _cards.has(id):return _cards[id]
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><rect width="128" height="128" rx="12" fill="#dedbd0"/><path d="M7 83L63 55L121 83L63 116Z" fill="#b79470"/>'
	if id==FIRED:svg+='<path d="M15 47L63 70V99L15 77Z" fill="#955f49"/><path d="M63 70L99 48V78L63 99Z" fill="#82523e"/><path d="M10 47L35 24L105 47L63 72Z" fill="#765c4c"/><path stroke="#96744e" stroke-width="5" d="M102 56V99"/>'
	else:svg+='<path stroke="#96744e" stroke-width="5" d="M17 46V88 M58 58V99 M40 31V72"/><path d="M9 46L32 23L71 52L58 61Z" fill="#777752"/><path d="M72 63L106 77L91 87L58 73Z M70 83L102 95L88 104L56 91Z" fill="none" stroke="#96744e" stroke-width="4"/>'
	svg+='</svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var card:=ImageTexture.create_from_image(image);_cards[id]=card;return card
