extends SceneTree
var checks := 0
var failures := 0
func check(v:bool,msg:String)->void:
    checks+=1
    if not v:
        failures+=1
        push_error(msg)
func _initialize()->void:
    call_deferred("run")
func run()->void:
    var expected={"PRS-000122":Vector3(1.05208188,.41864401,1.01188758),"PRS-000129":Vector3(1.13639861,.39999999,1.00538647),"PRS-000130":Vector3(.83796322,.42252787,.76567611),"PRS-000131":Vector3(.98946965,.21658599,.63114464)}
    var caps={"R0":9000,"R1":3000,"R2":1200}
    for id in expected:
        var last_tri=1000000
        for tier in ["R0","R1","R2"]:
            var path="res://models/"+id+"_FP_GEO_"+tier+".glb"
            var doc=GLTFDocument.new();var state=GLTFState.new()
            var code=doc.append_from_file(path,state)
            check(code==OK,id+tier+" valid GLTF")
            if code!=OK:continue
            var scene=doc.generate_scene(state)
            check(scene!=null,id+tier+" generated")
            if scene==null:continue
            root.add_child(scene)
            check(scene.find_children("*","Skeleton3D",true,false).is_empty(),id+tier+" no invented skeletal rig")
            check(scene.find_children("*","AnimationPlayer",true,false).is_empty(),id+tier+" no invented action")
            var meshes=scene.find_children("*","MeshInstance3D",true,false)
            if scene is MeshInstance3D:meshes.append(scene)
            check(meshes.size()==1,id+tier+" one batched stock mesh")
            var tri=0;var normals=0;var rough=0;var bound=AABB();var first=true
            for m in meshes:
                check(m.mesh is ArrayMesh,id+tier+" valid actual mesh")
                for i in range(m.mesh.get_surface_count()):
                    var a=m.mesh.surface_get_arrays(i)
                    check(a[Mesh.ARRAY_INDEX].size()%3==0,id+tier+" triangles")
                    tri+=int(a[Mesh.ARRAY_INDEX].size()/3)
                    for vertex in a[Mesh.ARRAY_VERTEX]:
                        var point=m.global_transform*vertex
                        if first:
                            bound=AABB(point,Vector3.ZERO);first=false
                        else:bound=bound.expand(point)
                    var mat=m.mesh.surface_get_material(i)
                    check(mat is BaseMaterial3D,id+tier+" material")
                    if mat is BaseMaterial3D:
                        if mat.normal_enabled and mat.normal_texture!=null:normals+=1
                        if mat.roughness_texture!=null:rough+=1
                        check(mat.metallic<.01,id+tier+" nonmetallic mineral")
            check(tri>0 and tri<last_tri and tri<=caps[tier],id+tier+" bounded decreasing geometry")
            check(abs(bound.position.y)<.002,id+tier+" ground")
            check(abs(bound.position.x+bound.end.x)<.003 and abs(bound.position.z+bound.end.z)<.003,id+tier+" centered")
            check((bound.size-expected[id]).abs().length()<.005,id+tier+" original bounds")
            check(normals==1 and rough==1,id+tier+" actual PBR maps")
            last_tri=tri
            print(id," ",tier," triangles=",tri," mesh_groups=",meshes.size())
            scene.free()
    print("GEO_GODOT_QA ",checks," checks failures=",failures)
    quit(0 if failures==0 else 1)
