extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var root=load("res://Infrastructure_Bridge_Motion_002.glb").instantiate()
    get_root().add_child(root)
    var player=root.find_child("AnimationPlayer",true,false)
    assert(player!=null)
    var title="Bascule_Exterior_Visual_Open_Close"
    assert(player.has_animation(title))
    var south=root.find_child("INF-000033_south_visual",true,false)
    var north=root.find_child("INF-000033_north_visual",true,false)
    assert(south!=null and north!=null)
    player.play(title)
    player.seek(0,true)
    var a=south.transform
    var b=north.transform
    player.seek(0.8,true)
    assert(not south.transform.is_equal_approx(a) and not north.transform.is_equal_approx(b))
    player.seek(player.get_animation(title).length,true)
    assert(south.transform.is_equal_approx(a) and north.transform.is_equal_approx(b))
    print("MOTION_OK BOTH LEAVES ",title," ",player.get_animation(title).length)
    quit()
