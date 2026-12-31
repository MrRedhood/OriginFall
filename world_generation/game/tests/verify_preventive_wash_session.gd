extends "res://game/tests/verify_city_regional_session.gd"
const Facilities=preload("res://game/scripts/city_hygiene_catalog.gd")
const Needs=preload("res://game/scripts/world_needs_panel.gd")
const WASH_SAVE="user://qa_preventive_wash_session.json"

func run()->void:
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(WASH_SAVE+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(WASH_SAVE+ext))
	var raw:=FileAccess.get_file_as_string("res://tests/fixtures/village_latrine_pre_activation.json")
	if not _require(raw.sha256_text()=="e5aa9daf48b4751c2753aeebdb1860ceeeacd75e61111fe717cf3f45342a4722","Authentic prior paid latrine player fixture"):quit(1);return
	var prior:Dictionary=JSON.parse_string(raw)
	world=create_world(prior);session=Session.new();session.configure(world)
	var loaded:Dictionary=session.load_snapshot(prior)
	if not _require(not loaded.is_empty(),"Actual ordinary prior paid latrine session restore"):quit(1);return
	ecology=loaded.ecology;view=loaded.view;session.set_site_async_generation(false)
	var station:Dictionary={}
	for row in session.construction.list_instances():
		if row.definition_id==Facilities.LATRINE:station=row;break
	if not _require(not station.is_empty() and session.construction.is_operational(station.id) and session.hygiene.latrine_view(station.id,_day()).used==0,"Actual preexisting paid latrine, no invented earlier fill"):quit(1);return
	var initial:Dictionary=session.snapshot(ecology)
	var queue:Dictionary=session.hygiene.preventive_view(session.survival,session.current_techs(),session.current_era())
	check(queue.exposed==30 and queue.eligible_risk==30 and not queue.enabled and queue.paid_wash_today==0,"Actual prior consumed-water exposure in read-only potential queue")
	check(equal_value(initial,session.snapshot(ecology)),"Queue observation has no authoritative mutation")
	check(not session.command({"api":1,"action":"set_preventive_wash_priority","enabled":1},_day()).ok and equal_value(initial,session.snapshot(ecology)),"Reject malformed ordinary policy without mutation")
	var panel:=Needs.new();root.add_child(panel);var calls:Array=[]
	var dispatch:=func(value:bool)->Dictionary:
		calls.append(value)
		return session.command({"api":1,"action":"set_preventive_wash_priority","enabled":value},_day())
	panel.configure(Callable(),Callable(),dispatch);panel.set_touch_style(50.0,15)
	var ui:Dictionary=session.construction.settlement_needs_snapshot();ui["preventive_wash"]=queue;panel.update_view(ui)
	check(panel.wash_button!=null and panel.wash_button.custom_minimum_size.y>=48 and not panel.wash_button.disabled,"Actual ordinary touch policy control")
	panel.wash_button.pressed.emit()
	check(calls==[true] and session.hygiene.snapshot().schema==3 and equal_value(initial.production,session.snapshot(ecology).production),"Exact public opt-in enables future priority without spending water")
	if not _require(session.save(ecology,WASH_SAVE,view),"Checksummed ordinary save before first priority appointment"):quit(1);return
	var peer=Session.new();peer.configure(world);var restored:Dictionary=peer.restore_file(WASH_SAVE)
	if not _require(not restored.is_empty() and peer.hygiene.snapshot()==session.hygiene.snapshot(),"Normal public save reader restores enabled schema3 without fabricated visits"):quit(1);return
	var actual_washes:=0;var exposure_before:=0;var exposure_after:=0;var day:=_day()
	for i in range(10):
		var prior_risk:Dictionary={}
		for id in session.survival.states:prior_risk[id]=session.survival.sanitation_need(id)
		if not _next() or not advance(peer,restored.ecology,_day(),1):quit(1);return
		day=_day();var actual:Dictionary=session.snapshot(ecology);var other:Dictionary=peer.snapshot(restored.ecology)
		check(equal_value(actual,other),"Exact complete ordinary continuation at budgets128/1")
		var washed:Array=session.hygiene.washed_ids()
		if washed.is_empty():continue
		var paid_history:Dictionary=session.hygiene.snapshot().history[str(day)]
		var receipt:Dictionary=session.production.reservation(session.hygiene._receipt(day,paid_history))
		actual_washes=washed.size()
		check(receipt.status=="consumed" and receipt.requirements=={"rainwater":actual_washes} and actual_washes<=Facilities.LATRINE_DAILY,"Actual typed one-owned-raw-water unit per named latrine appointment")
		for id in washed:
			exposure_before+=int(prior_risk[id].exposure);exposure_after+=int(session.survival.states[id].sanitation_exposure)
			check(int(session.survival.states[id].sanitation_exposure)==maxi(0,int(prior_risk[id].exposure)-2),"Actual paid prevention reduces named resident exposure without cure grant")
		break
	if not _require(actual_washes>0 and session.hygiene.latrine_view(station.id,day).used==actual_washes,"Real priority appointment advances exact existing finite pit fill"):quit(1);return
	var paid:Dictionary=session.snapshot(ecology)
	if not _require(session.save(ecology,WASH_SAVE,view),"Actual checksummed ordinary save containing paid priority visits and finite pit"):quit(1);return
	restored=peer.restore_file(WASH_SAVE)
	if not _require(not restored.is_empty() and equal_value(paid,peer.snapshot(restored.ecology)),"Exact full paid priority schema3 save reload"):quit(1);return
	ui=session.construction.settlement_needs_snapshot();ui["preventive_wash"]=session.hygiene.preventive_view(session.survival,session.current_techs(),session.current_era());panel.update_view(ui)
	check("Disable" in panel.wash_button.text and not panel.wash_button.disabled,"Actual paid queue shows current policy")
	panel.wash_button.pressed.emit()
	check(calls==[true,false] and session.hygiene.snapshot().schema==2 and session.hygiene.latrine_view(station.id,day).used==actual_washes,"Disable leaves exact prior typed paid pit history")
	check(session.production.audit().valid and session.survival.living_count()==30,"Actual ordinary stock and population conserved")
	panel.free()
	print("PREVENTIVE_WASH_SESSION_EVIDENCE ",JSON.stringify({"day":day,"actual_washes":actual_washes,"prior_exposure":exposure_before,"after_exposure":exposure_after,"state_sha":JSON.stringify(paid.hygiene_care,"",true,true).sha256_text()}))
	print("PREVENTIVE_WASH_SESSION_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
