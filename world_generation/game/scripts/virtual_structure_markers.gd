extends Node3D
## Read-only coarser structure indicators for the single-map active window.
## No new structures, no fake physics, stock, traffic, or per-agent simulation.
const Buckets := preload("res://game/scripts/virtual_multimesh_buckets.gd")
const MAX_MARKERS := 256
const MAX_WINDOW_KM := 12
const DETAIL_DISTANCE := 420.0
var _world: WeakRef
var _owner: WeakRef
var _batcher: Node3D
var _mesh: QuadMesh
var _materials: Dictionary = {}
var _last_signature: Array = []
var _last_metrics: Dictionary = {"markers":0,"buckets":0,"triangles":0}

func bind(world, construction) -> bool:
	clear_view()
	if world == null or construction == null or not world.has_method("virtual_contract") or not construction.has_method("building_overview_nearest") or not construction.matches_view_world(world):
		return false
	_world = weakref(world)
	_owner = weakref(construction)
	if not is_instance_valid(_batcher):
		_batcher = Buckets.new()
		_batcher.name = "FarStructureSectors"
		_batcher.instance_limit = MAX_MARKERS
		_batcher.triangle_limit = MAX_MARKERS * 2
		add_child(_batcher)
	if _mesh == null:
		_mesh = QuadMesh.new()
		_mesh.size = Vector2(1.0, 1.0)
		for pair in [["operational",Color("#afe5c8")],["work",Color("#f6c880")],["damaged",Color("#f3a296")]]:
			var material := StandardMaterial3D.new()
			material.albedo_color = pair[1]
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			material.billboard_keep_scale = true
			material.disable_receive_shadows = true
			_materials[pair[0]] = material
	return true

func clear_view() -> void:
	_last_signature.clear()
	_last_metrics = {"markers":0,"buckets":0,"triangles":0}
	if is_instance_valid(_batcher):_batcher.clear_view()

## Stable ID markers for real placed structures beyond the detail radius.
## Only active-window rows are accepted; native and legacy sphere modes do not
## use this layer. Marker size adjusts to zoom, not authoritative dimensions.
func refresh(target_lat: float, target_lon: float, window_km: int, zoom_m: float, force: bool = false, bounds_m: Array = []) -> bool:
	var world = _world.get_ref() if _world != null else null
	var owner = _owner.get_ref() if _owner != null else null
	if world == null or owner == null or not owner.matches_view_world(world) or not is_finite(zoom_m) or not is_finite(target_lat) or not is_finite(target_lon):
		clear_view()
		return false
	if zoom_m < 400.0:
		clear_view()
		return true
	var half := float(clampi(window_km, 8, MAX_WINDOW_KM)) * 500.0
	var radius := sqrt(2.0) * half
	var focus: Array = world.local_xy(target_lat,target_lon)
	var world_focus: Array = world.global_meters(target_lat,target_lon)
	if not bounds_m.is_empty():
		if bounds_m.size()!=4:
			clear_view();return false
		for value in bounds_m:
			if not (value is int or value is float) or not is_finite(float(value)) or float(value)<0.0 or float(value)>float(world.side_length_m):
				clear_view();return false
		if float(bounds_m[2])-float(bounds_m[0])>half*2.0+0.001 or float(bounds_m[3])-float(bounds_m[1])>half*2.0+0.001 or float(bounds_m[2])<=float(bounds_m[0]) or float(bounds_m[3])<=float(bounds_m[1]):
			clear_view();return false
		var far_x:=maxf(absf(float(bounds_m[0])-float(world_focus[0])),absf(float(bounds_m[2])-float(world_focus[0])))
		var far_z:=maxf(absf(float(bounds_m[1])-float(world_focus[1])),absf(float(bounds_m[3])-float(world_focus[1])))
		radius=sqrt(far_x*far_x+far_z*far_z)
		if radius>15000.0:
			clear_view();return false
	var signature: Array = [world.origin_chunk, floori(float(focus[0])/128.0),floori(float(focus[1])/128.0),window_km, floori(zoom_m/64.0),owner.current_day(),bounds_m.duplicate()]
	if not force and signature == _last_signature:
		return true
	_last_signature = signature
	var rows: Array = owner.building_overview_nearest(target_lat,target_lon,radius,MAX_MARKERS)
	var input:Array = []
	for r in rows:
		if r.distance_m <= DETAIL_DISTANCE:
			continue
		var point: Array = world.local_xy(r.lat,r.lon)
		if bounds_m.is_empty():
			if absf(float(point[0])-float(focus[0])) > half or absf(float(point[1])-float(focus[1])) > half:
				continue
		else:
			var absolute: Array=world.global_meters(r.lat,r.lon)
			if float(absolute[0])<float(bounds_m[0]) or float(absolute[0])>=float(bounds_m[2]) or float(absolute[1])<float(bounds_m[1]) or float(absolute[1])>=float(bounds_m[3]):
				continue
		var state := "work" if r.status in ["planned","building","repairing"] else "damaged" if int(r.condition)<3000 else "operational"
		var size: float = clampf(zoom_m * 0.012, 8.0, 72.0)
		var loc := Vector3(float(point[0]),float(r.height_m)-float(world.anchor_height)+size*0.75,float(point[1]))
		input.append({"id":str(r.id),"pack":"overview-marker","mesh_node":state,"mesh":_mesh,
			"material":_materials[state],"billboard":true,"shadow":GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
			"transform":Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),loc)})
	if not _batcher.set_instances(input):
		clear_view()
		return false
	var m:Dictionary=_batcher.metrics()
	_last_metrics={"markers":m.instances,"buckets":m.buckets,"triangles":m.active_triangles}
	return true

func metrics() -> Dictionary:
	return _last_metrics.duplicate()
