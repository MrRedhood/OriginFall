extends SceneTree
## Actual scene, no fixture mode, seeded rainforest and real visible asset tap.
var checks:=0
var failures:=0
func ck(v:bool,label:String)->void:
	checks+=1
	if not v:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func boundary(scene)->bool:
	var end:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<end:
		if scene.workshop!=null and scene.workshop.ready and scene.living!=null and scene.living.ready_for_life and scene.living.focus_job==null and scene.workshop.synchronized(scene._current_game_day()) and scene.workshop.loose!=null:return true
		await create_timer(.05).timeout
	return false
func visible_bamboo(scene)->Dictionary:
	for candidate in scene._inspect_candidates():
		if candidate.asset!="PLT-000163":continue
		var row:Dictionary=scene._natural_candidate(candidate.id)
		var ctx:Dictionary=scene._workshop_context()
		if row.is_empty() or scene.world.distance_m(row.lat,row.lon,ctx.lat,ctx.lon)>160:continue
		var xform:Transform3D=candidate.transform
		var bounds:AABB=candidate.bounds
		var point:=xform*(bounds.position+bounds.size*.5)
		if scene.camera.is_position_behind(point):continue
		var screen:Vector2=scene.camera.unproject_position(point)
		if not root.get_visible_rect().has_point(screen):continue
		var profile:Dictionary=scene.inspect_screen(screen)
		if profile.get("instance_id","")==candidate.id:return {"row":row,"screen":screen}
	return {}
func run()->void:
	var scene=load("res://planet_preview.tscn").instantiate();root.add_child(scene)
	ck(await boundary(scene),"Actual independent world ready")
	if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	ck(scene.workshop.production.inventory_snapshot().is_empty(),"No actual starting fixture stock")
	scene._jump(-0.33630356072501,-0.94561947829125);scene.zoom=60.0;scene._update_camera()
	await process_frame
	ck(await boundary(scene),"Actual rainforest focus ready")
	scene.living.game_speed=0
	var selected:Dictionary={}
	var end:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<end:
		selected=visible_bamboo(scene)
		if not selected.is_empty():break
		# Headless renderer/async imports may not provide a pickable mesh at the
		# same instant. Keep the test on the actual streamed chunk candidate and
		# exercise the real panel/dispatcher, not fake source registration.
		if scene.chunks.size()>=9:
			var ctx:Dictionary=scene._workshop_context()
			for rows in scene.chunk_natural.values():
				for row in rows:
					if row.asset=="PLT-000163" and scene.world.distance_m(row.lat,row.lon,ctx.lat,ctx.lon)<=160.0:
						selected={"row":row};break
				if not selected.is_empty():break
			if not selected.is_empty():break
		await create_timer(.2).timeout
	ck(not selected.is_empty(),"Actual streamed reachable bamboo candidate")
	if selected.is_empty():scene.queue_free();await process_frame;quit(1);return
	var item:Dictionary=selected.row;var context:Dictionary=scene._workshop_context()
	var loose=scene.workshop.loose
	var fake:=item.duplicate(true);fake.asset="PLT-000026"
	ck(not scene.workshop.gather_selected_loose(scene.living.ecology,fake,"bamboo_culm",context.lat,context.lon).ok,"Changed species cannot create stock")
	fake=item.duplicate(true);fake.id="PLANT:20261227:0:0"
	ck(not scene.workshop.gather_selected_loose(scene.living.ecology,fake,"bamboo_culm",context.lat,context.lon).ok,"Changed procedural identity rejected")
	var remote:Array=scene.world.geodesic(item.lat,item.lon,500,0)
	ck(not scene.workshop.gather_selected_loose(scene.living.ecology,item,"bamboo_culm",remote[0],remote[1]).ok,"Remote actor cannot materialize source")
	ck(scene.workshop.production.inventory_snapshot().is_empty(),"Rejected commands do not credit stock")
	var actual_ray:bool=selected.has("screen")
	var panel=scene.profile_panel
	if actual_ray:scene._tap_profile(selected.screen)
	else:
		var inspected:Dictionary=scene.profile_catalog.inspect(item.asset,item.id)
		scene.selected_natural_id=item.id
		panel.open_profile(inspected,scene._gather_actions(inspected),scene._queue_selected_gather)
	ck(panel.visible and panel.current.instance_id==item.id and panel.body.text.contains("bamboo_culm") and panel.body.text.contains("60 in-game days"),"Actual selected plant profile with exact resource and renewal rule")
	var button:Button
	for child in panel.action_bar.get_children():
		if child is Button and child.text=="Collect Bamboo culm":button=child;break
	ck(button!=null,"Actual new collect button offered")
	if button==null:scene.queue_free();quit(1);return
	button.pressed.emit()
	end=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<end and not scene.pending_gather.is_empty():await create_timer(.05).timeout
	var d:Dictionary=loose._branch_definition(item.id,"bamboo_culm",scene.living.ecology.plant_locations)
	ck(not d.is_empty() and scene.workshop.production.available("bamboo_culm")==d.capacity and loose.receipts.size()==1,"Actual selected plant button collects exact finite stock")
	if d.is_empty():scene.queue_free();quit(1);return
	ck(loose.sites[d.id].remaining==0 and scene.workshop.production.audit().valid,"Source exhausted and stock conserved")
	ck(not scene.workshop.gather_selected_loose(scene.living.ecology,item,"bamboo_culm",context.lat,context.lon).ok and loose.receipts.size()==1,"Repeated exact source rejected")
	scene.pending_discovery=true
	end=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<end and scene.pending_discovery:await create_timer(.05).timeout
	ck(scene.gather_panel.visible and not scene.gather_panel.rows.any(func(row):return row.id==d.id),"Actual refreshed nearby panel excludes exhausted selected source")
	print("BAMBOO_UI_QA checks=",checks," failures=",failures," source=",d.id," units=",d.capacity," real_ray=",actual_ray)
	scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
