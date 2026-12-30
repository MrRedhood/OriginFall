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
    var expected={"BLD-000021":Vector3(1.96,2.024642,1.75),"BLD-000118":Vector3(4.4788084,3.2045081,4.4793711),"HUT-000101":Vector3(.6754671,.8842369,.649175),"VEH-000004":Vector3(1.86,.42,.685)}
    var caps={"R0":22000,"R1":10000,"R2":3200}
    for id in expected:
        var last_tri=1000000
        for tier in ["R0","R1","R2"]:
            var path="res://models/"+id+"_FP_STORAGE_"+tier+".glb"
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
            check(meshes.size()==1,id+tier+" one batched exterior mesh")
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
                        check(mat.metallic>=0 and mat.metallic<=1,id+tier+" valid material metalness")
            check(tri>0 and tri<last_tri and tri<=caps[tier],id+tier+" bounded decreasing geometry")
            check(abs(bound.position.y)<.002,id+tier+" ground")
            check(abs(bound.position.x+bound.end.x)<.003 and abs(bound.position.z+bound.end.z)<.003,id+tier+" centered")
            check((bound.size-expected[id]).abs().length()<.005,id+tier+" original bounds")
            check(normals>=2 and rough>=2,id+tier+" actual PBR maps")
            last_tri=tri
            print(id," ",tier," triangles=",tri," mesh_groups=",meshes.size())
            scene.free()
    print("STORAGE_GODOT_QA ",checks," checks failures=",failures)
    quit(0 if failures==0 else 1)
