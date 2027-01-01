extends "res://game/tests/verify_city_planning_ui.gd"
const Zone=preload("res://game/scripts/city_zoning_registry.gd")
const VCoords=preload("res://game/scripts/virtual_world_coordinates.gd")
const ZONE_TEST_SEED: int = -2026123155
func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_factor=.75
	root.size=Vector2i(640,320)
	var controller=Menu.instantiate();root.add_child(controller);current_scene=controller
	await process_frame
	controller.menu.show_play();controller.menu.seed_editor.text=str(ZONE_TEST_SEED)
	if controller.storage.save_exists(ZONE_TEST_SEED):printerr("Test needs isolated storage");quit(1);return
	controller.menu._start_new()
	await controller.await_world_instance()
	var scene=controller.world
	ck(scene!=null and await wait_until(func():return scene.workshop!=null and scene.workshop.ready and scene.camp_picker!=null,60000),"Actual independent seeded city ready")
	if scene==null or scene.camp_picker==null:quit(1);return
	ck(await Camp.place(self,scene),"Actual camp placement")
	scene.living.game_speed=0.0
	ck(await wait_until(func():return scene._economy_settled() and scene.workshop.living_population()==30,90000),"Actual settled roster")
	if failures:controller.queue_free();await process_frame;quit(1);return
	var day:int=scene._current_game_day()
	var owner=scene.workshop
	var panel=scene.planning_panel
	scene.hud_layout._planning_button.pressed.emit()
	var tabs:TabContainer=panel.find_child("PlanningTabs",true,false)
	ck(tabs.get_tab_count()==3 and not tabs.is_tab_hidden(2),"Actual third Zones tab in the Plan UI")
	tabs.current_tab=2
	for _i in 8:await process_frame
	ck(Rect2(Vector2.ZERO,scene.ui_root.size).grow(2).encloses(panel.get_global_rect()),"Compact 640×320 Plan panel remains within safe screen")
	var first:Button=panel.find_child("ZoneFirst",true,false)
	var review:Button=panel.find_child("ZoneReview",true,false)
	ck(first.custom_minimum_size.y*Geometry.window_from_local(first).y.length()>=47.5 and review.custom_minimum_size.y*Geometry.window_from_local(review).y.length()>=47.5,"Actual zone review buttons retain physical 48px touch")
	ck(panel._zone_kind.item_count==5,"Actual five category choices")
	var before:int=owner.construction.instance_count(true);var ledger:Dictionary=owner.production.inventory_snapshot()
	first.pressed.emit();review.pressed.emit()
	ck(not panel._zone_quote.get("ok",false) and panel._zone_confirm.disabled and not panel._zone_status.text.is_empty(),"Stone Age real map without maintained road cannot grant a zone")
	ck(owner.construction.instance_count(true)==before and owner.production.inventory_snapshot()==ledger and scene.city_zoning.empty(),"Real blocked zoning creates no free buildings or goods")
	# Test-only annotation snapshot models a previously reviewed zone after
	# its road was removed. This checks full save/view wiring, not a way
	# ordinary players can bypass the zoning eligibility gate.
	var loc:Array=scene.world.global_meters(scene.workshop.camp.point[0],scene.workshop.camp.point[1])
	var fixture:Dictionary={"schema":1,"seed":str(scene.world.world_seed),"next":2,"rows":[{"id":1,"kind":"office","day":day,"tiles":{"x":floori(loc[0])+50,"z":floori(loc[1])+50,"width":4,"depth":4}}]}
	ck(scene.city_zoning.restore(scene.world,fixture,day),"Explicit QA historical annotation state")
	panel.close_panel()
	scene.workshop_save="save"
	var path:="user://originfall_world_%s.json"%scene.world.world_seed
	ck(await wait_until(func():return FileAccess.file_exists(path) and scene.workshop_save=="",60000),"Actual world Save action persists annotations")
	var peer=preload("res://game/scripts/independent_session.gd").new()
	ck(peer.configure(scene.world),"Fresh actual save-validation owner")
	var restored:Dictionary=peer.restore_file(path)
	var loaded_zone:=Zone.new()
	ck(not restored.is_empty() and loaded_zone.restore(scene.world,restored.view.get("city_zoning",{}),day) and loaded_zone.snapshot(scene.world)==fixture,"Checksummed save carries exact normalized zone annotation")
	if not restored.is_empty():
		var bad:Dictionary=peer.snapshot(restored.ecology)
		bad["view"]=restored.view.duplicate(true);bad.view.city_zoning.rows[0].tiles.width=33
		ck(peer.load_snapshot(bad).is_empty(),"Full save validation rejects over-limit zone before changing owner")
	peer.close_site_clearance()
	scene.city_zoning.erase(1)
	scene.workshop_save="restore"
	ck(await wait_until(func():return scene.workshop_save=="" and not scene.city_zoning.record(1).is_empty(),60000),"Actual world Load action restores zone registry into UI owner")
	ck(scene.city_zoning.snapshot(scene.world)==fixture and scene.workshop.living_population()==30,"Exact zone round-trip preserves all settlers")
	controller.queue_free();await process_frame
	print("CITY_ZONING_PANEL_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
