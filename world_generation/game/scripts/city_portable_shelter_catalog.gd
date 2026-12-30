extends RefCounted
## Ten genuine authored temporary shelter exterior identities. The archived
## source remains intact; compact proxy is measured, not a climate immunity.
const PATH:="res://game/data/city_portable_shelters.json"
const IDS:=["BLD-001341","BLD-001342","BLD-001343","BLD-001344","BLD-001345","BLD-001346","BLD-001347","BLD-001348","BLD-001349","BLD-001350"]
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
static var _rows:Dictionary={}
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
	if not doc is Dictionary or doc.get("policy")!="originfall.portable_shelters.v1" or doc.get("schema")!=1 or doc.get("source")!="assets/qa/nomadic_seasonal_residences_135_manifest.json" or not _sha(doc.get("source_sha256")) or not doc.get("records") is Array or doc.records.size()!=IDS.size():return false
	for i in IDS.size():
		var r:Variant=doc.records[i]
		if not r is Dictionary or r.get("id")!=IDS[i] or not r.get("name") is String or not r.get("biome") is String or r.name!=r.biome+" Nomadic Seasonal Residence" or not _sha(r.get("source_mesh_sha256")):return false
		for k in ["width_m","depth_m","height_m","site_width_m","site_depth_m"]:
			if not _num(r.get(k),1,30):return false
		for k in ["r0_min_mm","r0_max_mm"]:
			if not r.get(k) is Array or r[k].size()!=3:return false
			for v in r[k]:
				if not _num(v,-30000,30000) or floorf(v)!=v:return false
		var ext:=Vector3((r.r0_max_mm[0]-r.r0_min_mm[0])/1000.0,(r.r0_max_mm[1]-r.r0_min_mm[1])/1000.0,(r.r0_max_mm[2]-r.r0_min_mm[2])/1000.0)
		if r.site_width_m<r.width_m-.002 or r.site_depth_m<r.depth_m-.002 or r.r0_min_mm[1]!=0 or absf(ext.x-r.width_m)>.003 or absf(ext.y-r.height_m)>.003 or absf(ext.z-r.depth_m)>.003:return false
		if absf(r.site_width_m-2.0*maxf(absf(r.r0_min_mm[0]),absf(r.r0_max_mm[0]))/1000)>.003 or absf(r.site_depth_m-2.0*maxf(absf(r.r0_min_mm[2]),absf(r.r0_max_mm[2]))/1000)>.003:return false
		_rows[r.id]=r
	return true
static func has(id:String)->bool:return _load() and _rows.has(id)
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var r:Dictionary=_rows[id]
	var scale:=maxf(.75,float(r.width_m)*float(r.depth_m)/45.0)
	var cap:=clampi(floori(float(r.width_m)*float(r.depth_m)/10.0),3,8)
	return {"id":id,"name":r.name,"era":"Neolithic","role":"shelter","capacity":cap,"width_m":float(r.width_m),"depth_m":float(r.depth_m),"site_width_m":maxf(float(r.width_m),float(r.site_width_m)),"site_depth_m":maxf(float(r.depth_m),float(r.site_depth_m)),"max_slope_deg":8,"site_rule":"drained","wear_per_day":7,"techs":["stone_tools","fiber.weave","fiber.rope"],"stages":[{"name":"Portable frame and stakes","labor_hours":ceili(20*scale),"materials":{"oak_branch":ceili(18*scale),"willow_twig":ceili(4*scale)}},{"name":"Fabric enclosure and ties","labor_hours":ceili(28*scale),"materials":{"linen_cloth":ceili(18*scale),"hemp_rope":ceili(6*scale)}}],"maintenance":{"linen_cloth":ceili(2*scale),"hemp_rope":1},"workstation_tags":[],"notes":"Temporary shelter for %d residents when erected and in adequate condition. Relocation requires willing construction crew, actual packing, local dry-route travel and erection; same paid material identity. Does not move residents or provide climate immunity."%cap,"asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_portable_shelter":true,"has_foundation":false,"source":"assets/qa/nomadic_seasonal_residences_135_manifest.json"}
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
		else:added.append(d)
	if not added.is_empty():
		if not out.has("compatible_prefix_counts"):out.compatible_prefix_counts=[]
		out.compatible_prefix_counts.append(out.records.size());out.records.append_array(added)
	return out
static func profile(id:String)->Dictionary:
	if not has(id):return {}
	var d:=definition(id);var r:Dictionary=_rows[id]
	return {"name":d.name,"category":"Housing","description":"Measured original %.2f × %.2f × %.2f m temporary fabric shelter; Android exterior proxy."%[d.width_m,r.height_m,d.depth_m],"use":d.notes,"find":"Original biome inspiration: %s. Actual terrain, clearance and safety rules apply at both sites."%r.biome,"acquire":"Research portable shelters and textile/rope methods, build with owned cloth, rope and frame stock.","status":"Actual paid shelter with bounded local relocation. No resident relocation or climate-specific buff.","era":d.era,"source":d.source}
static func _tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,col:Color)->void:
	for v in [a,b,c]:st.set_color(col);st.add_vertex(v)
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var r:Dictionary=_rows[id]
	var x:=float(r.width_m)*.5;var z:=float(r.depth_m)*.43;var h:=float(r.height_m)
	var offset:=float(r.r0_max_mm[0]+r.r0_min_mm[0])/2000.0
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors:=[Color("#b79b71"),Color("#9a978c"),Color("#c9c4b6"),Color("#afae94"),Color("#8f9874"),Color("#b49c73"),Color("#a0a17e"),Color("#aaa287"),Color("#aab4aa"),Color("#9b8d77")]
	var cloth:Color=colors[IDS.find(id)];var shadow:=cloth.darkened(.2)
	var apex:=Vector3(offset,h,-z*.18)
	for i in 12:
		var a:=TAU*i/12.0;var b:=TAU*(i+1)/12.0
		var p:=Vector3(offset+cos(a)*x*.82,h*.42,sin(a)*z*.94-z*.15)
		var q:=Vector3(offset+cos(b)*x*.82,h*.42,sin(b)*z*.94-z*.15)
		var p0:=Vector3(p.x,0,p.z);var q0:=Vector3(q.x,0,q.z)
		_tri(st,p0,q0,q,cloth);_tri(st,p0,q,p,cloth);_tri(st,p,q,apex,cloth.lightened(.12))
		# Fabric folds/anchor line triangles remain bounded.
		var anchor:=Vector3(offset+cos(a)*x*.98,0,sin(a)*z*.98)
		_tri(st,p,anchor,anchor+Vector3(.035,0,.035),shadow)
	Geometry._box(st,Vector3(offset-x*.22,0,z*.69),Vector3(offset+x*.22,h*.42,z*1.12),shadow)
	st.generate_normals()
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.96;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;st.set_material(mat)
	var result:=st.commit();_meshes[id]=result;return result
static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _cards.has(id):return _cards[id]
	var color:="#"+str(["b79b71","9a978c","c9c4b6","afae94","8f9874","b49c73","a0a17e","aaa287","aab4aa","9b8d77"][IDS.find(id)])
	var svg:="<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128'><rect width='128' height='128' rx='12' fill='#dedbd0'/><ellipse cx='64' cy='104' rx='49' ry='12' fill='#a6b29a'/><path d='M22 60L64 21L106 60V91L64 106L22 91Z' fill='%s'/><path d='M64 21L64 106 M22 60L64 73L106 60 M24 61L8 99 M103 61L120 99' stroke='#655941' stroke-width='2' fill='none'/><path d='M51 102V78L64 69L77 78V102Z' fill='#665744'/></svg>"%color
	var img:=Image.new()
	if img.load_svg_from_string(svg)!=OK:return null
	var card:=ImageTexture.create_from_image(img);_cards[id]=card;return card
