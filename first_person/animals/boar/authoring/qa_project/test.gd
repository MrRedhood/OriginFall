extends SceneTree
var checks := 0
var fails := 0
var expected := ["idle","walk","trot","run","forage_step","alert","drink","charge","rest","rise","root_dig","root_soil","tusk_display","hurt","death"]
func verify(ok: bool, msg: String) -> void:
    checks+=1
    if not ok:
        fails+=1
        push_error(msg)
func _initialize() -> void:
    call_deferred("run")
func run() -> void:
    for tier in ["R0","R1","R2"]:
        var doc=GLTFDocument.new()
        var state=GLTFState.new()
        var path="res://models/FAU-000029_FP_"+tier+".glb"
        var err=doc.append_from_file(path,state)
        verify(err==OK,tier+" import")
        if err!=OK: continue
        var n=doc.generate_scene(state)
        verify(n!=null,tier+" generate")
        if n==null: continue
        root.add_child(n)
        var skeletons=n.find_children("*","Skeleton3D",true,false)
        var players=n.find_children("*","AnimationPlayer",true,false)
        var meshes=n.find_children("*","MeshInstance3D",true,false)
        verify(skeletons.size()==1,tier+" skeleton count")
        verify(players.size()==1,tier+" player count")
        var expected_meshes=1 if tier=="R2" else 2
        verify(meshes.size()==expected_meshes,tier+" body and bounded mane meshes")
        if skeletons.size()!=1 or players.size()!=1 or meshes.size()!=expected_meshes: n.free();continue
        var sk: Skeleton3D=skeletons[0]
        var player: AnimationPlayer=players[0]
        verify(sk.get_bone_count()==25,tier+" bone count")
        verify(meshes.all(func(m):return m.skin!=null),tier+" skin")
        verify(player.get_animation_list().size()==15,tier+" clip count")
        for clip in expected:
            verify(player.has_animation(clip),tier+" "+clip+" exists")
            if not player.has_animation(clip):continue
            var a=player.get_animation(clip)
            verify(a.length>0.05,tier+" "+clip+" duration")
            player.play(clip);player.seek(0,true);player.advance(0)
            var before: Array[Transform3D]=[]
            for b in range(sk.get_bone_count()):before.append(sk.get_bone_pose(b))
            # sample several interior times, including symmetrical walk phases
            var moved=false
            for fraction in [0.21,0.46,0.68,0.89]:
                player.seek(a.length*fraction,true);player.advance(0)
                for b in range(sk.get_bone_count()):
                    var after=sk.get_bone_pose(b)
                    if not after.is_equal_approx(before[b]):moved=true
            verify(moved,tier+" "+clip+" actual skeletal motion")
        n.free()
    print("BOAR_FP_GODOT_QA checks=",checks," failures=",fails)
    quit(0 if fails==0 else 1)
