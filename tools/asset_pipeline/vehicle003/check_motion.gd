extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var root=load("res://Vehicles_Wagons_Rivercraft_Motion_003.glb").instantiate()
    get_root().add_child(root)
    var player=root.find_child("AnimationPlayer",true,false)
    assert(player!=null)
    for pair in [["VEH-000021",4],["VEH-000022",4],["VEH-000023",2],["VEH-000024",4],["VEH-000025",4],["VEH-000026",0],["VEH-000027",0],["VEH-000028",0],["VEH-000029",0],["VEH-000030",0]]:
        var aid=pair[0]
        var title=aid+("_Visual_Roll" if pair[1]>0 else "_Visual_Rock")
        assert(player.has_animation(title))
        var nodes=[]
        if pair[1]==0:
            nodes.append(root.find_child(aid+"_motion_root",true,false))
        else:
            for j in range(pair[1]):
                nodes.append(root.find_child(aid+"_wheel_visual_"+str(j+1),true,false))
        player.play(title)
        player.seek(0,true)
        var starts=[]
        for w in nodes:
            assert(w!=null)
            starts.append(w.transform)
        player.seek(0.5,true)
        for j in range(nodes.size()):
            assert(not nodes[j].transform.is_equal_approx(starts[j]))
        player.seek(player.get_animation(title).length,true)
        for j in range(nodes.size()):
            assert(nodes[j].transform.is_equal_approx(starts[j]))
        print("MOTION_OK ",aid," ",pair[1]," ",player.get_animation(title).length)
    quit()
