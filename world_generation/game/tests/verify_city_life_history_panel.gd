extends "res://game/tests/verify_virtual_game_entry.gd"
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Eco=preload("res://game/scripts/animal_ecology.gd")
const CampPolicy=preload("res://game/scripts/settler_camp.gd")
const HISTORY_SEED: int = -2026123117

func frames(count:int=8)->void:
	for i in count:await process_frame

func click_physical(control:Control)->void:
	var point:=Geometry.point(control,control.size*.5)
	check(Rect2(Vector2.ZERO,Vector2(root.size)).has_point(point),"Real history control center inside physical viewport")
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=point;event.global_position=point
		root.push_input(event,false);await process_frame
	await frames()

func settle_day(scene,target:int)->bool:
	var e=scene.living.ecology;var s=scene.workshop
	var loops:=0
	while int(e.tick)/Eco.DAY_TICKS<target and loops<2000:e.advance_days(target,128);loops+=1
	if loops>=2000:return false
	loops=0
	while not s.synchronized(target) and loops<2000:
		var result:Dictionary=s.advance(target,128)
		if not result.ok:printerr(result);return false
		loops+=1
	return s.synchronized(target)

func run()->void:
	Input.use_accumulated_input=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_factor=.75
	root.size=Vector2i(960,600)
	var controller:=Menu.instantiate();root.add_child(controller);await process_frame
	controller.menu.show_play();controller.menu.seed_editor.text=str(HISTORY_SEED)
	# This specific history-paging test deliberately chooses the genuine
	# harsher opening challenge; it then lets the unassisted simulation
	# naturally exhaust its finite stock. No artificial deaths or stock edits.
	var extreme_index:=CampPolicy.DIFFICULTIES.find("extreme")
	controller.menu.difficulty_picker.select(extreme_index);controller.menu.difficulty_picker.item_selected.emit(extreme_index)
	if controller.storage.save_exists(HISTORY_SEED):printerr("Existing QA seed, refusing overwrite");quit(1);return
	controller.menu._start_new()
	await controller.await_world_instance()
	var scene=controller.world
	if scene==null:quit(1);return
	var ready:=await wait_for(func():return scene.workshop!=null and scene.workshop.ready and scene.camp_picker!=null and not scene.camp_picker.confirm.disabled and scene.living.focus_job==null and scene.living.requested.is_empty() and not controller.is_loading_world(),180000)
	check(ready,"Real menu-launched city and valid camp site")
	if not ready:controller.queue_free();await process_frame;quit(1);return
	scene._place_camp();await frames()
	check(scene.camp_picker==null and scene.workshop.camp!=null and scene.workshop.camp.difficulty=="extreme" and scene.workshop.synchronized(0),"Actual completed Extreme initial citizen owner")
	if scene.workshop.camp==null:quit(1);return
	scene.living.game_speed=0
	var hud=scene.hud_layout
	root.size=Vector2i(640,320);await frames(15)
	await click_physical(hud._journal_button)
	check(hud._journal_dialog.visible and not hud._life_history_mode and hud._journal_detail.text.contains("30 residents"),"Default existing Events journal still displays real arrival")
	var history_provider:Callable=hud._life_history_provider
	var scans={"count":0}
	hud._life_history_provider=func(filter:String,query:String,cursor:Dictionary,direction:String):
		scans.count+=1
		return history_provider.call(filter,query,cursor,direction)
	await click_physical(hud._life_history_button)
	check(hud._life_history_mode and hud._journal_detail.text.contains("No citizen birth/death records") and hud._life_history_next.disabled and hud._life_history_previous.disabled,"Empty actual persistent history, no fabricated opening births")
	var scanned:=int(scans.count)
	for i in 5:hud._refresh_journal()
	check(int(scans.count)==scanned,"Unchanged same-day visible report does not rescan")
	hud._life_history_filter.select(3);hud._life_history_filter.item_selected.emit(3);await frames()
	check(hud._life_history_page.total==1 and hud._life_history_search.placeholder_text=="Year / YYYY-MM" and hud._journal_detail.text.contains("July, Year 1") and hud._journal_detail.text.contains("Recorded days 1–1 of 31 (partial)") and hud._journal_detail.text.contains("0 children born") and hud._journal_detail.text.contains("0 citizens died"),"Actual zero-event current partial month visible in existing journal")
	scanned=int(scans.count)
	for i in 5:hud._refresh_journal()
	check(int(scans.count)==scanned,"Unchanged visible monthly page never rescans per frame")
	hud._life_history_search.text="2";hud._life_history_search.text_changed.emit("2");await frames()
	check(hud._life_history_page.total==0 and hud._journal_detail.text.contains("No recorded months"),"Year search does not fabricate future months")
	hud._life_history_filter.select(0);hud._life_history_filter.item_selected.emit(0);await frames()
	check(hud._life_history_search.text.is_empty() and hud._life_history_search.placeholder_text.contains("Name") and hud._journal_detail.text.contains("No citizen birth/death records"),"Return to individual record filter restores its search and original result")
	hud.close_details_if_open();await frames()
	# Use the actual independent city and existing Extreme rations. No player
	# supply orders or fictional deaths; the unassisted camp eventually
	# exhausts its water and keeps its authoritative survival records.
	var day:=0
	var actual:Dictionary={}
	var provision_days:int=CampPolicy.PROVISION_DAYS.extreme
	var expected_pantry:int=CampPolicy.opening_supplies("extreme").hazelnut-60
	check(expected_pantry==150,"Actual Extreme policy leaves 150 after two full daily rations")
	for target in range(1,provision_days+31):
		day=target
		if not settle_day(scene,day):check(false,"Actual seeded day settlement");quit(1);return
		if day==2:
			var diet:Dictionary=scene._city_journal_view().get("diet",{})
			check(not diet.is_empty() and diet.total==60 and diet.food_days==2 and diet.consumed.protein==60 and diet.available.protein==expected_pantry and not diet.narrow,"Actual fresh city receipt totals and current finite pantry appear in journal state")
			await click_physical(hud._journal_button)
			check(hud._journal_dialog.visible and hud._journal_detail.text.contains("DIET OBSERVATION") and hud._journal_detail.text.contains("protein 60 / "+str(expected_pantry)),"Actual compact journal displays measured food groups and available stock")
			hud.close_details_if_open();await frames()
		actual=scene._city_life_history_view("death","",{},"first")
		if int(actual.get("total",0))>=25:break
	check(int(actual.get("total",0))>=25 and actual.rows.size()==20,"Actual seeded city produced persistent mortality sufficient for paging")
	if int(actual.get("total",0))<25:quit(1);return
	var total:int=actual.total
	var recorded_name:String=actual.rows[0].name;var recorded_id:String=actual.rows[0].entity_id;var recorded_cause:String=actual.rows[0].cause
	for screen in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=screen;await frames(15)
		await click_physical(hud._journal_button)
		check(hud._journal_dialog.visible and not hud._life_history_mode,"Opening journal returns to Events, not stale history mode")
		await click_physical(hud._life_history_button)
		check(hud._life_history_mode and hud._life_history_controls.visible and not hud._journal_options.visible and not hud._journal_alert_actions.visible,"History separates records from actual journal choices")
		for control in [hud._life_history_button,hud._life_history_filter,hud._life_history_search,hud._life_history_previous,hud._life_history_next]:
			var transform:=Geometry.window_from_local(control)
			check(control.visible and control.size.y*transform.y.length()>=47.5 and control.size.x*transform.x.length()>=47.5,"Physical 48px life-history target at current .75 density "+str(screen))
		check(Rect2(Vector2.ZERO,scene.ui_root.size).grow(2).encloses(hud._modal_cards[hud._journal_dialog].get_global_rect()),"History modal fits complete compact/wide landscape")
		check(hud._journal_detail.scroll_active and hud._journal_detail.text.contains("Records 1–20 of %d"%total) and hud._journal_detail.text.contains(recorded_name) and hud._journal_detail.text.contains(recorded_id) and hud._journal_detail.text.contains("Cause: "+recorded_cause),"Exact actual death date/name/ID/cause presented on first page")
		await click_physical(hud._life_history_next)
		check(hud._life_history_page.offset==20 and hud._journal_detail.text.contains("Records 21–%d of %d"%[total,total]) and not hud._life_history_previous.disabled,"Real physical Next moves to exact second page")
		await click_physical(hud._life_history_previous)
		check(hud._life_history_page.offset==0 and hud._life_history_page.rows==actual.rows,"Real physical Prev reproduces actual initial page")
		hud._life_history_search.text=recorded_id
		hud._life_history_search.text_changed.emit(recorded_id)
		await frames()
		check(hud._life_history_page.total==1 and hud._journal_detail.text.contains(recorded_name) and hud._life_history_next.disabled,"Search actual citizen identity resets page and yields one real death")
		hud._life_history_filter.select(1);hud._life_history_filter.item_selected.emit(1);await frames()
		check(hud._life_history_page.total==0 and hud._journal_detail.text.contains("No citizen birth/death records"),"Birth filter excludes the actual death record")
		hud._life_history_filter.select(2);hud._life_history_filter.item_selected.emit(2);await frames()
		check(hud._life_history_page.total==1 and hud._journal_detail.text.contains("Cause: "+recorded_cause),"Death filter returns exact searched citizen")
		hud._life_history_filter.select(3);hud._life_history_filter.item_selected.emit(3);await frames()
		check(hud._life_history_search.text.is_empty() and hud._life_history_page.total==1 and hud._journal_detail.text.contains("July, Year 1") and hud._journal_detail.text.contains("%d citizens died"%total) and hud._journal_detail.text.contains("(partial)"),"Actual month aggregate preserves every genuine citizen death at compact/wide viewport")
		hud._life_history_filter.select(0);hud._life_history_filter.item_selected.emit(0)
		hud._life_history_search.text="";hud._life_history_search.text_changed.emit("")
		await frames()
		await click_physical(hud._life_history_button)
		check(not hud._life_history_mode and not hud._life_history_controls.visible and hud._life_history_button.text=="Life records","Actual Events toggle restores original journal")
		hud.close_details_if_open();await frames()
	check(scene._city_life_history_view("death","",{},"first")==actual,"Search/page/viewport operations preserve actual persistent owner records")
	controller.queue_free();await process_frame
	print("CITY_LIFE_HISTORY_PANEL_QA checks=%d failures=%d actual_deaths=%d day=%d"%[checks,failures,total,day]);quit(1 if failures else 0)
