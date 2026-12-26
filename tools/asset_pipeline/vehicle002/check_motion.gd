extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var root=load("res://Vehicles_Cycles_AnimalDrawn_Motion_002.glb").instantiate()
    get_root().add_child(root)
    var player=root.find_child("AnimationPlayer",true,false)
    assert(player!=null)
    for pair in [["VEH-000011",2],["VEH-000012",2],["VEH-000013",2],["VEH-000014",2],["VEH-000015",3],["VEH-000016",3],["VEH-000017",3],["VEH-000020",2]]:
        var aid=pair[0]
        var title=aid+"_Visual_Roll"
        assert(player.has_animation(title))
        var wheels=[]
        for j in range(pair[1]):
            var w=root.find_child(aid+"_wheel_visual_"+str(j+1),true,false)
            assert(w!=null)
            wheels.append(w)
        player.play(title)
        player.seek(0,true)
        var starts=[]
        for w in wheels:
            starts.append(w.transform)
        player.seek(0.5,true)
        for j in range(wheels.size()):
            assert(not wheels[j].transform.is_equal_approx(starts[j]))
        player.seek(player.get_animation(title).length,true)
        for j in range(wheels.size()):
            assert(wheels[j].transform.is_equal_approx(starts[j]))
        print("MOTION_OK ",aid," ",pair[1]," ",player.get_animation(title).length)
    quit()
