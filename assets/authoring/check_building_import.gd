extends SceneTree
func _initialize() -> void:
    var args = OS.get_cmdline_user_args()
    if args.size() != 1:
        push_error("Pass GLB resource path after --")
        quit(1)
        return
    var packed = load(args[0])
    if packed == null or not packed is PackedScene:
        push_error("Not imported as a PackedScene")
        quit(1)
        return
    var scene = packed.instantiate()
    var names: Dictionary = {}
    var stack: Array[Node] = [scene]
    while not stack.is_empty():
        var node = stack.pop_back()
        if node is MeshInstance3D:
            var mesh = node.mesh
            if mesh == null or mesh.get_surface_count() != 1:
                push_error("Invalid mesh or multi-surface " + node.name)
                quit(2)
                return
            var arrays = mesh.surface_get_arrays(0)
            var ix = arrays[Mesh.ARRAY_INDEX]
            var v = arrays[Mesh.ARRAY_VERTEX]
            var triangles = (ix.size() if ix != null and ix.size() > 0 else v.size()) / 3
            names[str(node.name)] = triangles
        for child in node.get_children():
            stack.append(child)
    print("GODOT IMPORT: ", JSON.stringify(names))
    scene.free()
    quit(0 if names.size() == 60 else 3)
