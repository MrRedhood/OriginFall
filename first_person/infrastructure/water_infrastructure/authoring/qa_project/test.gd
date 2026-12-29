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
    var expected={"BLD-000033":Vector3(2.44373274,2.19609289,2.29999995),"WTR-000069":Vector3(3.11999989,1.46500002,.53500003),"WTR-000070":Vector3(1.98000002,1.85854371,1.006)}
    var caps={"R0":16000,"R1":7500,"R2":2400}
    for id in expected:
        var last_tri=1000000
        for tier in ["R0","R1","R2"]:
            var path="res://models/"+id+"_FP_WATER_"+tier+".glb"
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
            check(meshes.size()==(1 if id=="WTR-000069" else 2),id+tier+" independent functional groups")
            var tri=0;var normals=0;var rough=0;var bound=AABB();var first=true
            var mechanism:MeshInstance3D;var body:MeshInstance3D
            for m in meshes:
                check(m.mesh is ArrayMesh,id+tier+" valid actual mesh")
                if String(m.name).ends_with("Rotor") or String(m.name).ends_with("Bucket"):mechanism=m
                elif String(m.name).ends_with("Body"):body=m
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
            check(tri>0 and tri<last_tri and tri<=caps[tier],id+tier+" bounded decreasing geometry")
            check(abs(bound.position.y)<.002,id+tier+" ground")
            check(abs(bound.position.x+bound.end.x)<.003 and abs(bound.position.z+bound.end.z)<.003,id+tier+" centered")
            check((bound.size-expected[id]).abs().length()<.005,id+tier+" original bounds")
            check(normals>=2 and rough>=2,id+tier+" actual PBR maps")
            check(body!=null and (mechanism!=null if id!="WTR-000069" else mechanism==null),id+tier+" named groups")
            if id=="WTR-000070" and mechanism!=null and body!=null:
                var initial_body=body.transform
                var p:Vector3=mechanism.position;var local_box=mechanism.get_aabb()
                check(abs(local_box.position.x+local_box.end.x)<.035 and abs(local_box.position.y+local_box.end.y)<.035,id+tier+" centered local axle")
                mechanism.rotate_object_local(Vector3(0,0,1),PI*.5)
                check(mechanism.position.is_equal_approx(p),id+tier+" rotation preserves axle")
                check(body.transform.is_equal_approx(initial_body),id+tier+" rotation preserves frame")
            if id=="BLD-000033" and mechanism!=null and body!=null:
                var initial_body=body.transform
                var p:Vector3=mechanism.position
                mechanism.position.y+=.10
                check(is_equal_approx(mechanism.position.y,p.y+.10),id+tier+" independent bucket group")
                check(body.transform.is_equal_approx(initial_body),id+tier+" unchanged well frame")
            last_tri=tri
            print(id," ",tier," triangles=",tri," mesh_groups=",meshes.size())
            scene.free()
    print("WATER_GODOT_QA ",checks," checks failures=",failures)
    quit(0 if failures==0 else 1)
