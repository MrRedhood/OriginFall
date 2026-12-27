extends SceneTree
func _initialize():
    var packed = load("res://Priority_Fictional_Grazers_001.glb") as PackedScene
    assert(packed != null)
    var root = packed.instantiate()
    var found = {}
    var skins = 0
    for node in root.find_children("*", "MeshInstance3D", true, false):
        var mesh = node.mesh
        var count = 0
        for i in mesh.get_surface_count():
            var a = mesh.surface_get_arrays(i)
            count += a[Mesh.ARRAY_INDEX].size()/3
            assert(not a[Mesh.ARRAY_COLOR].is_empty())
        found[node.name] = count
        if node.skin != null:
            skins += 1
    var skeletons = root.find_children("*", "Skeleton3D", true, false)
    var clips = {}
    for player in root.find_children("*", "AnimationPlayer", true, false):
        for n in player.get_animation_list():
            if n != "RESET":
                var a = player.get_animation(n)
                clips[n] = a.get_track_count()
    print(JSON.stringify({"meshes":found,"skins":skins,"skeletons":skeletons.size(),"clips":clips}))
    assert(found.size()==24 and skins==8 and skeletons.size()==8 and clips.size()==24)
    root.free()
    quit(0)
