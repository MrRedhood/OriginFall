extends SceneTree
func _initialize():
    var found = {}
    var files = DirAccess.get_files_at("res://")
    for f in files:
        if not f.ends_with(".glb"):
            continue
        var packed = load("res://"+f) as PackedScene
        assert(packed != null)
        var root = packed.instantiate()
        for node in root.find_children("*","MeshInstance3D",true,false):
            var mesh = node.mesh
            var count=0
            for i in mesh.get_surface_count():
                var arr = mesh.surface_get_arrays(i)
                assert(not arr[Mesh.ARRAY_COLOR].is_empty())
                count+=arr[Mesh.ARRAY_INDEX].size()/3
            assert(not found.has(node.name))
            found[node.name]=count
        root.free()
    print(JSON.stringify(found))
    quit(0)
