extends SceneTree
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=5)->void:
	for i in n:await process_frame
func mouse(pos:Vector2,pressed:bool)->void:
	var e:=InputEventMouseButton.new()
	e.position=pos;e.global_position=pos;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed
	Input.parse_input_event(e)
func touch(pos:Vector2,pressed:bool)->void:
	var e:=InputEventScreenTouch.new();e.index=0;e.position=pos;e.pressed=pressed
	Input.parse_input_event(e)
func click(scene:Node,c:Control,changed:Callable)->void:
	var pos:=c.get_global_rect().get_center()
	var prior:Vector3=scene._camera_focus
	touch(pos,true);ck(not scene._gestures.accepted.has(0),"UI contact not accepted as camera gesture")
	touch(pos,false);await frames()
	if not changed.call():
		mouse(pos,true);mouse(pos,false);await frames()
	ck(scene._camera_focus==prior,"UI input does not pan camera")
func button_at(n:Node,caption:String)->Button:
	if n is Button and n.text==caption:return n
	for child in n.get_children():
		var b:=button_at(child,caption)
		if b!=null:return b
	return null
func inside(c:Control,screen:Vector2)->bool:
	return Rect2(Vector2.ZERO,screen).grow(1).encloses(c.get_global_rect())
func move_camera(start:Vector2,end:Vector2)->void:
	touch(start,true)
	var e:=InputEventScreenDrag.new();e.index=0;e.position=end;e.relative=end-start
	Input.parse_input_event(e)
	touch(end,false)
	await frames()
func run()->void:
	Input.use_accumulated_input=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor=1.0 # Explicit pixel-identical fixture, independent of default UI density.
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene)
	await frames()
	ck(scene.start_world("20261227").ok,"actual canonical native world")
	await frames()
	var drawer:Control=scene.management_panel
	ck(is_instance_valid(drawer) and drawer.pages.size()==4 and drawer.tabs.size()==4,"four real management pages")
	ck(scene.session.last_state.humans==5 and scene.rows.size()==5,"five actual native founders")
	# Top controls may gain a second time row; test a real increased top
	# rectangle in addition to the original scene's current responsive height.
	drawer._top_bar.offset_bottom=maxf(176,drawer._top_bar.offset_bottom)
	for screen in [Vector2i(720,480),Vector2i(960,600),Vector2i(1600,720),Vector2i(2400,1080)]:
		root.size=screen;await frames()
		var bounds:=Vector2(screen)
		ck(inside(drawer.panel,bounds),"management fully inside viewport "+str(screen))
		ck(not drawer.panel.get_global_rect().intersects(drawer._top_bar.get_global_rect()),"no top-control overlap "+str(screen))
		ck(drawer.scroll.size.y>30,"scroll body retains useful height "+str(screen))
		ck(drawer.panel.size.x<=380,"bounded sidebar width "+str(screen))
		var hash:String=scene.session.last_state.hash
		for i in [0,1,2,3]:
			var b:Button=drawer.tabs[i]
			ck(inside(b,bounds) and b.size.y>=48,"touch-sized tabs "+str(screen))
			await click(scene,b,func():return drawer.active_page==i)
			ck(drawer.active_page==i,"actual tab click "+str(i)+" "+str(screen))
			for j in 4:ck(drawer.pages[j].visible==(i==j),"only selected management page shown")
			if i==0:ck(scene._resident_list.is_visible_in_tree() and scene._suggest.is_visible_in_tree() and not scene._autonomy_box.is_visible_in_tree(),"resident controls preserved")
			if i==1:ck(scene._autonomy_box.is_visible_in_tree() and scene._camp_box.is_visible_in_tree() and scene._supply_button.is_visible_in_tree() and scene._build_button.is_visible_in_tree() and not scene._resident_list.is_visible_in_tree(),"actual settlement controls accessible")
			if i==2:
				var inspect:=button_at(drawer.pages[2],"Inspect terrain here")
				ck(inspect!=null and inspect.is_visible_in_tree() and not scene._site_list.is_visible_in_tree(),"terrain controls preserved")
				if inspect!=null:
					drawer.scroll.ensure_control_visible(inspect);await frames()
					scene.chunk_detail={}
					await click(scene,inspect,func():return not scene.chunk_detail.is_empty() or scene._pending_chunk_detail!=null)
					var deadline:=Time.get_ticks_msec()+5000
					while scene.chunk_detail.is_empty() and Time.get_ticks_msec()<deadline:await process_frame
					ck(scene.chunk_detail.get("ok",false) and scene._chunk_detail_label.text.contains("Native integer game units"),"terrain shows actual native chunk stock")
			if i==3:ck(scene.native_recipe_guide.is_visible_in_tree() and scene.native_recipe_guide._offer.disabled,"native recipe guide visible; absent camp blocks proposals")
		ck(scene.session.last_state.hash==hash,"management navigation and terrain inspection do not change native state")
		ck(drawer.summary.text.contains("5 humans") and drawer.summary.text.contains("Day 0"),"summary sourced from real native state")
		await click(scene,drawer.close_button,func():return not drawer.panel.visible)
		ck(not drawer.panel.visible and drawer.open_button.visible and inside(drawer.open_button,bounds),"collapse frees world view "+str(screen))
		var point:=Vector2(screen.x-95,drawer.open_button.get_global_rect().end.y+55)
		var old:Vector3=scene._camera_focus
		await move_camera(point,point+Vector2(-40,35))
		ck(scene._camera_focus!=old,"uncovered former sidebar accepts camera drag "+str(screen))
		ck(scene.session.last_state.hash==hash,"camera does not change authoritative state")
		await click(scene,drawer.open_button,func():return drawer.panel.visible)
		ck(drawer.panel.visible and not drawer.open_button.visible and drawer.active_page==3,"reopen restores active page")
		await click(scene,drawer.tabs[0],func():return drawer.active_page==0)
		# Re-centre the visible world for next iteration, without native mutation.
		scene.focus_native_cell(Vector2i.ZERO);await frames()
	root.size=Vector2i(960,600);await frames()
	await click(scene,drawer.tabs[0],func():return drawer.active_page==0)
	drawer.scroll.ensure_control_visible(scene._resident_list);await frames()
	ck(scene._resident_list.item_count==5,"native resident list has exactly five founders")
	# Click an actual resident row via Godot input. All initial founders
	# share one cell, so this selection does not invent a camera location.
	var row_index:=1
	var resident_id:String=str(scene._resident_list.get_item_metadata(row_index))
	var row_rect:Rect2=scene._resident_list.get_item_rect(row_index)
	var row_pos:Vector2=scene._resident_list.get_global_rect().position+row_rect.get_center()
	touch(row_pos,true);ck(not scene._gestures.accepted.has(0),"resident row touch stays in UI");touch(row_pos,false);await frames()
	if scene.selected_id!=resident_id:
		mouse(row_pos,true);mouse(row_pos,false);await frames()
	ck(scene.selected_id==resident_id and scene._detail.text.contains(scene.rows[resident_id].display_name),"actual resident row selection updates identity detail")
	scene._target_x.value=1;scene._target_y.value=0
	drawer.scroll.ensure_control_visible(scene._suggest);await frames()
	var previous_day:int=scene.session.last_state.day
	await click(scene,scene._suggest,func():return scene.last_status.begins_with("Travel suggestion"))
	ck(scene.last_status.begins_with("Travel suggestion") and scene.session.last_state.day==previous_day,"real voluntary travel suggestion, no direct time advance")
	await click(scene,drawer.tabs[1],func():return drawer.active_page==1)
	drawer.scroll.ensure_control_visible(scene._autonomy_box);await frames()
	await click(scene,scene._autonomy_box,func():return scene.session.autonomy_status().autonomy)
	ck(scene.session.autonomy_status().autonomy and not scene._camp_box.disabled,"actual native autonomy policy toggled via UI")
	drawer.scroll.ensure_control_visible(scene._camp_box);await frames()
	await click(scene,scene._camp_box,func():return scene.session.autonomy_status().camp_reserves)
	ck(scene.session.autonomy_status().camp_reserves,"actual native camp policy toggled via UI")
	drawer.scroll.ensure_control_visible(scene._autonomy_box);await frames()
	await click(scene,scene._autonomy_box,func():return not scene.session.autonomy_status().autonomy)
	ck(not scene.session.autonomy_status().camp_reserves and scene._camp_box.disabled,"existing authoritative policy constraint retained")
	ck(scene.settlements.is_empty() and scene.site_markers.is_empty(),"settings do not fabricate settlement or stock")
	print("NATIVE MANAGEMENT UI checks=",checks," failures=",failures," viewport_count=4")
	scene.queue_free();await frames();quit(1 if failures else 0)
