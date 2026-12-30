extends SceneTree
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
var checks:=0
var failures:=0
func expect(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1;printerr("FAIL ",why)
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	expect(ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1","V1 stage marker")
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/v1_geometry_overlay.json"))
	if not doc is Dictionary:quit(1);return
	var presenter:=Presenter.new()
	root.add_child(presenter)
	var n:=0
	for pack in doc.packs:
		for row in pack.models:
			if int(row.get("roster_revision",0))!=0:continue # extension has its own mandatory render suite
			var id:=str(row.get("id",""))
			if not (id.begins_with("FAU-") or id.begins_with("PAN-") or id.begins_with("JUV-")):continue
			n+=1
			var entity_id:="v1_test_"+str(n)
			var snap={"id":entity_id,"species_id":id,"visual_detail":"far"}
			if id.begins_with("JUV-"):
				snap["taxon_model_id"]=id.trim_prefix("JUV-")
				snap["life_stage"]="juvenile"
			var ok:=presenter.show_entity(snap,Vector3.ZERO,0.0,"idle")
			expect(ok,id+" show far "+presenter.get_last_error())
			var state:Dictionary=presenter.get_entity_visual_state(entity_id)
			expect(state.get("mesh_name")==id+"_R2" and state.get("source")=="static_distance_lod" and state.get("far_tier")=="R2",id+" actual R2")
			snap["visual_detail"]="mid"
			ok=presenter.show_entity(snap,Vector3.ZERO,0.0,"idle")
			expect(ok,id+" show middle "+presenter.get_last_error())
			state=presenter.get_entity_visual_state(entity_id)
			expect(state.get("mesh_name")==id+"_R1" and state.get("far_tier")=="R1" and not bool(state.get("near",true)),id+" actual R1")
			snap["visual_detail"]="near"
			ok=presenter.show_entity(snap,Vector3.ZERO,0.0,"idle")
			expect(ok,id+" show near "+presenter.get_last_error())
			state=presenter.get_entity_visual_state(entity_id)
			expect(state.get("mesh_name")==id+"_R0" and bool(state.get("near",false)),id+" actual R0")
			presenter.set_close_inspection(entity_id)
			ok=presenter.show_entity(snap,Vector3.ZERO,0.0,"idle")
			expect(ok and not bool(presenter.get_entity_visual_state(entity_id).get("close",true)),id+" no archive close pack")
			presenter.set_close_inspection("")
			presenter.remove_entity(entity_id)
			await process_frame
	expect(n==34,"34 selected fauna roles, incl lifecycle dependencies")
	expect(presenter.get_visual_counts().active==0,"all visual entities released")
	presenter.queue_free()
	await process_frame
	print("V1_FAUNA_RENDER_QA checks=%d failures=%d models=%d"%[checks,failures,n])
	quit(1 if failures else 0)
