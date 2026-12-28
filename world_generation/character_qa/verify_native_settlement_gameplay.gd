extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const Preview=preload("res://game/scripts/native_canonical_preview.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func cleanup(path:String):
	var dir:=DirAccess.open(path)
	if dir!=null:
		for name in dir.get_files():dir.remove(name)
func run():
	var fixture:=OS.get_environment("ORIGINFALL_QA_SETTLEMENT_FIXTURE")
	ck(fixture.is_absolute_path() and Session.available(),"actual native test-only camp fixture provided")
	if failures:quit(1);return
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("20261227").ok,"actual canonical founders start")
	var starting:Dictionary=scene.session.autonomy_status()
	ck(starting.ok and not starting.autonomy and not starting.camp_reserves,"native policy defaults off")
	ck(scene.settlements.is_empty() and scene.site_markers.is_empty(),"no fabricated settlement")
	ck(not scene.toggle_camp_provisioning(true).ok,"native camp requires autonomy")
	ck(scene.toggle_settlement_autonomy(true).ok and scene.toggle_camp_provisioning(true).ok,"actual native optional settlement and reserve policies")
	var policies:Dictionary=scene.session.autonomy_status()
	ck(policies.autonomy and policies.camp_reserves,"native policy state persists")
	ck(scene.toggle_settlement_autonomy(false).ok and not scene.session.autonomy_status().camp_reserves,"native disables provisioning when autonomy disabled")
	ck(scene.load_world(fixture).ok,"actual test-only pre-established native checkpoint")
	ck(scene.settlements.size()==1 and scene.site_markers.size()==1 and scene.selected_site_id=="1","bounded site page and exact marker")
	var initial:Dictionary=scene.settlements["1"]
	ck(initial.name=="QA Camp" and initial.members==5 and not initial.autonomous and not initial.shelter and initial.project==0,"native test site properties")
	ck(initial.raw.all(func(x):return int(x)==0) and initial.goods.all(func(x):return int(x)==0),"no injected inventory")
	ck(scene.site_markers["1"].position.x==Preview.native_position(initial.native_cell).x and scene.site_markers["1"].position.z==Preview.native_position(initial.native_cell).z,"native site cell exact")
	ck(not scene.propose_selected(1).ok,"construction cannot reserve absent materials")
	ck(scene.select_citizen("1") and scene.select_site("1"),"actual proposer and actual site")
	var tasks:Array[String]=[]
	for item in [[2,12,80],[3,6,70],[4,4,60]]:
		var posted:Dictionary=scene.post_supply_selected(item[0],item[1],item[2])
		ck(posted.ok,"native supply proposal")
		if posted.ok:
			tasks.append(posted.task)
			var status:Dictionary=scene.session.supply_status(posted.task)
			ck(status.ok and status.progress==0 and status.required==item[1],"actual pending supply task")
	var accepted_day:=-1;var finish_day:=-1
	for day in range(1,91):
		var progress:Dictionary=scene.session.step(1,512)
		if not progress.ok:ck(false,"native simulation step");break
		while progress.pending_days>0:progress=scene.session.step(0,512)
		var page:Dictionary=scene.session.settlement_page()
		if not page.ok or page.rows.size()!=1:ck(false,"actual native settlement after step");break
		var site:Dictionary=page.rows[0]
		if accepted_day<0 and site.raw[2]>=10 and site.raw[3]>=4 and site.raw[4]>=2:
			for id in ["1","2","3","4","5"]:
				scene.selected_id=id
				var result:Dictionary=scene.propose_selected(1)
				if result.ok:
					accepted_day=day
					var pending:Dictionary=scene.session.settlement_page().rows[0]
					ck(pending.project==1 and pending.work==0 and pending.required==12 and not pending.shelter,"actual escrow starts unfinished native work")
					ck(int(site.raw[2])-int(pending.raw[2])==10 and int(site.raw[3])-int(pending.raw[3])==4 and int(site.raw[4])-int(pending.raw[4])==2,"native conserved reservation exactly")
					break
		if site.shelter:finish_day=day;break
	ck(accepted_day>0 and finish_day>accepted_day,"actual autonomous collection enabled shelter; real labor takes time")
	if accepted_day>0:print("NATIVE_SHELTER accepted_day=",accepted_day," completed_day=",finish_day)
	var task_completed:=0
	for id in tasks:
		var state:Dictionary=scene.session.supply_status(id)
		if state.ok and state.state==2:task_completed+=1
	ck(task_completed>=1,"actual voluntary native task completed")
	scene._refresh_complete()
	ck(scene.settlements["1"].shelter and scene.site_markers.has("1"),"actual completed native shelter marker (not fabricated building)")
	var checkpoint:=ProjectSettings.globalize_path("user://native_settlement_extension_test")
	cleanup(checkpoint)
	var saved:Dictionary=scene.save_world(checkpoint);ck(saved.ok,"actual native settlement checkpoint")
	var loaded:Dictionary=scene.load_world(checkpoint)
	ck(loaded.ok and scene.session.last_state.hash==saved.hash and scene.settlements["1"].shelter,"native shelter and settlement persist exact hash")
	cleanup(checkpoint);scene.queue_free();await process_frame;await process_frame
	print("NATIVE_SETTLEMENT_GAMEPLAY checks=",checks," failures=",failures)
	quit(1 if failures else 0)
