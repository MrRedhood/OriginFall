extends "res://game/tests/verify_real_bamboo_gather_ui.gd"
## Exercise the actual selected-plant UI and authoritative finite source owner.
func button_for(panel,text:String)->Button:
	for child in panel.action_bar.get_children():
		if child is Button and child.text==text:return child
	return null
func select_streamed(scene,item:Dictionary)->void:
	var profile:Dictionary=scene.profile_catalog.inspect(item.asset,item.id)
	scene.selected_natural_id=item.id
	scene.profile_panel.open_profile(profile,scene._gather_actions(profile),scene._queue_selected_gather)
func wait_action(scene)->bool:
	var end:=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<end:
		if scene.pending_gather.is_empty():return true
		await create_timer(.05).timeout
	return false
func run()->void:
	var scene=load("res://planet_preview.tscn").instantiate();root.add_child(scene)
	ck(await boundary(scene),"Actual independent world ready")
	if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	ck(scene.workshop.production.inventory_snapshot().is_empty(),"No synthetic stock")
	scene._jump(-0.33630356072501,-0.94561947829125);scene.zoom=60.0;scene._update_camera()
	await process_frame
	ck(await boundary(scene),"Actual rainforest focus ready")
	scene.living.game_speed=0
	var choices:Array[Dictionary]=[]
	var end:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<end:
		choices.clear();var ctx:Dictionary=scene._workshop_context()
		for rows in scene.chunk_natural.values():
			for row in rows:
				if row.asset=="PLT-000163" and scene.world.distance_m(row.lat,row.lon,ctx.lat,ctx.lon)<=160.0:choices.append(row)
		if choices.size()>=2:break
		await create_timer(.2).timeout
	ck(choices.size()>=2,"Two actual streamed reachable bamboo sources")
	if choices.size()<2:scene.queue_free();await process_frame;quit(1);return
	var first:Dictionary=choices[0];var second:Dictionary=choices[1]
	var real_pick:Dictionary=visible_bamboo(scene)
	if not real_pick.is_empty():
		first=real_pick.row
		for row in choices:
			if row.id!=first.id:second=row;break
		scene._tap_profile(real_pick.screen)
	else:select_streamed(scene,first)
	var panel=scene.profile_panel
	ck(panel.visible and panel.current.instance_id==first.id and not panel.action_pending and not panel.action_feedback.visible,"Specific source profile starts clear")
	var button:=button_for(panel,"Collect Bamboo culm")
	ck(button!=null,"Actual verified resource action")
	if button==null:scene.queue_free();quit(1);return
	# Invalid direct route must fail without creating a pending request.
	scene._queue_selected_gather("loose:oak_log")
	ck(scene.pending_gather.is_empty() and panel.visible and panel.action_feedback.text.contains("not available"),"Invalid species action inline, card remains")
	var serial:int=panel.profile_revision
	# No awaits between these requests: the queued flag and button lock are
	# synchronously observable, not race-prone timing expectations.
	button.pressed.emit()
	ck(panel.action_pending and button.disabled and panel.action_feedback.text.contains("queued") and not scene.pending_gather.is_empty(),"Real button shows pending and disables duplicate press")
	var pending:Dictionary=scene.pending_gather.duplicate(true)
	button.pressed.emit()
	ck(scene.pending_gather==pending,"Duplicate signal cannot enqueue extra stock request")
	ck(await wait_action(scene),"Real finite source transaction completes")
	var loose=scene.workshop.loose
	var stock:int=scene.workshop.production.available("bamboo_culm")
	ck(stock>=4 and stock<=8 and loose.receipts.size()==1 and scene.workshop.production.audit().valid,"Exactly one real finite receipt")
	ck(panel.visible and panel.current.instance_id==first.id and panel.profile_revision==serial and not panel.action_pending and not button.disabled and panel.action_feedback.text.contains("Recovered"),"Success stays inline on exact profile and enables more choices")
	ck(panel.current.get("observed",{}).size()>0,"Observed fields refreshed from read-only living owner")
	button.pressed.emit()
	ck(await wait_action(scene),"Actual repeated depleted source request resolved")
	ck(panel.visible and panel.current.instance_id==first.id and panel.profile_revision==serial and not panel.action_pending and panel.action_feedback.text.contains("Gathering blocked") and panel.action_feedback.text.contains("exhausted"),"Failure explains depletion without closing profile")
	ck(scene.workshop.production.available("bamboo_culm")==stock and loose.receipts.size()==1,"Depleted request did not alter stock")
	# Queue a *real* second source then select a new card before next frame.
	select_streamed(scene,second)
	var another:=button_for(panel,"Collect Bamboo culm")
	ck(another!=null,"Second actual source action")
	if another==null:scene.queue_free();quit(1);return
	another.pressed.emit()
	ck(panel.action_pending and not scene.pending_gather.is_empty(),"Second source queued")
	select_streamed(scene,first)
	var new_revision:int=panel.profile_revision
	var first_button:=button_for(panel,"Collect Bamboo culm")
	first_button.pressed.emit()
	ck(not panel.action_pending and panel.action_feedback.text.contains("Another gathering request"),"New selection safely reports previous pending work")
	var new_feedback:String=panel.action_feedback.text
	ck(await wait_action(scene),"Previous source finishes after selection changes")
	ck(panel.visible and panel.current.instance_id==first.id and panel.profile_revision==new_revision and panel.action_feedback.text==new_feedback,"Stale response cannot close, overwrite or lock another card")
	ck(loose.receipts.size()==2 and scene.workshop.production.available("bamboo_culm")>stock and scene.workshop.production.audit().valid,"Second exact source commits once independently")
	# Closing must reset presentation state, not inventory.
	panel.close_profile()
	ck(not panel.visible and panel.current.is_empty() and not panel.action_pending and not panel.action_feedback.visible,"Close resets inline state only")
	print("GATHER_FEEDBACK_QA checks=",checks," failures=",failures," exact_receipts=",loose.receipts.size()," stock=",scene.workshop.production.available("bamboo_culm")," real_ray=",not real_pick.is_empty())
	scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
