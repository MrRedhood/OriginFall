extends RefCounted
## Append-only, measured civilian workstation variants. Shared recipe IDs and
## authoritative production receipts; no new production systems, stock or
## implicit permission to use a whole legacy workstation's recipe catalog.
const PATH:="res://game/data/city_recipe_variants.json"
const BASE:="res://game/data/building_definitions.json"
const POLICY:="originfall.recipe_variants.v1"
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const LIMIT:=160
const CACHE_LIMIT:=24
const PROFESSION:={"grain":"Grain cleaner","seed":"Seed sorter","preserve":"Food preservation worker","honey":"Honey sorter","stone":"Stone processor"}
const ERAS:=["Stone Age","Neolithic","Copper Age","Bronze Age","Iron Age","Classical","Medieval","Industrial","Modern","Space Age","Far Future"]
static var IDS:Array[String]=[]
static var _loaded:=false
static var _rows:Dictionary={}
static var _defs:Dictionary={}
static var _data:Dictionary={}
static var _meshes:Dictionary={}
static var _mesh_lru:Array[String]=[]
static var _cards:Dictionary={}
static var _card_lru:Array[String]=[]
static func _id(v:Variant)->bool:
	return v is String and v.begins_with("BLD-") and v.length()==10 and v.substr(4).is_valid_int() and "BLD-%06d"%int(v.substr(4))==v
static func _num(v:Variant,lo:float,hi:float)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)>=lo and float(v)<=hi
static func _sha(v:Variant)->bool:
	if not v is String or v.length()!=64:return false
	for c in v:
		if c not in "0123456789abcdef":return false
	return true
static func _load()->bool:
	if _loaded:return not _defs.is_empty()
	_loaded=true
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var base:Variant=JSON.parse_string(FileAccess.get_file_as_string(BASE))
	if not doc is Dictionary or doc.get("schema")!=1 or doc.get("policy")!=POLICY or not doc.get("records") is Array or doc.records.size()>LIMIT or not doc.get("source_sha256") is Dictionary or not doc.get("counts") is Dictionary or not doc.get("audit") is Array or doc.audit.size()>LIMIT or not base is Dictionary or not base.get("records") is Array:return false
	var originals:Dictionary={}
	for r in base.records:
		if r.get("role")=="processing" and r.get("operation_blockers",[]).is_empty():originals[r.id]=r
	var defs:Dictionary={};var rows:Dictionary={};var prior:=""
	for r in doc.records:
		if not r is Dictionary or not _id(r.get("id")) or r.id<=prior or originals.has(r.id) or not originals.has(r.get("template")) or not _id(r.get("station")) or r.id==r.station or not PROFESSION.has(r.get("form")) or r.get("era") not in ERAS or ERAS.find(r.era)<ERAS.find(originals[r.template].era) or not r.get("name") is String or r.name.is_empty() or r.name.length()>100 or not r.get("recipes") is Array or r.recipes.is_empty() or r.recipes.size()>64:return false
		if not r.get("source") is String or not r.source.begins_with("assets/qa/") or not _sha(doc.source_sha256.get(r.source)) or not _sha(r.get("source_mesh_sha256")):return false
		var recipe_prior:=""
		for rid in r.recipes:
			if not rid is String or rid.is_empty() or rid.length()>120 or rid<=recipe_prior:return false
			recipe_prior=rid
		for k in ["width_m","height_m","depth_m","site_width_m","site_depth_m"]:
			if not _num(r.get(k),.05 if k=="height_m" and r.id=="BLD-000045" else 1.0,100):return false
		if r.site_width_m<r.width_m or r.site_depth_m<r.depth_m:return false
		for key in ["r0_min_mm","r0_max_mm"]:
			if not r.get(key) is Array or r[key].size()!=3:return false
			for v in r[key]:
				if not _num(v,-100000,100000) or float(v)!=floorf(float(v)):return false
		var ext:=Vector3((r.r0_max_mm[0]-r.r0_min_mm[0])/1000.0,(r.r0_max_mm[1]-r.r0_min_mm[1])/1000.0,(r.r0_max_mm[2]-r.r0_min_mm[2])/1000.0)
		if absf(ext.x-float(r.width_m))>.02 or absf(ext.z-float(r.depth_m))>.02 or absf(ext.y-float(r.height_m))>.02 or absf(float(r.site_width_m)-2.0*maxf(absf(float(r.r0_min_mm[0])),absf(float(r.r0_max_mm[0])))/1000.0)>.03 or absf(float(r.site_depth_m)-2.0*maxf(absf(float(r.r0_min_mm[2])),absf(float(r.r0_max_mm[2])))/1000.0)>.03:return false
		var d:Dictionary=originals[r.template].duplicate(true)
		var scale:=clampf(float(r.width_m)*float(r.depth_m)/(float(d.site_width_m)*float(d.site_depth_m)),1.0,3.0)
		d.id=r.id;d.name=r.name;d.era=r.era;d.width_m=float(r.width_m);d.depth_m=float(r.depth_m);d.site_width_m=float(r.site_width_m);d.site_depth_m=float(r.site_depth_m)
		for stage in d.stages:
			stage.labor_hours=maxi(1,ceili(float(stage.labor_hours)*scale))
			for res in stage.materials:stage.materials[res]=maxi(1,ceili(float(stage.materials[res])*scale))
		for res in d.maintenance:d.maintenance[res]=maxi(1,ceili(float(d.maintenance[res])*scale))
		d.notes="Operational "+str(PROFESSION[r.form]).to_lower()+" workplace for the listed owned-stock recipes only. Uses original recipe inputs, outputs, research and work time. No automatic harvesting, power, cold chain or new processing capabilities."
		d.asset_path="";d.pack_file="";d.mesh_roles={}
		d["state_mesh_proxy"]=true;d["procedural_recipe_variant"]=true;d["recipe_station"]=r.station;d["recipe_ids"]=r.recipes.duplicate();d["industry_profession"]=PROFESSION[r.form];d["source"]=r.source
		defs[r.id]=d;rows[r.id]=r.duplicate(true);prior=r.id
	var mapped:=0;var existing:=0;var blocked:=0;var seen:Dictionary={}
	for row in doc.audit:
		if not row is Array or row.size()!=3 or not _id(row[0]) or seen.has(row[0]):return false
		seen[row[0]]=true
		if row[1]=="mapped":
			mapped+=1
			if not defs.has(row[0]) or defs[row[0]].recipe_station!=row[2]:return false
		elif row[1]=="blocked":blocked+=1
		elif row[1]=="existing":existing+=1
		else:return false
	if mapped!=defs.size() or int(doc.counts.get("mapped",-1))!=mapped or int(doc.counts.get("existing",-1))!=existing or int(doc.counts.get("blocked",-1))!=blocked or int(doc.counts.get("audited",-1))!=doc.audit.size():return false
	_defs=defs;_rows=rows;_data=doc;IDS.assign(defs.keys());return not defs.is_empty()
static func _static_init()->void:_load()
static func has(id:String)->bool:return _load() and _defs.has(id)
static func definition(id:String)->Dictionary:return _defs.get(id,{}).duplicate(true) if has(id) else {}
static func station(id:String)->String:return str(_rows[id].station) if has(id) else id
static func recipe_ids(id:String)->Array:return _rows[id].recipes.duplicate() if has(id) else []
static func supports_recipe(id:String,rid:String)->bool:return not has(id) or rid in _rows[id].recipes
static func profession(id:String)->String:return str(PROFESSION[_rows[id].form]) if has(id) else ""
static func recipes(id:String,catalog,era:String="")->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	if not has(id):return result
	for r in catalog.list_recipes(era,station(id)):
		if supports_recipe(id,str(r.id)):result.append(r)
	return result
static func summary()->Dictionary:return _data.get("counts",{}).duplicate(true) if _load() else {}
static func expand(base:Dictionary)->Dictionary:
	if not _load() or not base.get("records") is Array:return {}
	var known:Dictionary={}
	for r in base.records:
		if not r is Dictionary or known.has(r.get("id")):return {}
		known[r.id]=r
	var out:=base.duplicate(true);var new_rows:Array=[]
	if not out.has("compatible_prefix_counts"):out["compatible_prefix_counts"]=[]
	for id in IDS:
		var d:Dictionary=_defs[id];var r:Dictionary=_rows[id]
		if known.has(id):
			if known[id]!=d:return {}
			continue
		if not known.has(r.template) or known[r.template].role!="processing" or not known.has(r.station) or known[r.station].role!="processing" or not known[r.station].get("operation_blockers",[]).is_empty():return {}
		if known[r.station].has("recipe_ids"):
			for rid in r.recipes:
				if rid not in known[r.station].recipe_ids:return {}
		if str(known[r.station].get("recipe_station",r.station))!=r.station:return {}
		new_rows.append(d.duplicate(true))
	if not new_rows.is_empty():out.compatible_prefix_counts.append(out.records.size());out.records.append_array(new_rows)
	return out
static func profile(id:String)->Dictionary:
	if not has(id):return {}
	var d:Dictionary=_defs[id];var row:Dictionary=_rows[id]
	return {"name":d.name,"category":"Industry","description":"Measured %.2f × %.2f m original exterior, %.2f × %.2f m reserved site; compact Android proxy."%[d.width_m,d.depth_m,d.site_width_m,d.site_depth_m],"use":d.notes,"find":"Meet "+str(d.site_rule).replace("_"," ")+" site rules and construction requirements.","acquire":"Research applicable existing technology, build with finite resources, then assign actual work. Recipes: "+", ".join(row.recipes)+".","status":"Verified operational recipe variant of existing workstation "+row.station+"; archived original art intact.","era":d.era,"source":row.source}
static func _colors(id:String)->Array[Color]:
	var form:String=_rows[id].form;var wall:=Color("#ab936e");var roof:=Color("#707e6a");var apron:=Color("#a79a80")
	match form:
		"grain":wall=Color("#b5a270");roof=Color("#75633e")
		"seed":wall=Color("#97876c");roof=Color("#607651")
		"preserve":wall=Color("#a39983");roof=Color("#566e65")
		"honey":wall=Color("#beab72");roof=Color("#92683d")
		"stone":wall=Color("#a3a19a");roof=Color("#666d71")
	var variation:=float(abs(int(id.hash())%11))*.012
	return [wall.lightened(variation),roof.darkened(variation*.6),apron]
static func _store(cache:Dictionary,lru:Array[String],id:String,value:Variant)->Variant:
	lru.erase(id);lru.append(id);cache[id]=value
	if lru.size()>CACHE_LIMIT:cache.erase(lru.pop_front())
	return value
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _store(_meshes,_mesh_lru,id,_meshes[id])
	var row:Dictionary=_rows[id];var p:=_colors(id);var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x:=float(row.width_m)*.5;var z:=float(row.depth_m)*.5;var h:=float(row.height_m)
	if id=="BLD-000045":
		# The exact original is a very low open-air threshing floor, not a
		# roofed milling building. Keep a shallow circular earthen apron.
		var center:=Vector3(0,h*.55,0)
		for i in 18:
			var a:=TAU*i/18.0;var b:=TAU*(i+1)/18.0
			var av:=Vector3(cos(a)*x,h*.55,sin(a)*z);var bv:=Vector3(cos(b)*x,h*.55,sin(b)*z)
			var ab:=Vector3(av.x,0,av.z);var bb:=Vector3(bv.x,0,bv.z)
			st.set_color(p[2])
			for v in [center,bv,av,ab,av,bv,ab,bv,bb]:st.add_vertex(v)
		for i in [-1.,1.]:
			Geometry._box(st,Vector3(x*.5*float(i)-.2,h*.55,-z*.58),Vector3(x*.5*float(i)+.2,h,-z*.38),p[0])
		st.generate_normals();var material:=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true;material.roughness=.93;material.cull_mode=BaseMaterial3D.CULL_DISABLED;st.set_material(material)
		return _store(_meshes,_mesh_lru,id,st.commit())
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,h*.025,z),p[2])
	# One functional covered work bay and an exterior sorting/drying apron.
	Geometry._box(st,Vector3(-x*.90,h*.025,-z*.89),Vector3(x*.90,h*.61,z*.18),p[0])
	Geometry._box(st,Vector3(-x*.95,h*.61,-z*.95),Vector3(x*.95,h*.73,z*.35),p[1])
	Geometry._box(st,Vector3(-x*.68,h*.73,-z*.75),Vector3(x*.68,h,z*.15),p[1].lightened(.07))
	for side in [-1.,1.]:
		var at:=x*.69*float(side)
		Geometry._box(st,Vector3(at-.10,h*.025,z*.90-.10),Vector3(at+.10,h*.44,z*.90+.10),p[2].darkened(.27))
	Geometry._box(st,Vector3(-x*.76,h*.44,z*.18),Vector3(x*.76,h*.48,z*.94),p[1])
	for i in [-1.,0.,1.]:
		var at:=x*.43*float(i);var half:=minf(x*.16,.75)
		Geometry._box(st,Vector3(at-half,h*.025,z*.35),Vector3(at+half,h*.14,z*.77),p[0].darkened(.2))
	st.generate_normals();var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.93;st.set_material(mat)
	return _store(_meshes,_mesh_lru,id,st.commit())
static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _cards.has(id):return _store(_cards,_card_lru,id,_cards[id])
	var row:Dictionary=_rows[id];var p:=_colors(id);var wall:="#"+p[0].to_html(false);var roof:="#"+p[1].to_html(false);var apron:="#"+p[2].to_html(false)
	var w:=clampf(45+9.0*float(row.width_m)/float(row.depth_m),45,83);var l:=64-w/2
	var svg:="<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128' viewBox='0 0 128 128'><rect width='128' height='128' rx='12' fill='#d6ddd0'/><ellipse cx='64' cy='105' rx='49' ry='10' fill='#acb7a4'/><rect x='%.2f' y='49' width='%.2f' height='40' fill='%s'/><path d='M %.2f 49 L 64 25 L %.2f 49 Z' fill='%s'/><rect x='%.2f' y='81' width='%.2f' height='23' fill='%s'/><path d='M %.2f 81 L %.2f 81 L %.2f 70 L %.2f 70 Z' fill='%s'/><rect x='41' y='89' width='15' height='8' fill='#776f58'/><rect x='72' y='89' width='15' height='8' fill='#776f58'/></svg>"%[l,w,wall,l-5,l+w+5,roof,l,w,apron,l-3,l+w+3,l+w-2,l+2,roof]
	if id=="BLD-000045":
		svg="<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128'><rect width='128' height='128' rx='12' fill='#d6ddd0'/><ellipse cx='64' cy='67' rx='48' ry='37' fill='%s'/><ellipse cx='64' cy='67' rx='38' ry='29' fill='%s'/><path d='M35 45 L53 40 M75 40 L93 45 M28 80 L47 86 M81 86 L100 80' stroke='%s' stroke-width='5'/></svg>"%[apron,wall,roof]
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	return _store(_cards,_card_lru,id,ImageTexture.create_from_image(image))


# Release only cold generated card textures, never placed geometry or data.
static func picture_cache_count()->int:return _cards.size()
static func trim_pictures(keep:int)->void:
	while _card_lru.size()>maxi(0,keep):
		_cards.erase(_card_lru.pop_front())
