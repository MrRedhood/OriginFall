extends SceneTree
var checks := 0
var failures := 0
func check(v: bool, msg: String) -> void:
    checks += 1
    if not v:
        failures += 1
        push_error(msg)
func _initialize() -> void: call_deferred("run")
func run() -> void:
    var expected={
        "LGT-000007":[Vector3(-.162500918,0,-.158),Vector3(.162500918,.42397642,.158),Vector3(.162500918,.42397642,.158)],
        "LGT-000008":[Vector3(-.112,0,-.0896),Vector3(.112,.07879038,.0896),Vector3(.112,.153,.0896)],
        "LGT-000009":[Vector3(-.105553828,0,-.08588),Vector3(.105553828,.056561336,.073707953),Vector3(.105553828,.12244,.073707953)],
        "LGT-000013":[Vector3(-.085,0,-.085),Vector3(.136381656,.075992894,.085),Vector3(.149187729,.1378173534,.085)],
        "LGT-000014":[Vector3(-.135568798,0,-.05822),Vector3(.148857504,.152187021,.05822),Vector3(.169831187,.161605373,.05822)]}
    var caps={"R0":4800,"R1":1550,"R2":650}
    for id in expected:
        var prev={"off":1000000,"lit":1000000}
        for tier in ["R0","R1","R2"]:
            var bodies: Dictionary={}
            for state_name in ["off","lit"]:
                var doc=GLTFDocument.new();var st=GLTFState.new()
                var label=id+" "+tier+" "+state_name
                var path="res://models/"+id+"_FP_LIGHT_"+tier+"_"+state_name+".glb"
                var err=doc.append_from_file(path,st)
                check(err==OK,label+" actual GLB import")
                if err!=OK: continue
                var scene=doc.generate_scene(st)
                check(scene!=null,label+" scene")
                if scene==null: continue
                root.add_child(scene)
                check(scene.find_children("*","Light3D",true,false).is_empty(),label+" no actual light nodes")
                check(scene.find_children("*","Skeleton3D",true,false).is_empty(),label+" no invented rig")
                check(scene.find_children("*","AnimationPlayer",true,false).is_empty(),label+" no invented clip")
                var meshes=scene.find_children("*","MeshInstance3D",true,false)
                if scene is MeshInstance3D: meshes.append(scene)
                var expected_count=1 if state_name=="off" or id=="LGT-000007" else 2
                check(meshes.size()==expected_count,label+" actual body/flame mesh groups")
                var triangles=0;var emitting=0;var normals=0;var roughs=0
                var allbound=AABB();var first=true
                var bodybound=AABB();var bodyfirst=true;var bodytris=0
                for m in meshes:
                    check(m.mesh is ArrayMesh,label+" array mesh")
                    var body=String(m.name).contains("Body")
                    for i in range(m.mesh.get_surface_count()):
                        var a=m.mesh.surface_get_arrays(i)
                        var idx=a[Mesh.ARRAY_INDEX].size()
                        check(idx%3==0,label+" actual triangular surface")
                        triangles+=int(idx/3)
                        if body:bodytris+=int(idx/3)
                        for v in a[Mesh.ARRAY_VERTEX]:
                            var pt=m.global_transform*v
                            if first:allbound=AABB(pt,Vector3.ZERO);first=false
                            else:allbound=allbound.expand(pt)
                            if body:
                                if bodyfirst:bodybound=AABB(pt,Vector3.ZERO);bodyfirst=false
                                else:bodybound=bodybound.expand(pt)
                        var mat=m.mesh.surface_get_material(i)
                        check(mat is BaseMaterial3D,label+" material")
                        if mat is BaseMaterial3D:
                            if mat.emission_enabled and (mat.emission.r+mat.emission.g+mat.emission.b>0.0001 or mat.emission_texture!=null):emitting+=1
                            if mat.normal_enabled and mat.normal_texture!=null:normals+=1
                            if mat.roughness_texture!=null:roughs+=1
                check(not first and not bodyfirst,label+" actual body mesh")
                check(triangles>0 and triangles<=caps[tier] and triangles<prev[state_name],label+" strictly decreasing triangle LOD")
                check(normals>=2 and roughs>=2,label+" actual PBR normal and roughness texture")
                check((emitting>0)==(state_name=="lit"),label+" cosmetic emission state")
                check((bodybound.position-expected[id][0]).length()<.001 and (bodybound.end-expected[id][1]).length()<.001,label+" exact original grounded body bounds")
                var hi=expected[id][2] if state_name=="lit" else expected[id][1]
                check((allbound.end-hi).length()<.001 and abs(allbound.position.y)<.0002,label+" state-specific bounds and grounded")
                prev[state_name]=triangles
                bodies[state_name]=[bodytris,bodybound]
                scene.free()
            check(bodies.has("lit") and bodies.has("off"),id+tier+" both visual states")
            if bodies.has("lit") and bodies.has("off"):
                check(bodies["lit"][0]==bodies["off"][0] and bodies["lit"][1].is_equal_approx(bodies["off"][1]),id+tier+" no body position or triangle count jump")
    print("LIGHTING_GODOT_QA checks=",checks," failures=",failures)
    quit(0 if failures==0 else 1)
