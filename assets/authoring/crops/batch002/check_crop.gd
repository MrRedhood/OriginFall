extends SceneTree
func _initialize() -> void:
    var args = OS.get_cmdline_user_args()
    if args.size() != 1:
        quit(1)
        return
    var packed = load(args[0])
    if not packed is PackedScene:
        push_error("GLB did not import.")
        quit(2)
        return
    var root = packed.instantiate()
    var stack: Array[Node] = [root]
    var manifest: Dictionary = {}
    while not stack.is_empty():
        var node = stack.pop_back()
        if node is MeshInstance3D:
            var mesh = node.mesh
            var triangles: int = 0
            var masked: int = 0
            var unlit: int = 0
            var emission: int = 0
            if mesh == null or mesh.get_surface_count() < 1 or mesh.get_surface_count() > 2:
                quit(3)
                return
            for s in range(mesh.get_surface_count()):
                var a = mesh.surface_get_arrays(s)
                var idx = a[Mesh.ARRAY_INDEX]
                var vertices = a[Mesh.ARRAY_VERTEX]
                triangles += int((idx.size() if idx != null and idx.size() > 0 else vertices.size()) / 3)
                var mat = mesh.surface_get_material(s)
                if mat is StandardMaterial3D and mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
                    masked += 1
                if mat is StandardMaterial3D and mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
                    unlit += 1
                if mat is StandardMaterial3D and mat.emission_enabled:
                    emission += 1
            manifest[str(node.name)] = {"triangles": triangles, "surfaces": mesh.get_surface_count(), "masked": masked, "unlit": unlit, "emission": emission}
        for child in node.get_children():
            stack.append(child)
    print("FLORA_IMPORT: ",JSON.stringify(manifest))
    root.free()
    quit(0 if manifest.size() == 108 else 4)
