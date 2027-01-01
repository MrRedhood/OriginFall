extends RefCounted
## One exact historical off-grid light; no fuel or grid participation.
## Compact derivative preserves original authored state meshes and artwork.
const Shell=preload("res://game/scripts/city_exterior_plans.gd")
const ID:="LGT-000052"
const GATE:="family_8_industry"
const BILL:={"solar_cell":1,"lithium_ion_battery_cell":1,"led_emitter":1,"insulated_cable":1}
const PATH:="res://game/data/city_solar_streetlight.json"
const SOURCE:="assets/runtime/lighting/Lighting_Modern_004.glb"
const SHA:="64289b243e8ae562256102945b8ea260f75d4faf66c46969c45215ddd4f23df8"
const NOTES:="Off-grid solar streetlight. Complete the original researched site, then explicitly commission with one owned solar cell, battery cell, LED emitter and insulated cable. Actual local daylight/weather charges a bounded abstract battery; one funded night uses a charge. At most one night of surplus carried over; no grid power, free stock, traffic, safety or physical illumination benefit. Retirement discards charge and consumes no refund."
static var _row:Dictionary={}
static var _loaded:=false
static var _meshes:Dictionary={}
static var _picture:Texture2D
static func has(id:String)->bool:return id==ID and _load()
static func matches(d:Dictionary,owner)->bool:
	return has(str(d.get("id",""))) and d.get("role")=="exterior" and d.get("era")=="Modern" and Shell.matches(d) and owner!=null and owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled()
static func _load()->bool:
	if _loaded:return not _row.is_empty()
	_loaded=true
	var file:=FileAccess.open(PATH,FileAccess.READ)
	if file==null or file.get_length()>60000:return false
	var doc:Variant=JSON.parse_string(file.get_as_text())
	if not doc is Dictionary or doc.get("schema")!=1 or doc.get("id")!=ID or doc.get("source")!=SOURCE or doc.get("source_sha256")!=SHA or not doc.get("min_mm") is Array or not doc.get("max_mm") is Array or doc.min_mm.size()!=3 or doc.max_mm.size()!=3 or not doc.get("meshes") is Dictionary or doc.meshes.size()!=4:return false
	for i in 3:
		if doc.min_mm[i]!=[-371,9,-290][i] or doc.max_mm[i]!=[371,3120,522][i]:return false
	for key in ["R0_off","R0_lit","R1_off","R1_lit"]:
		var row:Variant=doc.meshes.get(key)
		if not row is Dictionary or row.get("triangles")!=(210 if key.begins_with("R0") else 148) or not row.get("surfaces") is Array or row.surfaces.size()!=(2 if key.ends_with("_lit") else 1):return false
		var emit_count:=0
		for surface in row.surfaces:
			if not surface is Dictionary or not surface.get("emissive") is bool:return false
			emit_count+=int(surface.emissive)
			for field in ["positions","normals","uv","indices","colors"]:
				if not surface.get(field) is String or surface[field].is_empty() or surface[field].length()>15000:return false
		if emit_count!=(1 if key.ends_with("_lit") else 0):return false
	_row=doc;return true
static func mesh(lit:bool=false,near:bool=true)->ArrayMesh:
	if not _load():return null
	var key:=("R0_" if near else "R1_")+("lit" if lit else "off")
	if _meshes.has(key):return _meshes[key]
	var row:Dictionary=_row.meshes[key];var result:=ArrayMesh.new();var total:=0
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
			verts.append(v);normals.append(n);uv.append(Vector2(tex[j],tex[j+1]));colors.append(Color8(col[i],col[i+1],col[i+2]))
		for i in ind:
			if i<0 or i>=verts.size():return null
		var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_COLOR]=colors;arrays[Mesh.ARRAY_INDEX]=ind
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat:=StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo=true;mat.roughness=.9;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		if s.emissive:
			mat.emission_enabled=true;mat.emission=Color(1.0,.94,.78);mat.emission_energy_multiplier=1.5
		result.surface_set_material(result.get_surface_count()-1,mat)
		@warning_ignore("integer_division")
		total+=ind.size()/3
	if total!=int(row.triangles):return null
	_meshes[key]=result;return result
static func picture()->Texture2D:
	if _picture!=null:return _picture
	var m:=mesh(true,false)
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
	_picture=ImageTexture.create_from_image(image);return _picture
