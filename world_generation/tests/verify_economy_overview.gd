extends SceneTree
const Catalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
const EconomyProjection=preload("res://game/scripts/economy_ledger_view.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(v:bool,label:String)->void:
	checks+=1
	if not v:failures+=1;push_error(label)
func frames(n:int=4)->void:
	for i in n:await process_frame
func project(p,view,identity:String="owner",mode:String="stock",query:String="",offset:int=0,day:int=0)->Dictionary:
	var row:Dictionary=view.page(p,identity,true,day,mode,query,offset)
	var rounds:=0
	while row.get("building",false) and rounds<1000:
		row=view.page(p,identity,true,day,mode,query,offset);rounds+=1
	return row
func owner_tests()->void:
	var cat:=Catalog.new();var p:=Production.new(cat);var view=EconomyProjection.new()
	ck(p.credit_external("hazelnut",50,"gather:42:manual:1"),"Finite explicit original receipt")
	ck(p.reserve_inputs({"hazelnut":10},"cache:BUILD-00000001:1"),"Existing local cache lot escrow")
	ck(p.reserve_inputs({"hazelnut":7},"build:BUILD-00000002:stage:0"),"Existing construction input reserve")
	ck(p.reserve_inputs({"hazelnut":5},"cultivate:42:PLOT-00001:seed") and p.consume_reservation("cultivate:42:PLOT-00001:seed"),"Actual consumed seed receipt")
	ck(p.credit_external("oak_log",20,"loose:42:manual:2"),"Actual stock receipt")
	ck(p.start("split_oak_log","BUILDJOB-00000001","BLD-000133",["wood.basic"],2,"Stone Age","BUILD-00000003"),"Real production job")
	ck(p.advance_budget(2,100).complete and p.job("BUILDJOB-00000001").status=="completed","Actual elapsed labor and output credit")
	ck(p.start("split_oak_log","BUILDJOB-00000002","BLD-000133",["wood.basic"],1,"Stone Age","BUILD-00000003"),"Second genuine active job")
	var before:=JSON.stringify(p.snapshot()).sha256_text()
	var v:=project(p,view,"owner","stock","hazelnut")
	ck(v.ok and v.settled and v.matches==1 and v.rows[0].available==28 and v.rows[0].reserved==7 and v.rows[0].local==10 and v.rows[0].owned==45,"Exact available/held/local/owned partition; consumed excluded")
	var oak:=project(p,view,"owner","stock","oak_log")
	ck(oak.rows[0].available==0 and oak.rows[0].reserved==10 and oak.rows[0].owned==10,"Reserved crafting input not available")
	var finished:=project(p,view,"owner","stock","green_firewood")
	ck(finished.rows[0].owned==8 and finished.rows[0].available==8,"Actual completed output credited; pending output not owned")
	var flows:=project(p,view,"owner","flows")
	ck(flows.flow_total==7 and flows.rows.size()==7,"External + nonproduction receipts + jobs, no duplicate production receipt rows")
	var completed:Dictionary={}
	var consumption:Dictionary={}
	for row in flows.rows:
		if row.id=="BUILDJOB-00000001":completed=row
		if row.id=="cultivate:42:PLOT-00001:seed":consumption=row
	ck(completed.hour==2 and completed.time_basis=="completion hour" and completed.inputs[0].units==10 and completed.outputs[0].units==8 and completed.recipe=="split_oak_log","Exact production completion hour, input consumption/output credit and recipe identity")
	ck(consumption.status=="Consumed" and consumption.hour==0 and consumption.time_basis.contains("original reservation hour"),"Historical consumption not given fabricated completion time")
	ck(flows.rows.any(func(row):return row.title=="Plant gathering" and row.outputs[0].id=="hazelnut"),"Exact external source family and resource identity")
	v.rows[0].owned=9999
	ck(project(p,view,"owner","stock","hazelnut").rows[0].owned==45 and JSON.stringify(p.snapshot()).sha256_text()==before,"No mutable projection alias or ledger mutation")
	var same_rebuild:int=view.rebuild_count
	for i in 100:project(p,view,"owner","stock","hazelnut")
	ck(view.rebuild_count==same_rebuild and view.work_last_call==0,"100 idle unchanged queries do no ledger rebuild or receipt work")
	var stale:Dictionary=view.page(p,"owner",false,1,"stock","hazelnut",0)
	ck(stale.ok and not stale.settled and stale.day==0 and stale.rows[0].owned==45,"Explicit previous completed snapshot during pending boundary")
	ck(p.release_reservation("cache:BUILD-00000001:1"),"Actual retrieval releases same lot")
	v=project(p,view,"owner","stock","hazelnut")
	ck(v.rows[0].local==0 and v.rows[0].available==38 and v.rows[0].owned==45 and view.rebuild_count==same_rebuild+1,"Revision reflects real retrieval without duplication")
	var p2:=Production.new(cat)
	ck(p2.restore(JSON.parse_string(JSON.stringify(p.snapshot()))),"Real JSON restore")
	var after:=project(p2,view,"restored","stock","hazelnut")
	ck(after.rows[0].owned==45 and after.rows[0].available==38 and after.identity=="restored","Restored projection recomputes exact partition")
	var empty:=Production.new(cat)
	ck(project(empty,view,"new","stock","hazelnut").matches==0,"Different world never displays prior owner's stock")
	# 10,000 actual finite external receipts exercise bounded incremental
	# work without creating a giant historical UI list or copying full ledger.
	var stress:=Production.new(cat);var stress_view=EconomyProjection.new()
	for i in 10000:
		if not stress.credit_external("hazelnut",1,"fixture:%05d"%i):ck(false,"Stress finite receipt "+str(i));return
	var stress_hash:=JSON.stringify(stress.snapshot()).sha256_text()
	var rounds:=0;var maximum_usec:=0;var max_entries:=0
	var start:=Time.get_ticks_usec()
	var slice_times:Array[int]=[]
	var done:Dictionary={}
	while rounds<1000:
		var at:=Time.get_ticks_usec()
		done=stress_view.page(stress,"stress",true,0,"flows","",0)
		var duration:=Time.get_ticks_usec()-at
		slice_times.append(duration);maximum_usec=maxi(maximum_usec,duration)
		max_entries=maxi(max_entries,stress_view.work_last_call)
		rounds+=1
		if not done.get("building",false):break
	var scan_usec:=Time.get_ticks_usec()-start
	slice_times.sort()
	var p95:=slice_times[mini(slice_times.size()-1,ceili(slice_times.size()*.95)-1)]
	ck(done.ok and done.flow_total==10000 and done.flow_window==64 and done.rows.size()==8,"Bounded latest 64 of 10,000 actual receipt entries")
	ck(max_entries<=EconomyProjection.MAX_RECORDS_PER_CALL and rounds>20 and maximum_usec>=0,"Bounded incremental work, not full scan per frame")
	ck(done.rows[0].id=="fixture:09999" and done.rows[7].id=="fixture:09992","Deterministic same-hour stable identity ordering")
	ck(project(stress,stress_view,"stress","flows","",56).rows[-1].id=="fixture:09936","Exact newest-window pagination")
	ck(project(stress,stress_view,"stress","stock","hazelnut").rows[0].owned==10000 and stress.audit().valid and JSON.stringify(stress.snapshot()).sha256_text()==stress_hash,"Exact aggregate, conserved read-only receipt scan")
	# A changing revision during a large build invalidates only the candidate.
	var changed_view=EconomyProjection.new()
	var first:Dictionary=changed_view.page(stress,"stress",true,0,"stock","",0)
	ck(first.building and not first.ok,"Never show half-built aggregates as current")
	changed_view.cancel_partial()
	ck(changed_view._index.is_empty() and changed_view._balances.is_empty(),"Closing releases unfinished receipt index")
	first=changed_view.page(stress,"stress",true,0,"stock","",0)
	ck(stress.credit_external("hazelnut",1,"fixture:new"),"Actual revision changes while view builds")
	var invalidated:Dictionary=changed_view.page(stress,"stress",true,0,"stock","hazelnut",0)
	ck(invalidated.retry and not invalidated.building and not invalidated.ok,"Changed ledger yields snapshot allocation until next poll")
	var rebuilt:=project(stress,changed_view,"stress","stock","hazelnut")
	ck(rebuilt.rows[0].owned==10001 and changed_view.rebuild_count==3,"Stale partial projection discarded/restarted, exact ledger result")
	print("ECONOMY_STRESS receipts=10000 slices=",rounds," max_entries=",max_entries," p95_slice_usec=",p95," max_slice_usec=",maximum_usec," scan_usec=",scan_usec)

func ready(scene)->bool:
	return scene.workshop!=null and scene.workshop.ready and scene.living!=null and scene.living.ready_for_life and scene.living.focus_job==null and scene.workshop.synchronized(scene._current_game_day()) and scene.living._at_boundary() and scene.workshop.site_clearance!=null and scene.worker==null
func wait_boundary(scene,day:int=0)->bool:
	var deadline:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<deadline:
		if ready(scene) and scene.workshop.construction.current_day()>=day and scene.living.calendar_target<=0:return true
		await create_timer(.05).timeout
	return false
func click(button:Control)->void:
	var point:=Geometry.point(button,button.size*.5)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,false)
	await frames()
func capture(name:String)->void:
	if OS.get_environment("ECONOMY_CAPTURE").is_empty():return
	var image:=root.get_texture().get_image()
	if image!=null:image.save_png(OS.get_environment("ECONOMY_CAPTURE")+"/"+name+"_%dx%d.png"%[root.size.x,root.size.y])
func find_site(scene,id:String,excluded:Array=[])->Array:
	var w=scene.world;var s=scene.workshop;var c=s.construction
	for x in range(-6,7):
		for z in range(-6,7):
			var ll:Array=w.geodesic(w.anchor_lat,w.anchor_lon,x*12.0,z*12.0)
			if not excluded.is_empty() and w.distance_m(ll[0],ll[1],excluded[0],excluded[1])<20.0:continue
			var q:Dictionary=c.assess(id,ll[0],ll[1],c.current_day(),Session.TECHS,Session.ERA)
			var deadline:=Time.get_ticks_msec()+3500
			while q.get("reason")=="site_clearance_unavailable" and Time.get_ticks_msec()<deadline:
				await create_timer(.03).timeout
				q=c.assess(id,ll[0],ll[1],c.current_day(),Session.TECHS,Session.ERA)
			if q.ok:return ll
	return []
func find_link(panel,kind:String,id:String)->Button:
	for button in panel._buttons:
		if str(button.name).begins_with("EconomyLink_"+kind+"_"+id):return button
	return null
func open_economy(scene)->void:
	await click(scene.hud_layout._needs_button)
	await click(scene.hud_layout._economy_button)
	await frames(5)
func run()->void:
	owner_tests()
	print("ECONOMY_OWNER checks=",checks," failures=",failures)
	if failures or "--owner-only" in OS.get_cmdline_user_args():quit(1 if failures else 0);return
	root.size=Vector2i(960,600);Input.use_accumulated_input=false
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(0,false);scene.enable_development_fixture_before_tree();root.add_child(scene)
	ck(await wait_boundary(scene),"Actual preview ready")
	if failures:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	ck(await wait_boundary(scene),"Actual settled independent workshop")
	var s=scene.workshop;var c=s.construction;var base_day:int=c.current_day()
	var gather_deadline:=Time.get_ticks_msec()+90000
	while scene.chunks.size()<25 and Time.get_ticks_msec()<gather_deadline:await create_timer(.08).timeout
	scene._queue_nearest_tree()
	gather_deadline=Time.get_ticks_msec()+15000
	while not scene.pending_gather.is_empty() and Time.get_ticks_msec()<gather_deadline:await create_timer(.05).timeout
	ck(s.gathering.receipts.size()==1,"Actual finite natural tree harvest creates an economy external receipt")
	var a:Array=await find_site(scene,"BLD-000021")
	var b:Array=await find_site(scene,"BLD-000133",a)
	ck(not a.is_empty() and not b.is_empty(),"Actual two valid geography/vegetation sites")
	if a.is_empty() or b.is_empty():scene.queue_free();quit(1);return
	var owned:Dictionary={"hazelnut":35,"oak_log":20,"acorn":2,"walnut":2,"chestnut":2,"pine_nut":2,"river_gravel":2,"flint":2,"dry_firewood":2,"maple_log":2,"wild_apple":2}
	for id in ["BLD-000021","BLD-000133"]:
		for stage in c.definition(id).stages:
			for resource in stage.materials:owned[resource]=int(owned.get(resource,0))+int(stage.materials[resource])
	for id in owned:ck(s.production.credit_external(id,owned[id],"fixture:economy:"+id),"Explicit development scenario material "+id)
	var cache:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000021","lat":a[0],"lon":a[1],"accept_conditional":true},base_day)
	var yard:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000133","lat":b[0],"lon":b[1],"accept_conditional":true},base_day)
	ck(cache.ok and yard.ok,"Actual normal construction placement")
	if not cache.ok or not yard.ok:scene.queue_free();quit(1);return
	scene.living.request_days(8)
	ck(await wait_boundary(scene,base_day+8),"Actual eight game-days normal labor")
	ck(c.is_operational(cache.instance.id) and c.is_operational(yard.instance.id),"Actual two complete structures")
	var d:int=c.current_day()
	scene._jump(a[0],a[1])
	ck(await wait_boundary(scene,d),"Actual camera reaches cache")
	ck(scene._workshop_command({"api":1,"action":"cache_deposit","instance_id":cache.instance.id,"resource_id":"hazelnut","units":10,"serial":1}).ok,"Actual local basket ownership transfer")
	ck(scene._workshop_command({"api":1,"action":"quota_set","station":yard.instance.id,"recipe":"split_oak_log","output":"green_firewood","target":16,"workers":1}).ok,"Actual repeat target")
	ck(scene._workshop_command({"api":1,"action":"start_recipe","instance_id":yard.instance.id,"recipe_id":"split_oak_log","workers":1}).ok,"Actual first production job")
	scene.living.request_days(1)
	ck(await wait_boundary(scene,d+1),"Completed first production and next actual quota attempt")
	ck(s.production.available("green_firewood")==8 and s.quota_view()[0].incoming==8,"Actual completed and future output distinct")
	var before:=JSON.stringify([s.production.snapshot(),s.construction.snapshot(),s.quotas.snapshot()]).sha256_text()
	for size_value in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=size_value;await frames(8)
		await open_economy(scene)
		var ui=scene.hud_layout._economy_panel
		ck(scene.hud_layout._economy_dialog.visible and not scene.hud_layout._needs_dialog.visible,"Actual Needs → Economy modal visible")
		ck(ui._view.get("settled",false),"Actual completed ledger view")
		var card:Control=scene.hud_layout._modal_cards[scene.hud_layout._economy_dialog]
		var top_left:=Geometry.point(card,Vector2.ZERO);var bottom_right:=Geometry.point(card,card.size)
		ck(top_left.x>=0 and top_left.y>=0 and bottom_right.x<=root.size.x+1 and bottom_right.y<=root.size.y+1,"Economy card within physical display")
		ck(ui._compact==(size_value.x==640),"Responsive economy layout orientation")
		var scroll_height:=Geometry.point(ui._scroll,ui._scroll.size).y-Geometry.point(ui._scroll,Vector2.ZERO).y
		ck(scroll_height>=120.0,"Readable economy scroll body at physical screen size")
		for button in ui._tabs+[ui._next,ui._previous]:
			ck((Geometry.point(button,button.size)-Geometry.point(button,Vector2.ZERO)).y>=44,"Economy physical touch targets")
		ck(scene._economy_ledger._published.flows.any(func(row):return row.title=="Plant gathering" and row.id.begins_with("gather:")),"Actual gameplay gather receipt included in economy history")
		ui._choose("stock");ui._search.text="";ui._search.text_changed.emit("")
		ck(ui._view.matches>8 and not ui._next.disabled,"Actual owned stock paged")
		await click(ui._next)
		ck(ui._view.offset==8,"Physical page navigation")
		await click(ui._previous)
		ui._search.text="hazelnut";ui._search.text_changed.emit("hazelnut");await frames(4)
		ck(ui._view.matches==1 and ui._view.rows[0].available==25 and ui._view.rows[0].local==10 and ui._view.rows[0].owned==35,"UI exact cache/available partition")
		if OS.get_environment("ECONOMY_CAPTURE")!="":
			ui._scroll.scroll_vertical=0;await frames(4);capture("stocks")
		var link:=find_link(ui,"resource","hazelnut")
		ck(link!=null,"Actual exact resource guide button")
		if link!=null:
			ui._scroll.ensure_control_visible(link);await frames(5);await click(link)
			ck(scene.recipe_book.visible and scene.recipe_book.selected_id=="hazelnut" and not scene.hud_layout._economy_dialog.visible,"Physical exact resource guide navigation")
			scene.recipe_book.hide()
		await open_economy(scene);await click(ui._tabs[1]);await frames()
		ck(ui._view.rows.any(func(row):return row.recipe=="split_oak_log"),"Actual recent production recipe visible")
		if OS.get_environment("ECONOMY_CAPTURE")!="":
			ui._scroll.scroll_vertical=0;await frames(5);capture("receipts")
		var recipe_link:=find_link(ui,"recipe","split_oak_log")
		ck(recipe_link!=null,"Exact production recipe link")
		if recipe_link!=null:
			ui._scroll.ensure_control_visible(recipe_link);await frames(5);await click(recipe_link)
			ck(scene.recipe_book.visible and scene.recipe_book.selected_id=="split_oak_log","Physical exact recipe guide navigation")
			scene.recipe_book.hide()
		if size_value.x==1600:
			await open_economy(scene);await click(ui._tabs[1]);await frames()
			var gathered:Dictionary=s.gathering.receipts.values()[0]
			var source_row:Dictionary={}
			for offset in range(0,64,8):
				var page:Dictionary=scene._economy_view("flows","",offset)
				for row in page.rows:
					if row.id==gathered.receipt_id:source_row=row;break
				if not source_row.is_empty():ui._offset=offset;ui.refresh();break
			ck(source_row.get("source_id")==gathered.source_id and source_row.get("source_asset")==gathered.asset,"Exact actual receipt source ID and asset proof, no inferred match")
			var asset_link:=find_link(ui,"asset",gathered.asset)
			ck(asset_link!=null,"Actual source profile action")
			if asset_link!=null:
				ui._scroll.ensure_control_visible(asset_link);await frames(5);await click(asset_link)
				ck(scene.recipe_book.visible and scene.recipe_book.selected_id==gathered.asset,"Physical exact source asset profile opens")
				scene.recipe_book.hide()
		await open_economy(scene);await click(ui._tabs[2]);await frames()
		ck(ui._view.matches==1 and ui._view.rows[0].owned==8 and ui._view.rows[0].incoming==8 and ui._view.rows[0].target==16,"Live target actual available, pending and target values")
		if OS.get_environment("ECONOMY_CAPTURE")!="":
			ui._scroll.scroll_vertical=0;await frames(4);capture("targets")
		var quota_link:=find_link(ui,"quota",yard.instance.id)
		ck(quota_link!=null,"Actual matching station target navigation")
		if quota_link!=null:
			ui._scroll.ensure_control_visible(quota_link);await frames(5);await click(quota_link)
			ck(scene.construction_panel.visible and scene.construction_panel._current_instance==yard.instance.id and scene.construction_panel._active_tab==2,"Physical quota opens exact station Craft")
			scene.construction_panel.hide()
		ck(JSON.stringify([s.production.snapshot(),s.construction.snapshot(),s.quotas.snapshot()]).sha256_text()==before,"No owner mutations from economy view or guide navigation")
	print("ECONOMY_OVERVIEW checks=",checks," failures=",failures)
	scene.queue_free();await frames();quit(1 if failures else 0)
