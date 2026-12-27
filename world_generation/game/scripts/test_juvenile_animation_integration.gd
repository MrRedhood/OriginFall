extends "res://game/scripts/test_animal_animation_integration.gd"
## Exact dedicated juvenile overlay verification. This test is optional until
## juvenile assets have been authored, staged and registered; no fake variants.
func go():
    var presenter = Presenter.new()
    get_root().add_child(presenter)
    presenter.set_detail_limit(4)
    var ids = presenter._juvenile_bindings.keys()
    ids.sort()
    if ids.is_empty():
        print("JUVENILE_INTEGRATION_MISSING no dedicated variants")
        quit(1)
        return
    for species in ids:
        var entry: Dictionary = presenter._juvenile_bindings[species]
        var row: Dictionary = {"model_id":species,"adult_species_id":entry["adult_species_id"],"checks":[]}
        var snapshot = {"id":"check","species_id":species,"taxon_model_id":entry["adult_species_id"],"life_stage":"juvenile","juvenile_visual_available":true,"juvenile_render_mode":"verified_juvenile","visual_scale":0.50}
        if not presenter.show_entity(snapshot,Vector3.ZERO,0.0,"idle"):
            record_failure(species,"idle",presenter.get_last_error())
            continue
        var visual = presenter.get_entity_visual_state("check")
        if not visual.get("dedicated_juvenile_model",false) or visual.get("juvenile_visual_fallback",true) or float(visual["visual_scale"])!=1.0:
            record_failure(species,"identity","Dedicated baked-size juvenile art not retained")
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
            record_failure(species,"isolation","Wrong dedicated model mesh/skeleton")
        var scale_m = maxf(mesh.get_aabb().size.length(),0.00001)
        for action in Presenter.ACTIONS:
            if not presenter.show_entity(snapshot,Vector3(0.2,0,0.5),0.37,action):
                record_failure(species,action,presenter.get_last_error())
                continue
            var active = presenter.get_entity_visual_state("check")
            var actual: String = String(active["resolved"])
            var expected: String = action if entry["actions"].has(action) else String(entry["unsupported_fallback"].get(action,"idle"))
            if actual != expected:
                record_failure(species,action,"Incorrect juvenile fallback")
                continue
            if actual != action:
                fallback_actions += 1
                row["checks"].append({"requested":action,"resolved":actual,"fallback":true})
                continue
            var player = st["animation"] as AnimationPlayer
            if player == null or not player.has_animation(String(active["clip"])):
                record_failure(species,action,"Missing juvenile animation player/clip")
                continue
            var animation = player.get_animation(String(active["clip"]))
            player.seek(0.0,true)
            var initial := deformed(sk,mesh.skin,inputs)
            var peak = 0.0
            for t in [0.13,0.30,0.51,0.74,0.92]:
                player.seek(animation.length*float(t),true)
                peak = maxf(peak,pose_max(initial,deformed(sk,mesh.skin,inputs)))
            var norm = peak/scale_m
            if not is_finite(norm) or norm < EPS:
                record_failure(species,action,"No measured juvenile skin displacement or nonfinite geometry")
                continue
            verified_actions += 1
            row["checks"].append({"requested":action,"resolved":actual,"source":active["source"],"clip":active["clip"],"peak_relative_surface_motion":norm,"sampled_vertices":inputs.size(),"bones":sk.get_bone_count()})
        reports.append(row)
        # A real lifecycle model switch preserves entity identity, returns adult scale1.
        var adult = str(entry["adult_species_id"])
        if not presenter.show_entity({"id":"check","species_id":adult,"taxon_model_id":adult,"life_stage":"adult"},Vector3.ZERO,0.0,"walk"):
            record_failure(species,"adult_transition","Adult model switch failed")
        elif presenter.get_entity_visual_state("check").get("dedicated_juvenile_model",true):
            record_failure(species,"adult_transition","Retained juvenile identity after adult transition")
        presenter.remove_entity("check")
        await process_frame
    var report={"godot":Engine.get_version_info()["string"],"dedicated_variants":reports.size(),"verified_action_surface_motions":verified_actions,"fallback_actions":fallback_actions,"failed":failures,"checks":reports}
    var path = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size()>0 else "user://juvenile_integration.json"
    var file = FileAccess.open(path,FileAccess.WRITE)
    file.store_string(JSON.stringify(report,"  "))
    file.close()
    presenter.free()
    print("JUVENILE_INTEGRATION_RESULT ",JSON.stringify({"variants":reports.size(),"actions":verified_actions,"fallbacks":fallback_actions,"failures":failures.size()}))
    quit(0 if failures.is_empty() else 1)
