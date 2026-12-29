extends SceneTree
const Buckets := preload("res://game/scripts/virtual_multimesh_buckets.gd")
var checks := 0
var failures := 0
func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var manager := Buckets.new()
	root.add_child(manager)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(3, 2, 3)
	var rows: Array = []
	for i in 500:
		var position := Vector3(float(i % 25) * 4.0, 0, float(floori(i / 25.0)) * 4.0)
		rows.append({"id": str(i), "pack": "existing_pack.glb", "mesh_node": "BLD-000001_R1", "mesh": mesh, "transform": Transform3D(Basis.IDENTITY, position)})
	ck(manager.set_instances(rows), "verified 500 instance batch")
	var stats: Dictionary = manager.metrics()
	ck(stats.instances == 500 and stats.buckets == 1 and stats.surface_submissions == 1 and stats.active_triangles == 6000, "one sector, one material surface, exact triangles")
	var node: MultiMeshInstance3D
	for child in manager.get_children():
		if child is MultiMeshInstance3D and child.multimesh != null:
			node = child
	ck(node != null and node.multimesh.instance_count == 500, "actual GPU multimesh 500")
	if node != null:
		ck(node.multimesh.custom_aabb.encloses(AABB(Vector3(-1.5, -1, -1.5), Vector3(99, 2, 79))), "actual custom AABB covers sector")
	ck(manager.set_instances(rows) and manager.metrics().updated_buckets == 0, "unchanged snapshot no uploads")
	rows.reverse()
	ck(manager.set_instances(rows) and manager.metrics().updated_buckets == 0, "input order stable")
	var invalid := rows.duplicate(true)
	invalid.append(rows[0])
	ck(not manager.set_instances(invalid) and manager.metrics().instances == 500, "duplicate rejected atomically")
	var distant: Dictionary = rows[0].duplicate()
	distant.id = "distant"
	distant.transform = Transform3D(Basis.IDENTITY, Vector3(500, 0, -500))
	rows.append(distant)
	ck(manager.set_instances(rows) and manager.metrics().buckets == 2 and manager.metrics().instances == 501, "separate positive/negative sector")
	var different: Dictionary = rows[1].duplicate()
	different.id = "different_lod"
	different.mesh_node = "BLD-000001_R2"
	rows.append(different)
	ck(manager.set_instances(rows) and manager.metrics().buckets == 3, "different LOD node is separate")
	var tinted: Dictionary = rows[2].duplicate()
	tinted.id = "different_material"
	tinted.material = StandardMaterial3D.new()
	rows.append(tinted)
	ck(manager.set_instances(rows) and manager.metrics().buckets == 4, "distinct material is separate")
	manager.group_limit = 2
	ck(not manager.set_instances(rows) and manager.metrics().buckets == 4, "group guard retains prior buffers")
	manager.group_limit = 10
	manager.triangle_limit = 100
	ck(not manager.set_instances(rows) and manager.metrics().instances == 503, "triangle guard retains prior buffers")
	manager.triangle_limit = 100000
	ck(manager.set_instances([distant]) and manager.metrics().buckets == 1 and manager.metrics().instances == 1, "stream eviction drops prior buffers")
	ck(manager.set_instances([distant]) and manager.metrics().updated_buckets == 0, "stable distant buffer")
	manager.clear_view()
	ck(manager.metrics().buckets == 0 and manager.metrics().active_triangles == 0, "clear zero live groups")
	await process_frame
	ck(manager.get_child_count() == 0, "prior bucket nodes freed")
	manager.queue_free()
	print("VIRTUAL_MULTIMESH_QA checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
