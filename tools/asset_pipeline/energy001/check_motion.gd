extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var root=load("res://Energy_Exterior_Motion_001.glb").instantiate()
    get_root().add_child(root)
    var player=root.find_child("AnimationPlayer",true,false)
    assert(player!=null)
    for pair in [["Treadwheel_Visual_Rotation","ENG-000009_moving_visual"],["Wind_Rotor_Visual_Rotation","ENG-000024_moving_visual"],["Tidal_Rotor_Visual_Rotation","ENG-000031_moving_visual"]]:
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
