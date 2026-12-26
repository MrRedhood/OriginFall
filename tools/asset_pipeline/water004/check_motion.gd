extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var root=load("res://Water_Flood_Service_Motion_004.glb").instantiate()
    get_root().add_child(root)
    var player=root.find_child("AnimationPlayer",true,false)
    assert(player!=null)
    for pair in [["Spillway_Surface_Visual","WTR-000126_moving_visual"],["Tidal_Barrier_Visual_Swing","WTR-000131_moving_visual"],["Monitoring_Vane_Decorative_Rotation","WTR-000136_moving_visual"]]:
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
