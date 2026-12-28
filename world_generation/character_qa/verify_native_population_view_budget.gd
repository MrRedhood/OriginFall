extends SceneTree
## Real public-ABI rows from a separate shared-world synthetic C harness.
## Headless presentation stress; not canonical gameplay, not GPU/device FPS.
const Adapter=preload("res://game/scripts/originai_citizen_page_adapter.gd")
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const Presenter=preload("res://game/scripts/citizen_visual_presenter.gd")
const Budget=preload("res://game/scripts/citizen_render_budget.gd")
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func ready(p:Presenter,recipe:Dictionary)->bool:
	if not p.request(recipe).ok:return false
	var end:=Time.get_ticks_msec()+15000
	while not p.pending.is_empty() and Time.get_ticks_msec()<end:
		await process_frame
		if not p.poll().ok:return false
	return p.pending.is_empty()
func run()->void:
	var file:=OS.get_environment("ORIGINFALL_QA_POPULATION_VIEWS")
	if file.is_empty() or not FileAccess.file_exists(file):
		ck(false,"Real native ABI snapshot fixture required");quit(1);return
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string(file))
	ck(doc is Dictionary and doc.get("schema")==1 and doc.get("scenarios",[]).size()==3,"Three genuine shared-world populations")
	if failures:quit(1);return
	var resolver:=Resolver.new()
	ck(resolver.load_catalog(),"Actual checked visual registry")
	var container:=Node3D.new();root.add_child(container)
	for i in range(3):
		var scenario:Dictionary=doc.scenarios[i]
		var expected:int=[100,1000,10000][i]
		ck(scenario.scenario==1 and int(scenario.population_initial)==expected and int(scenario.population_records)==expected and int(scenario.day)==1,"Explicit shared synthetic world "+str(expected))
		ck(scenario.native_hash_read_only and scenario.save_replay_exact and str(scenario.native_hash).length()==64,"Native page did not mutate hash and exact checkpoint")
		var decoded:=Adapter.decode(scenario)
		ck(decoded.ok and decoded.rows.size()>0 and decoded.rows.size()+decoded.unsupported.size()==int(scenario.page_records),"Bounded actual ABI page")
		if not decoded.ok or decoded.rows.is_empty():continue
		var records:Array=[]
		var by_id:Dictionary={}
		var origin:Vector2i=decoded.rows[0].native_cell
		for row in decoded.rows:
			var cell:Vector2i=row.native_cell-origin
			var projected:Dictionary=row.duplicate()
			projected.position_m=Vector3(float(cell.x)*100.0,0,float(cell.y)*100.0)
			records.append(projected);by_id[row.entity_id]=projected
		for quality in range(3):
			var presenter:=Presenter.new()
			var started:=Time.get_ticks_usec()
			var plan:=Budget.choose(records,Vector3.ZERO,quality,str(records[0].entity_id))
			ck(plan.ok and plan.rows.size()==records.size() and plan.actors<=Budget.MAX_VISIBLE[quality] and plan.close<=Budget.MAX_CLOSE[quality] and plan.worst_case_triangles<=Budget.TRIANGLE_BUDGET[quality],"Actual page bounded LOD plan "+str(quality))
			if not plan.ok:continue
			var actors:Array[Node3D]=[]
			for row in plan.rows:
				if row.tier=="marker":continue
				var actual:Dictionary=by_id[row.entity_id]
				var recipe:=resolver.resolve(actual,decoded.world_key,row.tier)
				ck(recipe.ok,"Name/id-preserving actual recipe")
				if not recipe.ok:continue
				ck(recipe.entity_id==actual.entity_id and recipe.display_name==actual.display_name,"Native identity/name preserved")
				if not await ready(presenter,recipe):
					ck(false,"Actual source GLB not loaded");continue
				var made:=presenter.instantiate_ready(recipe)
				ck(made.ok,"Real imported actor instantiated")
				if not made.ok:continue
				var actor:Node3D=made.actor
				actor.position=actual.position_m;container.add_child(actor);actors.append(actor)
			var active:=presenter.active_budget()
			ck(active.actors==actors.size() and active.actors==plan.actors and active.triangles<=plan.worst_case_triangles and active.close==plan.close,"Actual imported meshes respect computed caps")
			ck(presenter.packs.size()<=Presenter.MAX_PACKS,"Actual six-pack LRU bound")
			print("NATIVE_POPULATION_VIEW_METRIC ",JSON.stringify({"population":expected,"bounded_native_page":int(scenario.page_records),"supported":records.size(),"quality":quality,"actual_actors":active.actors,"close_actors":active.close,"actual_triangles":active.triangles,"model_packs":presenter.packs.size(),"presentation_setup_ms":float(Time.get_ticks_usec()-started)/1000.0,"native_hash":scenario.native_hash}))
			# Match actual NativeCitizenView disposal: detach instances before
			# queuing destruction, then let Godot flush the render lifecycle
			# before releasing shared mesh/material cache references.
			for actor in actors:
				Presenter.retire_overrides(actor)
				container.remove_child(actor)
				actor.queue_free()
			await process_frame
			await process_frame
			ck(presenter.active_budget().actors==0,"No retained active objects after teardown")
			presenter.clear_cache()
	container.queue_free()
	await process_frame
	await process_frame
	print("NATIVE_POPULATION_VIEW_BUDGET checks=",checks," failures=",failures)
	quit(1 if failures else 0)
