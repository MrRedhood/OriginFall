extends RefCounted
## Read-only geometric outline for nearby worksites. Extracts real exterior
## corner edges from the selected construction-role mesh, not a fictitious
## arbitrary box. GL_LINES works in GLES; no unsupported wireframe polygon mode.
const MAX_SOURCE_TRIANGLES:=1800
const MAX_LINES:=192

static func mesh(source:Mesh)->ArrayMesh:
	if source==null:return null
	var edges:Dictionary={}
	var count:=0
	for surface in source.get_surface_count():
		if source is ArrayMesh and source.surface_get_primitive_type(surface)!=Mesh.PRIMITIVE_TRIANGLES:continue
		if not (source is ArrayMesh or source is PrimitiveMesh):continue
		var arrays:Array=source.surface_get_arrays(surface)
		var vertices:Variant=arrays[Mesh.ARRAY_VERTEX]
		var indices:Variant=arrays[Mesh.ARRAY_INDEX]
		if not vertices is PackedVector3Array:continue
		var indexed:bool=indices is PackedInt32Array and not indices.is_empty()
		var length:int=indices.size() if indexed else vertices.size()
		if length%3!=0:return null
		count+=floori(float(length)/3.0)
		if count>MAX_SOURCE_TRIANGLES:return null
		for i in range(0,length,3):
			var a:Vector3=vertices[indices[i] if indexed else i]
			var b:Vector3=vertices[indices[i+1] if indexed else i+1]
			var c:Vector3=vertices[indices[i+2] if indexed else i+2]
			var normal:Vector3=(b-a).cross(c-a)
			if normal.length_squared()<=.00000001:continue
			var n:=normal.normalized()
			for pair in [[a,b],[b,c],[c,a]]:
				if pair[0].distance_squared_to(pair[1])<.0025:continue
				# Weld authored split normals at shared geometric endpoints.
				var first:=str(pair[0].snapped(Vector3.ONE*.001))
				var last:=str(pair[1].snapped(Vector3.ONE*.001))
				var key:=first+"|"+last if first<last else last+"|"+first
				if edges.has(key):
					var prior:Dictionary=edges[key]
					prior.touches+=1
					prior.sharp=bool(prior.sharp) or absf(n.dot(prior.normal))<.92
				else:edges[key]={"a":pair[0],"b":pair[1],"normal":n,"touches":1,"sharp":false}
	var selected:Array=[]
	for key in edges:
		var edge:Dictionary=edges[key]
		if int(edge.touches)==1 or bool(edge.sharp):
			edge["length"]=edge.a.distance_squared_to(edge.b)
			edge["key"]=key;selected.append(edge)
	selected.sort_custom(func(a,b):return a.length>b.length if a.length!=b.length else a.key<b.key)
	if selected.is_empty():return null
	var lines:=PackedVector3Array()
	for edge in selected.slice(0,MAX_LINES):
		lines.append(edge.a);lines.append(edge.b)
	var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=lines
	var result:=ArrayMesh.new();result.add_surface_from_arrays(Mesh.PRIMITIVE_LINES,arrays)
	return result
