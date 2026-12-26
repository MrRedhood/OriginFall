extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var root=load("res://Infrastructure_Crossing_Motion_003.glb").instantiate()
    get_root().add_child(root)
    var player=root.find_child("AnimationPlayer",true,false)
    assert(player!=null)
    var title="Crossing_Arm_Visual_Rise_Return"
    var arm=root.find_child("INF-000045_arm_visual",true,false)
    assert(arm!=null and player.has_animation(title))
    player.play(title)
    player.seek(0,true)
    var a=arm.transform
    player.seek(0.8,true)
    assert(not arm.transform.is_equal_approx(a))
    player.seek(player.get_animation(title).length,true)
    assert(arm.transform.is_equal_approx(a))
    print("MOTION_OK ",title," ",player.get_animation(title).length)
    quit()
