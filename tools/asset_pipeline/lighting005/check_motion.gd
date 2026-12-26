extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var root=load("res://Lighting_Exterior_Motion_005.glb").instantiate()
    get_root().add_child(root)
    var player=root.find_child("AnimationPlayer",true,false)
    var cap=root.find_child("LGT-000079_moving_cap",true,false)
    assert(player!=null and cap!=null and player.has_animation("Factory_Indicator_Decorative_Rotation"))
    player.play("Factory_Indicator_Decorative_Rotation")
    player.seek(0,true)
    var start=cap.transform
    player.seek(.5,true)
    assert(not cap.transform.is_equal_approx(start))
    player.seek(player.get_animation("Factory_Indicator_Decorative_Rotation").length,true)
    assert(cap.transform.is_equal_approx(start))
    print("ROTATION_OK ", player.get_animation("Factory_Indicator_Decorative_Rotation").length)
    quit()
