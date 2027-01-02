extends RefCounted
## A compact real stockyard display. Each nonempty resource has a separate
## geometric pile, not one mesh per owned unit. The exact stock counts remain
## in the authority; the number of rendered pieces is a bounded visual proxy.
const MAX_GROUPS:=8
const MAX_PIECES:=5
const MAX_UNITS:=1000000

static func _box(surface:SurfaceTool,center:Vector3,half:Vector3,tint:Color)->void:
	var vertices:Array[Vector3]=[]
	for z in [-1,1]:
		for y in [-1,1]:
			for x in [-1,1]:vertices.append(center+Vector3(x*half.x,y*half.y,z*half.z))
	for face in [[0,1,3,0,3,2],[4,6,7,4,7,5],[0,2,6,0,6,4],[1,5,7,1,7,3],[0,4,5,0,5,1],[2,3,7,2,7,6]]:
		for index in face:surface.set_color(tint);surface.add_vertex(vertices[index])

static func valid(groups:Variant)->bool:
	if not groups is Array or groups.size()>MAX_GROUPS:return false
	var seen:Dictionary={}
	for row in groups:
		if not row is Dictionary or row.size()!=2 or not row.get("resource") is String or str(row.resource).is_empty() or str(row.resource).length()>96:return false
		if seen.has(row.resource) or not (row.get("units") is int or row.get("units") is float) or not is_finite(float(row.units)) or float(row.units)!=floorf(float(row.units)) or int(row.units)<=0 or int(row.units)>MAX_UNITS:return false
		seen[row.resource]=true
	return true

static func signature(groups:Array)->Array:
	if not valid(groups):return []
	var result:Array=[]
	for row in groups:
		result.append([str(row.resource),clampi(ceili(log(float(row.units)+1.0)/log(3.0)),1,MAX_PIECES)])
	return result

static func mesh(groups:Array,width:int,depth:int)->ArrayMesh:
	if groups.is_empty() or not valid(groups) or width<2 or depth<2:return null
	var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols:=mini(3,groups.size());var rows:=ceili(float(groups.size())/cols)
	var cell_x:=minf(float(width)/cols*.75,1.8);var cell_z:=minf(float(depth)/rows*.75,1.6)
	var scale:=minf(cell_x,cell_z)
	for i in groups.size():
		var item:Dictionary=groups[i]
		var code:String=item.resource
		var stone:bool="pebble" in code or "stone" in code or "flint" in code or "gravel" in code
		var wood:bool="branch" in code or "twig" in code or "log" in code or "wood" in code
		var water:bool="water" in code
		var provisions:bool="forage" in code or "food" in code or "grain" in code or "fruit" in code
		var tint:=Color("#9a9c8e") if stone else Color("#845a37") if wood else Color("#6495af") if water else Color("#b49b74") if provisions else Color("#c9b46f")
		var count:=clampi(ceili(log(float(item.units)+1.0)/log(3.0)),1,MAX_PIECES)
		var origin:=Vector3((float(i%cols)-float(cols-1)*.5)*cell_x,.08,(floorf(float(i)/cols)-float(rows-1)*.5)*cell_z)
		for j in count:
			var shift:=Vector3((float(j%3)-.9)*.17*scale,(floorf(float(j)/3.0)+.5)*.19*scale,0)
			var half:=Vector3(.09,.095,.34)*scale if wood else Vector3(.095,.095,.13)*scale if stone else Vector3(.13,.15,.13)*scale if water or provisions else Vector3(.09,.095,.23)*scale
			_box(surface,origin+shift,half,tint.lightened(.05*float(j%3)))
	surface.generate_normals()
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=1.0
	surface.set_material(mat)
	return surface.commit()
