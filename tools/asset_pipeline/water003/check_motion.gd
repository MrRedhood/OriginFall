extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var root=load("res://Water_Irrigation_Motion_003.glb").instantiate()
    get_root().add_child(root)
    var player=root.find_child("AnimationPlayer",true,false)
    assert(player!=null)
    for pair in [["Paddle_Wheel_Decorative_Rotation","WTR-000070_moving_visual"],["Inclined_Ribbon_Decorative_Spin","WTR-000072_moving_visual"],["Lock_Gate_Visual_Swing","WTR-000084_moving_visual"],["Sluice_Panel_Visual_Lift","WTR-000085_moving_visual"]]:
        var cap=root.find_child(pair[1],true,false)
        assert(cap!=null and player.has_animation(pair[0]))
        player.play(pair[0])
        player.seek(0,true)
        var start=cap.transform
        player.seek(.5,true)
        assert(not cap.transform.is_equal_approx(start))
        player.seek(player.get_animation(pair[0]).length,true)
        assert(cap.transform.is_equal_approx(start))
        print("MOTION_OK ",pair[0]," ",player.get_animation(pair[0]).length)
    quit()
