extends SceneTree
const SiteReview=preload("res://game/scripts/placement_review_card.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Water=preload("res://game/scripts/local_water_service.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=6)->void:
	for i in n:await process_frame
func wait_boundary(scene)->bool:
	var deadline:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<deadline:
		if scene.workshop!=null and scene.workshop.ready and scene.living!=null and scene.living.ready_for_life and scene.living.focus_job==null and scene.workshop.synchronized(scene._current_game_day()) and scene.workshop.site_clearance!=null and scene.worker==null:return true
		await create_timer(.05).timeout
	return false
func wait_quote(scene,orientation:int)->bool:
	var end:=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<end:
		var panel=scene.construction_panel
		var q:Dictionary=scene.site_footprint.current
		if not q.is_empty() and int(q.orientation_deg)==orientation and not panel._place.disabled and panel._review_matches(panel._site_context()) and panel._review_card.current.get("orientation")==orientation and panel._review_card.current.get("status") in ["Suitable","Caution"]:return true
		await create_timer(.05).timeout
	return false
func box(c:Control)->Rect2:
	var first:=Geometry.point(c,Vector2.ZERO)
	return Rect2(first,Geometry.point(c,c.size)-first)
func touch_target(c:Control)->bool:
	var r:=box(c);return r.size.x>=43.8 and r.size.y>=43.8 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(r)
func tap(c:Control,changed:Callable)->void:
	var p:=Geometry.point(c,c.size*.5)
	for d in [true,false]:
		var e:=InputEventScreenTouch.new();e.position=p;e.index=0;e.pressed=d;root.push_input(e,false)
	await frames(4)
	if not changed.call():
		for d in [true,false]:
			var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=d;root.push_input(e,false)
		await frames(5)
func wait_chunks(scene)->bool:
	var deadline:=Time.get_ticks_msec()+90000
	while Time.get_ticks_msec()<deadline:
		if scene.worker==null and scene.chunks.size()==25:return true
		await create_timer(.05).timeout
	return false
func snapshot(scene)->String:return JSON.stringify([scene.workshop.construction.snapshot(),scene.workshop.production.snapshot()]).sha256_text()
func capture(name:String)->void:
	var dir:=OS.get_environment("ORIGINFALL_PLACEMENT_CAPTURE")
	if dir.is_empty():return
	var img:=root.get_texture().get_image()
	if img!=null:img.save_png(dir+"/"+name+"_%dx%d.png"%[root.size.x,root.size.y])
func run()->void:
	Input.use_accumulated_input=false;root.size=Vector2i(640,320);root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.enable_development_fixture_before_tree()
	root.add_child(scene)
	ck(await wait_boundary(scene),"Real independent seeded owner")
	if failures:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	scene._jump(-0.48476457217222,-2.10800875924686)
	ck(await wait_boundary(scene),"Actual known rain catchment site")
	ck(await wait_chunks(scene),"All 25 actual local terrain chunks ready before visuals")
	var panel=scene.construction_panel
	var ready:int=scene.workshop.construction.current_day()
	scene._toggle_workshop();await frames()
	ck(panel.select_building_definition(Water.BASIN_TYPE),"Actual rainwater catchment selected")
	var before:=snapshot(scene)
	for dimensions in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=dimensions;await frames(8)
		ck(touch_target(panel._review_toggle),"Real Review entry full physical target "+str(dimensions))
		await tap(panel._review_toggle,func():return panel._review_mode)
		ck(panel._review_mode and panel._review_card.visible and not panel._tab_scroll.visible and not panel._review_tabs.visible,"Actual compact mode replaces only workshop details")
		ck(await wait_quote(scene,panel._orientation_deg),"Actual exact current site review ticket and ghost")
		var card=panel._review_card
		ck(card.current.definition_id==Water.BASIN_TYPE and card.current.shortage==panel._review_assessment.shortage,"Exact authoritative first-stage shortages copied")
		ck(card.current.orientation==panel._orientation_deg and card.current.full_detail==panel._site_label.text and panel._review_title.text==card.current.status and card.cost_label.get_visible_line_count()>=1,"No divergent ghost orientation or full assessment")
		ck(card.current.status in ["Suitable","Caution"] and not card.current.shortage.is_empty(),"Actual assessable site with exact missing stock, no grant")
		ck(card.current.total_materials==panel._review_total and (card.current.status!="Suitable" or card.current.summary.contains("Alluvial clay")),"Exact blueprint total and shortage display")
		var bill:String=card.current.get("bill","")
		ck(card.full_detail.visible and card.full_detail.scroll_active and card.full_detail.size.y>0 and bill.contains("Alluvial clay ×8") and card.full_detail.text.ends_with(bill+"\n\n"+panel._site_label.text) and card.full_detail.text.begins_with(str(card.current.name)+" · "+str(card.current.status)) and card.full_detail.text.contains(str(card.current.survey_water_note)) and str(card.current.survey_water_note)==SiteReview.survey_water_note(panel._review_assessment.site_survey),"Exact bill and complete scrollable assessment at "+str(dimensions))
		var heading_font:Font=card.cost_label.get_theme_font("font")
		var heading_width:float=heading_font.get_string_size(card.cost_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,card.cost_label.get_theme_font_size("font_size")).x
		ck(card.cost_label.text==(card.current.summary if dimensions.x>=1600 else card.current.survey_compact) and str(card.current.survey_brief)==SiteReview.survey_brief(panel._review_assessment.site_survey) and str(card.current.survey_brief).contains("slope") and (dimensions.x>=1600 or (str(card.current.survey_compact)==SiteReview.survey_compact(panel._review_assessment.site_survey) and heading_width<=card.cost_label.size.x+0.5)),"Responsive exact survey heading fits without clipping "+str(dimensions))
		print("COMPACT_LAYOUT ",dimensions," card=",box(panel)," review=",box(panel._review_toggle)," close=",box(panel._review_close)," rotate=",box(card.rotate_button)," plan=",box(card.plan_button)," cancel=",box(card.cancel_button)," receipt=",card.current)
		ck(touch_target(panel._review_toggle) and touch_target(panel._review_close) and touch_target(card.rotate_button) and touch_target(card.plan_button) and touch_target(card.cancel_button),"All compact controls >=44 physical pixels and on-screen "+str(dimensions))
		ck(not box(panel).intersects(box(scene.hud_layout._dock)) and not box(panel).intersects(box(scene.hud_layout._stock_row)),"Map overlay does not obscure live dock or stock counters")
		ck(snapshot(scene)==before and scene.workshop.construction.current_day()==ready,"Opening review does not mutate owner or calendar")
		if dimensions.x==640:
			var original_zoom:float=scene.zoom
			for i in 15:
				var wheel:=InputEventMouseButton.new();wheel.button_index=MOUSE_BUTTON_WHEEL_UP;wheel.position=Vector2(205,178);wheel.global_position=wheel.position;wheel.pressed=true;root.push_input(wheel,false)
			await frames(8)
			ck(scene.zoom<original_zoom and snapshot(scene)==before,"Actual visible-map zoom leaves authoritative quote/ownership unchanged")
		capture("ready")
		var old:int=panel._orientation_deg
		var camera_before:Vector3=scene.target
		await tap(card.rotate_button,func():return panel._orientation_deg!=old)
		ck(panel._orientation_deg==(old+90)%360 and await wait_quote(scene,panel._orientation_deg),"Physical Rotate actual cardinal outline and quote")
		ck(snapshot(scene)==before and scene.target==camera_before,"Rotation no stock/project changes or camera pan")
		await tap(card.cancel_button,func():return panel._preview_cancelled)
		ck(panel._preview_cancelled and panel._review_card.current.status=="Paused" and card.plan_button.disabled and card.cancel_button.text=="Resume" and scene.site_footprint.current.is_empty(),"Actual Cancel preview clears ghost and gates Plan")
		capture("cancelled")
		await tap(card.cancel_button,func():return not panel._preview_cancelled)
		ck(not panel._preview_cancelled and await wait_quote(scene,panel._orientation_deg),"Actual Resume fresh quote")
		ck(snapshot(scene)==before,"Cancel/resume no stock or phantom plans")
		await tap(panel._review_toggle,func():return not panel._review_mode)
		ck(not panel._review_mode and panel._tab_scroll.visible and panel._site_label.is_visible_in_tree(),"Details returns exact complete original assessment")
		ck(panel._tab_scroll.scroll_vertical>0,"Full assessment jump accounts for scroll")
		ck(snapshot(scene)==before,"Details read-only")
		if dimensions.x==640:
			await tap(panel._review_toggle,func():return panel._review_mode)
			ck(await wait_quote(scene,panel._orientation_deg),"Compact review current before real map gesture")
			var prior:Vector3=scene.target
			var point:=Vector2(205,178)
			var down:=InputEventScreenTouch.new();down.position=point;down.index=0;down.pressed=true;root.push_input(down,false);await process_frame
			var drag:=InputEventScreenDrag.new();drag.position=point+Vector2(24,7);drag.relative=Vector2(24,7);drag.index=0;root.push_input(drag,false);await process_frame
			var up:=InputEventScreenTouch.new();up.position=drag.position;up.index=0;up.pressed=false;root.push_input(up,false);await frames()
			ck(scene.target.distance_to(prior)>0.1 and snapshot(scene)==before,"Actual open map accepts camera drag beside compact card without owner action")
			var new_context:Dictionary=scene._workshop_context()
			var next_deadline:=Time.get_ticks_msec()+20000
			while Time.get_ticks_msec()<next_deadline and (panel._review_context.get("lat")!=new_context.lat or panel._review_context.get("lon")!=new_context.lon):await create_timer(.05).timeout
			ck(panel._review_context.get("lat")==new_context.lat and panel._review_context.get("lon")==new_context.lon,"Compact review refreshes actual changed site coordinates")
			await tap(panel._review_toggle,func():return not panel._review_mode)
			scene._jump(-0.48476457217222,-2.10800875924686)
			ck(await wait_boundary(scene),"Return to exact real site after gesture")
			ck(await wait_chunks(scene),"All 25 actual chunks restored at reviewed site")
	# Current V17 actual alternate material plan remains the same choice in
	# compact review. No substitute is invented and no stock is moved.
	ck(panel.select_building_definition("BLD-000021") and panel._material_picker.item_count==2,"Actual two-owner-material-plan options")
	panel._material_picker.select(1);panel._material_picker.item_selected.emit(1)
	var selected_plan:Dictionary=scene.workshop.construction.construction_material_plan("BLD-000021","cobble_anchors")
	var exact_total:Dictionary={}
	for stage in selected_plan.stages:
		for id in stage.materials:exact_total[id]=int(exact_total.get(id,0))+int(stage.materials[id])
	await tap(panel._review_toggle,func():return panel._review_mode)
	var order_end:=Time.get_ticks_msec()+20000
	while Time.get_ticks_msec()<order_end and (panel._review_card.current.get("material_plan")!="cobble_anchors" or panel._review_card.current.get("status")=="Waiting"):await create_timer(.05).timeout
	ck(panel._review_card.current.material_plan=="cobble_anchors" and panel._review_card.current.total_materials==exact_total and panel._review_card.current.full_detail.contains("Local cobble anchors"),"Compact review uses actual selected substitute quote, not default stage material")
	ck(exact_total.get("cobble")==3 and not exact_total.has("river_pebble") and panel._review_card.current.summary.contains("Local cobble anchors") and snapshot(scene)==before,"Chosen materials displayed exactly without reserving stock")
	capture("alternate")
	await tap(panel._review_toggle,func():return not panel._review_mode)
	# An actual future-era road remains blocked; the compact button cannot
	# bypass the existing assessment or accept a nonexistent technology.
	ck(panel.select_building_definition("BLD-000038"),"Actual Neolithic road selected")
	await frames()
	await tap(panel._review_toggle,func():return panel._review_mode)
	var blocked_end:=Time.get_ticks_msec()+20000
	while Time.get_ticks_msec()<blocked_end and panel._review_card.current.get("status")!="Blocked":await create_timer(.05).timeout
	ck(panel._review_mode and panel._review_card.current.status=="Blocked" and panel._review_card.plan_button.disabled,"Actual era gate shown and Plan disabled")
	await tap(panel._review_card.plan_button,func():return false)
	ck(snapshot(scene)==before,"Blocked physical Plan cannot place or consume")
	capture("blocked")
	await tap(panel._review_toggle,func():return not panel._review_mode)
	ck(panel.select_building_definition(Water.BASIN_TYPE),"Return to actual eligible catchment")
	var ready_end:=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<ready_end and panel._place.disabled:await create_timer(.05).timeout
	# Actual genuine Plan action, not signal emission, exact checked owner.
	if panel._review_assessment.get("result")=="conditional":
		panel._tab_scroll.ensure_control_visible(panel._condition);await frames()
		await tap(panel._condition,func():return panel._condition.button_pressed)
		ck(panel._condition.button_pressed,"Explicit existing conditional acceptance")
	await tap(panel._review_toggle,func():return panel._review_mode)
	ck(await wait_quote(scene,panel._orientation_deg),"Final exact current owner quote")
	var count:int=scene.workshop.construction.instance_count()
	var stock_before:String=JSON.stringify(scene.workshop.production.snapshot()).sha256_text()
	ck(not panel._review_card.plan_button.disabled,"Real reviewed Plan enabled by actual assessment")
	await tap(panel._review_card.plan_button,func():return scene.workshop.construction.instance_count()>count)
	ck(scene.workshop.construction.instance_count()==count+1,"Physical Plan creates exactly one genuine project")
	var instances:Array=scene.workshop.construction.list_instances()
	ck(not instances.is_empty() and instances.back().definition_id==Water.BASIN_TYPE and instances.back().status=="planned" and int(instances.back().orientation_deg)==panel._orientation_deg,"Exact owner record, no instant construction")
	ck(JSON.stringify(scene.workshop.production.snapshot()).sha256_text()==stock_before and scene.workshop.production.audit().valid,"Planning did not reserve or fabricate resources")
	ck(panel._active_tab==1 and not panel._review_mode and panel._current_instance==str(instances.back().id) and scene.site_footprint.current.is_empty(),"Accepted Plan navigates actual new project and clears the preview")
	capture("planned")
	await tap(panel._review_close,func():return not panel.visible)
	ck(not panel.visible and not panel._review_mode and scene.site_footprint.current.is_empty(),"Physical close clears presentation state and ghost")
	print("COMPACT_SITE_REVIEW checks=",checks," failures=",failures," owner_hash=",snapshot(scene))
	scene.queue_free();await frames();quit(1 if failures else 0)
