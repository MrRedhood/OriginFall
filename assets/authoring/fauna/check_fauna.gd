extends SceneTree
func _initialize() -> void:
    var args = OS.get_cmdline_user_args()
    var p = load(args[0]) if args.size() == 1 else null
    if not p is PackedScene:
        push_error("Cannot load packed fauna scene")
        quit(1)
        return
    var scene = p.instantiate()
    root.add_child.call_deferred(scene)
    call_deferred("_verify", scene)
func _verify(scene: Node) -> void:
    var nodes: Array[Node] = [scene]
    var meshes: Dictionary = {}
    var skeleton: Skeleton3D
    var player: AnimationPlayer
    while not nodes.is_empty():
        var n = nodes.pop_back()
        if n is MeshInstance3D:
            var m = n.mesh
            var arr = m.surface_get_arrays(0)
            var idx = arr[Mesh.ARRAY_INDEX]
            meshes[str(n.name)] = int(idx.size() / 3)
            if m.get_surface_count() != 1 or n.skin == null:
                push_error("Malformed skinned mesh: " + str(n.name))
                quit(2)
                return
        if n is Skeleton3D:
            skeleton = n
        if n is AnimationPlayer:
            player = n
        for c in n.get_children():
            nodes.append(c)
    if not is_instance_valid(skeleton) or not is_instance_valid(player):
        push_error("Missing animation player or armature")
        quit(3)
        return
    var expected = ["idle","walk","fast_walk","feed","drink","alert","flee","threat","defensive_swing","hurt","standing_rest","social_touch","courtship","calf_guard","death"]
    for clip in expected:
        if not player.has_animation(clip):
            push_error("Missing clip " + clip)
            quit(4)
            return
        player.play(clip)
        player.seek(0.0, true)
        player.advance(0.0)
        var before: Dictionary = {}
        for i in range(skeleton.get_bone_count()):
            before[i] = skeleton.get_bone_pose_rotation(i)
        var anim = player.get_animation(clip)
        player.seek(anim.length * 0.34, true)
        player.advance(0.0)
        var moved = 0
        for i in range(skeleton.get_bone_count()):
            if not before[i].is_equal_approx(skeleton.get_bone_pose_rotation(i)):
                moved += 1
        if moved == 0:
            push_error("No bone motion in " + clip)
            quit(5)
            return
        print("CLIP_MOTION ", clip, " ", moved, " ", anim.length)
    print("FAUNA_IMPORT_OK ", JSON.stringify(meshes), " bones ", skeleton.get_bone_count(), " clips ", expected.size())
    scene.queue_free()
    quit(0)
