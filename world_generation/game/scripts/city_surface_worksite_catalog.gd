extends RefCounted
## Exact existing exterior identities with finite source collection only.
const PATH:="res://game/data/city_surface_worksites.json"
const Geometry=preload("res://game/scripts/city_safety_buildings.gd")
const IDS:=["BLD-000161","BLD-000164","BLD-000169","BLD-001703","BLD-001704","BLD-001706","BLD-001708"]
static var _rows:Dictionary={}
static var _loaded:=false
static var _data:Dictionary={}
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
	if not doc is Dictionary or doc.get("schema")!=1 or doc.get("policy")!="originfall.surface_worksites.v1" or not doc.get("records") is Array or doc.records.size()!=IDS.size() or not doc.get("audit") is Array or doc.audit.size()!=30 or not doc.get("source_sha256") is Dictionary:return false
	var rows:Dictionary={}
	for i in IDS.size():
		var r:Variant=doc.records[i]
		if not r is Dictionary or r.get("id")!=IDS[i] or not r.get("name") is String or r.get("era") not in ["Stone Age","Neolithic"] or r.get("style") not in ["shade","yard","canvas"] or not r.get("resources") is Array or r.resources.is_empty() or r.resources.size()>3 or not r.get("source") is String or not _sha(doc.source_sha256.get(r.source)) or not _sha(r.get("source_mesh_sha256")):return false
		var prior:=""
		for res in r.resources:
			if not res is String or res<=prior or res not in ["cobble","basalt","obsidian","river_sand","river_gravel","alluvial_clay","limestone"]:return false
			# Only the original generic exposed surface-stone camp has this
			# exact authored capability. Do not admit an unrelated site.
			if res=="limestone" and r.id!="BLD-000161":return false
			prior=res
		for k in ["width_m","height_m","depth_m","site_width_m","site_depth_m"]:
			if not _num(r.get(k),1,30):return false
		for key in ["r0_min_mm","r0_max_mm"]:
			if not r.get(key) is Array or r[key].size()!=3:return false
			for v in r[key]:
				if not _num(v,-30000,30000) or floorf(float(v))!=float(v):return false
		var ext:=Vector3((r.r0_max_mm[0]-r.r0_min_mm[0])/1000.0,(r.r0_max_mm[1]-r.r0_min_mm[1])/1000.0,(r.r0_max_mm[2]-r.r0_min_mm[2])/1000.0)
		if r.site_width_m<r.width_m or r.site_depth_m<r.depth_m or absf(ext.x-float(r.width_m))>.02 or absf(ext.y-float(r.height_m))>.02 or absf(ext.z-float(r.depth_m))>.02:return false
		if absf(float(r.site_width_m)-2.0*maxf(absf(float(r.r0_min_mm[0])),absf(float(r.r0_max_mm[0])))/1000.0)>.03 or absf(float(r.site_depth_m)-2.0*maxf(absf(float(r.r0_min_mm[2])),absf(float(r.r0_max_mm[2])))/1000.0)>.03:return false
		rows[r.id]=r
	var seen:Dictionary={};var mapped:=0;var existing:=0
	for r in doc.audit:
		if not r is Array or r.size()!=3 or not r[0] is String or seen.has(r[0]) or not r[2] is String or r[2].is_empty():return false
		seen[r[0]]=true
		if r[1]=="mapped":
			if not rows.has(r[0]):return false
			mapped+=1
		elif r[1]=="existing":existing+=1
		elif r[1]!="blocked":return false
	if mapped!=IDS.size() or existing!=1:return false
	_data=doc;_rows=rows;return true
static func has(id:String)->bool:return _load() and _rows.has(id)
static func resources(id:String)->Array:return _rows[id].resources.duplicate() if has(id) else []
static func supports(id:String,resource:String)->bool:return has(id) and resource in _rows[id].resources
static func summary()->Dictionary:return _data.get("counts",{}).duplicate(true) if _load() else {}
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var r:Dictionary=_rows[id];var advanced:bool=r.era=="Neolithic"
	var materials:Dictionary={"oak_branch":8,"river_pebble":4,"willow_twig":4}
	if advanced:materials={"oak_log":8,"common_reed_thatch":8,"river_pebble":6}
	return {"id":id,"name":r.name,"era":r.era,"role":"surface_collection","capacity":0,"width_m":float(r.width_m),"depth_m":float(r.depth_m),"site_width_m":float(r.site_width_m),"site_depth_m":float(r.site_depth_m),"max_slope_deg":10,"site_rule":"drained","wear_per_day":2,"techs":["stone_tools","research.surface_collection"] if advanced else ["stone_tools"],"stages":[{"name":"Prepare stable staging ground","labor_hours":12 if advanced else 6,"materials":materials},{"name":"Complete shade and empty collection trays","labor_hours":12 if advanced else 6,"materials":{"oak_branch":4,"willow_twig":4}}],"maintenance":{"oak_branch":2},"workstation_tags":[],"notes":"Collect only actual nearby finite loose surface stock, at most two voluntary workers per day. No bedrock excavation, ore reserves, deep mining, deposit creation or new production recipes.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_surface_worksite":true,"source":r.source,"has_foundation":false}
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
	var d:=definition(id)
	return {"name":d.name,"category":"Materials","description":"Measured original %.2f × %.2f m exterior. Compact Android shade/tray proxy; original source retained."%[d.width_m,d.depth_m],"use":d.notes,"find":"Operational local site, dry terrain route from camp and to a selected uncovered finite resource source within 96m each. Actual permitted stocks: "+", ".join(resources(id))+".","acquire":"Meet listed construction/research requirements. Select a visible verified source; only willing available named adults can spend a shift collecting it.","status":"Working finite surface collection only. No quarry or deep ore operation.","era":d.era,"source":d.source}
static func mesh(id:String)->ArrayMesh:
	if not has(id):return null
	if _meshes.has(id):return _meshes[id]
	var r:Dictionary=_rows[id];var x:=float(r.width_m)*.5;var z:=float(r.depth_m)*.5;var h:=float(r.height_m)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var beam:=Color("#9a7951");var roof:=Color("#9da47a");var ground:=Color("#8c8470")
	if r.resources[0]=="obsidian":ground=Color("#6c6967")
	Geometry._box(st,Vector3(-x,0,-z),Vector3(x,h*.04,z),ground)
	# The work area is physically empty, not an apparent stock grant.
	for xx in [-.85,.85]:
		Geometry._box(st,Vector3(x*xx-x*.025,h*.04,-z*.8),Vector3(x*xx+x*.025,h*.19,z*.4),beam)
	Geometry._box(st,Vector3(-x*.85,h*.04,-z*.82),Vector3(x*.85,h*.19,-z*.72),beam)
	if r.style!="yard":
		for xx in [-.84,.05]:
			for zz in [-.76,.76]:
				Geometry._box(st,Vector3(x*xx-x*.035,h*.04,z*zz-z*.06),Vector3(x*xx+x*.035,h*.86,z*zz+z*.06),beam)
		Geometry._box(st,Vector3(-x*.95,h*.84,-z*.85),Vector3(x*.15,h*.91,z*.85),roof)
		Geometry._box(st,Vector3(-x*.8,h*.91,-z*.55),Vector3(x*.07,h,z*.55),roof.lightened(.12))
	else:
		Geometry._box(st,Vector3(-x*.4,h*.04,z*.35),Vector3(x*.45,h*.25,z*.8),beam)
		Geometry._box(st,Vector3(-x*.16,h*.25,z*.47),Vector3(x*.2,h,z*.66),beam)
	st.generate_normals();var m:=StandardMaterial3D.new();m.vertex_color_use_as_albedo=true;m.roughness=.93;st.set_material(m)
	var result:=st.commit();_meshes[id]=result;return result
static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _cards.has(id):return _cards[id]
	var row:Dictionary=_rows[id]
	# The two starter shade camps share an empty-yard form. The actual
	# Obsidian mesh has darker ground; use the same palette and an exact
	# existing source-purpose caption, never a visible stock promise.
	var ground:String="#9a907f"
	var label:=""
	if id=="BLD-000161":ground="#8c8470";label="Stone camp"
	elif id=="BLD-000164":ground="#6c6967";label="Obsidian"
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><rect width="128" height="128" rx="12" fill="#dbe0d4"/><path d="M12 83L62 61L116 83L64 112Z" fill="'+ground+'"/><path d="M24 77L71 98L102 84M25 71V89M72 93V104M102 77V94" stroke="#9b784f" stroke-width="5" fill="none"/>'
	# A small UI-only marker identifies source type; it does not depict
	# stocked materials on the empty worksite itself.
	if not label.is_empty():
		svg+='<circle cx="15" cy="15" r="11" fill="#374d43"/>'
		if id=="BLD-000161":svg+='<path d="M7 17L9 12L14 10L18 14L17 20L10 22Z M17 17L21 13L24 19L22 23L17 23Z" fill="#c6c2ad" stroke="#fff7de" stroke-width="1"/>'
		else:svg+='<path d="M7 19L14 7L22 11L24 19L15 24Z M14 7L16 17L24 19M7 19L16 17L15 24" fill="#6c6967" stroke="#fff7de" stroke-width="1.2" stroke-linejoin="round"/>'
	if row.style!="yard":svg+='<path stroke="#9a7951" stroke-width="5" d="M20 42V84 M72 45V90 M42 29V71"/><path d="M10 43L39 20L83 42L64 53Z" fill="#9da47a"/>'
	else:svg+='<path d="M44 47L76 61L76 86L44 72Z" fill="#9a7951"/><path d="M78 58L109 72L99 79L68 65Z" fill="#726b59"/>'
	svg+='</svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var result:=ImageTexture.create_from_image(image);_cards[id]=result;return result
