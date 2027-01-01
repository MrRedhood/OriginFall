extends "res://game/tests/verify_city_life_history_panel.gd"
const ActualCampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Yard=preload("res://game/scripts/livestock_plot_catalog.gd")
const STORE_SEED:int=-2026123191
func run()->void:
	Input.use_accumulated_input=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_factor=.75
	root.size=Vector2i(960,600)
	var controller:=Menu.instantiate();root.add_child(controller);await process_frame
	controller.menu.show_play();controller.menu.seed_editor.text=str(STORE_SEED)
	if controller.storage.save_exists(STORE_SEED):printerr("Existing QA seed; refusing overwrite");quit(1);return
	controller.menu._start_new()
	await controller.await_world_instance()
	var scene=controller.world
	if scene==null:quit(1);return
	var ready:=await wait_for(func():return scene.workshop!=null and scene.workshop.ready and scene.camp_picker!=null and not scene.camp_picker.confirm.disabled and scene.living.focus_job==null and scene.living.requested.is_empty() and not controller.is_loading_world(),150000)
	check(ready,"Real menu-launched city and valid camp site")
	if not ready:controller.queue_free();await process_frame;quit(1);return
	check(await ActualCampStart.place(self,scene),"Actual physical camp confirmation after loading curtain")
	await frames()
	var s=scene.workshop
	check(scene.camp_picker==null and s.camp!=null and s.synchronized(0),"Actual starter city")
	if s.camp==null:quit(1);return
	scene.living.game_speed=0
	s.set_site_async_generation(false)
	var center:Array=s.camp.point
	var ids:Array[String]=[]
	# Starter supplies pay the 13 minimal 2×2 yards; no fixture resources.
	for radius in [25,40,55,70,85]:
		for i in 16:
			if ids.size()>=13:break
			var angle:=i*TAU/16
			var point:Array=scene.world.geodesic(center[0],center[1],radius*cos(angle),radius*sin(angle))
			var q:Dictionary=s.construction.assess(Yard.STORAGE_YARD,point[0],point[1],0,s.current_techs(),s.current_era(),0,"standard",2,2)
			if not q.get("ok",false):continue
			var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":Yard.STORAGE_YARD,"lat":point[0],"lon":point[1],"plot_width":2,"plot_depth":2,"accept_conditional":true},0)
			if not placed.ok:continue
			var id:String=placed.instance.id
			check(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":1},0).ok,"Actual named worker requested for "+id);ids.append(id)
		if ids.size()>=13:break
	check(ids.size()==13,"13 real paid starter-yard plans for pagination")
	if ids.size()!=13:quit(1);return
	var day:=0
	for n in range(1,5):
		day=n
		if not settle_day(scene,day):check(false,"Actual day");quit(1);return
		if ids.all(func(id):return s.construction.is_operational(id)):break
	check(ids.all(func(id):return s.construction.is_operational(id)),"All starter yards completed with real labor")
	var first:Dictionary=s.construction.get_instance(ids[0])
	var qty:int=s.production.available("oak_branch")
	var moved:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":first.id,"resource_id":"oak_branch","units":5,"serial":1},first.lat,first.lon,day)
	check(moved.ok and s.production.available("oak_branch")==qty-5,"Actual starter stocks deposited, not granted")
	var actual:Dictionary=scene._city_storage_view("","after")
	check(not actual.is_empty() and actual.totals.sites==13 and actual.totals.capacity==208 and actual.totals.held==5 and actual.totals.free==203 and actual.rows.size()==12 and actual.has_next,"Actual paginated nearby storage across full real city")
	if actual.is_empty() or actual.rows.size()!=12:quit(1);return
	var hud=scene.hud_layout
	var provider:Callable=hud._stores_provider
	var calls:Dictionary={"n":0}
	hud._stores_provider=func(cursor:String,direction:String)->Dictionary:
		calls.n+=1
		return provider.call(cursor,direction)
	var stock_before:Dictionary=s.production.snapshot();var construction_before:Dictionary=s.construction.snapshot()
	for size in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=size;await frames(15)
		var group:Button=hud._stock_group_buttons["Timber"]
		hud._city_stock_scroll.ensure_control_visible(group);await frames()
		await click_physical(group)
		check(hud._stock_dialog.visible and hud._stock_search.visible and not hud._stores_mode,"Existing category resource search remains")
		var toggle:Button=hud._stores_toggle
		var tf:=Geometry.window_from_local(toggle)
		check(toggle.visible and toggle.size.x*tf.x.length()>=47.5 and toggle.size.y*tf.y.length()>=47.5,"Storage toggle physical 48px")
		await click_physical(toggle)
		check(hud._stores_mode and not hud._stock_search.visible and not hud._stock_empty.visible and not hud._stores_next.disabled,"Physical open exact storage page")
		check(hud._stock_detail.text.contains("13 sites") and hud._stock_detail.text.contains("5 held / 208") and hud._stock_detail.text.contains("Queued: 0 jobs") and hud._stock_detail.text.contains("In transit: 0 jobs"),"Actual held/free and separate empty cargo categories")
		for control in [hud._stores_next,hud._stores_prev]:
			var transform:=Geometry.window_from_local(control)
			check(control.size.y*transform.y.length()>=47.5 and control.size.x*transform.x.length()>=47.5,"Page touch targets stay accessible")
		check(Rect2(Vector2.ZERO,scene.ui_root.size).grow(2).encloses(hud._modal_cards[hud._stock_dialog].get_global_rect()),"Storage modal inside landscape")
		var count:int=calls.n
		for i in 20:hud._refresh_city_stock_detail()
		check(calls.n==count,"No ordinary repeated stock polling rescan within refresh budget")
		await click_physical(hud._stores_next)
		check(hud._stores_page.rows.size()==1 and hud._stores_page.rows[0].id==ids[-1] and not hud._stores_prev.disabled and hud._stores_next.disabled,"Actual physical next storage page")
		await click_physical(hud._stores_prev)
		check(hud._stores_page.rows==actual.rows and not hud._stores_next.disabled,"Actual reverse page identical")
		await click_physical(toggle)
		check(not hud._stores_mode and hud._stock_search.visible and hud._stock_detail.text.contains("available abstract stock units"),"Resource search restored")
		hud.close_details_if_open();await frames()
		count=int(calls.n)
		for i in 20:hud._refresh_city_stock_detail()
		check(calls.n==count,"Hidden storage report never queries owner")
	check(s.production.snapshot()==stock_before and s.construction.snapshot()==construction_before,"Read-only UI leaves stock and city unchanged")
	controller.queue_free();await process_frame
	print("CITY_STORAGE_OVERVIEW_PANEL_QA checks=%d failures=%d actual_sites=%d"%[checks,failures,ids.size()])
	quit(1 if failures else 0)
