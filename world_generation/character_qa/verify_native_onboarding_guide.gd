extends SceneTree
const Guide=preload("res://game/scripts/native_onboarding_guide.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=4)->void:
	for i in n:await process_frame
func touch(pos:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new();e.index=0;e.position=pos;e.pressed=pressed;Input.parse_input_event(e)
func mouse(pos:Vector2,pressed:bool)->void:
	var e:=InputEventMouseButton.new();e.position=pos;e.global_position=pos;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed;Input.parse_input_event(e)
func click(scene:Node,c:Control,changed:Callable)->void:
	var pos:=c.get_global_rect().get_center()
	touch(pos,true);ck(not scene._gestures.accepted.has(0),"guide touch not routed to camera")
	touch(pos,false);await frames()
	if not changed.call():mouse(pos,true);mouse(pos,false);await frames()
func in_bounds(c:Control,screen:Vector2)->bool:
	return Rect2(Vector2.ZERO,screen).grow(1).encloses(c.get_global_rect())
func day(session)->bool:
	var r:Dictionary=session.step(1,512)
	while r.ok and r.pending_days>0:r=session.step(0,512)
	return r.ok
func choose_member(scene:Node)->String:
	if not scene.settlements.has(scene.selected_site_id):return ""
	var site:Dictionary=scene.settlements[scene.selected_site_id]
	for id in scene.rows:
		if scene.rows[id].native_cell==site.native_cell and int(scene.raw_rows[id].age)>=18:
			scene.select_citizen(id);return id
	return ""
func run()->void:
	Input.use_accumulated_input=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor=1.0 # Explicit pixel-identical fixture, independent of default UI density.
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await frames()
	var guide:Control=scene.onboarding_guide
	ck(not guide.is_open() and guide.open_button.visible,"compact guide starts collapsed")
	for screen in [Vector2i(720,480),Vector2i(960,600),Vector2i(1600,720),Vector2i(2400,1080)]:
		root.size=screen;await frames()
		ck(in_bounds(guide.open_button,Vector2(screen)) and guide.open_button.size.y>=48,"first steps touch target "+str(screen))
		await click(scene,guide.open_button,func():return guide.is_open())
		ck(guide.is_open() and guide.current.stage=="arrival","actual unopened-world guide "+str(screen))
		ck(in_bounds(guide.panel,Vector2(screen)) and not guide.panel.get_global_rect().intersects(guide._top.get_global_rect()),"guide fits below top controls "+str(screen))
		ck(guide.scroll.size.y>30 and guide.route_button.size.y>=48 and guide.hide_button.size.y>=48,"scroll body and sticky guide controls "+str(screen))
		ck(not scene.management_panel.panel.visible,"guide and management never obscure both sides")
		ck(scene.session.last_state.is_empty(),"opening guide starts no world")
		await click(scene,guide.route_button,func():return not guide.is_open())
		ck(not guide.is_open() and scene.session.last_state.is_empty(),"Show controls closes guide only")
		scene.management_panel.open_drawer();await frames()
		ck(scene.management_panel.tabs.size()==4,"four real management tabs preserved")
	root.size=Vector2i(960,600);await frames()
	ck(scene.start_world("20261227",true).ok,"actual canonical founder start")
	guide.open_guide();guide._refresh(true)
	var initial_hash:String=scene.session.last_state.hash
	ck(guide.current.stage=="await_camp" and guide.current.detail.contains("not guaranteed"),"no premature camp or promised date")
	ck(scene.session.last_state.humans==5 and scene.session.settlement_page().rows.is_empty(),"no fabricated camp")
	ck(scene.session.last_state.hash==initial_hash,"guide reads no native mutation")
	var partial:Dictionary=scene.session.step(1,1)
	ck(partial.ok and partial.pending_days>0,"actual incomplete native day")
	var partial_hash:String=scene.session.last_state.hash
	guide._refresh(true);ck(guide.current.stage=="updating" and scene.session.last_state.hash==partial_hash,"partial-day guide withholds stale conditions")
	while partial.ok and partial.pending_days>0:partial=scene.session.step(0,32)
	scene._refresh_complete();guide._refresh(true)
	for _i in 2:
		ck(day(scene.session),"actual founder day completed")
		scene._refresh_complete()
	guide._refresh(true)
	ck(scene.session.last_state.day==3 and scene.settlements.size()==1,"actual calibrated camp observed at day three, no guide creation")
	var member:=choose_member(scene)
	ck(not member.is_empty(),"choose actual resident at native camp")
	guide._refresh(true)
	ck(guide.current.stage=="supplies" and guide.current.detail.contains("Wood 0/10") and guide.current.detail.contains("Stone 0/4") and guide.current.detail.contains("Fiber 0/2"),"real empty camp stock and shelter material target")
	root.size=Vector2i(720,480);await frames()
	ck(in_bounds(guide.panel,Vector2(root.size)) and in_bounds(guide.focus_button,Vector2(root.size)) and guide.focus_button.size.y>=48,"active two-action guide fits smallest landscape")
	root.size=Vector2i(960,600);await frames()
	var camp_hash:String=scene.session.last_state.hash
	await click(scene,guide.route_button,func():return scene.management_panel.panel.visible)
	ck(not guide.is_open() and scene.management_panel.active_page==1 and scene.session.last_state.hash==camp_hash,"Settlement guide navigation posts no supply")
	guide.open_guide();guide._refresh(true)
	ck(guide.focus_button.visible,"guide may focus actual selected camp")
	await click(scene,guide.focus_button,func():return not guide.is_open())
	ck(scene.camera_native_cell()==scene.settlements[scene.selected_site_id].native_cell and scene.session.last_state.hash==camp_hash,"focus real site presentation only")
	var actor:=""
	for id in ["1","2","3","4","5"]:
		if not scene.rows.has(id):continue
		scene.select_citizen(id)
		var offer:Dictionary=scene.post_supply_selected(2,12,80)
		if offer.ok:actor=id;break
	ck(not actor.is_empty(),"actual native member posts supply in test, not guide")
	if actor.is_empty():scene.queue_free();await frames();quit(1);return
	var supply_hash:String=scene.session.last_state.hash
	guide.open_guide();guide._refresh(true)
	ck(guide.current.detail.contains("Latest tracked supply") and guide.current.detail.contains("0/12"),"guide reports actual posted task receipt")
	ck(scene.session.last_state.hash==supply_hash,"supply display is read-only")
	# Actual fixture projection: hand-tool requirements are from native receipt,
	# not duplicated in the guide. A malformed receipt cannot imply readiness.
	var recipes:Dictionary=scene.session.recipes_native()
	ck(recipes.ok and recipes.rows.size()==17,"actual native Craft catalog")
	var recipe:Dictionary=recipes.rows[0]
	ck(recipe.raw.map(func(x):return int(x))==[0,0,1,1,1,0] and recipe.needs_tool==false,"native foundational recipe exact")
	# Real shelter and production path from the actual settlement: let native
	# workers contribute; the test, never the guide, makes explicit proposals.
	for item in [[3,6,70],[4,4,60]]:
		ck(scene.post_supply_selected(item[0],item[1],item[2]).ok,"actual shelter supply proposal")
	var accepted:=-1
	var accepted_actor:=""
	var completed:=-1
	var site_id:String=scene.selected_site_id
	for _i in range(150):
		if not day(scene.session):break
		var page:Dictionary=scene.session.settlement_page()
		if not page.ok or page.rows.is_empty():break
		var site:Dictionary=page.rows[0]
		if accepted<0 and int(site.raw[2])>=10 and int(site.raw[3])>=4 and int(site.raw[4])>=2:
			for id in ["1","2","3","4","5"]:
				var build:Dictionary=scene.session.propose_build(id,site_id,1)
				if build.ok:
					accepted=int(scene.session.last_state.day);accepted_actor=id
					var escrow:Dictionary=scene.session.settlement_page().rows[0]
					for j in 6:ck(int(site.raw[j])-int(escrow.raw[j])==Guide.SHELTER_RAW[j],"actual native shelter escrow matches pinned guide rule")
					scene._refresh_complete()
					choose_member(scene);guide._refresh(true)
					ck(guide.current.stage=="building" or guide.current.stage=="choose_resident","actual in-progress shelter receipt")
					break
		if site.shelter:
			completed=int(scene.session.last_state.day);break
	ck(accepted>0 and completed>accepted,"actual volatile native labor completed shelter")
	if completed>0:
		scene._refresh_complete();scene.select_site(site_id);choose_member(scene);guide._refresh(true)
		ck(guide.current.stage=="craft" and guide.current.detail.contains("Primitive hand tool raw inputs") and guide.current.detail.contains("Native shelter exists"),"real shelter and native recipe guide")
		var hash_before:String=scene.session.last_state.hash
		await click(scene,guide.route_button,func():return scene.management_panel.panel.visible)
		ck(scene.management_panel.active_page==3 and scene.session.last_state.hash==hash_before,"Craft route only navigates, no job or tool created")
		var craft=scene.native_recipe_guide
		var actual_site:Dictionary=scene.session.production_site(site_id)
		print("ONBOARDING_ACTUAL_SHELTER_STOCK ",actual_site.raw)
		# The existing Craft panel owns the actual voluntary offer; the
		# onboarding route did not submit it. Exercise that real button only
		# if material/cell prerequisites are presently satisfied.
		for id in [accepted_actor,"1","2","3","4","5"]:
			if scene.rows.has(id):scene.select_citizen(id);craft.refresh(true)
			if not craft._offer.disabled:break
		if not craft._offer.disabled:
			var prior_jobs:Dictionary=scene.session.processing_page()
			scene.management_panel.scroll.ensure_control_visible(craft._offer);await frames()
			await click(scene,craft._offer,func():return scene.session.processing_page().total>prior_jobs.total)
			var after_jobs:Dictionary=scene.session.processing_page()
			ck(int(after_jobs.total)==int(prior_jobs.total)+1 and after_jobs.rows.back().worker=="0","player's actual Craft proposal posts voluntary work, not assigned labor")
			guide.open_guide();guide._refresh(true)
			ck(guide.current.stage=="craft_job" and guide.current.detail.contains("not assigned"),"guide reflects actual open hand-tool job receipt")
		else:
			ck(guide.current.detail.contains("Primitive hand tool raw inputs"),"missing native prerequisites remain visible without fabricated job")
	guide.open_guide();scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
	ck(not guide.is_open() and not scene._leave_dialog.visible,"Android Back closes guide before existing exit dialog")
	print("NATIVE ONBOARDING GUIDE checks=",checks," failures=",failures," shelter_accepted=",accepted," shelter_completed=",completed)
	scene.queue_free();await frames();quit(1 if failures else 0)
