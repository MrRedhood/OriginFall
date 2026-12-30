extends SceneTree
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
const Roster=preload("res://game/scripts/v1_roster_policy.gd")
const Policy=preload("res://game/scripts/v1_fauna_lod_policy.gd")
var checks:=0
var failures:=0
func ck(ok:bool,reason:String)->void:
	checks+=1
	if not ok:failures+=1;push_error("V2_SHARED_FAUNA: "+reason)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var p:=Presenter.new();root.add_child(p)
	var ids:Array=[Roster.EXTENSION_ID];ids.append_array(Roster.REV2_MODELS.keys());ids.append_array(Roster.REV3_MODELS.keys());ids.append_array(Roster.REV4_MODELS.keys());ids.append_array(Roster.REV5_MODELS.keys());ids.append_array(Roster.REV6_MODELS.keys())
	for id in ids:
		var s:={"id":id,"species_id":id,"visual_detail":"mid","low_poly":true}
		ck(Policy.static_only(id),"unskinned R1 must remain static "+id)
		for tier in ["R1","R2","R1"]:
			s.visual_detail="mid" if tier=="R1" else "far"
			ck(p.show_entity(s,Vector3(2,1,3) if tier=="R1" else Vector3(260,1,3),0.0,"idle"),"actual imported "+id+" "+tier+" "+p.get_last_error())
			var state:Dictionary=p.get_entity_visual_state(s.id)
			ck(state.get("mesh_name")==id+"_"+tier and state.get("batched",false),"actual exact compact tier "+id)
			var expected:int=Roster.EXTENSION_R1_TRIANGLES if id==Roster.EXTENSION_ID else int(Roster.shared_spec(id)[2])
			if tier=="R2":expected=Roster.EXTENSION_R2_TRIANGLES if id==Roster.EXTENSION_ID else int(Roster.shared_spec(id)[3])
			for child in p.get_node("V1StaticFauna").get_children():
				if child is MultiMeshInstance3D and child.multimesh.visible_instance_count>0:
					ck(Presenter._actual_triangles(child.multimesh.mesh)==expected,"actual verified imported triangle count "+id)
			ck(p.get_visual_counts().static_batch.instances==1,"single real shared-pack actor; no duplicate")
		p.remove_entity(id)
	# Revision 7 consists of actual standalone skinned R1s. Unlike shared
	# unskinned packs, close city views play the real imported native clips.
	for turn in range(3):
		for id in Roster.REV7_MODELS:
			var a:={"id":id,"species_id":id,"visual_detail":"near","low_poly":true}
			ck(not Policy.static_only(id),"rigged R1 permits bounded animation "+id)
			for tier in ["near","mid","far","near"]:
				a.visual_detail=tier
				ck(p.show_entity(a,Vector3(2,1,3) if tier!="far" else Vector3(260,1,3),0.0,"walk"),"actual imported rig "+id+" "+tier+" "+p.get_last_error())
				var state:Dictionary=p.get_entity_visual_state(id)
				ck(state.get("mesh_name")==id+("_R2" if tier=="far" else "_R1"),"exact rigged compact tier "+id)
				var spec:=Roster.shared_spec(id)
				if tier=="near":
					ck(not state.get("batched",false) and state.get("clip","")=="walk" and state.get("mesh_triangles")==spec[2],"bounded native walk animation "+id)
				else:
					ck(state.get("batched",false),"baked mid/far skin pose "+id)
					for child in p.get_node("V1StaticFauna").get_children():
						if child is MultiMeshInstance3D and child.multimesh.visible_instance_count>0:
							ck(Presenter._actual_triangles(child.multimesh.mesh)==spec[3 if tier=="far" else 2],"exact baked skin tier geometry "+id)
				var stats=p.get_visual_counts()
				ck(stats.active==1 and stats.cached_packs<=p.pack_cache_limit and stats.pending_packs<=2 and stats.static_batch.cached_models<=68,"bounded churn "+id)
			p.remove_entity(id)
	# All four actual authored assets render simultaneously without exceeding
	# the existing cache or per-frame actor cap.
	for id in Roster.REV7_MODELS:
		ck(p.show_entity({"id":id,"species_id":id,"visual_detail":"near","low_poly":true},Vector3(4,1,5),0.0,"walk"),"simultaneous real rig "+id)
	ck(p.get_visual_counts().active==Roster.REV7_MODELS.size() and p.get_visual_counts().near==Roster.REV7_MODELS.size(),"all four actual actors without duplicate")
	p.clear_entities()
	ck(p.get_visual_counts().active==0,"no remaining rigged actor")
	ck(p.get_visual_counts().cached_packs<=p.pack_cache_limit,"pack LRU bound across all old/new role churn")
	ck(p.get_visual_counts().static_batch.instances==0,"no remaining instance or ghost")
	ck(int(p.get_visual_counts().static_batch.cached_models)<=68,"static role cache remains bounded through expanded roster churn")
	p.free()
	print("V2_SHARED_FAUNA_RENDER_QA checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)
