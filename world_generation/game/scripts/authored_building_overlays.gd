extends RefCounted
## Render-only exact original asset bindings measured from existing approved
## packs. No construction definition, cost, footprint, research or ownership
## changes. Unknown, dynamic, reference-only and incompatible models remain.
const PATH="res://game/data/authored_building_overlays.json"
const MAX_R0_TRIANGLES:=2200
const MAX_ROWS:=512
static var _loaded:=false
static var _rows:Dictionary={}

static func rows()->Dictionary:
	if _loaded:return _rows
	_loaded=true
	if not FileAccess.file_exists(PATH):return {}
	var f:=FileAccess.open(PATH,FileAccess.READ)
	if f==null or f.get_length()>524288:return {}
	var data:Variant=JSON.parse_string(f.get_as_text())
	if not data is Dictionary or data.get("schema")!=1 or not data.get("rows") is Array or data.rows.size()>MAX_ROWS:return {}
	var validated:Dictionary={}
	for r in data.rows:
		if not r is Dictionary or not r.get("id") is String or r.id.length()!=10 or r.id.get_slice("-",0) not in ["BLD","PBL"] or not r.id.get_slice("-",1).is_valid_int() or validated.has(r.id) or not r.get("pack") is String or r.pack.get_file()!=r.pack or not r.pack.ends_with(".glb") or not r.get("owner") is Dictionary or not r.get("proof") is Dictionary or not r.get("roles") is Dictionary:return {}
		if r.roles.size()<3 or r.roles.size()>5:return {}
		for role in ["R0","R1","R2"]:
			if not r.roles.has(role):return {}
		for key in ["width","depth","site_width","site_depth"]:
			if not _finite(r.owner.get(key)) or float(r.owner[key])<=0:return {}
		for role in r.roles:
			var g:Variant=r.roles[role]
			if role not in ["R0","R1","R2","frame","damaged"] or not g is Dictionary or not _whole(g.get("triangles"),MAX_R0_TRIANGLES) or not _whole(g.get("surfaces"),8) or not g.get("min") is Array or not g.get("max") is Array or g.min.size()!=3 or g.max.size()!=3:return {}
			for axis in 3:
				if not _finite(g.min[axis]) or not _finite(g.max[axis]) or float(g.min[axis])>float(g.max[axis]):return {}
			if float(g.min[0]) < -float(r.owner.site_width)*.5-.02 or float(g.max[0])>float(r.owner.site_width)*.5+.02 or float(g.min[2]) < -float(r.owner.site_depth)*.5-.02 or float(g.max[2])>float(r.owner.site_depth)*.5+.02 or absf(float(g.min[1]))>.05:return {}
		if int(r.roles.R1.triangles)>int(r.roles.R0.triangles) or int(r.roles.R2.triangles)>int(r.roles.R1.triangles):return {}
		validated[r.id]=r
	_rows=validated
	return _rows

static func _finite(x:Variant)->bool:return (x is int or x is float) and is_finite(float(x))
static func _whole(x:Variant,upper:int)->bool:return _finite(x) and int(x)==float(x) and int(x)>0 and int(x)<=upper

static func matches_owner(d:Dictionary)->bool:
	var row:Dictionary=rows().get(str(d.get("id","")),{})
	if row.is_empty() or str(d.get("role",""))!=str(row.owner.role) or not str(d.get("pack_file","")).is_empty():return false
	for pair in [["width_m","width"],["depth_m","depth"],["site_width_m","site_width"],["site_depth_m","site_depth"]]:
		if not _finite(d.get(pair[0])) or absf(float(d[pair[0]])-float(row.owner[pair[1]]))>.001:return false
	return true

static func _hex(value:Variant,length:int)->bool:
	if not value is String or value.length()!=length:return false
	for c in value:
		if c not in "0123456789abcdef":return false
	return true

static func verify_pack(row:Dictionary,approval:Dictionary)->bool:
	var proof:Dictionary=row.proof
	if not _hex(proof.get("sha256"),64) or not _hex(proof.get("git_blob_sha1"),40) or not _whole(proof.get("bytes"),16*1024*1024):return false
	if approval.is_empty():
		# These exact original packs are already shipped for other city
		# systems. New roles have independent Git blob + geometry approval,
		# checked at build time; no arbitrary resource path or new payload.
		return proof.get("visual_only")==true and str(proof.get("repository_path","")) in ["assets/runtime/buildings/"+str(row.pack),"assets/runtime/buildings/priority/"+str(row.pack)]
	return not proof.get("visual_only",false) and str(approval.get("file",""))==str(row.pack) and approval.get("repository_path")==proof.get("repository_path") and approval.get("sha256")==proof.get("sha256") and (not approval.has("git_blob_sha1") or approval.get("git_blob_sha1")==proof.get("git_blob_sha1")) and int(approval.get("bytes",0))==int(proof.bytes)

static func role_map(row:Dictionary)->Dictionary:
	return {"near":"R0","complete":"R1","far":"R2","construction":"frame" if row.roles.has("frame") else "R1","damaged":"damaged" if row.roles.has("damaged") else "R1"}

static func valid_mesh(row:Dictionary,role:String,mesh:Mesh)->bool:
	if not mesh is ArrayMesh or not row.roles.has(role):return false
	var spec:Dictionary=row.roles[role]
	if mesh.get_surface_count()!=int(spec.surfaces):return false
	var triangles:=0
	for surface in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(surface)!=Mesh.PRIMITIVE_TRIANGLES or mesh.surface_get_material(surface)==null:return false
		var n:int=mesh.surface_get_array_index_len(surface)
		if n==0:n=mesh.surface_get_array_len(surface)
		if n<=0 or n%3!=0:return false
		triangles+=n/3
	if triangles!=int(spec.triangles):return false
	var box:=mesh.get_aabb()
	var low:=Vector3(float(spec.min[0]),float(spec.min[1]),float(spec.min[2]))
	var high:=Vector3(float(spec.max[0]),float(spec.max[1]),float(spec.max[2]))
	return box.position.distance_to(low)<.015 and box.end.distance_to(high)<.015
