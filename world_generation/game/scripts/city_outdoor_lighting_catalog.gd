extends RefCounted
## Seven exact archived outdoor fuel light fixtures. Original mesh positions,
## normals/UVs and indices are preserved; atlas colors sampled at vertices to
## avoid a separate mobile texture working set. No electricity or service claim.
const PATH:="res://game/data/city_outdoor_lighting.json"
const IDS:=["LGT-000006","LGT-000011","LGT-000012","LGT-000016","LGT-000019","LGT-000022","LGT-000035"]
const ERAS:=["Stone Age","Neolithic","Bronze Age","Classical","Medieval"]
static var _rows:Dictionary={}
static var _data:Dictionary={}
static var _loaded:=false
static var _meshes:Dictionary={}
static var _cards:Dictionary={}
static var _surface_mats:Dictionary={}
static func _load()->bool:
	if _loaded:return _rows.size()==IDS.size()
	_loaded=true
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not doc is Dictionary or not doc.get("audit") is Array or doc.audit.size()!=62 or doc.get("schema")!=1 or doc.get("policy")!="originfall.outdoor_lighting.v1" or not doc.get("records") is Array or doc.records.size()!=IDS.size() or not doc.get("source_sha256") is Dictionary:return false
	var rows:Dictionary={}
	for i in IDS.size():
		var r:Variant=doc.records[i]
		if not r is Dictionary or r.get("id")!=IDS[i] or r.get("era") not in ERAS or not r.get("name") is String or not r.get("materials") is Dictionary or r.materials.is_empty() or r.get("fuel") not in ["dry_firewood","sesame_oil"] or not r.get("techs") is Array or not r.get("source") is String or not doc.source_sha256.has(r.source):return false
		for key in ["min_mm","max_mm"]:
			if not r.get(key) is Array or r[key].size()!=3:return false
			for v in r[key]:
				if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(v)) or absf(float(v))>10000 or float(v)!=floorf(float(v)):return false
		for j in 3:
			if r.max_mm[j]<=r.min_mm[j]:return false
		if not r.get("meshes") is Dictionary or r.meshes.size()!=4:return false
		for k in ["R0_off","R0_lit","R1_off","R1_lit"]:
			if not r.meshes.get(k) is Dictionary:return false
			var m:Dictionary=r.meshes[k]
			if not m.get("surfaces") is Array or m.surfaces.is_empty() or m.surfaces.size()>2 or int(m.get("triangles",0))<=0 or int(m.triangles)>800:return false
			for s in m.surfaces:
				if not s is Dictionary or not s.get("emissive") is bool or (s.emissive and k.ends_with("_off")):return false
				for field in ["positions","normals","uv","indices","colors"]:
					if not s.get(field) is String or s[field].is_empty() or s[field].length()>50000:return false
		rows[r.id]=r
	var seen:Dictionary={};var mapped:=0
	for a in doc.audit:
		if not a is Dictionary or not a.get("id") is String or seen.has(a.id) or not str(a.id).begins_with("LGT-") or not a.get("reason") is String or a.reason.is_empty():return false
		if a.get("status")=="mapped":
			if not rows.has(a.id):return false
			mapped+=1
		elif a.get("status")!="blocked" or rows.has(a.id):return false
		seen[a.id]=true
	if mapped!=IDS.size():return false
	_rows=rows;_data=doc;return true
static func has(id:String)->bool:return _load() and _rows.has(id)
static func fuel(id:String)->String:return str(_rows[id].fuel) if has(id) else ""
static func audit()->Array:return _data.get("audit",[]).duplicate(true) if _load() else []
static func source_summary()->Dictionary:return _data.get("source_sha256",{}).duplicate(true) if _load() else {}
static func definition(id:String)->Dictionary:
	if not has(id):return {}
	var r:Dictionary=_rows[id]
	var w:=maxf(1.0,(float(r.max_mm[0])-float(r.min_mm[0]))/1000.0)
	var d:=maxf(1.0,(float(r.max_mm[2])-float(r.min_mm[2]))/1000.0)
	var sw:=maxf(w,2.0*maxf(absf(float(r.max_mm[0])),absf(float(r.min_mm[0])))/1000.0)
	var sd:=maxf(d,2.0*maxf(absf(float(r.max_mm[2])),absf(float(r.min_mm[2])))/1000.0)
	return {"id":id,"name":r.name,"era":r.era,"role":"lighting","capacity":0,"width_m":w,"depth_m":d,"site_width_m":sw,"site_depth_m":sd,"max_slope_deg":12,"site_rule":"drained","wear_per_day":1,"techs":r.techs.duplicate(),"stages":[{"name":"Prepare and install outdoor fixture","labor_hours":8,"materials":r.materials.duplicate(true)}],"maintenance":{r.materials.keys()[0]:1},"workstation_tags":[],"notes":"Outdoor visual lamp. One owned "+str(r.fuel).replace("_"," ")+" unit per funded night. No automatic fuel production, fire spread, heating, safety or electric grid effects.","asset_path":"","pack_file":"","mesh_roles":{},"state_mesh_proxy":true,"procedural_outdoor_light":true,"source":r.source,"has_foundation":false}
static func expand(base:Dictionary)->Dictionary:
	if not _load() or not base.get("records") is Array:return {}
	var known:Dictionary={}
	for row in base.records:
		if not row is Dictionary or known.has(row.get("id")):return {}
		known[row.id]=row
	var out:=base.duplicate(true)
	var new_rows:Array=[]
	for id in IDS:
		var d:=definition(id)
		if known.has(id):
			if known[id]!=d:return {}
		else:new_rows.append(d)
	if not new_rows.is_empty():
		if not out.has("compatible_prefix_counts"):out.compatible_prefix_counts=[]
		out.compatible_prefix_counts.append(out.records.size());out.records.append_array(new_rows)
	return out
static func profile(id:String)->Dictionary:
	if not has(id):return {}
	var r:Dictionary=_rows[id];var d:=definition(id)
	return {"name":r.name,"category":"Lighting","description":"Authored outdoor fixture; compact original mesh with vertex-sampled surface colors. Visual size %.2f × %.2f m; reserved site %.2f × %.2f m."%[(r.max_mm[0]-r.min_mm[0])/1000.0,(r.max_mm[2]-r.min_mm[2])/1000.0,d.site_width_m,d.site_depth_m],"use":d.notes,"find":"Place on drained land. Must be operational, enabled and funded with existing communal "+str(r.fuel).replace("_"," ")+".","acquire":"Complete the actual construction material and labor requirements and any listed research. Toggle future nightly fuel use after building.","status":"Operational finite-fuel outdoor light. Visual emission only; no invented illumination benefit.","era":r.era,"source":r.source}
static func _material(emissive:bool)->StandardMaterial3D:
	if _surface_mats.has(emissive):return _surface_mats[emissive]
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true;m.roughness=.9;m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if emissive:
		m.emission_enabled=true;m.emission=Color(1.0,.36,.05);m.emission_energy_multiplier=1.5
	_surface_mats[emissive]=m;return m
static func mesh(id:String,lit:bool=false,near:bool=true)->ArrayMesh:
	if not has(id):return null
	var key:=("R0_" if near else "R1_")+("lit" if lit else "off");var cache:=id+":"+key
	if _meshes.has(cache):return _meshes[cache]
	var row:Dictionary=_rows[id].meshes[key];var result:=ArrayMesh.new();var total:=0
	for s in row.surfaces:
		var pos:=Marshalls.base64_to_raw(s.positions).to_float32_array()
		var norms:=Marshalls.base64_to_raw(s.normals).to_float32_array()
		var tex:=Marshalls.base64_to_raw(s.uv).to_float32_array()
		var col:=Marshalls.base64_to_raw(s.colors)
		var ind:=Marshalls.base64_to_raw(s.indices).to_int32_array()
		if pos.size()%3!=0 or norms.size()!=pos.size() or col.size()!=pos.size() or tex.size()*3!=pos.size()*2 or ind.size()%3!=0:return null
		var verts:=PackedVector3Array();var normals:=PackedVector3Array();var uv:=PackedVector2Array();var colors:=PackedColorArray()
		for i in range(0,pos.size(),3):
			var j:=i/3*2
			var v:=Vector3(pos[i],pos[i+1],pos[i+2]);var n:=Vector3(norms[i],norms[i+1],norms[i+2])
			if not v.is_finite() or not n.is_finite() or not is_finite(tex[j]) or not is_finite(tex[j+1]):return null
			verts.append(v);normals.append(n);uv.append(Vector2(tex[j],tex[j+1]));colors.append(Color8(col[i],col[i+1],col[i+2]))
		for i in ind:
			if i<0 or i>=verts.size():return null
		var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_COLOR]=colors;arrays[Mesh.ARRAY_INDEX]=ind
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		result.surface_set_material(result.get_surface_count()-1,_material(s.emissive));total+=ind.size()/3
	if total!=int(row.triangles):return null
	_meshes[cache]=result;return result
static func picture(id:String)->Texture2D:
	if not has(id):return null
	if _cards.has(id):return _cards[id]
	# Project the actual original R1 vertex colors/triangles onto a compact
	# isometric icon; no proxy silhouette or borrowed card unrelated to fixture.
	var m:=mesh(id,true,false)
	if m==null:return null
	var aabb:=m.get_aabb();var scale:=78.0/maxf(aabb.size.y,maxf(aabb.size.x,aabb.size.z)*1.414)
	var tris:Array=[]
	for s in m.get_surface_count():
		var arrays:=m.surface_get_arrays(s);var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR];var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		for k in range(0,indices.size(),3):
			var points:Array=[];var depth:=0.0;var c:=Color(0,0,0,1)
			for q in 3:
				var p:Vector3=v[indices[k+q]]-aabb.get_center()
				points.append(Vector2(64+(p.x-p.z)*scale*.707,67+((p.x+p.z)*.35-p.y*.85)*scale))
				depth+=p.x+p.z+p.y*.35;c+=colors[indices[k+q]]/3.0
			tris.append({"points":points,"depth":depth,"color":c})
	tris.sort_custom(func(a,b):return a.depth<b.depth)
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128"><rect width="128" height="128" rx="10" fill="#dedbd0"/><ellipse cx="64" cy="108" rx="43" ry="10" fill="#aaa89a"/>'
	for t in tris:
		var p:Array=t.points;var c:Color=t.color
		svg+='<polygon points="%.2f,%.2f %.2f,%.2f %.2f,%.2f" fill="#%s"/>'%[p[0].x,p[0].y,p[1].x,p[1].y,p[2].x,p[2].y,c.to_html(false)]
	svg+='</svg>'
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var card:=ImageTexture.create_from_image(image);_cards[id]=card;return card
