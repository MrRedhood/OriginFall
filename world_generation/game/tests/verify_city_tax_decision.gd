extends SceneTree
## Actual city menu/HUD, production, research and tax owner. The test-only
## point and finite supplies never enter a normal new-game inventory.
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const Camp=preload("res://tests/fixtures/confirm_camp.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+message)
func wait_until(p:Callable,ms:int)->bool:
	var deadline:=Time.get_ticks_msec()+ms
	while not p.call() and Time.get_ticks_msec()<deadline:
		await create_timer(.05).timeout
	return p.call()
func _initialize()->void:call_deferred("run")
func test_oracle()->void:
	var j=Journal.new()
	j.observe_tax_pressure(0,false,80,40)
	ck(j.pending.is_empty(),"Barter mode cannot create tax policy")
	j.observe_tax_pressure(0,true,49,30)
	j.observe_tax_pressure(0,true,80,61)
	ck(j.pending.is_empty(),"Only real high tax and low wellbeing qualify")
	j.observe_tax_pressure(1,true,80,40)
	ck(j.is_tax_pending() and j.entries.back().kind=="decision","Real threshold raises one decision")
	j.observe_tax_pressure(2,true,80,40)
	ck(j.entries.size()==1,"Repeated polling cannot duplicate proposal")
	var before:Dictionary=j.snapshot()
	var restored=Journal.new()
	ck(restored.restore(JSON.parse_string(JSON.stringify(before)),2) and restored.snapshot()==before,"Same schema1 pending-policy roundtrip")
	var invalid:Dictionary=before.duplicate(true);invalid.pending.name="Invented policy"
	ck(not Journal.valid_snapshot(invalid,2),"Forged policy name rejected")
	invalid=before.duplicate(true);invalid.pending.id="policy:spoof";invalid.seen["policy:spoof"]=1
	ck(not Journal.valid_snapshot(invalid,2),"Unknown policy action rejected")
	j.resolve_tax(2,"relief",{"ok":false,"reason":"Not settled"},80,70)
	ck(j.is_tax_pending(),"Failed real command does not falsely resolve")
	j.resolve_tax(2,"relief",{"ok":true},80,10)
	ck(j.is_tax_pending(),"Unexpected accepted rate cannot be reported")
	j.resolve_tax(2,"defer",{},80,80)
	j.observe_tax_pressure(31,true,80,40)
	ck(j.pending.is_empty(),"Postpone enforces 30-day cooldown")
	j.observe_tax_pressure(32,true,80,40)
	ck(j.is_tax_pending(),"Persistent actual pressure can be reviewed again")
	j.observe_tax_pressure(33,true,40,40)
	ck(j.pending.is_empty() and j.entries.back().text.contains("no longer"),"Existing independent policy change clears stale decision")
	j.observe_tax_pressure(62,true,80,40)
	j.resolve_tax(62,"retain",{},80,80)
	ck(j.pending.is_empty() and j.entries.back().text.contains("retained"),"Retain explicitly records choice without economic mutation")
func run()->void:
	test_oracle()
	root.size=Vector2i(960,600)
	var controller=Menu.instantiate();root.add_child(controller);current_scene=controller
	await process_frame
	controller.menu.show_play();controller.menu.seed_editor.text="20261227"
	if controller.storage.save_exists(20261227):
		printerr("FAIL: Test requires fresh isolated save data");quit(1);return
	controller.menu._start_new()
	var scene=controller.world
	ck(scene!=null and await wait_until(func():return scene.workshop!=null and scene.workshop.ready and scene.camp_picker!=null,60000),"Actual city ready")
	if scene==null or scene.camp_picker==null:quit(1);return
	ck(await Camp.place(self,scene),"Actual camp placement")
	scene.living.game_speed=0.0
	ck(await wait_until(func():return scene._economy_settled() and scene.settler_view.actors.size()==30 and scene.settler_view._arriving.is_empty(),90000),"Actual thirty-person settlement synchronized")
	if failures:controller.queue_free();await process_frame;quit(1);return
	var w=scene.workshop
	ck(w.survival.all_residents().all(func(person):return w.survival.resident_profile(str(person.entity_id))==person),"Direct inspector projects the identical actual resident without full-list scans")
	ck(w.survival.resident_profile("missing-resident").is_empty(),"Unknown resident inspector fails closed")
	var day:int=scene._current_game_day()
	# A current owner-backed shortage is an alert, not a forced decision.
	var reserves:Dictionary=w.survival.ration_reserve_view()
	var starting_alerts:Array=scene._city_journal_view().reserve_alerts
	ck(reserves.population==30 and reserves.food==90 and reserves.water==90 and starting_alerts.size()==2,"Actual initial three-day supply generates two reserve warnings")
	var before_alerts:Dictionary=w.production.inventory_snapshot()
	var alert_hud=scene.hud_layout
	alert_hud._journal_button.pressed.emit();alert_hud._refresh_journal()
	ck(alert_hud._journal_dialog.visible and alert_hud._journal_alert_actions.visible and not alert_hud._journal_options.visible and alert_hud._journal_detail.text.contains("3.0 days") and alert_hud._journal_button.text.contains("Low reserve"),"Actual warning opens dated journal without fake policy choices")
	alert_hud._journal_alert_buttons["Food"].pressed.emit()
	ck(alert_hud._stock_dialog.visible and not alert_hud._journal_dialog.visible and alert_hud._open_stock_group=="Food" and w.production.inventory_snapshot()==before_alerts,"Food stock shortcut opens actual inventory without stock mutation")
	scene._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await process_frame
	# Actual compact research drawer and touch hitboxes use the same canvas.
	root.size=Vector2i(640,320)
	for i in 8:await process_frame
	var research_button:Button=alert_hud._research_button
	var point:=Geometry.point(research_button,research_button.size*.5)
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed
		root.push_input(e,false)
	for i in 8:await process_frame
	ck(alert_hud._research_dialog.visible,"Physical compact research button opens actual technology list")
	for control in [alert_hud._research_filter,alert_hud._research_branch_filter,alert_hud._research_search,alert_hud._research_prev,alert_hud._research_next,alert_hud._research_unlock]:
		var t:=Geometry.window_from_local(control)
		var box:=Rect2(t*Vector2.ZERO,t.basis_xform(control.size))
		ck(box.size.x>=47.5 and box.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1.0).encloses(box),"Research control remains fully physical-touch-sized")
	ck(alert_hud._research_list.size.y*Geometry.window_from_local(alert_hud._research_list).y.length()>=64.0,"Research results remain usable at compact resolution")
	alert_hud._research_search.text="medicine";alert_hud._research_search.text_changed.emit("medicine")
	alert_hud._refresh_research()
	ck(alert_hud._research_rows.size()>0 and alert_hud._research_unlock.disabled and w.research.points()==0,"Actual searched research stays locked without earned points")
	scene._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await process_frame
	root.size=Vector2i(960,600)
	for i in 8:await process_frame
	ck(not w.money.active() and not scene._city_tax_rate(80).ok,"Real tax command rejected before research")
	w.research.earned+=1 # test-only RP, paid through actual command below
	var unlock:Dictionary=scene._workshop_command({"api":1,"action":"research_unlock","research_id":"currency_cloth"})
	ck(unlock.ok and w.money.active() and w.money.audit().valid,"Real research command activates conserved currency")
	ck(scene._city_tax_rate(80).ok and w.money.tax_rate==80,"Real tax percentage applied")
	ck(w.production.credit_external("hazelnut",2000,"test:tax-decision:food") and w.production.credit_external("rainwater",2000,"test:tax-decision:water"),"Finite test rations")
	ck(scene._city_journal_view().reserve_alerts.is_empty(),"Actual owner revision clears both warnings immediately after replenishment")
	scene.living.request_days(12)
	ck(await wait_until(func():return scene._current_game_day()>=day+12 and scene._economy_settled(),120000),"Twelve real simulation days")
	scene._journal_poll_ms=-1000;scene._city_journal_tick()
	ck(w.survival.mean_wellbeing()<=60.0 and w.living_population()==30 and scene.city_journal.is_tax_pending(),"Actual high-tax citizen outcome creates review")
	if not scene.city_journal.is_tax_pending():
		controller.queue_free();await process_frame;quit(1);return
	var journal:Dictionary=scene.city_journal.snapshot()
	var loaded=Journal.new()
	ck(loaded.restore(JSON.parse_string(JSON.stringify(journal)),scene._current_game_day()) and loaded.snapshot()==journal,"Actual pending event persisted without schema change")
	root.size=Vector2i(640,320)
	for i in 8:await process_frame
	var hud=scene.hud_layout
	hud._journal_button.pressed.emit()
	hud._refresh_journal()
	for i in 4:await process_frame
	ck(hud._journal_dialog.visible and hud._journal_detail.text.contains("10 percentage points") and hud._journal_button.text.contains("Decision: Tax pressure"),"Maroon dated decision opens actual policy options")
	ck(hud._journal_button.get_theme_stylebox("normal") is StyleBoxFlat and hud._journal_button.get_theme_stylebox("normal").bg_color.is_equal_approx(Color("#762c3d")),"Urgent policy uses actual maroon button style")
	ck(hud._journal_choices[0].text=="Lower tax" and hud._journal_choices[1].text=="Keep tax" and not hud._journal_choices[0].disabled,"Actual touch policy buttons configured")
	ck(Rect2(Vector2.ZERO,scene.ui_root.size).grow(2).encloses(hud._modal_cards[hud._journal_dialog].get_global_rect()),"Compact policy modal fits screen")
	var before_money:Dictionary=w.money.audit()
	var before_stock:Dictionary=w.production.inventory_snapshot()
	hud._journal_choices[0].pressed.emit()
	ck(w.money.tax_rate==70 and scene.city_journal.pending.is_empty(),"Actual player choice uses existing accepted 80→70 tax command")
	ck(w.money.audit()==before_money and w.production.inventory_snapshot()==before_stock,"Policy choice neither creates credits nor changes stock")
	ck(scene.city_journal.entries.back().text.contains("80% to 70%") and scene.city_journal.entries.back().text.contains("next game day"),"Dated actual result in journal")
	ck(w.production.audit().valid and w.money.audit().valid,"Real owners conserved")
	print("CITY_TAX_DECISION_QA checks=",checks," failures=",failures," rate=",w.money.tax_rate," wellbeing=",w.survival.mean_wellbeing())
	controller.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
