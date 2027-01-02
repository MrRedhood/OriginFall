extends RefCounted
## Display-only shoreline tessellation in mixed cells. Original geography,
## source water arrays, floating-plant input, and collision are untouched.
## Interior wet cells retain their exact original two triangles. Every new
## edge is shared by neighboring cells, computed only from existing exact
## samples. No shader displacement, query, scene node, or extra render pass.
const DEPTH_SCALE:=6.0
const DEFAULT_COLOR:=Color("#397a98")

static func _point(ground:Vector3,sample:Dictionary,anchor_height:float)->Dictionary:
	var wet:bool=sample.water!="none"
	var water_y:float=float(sample.water_height)-anchor_height if wet else ground.y-.15
	return {"wet":wet,"ground":ground,"water":Vector3(ground.x,water_y,ground.z),"color":sample.get("surface_color",DEFAULT_COLOR),"condition":Vector2(clampf((water_y-ground.y)/DEPTH_SCALE,0.0,1.0) if wet else 0.0,1.0 if wet else 0.0),"sample":sample}

static func _shore_distance(dry:Dictionary,wet:Dictionary)->float:
	var kind:=str(wet.sample.water)
	if kind=="river":return float(dry.sample.get("freshwater_distance_m",INF))
	if kind=="freshwater lake":return float(dry.sample.get("lake_distance_m",INF))
	if kind=="ocean":return float(dry.sample.get("coast_distance_m",INF))
	return INF

static func _edge(a:Dictionary,b:Dictionary)->Dictionary:
	var wet:Dictionary=a if a.wet else b
	var dry:Dictionary=b if a.wet else a
	var wg:Vector3=wet.ground;var dg:Vector3=dry.ground;var wv:Vector3=wet.water
	# Intersect the existing linear terrain edge with the adjacent actual
	# water surface when the heights bracket it. If a geographic mask
	# creates a dry low corner, use the sampled dry shoreline distance
	# (bounded by this actual edge), not an invented channel.
	var above:float=dg.y-wv.y
	var below:float=maxf(0.0,wv.y-wg.y)
	var t:=.5
	if above>0.0 and below+above>.00001:t=below/(below+above)
	else:
		var length:=Vector2(wg.x-dg.x,wg.z-dg.z).length()
		var distance:=_shore_distance(dry,wet)
		if is_finite(distance) and distance>0.0 and length>0.0:t=1.0-distance/length
	t=clampf(t,.01,.99)
	var g:=wg.lerp(dg,t)
	# Keep the edge at, or beneath, the actual nearby water surface; on
	# a clipped bank it meets the same interpolated original terrain.
	var p:=Vector3(g.x,minf(wv.y,g.y+.025),g.z)
	return {"water":p,"color":wet.color,"condition":Vector2(0.0,.50)}

static func _clip(triangle:Array)->Array:
	var result:Array=[]
	var last:Dictionary=triangle.back()
	for value in triangle:
		var current:Dictionary=value
		if bool(current.wet)!=bool(last.wet):result.append(_edge(last,current))
		if current.wet:result.append(current)
		last=current
	return result

static func patch(corners:Array,ground:PackedVector3Array,indices:Array,center:Dictionary,anchor_height:float,source_offset:int,source_count:int)->Dictionary:
	# corners/indices order a,b,d,e is the original four cell corners.
	var wet_count:=0
	for i in indices:wet_count+=int(corners[i].water!="none")
	var center_wet:bool=center.water!="none"
	if (wet_count==4 and center_wet) or (wet_count==0 and not center_wet):return {}
	var a:=_point(ground[indices[0]],corners[indices[0]],anchor_height)
	var b:=_point(ground[indices[1]],corners[indices[1]],anchor_height)
	var d:=_point(ground[indices[2]],corners[indices[2]],anchor_height)
	var e:=_point(ground[indices[3]],corners[indices[3]],anchor_height)
	var middle:=Vector3((float(a.ground.x)+float(e.ground.x))*.5,float(center.height)-anchor_height,(float(a.ground.z)+float(e.ground.z))*.5)
	var m:=_point(middle,center,anchor_height)
	var verts:=PackedVector3Array()
	var colors:=PackedColorArray()
	var conditions:=PackedVector2Array()
	for triangle in [[a,b,m],[b,e,m],[e,d,m],[d,a,m]]:
		var clipped:=_clip(triangle)
		for i in range(1,clipped.size()-1):
			var poly:Array=[clipped[0],clipped[i],clipped[i+1]]
			var u:Vector3=poly[1].water-poly[0].water
			var v:Vector3=poly[2].water-poly[0].water
			if absf(u.x*v.z-u.z*v.x)<.00001:continue
			for point in poly:
				verts.append(point.water);colors.append(point.color);conditions.append(point.condition)
	if verts.is_empty():return {}
	return {"source_offset":source_offset,"source_count":source_count,"min":Vector2(a.ground.x,a.ground.z),"max":Vector2(e.ground.x,e.ground.z),"vertices":verts,"colors":colors,"conditions":conditions}

static func _append(st:SurfaceTool,verts:PackedVector3Array,colors:PackedColorArray,conditions:PackedVector2Array,start:int,end:int)->void:
	for i in range(start,end):
		st.set_color(colors[i]);st.set_uv2(conditions[i]);st.add_vertex(verts[i])

static func build(data:Dictionary)->ArrayMesh:
	var verts:PackedVector3Array=data.water_vertices
	var colors:PackedColorArray=data.water_colors
	var conditions:PackedVector2Array=data.water_conditions
	if verts.size()!=colors.size() or verts.size()!=conditions.size():return null
	var patches:Array=data.get("water_render_patches",[])
	if patches.is_empty():return null
	var cursor:=0
	for patch_row in patches:
		var start:int=patch_row.source_offset;var count:int=patch_row.source_count
		var n:int=patch_row.vertices.size()
		if start<cursor or start+count>verts.size() or count not in [0,6] or n<=0 or n%3!=0 or n!=patch_row.colors.size() or n!=patch_row.conditions.size():return null
		cursor=start+count
	cursor=0
	# One final mesh; do not clone the entire original interior array.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for patch_row in patches:
		var start:int=patch_row.source_offset;var count:int=patch_row.source_count
		_append(st,verts,colors,conditions,cursor,start)
		_append(st,patch_row.vertices,patch_row.colors,patch_row.conditions,0,patch_row.vertices.size())
		cursor=start+count
	_append(st,verts,colors,conditions,cursor,verts.size())
	st.generate_normals()
	return st.commit()
