extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var packed=load("res://Lighting_Primitive_Motion_001.glb")
    var root=packed.instantiate()
    get_root().add_child(root)
    var player=root.find_child("AnimationPlayer",true,false)
    assert(player != null)
    for pair in [["Branch_Torch_Flicker","LGT-000002_moving_flame"],["Clay_Lamp_Flicker","LGT-000013_moving_flame"]]:
        var node=root.find_child(pair[1],true,false)
        assert(node != null and player.has_animation(pair[0]))
        player.play(pair[0])
        player.seek(0,true)
        var start=node.transform
        player.seek(.25,true)
        assert(not node.transform.is_equal_approx(start))
        player.seek(player.get_animation(pair[0]).length,true)
        assert(node.transform.is_equal_approx(start))
        print("FLICKER_OK ",pair[0]," length=",player.get_animation(pair[0]).length)
    quit()
