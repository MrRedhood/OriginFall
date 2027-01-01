extends "res://game/tests/verify_virtual_game_entry.gd"
const ActualCampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const STAFFING_SEED: int = -2026123107

func frames(count:int=8)->void:
	for i in count:await process_frame

func click_physical(control:Control)->void:
	var point:=Geometry.point(control,control.size*.5)
	check(Rect2(Vector2.ZERO,Vector2(root.size)).has_point(point),"Real control touch point inside physical screen")
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=point;event.global_position=point
		root.push_input(event,false);await process_frame
	await frames()

func run()->void:
	Input.use_accumulated_input=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_factor=.75
	root.size=Vector2i(960,600)
	var controller:=Menu.instantiate();root.add_child(controller)
	await process_frame
	controller.menu.show_play();controller.menu.seed_editor.text=str(STAFFING_SEED)
	if controller.storage.save_exists(STAFFING_SEED):printerr("Existing QA seed, refusing overwrite");quit(1);return
	controller.menu._start_new()
	await controller.await_world_instance()
	var scene=controller.world
	if scene==null:quit(1);return
	var ready:=await wait_for(func():return scene.workshop!=null and scene.workshop.ready and scene.camp_picker!=null and not scene.camp_picker.confirm.disabled and scene.living.focus_job==null and scene.living.requested.is_empty() and not controller.is_loading_world(),150000)
	check(ready,"Actual menu-launched seeded independent world and valid camp site")
	if not ready:controller.queue_free();await process_frame;quit(1);return
	check(await ActualCampStart.place(self,scene),"Actual physical camp confirmation after loading curtain")
	await frames()
	check(scene.camp_picker==null and scene.workshop.camp!=null and scene.workshop.synchronized(0),"Real starting settlement at completed day")
	if scene.workshop.camp==null:quit(1);return
	scene.living.game_speed=0
	var expected:Dictionary=scene._city_staffing_view()
	check(not expected.is_empty() and expected.population==30 and expected.available==30 and expected.requested==0,"Actual starter city has authoritative 30 adults and no job requests")
	check(expected.schools.tiers.starter.seats==0 and expected.schools.tiers.starter.campuses==0,"Unbuilt starter school contributes no classroom capacity")
	check(expected.demographics.population==30 and expected.demographics.adults==30 and expected.demographics.housing.capacity==0 and expected.demographics.housing.shortage==30,"Actual population and shelter capacity of new settlement")
	check(expected.demographics.cohorts.totals.living==30 and expected.demographics.cohorts.totals.older==0 and expected.demographics.cohorts.totals.to_school==0,"Real camp cohort facts contain all living residents, no fabricated elders or school entrants")
	var hud=scene.hud_layout
	var roster_provider:Callable=hud._workforce_provider
	var roster_calls={"count":0,"while_report":0}
	hud._workforce_provider=func():
		roster_calls.count+=1
		if hud._workforce_report_mode:roster_calls.while_report+=1
		return roster_provider.call()
	for screen in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=screen;await frames(15)
		hud._city_dock_scroll.ensure_control_visible(hud._workforce_button)
		await frames()
		await click_physical(hud._workforce_button)
		check(hud._workforce_dialog.visible and not hud._workforce_report_mode and hud._workforce_summary.text.contains("30 residents"),"Real Residents view opens at "+str(screen))
		check(hud._workforce_search.visible and hud._workforce_filter.visible,"Existing resident search and profession filters remain accessible")
		var button:Button=hud._workforce_report_button
		var transform:=Geometry.window_from_local(button)
		check(button.visible and button.size.y*transform.y.length()>=47.5 and button.size.x*transform.x.length()>=47.5,"Staffing tab physical 48px target at 0.75 UI "+str(screen))
		var before:=int(roster_calls.count)
		await click_physical(button)
		check(hud._workforce_report_mode and button.text=="Residents" and not hud._workforce_search.visible and not hud._workforce_filter.visible,"Real touch switches to aggregate Staffing & schools")
		check(Rect2(Vector2.ZERO,scene.ui_root.size).grow(2).encloses(hud._modal_cards[hud._workforce_dialog].get_global_rect()),"Aggregate report modal stays inside compact landscape "+str(screen))
		check(hud._workforce_detail.scroll_active and hud._workforce_detail.text.contains("CURRENT WORK REQUESTS") and hud._workforce_detail.text.contains("EDUCATION"),"One scrollable report displays actual workforce and schools")
		check(hud._workforce_detail.text.contains("Builder: 0 requested") and hud._workforce_detail.text.contains("Starter school: 0 campuses · 0 seats · 0 eligible learners"),"Displayed exact report values reflect actual empty starter construction/school")
		check(hud._workforce_detail.text.contains("POPULATION & HOUSING") and hud._workforce_detail.text.contains("Housing: 0 usable places · 30 shortfall · 0 spare"),"Displayed actual housing shortage at both mobile sizes")
		check(hud._workforce_detail.text.contains("Family spaces · 0 of 0 used") and hud._workforce_detail.text.contains("enough beds in one home"),"Mobile population card explains empty family capacity")
		check(hud._workforce_detail.text.contains("Family stress %d/100"%expected.demographics.family_stress),"Family stress matches population report on mobile")
		check(hud._workforce_detail.text.contains("30 adults (30 available)") and hud._workforce_detail.text.contains("July, Year 1: 0 births · 0 deaths") and hud._workforce_detail.text.contains("POPULATION CHANGES"),"Displayed actual age/worker and current monthly demographics")
		var peak:Dictionary=expected.demographics.cohorts.adult_peak
		check(hud._workforce_detail.text.contains("AGE COHORTS · living residents") and hud._workforce_detail.text.contains("Largest adult age cohort: %d–%d · %d residents"%[peak.lower,peak.upper,peak.count]) and hud._workforce_detail.text.contains("not predicted deaths"),"Actual cohort concentration presented without a death forecast")
		check(hud._workforce_detail.text.contains("Next game year · if still living: 0 reach age 6, 0 age 18, 0 age 60.") and hud._workforce_detail.scroll_active,"Actual conditional birthdays and scrollable mobile panel")
		# UI-only offer fixture. Actual admissions are covered by the population test.
		var source:Callable=hud._staffing_provider
		var dispatch:Callable=hud._arrival_dispatch
		var state:Dictionary=expected.duplicate(true)
		state.immigration={"open":true,"size":8,"wave":90,"deadline":119,"beds":45,"need":38,"food":600,"water":0,"required":532,"reason":"Short by 532 water"}
		var decisions:Array=[]
		hud._staffing_provider=func():return state
		hud._arrival_dispatch=func(wave,answer):
			decisions.append([wave,answer])
			return {"ok":true}
		hud._refresh_workforce();await frames()
		check(hud._arrival_buttons[0].visible and hud._arrival_buttons[0].disabled and hud._workforce_detail.text.contains("Short by 532 water"),"Offer shows shortage on mobile")
		state.immigration.interim=5
		var rooms:Dictionary=state.demographics.households
		rooms.interim=3
		rooms.interim_beds=8
		rooms.interim_reserved=0
		hud._refresh_workforce();await frames()
		check(hud._workforce_detail.text.contains("5 of 8 arrivals would use interim shelter") and hud._workforce_detail.text.contains("Interim beds · 3 occupied") and hud._workforce_detail.text.contains("Permanent family spaces"),"Distinguish current interim residents from projected arrivals")
		state.immigration.water=600
		state.immigration.heating={"low":-3.0,"days":14,"hearths":3,"uncovered":0,"required":42,"available":41,"warning":"Need 1 more dry firewood","reason":"Need 1 more dry firewood"}
		state.immigration.reason=state.immigration.heating.reason
		hud._refresh_workforce();await frames()
		check(hud._arrival_buttons[0].disabled and not hud._arrival_buttons[1].disabled and hud._workforce_detail.text.contains("dry firewood 41/42"),"Cold offer shows missing fuel and permits decline")
		state.immigration.heating.low=5.0
		state.immigration.heating.reason=""
		state.immigration.reason=""
		hud._refresh_workforce();await frames()
		check(not hud._arrival_buttons[0].disabled and hud._workforce_detail.text.contains("Advisory · Need 1 more dry firewood"),"Mild weather leaves the fuel choice to the player")
		state.immigration.heating.available=42
		state.immigration.heating.warning=""
		hud._refresh_workforce();await frames()
		await click_physical(hud._arrival_buttons[0])
		await click_physical(hud._arrival_buttons[1])
		check(decisions==[[90,true],[90,false]],"Both touch choices carry displayed wave ID")
		hud._staffing_provider=source;hud._arrival_dispatch=dispatch
		for i in 3:hud._refresh_workforce()
		check(int(roster_calls.while_report)==0,"Aggregate tab never calls full resident roster provider while it is active")
		await click_physical(button)
		check(not hud._workforce_report_mode and hud._workforce_search.visible and hud._workforce_detail.text.contains("Actual completed-day jobs only") and int(roster_calls.count)>before,"Real return restores existing searchable Resident view")
		hud.close_details_if_open();await frames()
	check(scene._city_staffing_view()==expected,"Toggling and layout do not alter actual work or education state")
	controller.queue_free();await process_frame
	print("CITY_STAFFING_PANEL_QA checks=%d failures=%d"%[checks,failures]);quit(1 if failures else 0)
