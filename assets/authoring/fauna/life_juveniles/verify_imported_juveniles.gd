extends SceneTree
func _initialize() -> void:
    call_deferred("_verify")
func _verify() -> void:
    var failures: int = 0
    var args = OS.get_cmdline_user_args()
    if args.size() != 1:
        push_error("Expected juvenile verification spec")
        quit(1)
        return
    var spec = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
    for entry in spec:
        var scene_resource = load("res://fauna/" + str(entry.file))
        if not scene_resource is PackedScene:
            push_error("Missing imported scene " + str(entry.id))
            failures += 1
            continue
        var scene = scene_resource.instantiate()
        root.add_child(scene)
        var stack: Array[Node] = [scene]
        var meshes: Dictionary = {}
        var skeleton: Skeleton3D
        var player: AnimationPlayer
        while not stack.is_empty():
            var n = stack.pop_back()
            if n is MeshInstance3D:
                if n.skin == null or n.mesh.get_surface_count() != 1:
                    push_error("Missing skin/material " + str(n.name)); failures += 1
                else:
                    var arrays = n.mesh.surface_get_arrays(0)
                    meshes[str(n.name)] = int(arrays[Mesh.ARRAY_INDEX].size() / 3)
            if n is Skeleton3D: skeleton=n
            if n is AnimationPlayer: player=n
            for c in n.get_children(): stack.append(c)
        if not is_instance_valid(skeleton) or not is_instance_valid(player):
            push_error("Missing imported skeleton/player " + str(entry.id)); failures += 1
            scene.free(); continue
        if skeleton.get_bone_count() != int(entry.bone_count) or meshes.size()!=2:
            push_error("Bone/LOD count mismatch " + str(entry.id)); failures+=1
        for lod in entry.lods:
            if not meshes.has(str(lod.node)) or int(meshes.get(str(lod.node),-1))!=int(lod.triangles):
                push_error("LOD node/triangle mismatch " + str(lod.node)); failures+=1
        for bone_name in entry.bone_names:
            if skeleton.find_bone(str(bone_name))<0:
                push_error("Missing compatible bone " + str(bone_name)); failures+=1
        var verified_clips: Array[String] = []
        for clip in entry.clips:
            if not player.has_animation(str(clip)):
                push_error("Missing clip "+str(entry.id)+" "+str(clip)); failures+=1; continue
            player.play(str(clip))
            player.seek(0.0,true);player.advance(0.0)
            var initial: Array[Quaternion] = []
            for b in range(skeleton.get_bone_count()): initial.append(skeleton.get_bone_pose_rotation(b))
            var animation=player.get_animation(str(clip))
            player.seek(animation.length*.34,true);player.advance(0.0)
            var moving:int=0
            for b in range(skeleton.get_bone_count()):
                if not initial[b].is_equal_approx(skeleton.get_bone_pose_rotation(b)):moving+=1
            if moving==0:
                push_error("No real pose motion "+str(entry.id)+" "+str(clip));failures+=1
            else:verified_clips.append(str(clip))
        print("JUVENILE_GODOT_PASS ",str(entry.id)," ",JSON.stringify(meshes)," bones ",skeleton.get_bone_count()," clips ",JSON.stringify(verified_clips))
        scene.free()
    quit(1 if failures else 0)

