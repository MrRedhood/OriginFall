extends SceneTree
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
var checks:=0
var failures:=0
var max_bind_delta:=0.0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1;printerr("FAIL ",why)
func _initialize()->void:
	call_deferred("_run")
func close(a:Vector3,b:Vector3)->bool:return a.distance_to(b)<0.001
func pick_for(p:Node,id:String)->Dictionary:
	for row in p.inspection_candidates():
		if row.id==id:return row
	return {}
func inspect_batch_slots(p:Node,expected:int,expected_batches:int,why:String)->void:
	var manager:=p.get_node_or_null("V1StaticFauna")
	ck(manager!=null,why+" manager exists")
	if manager==null:return
	var total:=0
	var groups:=0
	for n in manager.get_children():
		if n is MultiMeshInstance3D:
			groups+=1
			total+=n.multimesh.visible_instance_count
			ck(n.multimesh.visible_instance_count>0 and n.multimesh.instance_count<=512,why+" bounded capacity")
			ck(n.multimesh.mesh!=null and n.multimesh.custom_aabb.size.is_finite(),why+" actual mesh+bounds")
			for surface in n.multimesh.mesh.get_surface_count():
				var a:Array=n.multimesh.mesh.surface_get_arrays(surface)
				ck(a[Mesh.ARRAY_BONES]==null and a[Mesh.ARRAY_WEIGHTS]==null,why+" no per-instance skin arrays")
	ck(total==expected,why+" MultiMesh visible slots "+str(total))
	ck(groups==expected_batches,why+" actual batch count "+str(groups))
	var m:Dictionary=p.get_visual_counts().get("static_batch",{})
	ck(m.get("instances")==expected and m.get("batches")==expected_batches and int(m.get("cached_models",999))<=68,why+" metrics reconcile")
	max_bind_delta=maxf(max_bind_delta,float(m.get("max_bind_delta",0.0)))

func _run()->void:
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/v1_geometry_overlay.json"))
	if not doc is Dictionary:quit(1);return
	var p:=Presenter.new()
	root.add_child(p)
	var n:=0
	for pack in doc.packs:
		for spec in pack.models:
			if int(spec.get("roster_revision",0))!=0:continue # extension has its own mandatory render suite
			var id:=str(spec.get("id",""))
			if not (id.begins_with("FAU-") or id.begins_with("PAN-") or id.begins_with("JUV-")):continue
			n+=1
			var entity:="test_"+str(n)
			var snap={"id":entity,"species_id":id,"visual_detail":"far"}
			if id.begins_with("JUV-"):
				snap["taxon_model_id"]=id.trim_prefix("JUV-");snap["life_stage"]="juvenile"
			ck(p.show_entity(snap,Vector3(2,1,4),0.2,"idle"),id+" far actual "+p.get_last_error())
			var state:Dictionary=p.get_entity_visual_state(entity)
			ck(state.get("batched",false) and state.get("mesh_name")==id+"_R2",id+" R2 static batch (not fallback)")
			inspect_batch_slots(p,1,1,id+" far")
			var token:int=p.normal_visual_token(entity)
			var row:=pick_for(p,entity)
			ck(not row.is_empty() and row.get("asset")==id,id+" exact batch picking identity")
			if not row.is_empty():
				var manager=p.get_node("V1StaticFauna")
				var visible:Variant=manager.actor_transform(entity)
				ck(visible is Transform3D,id+" actor slot transform")
				if visible is Transform3D:
					ck(close(visible.origin,row.transform.origin),id+" logical batch vs pick transform")
				if DisplayServer.get_name()!="headless":
					var uploaded:Variant=manager.uploaded_actor_transform(entity)
					ck(uploaded is Transform3D and close(uploaded.origin,row.transform.origin),id+" uploaded GPU slot transform")
			ck(p.show_entity(snap,Vector3(260,1,-3),0.6,"idle"),id+" cross-sector")
			ck(p.normal_visual_token(entity)==token and token!=0,id+" stable actor wrapper")
			inspect_batch_slots(p,1,1,id+" moved")
			snap["visual_detail"]="mid"
			ck(p.show_entity(snap,Vector3.ZERO,0.0,"idle"),id+" middle")
			state=p.get_entity_visual_state(entity)
			ck(state.get("batched",false) and state.get("mesh_name")==id+"_R1",id+" R1 static batch")
			inspect_batch_slots(p,1,1,id+" mid")
			snap["visual_detail"]="near"
			ck(p.show_entity(snap,Vector3.ZERO,0.0,"walk"),id+" near actual animation")
			state=p.get_entity_visual_state(entity)
			ck(not bool(state.get("batched",true)) and state.get("mesh_name")==id+"_R0" and state.get("near",false),id+" near retains original rig")
			ck(state.get("source") in ["native","authored"],id+" near clip actually resolved")
			inspect_batch_slots(p,0,0,id+" near")
			p.remove_entity(entity)
			await process_frame
	ck(n==34,"34 selected active/lifecycle presentations")
	# Genuine repeated same-model herd. 64 entities in one sector should not
	# create 64 independent mesh instances or skeletons.
	var positions:Dictionary={}
	var tokens:Dictionary={}
	for i in 64:
		var id:="herd_"+str(i)
		var pos:=Vector3(2+float(i%8),1.0,2+float(i/8))
		positions[id]=pos
		ck(p.show_entity({"id":id,"species_id":"FAU-000006","visual_detail":"far"},pos,float(i)*0.01,"idle"),id+" create")
		tokens[id]=p.normal_visual_token(id)
	inspect_batch_slots(p,64,1,"herd initial")
	for i in 32:
		var id:="herd_"+str(i)
		var pos:Vector3=positions[id]+Vector3(256,0,0)
		positions[id]=pos
		ck(p.show_entity({"id":id,"species_id":"FAU-000006","visual_detail":"far"},pos,float(i)*0.01,"idle"),id+" move sector")
		ck(p.normal_visual_token(id)==tokens[id],id+" stable on bucket swap")
	inspect_batch_slots(p,64,2,"herd sectors split")
	for i in range(0,64,3):
		var id:="herd_"+str(i)
		p.remove_entity(id);positions.erase(id)
	inspect_batch_slots(p,positions.size(),2,"herd swap-remove")
	var picks:=p.inspection_candidates()
	ck(picks.size()==positions.size(),"pick identities reconcile after swap-remove")
	for row in picks:
		ck(positions.has(row.id),"no stale actor pick")
		var actual:Variant=p.get_node("V1StaticFauna").actor_transform(row.id)
		ck(actual is Transform3D and close(actual.origin,row.transform.origin),str(row.id)+" transform preserved after swap-remove")
		if DisplayServer.get_name()!="headless":
			var uploaded:Variant=p.get_node("V1StaticFauna").uploaded_actor_transform(row.id)
			ck(uploaded is Transform3D and close(uploaded.origin,row.transform.origin),str(row.id)+" uploaded slot preserved after swap-remove")
	p.clear_entities()
	inspect_batch_slots(p,0,0,"all actors gone")
	ck(p.get_visual_counts().active==0,"no leaked actor state")
	p.queue_free();await process_frame
	print("V1_FAUNA_BATCH_QA checks=%d failures=%d models=%d max_bind_delta=%.9f herd_instances=64 herd_batches=1 sector_m=128"%[checks,failures,n,max_bind_delta])
	quit(1 if failures else 0)
