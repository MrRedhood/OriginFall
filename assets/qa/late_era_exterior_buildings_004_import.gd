extends SceneTree
func _initialize():
    var packed = load("res://pack.glb") as PackedScene
    if packed == null:
        quit(1)
        return
    var root = packed.instantiate()
    var found = {}
    for node in root.find_children("*", "MeshInstance3D", true, false):
        var mesh = node.mesh
        var count = 0
        assert(mesh.get_surface_count() == 1)
        assert(node.transform.origin.is_equal_approx(Vector3.ZERO))
        for i in mesh.get_surface_count():
            var a = mesh.surface_get_arrays(i)
            count += a[Mesh.ARRAY_INDEX].size() / 3
            assert(not a[Mesh.ARRAY_COLOR].is_empty())
            assert(not a[Mesh.ARRAY_TEX_UV].is_empty())
            var mat = mesh.surface_get_material(i) as BaseMaterial3D
            assert(mat != null)
            assert(mat.vertex_color_use_as_albedo)
            assert(mat.albedo_texture != null)
            assert(mat.albedo_texture.get_width() == 512 and mat.albedo_texture.get_height() == 512)
        # Prove each mesh can be instantiated and placed independently.
        var placed = MeshInstance3D.new()
        placed.mesh = mesh
        placed.position = Vector3(100,0,100)
        assert(placed.position == Vector3(100,0,100) and node.position == Vector3.ZERO)
        placed.free()
        found[node.name] = count
    assert(found.size() == 24)
    print(JSON.stringify(found))
    root.free()
    quit(0)
