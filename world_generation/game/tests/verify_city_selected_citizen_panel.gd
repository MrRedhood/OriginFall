extends "res://game/tests/verify_real_camera_gestures.gd"
const Physical=preload("res://game/scripts/physical_screen_geometry.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")

func frames(count:int=8)->void:
	for i in count:await process_frame

func settle_day(sc,target:int)->bool:
	var e=sc.living.ecology;var s=sc.workshop;var loops:=0
	while int(e.tick)/Ecology.DAY_TICKS<target and loops<2000:e.advance_days(target,128);loops+=1
	if loops>=2000:return false
	loops=0
	while not s.synchronized(target) and loops<2000:
		var r:Dictionary=s.advance(target,128)
		if not r.ok:printerr(r);return false
		loops+=1
	return s.synchronized(target)

func follow_floor(sc)->bool:
	var transform:=Physical.window_from_local(sc.follow_button)
	return sc.follow_button.visible and sc.follow_button.size.x*transform.x.length()>=47.5 and sc.follow_button.size.y*transform.y.length()>=47.5

func _run()->void:
	Input.use_accumulated_input=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_factor=.75
	root.size=Vector2i(960,600);await frames()
	var menu=Controller.instantiate();root.add_child(menu);await process_frame
	menu.menu.find_child("PlayButton",true,false).pressed.emit()
	var seed:LineEdit=menu.menu.find_child("WorldSeed",true,false);seed.text="-2026123119";seed.text_changed.emit(seed.text)
	menu.menu.find_child("StartNewButton",true,false).pressed.emit()
	await menu.await_world_instance()
	if not await CampStart.place(self,menu.world):ck(false,"Real campfire placement");quit(1);return
	ck(await wait_world(menu),"Actual world and living resident view ready")
	var sc=menu.world
	if sc==null:quit(1);return
	sc.living.game_speed=0.0
	root.size=Vector2i(640,320);await frames(15)
	sc._jump(sc.workshop.camp.point[0],sc.workshop.camp.point[1]);sc.zoom=15.0;sc._update_camera();sc.settler_refresh=0.0
	await frames(15)
	var citizen:=await _real_visible_citizen(sc)
	ck(not citizen.is_empty(),"Actual rendered citizen accessible through compact mobile viewport")
	if citizen.is_empty():quit(1);return
	touch(0,citizen.pos,true);touch(0,citizen.pos,false);await frames()
	ck(sc.followed_citizen_id==citizen.id and sc.zoom<=12 and sc.profile_panel.visible and str(sc.profile_panel.current.instance_id)==str(citizen.id),"Real touch selects exact resident and enables existing close follow")
	var selected:Dictionary=sc.workshop.survival.resident_profile(citizen.id)
	var text:String=str(sc.profile_panel.current.observed.get("Career & education",""))
	ck(not text.is_empty() and text==str(sc._selected_citizen_career_observed(citizen.id).get("Career & education","")) and sc.profile_panel.title_label.text==selected.display_name,"Exact actual selected citizen career and education record")
	var body:String=sc.profile_panel.body.text
	ck(body.count("Career & education")==1 and body.contains("Current movement") and body.find("Current movement")<body.find("Career & education") and body.contains("Education attained:"),"Prominent one-copy profile section with separate live movement")
	var opening_reason:="Study stops after age 30" if int(selected.age_days)+1>=31*365 else "Starter study must begin before adulthood"
	ck(body.contains("Evidence: completed game day 0") and body.contains("No recorded shift") and body.contains(opening_reason),"Opening adult has no fabricated profession or schooling")
	ck(follow_floor(sc) and Rect2(Vector2.ZERO,sc.ui_root.size).grow(2).encloses(sc.profile_panel.get_global_rect()),"Existing profile and physical follow target fit compact .75 UI")
	ck(settle_day(sc,1),"Actual ecological/economic/career/education next-day boundary while followed")
	await frames(20);sc._update_citizen_follow();await frames()
	ck(sc.followed_citizen_id==citizen.id and sc.profile_panel.visible and sc.profile_panel.title_label.text==selected.display_name,"Day refresh preserves same actual resident follow and profile")
	text=str(sc.profile_panel.current.observed.get("Career & education",""))
	ck(text.contains("Evidence: completed game day 1") and not text.contains("Evidence: completed game day 0") and text==str(sc._selected_citizen_career_observed(citizen.id).get("Career & education","")),"Settled-day section replaced, no stale occupation or enrollment evidence")
	root.size=Vector2i(1600,720);await frames(15)
	ck(follow_floor(sc) and Rect2(Vector2.ZERO,sc.ui_root.size).grow(2).encloses(sc.profile_panel.get_global_rect()),"Expanded landscape preserves actual section and physical follow target")
	var pos:Vector2=sc.follow_button.get_global_rect().get_center()
	touch(0,pos,true);touch(0,pos,false);await frames()
	ck(sc.followed_citizen_id.is_empty() and not sc.follow_button.visible and sc.profile_panel.visible,"Existing stop follow remains touch-accessible without closing citizen profile")
	sc.profile_panel.close_profile();menu.queue_free();await process_frame
	print("CITY_SELECTED_CITIZEN_PANEL_QA checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
