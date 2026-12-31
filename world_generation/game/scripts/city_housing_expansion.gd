extends RefCounted
## Data-driven grounded housing variants on one authoritative housing system.
## The original archived GLB is not loaded here; this Android-safe material/
## geometry proxy derives its measured envelope from the verified R0 manifest.
const PATH:="res://game/data/city_housing_expansion.json"
const BASE_PATH:="res://game/data/building_definitions.json"
const POLICY:="originfall.city_housing_expansion.v1"
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
# The historical compact farmhouse is already a paid exterior. Its original
# authored R0 bound (7.036 × 6.440 m centered) fits the 10×8 reserved plot.
# Keep the historical definition/fingerprint and grant only real V2 beds.
const AUX_HOUSE:="BLD-000046"
const AUX_HOUSE_BEDS:=5
static func aux_matches(d:Dictionary)->bool:
	return d.get("id")==AUX_HOUSE and d.get("name")=="Small Farmhouse" and d.get("era")=="Neolithic" and d.get("role")=="exterior" and int(d.get("capacity",-1))==0 and d.get("gallery_group")=="Food" and d.get("exterior_style")=="hall" and d.get("site_rule")=="drained" and float(d.get("site_width_m",0))==10.0 and float(d.get("site_depth_m",0))==8.0 and Exteriors.matches(d)
static func capacity_for(d:Dictionary,city_v2:bool)->int:
	if d.get("role")=="shelter":return maxi(0,int(d.get("capacity",0)))
	return AUX_HOUSE_BEDS if city_v2 and aux_matches(d) else 0

const CACHE_LIMIT:=32
const MAX_RECORDS:=600
const STYLES:=["stilt","hipped","gable","courtyard","flat","round"]

static var IDS:Array[String]=[]
static var _data:Dictionary={}
static var _definitions:Dictionary={}
static var _rows:Dictionary={}
static var _loaded:=false
static var _meshes:Dictionary={}
static var _mesh_lru:Array[String]=[]
static var _pictures:Dictionary={}
static var _picture_lru:Array[String]=[]

static func _valid_id(raw:Variant)->bool:
	return raw is String and raw.length()==10 and (raw.begins_with("BLD-") or raw.begins_with("PBL-")) and raw.substr(4).is_valid_int() and raw.left(4)+"%06d"%int(raw.substr(4))==raw

static func _number(raw:Variant,lo:float,hi:float)->bool:
	return typeof(raw) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(raw)) and float(raw)>=lo and float(raw)<=hi

static func _digest(raw:Variant)->bool:
	if not raw is String or raw.length()!=64:return false
	for c in raw:
		if c not in "0123456789abcdef":return false
	return true

static func _load()->bool:
	if _loaded:return not _definitions.is_empty()
	_loaded=true
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var bases:Variant=JSON.parse_string(FileAccess.get_file_as_string(BASE_PATH))
	if not doc is Dictionary or doc.get("schema")!=1 or doc.get("policy")!=POLICY or not doc.get("records") is Array or doc.records.is_empty() or doc.records.size()>MAX_RECORDS or not bases is Dictionary or not bases.get("records") is Array:return false
	if not doc.get("source_sha256") is Dictionary or not doc.get("audit") is Array or doc.audit.size()>MAX_RECORDS or not doc.get("counts") is Dictionary:return false
	var base:Dictionary={}
	for r in bases.records:
		if r.get("role")=="shelter":base[r.id]=r
	var candidate:Dictionary={};var rows:Dictionary={};var previous:=""
	for r in doc.records:
		if not r is Dictionary or not _valid_id(r.get("id")) or r.id<=previous or base.has(r.id) or not base.has(r.get("archetype")) or r.get("style") not in STYLES:return false
		if not r.get("name") is String or r.name.is_empty() or r.name.length()>95 or not r.get("biome") is String or r.biome.is_empty() or r.biome.length()>80 or not r.get("source") is String or not r.source.begins_with("assets/qa/") or not r.source.ends_with("_manifest.json") or not _digest(doc.source_sha256.get(r.source)) or not _digest(r.get("source_mesh_sha256")):return false
		for key in ["width_m","depth_m","site_width_m","site_depth_m","height_m"]:
			if not _number(r.get(key),1,70):return false
		if r.site_width_m<r.width_m or r.site_depth_m<r.depth_m or r.height_m>35 or not _number(r.get("capacity_limit"),1,15) or float(r.capacity_limit)!=floorf(float(r.capacity_limit)):return false
		for key in ["r0_min_mm","r0_max_mm"]:
			if not r.get(key) is Array or r[key].size()!=3:return false
			for value in r[key]:
				if not _number(value,-70000,70000) or floorf(float(value))!=float(value):return false
		# Check compact rounded measurement records against envelope; allow 2cm
		# rounding difference from original float QA measurements.
		var ext:=Vector3((r.r0_max_mm[0]-r.r0_min_mm[0])/1000.0,(r.r0_max_mm[1]-r.r0_min_mm[1])/1000.0,(r.r0_max_mm[2]-r.r0_min_mm[2])/1000.0)
		if absf(ext.x-float(r.width_m))>.02 or absf(ext.z-float(r.depth_m))>.02 or absf(ext.y-float(r.height_m))>.02 or absf(float(r.site_width_m)-2.0*maxf(absf(float(r.r0_min_mm[0])),absf(float(r.r0_max_mm[0])))/1000.0)>.03 or absf(float(r.site_depth_m)-2.0*maxf(absf(float(r.r0_min_mm[2])),absf(float(r.r0_max_mm[2])))/1000.0)>.03:return false
		var d:Dictionary=base[r.archetype].duplicate(true)
		# Existing archetype owns placement, era, material types, maintenance
		# and survival meaning. Size-dependent work/cost/occupancy is explicit:
		# ratio of measured floor envelopes; conservative finite capacity cap.
		var ratio:=float(r.width_m)*float(r.depth_m)/(float(d.width_m)*float(d.depth_m))
		var work_scale:=maxf(.35,ratio)
		var capacity:=clampi(floori(float(d.capacity)*minf(3.0,ratio)),1,int(r.capacity_limit))
		d.id=r.id;d.name=r.name
		d.width_m=float(r.width_m);d.depth_m=float(r.depth_m);d.site_width_m=float(r.site_width_m);d.site_depth_m=float(r.site_depth_m)
		d.capacity=capacity
		for stage in d.stages:
			stage.labor_hours=maxi(1,ceili(float(stage.labor_hours)*work_scale))
			for res in stage.materials:stage.materials[res]=maxi(1,ceili(float(stage.materials[res])*work_scale))
		for res in d.maintenance:d.maintenance[res]=maxi(1,ceili(float(d.maintenance[res])*work_scale))
		d.notes="Grounded shelter for up to %d residents. Shared %s construction and upkeep, sized to measured exterior. No automatic biome immunity, trading, heating, relocation or other services."%[capacity,str(base[r.archetype].name)]
		d.asset_path="";d.pack_file="";d.mesh_roles={};d.state_mesh_proxy=true
		d["procedural_housing"]=true;d["housing_archetype_id"]=r.archetype;d["housing_biome"]=r.biome;d["source"]=r.source
		candidate[r.id]=d;rows[r.id]=r.duplicate(true);previous=r.id
	var mapped:=0;var existing:=0;var blocked:=0;var seen:Dictionary={}
	for row in doc.audit:
		if not row is Array or row.size()!=3 or not _valid_id(row[0]) or seen.has(row[0]) or row[1] not in ["mapped","existing","blocked"]:return false
		seen[row[0]]=true
		if row[1]=="mapped":
			mapped+=1
			if not candidate.has(row[0]) or candidate[row[0]].housing_archetype_id!=row[2]:return false
		elif row[1]=="existing":existing+=1
		else:blocked+=1
	if mapped!=candidate.size() or int(doc.counts.get("mapped",-1))!=mapped or int(doc.counts.get("audited",-1))!=doc.audit.size() or int(doc.counts.get("existing",-1))!=existing or int(doc.counts.get("blocked",-1))!=blocked:return false
	_rows=rows;_definitions=candidate;_data=doc;IDS.assign(candidate.keys());return true

static func _static_init()->void:
	_load()

static func has(id:String)->bool:return _load() and _definitions.has(id)
static func definition(id:String)->Dictionary:return _definitions.get(id,{}).duplicate(true) if has(id) else {}
static func audit_summary()->Dictionary:return _data.get("counts",{}).duplicate(true) if _load() else {}

static func expand(base:Dictionary)->Dictionary:
	if not _load() or not base.get("records") is Array:return {}
	var known:Dictionary={}
	for r in base.records:
		if not r is Dictionary or known.has(r.get("id")):return {}
		known[r.id]=r
	var out:=base.duplicate(true)
	if not out.has("compatible_prefix_counts"):out["compatible_prefix_counts"]=[]
	var new_rows:Array=[]
	for id in IDS:
		var def:Dictionary=_definitions[id]
		if known.has(id):
			if known[id]!=def:return {}
			continue
		if not known.has(def.housing_archetype_id) or known[def.housing_archetype_id].role!="shelter":return {}
		new_rows.append(def.duplicate(true))
	if not new_rows.is_empty():
		out.compatible_prefix_counts.append(out.records.size())
		out.records.append_array(new_rows)
	return out

static func profile(id:String)->Dictionary:
	if not has(id):return {}
	var row:Dictionary=_rows[id];var d:Dictionary=_definitions[id]
	return {"name":d.name,"category":"Building exterior","description":"%s. Authored R0 envelope %.2f × %.2f × %.2f m; reserved %.2f × %.2f m. Android exterior proxy."%[d.name,row.width_m,row.depth_m,row.height_m,d.site_width_m,d.site_depth_m],"use":d.notes,"find":"Original biome context: %s. Placement still obeys the actual archetype terrain and clearance rules."%row.biome,"acquire":"Unlock the applicable %s technology, then pay construction stages and provide crew."%d.era,"status":"Existing archived art identity and verified measurements; functional ground-based housing; compact runtime proxy.","era":d.era,"source":row.source}

static func _colors(row:Dictionary)->Array[Color]:
	var biome:=str(row.biome).to_lower()
	var material:=Color("#947451");var roof:=Color("#736049")
	if "desert" in biome or "oasis" in biome:material=Color("#b28b62");roof=Color("#9a754f")
	elif "mountain" in biome or "highland" in biome or "granite" in biome:material=Color("#9e9b90");roof=Color("#5d655f")
	elif "volcan" in biome or "basalt" in biome:material=Color("#77726b");roof=Color("#494540")
	elif "tundra" in biome or "polar" in biome or "arctic" in biome:material=Color("#b8b4a3");roof=Color("#75858a")
	elif "wetland" in biome or "lake" in biome or "river" in biome:material=Color("#8d8960");roof=Color("#646c47")
	elif "prairie" in biome or "plains" in biome or "steppe" in biome:material=Color("#ac8859");roof=Color("#8b7751")
	elif "coast" in biome or "palm" in biome or "island" in biome:material=Color("#b49b73");roof=Color("#85816a")
	var shade:=float(abs(int(str(row.id).hash())%7))*.015
	return [material.lightened(shade),roof.darkened(shade*.6),Color("#544230"),Color("#53666b")]

static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
	for v in [a,b,c]:st.set_color(col);st.add_vertex(v)
static func _gable(st:SurfaceTool,x:float,z:float,y:float,h:float,col:Color,wall:Color)->void:
	var fl:=Vector3(-x,y,z);var fr:=Vector3(x,y,z);var bl:=Vector3(-x,y,-z);var br:=Vector3(x,y,-z)
	var ridge_f:=Vector3(0,y+h,z);var ridge_b:=Vector3(0,y+h,-z)
	_tri(st,fl,ridge_f,ridge_b,col);_tri(st,fl,ridge_b,bl,col)
	_tri(st,fr,br,ridge_b,col);_tri(st,fr,ridge_b,ridge_f,col)
	_tri(st,fl,fr,ridge_f,wall);_tri(st,br,bl,ridge_b,wall)
static func _hipped(st:SurfaceTool,x:float,z:float,y:float,h:float,col:Color)->void:
	var fl:=Vector3(-x,y,z);var fr:=Vector3(x,y,z);var bl:=Vector3(-x,y,-z);var br:=Vector3(x,y,-z)
	var f:=Vector3(0,y+h,z*.40);var b:=Vector3(0,y+h,-z*.40)
	_tri(st,fl,f,b,col);_tri(st,fl,b,bl,col);_tri(st,fr,br,b,col);_tri(st,fr,b,f,col);_tri(st,fl,fr,f,col);_tri(st,br,bl,b,col)
static func _round(st:SurfaceTool,x:float,z:float,y:float,h:float,base:float,col:Color,wall:Color)->void:
	var top:=Vector3(0,y+h,0)
	for i in 12:
		var a:=TAU*i/12.0;var b:=TAU*(i+1)/12.0
		var p:=Vector3(cos(a)*x,y,sin(a)*z);var q:=Vector3(cos(b)*x,y,sin(b)*z)
		var p0:=Vector3(p.x,base,p.z);var q0:=Vector3(q.x,base,q.z)
		_tri(st,p0,q0,q,wall);_tri(st,p0,q,p,wall);_tri(st,p,q,top,col)

static func _cache_touch(cache:Dictionary,lru:Array[String],id:String,value:Variant)->Variant:
	lru.erase(id);lru.append(id);cache[id]=value
	if lru.size()>CACHE_LIMIT:cache.erase(lru.pop_front())
	return value

static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _cache_touch(_meshes,_mesh_lru,id,_meshes[id])
	var r:Dictionary=_rows[id];var palette:=_colors(r);var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x:=float(r.width_m)*.5;var z:=float(r.depth_m)*.5;var h:=float(r.height_m)
	var base:=0.0;var eaves:=h*.69
	var style:String=r.style
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,h*.035,z),palette[2])
	base=h*.035
	if style=="stilt":
		base=h*.22
		for px in [-.72,.72]:
			for pz in [-.68,.68]:
				var xx:=x*float(px);var zz:=z*float(pz)
				Geometry._box(st,Vector3(xx-.08,0,zz-.08),Vector3(xx+.08,base,zz+.08),palette[2])
		Geometry._box(st,Vector3(-x,base,-z),Vector3(x,base+h*.035,z),palette[2])
		base+=h*.035
	var wx:=x*.83;var wz:=z*.82
	if style=="round":
		_round(st,wx,wz,eaves,h-eaves,base,palette[1],palette[0])
	else:
		Geometry._box(st,Vector3(-wx,base,-wz),Vector3(wx,eaves,wz),palette[0])
		if style=="flat" or style=="courtyard":
			Geometry._box(st,Vector3(-wx*1.07,eaves,-wz*1.07),Vector3(wx*1.07,h,wz*1.07),palette[1])
		elif style=="hipped":_hipped(st,x*.93,z*.94,eaves,h-eaves,palette[1])
		else:_gable(st,x*.93,z*.94,eaves,h-eaves,palette[1],palette[0])
		var door:=minf(wx*.24,.65);var door_top:=base+(eaves-base)*.78
		Geometry._box(st,Vector3(-door,base,wz),Vector3(door,door_top,wz+minf(z*.10,.05)),palette[2])
		for side in [-1,1]:
			var ux:=wx*.56*float(side);var window:=minf(wx*.16,.4);var low:=base+(eaves-base)*.40
			Geometry._box(st,Vector3(ux-window,low,wz),Vector3(ux+window,low+(eaves-base)*.19,wz+minf(z*.11,.055)),palette[3])
	st.generate_normals();var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.94;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return _cache_touch(_meshes,_mesh_lru,id,st.commit())

static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _pictures.has(id):return _cache_touch(_pictures,_picture_lru,id,_pictures[id])
	var row:Dictionary=_rows[id];var p:=_colors(row)
	var wall:="#"+p[0].to_html(false);var roof:="#"+p[1].to_html(false);var shadow:="#"+p[2].to_html(false)
	var w:=clampf(48.0+8.0*float(row.width_m)/float(row.depth_m),48.0,80.0)
	var y:=clampf(72.0-8.0*float(row.height_m)/float(row.depth_m),47.0,72.0)
	var left:=64.0-w/2;var right:=64.0+w/2
	var path:="M %.2f %.2f L 64 25 L %.2f %.2f Z"%[left-5,y,right+5,y]
	if row.style in ["flat","courtyard"]:path="M %.2f 35 L %.2f 35 L %.2f %.2f L %.2f %.2f Z"%[left-4,right+4,right+4,y,left-4,y]
	elif row.style=="round":path="M %.2f %.2f Q 64 8 %.2f %.2f Z"%[left-5,y,right+5,y]
	var body:="<rect x='%.2f' y='%.2f' width='%.2f' height='%.2f' fill='%s'/><path d='%s' fill='%s'/><rect x='58' y='77' width='12' height='22' rx='1' fill='%s'/><rect x='%.2f' y='75' width='9' height='10' fill='#566d70'/><rect x='%.2f' y='75' width='9' height='10' fill='#566d70'/>"%[left,y,w,99-y,wall,path,roof,shadow,left+9,right-18]
	if row.style=="stilt":body+="<path d='M 39 99 V 111 M 89 99 V 111' stroke='%s' stroke-width='4'/>"%shadow
	var svg:="<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128' viewBox='0 0 128 128'><rect width='128' height='128' rx='12' fill='#d6dfcd'/><ellipse cx='64' cy='108' rx='46' ry='9' fill='#a2b59b'/>"+body+"</svg>"
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	return _cache_touch(_pictures,_picture_lru,id,ImageTexture.create_from_image(image))

static func cache_stats()->Dictionary:return {"meshes":_meshes.size(),"pictures":_pictures.size(),"limit":CACHE_LIMIT}


# Release only cold preview images; authoritative rows and 3D meshes stay.
static func picture_cache_count()->int:return _pictures.size()
static func trim_pictures(keep:int)->void:
	while _picture_lru.size()>maxi(0,keep):
		_pictures.erase(_picture_lru.pop_front())
