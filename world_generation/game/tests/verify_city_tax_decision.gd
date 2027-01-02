extends SceneTree
## Actual city menu/HUD, production, research and retirement of tax policy.
## Historical journal oracle remains an isolated legacy reader test. The
## test-only point and finite supplies never enter normal new-game inventory.
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const Camp=preload("res://tests/fixtures/confirm_camp.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const OLD_TAX_PATH="res://tests/fixtures/historical_tax_crisis_6fe72ff.json"
const OLD_TAX_SHA="7b97f0b04c874debb4d37eebde58ec92819eafdf40658f5e792a961f2a2be796"
var checks:=0
var failures:=0
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+message)
# JSON reads whole-valued numbers as float while the journal stores canonical
# int days. Compare every value exactly under its established JSON semantics.
func equal_value(a,b)->bool:
	if typeof(a) in [TYPE_INT,TYPE_FLOAT] and typeof(b) in [TYPE_INT,TYPE_FLOAT]:return float(a)==float(b)
	if a is Dictionary and b is Dictionary:
		if a.size()!=b.size():return false
		for key in a:
			if not b.has(key) or not equal_value(a[key],b[key]):return false
		return true
	if a is Array and b is Array:
		if a.size()!=b.size():return false
		for i in a.size():
			if not equal_value(a[i],b[i]):return false
		return true
	return a==b
func wait_until(p:Callable,ms:int)->bool:
	var deadline:=Time.get_ticks_msec()+ms
	while not p.call() and Time.get_ticks_msec()<deadline:
		await create_timer(.05).timeout
	return p.call()
func _initialize()->void:call_deferred("run")
func test_oracle()->void:
	# Verify historical schema/old decision interpretation only; the current
	# scene never generates or applies these proposals.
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
	var fixture_text:=FileAccess.get_file_as_string(OLD_TAX_PATH)
	ck(fixture_text.sha256_text()==OLD_TAX_SHA,"Authentic earlier tax-pressure journal embedded in actual old paid strike fixture")
	var fixture:Dictionary=JSON.parse_string(fixture_text);var historic=Journal.new()
	ck(historic.restore(fixture.journal,28) and historic.is_tax_pending() and equal_value(historic.snapshot(),fixture.journal),"Exact actual earlier pending tax decision reader")
	var original:Array=historic.entries.duplicate(true)
	historic.retire_tax_policy(28)
	ck(historic.pending.is_empty() and historic.entries.slice(0,original.size())==original and historic.entries.back().kind=="result" and historic.entries.back().text.contains("removed"),"Close actual obsolete pending policy; preserve original dated history")
	var retired:Dictionary=historic.snapshot();historic.retire_tax_policy(28)
	ck(historic.snapshot()==retired and Journal.valid_snapshot(retired,28),"Retired historical closure is idempotent and saveable")
func run()->void:
	test_oracle()
	root.size=Vector2i(960,600)
	var controller=Menu.instantiate();root.add_child(controller);current_scene=controller
	await process_frame
	controller.menu.show_play();controller.menu.seed_editor.text="20261227"
	# This dedicated shortage test deliberately chooses the actual shorter
	# opening policy, not the new Standard 30-day stock or test-crediting rations.
	var difficulty:OptionButton=controller.menu.difficulty_picker
	ck(difficulty!=null and difficulty.get_item_metadata(3)=="extreme","Actual Extreme opening available for finite scarcity fixture")
	if difficulty==null:controller.queue_free();await process_frame;quit(1);return
	difficulty.select(3);difficulty.item_selected.emit(3)
	if controller.storage.save_exists(20261227):
		printerr("FAIL: Test requires fresh isolated save data");quit(1);return
	controller.menu._start_new()
	await controller.await_world_instance()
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
	var opening_day:int=scene._current_game_day()
	var opening:Dictionary=w.survival.ration_reserve_view()
	ck(w.camp.difficulty=="extreme" and opening_day==0 and opening.population==30 and opening.food==210 and opening.water==210 and scene._city_journal_view().reserve_alerts.is_empty(),"Real Extreme seven-day opening stock, initially no shortage")
	scene.living.request_days(4)
	ck(await wait_until(func():return scene._current_game_day()>=opening_day+4 and scene._economy_settled(),180000),"Four actual ration days advance without fixture stock changes")
	var fourth:Dictionary=w.survival.ration_reserve_view()
	var fourth_alerts:Array=scene._city_journal_view().reserve_alerts
	# Real autonomous activity supplied eligible food during these days.
	# Water reaches the three-day threshold first; no invented food deficit.
	ck(scene._current_game_day()==4 and fourth.population==30 and fourth.water==90 and fourth.food>90 and fourth_alerts.size()==1 and fourth_alerts[0].group=="Water" and fourth_alerts[0].text.contains("3.0 days"),"Exact three-day Water threshold, actual replenished Food stays above threshold")
	scene.living.request_days(1)
	ck(await wait_until(func():return scene._current_game_day()>=5 and scene._economy_settled(),180000),"One more actual day reaches both ration thresholds")
	var day:int=scene._current_game_day()
	# A current owner-backed shortage is an alert, not a forced decision.
	var reserves:Dictionary=w.survival.ration_reserve_view()
	var starting_alerts:Array=scene._city_journal_view().reserve_alerts
	ck(day==5 and reserves.population==30 and reserves.water==60 and reserves.food>=60 and reserves.food<=90 and starting_alerts.size()==2 and starting_alerts[0].group=="Food" and starting_alerts[1].group=="Water" and starting_alerts.all(func(alert):return alert.severity=="Low reserve"),"Actual day-five finite stock generates exactly Food and Water low-reserve warnings")
	print("CITY_TAX_RESERVE_EVIDENCE fourth=",JSON.stringify(fourth)," fifth=",JSON.stringify(reserves))
	var food_days:="%.1f days"%(float(reserves.food)/30.0)
	var before_alerts:Dictionary=w.production.inventory_snapshot()
	var alert_hud=scene.hud_layout
	alert_hud._journal_button.pressed.emit();alert_hud._refresh_journal()
	ck(alert_hud._journal_dialog.visible and alert_hud._journal_alert_actions.visible and not alert_hud._journal_options.visible and alert_hud._journal_detail.text.contains(food_days) and alert_hud._journal_detail.text.contains("2.0 days") and alert_hud._journal_button.text.contains("Low reserve"),"Actual warning opens dated journal without fake policy choices")
	root.size=Vector2i(640,320)
	for i in 8:await process_frame
	alert_hud._journal_alert_buttons["Food"].pressed.emit()
	ck(alert_hud._stock_dialog.visible and not alert_hud._journal_dialog.visible and alert_hud._open_stock_group=="Food" and w.production.inventory_snapshot()==before_alerts,"Compact Food stock shortcut opens actual inventory without stock mutation")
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
	var research_before:Dictionary=w.research.snapshot()
	var stock_before_prereq:Dictionary=w.production.snapshot()
	# A real future medical tier requires the previous research family. The
	# exact button must navigate without spending RP or unlocking any plans.
	alert_hud._research_category="Medical";alert_hud._research_branch="medicine";alert_hud._research_status="locked";alert_hud._research_signature=""
	alert_hud._research_search.text="id:medicine_advanced";alert_hud._research_search.text_changed.emit("id:medicine_advanced")
	alert_hud._refresh_research()
	for i in 8:await process_frame
	var prior_button:Button=alert_hud._research_prerequisite
	ck(alert_hud._research_selection=="medicine_advanced" and prior_button.visible and not prior_button.disabled and alert_hud._research_unlock.disabled,"Actual locked advanced medicine exposes exact prior navigation")
	var prior_box:=Rect2(Geometry.window_from_local(prior_button)*Vector2.ZERO,Geometry.window_from_local(prior_button).basis_xform(prior_button.size))
	ck(prior_box.size.x>=47.5 and prior_box.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1.0).encloses(prior_box),"Compact 640×320 prerequisite button remains fully physical touch-sized")
	point=Geometry.point(prior_button,prior_button.size*.5)
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.position=point;event.global_position=point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed
		root.push_input(event,false)
	for i in 8:await process_frame
	ck(alert_hud._research_selection=="medicine_intermediate" and alert_hud._research_search.text.is_empty() and alert_hud._research_query_text()=="id:medicine_intermediate" and prior_button.visible and alert_hud._research_unlock.disabled and alert_hud._research_category=="All" and alert_hud._research_branch.is_empty() and alert_hud._research_status=="all","Actual compact physical tap follows precisely intermediate medicine (no purchase)")
	root.size=Vector2i(960,600)
	for i in 8:await process_frame
	prior_box=Rect2(Geometry.window_from_local(prior_button)*Vector2.ZERO,Geometry.window_from_local(prior_button).basis_xform(prior_button.size))
	ck(prior_box.size.x>=47.5 and prior_box.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1.0).encloses(prior_box),"Wide prerequisite button physical bounds")
	point=Geometry.point(prior_button,prior_button.size*.5)
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.position=point;event.global_position=point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed
		root.push_input(event,false)
	for i in 8:await process_frame
	ck(alert_hud._research_selection=="medicine_novice" and alert_hud._research_search.text.is_empty() and alert_hud._research_query_text()=="id:medicine_novice" and not prior_button.visible and alert_hud._research_unlock.disabled,"Wide physical tap follows exactly novice medicine and hides absent prior")
	prior_button.pressed.emit()
	ck(alert_hud._research_selection=="medicine_novice" and w.research.snapshot()==research_before and w.production.snapshot()==stock_before_prereq,"Hidden stale action rejected; prerequisite browsing does not mutate points, stock or purchases")
	scene._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await process_frame
	root.size=Vector2i(960,600)
	for i in 8:await process_frame
	ck(not w.money.active() and not scene._city_tax_rate(80).ok,"Legacy tax command rejected before currency")
	w.research.earned+=1 # test-only RP, paid through actual command below
	var unlock:Dictionary=scene._workshop_command({"api":1,"action":"research_unlock","research_id":"currency_cloth"})
	ck(unlock.ok and w.money.active() and w.money.audit().valid and w.money.audit().public_balance==0,"Actual research unlocks trade currency without player gift/tax")
	# Once the real previous family is bought, later-tier era requirements
	# still matter but the obsolete unpaid-prerequisite action disappears.
	alert_hud._research_button.pressed.emit()
	alert_hud._research_search.text="id:currency_metal";alert_hud._research_search.text_changed.emit("id:currency_metal")
	alert_hud._refresh_research()
	ck(alert_hud._research_selection=="currency_metal" and not prior_button.visible and alert_hud._research_unlock.disabled and w.research.purchased.has("currency_cloth"),"Paid prerequisite disappears while copper-era/point requirements remain")
	scene._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await process_frame
	var before_tax:Dictionary=w.money.snapshot()
	ck(not scene._city_tax_rate(80).ok and not scene._workshop_command({"api":1,"action":"set_origincoin_tax","percent":80}).ok and w.money.tax_rate==0 and w.money.snapshot()==before_tax,"Current public UI and command reject income tax even after research, no mutation")
	ck(alert_hud._finance_button.tooltip_text=="OriginCoin trade balance","Finance button tooltip identifies trade-only wallet")
	alert_hud._finance_button.pressed.emit();alert_hud._refresh_finance()
	ck(alert_hud._finance_dialog.visible and alert_hud._finance_dialog.find_children("*","SpinBox",true,false).size()==1 and alert_hud._finance_dialog.find_children("*","SpinBox",true,false)[0]==alert_hud._finance_reserve_days and alert_hud._finance_detail.text.contains("Player trade balance") and alert_hud._finance_detail.text.contains("No income taxes"),"Actual finance UI exposes trade and no active tax controls")
	scene._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await process_frame
	ck(w.production.credit_external("hazelnut",2000,"test:tax-retirement:food") and w.production.credit_external("spring_water",2000,"test:tax-retirement:water"),"Finite test rations")
	ck(scene._city_journal_view().reserve_alerts.is_empty(),"Actual owner revision clears both warnings immediately after replenishment")
	scene.living.request_days(28)
	ck(await wait_until(func():return scene._current_game_day()>=day+28 and scene._economy_settled(),180000),"Twenty-eight real current simulation days")
	scene._journal_poll_ms=-1000;scene._city_journal_tick()
	ck(w.living_population()==30 and w.survival.crisis_view().tax_strikers==0 and not scene.city_journal.is_tax_pending() and w.money.audit().tax_collected==0 and w.money.audit().public_balance==0 and w.money.taxed_ids(scene._current_game_day()).is_empty(),"Actual current simulation creates no income taxes, no tax strikes and no new tax review")
	ck(not w.survival.report_since(0).any(func(e):return str(e.key).begins_with("crisis:strike_start:")) and not scene.city_journal.entries.any(func(e):return e.kind=="decision" and str(e.text).contains("tax")),"No new historic tax-pressure proposal or strike event in current game")
	if scene._current_game_day()<28:controller.queue_free();await process_frame;quit(1);return
	# Authentic earlier pending journal restore into the settled actual scene.
	# No old cash/stock is injected; the compatibility path may only close it.
	var old:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OLD_TAX_PATH));var historical=Journal.new()
	ck(historical.restore(old.journal,28),"Actual historical values normalized by old journal reader")
	var original:Array=historical.entries.duplicate(true)
	ck(scene.city_journal.restore(old.journal,scene._current_game_day()) and scene.city_journal.is_tax_pending(),"Actual previous paid-strike journal reader admits legacy pending")
	root.size=Vector2i(640,320)
	for i in 8:await process_frame
	var hud=scene.hud_layout
	# Current tick may already close during those frames. In either case,
	# the historical tax UI cannot expose an actionable choice.
	hud._journal_button.pressed.emit();hud._refresh_journal()
	for i in 4:await process_frame
	ck(hud._journal_dialog.visible and (not hud._journal_options.visible or hud._journal_choices.all(func(button):return button.disabled)),"Historical tax decision never actionable in compact live UI")
	ck(Rect2(Vector2.ZERO,scene.ui_root.size).grow(2).encloses(hud._modal_cards[hud._journal_dialog].get_global_rect()),"Compact journal still fits screen")
	var before_money:Dictionary=w.money.snapshot();var before_stock:Dictionary=w.production.inventory_snapshot()
	# Restore again to prove direct stale choice invokes only retirement.
	ck(scene.city_journal.restore(old.journal,scene._current_game_day()),"Restore exact prior legacy journal for stale choice guard")
	scene._city_journal_choice("relief")
	ck(scene.city_journal.pending.is_empty() and scene.city_journal.entries.slice(0,original.size())==original and scene.city_journal.entries.back().text.contains("removed"),"Stale legacy choice closes actual historical decision without pretending tax changed")
	ck(w.money.snapshot()==before_money and w.production.inventory_snapshot()==before_stock,"Retirement neither confiscates money nor changes stock")
	ck(scene.city_journal.restore(old.journal,scene._current_game_day()),"Restore exact prior legacy journal for ordinary poll")
	scene._journal_poll_ms=-1000;scene._city_journal_tick()
	ck(not scene.city_journal.is_tax_pending() and scene.city_journal.entries.slice(0,original.size())==original,"Normal journal poll retires prior tax decision while keeping actual history")
	ck(w.production.audit().valid and w.money.audit().valid,"Real owners conserved")
	print("CITY_TAX_DECISION_QA checks=",checks," failures=",failures," rate=",w.money.tax_rate," wellbeing=",w.survival.mean_wellbeing())
	controller.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
