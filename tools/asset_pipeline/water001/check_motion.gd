extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var root=load("res://Water_Rotary_Motion_001.glb").instantiate()
    get_root().add_child(root)
    var player=root.find_child("AnimationPlayer",true,false)
    assert(player!=null)
    for pair in [["Animal_Lift_Decorative_Wheel","WTR-000006_moving_rotor"],["Wind_Pump_Decorative_Rotor","WTR-000007_moving_rotor"]]:
        var cap=root.find_child(pair[1],true,false)
        assert(cap!=null and player.has_animation(pair[0]))
        player.play(pair[0])
        player.seek(0,true)
        var start=cap.transform
        player.seek(.5,true)
        assert(not cap.transform.is_equal_approx(start))
        player.seek(player.get_animation(pair[0]).length,true)
        assert(cap.transform.is_equal_approx(start))
        print("ROTARY_OK ",pair[0]," ",player.get_animation(pair[0]).length)
    quit()
