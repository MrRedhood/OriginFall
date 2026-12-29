extends Node3D
## Render-only sector batching for identical static Mesh + material state.
## It never owns gameplay entities, stock, physics or animated skeletons.
## Callers supply completed, camera-local transforms and choose authored LOD.
const SECTOR_METERS := 128.0
const MAX_INSTANCES := 4096
const MAX_GROUPS := 256
const MAX_TRIANGLES := 1000000
var instance_limit := MAX_INSTANCES
var group_limit := MAX_GROUPS
var triangle_limit := MAX_TRIANGLES
var _buckets: Dictionary = {}
var _summary: Dictionary = {"instances": 0, "buckets": 0, "active_triangles": 0, "surface_submissions": 0, "updated_buckets": 0}
var _mesh_counts: Dictionary = {}

static func _triangle_count(mesh: Mesh) -> int:
	var count := 0
	if mesh.get_surface_count() == 0:
		return -1
	for surface in mesh.get_surface_count():
		if mesh is ArrayMesh:
			if mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
				return -1
			var indices: int = mesh.surface_get_array_index_len(surface)
			var elements: int = indices if indices > 0 else mesh.surface_get_array_len(surface)
			if elements < 3 or elements % 3 != 0:
				return -1
			@warning_ignore("integer_division")
			count += elements / 3
		else:
			var arrays := mesh.surface_get_arrays(surface)
			if arrays.size() != Mesh.ARRAY_MAX or arrays[Mesh.ARRAY_VERTEX] == null:
				return -1
			var elements: int = arrays[Mesh.ARRAY_VERTEX].size()
			if arrays[Mesh.ARRAY_INDEX] != null and arrays[Mesh.ARRAY_INDEX].size() > 0:
				elements = arrays[Mesh.ARRAY_INDEX].size()
			if elements < 3 or elements % 3 != 0:
				return -1
			@warning_ignore("integer_division")
			count += elements / 3
	return count

func _destroy(key: String) -> void:
	var entry: Dictionary = _buckets[key]
	var node: MultiMeshInstance3D = entry.node
	node.hide()
	# Release the actual MultiMesh resource immediately; queued nodes need not
	# retain stale pack textures until the following frame.
	node.multimesh = null
	node.material_override = null
	if node.is_inside_tree():
		node.queue_free()
	else:
		node.free()
	_buckets.erase(key)

func clear_view() -> void:
	for key in _buckets.keys():
		_destroy(key)
	_mesh_counts.clear()
	_summary = {"instances": 0, "buckets": 0, "active_triangles": 0, "surface_submissions": 0, "updated_buckets": 0}

## Atomic validation, grouping, and bounded GPU buffer changes. A rejected
## snapshot leaves current render data untouched. Each 128m group gets an exact
## local custom AABB so Godot can cull the sector rather than an entire map.
func set_instances(rows: Array) -> bool:
	if rows.size() > clampi(instance_limit, 0, MAX_INSTANCES):
		return false
	var groups: Dictionary = {}
	var seen: Dictionary = {}
	var new_mesh_counts: Dictionary = {}
	var triangles := 0
	var surfaces := 0
	for row in rows:
		if not row is Dictionary or not row.get("id") is String or not row.get("pack") is String or not row.get("mesh_node") is String or not row.get("mesh") is Mesh or not row.get("transform") is Transform3D:
			return false
		var id: String = row.id
		var transform: Transform3D = row.transform
		if id.is_empty() or seen.has(id) or not transform.is_finite() or absf(transform.origin.x) > 1000000.0 or absf(transform.origin.z) > 1000000.0 or absf(transform.origin.y) > 1000000.0:
			return false
		seen[id] = true
		var mesh: Mesh = row.mesh
		var material: Variant = row.get("material")
		if material != null and not material is Material:
			return false
		var billboard: Variant = row.get("billboard", false)
		if not billboard is bool:return false
		var shadow: Variant = row.get("shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		if not shadow is int or shadow < 0 or shadow > 3:
			return false
		var mesh_id := mesh.get_instance_id()
		if not new_mesh_counts.has(mesh_id):
			new_mesh_counts[mesh_id] = _mesh_counts[mesh_id] if _mesh_counts.has(mesh_id) else _triangle_count(mesh)
		var count: int = new_mesh_counts[mesh_id]
		if count < 1:
			return false
		triangles += count
		if triangles > clampi(triangle_limit, 0, MAX_TRIANGLES):
			return false
		var sector := Vector2i(floori(transform.origin.x / SECTOR_METERS), floori(transform.origin.z / SECTOR_METERS))
		var material_id: int = material.get_instance_id() if material != null else 0
		# Resource ID makes exact reloaded or differently materialized meshes
		# ineligible for accidental grouping even if source names match.
		var key := JSON.stringify([row.pack, row.mesh_node, mesh_id, material_id, shadow, billboard, sector.x, sector.y])
		if not groups.has(key):
			if groups.size() >= clampi(group_limit, 0, MAX_GROUPS):
				return false
			groups[key] = {"mesh": mesh, "material": material, "shadow": shadow, "billboard": billboard, "sector": sector, "rows": []}
			surfaces += mesh.get_surface_count()
		groups[key].rows.append({"id": id, "transform": transform})
	var updated := 0
	for key in _buckets.keys():
		if not groups.has(key):
			_destroy(key)
	for key in groups:
		var group: Dictionary = groups[key]
		group.rows.sort_custom(func(a, b): return a.id < b.id)
		var sector: Vector2i = group.sector
		var base := Vector3(float(sector.x) * SECTOR_METERS, 0, float(sector.y) * SECTOR_METERS)
		var local_transforms: Array[Transform3D] = []
		for row in group.rows:
			var local: Transform3D = row.transform
			local.origin -= base
			local_transforms.append(local)
		var entry: Dictionary = _buckets.get(key, {})
		if not entry.is_empty() and entry.transforms == local_transforms:
			continue
		var node: MultiMeshInstance3D
		var buffer: MultiMesh
		if entry.is_empty():
			node = MultiMeshInstance3D.new()
			node.position = base
			node.cast_shadow = group.shadow
			node.material_override = group.material
			buffer = MultiMesh.new()
			buffer.transform_format = MultiMesh.TRANSFORM_3D
			buffer.mesh = group.mesh
			node.multimesh = buffer
			add_child(node)
		else:
			node = entry.node
			buffer = node.multimesh
		if buffer.instance_count != local_transforms.size():
			buffer.instance_count = local_transforms.size()
		var bounds := AABB()
		for idx in local_transforms.size():
			var local: Transform3D = local_transforms[idx]
			buffer.set_instance_transform(idx, local)
			var part: AABB = local * group.mesh.get_aabb()
			if group.billboard:
				# A camera-facing quad turns independently of the instance
				# basis. Use a conservative sphere box to avoid edge culling.
				var box: AABB = group.mesh.get_aabb()
				var radius: float = box.size.length() * 0.5 * maxf(local.basis.x.length(),maxf(local.basis.y.length(),local.basis.z.length()))
				var center: Vector3 = local * box.get_center()
				part = AABB(center - Vector3.ONE*radius,Vector3.ONE*radius*2.0)
			bounds = part if idx == 0 else bounds.merge(part)
		buffer.custom_aabb = bounds
		_buckets[key] = {"node": node, "transforms": local_transforms}
		updated += 1
	_mesh_counts = new_mesh_counts
	_summary = {"instances": rows.size(), "buckets": groups.size(), "active_triangles": triangles, "surface_submissions": surfaces, "updated_buckets": updated}
	return true

func metrics() -> Dictionary:
	return _summary.duplicate()
