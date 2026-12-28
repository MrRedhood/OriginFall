extends SceneTree
const Inspector=preload("res://game/scripts/native_resident_inspector.gd")
var checks:=0
var failures:=0
func ck(value:bool,label:String)->void:
	checks+=1
	if not value:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func step_day(session)->bool:
	var r:Dictionary=session.step(1,32)
	while r.ok and r.pending_days>0:r=session.step(0,32)
	return r.ok
func run()->void:
	var scene=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("20261227").ok,"Actual zero-stock canonical resident scene")
	var s=scene.session
	if s.last_state.is_empty():scene.queue_free();quit(1);return
	ck(scene.select_citizen("1"),"Select canonical Om")
	var p:Dictionary=s.resident_profile("1")
	ck(p.ok and p.name=="Om" and int(p.age)==18 and int(p.health)==100 and int(p.fatigue)==0 and int(p.injury)==0 and int(p.illness)==0,"Actual copied identity and vitals")
	ck(p.destination==null and p.practice==null and p.active_processing==null,"No invented destination, occupation or job")
	ck(p.resources.ok and p.resources.rows.all(func(x):return x.native_amount==0),"No invented owned inventory")
	ck(scene._detail.text.contains("Om • ID 1 • Age 18") and scene._detail.text.contains("Health 100/100") and scene._detail.text.contains("Fatigue 0/100"),"Selected resident profile actually renders")
	ck(scene._detail.text.contains("Hunger / thirst meters not exposed") and scene._detail.text.contains("Decision cause, alternatives and utility scores unavailable") and scene._detail.text.contains("Occupation / other individual task assignments: not exposed"),"Honest unavailable canonical ABI fields")
	ck(scene._detail.text.contains("Goal: None recorded") and scene._detail.text.contains("No current native travel destination"),"No invented goal or travel")
	var hash_before:String=s.last_state.hash
	var queries:int=s.resident_profile_queries
	for i in 10:scene._refresh_details(false)
	ck(s.resident_profile_queries==queries and s.refresh_state().hash==hash_before,"Repeated unchanged selected profile is cached and pure")
	scene.management_panel.show_page(2)
	ck(scene.select_citizen("2") and s.resident_profile_queries==queries,"Hidden Residents inspector does not query")
	scene.management_panel.show_page(0)
	ck(scene._detail.text.contains("Mira • ID 2") and s.resident_profile_queries==queries+1,"Opening Residents refreshes exact selected profile")
	scene.select_citizen("1")

	p.raw[0]=999
	ck(int(s.resident_profile("1").raw[0])==0,"Copied cache cannot mutate authoritative inventory")
	ck(not s._request("resident 9999999").ok and not s._request("resident 1 2").ok,"Unknown/malformed native inspector IDs rejected")
	var wrong:Dictionary=scene.raw_rows["2"]
	ck(Inspector.describe(wrong,s.resident_profile("1"),"Unknown").contains("matching completed-day"),"Mismatched copied receipt is never rendered")
	for id in ["2","3","4","5","1"]:
		ck(scene.select_citizen(id) and scene._detail.text.contains(scene.raw_rows[id].display_name),"Actual selected identity switches")
	var reply:Dictionary=scene.suggest_selected(Vector2i(0,-33))
	ck(reply.ok and int(reply.reply)==1,"Actual autonomous travel suggestion accepts")
	p=s.resident_profile("1")
	ck(p.destination!=null and int(p.destination.x)==0 and int(p.destination.y)==-33 and scene._detail.text.contains("Native destination: cell (0, -33)"),"Accepted real route visible immediately without claiming actual movement")
	ck(int(p.cell_y)==0,"Destination distinct from current actual location")
	var partial:Dictionary=s.step(1,1)
	ck(partial.ok and partial.pending_days>0,"Actual partial native day")
	queries=s.resident_profile_queries
	scene._refresh_details(false)
	ck(scene._detail.text.contains("waits for a completed native day") and not s.resident_profile("1").ok and s.resident_profile_queries==queries,"No selected-profile native query while pending")
	ck(s._request("resident 1").get("status")==3,"Native bridge rejects incomplete day")
	while partial.ok and partial.pending_days>0:partial=s.step(0,32)
	ck(partial.ok and scene._refresh_complete(),"Complete authoritative travel day")
	p=s.resident_profile("1")
	var actual:Dictionary=scene.raw_rows["1"]
	ck(int(p.cell_y)!=0 and int(actual.goal) in range(13) and int(actual.plan_status) in range(5),"Actual timed travel and public objective state")
	ck(scene._detail.text.contains("Goal: "+Inspector.GOALS[int(actual.goal)]) and scene._detail.text.contains(Inspector.PLAN_STATES[int(actual.plan_status)]),"Actual public goal/plan status shown")
	ck(int(actual.purpose_progress)<=int(actual.purpose_required),"Bounded actual purpose progress")
	var save_path:=ProjectSettings.globalize_path("user://native_resident_profile_checkpoint")
	var save:Dictionary=scene.save_world(save_path)
	ck(save.ok and scene.load_world(save_path).ok,"Actual travel profile checkpoint reload")
	ck(scene.session.last_state.hash==save.hash and scene.select_citizen("1"),"Exact state restored, selected identity retained")
	var restored:Dictionary=scene.session.resident_profile("1")
	ck(restored.destination==p.destination and restored.cell_y==p.cell_y and restored.health==p.health and restored.fatigue==p.fatigue,"Travel/vitals preserved by native checkpoint")
	scene.queue_free();await process_frame

	# Separate native world with optional autonomous founding/reserves enabled.
	# Supply and processing proposals use real actors and actual stock only;
	# no fixture inventory, forced establishment or worker assignment.
	var camp=load("res://native_canonical_preview.tscn").instantiate();root.add_child(camp);await process_frame
	ck(camp.start_world("20261227",true).ok,"Actual independent canonical camp scenario")
	s=camp.session
	ck(step_day(s) and camp._refresh_complete(),"Native voluntary gathering day")
	var gatherer:Dictionary={}
	for id in ["1","2","3","4","5"]:
		var owned:Dictionary=s.resident_profile(id)
		if owned.ok and int(owned.raw[0])>0:gatherer=owned;break
	ck(not gatherer.is_empty() and camp.select_citizen(gatherer.owner_id) and camp._detail.text.contains("Food: "+str(int(gatherer.raw[0]))),"Actually gathered owned food appears in selected profile")
	for i in 2:ck(step_day(s),"Complete founding day")
	ck(camp._refresh_complete() and camp.settlements.size()==1,"Actual native day3 camp")
	if camp.settlements.is_empty():camp.queue_free();quit(1);return
	var site_id:String=str(camp.settlements.keys()[0]);var actor:=""
	for id in ["1","2","3","4","5"]:
		if s.propose_supply(id,site_id,2,4,80).ok:actor=id;break
	ck(not actor.is_empty(),"Actual local member offers supply")
	if actor.is_empty():camp.queue_free();quit(1);return
	ck(s.propose_supply(actor,site_id,3,3,75).ok and s.propose_supply(actor,site_id,4,3,70).ok,"Additional voluntary native supply work")
	var posted:Dictionary={};var proposer:=""
	for i in range(120):
		if not step_day(s):break
		var stock:Dictionary=s.production_site(site_id)
		if stock.ok and stock.raw[2]>=1 and stock.raw[3]>=1 and stock.raw[4]>=1:
			for id in [actor,"1","2","3","4","5"]:
				var q:Dictionary=s.propose_processing(id,site_id,0,65)
				if q.ok:posted=q;proposer=id;break
			if not posted.is_empty():break
	ck(not posted.is_empty(),"Actual processing proposal reserved locally gathered material")
	if posted.is_empty():camp.queue_free();quit(1);return
	# Repost via exact valid native cancellation, reproducing verified day35
	# natural lease fixture without inserting a worker.
	ck(s.cancel_processing(proposer,posted.job).ok,"Cancel first unworked native request")
	posted=s.propose_processing(proposer,site_id,0,65)
	ck(posted.ok,"Repost actual production request")
	var worker_profile:Dictionary={};var worker_id:=""
	for i in range(1,61):
		if not step_day(s):break
		var page:Dictionary=s.processing_page()
		var job:Dictionary=page.rows.back()
		if job.worker!="0" and job.state==1:
			worker_id=job.worker;worker_profile=s.resident_profile(worker_id);break
		if job.state==2:break
	ck(not worker_profile.is_empty() and worker_profile.active_processing!=null and worker_profile.active_processing.id==posted.job and worker_profile.processing_window<=20,"Actual native processing worker lease found in bounded history")
	ck(camp._refresh_complete() and camp.select_citizen(worker_id),"Select actual native worker")
	ck(camp._detail.text.contains("Actual processing lease: Primitive hand tool") and camp._detail.text.contains("job #"+str(posted.job)),"Actual lease shown, not inferred from goal")
	var task_hash:String=s.last_state.hash
	queries=s.resident_profile_queries
	for i in 10:camp._refresh_details(false)
	ck(s.refresh_state().hash==task_hash and s.resident_profile_queries==queries,"Actual worker profile cached without state mutation")
	for i in range(1,20):
		if not step_day(s):break
		if int(s.processing_page().rows.back().state)==2:break
	ck(s.processing_page().rows.back().state==2 and s.resident_profile(worker_id).active_processing==null,"Completed native job no longer presented as active lease")
	print("NATIVE RESIDENT INSPECTOR checks=",checks," failures=",failures," actual_worker=",worker_id," day=",s.last_state.day," hash=",s.last_state.hash)
	camp.queue_free();await process_frame
	quit(1 if failures else 0)
