extends SceneTree
func _initialize():
    var packed = load("res://Priority_Resources_Habitats_009.glb") as PackedScene
    if packed == null:
        quit(1)
        return
    var root = packed.instantiate()
    var found = {}
    for node in root.find_children("*", "MeshInstance3D", true, false):
        var mesh = node.mesh
        var count = 0
        for i in mesh.get_surface_count():
            var a = mesh.surface_get_arrays(i)
            count += a[Mesh.ARRAY_INDEX].size() / 3
            if a[Mesh.ARRAY_COLOR].is_empty():
                printerr("Missing colors")
                quit(2)
                return
        found[node.name] = count
    print(JSON.stringify(found))
    assert(found.size()==21)
    root.free()
    quit(0)
