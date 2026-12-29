extends SceneTree
var checks := 0
func check(b: bool, msg: String) -> void:
    checks+=1
    if not b:
        push_error(msg)
        quit(1)
        assert(b, msg)
func _init() -> void:
    var files=DirAccess.get_files_at("res://models")
    var n=0
    for file in files:
        if not file.ends_with(".glb"):
            continue
        var packed=load("res://models/"+file)
        check(packed is PackedScene,file+" load")
        var node=packed.instantiate()
        root.add_child(node)
        var meshes=node.find_children("*","MeshInstance3D",true,false)
        if node is MeshInstance3D:
            meshes.append(node)
        check(not meshes.is_empty(),file+" meshes")
        var bound=AABB()
        var first=true
        for m in meshes:
            check(m.mesh!=null,file+" mesh")
            if first:
                bound=m.transform*m.get_aabb()
                first=false
            else:
                bound=bound.merge(m.transform*m.get_aabb())
        check(bound.size.length()>0.01,file+" size")
        node.free()
        n+=1
    var expected = int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 30
    check(n==expected,"all tiers")
    print("PROP_GODOT_QA ",checks," checks; ",n," imported GLBs")
    quit()
