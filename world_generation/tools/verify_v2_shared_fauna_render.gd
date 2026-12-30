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
	var s:={"id":"shared-pack-extra","species_id":Roster.EXTENSION_ID,"visual_detail":"mid","low_poly":true}
	ck(Policy.static_only(Roster.EXTENSION_ID),"unskinned R1 must remain static")
	ck(p.show_entity(s,Vector3(2,1,3),0.0,"idle"),"actual already staged R1: "+p.get_last_error())
	var state:=p.get_entity_visual_state(s.id)
	ck(state.get("mesh_name")==Roster.EXTENSION_ID+"_R1" and state.get("batched",false),"actual low-poly R1 static batch")
	s.visual_detail="far"
	ck(p.show_entity(s,Vector3(260,1,3),0.0,"idle"),"actual already staged R2: "+p.get_last_error())
	state=p.get_entity_visual_state(s.id)
	ck(state.get("mesh_name")==Roster.EXTENSION_ID+"_R2" and state.get("batched",false),"actual R2 static batch")
	for child in p.get_node("V1StaticFauna").get_children():
		if child is MultiMeshInstance3D:
			ck(Presenter._actual_triangles(child.multimesh.mesh)==Roster.EXTENSION_R2_TRIANGLES,"actual 120 triangles from the imported mesh")
	ck(p.get_visual_counts().static_batch.instances==1,"single real shared-pack actor; no duplicate")
	p.free()
	print("V2_SHARED_FAUNA_RENDER_QA checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)
