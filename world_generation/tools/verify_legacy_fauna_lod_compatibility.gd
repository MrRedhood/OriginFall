extends SceneTree
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
var checks:=0
var failures:=0
func ck(v:bool,why:String)->void:
	checks+=1
	if not v:failures+=1;printerr("FAIL ",why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	ck(ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="legacy","legacy marker")
	var p:=Presenter.new();root.add_child(p)
	var snap={"id":"legacy_wolf","species_id":"FAU-000006","visual_detail":"far"}
	ck(p.show_entity(snap,Vector3.ZERO,0.0,"idle"),"legacy original wolf far")
	var state:Dictionary=p.get_entity_visual_state("legacy_wolf")
	ck(state.get("mesh_name")=="FAU-000006_R1" and state.get("source")=="static_distance_lod","legacy far is original R1")
	ck(not state.has("batched") and not state.has("far_tier") and p.get_node_or_null("V1StaticFauna")==null,"legacy no V1 state or manager")
	snap.visual_detail="near"
	ck(p.show_entity(snap,Vector3.ZERO,0.0,"walk"),"legacy original near animation")
	state=p.get_entity_visual_state("legacy_wolf")
	ck(state.get("mesh_name")=="FAU-000006_R0" and state.get("source")=="native" and state.get("clip")=="walk","legacy original walk clip")
	p.clear_entities();p.queue_free();await process_frame
	print("LEGACY_FAUNA_LOD_COMPAT_QA checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)
