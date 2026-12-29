extends SceneTree
var checks: int = 0
var fails: int = 0
var STEP: float = 0.25
func ensure_ok(ok: bool, message: String) -> void:
	checks += 1
	if not ok: fails += 1; push_error(message)
func _initialize() -> void: call_deferred("run")
func vector_godot(v: Array) -> Vector3: return Vector3(float(v[0]), float(v[2]), -float(v[1]))
func size_godot(v: Array) -> Vector3: return Vector3(float(v[0]),float(v[2]),float(v[1]))
func find_mesh(n: Node) -> Array[Node]:
	var res: Array[Node] = []
	if n is MeshInstance3D: res.append(n)
	for c in n.get_children(): res.append_array(find_mesh(c))
	return res
func run() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	var meta = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("facility_metadata.json")))
	ensure_ok(meta is Dictionary,"metadata parse")
	ensure_ok((String(meta.parent_visual_id).begins_with("PBL-") or String(meta.parent_visual_id).begins_with("BLD-")),"parent id")
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	var err:=doc.append_from_file(dir.path_join(String(meta.first_person_variant_id)+".glb"),state)
	ensure_ok(err==OK,"real GLB load")
	if err!=OK: quit(1);return
	var building=doc.generate_scene(state)
	ensure_ok(building!=null,"generated scene")
	if building==null:quit(1);return
	root.add_child(building)
	var meshes:=find_mesh(building)
	ensure_ok(meshes.size()>8,"zone/material mesh batches")
	ensure_ok(meshes.size()<200,"bounded total batches")
	var world:=Node3D.new();root.add_child(world)
	for data in meta.collision_aabbs:
		var body:=StaticBody3D.new()
		body.name=String(data.name).validate_node_name()
		body.position=vector_godot(data.center)
		var shape:=BoxShape3D.new();shape.size=size_godot(data.size)
		ensure_ok(shape.size.x>0 and shape.size.y>0 and shape.size.z>0,"positive box")
		var collider:=CollisionShape3D.new();collider.shape=shape
		body.add_child(collider);world.add_child(body)
	await physics_frame
	await physics_frame
	var space:=world.get_world_3d().direct_space_state
	var cap:=CapsuleShape3D.new();cap.radius=.24;cap.height=1.55
	var query:=PhysicsShapeQueryParameters3D.new();query.shape=cap;query.collide_with_bodies=true;query.collide_with_areas=false
	# Actual capsule-center samples across the exterior entry opening.
	for step_i in range(8):
		var outside_y:float = float(meta.entry_m[1])-1.4+step_i*.2
		query.transform=Transform3D(Basis.IDENTITY,Vector3(float(meta.entry_m[0]),.92,-outside_y))
		ensure_ok(space.intersect_shape(query,1).is_empty(),"continuous front entrance capsule sample "+str(step_i))
	ensure_ok(meta.portals.size()>=1,"actual entry portal metadata")
	var free: Dictionary={}
	# Actual physics overlap checks across the small navigable ground bounds.
	var bounds:Array = meta.walkable_bounds_xy
	for ix in range(ceili(float(bounds[0])/STEP), floori(float(bounds[1])/STEP)+1):
		for iy in range(ceili(float(bounds[2])/STEP), floori(float(bounds[3])/STEP)+1):
			var p:=Vector2i(ix,iy)
			query.transform=Transform3D(Basis.IDENTITY,Vector3(ix*STEP,.92,-iy*STEP))
			free[p]=space.intersect_shape(query,1).is_empty()
	var start:=Vector2i(roundi(float(meta.entry_m[0])/STEP),roundi(float(meta.entry_m[1])/STEP))
	ensure_ok(bool(free.get(start,false)),"entry capsule clear")
	var seen: Dictionary={start:true};var queue: Array[Vector2i]=[start];var head:=0
	while head<queue.size():
		var p:Vector2i=queue[head];head+=1
		for delta in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var t:Vector2i=p+delta
			if free.get(t,false) and not seen.has(t): seen[t]=true;queue.append(t)
	for room in meta.rooms:
		var p:Array=meta.rooms[room]
		var target:=Vector2i(roundi(float(p[0])/STEP),roundi(float(p[1])/STEP))
		ensure_ok(seen.has(target),"reachable "+String(room))
	ensure_ok(meta.accessible_floors==[0.0],"only ground floor advertised")
	print("FACILITY_GODOT_QA id=%s meshes=%d boxes=%d reachable_grid=%d rooms=%d checks=%d failures=%d" % [meta.first_person_variant_id,meshes.size(),meta.collision_aabbs.size(),seen.size(),meta.rooms.size(),checks,fails])
	quit(0 if fails==0 else 1)
