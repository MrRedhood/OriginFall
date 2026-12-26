extends SceneTree
func _initialize() -> void:
    var args = OS.get_cmdline_user_args()
    if args.size() != 1:
        quit(1)
        return
    var packed = load(args[0])
    if not packed is PackedScene:
        quit(2)
        return
    var scene = packed.instantiate()
    root.add_child.call_deferred(scene)
    call_deferred("_verify", scene)
func _verify(scene: Node) -> void:
    var stack: Array[Node] = [scene]
    var report: Dictionary = {}
    var meshes: Dictionary = {}
    while not stack.is_empty():
        var node = stack.pop_back()
        if node is MeshInstance3D:
            var total = 0
            for i in range(node.mesh.get_surface_count()):
                var a = node.mesh.surface_get_arrays(i)
                var idx = a[Mesh.ARRAY_INDEX]
                total += int((idx.size() if idx != null and idx.size() > 0 else a[Mesh.ARRAY_VERTEX].size()) / 3)
            meshes[str(node.name)] = total
        if node is AnimationPlayer:
            for name in node.get_animation_list():
                if name == "RESET":
                    continue
                var animation = node.get_animation(name)
                if animation.length < 1.0 or animation.get_track_count() < 1:
                    quit(3)
                    return
                var changed = false
                for i in range(animation.get_track_count()):
                    if animation.track_get_key_count(i) < 2:
                        continue
                    var a = animation.track_get_key_value(i, 0)
                    for k in range(1, animation.track_get_key_count(i)):
                        if animation.track_get_key_value(i, k) != a:
                            changed = true
                if not changed:
                    quit(4)
                    return
                node.play(name)
                node.seek(0.0, true)
                var root_node = node.get_node(node.root_node)
                var path = animation.track_get_path(0)
                var target = root_node.get_node_or_null(NodePath(str(path).get_slice(":", 0)))
                if not target is Node3D:
                    push_error("Invalid motion track target: " + str(path))
                    quit(5)
                    return
                var t0 = target.transform
                node.seek(animation.length * 0.25, true)
                if target.transform.is_equal_approx(t0):
                    push_error("Imported animation playback did not change target transform")
                    quit(6)
                    return
                report[str(name)] = {"length_seconds": animation.length, "tracks": animation.get_track_count(), "target": str(target.name), "playback_changes_transform": true}
        for child in node.get_children():
            stack.append(child)
    print("HOUSEHOLD_MOTION_IMPORT: ", JSON.stringify(report))
    print("HOUSEHOLD_MOTION_MESHES: ", JSON.stringify(meshes))
    scene.queue_free()
    quit(0 if report.size() == 3 and meshes.size() == 6 and meshes.get("HUT-000039_animated_base",0)+meshes.get("HUT-000039_moving_handle",0)==496 and meshes.get("HUT-000060_animated_base",0)+meshes.get("HUT-000060_moving_handle",0)==308 and meshes.get("HUT-000076_animated_base",0)+meshes.get("HUT-000076_moving_rotor",0)==326 else 7)
