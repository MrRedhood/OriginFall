extends RefCounted
## Exact historical oil fixture exteriors, installed as dedicated paid
## stationary sites, not handheld or wall-mounted authorities.
const Shell=preload("res://game/scripts/city_exterior_plans.gd")
const IDS=["LGT-000013","LGT-000021"]
const FAT_ID:="LGT-000008"
const ALL_IDS=[FAT_ID,"LGT-000013","LGT-000021"]
const GATE:="outdoor_oil_lighting"
const FUEL:="sesame_oil"
const PATH:="res://game/data/city_oil_fixture_extras.json"
const SPECS={
	FAT_ID:{"era":"Neolithic","gate":"family_1_industry","parts":{"limestone":3,"common_reed_fiber":1},"source":"assets/runtime/lighting/Lighting_Primitive_001.glb","sha":"18648f911c1e99426d1a4b9224b1f9111d58dc6b11d77bca02a3216f34b2e70b","min":[-113,8,-90],"max":[113,161,90],"tri":[184,340,120,175]},
	"LGT-000013":{"era":"Neolithic","gate":"family_1_industry","parts":{"clay_pot":1,"common_reed_fiber":1,"limestone":2},"source":"assets/runtime/lighting/Lighting_Primitive_001.glb","sha":"18648f911c1e99426d1a4b9224b1f9111d58dc6b11d77bca02a3216f34b2e70b","min":[-86,-4,-86],"max":[150,135,86],"tri":[216,372,152,207]},
	"LGT-000021":{"era":"Classical","gate":"family_5_industry","parts":{"clay_pot":2,"common_reed_fiber":1},"source":"assets/runtime/lighting/Lighting_Classical_002.glb","sha":"2735f8a3baa3ca676eec67b0c7b88b23aa476c783aca486452c4c74e1f422408","min":[-291,9,-285],"max":[290,1181,296],"tri":[428,584,220,275]},
}
static var _rows:Dictionary={}
static var _loaded:=false
static var _meshes:Dictionary={}
static var _pictures:Dictionary={}
static func has(id:String)->bool:return id in ALL_IDS and _load()
static func bill(id:String)->Dictionary:return SPECS[id].parts.duplicate() if has(id) else {}
static func fuel(id:String)->String:return "deer_fat" if id==FAT_ID else FUEL
static func method(id:String)->String:return "outdoor_lighting" if id==FAT_ID else GATE
static func pedestal(id:String)->bool:return id in [FAT_ID,IDS[0]]
static func notes(id:String)->String:
	if id==FAT_ID:return "Standalone carved stone fat-burning lamp on its separately paid limestone pedestal. Complete the original site, research Neolithic outdoor fire lighting and install the owned stone/wick. One owned deer fat abstract game unit per funded night, acquired through specialist carcass processing; no real-world fuel formulation, heat, portable equipment or safety effect."
	return ("Standalone clay wick lamp on a separately paid limestone pedestal." if id==IDS[0] else "Standalone tall ceramic flame urn on its integral stone foot.")+" Finish the original historical site, research Bronze outdoor oil lighting, and install with the listed owned parts. Each funded night consumes one owned sesame oil. Visual emission only; no heating, safety, grid, portable or mounted-host effect."
static func matches(d:Dictionary,owner)->bool:
	var id:=str(d.get("id",""))
	return has(id) and d.get("role")=="exterior" and d.get("era")==SPECS[id].era and Shell.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled()
static func _load()->bool:
	if _loaded:return _rows.size()==ALL_IDS.size()
	_loaded=true
	var file:=FileAccess.open(PATH,FileAccess.READ)
	if file==null or file.get_length()>180000:return false
	var doc:Variant=JSON.parse_string(file.get_as_text())
	if not doc is Dictionary or doc.get("schema")!=1 or not doc.get("rows") is Array or doc.rows.size()!=ALL_IDS.size():return false
	var rows:Dictionary={}
	for j in ALL_IDS.size():
		var id:String=ALL_IDS[j];var spec:Dictionary=SPECS[id];var r:Variant=doc.rows[j]
		if not r is Dictionary or r.get("schema")!=1 or r.get("id")!=id or r.get("source")!=spec.source or r.get("source_sha256")!=spec.sha or not r.get("min_mm") is Array or not r.get("max_mm") is Array or r.min_mm.size()!=3 or r.max_mm.size()!=3 or not r.get("meshes") is Dictionary or r.meshes.size()!=4:return false
		for i in 3:
			if r.min_mm[i]!=spec.min[i] or r.max_mm[i]!=spec.max[i]:return false
		var keys=["R0_off","R0_lit","R1_off","R1_lit"]
		for i in keys.size():
			var k:String=keys[i];var row:Variant=r.meshes.get(k)
			if not row is Dictionary or row.get("triangles")!=spec.tri[i] or not row.get("surfaces") is Array or row.surfaces.size()!=(2 if k.ends_with("_lit") else 1):return false
			var emits:=0
			for surface in row.surfaces:
				if not surface is Dictionary or not surface.get("emissive") is bool:return false
				emits+=int(surface.emissive)
				for field in ["positions","normals","uv","indices","colors"]:
					if not surface.get(field) is String or surface[field].is_empty() or surface[field].length()>40000:return false
			if emits!=(1 if k.ends_with("_lit") else 0):return false
		rows[id]=r
	_rows=rows;return true
static func mesh(id:String,lit:bool=false,near:bool=true)->ArrayMesh:
	if not has(id):return null
	var key:=("R0_" if near else "R1_")+("lit" if lit else "off")
	var cache:=id+":"+key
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
			@warning_ignore("integer_division")
			var j:=i/3*2
			var v:=Vector3(pos[i],pos[i+1],pos[i+2]);var n:=Vector3(norms[i],norms[i+1],norms[i+2])
			if not v.is_finite() or not n.is_finite() or not is_finite(tex[j]) or not is_finite(tex[j+1]):return null
			v.y+=.642 if id==FAT_ID else .654 if id==IDS[0] else -.009
			verts.append(v);normals.append(n);uv.append(Vector2(tex[j],tex[j+1]));colors.append(Color8(col[i],col[i+1],col[i+2]))
		for i in ind:
			if i<0 or i>=verts.size():return null
		var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_COLOR]=colors;arrays[Mesh.ARRAY_INDEX]=ind
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true;mat.roughness=.9;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		if s.emissive:
			mat.emission_enabled=true;mat.emission=Color(1.0,.36,.05);mat.emission_energy_multiplier=1.5
		result.surface_set_material(result.get_surface_count()-1,mat)
		@warning_ignore("integer_division")
		total+=ind.size()/3
	if total!=int(row.triangles):return null
	# Separate paid limestone pedestal physically supports the clay lamp.
	if pedestal(id):
		var pedestal:=BoxMesh.new();pedestal.size=Vector3(.48,.65,.48)
		var support:=pedestal.surface_get_arrays(0)
		var corners:PackedVector3Array=support[Mesh.ARRAY_VERTEX]
		for i in corners.size():corners[i].y+=.325
		support[Mesh.ARRAY_VERTEX]=corners
		var paint:=PackedColorArray();paint.resize(corners.size());paint.fill(Color("#a59a80"))
		support[Mesh.ARRAY_COLOR]=paint;result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,support)
		var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=.95;result.surface_set_material(result.get_surface_count()-1,mat)
	_meshes[cache]=result;return result
static func picture(id:String)->Texture2D:
	if _pictures.has(id):return _pictures[id]
	var m:=mesh(id,true,false)
	if m==null:return null
	var aabb:=m.get_aabb();var scale:=78.0/maxf(aabb.size.y,maxf(aabb.size.x,aabb.size.z)*1.414)
	var tris:Array=[]
	for surface in m.get_surface_count():
		var arrays:=m.surface_get_arrays(surface);var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR];var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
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
	_pictures[id]=ImageTexture.create_from_image(image);return _pictures[id]
