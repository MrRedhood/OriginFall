extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var root=load("res://Lighting_Future_Motion_006.glb").instantiate()
    get_root().add_child(root)
    var player=root.find_child("AnimationPlayer",true,false)
    var cap=root.find_child("LGT-000099_moving_cap",true,false)
    assert(player!=null and cap!=null and player.has_animation("Rescue_Searchlight_Decorative_Tilt"))
    player.play("Rescue_Searchlight_Decorative_Tilt")
    player.seek(0,true)
    var start=cap.transform
    player.seek(.5,true)
    assert(not cap.transform.is_equal_approx(start))
    player.seek(player.get_animation("Rescue_Searchlight_Decorative_Tilt").length,true)
    assert(cap.transform.is_equal_approx(start))
    print("TILT_OK ", player.get_animation("Rescue_Searchlight_Decorative_Tilt").length)
    quit()
