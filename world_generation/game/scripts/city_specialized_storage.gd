extends RefCounted
## Actual storage variants using verified authored identities and local lot
## ownership. Not an energy grid, preservation system or delivery simulation.
const PATH:="res://game/data/city_specialized_storage.json"
const BASE:="res://game/data/building_definitions.json"
const POLICY:="originfall.specialized_storage.v1"
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const MAX_VARIANTS:=32
const CACHE_LIMIT:=16
static var IDS:Array[String]=[]
static var _data:Dictionary={}
static var _rows:Dictionary={}
static var _defs:Dictionary={}
static var _loaded:=false
static var _meshes:Dictionary={}
static var _mru:Array[String]=[]
static var _cards:Dictionary={}
static var _card_mru:Array[String]=[]
static func _id(v:Variant)->bool:
	return v is String and v.length()==10 and v.begins_with("BLD-") and v.substr(4).is_valid_int() and "BLD-%06d"%int(v.substr(4))==v
static func _numeric(v:Variant,low:float,high:float)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)>=low and float(v)<=high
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
	if not doc is Dictionary or doc.get("schema")!=1 or doc.get("policy")!=POLICY or not doc.get("records") is Array or doc.records.size()>MAX_VARIANTS or not doc.get("audit") is Array or doc.audit.size()>MAX_VARIANTS or not doc.get("source_sha256") is Dictionary or not doc.get("counts") is Dictionary or not base is Dictionary or not base.get("records") is Array:return false
	var templates:Dictionary={}
	for d in base.records:
		if d.get("role")=="storage":templates[d.id]=d
	var defs:Dictionary={};var rows:Dictionary={};var prior:=""
	for r in doc.records:
		if not r is Dictionary or not _id(r.get("id")) or r.id<=prior or templates.has(r.id) or not templates.has(r.get("archetype")) or not r.get("name") is String or r.name.is_empty() or r.name.length()>100 or r.get("style") not in ["wood","crop","mineral","jar"] or r.get("era") not in ["Stone Age","Neolithic","Industrial"] or r.get("site_rule") not in ["drained","forest_edge"] or not r.get("resources") is Array or r.resources.is_empty() or r.resources.size()>64:return false
		if not r.get("source") is String or not r.source.begins_with("assets/qa/") or not _sha(doc.source_sha256.get(r.source)) or not _sha(r.get("source_mesh_sha256")):return false
		var last_resource:=""
		for resource in r.resources:
			if not resource is String or resource.is_empty() or resource<=last_resource or resource.length()>100:return false
			last_resource=resource
		for k in ["width_m","height_m","depth_m","site_width_m","site_depth_m"]:
			if not _numeric(r.get(k),1,100):return false
		if r.site_width_m<r.width_m or r.site_depth_m<r.depth_m:return false
		for key in ["r0_min_mm","r0_max_mm"]:
			if not r.get(key) is Array or r[key].size()!=3:return false
			for v in r[key]:
				if not _numeric(v,-100000,100000) or floorf(float(v))!=float(v):return false
		var ext:=Vector3((r.r0_max_mm[0]-r.r0_min_mm[0])/1000.0,(r.r0_max_mm[1]-r.r0_min_mm[1])/1000.0,(r.r0_max_mm[2]-r.r0_min_mm[2])/1000.0)
		if absf(ext.x-float(r.width_m))>.02 or absf(ext.z-float(r.depth_m))>.02 or absf(ext.y-float(r.height_m))>.02 or absf(float(r.site_width_m)-2.0*maxf(absf(float(r.r0_min_mm[0])),absf(float(r.r0_max_mm[0])))/1000.0)>.03 or absf(float(r.site_depth_m)-2.0*maxf(absf(float(r.r0_min_mm[2])),absf(float(r.r0_max_mm[2])))/1000.0)>.03:return false
		var d:Dictionary=templates[r.archetype].duplicate(true)
		var ratio:=float(r.width_m)*float(r.depth_m)/(float(d.width_m)*float(d.depth_m))
		var scale:=maxf(.35,ratio)
		var cap:=clampi(floori(float(d.capacity)*ratio),25,5000)
		d.id=r.id;d.name=r.name;d.era=r.era;d.site_rule=r.site_rule;d.width_m=float(r.width_m);d.depth_m=float(r.depth_m);d.site_width_m=float(r.site_width_m);d.site_depth_m=float(r.site_depth_m);d.capacity=cap
		for stage in d.stages:
			stage.labor_hours=maxi(1,ceili(float(stage.labor_hours)*scale))
			for res in stage.materials:stage.materials[res]=maxi(1,ceili(float(stage.materials[res])*scale))
		for res in d.maintenance:d.maintenance[res]=maxi(1,ceili(float(d.maintenance[res])*scale))
		d.notes="Store only listed owned stock types (%d-unit site capacity), and retrieve exact reserved lots. No automatic harvesting, preservation, processing, energy production or income."%cap
		d.asset_path="";d.pack_file="";d.mesh_roles={}
		d["state_mesh_proxy"]=true;d["procedural_special_storage"]=true;d["storage_archetype_id"]=r.archetype;d["source"]=r.source
		defs[r.id]=d;rows[r.id]=r.duplicate(true);prior=r.id
	var mapped:=0;var blocked:=0;var seen:Dictionary={}
	for row in doc.audit:
		if not row is Array or row.size()!=3 or not _id(row[0]) or seen.has(row[0]):return false
		seen[row[0]]=true
		if row[1]=="mapped":
			mapped+=1
			if not defs.has(row[0]) or defs[row[0]].storage_archetype_id!=row[2]:return false
		elif row[1]=="blocked":blocked+=1
		else:return false
	if mapped!=defs.size() or int(doc.counts.get("mapped",-1))!=mapped or int(doc.counts.get("blocked",-1))!=blocked or int(doc.counts.get("audited",-1))!=doc.audit.size():return false
	_defs=defs;_rows=rows;_data=doc;IDS.assign(defs.keys());return true

static func _static_init()->void:_load()
static func has(id:String)->bool:return _load() and _defs.has(id)
static func is_storage(id:String)->bool:return has(id)
static func definition(id:String)->Dictionary:return _defs.get(id,{}).duplicate(true) if has(id) else {}
static func capacity(id:String)->int:return int(_defs[id].capacity) if has(id) else 0
static func lot_limit(id:String)->int:return clampi(ceili(capacity(id)/5.0),1,500) if has(id) else 0
static func storage_label(id:String)->String:return str(_defs[id].name) if has(id) else ""
static func storage_resources(id:String)->Array:return _rows[id].resources.duplicate() if has(id) else []
static func storage_allows(id:String,resource:String)->bool:return has(id) and resource in _rows[id].resources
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
		if known.has(id):
			if known[id]!=_defs[id]:return {}
			continue
		if not known.has(_defs[id].storage_archetype_id) or known[_defs[id].storage_archetype_id].role!="storage":return {}
		new_rows.append(_defs[id].duplicate(true))
	if not new_rows.is_empty():out.compatible_prefix_counts.append(out.records.size());out.records.append_array(new_rows)
	return out
static func profile(id:String)->Dictionary:
	if not has(id):return {}
	var d:Dictionary=_defs[id];var row:Dictionary=_rows[id]
	return {"name":d.name,"category":"Building exterior","description":"Verified existing %s exterior, %.2f × %.2f m; %.2f × %.2f m clearance. Capacity %d abstract stock units."%[d.name,d.width_m,d.depth_m,d.site_width_m,d.site_depth_m,d.capacity],"use":d.notes,"find":"Complete on suitable drained terrain." if d.site_rule=="drained" else "Complete on suitable drained ground near a forest margin.","acquire":"Unlock prerequisite research, build with finite construction stages, then store owned "+str(row.resources.size())+" approved resource types.","status":"Working specialized finite storage; compact Android exterior uses measured envelope. Original archived art remains unchanged.","era":d.era,"source":row.source}
static func _color(id:String)->Array[Color]:
	var r:Dictionary=_rows[id];var style:String=r.style;var wall:=Color("#94775b");var roof:=Color("#77754b");var accent:=Color("#a99268")
	match style:
		"mineral":wall=Color("#928f84");roof=Color("#54575b");accent=Color("#665f58")
		"wood":wall=Color("#836144");roof=Color("#5c6649");accent=Color("#b38553")
		"jar":wall=Color("#b79b78");roof=Color("#89604b");accent=Color("#a56b4d")
		"crop":wall=Color("#b5a583");roof=Color("#677b56");accent=Color("#9b834e")
	var shift:=float(abs(int(id.hash())%9))*.015
	return [wall.lightened(shift),roof.darkened(shift*.5),accent]
static func _store(cache:Dictionary,lru:Array[String],id:String,value:Variant)->Variant:
	lru.erase(id);lru.append(id);cache[id]=value
	if lru.size()>CACHE_LIMIT:cache.erase(lru.pop_front())
	return value
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _store(_meshes,_mru,id,_meshes[id])
	var r:Dictionary=_rows[id];var p:=_color(id);var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x:=float(r.width_m)*.5;var z:=float(r.depth_m)*.5;var h:=float(r.height_m);var e:=h*.75
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,h*.035,z),p[2])
	Geometry._box(st,Vector3(-x*.85,h*.035,-z*.85),Vector3(x*.85,e,z*.65),p[0])
	Geometry._box(st,Vector3(-x*.94,e,-z*.94),Vector3(x*.94,h*.87,z*.82),p[1])
	Geometry._box(st,Vector3(-x*.72,h*.87,-z*.72),Vector3(x*.72,h,z*.63),p[1].lightened(.09))
	for i in [-1,0,1]:
		var at:=x*.45*float(i);var door:=minf(.55,x*.18)
		Geometry._box(st,Vector3(at-door,h*.035,z*.65),Vector3(at+door,e*.77,z*.72),p[2].darkened(.28))
		if i!=0:Geometry._box(st,Vector3(at-door*.65,h*.035,z*.78),Vector3(at+door*.65,h*.22,z*.94),p[2])
	st.generate_normals();var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.92;st.set_material(mat)
	return _store(_meshes,_mru,id,st.commit())
static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _cards.has(id):return _store(_cards,_card_mru,id,_cards[id])
	var p:=_color(id);var row:Dictionary=_rows[id]
	var wall:="#"+p[0].to_html(false);var roof:="#"+p[1].to_html(false);var crates:="#"+p[2].to_html(false)
	var width:=clampf(53+8.0*float(row.width_m)/float(row.depth_m),53,83);var l:=64-width/2
	var svg:="<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128' viewBox='0 0 128 128'><rect width='128' height='128' rx='12' fill='#dbe0d4'/><ellipse cx='64' cy='105' rx='49' ry='12' fill='#a3b29d'/><rect x='%.1f' y='54' width='%.1f' height='45' fill='%s'/><path d='M %.1f 54 L %.1f 33 L %.1f 33 L %.1f 54 Z' fill='%s'/><rect x='57' y='65' width='14' height='34' fill='#5e5342'/><rect x='%.1f' y='87' width='17' height='15' fill='%s'/><rect x='%.1f' y='87' width='17' height='15' fill='%s'/></svg>"%[l,width,wall,l-4,l+8,l+width-8,l+width+4,roof,l+3,crates,l+width-20,crates]
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	return _store(_cards,_card_mru,id,ImageTexture.create_from_image(image))
