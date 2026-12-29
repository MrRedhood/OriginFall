extends SceneTree
var checks := 0
func check(value: bool, reason: String) -> void:
    checks += 1
    if not value:
        push_error(reason)
        quit(1)
        assert(value, reason)
func _init() -> void:
    var previous := 1000000
    for tier in ["R0","R1","R2"]:
        var scene = load("res://models/PLT-000201_FP_FLOWERING_"+tier+".glb")
        check(scene is PackedScene, tier+" valid packed scene")
        var instance = scene.instantiate()
        root.add_child(instance)
        var nodes = instance.find_children("*","MeshInstance3D",true,false)
        if instance is MeshInstance3D: nodes.append(instance)
        check(nodes.size()>2,tier+" combined woody/flower mesh")
        var tri = 0
        var alpha_count = 0
        var bound = AABB()
        var first = true
        for mesh in nodes:
            check(mesh.mesh is ArrayMesh,tier+" actual mesh")
            var local = mesh.transform*mesh.get_aabb()
            bound=local if first else bound.merge(local)
            first=false
            for i in range(mesh.mesh.get_surface_count()):
                var arrays = mesh.mesh.surface_get_arrays(i)
                check(arrays[Mesh.ARRAY_INDEX].size()%3==0,tier+" triangle geometry")
                tri+=arrays[Mesh.ARRAY_INDEX].size()/3
                var mat=mesh.mesh.surface_get_material(i)
                check(mat is BaseMaterial3D,tier+" material loaded")
                if mat.resource_name.contains("Jacaranda panicle atlas") or mat.resource_name.contains("Jacaranda far impostor"):
                    alpha_count+=1
                    check(mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR,tier+" alpha scissor")
                    check(mat.albedo_texture!=null,tier+" embedded flower texture")
                    check(abs(mat.alpha_scissor_threshold-.38)<.02,tier+" alpha threshold")
        check(alpha_count>0,tier+" flower materials")
        if tier=="R2":
            check(tri==6 and alpha_count==3,tier+" three-view far-only impostor")
        check(tri>0 and tri<previous,tier+" LOD strictly reduces triangles")
        check(abs(bound.position.y)<.002,tier+" ground pivot")
        check(bound.size.y>10 and bound.size.x>10,tier+" mature tree extent")
        previous=tri
        print(tier," ",tri," ",bound)
        instance.free()
    print("JACARANDA_GODOT_QA ",checks," checks failures=0")
    quit()
