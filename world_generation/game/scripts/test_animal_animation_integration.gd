extends SceneTree
## Actual imported Godot scene/skin/track validation for all checked model IDs.
const Presenter = preload("res://game/scripts/animal_animation_presenter.gd")
var reports: Array = []
var failures: Array = []
var verified_actions: int = 0
var fallback_actions: int = 0
const EPS = 0.000001
func _initialize():
    call_deferred("go")

func record_failure(species: String, action: String, reason: String):
    failures.append({"species":species,"action":action,"reason":reason})
    print("FAIL ", species, " ", action, " ", reason)

func samples(mesh: MeshInstance3D) -> Array:
    var result: Array = []
    for surface in range(mesh.mesh.get_surface_count()):
        var a = mesh.mesh.surface_get_arrays(surface)
        var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
        var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
        var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
        if v.is_empty() or bones.is_empty() or weights.is_empty():
            continue
        var influences: int = int(bones.size()/v.size())
        var stride: int = maxi(1,int(v.size()/100))
        # Sample every vertex if modest; guarantee all weighted bones are seen.
        var observed: Dictionary = {}
        for i in range(v.size()):
            var chosen = i % stride == 0
            var bi: Array = []
            var ww: Array = []
            for j in range(influences):
                var ix = i*influences+j
                if weights[ix] > 0.00001:
                    bi.append(bones[ix])
                    ww.append(weights[ix])
                    if not observed.has(bones[ix]):
                        observed[bones[ix]] = true
                        chosen = true
            if chosen:
                result.append([v[i],bi,ww])
    return result

func deformed(skeleton: Skeleton3D, skin: Skin, input: Array) -> PackedVector3Array:
    skeleton.force_update_all_bone_transforms()
    var transforms: Array[Transform3D] = []
    transforms.resize(skin.get_bind_count())
    for i in range(skin.get_bind_count()):
        var bone = skin.get_bind_bone(i)
        if bone < 0:
            bone = skeleton.find_bone(skin.get_bind_name(i))
        if bone < 0:
            transforms[i] = Transform3D.IDENTITY
        else:
            transforms[i] = skeleton.get_bone_global_pose(bone) * skin.get_bind_pose(i)
    var out := PackedVector3Array()
    for sample in input:
        var total := Vector3.ZERO
        for j in range(sample[1].size()):
            var ix = int(sample[1][j])
            total += (transforms[ix] * Vector3(sample[0])) * float(sample[2][j])
        out.append(total)
    return out

func pose_max(a: PackedVector3Array, b: PackedVector3Array) -> float:
    var peak = 0.0
    for i in range(a.size()):
        if not a[i].is_finite() or not b[i].is_finite():
            return INF
        peak = maxf(peak, a[i].distance_to(b[i]))
    return peak

func go():
    var presenter = Presenter.new()
    get_root().add_child(presenter)
    presenter.set_detail_limit(4)
    var all_ids = presenter._bindings.keys()
    all_ids.sort()
    for species in all_ids:
        var entry: Dictionary = presenter._bindings[species]
        var row: Dictionary = {"species_id":species,"checks":[]}
        if not presenter.show_entity({"id":"check","species_id":species},Vector3.ZERO,0.0,"idle"):
            record_failure(species,"idle",presenter.get_last_error())
            continue
        var st: Dictionary = presenter._entities["check"]
        var sk = st["skeleton"] as Skeleton3D
        var mesh = st["mesh"] as MeshInstance3D
        var inputs = samples(mesh)
        if inputs.is_empty() or sk == null or mesh.skin == null:
            record_failure(species,"skin","Missing runtime skin/sample vertices")
            presenter.remove_entity("check")
            continue
        var nodes = st["model"].find_children("*","MeshInstance3D",true,false)
        var skeletons = st["model"].find_children("*","Skeleton3D",true,false)
        if nodes.size()!=1 or skeletons.size()!=1 or nodes[0].name!=entry["mesh"]:
            record_failure(species,"isolation","More than one mesh/skeleton or wrong mesh")
        var scale_m = maxf(mesh.get_aabb().size.length(),0.00001)
        for action in Presenter.ACTIONS:
            if not presenter.show_entity({"id":"check","species_id":species}, Vector3(0.2,0,0.5), 0.37, action):
                record_failure(species, action, presenter.get_last_error())
                continue
            var visual = presenter.get_entity_visual_state("check")
            var actual: String = String(visual["resolved"])
            var expected: String = action if entry["actions"].has(action) else String(entry["unsupported_fallback"].get(action,"idle"))
            if actual != expected:
                record_failure(species, action,"Incorrect action fallback")
                continue
            if actual != action:
                fallback_actions += 1
                row["checks"].append({"requested":action,"resolved":actual,"fallback":true})
                continue
            var player = st["animation"] as AnimationPlayer
            if player == null or not player.has_animation(String(visual["clip"])):
                record_failure(species,action,"Missing player/clip")
                continue
            var animation = player.get_animation(String(visual["clip"]))
            player.seek(0.0,true)
            var initial := deformed(sk, mesh.skin, inputs)
            var peak = 0.0
            for t in [0.13,0.30,0.51,0.74,0.92]:
                player.seek(animation.length*float(t),true)
                peak = maxf(peak,pose_max(initial,deformed(sk,mesh.skin,inputs)))
            # A real clip must change the skinned surface, not only an unused bone.
            var norm = peak/scale_m
            if not is_finite(norm) or norm < EPS:
                record_failure(species,action,"No measured skin displacement or nonfinite geometry")
                continue
            verified_actions += 1
            row["checks"].append({"requested":action,"resolved":actual,"source":visual["source"],"clip":visual["clip"],"peak_relative_surface_motion":norm,"sampled_vertices":inputs.size(),"bones":sk.get_bone_count()})
        reports.append(row)
        presenter.remove_entity("check")
        await process_frame
    # Budget and identity regression.
    presenter.set_detail_limit(1)
    var first = all_ids[0]
    var second = all_ids[1]
    if not presenter.show_entity({"id":"one","species_id":first},Vector3.ZERO,0.0,"walk"):
        record_failure(first,"budget","First near entity rejected")
    if not presenter.show_entity({"id":"two","species_id":second},Vector3.ONE,0.0,"walk"):
        record_failure(second,"budget","Second far entity rejected")
    var counts = presenter.get_visual_counts()
    if counts["near"] != 1 or counts["far"] != 1 or presenter.get_entity_visual_state("two")["source"] != "static_distance_lod":
        record_failure(second,"budget","Near/far policy wrong")
    presenter.remove_entity("one")
    if not presenter.show_entity({"id":"two","species_id":second},Vector3.ONE,0.0,"walk") or not presenter.get_entity_visual_state("two")["near"]:
        record_failure(second,"budget","Far-to-near promotion failed")
    if presenter.show_entity({"id":"bad","species_id":"INVALID"},Vector3.ZERO,0.0,"idle"):
        record_failure("INVALID","input","Unknown canonical identity accepted")
    # Missing juvenile art is an explicit adult-scale fallback, never a new model ID.
    presenter.remove_entity("two")
    var missing_young_taxon = ""
    for aid in all_ids:
        if not presenter._juvenile_bindings.has("JUV-"+aid) and not Presenter.EXISTING_JUVENILE_MODELS.has(aid):
            missing_young_taxon = aid
            break
    if missing_young_taxon!="":
        if not presenter.show_entity({"id":"young","species_id":"JUV-"+missing_young_taxon,"taxon_model_id":missing_young_taxon,"life_stage":"juvenile","juvenile_visual_fallback":true,"visual_scale":0.58},Vector3.ZERO,0.0,"idle"):
            record_failure(missing_young_taxon,"juvenile_fallback","Missing-juvenile fallback failed")
        else:
            var juvenile_state = presenter.get_entity_visual_state("young")
            if not juvenile_state.get("juvenile_visual_fallback",false) or juvenile_state.get("dedicated_juvenile_model",false) or not is_equal_approx(float(juvenile_state["visual_scale"]),0.58):
                record_failure(missing_young_taxon,"juvenile_fallback","Adult fallback status or scale incorrect")
        if presenter.show_entity({"id":"false_claim","species_id":"JUV-"+missing_young_taxon,"taxon_model_id":missing_young_taxon,"life_stage":"juvenile","juvenile_visual_available":true},Vector3.ZERO,0.0,"idle"):
            record_failure(missing_young_taxon,"juvenile_fallback","Declared dedicated juvenile missing binding was silently accepted")
    presenter.remove_entity("young")
    for child in [{"model":"PAN-000003","taxon":"PAN-000001"},{"model":"PAN-000054","taxon":"FAU-000029"}]:
        var snapshot = {"id":"existing_young","species_id":child["model"],"taxon_model_id":child["taxon"],"life_stage":"juvenile","juvenile_visual_available":true,"juvenile_render_mode":"verified_juvenile","visual_scale":0.50}
        if not presenter.show_entity(snapshot,Vector3.ZERO,0.0,"idle"):
            record_failure(child["model"],"existing_juvenile","Verified existing young art failed")
        else:
            var vstate = presenter.get_entity_visual_state("existing_young")
            if not vstate.get("dedicated_juvenile_model",false) or vstate.get("juvenile_visual_fallback",false) or float(vstate["visual_scale"]) != 1.0:
                record_failure(child["model"],"existing_juvenile","Real juvenile art was shrunk or mislabeled")
        presenter.remove_entity("existing_young")
    presenter.clear_entities()
    if presenter.get_visual_counts()["active"]!=0:
        record_failure("all","cleanup","Active tokens leaked")
    var report = {"godot":Engine.get_version_info()["string"],"species":reports.size(),"verified_action_surface_motions":verified_actions,"fallback_actions":fallback_actions,"failed":failures,"checks":reports,"near_limit":1,"budget_regression":true}
    var p = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size()>0 else "user://animal_animation_integration.json"
    var file = FileAccess.open(p,FileAccess.WRITE)
    file.store_string(JSON.stringify(report,"  "))
    file.close()
    presenter.free()
    print("ANIMAL_INTEGRATION_RESULT ",JSON.stringify({"species":reports.size(),"actions":verified_actions,"fallbacks":fallback_actions,"failures":failures.size()}))
    quit(0 if failures.is_empty() else 1)
