extends MeshInstance3D
## One render-only, on-demand color mesh from the real completed-day coverage
## report. No collision, per-cell scene nodes, service ownership or simulation.
const GRID:=9
const Coverage=preload("res://game/scripts/city_planning_coverage.gd")
const MAX_TRIANGLES:=GRID*GRID*4
const MAX_SAMPLES:=(GRID+1)*(GRID+1)+GRID*GRID
const MODES:=["water","hygiene","services","bottlenecks","routes","frontage","heat","cool","housing","condition","development"]
const SERVICE_COLORS:=[Color("#53605d"),Color("#b87765"),Color("#d1ad68"),Color("#5da88c")]
const BOTTLENECK_COLORS:=[Color("#53605d"),Color("#5da88c"),Color("#d1ad68"),Color("#b87765")]
var report_day:=-1
var current_mode:=""
var triangles:=0
var samples:=0

func _ready()->void:
	name="CityPlanningCoverageOverlay"
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo=true
	material.albedo_color=Color(1,1,1,.44)
	material_override=material
	clear()

func clear()->void:
	mesh=null;report_day=-1;current_mode="";triangles=0;samples=0;hide()

func _whole(v:Variant,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(float(v)) and floorf(float(v))==float(v) and int(v)>=lo and int(v)<=hi

func _at(world,x:float,z:float,terrain_day:int)->Vector3:
	samples+=1
	var side:float=float(world.side_length_m)
	var geo:Array=world.from_global_meters(clampf(x,0.0,side-.001),clampf(z,0.0,side-.001))
	var xy:Array=world.local_xy(geo[0],geo[1])
	var sample:Dictionary=world.sample(geo[0],geo[1],terrain_day)
	var height:float=float(sample.height)
	if sample.get("water","none")!="none":height=maxf(height,float(sample.water_height))
	return Vector3(xy[0],height-float(world.anchor_height)+.28,xy[1])

func show_coverage(world,data:Dictionary,terrain_day:int)->bool:
	clear()
	if world==null or not data.get("ok",false) or data.get("mode") not in MODES or data.get("grid_size")!=GRID or data.get("cell_m")!=Coverage.cell_size(str(data.get("mode",""))) or not _whole(data.get("day"),0,2147483647):return false
	if not data.get("cells") is Array or data.cells.size()!=GRID*GRID:return false
	var cell_m:float=Coverage.cell_size(str(data.mode))
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	var corners:Dictionary={}
	var seen:Dictionary={}
	var origin_x:float=INF;var origin_z:float=INF
	var palette:Array=BOTTLENECK_COLORS if data.mode=="bottlenecks" else SERVICE_COLORS
	for cell in data.cells:
		if not cell is Dictionary or not _whole(cell.get("row"),0,GRID-1) or not _whole(cell.get("column"),0,GRID-1) or not cell.get("outside") is bool or not _whole(cell.get("grade"),0,3):
			clear();return false
		var col:int=int(cell.column);var row:int=int(cell.row)
		var key:=Vector2i(col,row)
		if seen.has(key):clear();return false
		seen[key]=true
		if cell.outside:continue
		if not (cell.get("x_m") is int or cell.get("x_m") is float) or not (cell.get("z_m") is int or cell.get("z_m") is float):clear();return false
		var x:float=float(cell.x_m);var z:float=float(cell.z_m)
		if not is_finite(x) or not is_finite(z) or x<0 or z<0 or x>=world.side_length_m or z>=world.side_length_m:
			clear();return false
		var cell_origin_x:float=x-col*cell_m;var cell_origin_z:float=z-row*cell_m
		if not is_finite(origin_x):origin_x=cell_origin_x;origin_z=cell_origin_z
		elif absf(origin_x-cell_origin_x)>.001 or absf(origin_z-cell_origin_z)>.001:clear();return false
		var middle:=_at(world,x,z,terrain_day)
		var ring:Array[Vector3]=[]
		for offset:Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
			var corner:=key+offset
			if not corners.has(corner):
				corners[corner]=_at(world,x+(float(offset.x)-.5)*cell_m,z+(float(offset.y)-.5)*cell_m,terrain_day)
			ring.append(corners[corner])
		if not middle.is_finite() or ring.any(func(v):return not v.is_finite()):clear();return false
		var tint:Color=palette[int(cell.grade)]
		for i in 4:
			vertices.append_array(PackedVector3Array([middle,ring[i],ring[(i+1)%4]]))
			colors.append_array(PackedColorArray([tint,tint,tint]))
	if vertices.is_empty() or vertices.size()/3>MAX_TRIANGLES or samples>MAX_SAMPLES:
		clear();return false
	var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_COLOR]=colors
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh=result;triangles=int(vertices.size()/3)
	report_day=int(data.day);current_mode=str(data.mode);show()
	return true
