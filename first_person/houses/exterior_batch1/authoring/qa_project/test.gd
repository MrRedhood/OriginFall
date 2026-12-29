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
    var expected={"BLD-001301":Vector3(8.845,4.48,8.385),"BLD-001351":Vector3(5.89,6.64,6.35),"BLD-001281":Vector3(6.60,5.201,7.62)}
    for id in expected:
        var last_tri=1000000
        for tier in ["R0","R1","R2"]:
            var path="res://models/"+id+"_FP_EXT_"+tier+".glb"
            var doc=GLTFDocument.new();var state=GLTFState.new()
            check(doc.append_from_file(path,state)==OK,id+tier+" valid glTF")
            var scene=doc.generate_scene(state)
            check(scene!=null,id+tier+" generated")
            root.add_child(scene)
            check(scene.find_children("*","Skeleton3D",true,false).is_empty(),id+tier+" static exterior")
            check(scene.find_children("*","AnimationPlayer",true,false).is_empty(),id+tier+" static animation")
            var meshes=scene.find_children("*","MeshInstance3D",true,false)
            if scene is MeshInstance3D:meshes.append(scene)
            check(meshes.size()>=4 and meshes.size()<=14,id+tier+" batched meshes")
            var tri=0;var normals=0;var rough=0;var bound=AABB();var first=true
            for m in meshes:
                check(m.mesh is ArrayMesh,id+tier+" valid actual mesh")
                for i in range(m.mesh.get_surface_count()):
                    var a=m.mesh.surface_get_arrays(i);check(a[Mesh.ARRAY_INDEX].size()%3==0,id+tier+" triangles")
                    tri+=a[Mesh.ARRAY_INDEX].size()/3
                    # Transform actual surface vertices rather than a rotated
                    # mesh AABB, which overestimates gable/porch roof bounds.
                    for vertex in a[Mesh.ARRAY_VERTEX]:
                        var point=m.global_transform*vertex
                        if first:
                            bound=AABB(point,Vector3.ZERO);first=false
                        else:
                            bound=bound.expand(point)
                    var mat=m.mesh.surface_get_material(i);check(mat is BaseMaterial3D,id+tier+" material")
                    if mat.normal_enabled and mat.normal_texture!=null:normals+=1
                    if mat.roughness_texture!=null:rough+=1
            check(tri>0 and tri<last_tri,id+tier+" strictly decreasing geometry")
            check(abs(bound.position.y)<.002,id+tier+" ground")
            check(abs(bound.position.x+bound.end.x)<.01 and abs(bound.position.z+bound.end.z)<.01,id+tier+" centered")
            check(abs(bound.size.x-expected[id].x)<.42 and abs(bound.size.y-expected[id].y)<.60 and abs(bound.size.z-expected[id].z)<.42,id+tier+" original nominal bounds")
            check(normals>0 and rough>0,id+tier+" actual PBR maps")
            last_tri=tri
            print(id," ",tier," triangles=",tri," material_batches=",meshes.size())
            scene.free()
    print("EXTERIOR_GODOT_QA ",checks," checks failures=",failures)
    quit(0 if failures==0 else 1)
