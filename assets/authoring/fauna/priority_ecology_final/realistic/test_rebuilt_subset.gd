extends "res://game/scripts/test_animal_animation_integration.gd"
var all_report:Array=[]
var worst_stretch:float=1.0
var stretch_excess:int=0
func all_skin(mesh:MeshInstance3D) -> Dictionary:
    var input:Array=[];var edges:Array=[]
    for surface in range(mesh.mesh.get_surface_count()):
        var arr=mesh.mesh.surface_get_arrays(surface)
        var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
        var b:PackedInt32Array=arr[Mesh.ARRAY_BONES]
        var w:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
        var ix:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
        var off=input.size()
        var influence=int(b.size()/v.size())
        for i in range(v.size()):
            var bi:Array=[];var ww:Array=[]
            for j in range(influence):
                if w[i*influence+j]>0.000001:bi.append(b[i*influence+j]);ww.append(w[i*influence+j])
            input.append([v[i],bi,ww])
        for i in range(0,ix.size(),3):
            edges.append(Vector2i(off+ix[i],off+ix[i+1]))
            edges.append(Vector2i(off+ix[i+1],off+ix[i+2]))
            edges.append(Vector2i(off+ix[i+2],off+ix[i]))
    return {"inputs":input,"edges":edges}
func stretch(a:PackedVector3Array,b:PackedVector3Array,edges:Array,cutoff:float)->Dictionary:
    var peak=1.0;var excess=0
    for e in edges:
        var d=a[e.x].distance_to(a[e.y])
        if d>cutoff:
            var ratio=b[e.x].distance_to(b[e.y])/d
            peak=maxf(peak,ratio)
            if ratio>2.0:excess+=1
    return {"peak":peak,"over":excess}
func go():
    var presenter=Presenter.new()
    get_root().add_child(presenter)
    var arg=OS.get_cmdline_user_args()
    var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(arg[0]))
    for aid in spec["ids"]:
        var orig:Dictionary=presenter._bindings[aid].duplicate(true)
        for tier in ["R0","HQ"]:
            var entry:Dictionary=orig.duplicate(true)
            if tier=="HQ":
                entry["path"]=spec["hq_path"]
                entry["mesh"]=aid+"_HQ"
                entry["lods"]=[aid+"_HQ"]
            presenter._bindings[aid]=entry
            var id=aid+"_"+tier
            if not presenter.show_entity({"id":id,"species_id":aid},Vector3.ZERO,0.0,"idle"):
                record_failure(aid,tier,presenter.get_last_error());continue
            var state:Dictionary=presenter._entities[id]
            var sk=state["skeleton"] as Skeleton3D;var mesh=state["mesh"] as MeshInstance3D
            var data=all_skin(mesh) if tier=="R0" else {"inputs":samples(mesh),"edges":[]}
            var inputs=data["inputs"] as Array
            var edges=data["edges"] as Array
            var scale_m=maxf(mesh.get_aabb().size.length(),0.00001)
            var summary:Array=[]
            for action in Presenter.ACTIONS:
                if not presenter.show_entity({"id":id,"species_id":aid},Vector3.ZERO,0.0,action):
                    record_failure(aid,action,presenter.get_last_error());continue
                var visual=presenter.get_entity_visual_state(id)
                if visual["resolved"]!=action:
                    fallback_actions+=1;continue
                var player=state["animation"] as AnimationPlayer
                var anim=player.get_animation(str(visual["clip"]))
                player.seek(0.0,true)
                var initial=deformed(sk,mesh.skin,inputs)
                var peak=0.0;var ratio=1.0;var excessive=0
                for t in [.15,.35,.50,.70,.90]:
                    player.seek(anim.length*float(t),true)
                    var pose=deformed(sk,mesh.skin,inputs)
                    peak=maxf(peak,pose_max(initial,pose))
                    if tier=="R0":
                        var r=stretch(initial,pose,edges,scale_m*.0075)
                        ratio=maxf(ratio,float(r["peak"]));excessive+=int(r["over"])
                var relative=peak/scale_m
                if not is_finite(relative) or relative<EPS:
                    record_failure(aid,action,"No actual finite skin motion ("+tier+")")
                else:verified_actions+=1
                if tier=="R0":
                    worst_stretch=maxf(worst_stretch,ratio);stretch_excess+=excessive
                    if excessive>0:record_failure(aid,action,"Stretch >2x sampled edge ratio: "+str(ratio))
                summary.append({"action":action,"source":visual["source"],"relative_peak_skin_motion":relative,"peak_edge_ratio":ratio,"over_2x_observations":excessive})
            all_report.append({"id":aid,"tier":tier,"checks":summary})
            presenter.remove_entity(id)
            await process_frame
        presenter._bindings[aid]=orig
    var report={"actual_godot":Engine.get_version_info()["string"],"ids":spec["ids"],"supported_motion_tests":verified_actions,"fallbacks":fallback_actions,"mesh_skin_action_rows":all_report,"worst_near_edge_stretch_ratio":worst_stretch,"near_over_2x_observations":stretch_excess,"failures":failures}
    var f=FileAccess.open(arg[1],FileAccess.WRITE);f.store_string(JSON.stringify(report,"  "));f.close()
    presenter.free()
    print("WILDLIFE_GODOT_REBUILD",JSON.stringify({"ids":spec["ids"].size(),"supported":verified_actions,"fallbacks":fallback_actions,"worst_stretch":worst_stretch,"over_2x":stretch_excess,"failures":failures.size()}))
    quit(0 if failures.is_empty() else 1)
