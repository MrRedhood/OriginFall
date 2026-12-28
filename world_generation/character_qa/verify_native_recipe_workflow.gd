extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const Guide=preload("res://game/scripts/native_recipe_guide.gd")
var checked:=0
var failed:=0
func ck(value:bool,label:String)->void:
	checked+=1
	if not value:failed+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func step_day(session)->bool:
	var r:Dictionary=session.step(1,32)
	while r.ok and r.pending_days>0:r=session.step(0,32)
	return r.ok
func run()->void:
	var scene=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene)
	await process_frame
	ck(scene.start_world("20261227",true).ok,"Real calibrated native canonical arrival")
	if scene.session.last_state.is_empty():scene.queue_free();quit(1);return
	var session=scene.session
	ck(session.last_state.day==0 and session.last_state.humans==5 and session.settlement_page().rows.is_empty(),"No camp or fabricated starter stock")
	var hash_before:String=session.last_state.hash
	var catalog:Dictionary=session.recipes_native()
	ck(catalog.ok and catalog.rows.size()==17,"Exact native ABI recipe list")
	if not catalog.ok:scene.queue_free();quit(1);return
	var expected:Array=[[0,0,1,1,1,0],[0,0,2,0,0,0],[0,0,0,2,0,0],[0,0,0,0,2,0]]
	for i in expected.size():ck(catalog.rows[i].raw.map(func(x):return int(x))==expected[i],"Exact primitive recipe input row")
	ck(catalog.rows[0].output[0]==1 and catalog.rows[0].labor==2 and not catalog.rows[0].needs_tool,"Hand tool native contract")
	ck(catalog.rows[1].needs_tool and catalog.rows[2].needs_tool,"Split timber and stone have real tool dependency")
	ck(catalog.rows[13].input[12]==1 and catalog.rows[14].special,"Crop chain uses native seeds and plot")
	ck(catalog.rows[15].raw[1]==2 and catalog.rows[15].input[8]==1 and catalog.rows[15].output[13]==2,"Exact native water treatment inputs/outputs")
	ck(session.last_state.hash==hash_before,"Catalog projection pure")
	scene.management_panel.show_page(3);await process_frame;scene.native_recipe_guide.refresh(true)
	ck(scene.native_recipe_guide._offer.disabled,"No camp, cannot offer production")
	ck(not session.propose_processing("1","1",0,60).ok,"Native owner rejects absent camp")
	ck(not session._request("processing_offer 1 1 17 60").ok,"Unknown recipe rejected at native bridge")
	ck(not session._request("processing_page 1 21").ok,"Unbounded history page rejected at native bridge")
	var partial:Dictionary=session.step(1,1)
	ck(partial.ok and partial.pending_days>0,"Actual partial-day native work")
	var partial_hash:String=session.last_state.hash
	ck(not session.recipes_native().ok and session.recipes_native().get("status")==3,"Catalog reads require completed-day authority")
	ck(not session.propose_processing("1","1",0).ok and session.propose_processing("1","1",0).get("status")==3,"Native processing proposal rejects incomplete day")
	ck(session.last_state.hash==partial_hash,"Invalid and busy actions preserve partial world")
	while partial.ok and partial.pending_days>0:partial=session.step(0,32)
	ck(partial.ok,"Finish actual partial founder day")
	for day in range(2,4):ck(step_day(session),"Advance actual founder day")
	scene._refresh_complete()
	var page:Dictionary=session.settlement_page()
	ck(page.ok and page.rows.size()==1 and page.rows[0].autonomous and page.rows[0].founded_day==3,"Actual unassisted camp on day3")
	if not page.ok or page.rows.is_empty():scene.queue_free();quit(1);return
	var site_id:String=page.rows[0].id
	var site:Dictionary=session.production_site(site_id)
	ck(site.ok and site.raw.all(func(x):return int(x)==0) and site.goods.all(func(x):return int(x)==0),"Camp begins without fabricated communal materials")
	ck(not site.shelter_present and not site.storage_present and not site.crop_present,"Facilities not fabricated")
	var site_hash:String=session.last_state.hash
	ck(session.processing_page().rows.is_empty() and session.production_site(site_id).ok and session.refresh_state().hash==site_hash,"Read-only production site and history preserve actual hash")

	var actor:=""
	var task_ids:Array[String]=[]
	# The test tries real local adult addresses, but the native owner validates
	# actual membership. Runtime UI uses the one selected resident, not a loop.
	for id in ["1","2","3","4","5"]:
		var offer:Dictionary=session.propose_supply(id,site_id,2,4,80)
		if offer.ok:actor=id;task_ids.append(offer.task);break
	ck(not actor.is_empty(),"Actual member posts wood supply proposal voluntarily")
	if actor.is_empty():scene.queue_free();quit(1);return
	for input in [[3,3,75],[4,3,70]]:
		var r:Dictionary=session.propose_supply(actor,site_id,input[0],input[1],input[2])
		ck(r.ok,"Actual settlement supply task");if r.ok:task_ids.append(r.task)
	var missing:Dictionary=session.propose_processing(actor,site_id,0,60)
	ck(not missing.ok and missing.get("status")==6,"Insufficient settlement material rejected transactionally")
	var material_day:=-1
	var posted_actor:=actor
	for day in range(4,121):
		if not step_day(session):ck(false,"Actual daily step");break
		site=session.production_site(site_id)
		if site.ok and site.raw[2]>=1 and site.raw[3]>=1 and site.raw[4]>=1:
			# Confirm a co-located actual member with real native offer acceptance.
			# Cancel the first empty-progress job to exercise exact return.
			for id in [actor,"1","2","3","4","5"]:
				var r:Dictionary=session.propose_processing(id,site_id,0,65)
				if r.ok:
					posted_actor=id;material_day=day
					var reserved:Dictionary=session.production_site(site_id)
					ck(int(site.raw[2])-int(reserved.raw[2])==1 and int(site.raw[3])-int(reserved.raw[3])==1 and int(site.raw[4])-int(reserved.raw[4])==1,"Exact reservation")
					var jobs:Dictionary=session.processing_page()
					ck(jobs.ok and jobs.rows.back().worker=="0" and jobs.rows.back().progress==0 and jobs.rows.back().state==1,"Posting does not assign worker or finish")
					var duplicate:Dictionary=session.propose_processing(id,site_id,0,65)
					ck(not duplicate.ok and duplicate.get("status")==1,"Duplicate open proposal rejected")
					ck(session.cancel_processing(id,r.job).ok,"Native cancellation")
					ck(session.production_site(site_id).raw==site.raw,"Exact returned reserved stock")
					break
			if material_day>0:break
	ck(material_day>0,"Autonomous supply work provided processing materials")
	if material_day<0:scene.queue_free();quit(1);return
	scene._refresh_complete();scene.select_site(site_id);scene.select_citizen(posted_actor)
	scene.management_panel.show_page(3);await process_frame;scene.native_recipe_guide.refresh(true)
	ck(not scene.native_recipe_guide._offer.disabled,"Guide shows actual material/cell readiness")
	var initial_jobs:Dictionary=session.processing_page()
	var before_propose:String=session.last_state.hash
	scene.native_recipe_guide._offer.pressed.emit()
	var after_jobs:Dictionary=session.processing_page()
	ck(after_jobs.ok and int(after_jobs.total)==int(initial_jobs.total)+1,"Real guide emits exactly one native processing proposal")
	ck(before_propose!=session.last_state.hash,"Proposal is native mutation")
	var job:Dictionary=after_jobs.rows.back()
	ck(job.recipe==0 and job.state==1 and job.worker=="0","Real open native job with no assigned worker")
	var saved_path:=ProjectSettings.globalize_path("user://native_recipe_checkpoint")
	var saved:Dictionary=session.save_checkpoint(saved_path)
	ck(saved.ok,"Native processing checkpoint during open reservation")
	var replay=Session.new();ck(replay.load_checkpoint(saved_path).ok and replay.last_state.hash==session.last_state.hash,"Open reservation and job state restore exact hash")
	var worked:=-1;var completed:=-1;var refused:=0;var working_actor:=""
	for count in range(1,91):
		if not step_day(session) or not step_day(replay):ck(false,"Native actual work/replay advancement");break
		ck(session.last_state.hash==replay.last_state.hash,"Deterministic independent checkpoint continuation")
		var p:Dictionary=session.processing_page()
		job=p.rows.back()
		refused=int(job.refusals)
		if worked<0 and int(job.progress)>0:
			worked=int(session.last_state.day);working_actor=str(job.worker)
		if int(job.state)==2:
			completed=int(session.last_state.day);break
	ck(completed>material_day and worked>material_day and not working_actor.is_empty() and working_actor!="0","Actual recipe takes time and native voluntary labor")
	site=session.production_site(site_id)
	ck(site.ok and int(site.goods[0])==1 and job.state==2,"Native completed hand tool output appears in settlement stock")
	ck(not session.cancel_processing(posted_actor,job.id).ok,"Completed job cannot be cancelled/refunded twice")
	ck(session.processing_page().rows.back().refusals==refused,"Actual refusal count retained")
	print("NATIVE RECIPE material_day=",material_day," worked=",worked," complete=",completed," refusals=",refused," worker=",working_actor," hash=",session.last_state.hash)
	# A separate actual canonical seed provides a repeatable refusal case.
	# No starting stock, externally supplied worker, or patched simulator.
	var refusal_world=Session.new();ck(refusal_world.start("2",true).ok,"Second actual canonical refusal world")
	var refusal_site:=""
	for day in range(1,41):
		if not step_day(refusal_world):break
		var sites:Dictionary=refusal_world.settlement_page()
		if sites.ok and not sites.rows.is_empty():refusal_site=sites.rows[0].id;break
	ck(not refusal_site.is_empty(),"Second canonical world founds independent site")
	var refusal_actor:=""
	if not refusal_site.is_empty():
		for id in ["1","2","3","4","5"]:
			if refusal_world.propose_supply(id,refusal_site,2,4,80).ok:refusal_actor=id;break
		ck(not refusal_actor.is_empty(),"Actual refusal scenario supply proposer")
	if not refusal_actor.is_empty():
		ck(refusal_world.propose_supply(refusal_actor,refusal_site,3,3,75).ok and refusal_world.propose_supply(refusal_actor,refusal_site,4,3,70).ok,"Refusal scenario actual supply tasks")
		var refusal_job:=""
		for day in range(1,121):
			if not step_day(refusal_world):break
			var stocks:Dictionary=refusal_world.production_site(refusal_site)
			if stocks.ok and stocks.raw[2]>=1 and stocks.raw[3]>=1 and stocks.raw[4]>=1:
				for id in ["1","2","3","4","5"]:
					var request:Dictionary=refusal_world.propose_processing(id,refusal_site,0,65)
					if request.ok:refusal_job=request.job;break
				if not refusal_job.is_empty():break
		ck(not refusal_job.is_empty(),"Second real proposal reserves gathered material")
		if not refusal_job.is_empty():
			var observed:Dictionary={}
			for day in range(1,61):
				if not step_day(refusal_world):break
				var current:Dictionary=refusal_world.processing_page().rows.back()
				if current.refusals>0:observed=current;break
			ck(not observed.is_empty() and observed.state==1 and observed.worker=="0" and observed.progress==0,"Actual native citizen refused processing while reservation remains")
			var remaining:Dictionary=refusal_world.production_site(refusal_site)
			ck(int(remaining.goods[0])==0,"Refusal does not fabricate output")
			print("NATIVE RECIPE REFUSAL day=",refusal_world.last_state.day," observed=",observed.get("refusals",0))
	scene.queue_free();await process_frame
	print("NATIVE RECIPE WORKFLOW checks=",checked," failed=",failed)
	quit(1 if failed else 0)
