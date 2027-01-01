extends SceneTree
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
const SPECS={"PAN-000024":[418,148],"PAN-000025":[420,149],"PAN-000027":[296,148],"PAN-000050":[327,149]}
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	ck(ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1","V1 stage")
	var p:=Presenter.new()
	root.add_child(p)
	p.async_pack_loading=false
	var manager:Node
	for id:String in SPECS:
		var snap:={"id":id,"species_id":id,"visual_detail":"far","life_stage":"adult"}
		var pos:=Vector3(8,0,2)
		ck(p.show_entity(snap,pos,.3,"walk"),id+" far "+p.get_last_error())
		var state:Dictionary=p.get_entity_visual_state(id)
		ck(state.get("mesh_name")==id+"_R2" and state.get("far_tier")=="R2" and state.get("batched",false) and not state.get("near",true),id+" exact far R2")
		manager=p.get_node_or_null("V1StaticFauna")
		if manager==null:
			ck(false,"Actual static batch missing");continue
		await process_frame
		ck(manager.metrics().triangles==SPECS[id][1] and manager.metrics().instances==1,id+" actual R2 triangle count")
		var token=p.normal_visual_token(id)
		ck(p.show_entity(snap,pos+Vector3(0,0,1),.4,"walk") and p.normal_visual_token(id)==token,id+" stable far geometry on movement")
		await process_frame
		if DisplayServer.get_name()!="headless":
			var actual:Variant=manager.uploaded_actor_transform(id)
			var expected:Variant=manager.actor_transform(id)
			ck(actual is Transform3D and expected is Transform3D and actual.is_equal_approx(expected),id+" actual GLES far slot transform")
		snap["visual_detail"]="mid"
		ck(p.show_entity(snap,pos,.3,"walk"),id+" mid "+p.get_last_error())
		state=p.get_entity_visual_state(id)
		ck(state.get("mesh_name")==id+"_R1" and state.get("far_tier")=="R1" and state.get("batched",false),id+" actual middle R1")
		await process_frame
		ck(manager.metrics().triangles==SPECS[id][0] and manager.metrics().instances==1,id+" exact middle R1 triangles")
		snap["visual_detail"]="near"
		# Even an untrusted caller that omits low_poly cannot inflate the rig.
		ck(p.show_entity(snap,pos,.3,"walk"),id+" near "+p.get_last_error())
		state=p.get_entity_visual_state(id)
		ck(state.get("mesh_name")==id+"_R1" and state.get("mesh_triangles")==SPECS[id][0] and state.get("near",false) and state.get("low_poly",false),id+" forced animated exact R1")
		ck(state.get("clip")=="walk" and state.get("source")!="static_distance_lod" and not state.get("batched",true),id+" original walking clip")
		await process_frame
		ck(manager.metrics().instances==0,id+" no duplicate far instance beside near")
		p.remove_entity(id)
		await process_frame
		ck(p.get_visual_counts().active==0 and manager.metrics().instances==0,id+" all visual instances cleared")
	p.queue_free()
	await process_frame
	print("V1_DOMESTIC_FAR_QA checks=%d failures=%d models=%d"%[checks,failures,SPECS.size()])
	quit(1 if failures else 0)
