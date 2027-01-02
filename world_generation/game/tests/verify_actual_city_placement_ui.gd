extends SceneTree
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const Storage=preload("res://game/ui/menu_storage.gd")
const SEED:=20270103
var controller:Node
var qa_files:Array[String]=[]
var owns_seed:=false
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,title:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+title)
	else:print("PASS "+title)
func frames()->void:
	for i in 8:await process_frame
func physical(c:Control)->Rect2:
	return Rect2(Geo.point(c,Vector2.ZERO),Geo.point(c,c.size)-Geo.point(c,Vector2.ZERO))
func tap(c:Control)->void:
	var at:=Geo.point(c,c.size*.5)
	for p in [true,false]:
		var e:=InputEventScreenTouch.new();e.index=0;e.pressed=p;e.position=at
		root.push_input(e,false);await process_frame
	await frames()
func wait_ready(scene)->bool:
	var deadline:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<deadline:
		if scene.workshop!=null and scene.workshop.ready and scene.living.ready_for_life and scene.living.focus_job==null and scene.workshop.synchronized(scene._current_game_day()) and scene.workshop.site_clearance!=null and scene.worker==null:return true
		await create_timer(.05).timeout
	return false
func wait_quote(scene,id:String,orientation:int)->bool:
	var deadline:=Time.get_ticks_msec()+20000
	while Time.get_ticks_msec()<deadline:
		var q:Dictionary=scene.site_footprint.current
		if q.get("definition_id")==id and q.get("orientation_deg")==orientation and scene.site_footprint.marker.visible:return true
		await create_timer(.05).timeout
	return false
func _finish()->void:
	if is_instance_valid(controller):
		controller.queue_free()
		await frames()
	# Never remove a preexisting user generation. This deterministic QA
	# seed is reserved only after confirming every possible file is absent.
	if owns_seed:
		for path in qa_files:
			if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("ACTUAL_CITY_PLACEMENT_UI_QA checks=",checks," failures=",failures);quit(int(failures>0))

func run()->void:
	var save:="user://originfall_world_%d.json"%SEED
	qa_files.assign([save,save+".prev",save+".tmp","user://originfall_world_%d.menu.json"%SEED])
	for path in qa_files:
		if FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(path)):
			ck(false,"QA seed is occupied; existing save protected")
			await _finish();return
	owns_seed=true
	root.size=Vector2i(640,320);Input.use_accumulated_input=false
	await frames()
	var menu:=Controller.instantiate();controller=menu
	menu.storage=Storage.new("user://placement_ui_qa_isolated")
	root.add_child(menu);await frames()
	menu.menu.find_child("PlayButton",true,false).pressed.emit()
	var seed:LineEdit=menu.menu.find_child("WorldSeed",true,false);seed.text=str(SEED);seed.text_changed.emit(seed.text)
	menu.menu.find_child("StartNewButton",true,false).pressed.emit()
	if not await menu.await_world_instance():ck(false,"Actual world instance");await _finish();return
	var scene=menu.world
	if not await CampStart.place(self,scene):ck(false,"Actual camp confirmation");await _finish();return
	ck(is_equal_approx(scene.zoom,30.0),"Actual founding defaults to the closer 30m camera without changing surveyed placement")
	if not await wait_ready(scene):ck(false,"Actual world ready");await _finish();return
	scene.living.game_speed=0.0
	await frames()
	var hud=scene.hud_layout
	var catalog=scene.build_catalog
	var panel=scene.construction_panel
	var home:Button=hud._city_categories.filter(func(b):return b.get_meta("build_category","")=="Homes")[0]
	hud._city_dock_scroll.ensure_control_visible(home);await frames();await tap(home)
	ck(catalog.visible and catalog.group=="Homes","Actual compact category opens build strip")
	if not catalog.visible:await _finish();return
	catalog.search.text="BLD-000001";catalog._populate();await frames()
	var initial_stock:String=JSON.stringify(scene.workshop.production.snapshot(),"",true,true).sha256_text()
	var initial_state:String=JSON.stringify(scene.workshop.construction.snapshot(),"",true,true).sha256_text()
	var bounds:=Rect2(Vector2.ZERO,Vector2(root.size)).grow(1)
	var strip_rect:=physical(catalog.frame);var details:=physical(catalog.detail_shell);var rail:=physical(hud._city_stock_scroll)
	ck(bounds.encloses(strip_rect) and bounds.encloses(details) and not strip_rect.intersects(details) and not rail.intersects(strip_rect),"Actual compact build strip/detail/stock no clipping "+str([strip_rect,details,rail]))
	ck(catalog.rows==1 and catalog._active_tiles.has(0) and catalog._active_tiles[0].picture!=null,"Actual render card horizontal")
	if not catalog._active_tiles.has(0):await _finish();return
	await tap(catalog._active_tiles[0])
	ck(panel.visible and panel._review_mode and not catalog.visible and panel._current_def=="BLD-000001","Actual physical card enters direct paid review")
	ck(await wait_quote(scene,"BLD-000001",0),"Actual local site quote and ghost outline")
	var review=panel._review_card
	for button in [review.cancel_button,review.rotate_button,review.plan_button]:
		var r:=physical(button)
		ck(button.visible and bounds.encloses(r) and r.size.x>=47.5 and r.size.y>=47.5 and not r.intersects(physical(panel)),"Actual detached 48px target "+button.text+" "+str(r))
		var pair:Dictionary=review._floating_visuals[button]
		ck(r.encloses(physical(pair.symbol)) and r.encloses(physical(pair.caption)) and not physical(pair.symbol).intersects(physical(pair.caption)) and pair.caption.text==button.text,"Actual live symbol and accessible label do not overlap")

	await tap(review.rotate_button)
	ck(await wait_quote(scene,"BLD-000001",90),"Actual physical rotate creates exact rotated quote")
	await tap(review.cancel_button)
	ck(panel._preview_cancelled and not scene.site_footprint.marker.visible,"Actual physical cancel only hides preview")
	await tap(review.cancel_button)
	ck(await wait_quote(scene,"BLD-000001",90),"Actual physical resume revalidates quote")
	var old_target:Vector3=scene.target
	var old_q:Dictionary=scene.site_footprint.current.duplicate(true)
	var start:=Vector2(220,114);var finish:=start+Vector2(45,8)
	var touch_down:=InputEventScreenTouch.new();touch_down.index=0;touch_down.pressed=true;touch_down.position=start;root.push_input(touch_down,false)
	await process_frame
	var movement:=InputEventScreenDrag.new();movement.index=0;movement.position=finish;movement.relative=finish-start;root.push_input(movement,false)
	await process_frame
	var released:=InputEventScreenTouch.new();released.index=0;released.pressed=false;released.position=finish;root.push_input(released,false)
	await frames()
	ck(scene.target.distance_to(old_target)>1.0,"Actual physical map drag moves camera and placement target")
	var wait:=Time.get_ticks_msec()+20000
	while Time.get_ticks_msec()<wait:
		var q:Dictionary=scene.site_footprint.current
		if q.get("orientation_deg")==90 and not q.is_empty() and (q.get("lat")!=old_q.get("lat") or q.get("lon")!=old_q.get("lon")):break
		await create_timer(.05).timeout
	ck(scene.site_footprint.current.get("lat")!=old_q.get("lat") or scene.site_footprint.current.get("lon")!=old_q.get("lon"),"Fresh exact owner quote follows moved map")
	ck(JSON.stringify(scene.workshop.production.snapshot(),"",true,true).sha256_text()==initial_stock and JSON.stringify(scene.workshop.construction.snapshot(),"",true,true).sha256_text()==initial_state,"Actual live preview/rotate/cancel conserve sites and inventory")
	await _finish()
