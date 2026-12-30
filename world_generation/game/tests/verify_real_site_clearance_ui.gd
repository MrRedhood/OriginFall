extends SceneTree
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const Session=preload("res://game/scripts/independent_session.gd")
const MAPLE_ID="PLANT:20261227:50718072:40507738"
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func _wait_world(menu)->bool:
	var end:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<end:
		var sc=menu.world
		if sc!=null and sc.workshop!=null and sc.workshop.ready and sc.living!=null and sc.living.ready_for_life and sc.living.focus_job==null and sc.workshop.synchronized(sc._current_game_day()) and sc.workshop.site_clearance!=null:
			return true
		await create_timer(.05).timeout
	return false
func _find_maple(world)->Dictionary:
	var view=world.render_snapshot()
	view.set_anchor(-0.66111840295553,-2.22110600508106)
	for z in range(-1,1):
		for x in range(-1,1):
			for item in view.natural_instances(Vector2i(x,z),180):
				if item.id==MAPLE_ID:return item
	return {}
func _run()->void:
	var menu=Controller.instantiate()
	root.add_child(menu)
	await process_frame
	# Run with fresh isolated XDG user-data. Never delete a player's save.
	ck(menu.menu.visible and menu.world==null,"actual owner menu")
	# The recorded Maple ID belongs to the archived spherical world.
	var reference=menu.world_scene.instantiate()
	reference.set_requested_world(20261227,false)
	reference.request_camp_placement()
	reference.world_return.connect(menu._return_to_menu)
	menu.menu.hide()
	menu.world=reference
	menu.add_child(reference)
	if not await CampStart.place(self,menu.world,32.0):
		push_error("Start New must accept the campfire before gameplay");quit(1);return
	ck(await _wait_world(menu),"real menu launches reference world and bound authority")
	if menu.world==null or menu.world.workshop.site_clearance==null:quit(1);return
	var scene=menu.world
	scene.living.game_speed=0.0
	var item:=_find_maple(scene.world)
	ck(not item.is_empty() and item.asset=="PLT-000149","actual reference Maple located from geometry")
	if item.is_empty():quit(1);return
	scene._jump(item.lat,item.lon)
	await process_frame
	ck(await _wait_world(menu),"live focus region and authoritative boundary ready")
	scene.living.game_speed=0.0
	scene._toggle_workshop()
	scene.build_catalog._manage(0)
	var panel=scene.construction_panel
	ck(panel.visible and panel.select_building_definition("BLD-000001"),"real construction UI selected shelter at exact location")
	var outline=scene.site_footprint
	var definition:Dictionary=scene.workshop.construction.definition("BLD-000001")
	ck(outline.marker.visible and outline.current.orientation_deg==0 and outline.current.width_m==definition.site_width_m and outline.current.depth_m==definition.site_depth_m,"Actual selected quote creates exact unrotated exterior footprint")
	var first_bounds:AABB=outline.marker.mesh.get_aabb()
	ck(absf(first_bounds.size.x-float(definition.site_width_m))<.1 and absf(first_bounds.size.z-float(definition.site_depth_m))<.1,"Actual outline geometry uses geographic metre width/depth")
	var stock_digest:String=JSON.stringify(scene.workshop.production.snapshot()).sha256_text()
	panel._orientation_picker.select(1);panel._orientation_picker.item_selected.emit(1)
	ck(panel._orientation_deg==90,"real preview cardinal option selected")
	var rotated_bounds:AABB=outline.marker.mesh.get_aabb()
	ck(outline.current.orientation_deg==90 and absf(rotated_bounds.size.x-float(definition.site_depth_m))<.1 and absf(rotated_bounds.size.z-float(definition.site_width_m))<.1,"Actual outline rotation matches assessed non-square footprint")
	ck(outline.marker.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==48 and outline.marker.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Single bounded outline geometry with no shadow/collision")
	ck(JSON.stringify(scene.workshop.production.snapshot()).sha256_text()==stock_digest and scene.workshop.construction.instance_count()==0,"Footprint view does not create a building or consume stock")
	# Enter a genuine partially processed animal tick while the UI is open.
	# Keep automatic speed at zero, but allow the existing scheduler to finish
	# this exact tick. No forced mutation of the pending queue or site cache.
	var next_tick:int=scene.living.ecology.tick+1
	scene.living.ecology.advance_to(next_tick,1)
	ck(not scene.living._at_boundary(),"Actual bounded ecology update remains pending")
	panel.refresh()
	ck(panel.waiting_for_site_boundary() and panel._place.disabled,"Actual UI waits for authoritative site boundary")
	ck(outline.current.status=="pending","Pending site never displays a ready/green outline")
	scene.living.tick_target=next_tick
	var retry_deadline:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<retry_deadline and (panel.waiting_for_site_boundary() or not panel._clearance_picker.visible):
		await create_timer(.05).timeout
	ck(not panel.waiting_for_site_boundary() and panel._clearance_picker.visible and panel._place.disabled,"Actual UI retries automatically when live boundary is safe; no click or camera change")
	ck(outline.current.status=="conditional","Real uncleared conditional terrain displays amber outline")
	var updates_before:int=outline.updates
	panel.refresh()
	ck(outline.updates==updates_before,"Identical assessment does not rebuild outline mesh")
	var deadline:=Time.get_ticks_msec()+15000
	var assessed:Dictionary={}
	while Time.get_ticks_msec()<deadline:
		var c:Dictionary=scene._workshop_context()
		assessed=scene.workshop.construction.assess("BLD-000001",c.lat,c.lon,scene._current_game_day(),Session.TECHS,Session.ERA,90)
		if assessed.get("reason")=="vegetation_clearance_required":break
		await create_timer(.05).timeout
	ck(assessed.get("reason")=="vegetation_clearance_required" and not assessed.ok,"real async clearance result blocks proposed placement")
	if assessed.get("reason")!="vegetation_clearance_required":print(assessed);quit(1);return
	panel.refresh()
	ck(panel._clearance_picker.visible and panel._place.disabled and assessed.vegetation.site_width_m==scene.workshop.construction.definition("BLD-000001").site_depth_m,"actual rotated panel blocks placement and lists obstruction")
	var index:=-1
	for i in range(panel._clearance_rows.size()):
		if panel._clearance_rows[i].id==MAPLE_ID:index=i;break
	ck(index>=0,"exact Maple appears in actual UI")
	if index<0:quit(1);return
	panel._clearance_picker.select(index);panel._select_clearance(index)
	ck(not panel._clearance_button.disabled and panel._clearance_detail.text.contains(MAPLE_ID),"explicit mapped tree select")
	var before:int=scene.workshop.production.available("maple_log")
	var receipts:int=scene.workshop.gathering.receipts.size()
	panel._clearance_button.pressed.emit()
	ck(scene.workshop.production.available("maple_log")==before+240 and scene.workshop.gathering.receipts.size()==receipts+1 and scene.living.ecology.plants.view(MAPLE_ID).stage=="felled","trusted root dispatcher accepts exact finite 240 logs once")
	ck(not panel._place.disabled,"real UI re-assesses cleared site")
	panel._condition.button_pressed=true
	panel._place.pressed.emit()
	ck(scene.workshop.construction.list_instances().size()==1 and scene.workshop.construction.list_instances()[0].status=="planned" and scene.workshop.construction.list_instances()[0].orientation_deg==90,"actual root UI places rotated planned structure only after clear")
	# A new remote assessment triggers immutable async work; ordinary menu return must join it.
	var adapter=scene.workshop.site_clearance
	var launched:=false
	for x in [-600.0,600.0,-900.0,900.0,1200.0]:
		var geo:Array=scene.world.geodesic(item.lat,item.lon,x,200.0)
		var a:Dictionary=scene.workshop.construction.assess("BLD-000001",geo[0],geo[1],scene._current_game_day(),Session.TECHS,Session.ERA)
		if adapter._worker!=null and adapter._worker.is_alive():
			launched=true;break
	ck(launched,"actual preview starts a new async geography worker before return")
	panel.hide();ck(not outline.marker.visible and outline.current.is_empty(),"Closing construction panel hides outline and clears stale quote")
	scene.world_return.emit()
	await process_frame
	await process_frame
	ck(menu.world==null and menu.menu.visible and adapter._worker==null,"normal menu teardown joins active clearance worker")
	menu.queue_free()
	await process_frame
	print("REAL_SITE_CLEARANCE_UI checks=",checks," failures=",failures)
	quit(1 if failures else 0)
