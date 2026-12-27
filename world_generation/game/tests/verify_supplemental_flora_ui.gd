extends "res://game/tests/verify_real_gather_feedback.gd"
## Actual new-world scene and the existing selected-plant UI/finite owner path.
const NEW_SEED=1234567
const EXACT_ASSETS=["PLT-000002","PLT-000004","PLT-000005","PLT-000008","PLT-000041"]
func run()->void:
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(NEW_SEED,false);root.add_child(scene)
	ck(await boundary(scene),"Actual generated revision1 world ready")
	if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	ck(scene.world.flora_revision()==preload("res://planet_world.gd").FLORA_CURRENT and scene.workshop.production.inventory_snapshot().is_empty(),"Actual new world revision, no fixture stock")
	scene._jump(-0.79519478035817,-2.62951306029604);scene.zoom=70.0;scene._update_camera()
	await process_frame
	ck(await boundary(scene),"Actual eligible temperate habitat focus")
	scene.living.game_speed=0
	var selected:Dictionary={}
	var end:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<end:
		var ctx:Dictionary=scene._workshop_context()
		# Prefer an actual imported mesh ray pick. Headless async import
		# timing may not expose a mesh yet; real streamed row is sufficient
		# for regression of the actual selection/action/owner dispatcher.
		for candidate in scene._inspect_candidates():
			if candidate.asset not in EXACT_ASSETS:continue
			var row:Dictionary=scene._natural_candidate(candidate.id)
			if not row.get("supplemental",false) or scene.world.distance_m(row.lat,row.lon,ctx.lat,ctx.lon)>160:continue
			var point:Vector3=candidate.transform*candidate.bounds.get_center()
			if scene.camera.is_position_behind(point):continue
			var screen:Vector2=scene.camera.unproject_position(point)
			if not root.get_visible_rect().has_point(screen):continue
			if scene.inspect_screen(screen).get("instance_id","")==row.id:selected={"row":row,"screen":screen};break
		if not selected.is_empty():break
		if scene.chunks.size()>=9:
			for rows in scene.chunk_natural.values():
				for row in rows:
					if row.get("supplemental",false) and row.asset in EXACT_ASSETS and scene.world.distance_m(row.lat,row.lon,ctx.lat,ctx.lon)<=160:
						selected={"row":row};break
				if not selected.is_empty():break
			if not selected.is_empty():break
		await create_timer(.2).timeout
	ck(not selected.is_empty(),"Actual streamed reachable supplemental plant")
	if selected.is_empty():scene.queue_free();await process_frame;quit(1);return
	var item:Dictionary=selected.row
	if selected.has("screen"):scene._tap_profile(selected.screen)
	else:select_streamed(scene,item)
	var panel=scene.profile_panel
	var id:String={"PLT-000002":"wild_pear","PLT-000004":"blackberry","PLT-000005":"raspberry","PLT-000008":"wild_strawberry","PLT-000041":"dandelion_leaf"}[item.asset]
	var name:String=scene.workshop.production.resource(id).name
	ck(panel.visible and panel.current.instance_id==item.id and panel.body.text.contains("revisions 1 and 2") and panel.body.text.contains("Historical revision 0 and reference worlds"),"Actual profile explains conditional habitat availability")
	var button:=button_for(panel,"Collect "+name)
	ck(button!=null,"Actual canonical mature fruit/green action")
	if button==null:scene.queue_free();quit(1);return
	button.pressed.emit()
	ck(await wait_action(scene),"Actual selected supplemental source work resolved")
	ck(scene.workshop.production.available(id)>0 and scene.workshop.gathering.receipts.size()==1 and scene.workshop.production.audit().valid,"Actual finite source ledger committed")
	ck(panel.visible and panel.current.instance_id==item.id and panel.action_feedback.text.contains("Recovered"),"Actual inline success retained on profile")
	ck(scene.living.ecology.plant_locations.has(item.id) and scene.living.ecology.plant_locations[item.id].asset==item.asset,"Actual persistent source identity retained")
	print("SUPPLEMENTAL_FLORA_UI checks=",checks," failures=",failures," source=",item.id," asset=",item.asset," units=",scene.workshop.production.available(id)," ray=",selected.has("screen"))
	scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
