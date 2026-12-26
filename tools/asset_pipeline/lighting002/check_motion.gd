extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var packed=load("res://Lighting_Classical_Motion_002.glb")
    var root=packed.instantiate()
    get_root().add_child(root)
    var player=root.find_child("AnimationPlayer",true,false)
    assert(player != null)
    for pair in [["Hanging_Pottery_Flicker","LGT-000015_moving_flame"],["Temple_Urn_Flicker","LGT-000021_moving_flame"],["Tripod_Lamp_Flicker","LGT-000022_moving_flame"]]:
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
