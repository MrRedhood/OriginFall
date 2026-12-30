extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Roster=preload("res://game/scripts/v1_roster_policy.gd")
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
const Policy=preload("res://game/scripts/v1_fauna_lod_policy.gd")
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error("V2_FAUNA_EXTENSION: "+why)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var old:=World.new();var expanded:=World.new();var refused:=World.new()
	ck(old.configure_virtual(42981) and expanded.configure_virtual(42981,1500000,1),"explicit independent V2 revision")
	ck(not refused.configure_virtual(42981,1000000,1) and not refused.configure_virtual(42981,1500000,4),"unsupported revisions rejected")
	var before:=Ecology.new();var after:=Ecology.new()
	ck(before.initialize(old) and after.initialize(expanded),"authoritative ecology catalog configures both revisions")
	var p0:=before.v1_fauna_policy();var p1:=after.v1_fauna_policy()
	ck(p0.spawn_ids.size()==20 and p0.model_ids.size()==34 and p1.spawn_ids.size()==21 and p1.model_ids.size()==35,"one genuine existing species, no additional packs or dependent models")
	ck(p0.digest!=p1.digest and Roster.revision_for_saved_digest(p0.digest)==0 and Roster.revision_for_saved_digest(p1.digest)==1 and Roster.revision_for_saved_digest("f".repeat(64))==-1,"versioned replay selection, unknown fails closed")
	var sampled:=0;var found:=0;var spawned:=false
	var pick:Dictionary={}
	# Large deterministic varied world sampled near actual coasts, not fake
	# habitat dictionaries or synthetic test actors.
	for z in range(20):
		for x in range(20):
			var geo:=expanded.from_global_meters((x+.5)*75000.0,(z+.5)*75000.0)
			var sample:Dictionary=expanded.sample(geo[0],geo[1],180)
			var candidates:=after.native_candidates(geo[0],geo[1])
			var previous:=before.native_candidates(geo[0],geo[1])
			sampled+=1
			if candidates.has(Roster.EXTENSION_ID):
				found+=1
				ck(sample.water=="ocean" and float(sample.water_depth_m)<=90 and not previous.has(Roster.EXTENSION_ID),"real shallow-marine habitat, no previous-world cohort")
				if not spawned:
					after.activate_region(geo[0],geo[1])
					for a in after.entities.values():
						if a.species_id==Roster.EXTENSION_ID:spawned=true;pick=a;break
			else:
				ck(candidates==previous,"all original candidate behavior retained outside added habitat")
	ck(sampled==400 and found>0 and spawned,"actual seeded ocean produces new cohort through normal activation")
	if spawned:
		ck(pick.get("model_id")==Roster.EXTENSION_ID and pick.get("species_key")=="wild_116","existing lifecycle identity and model")
		ck(Policy.static_only(pick.model_id),"unskinned compact R1 is static; never load R0")
	var stable:=after.state_hash();var snap:=after.snapshot();var clone:=Ecology.new();ck(clone.initialize(expanded) and clone.restore(snap) and clone.state_hash()==stable,"exact cohort save/restore")
	ck(not before.restore(snap),"old world rejects extended save, never loses or fabricates animals")
	var saved0:=before.snapshot()
	ck(not after.restore(saved0) and after.state_hash()==stable,"extended world rejects old digest, no hidden migration")
	var render_checked:=0
	if "--render" in OS.get_cmdline_user_args():
		ProjectSettings.set_setting("application/config/v1_content_tier","v1")
		var presenter:=Presenter.new();root.add_child(presenter)
		var request:={"id":"actual-"+str(pick.get("id","")),"species_id":Roster.EXTENSION_ID,"visual_detail":"mid"}
		ck(spawned and presenter.show_entity(request,Vector3(3,1,2),0.0,"idle"),"actual imported R1 model "+presenter.get_last_error())
		var state:Dictionary=presenter.get_entity_visual_state(request.id)
		ck(state.get("mesh_name")==Roster.EXTENSION_ID+"_R1" and state.get("batched",false),"R1 low-poly batch")
		request.visual_detail="far"
		ck(presenter.show_entity(request,Vector3(260,1,2),0.0,"idle"),"actual imported R2 "+presenter.get_last_error())
		state=presenter.get_entity_visual_state(request.id)
		ck(state.get("mesh_name")==Roster.EXTENSION_ID+"_R2" and state.get("batched",false),"R2 120-triangle batch")
		ck(presenter.get_visual_counts().static_batch.instances==1,"only one bounded instance")
		render_checked=5
		presenter.free()
	print("V2_FAUNA_EXTENSION_QA checks=%d failures=%d habitats=%d spawned=%s render_checks=%d"%[checks,failures,found,spawned,render_checked])
	quit(1 if failures else 0)
