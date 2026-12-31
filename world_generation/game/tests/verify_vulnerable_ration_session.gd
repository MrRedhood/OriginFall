extends "res://game/tests/verify_city_regional_session.gd"
const Needs=preload("res://game/scripts/world_needs_panel.gd")
const PATH="user://qa_vulnerable_rations_session.json"

func run()->void:
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(PATH+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH+ext))
	var raw:=FileAccess.get_file_as_string("res://tests/fixtures/village_latrine_pre_activation.json")
	if not _require(raw.sha256_text()=="e5aa9daf48b4751c2753aeebdb1860ceeeacd75e61111fe717cf3f45342a4722","Authentic prior completed ordinary settlement fixture"):quit(1);return
	var prior:Dictionary=JSON.parse_string(raw);world=create_world(prior);session=Session.new();session.configure(world)
	var loaded:Dictionary=session.load_snapshot(prior)
	if not _require(not loaded.is_empty(),"Actual existing ordinary save reader"):quit(1);return
	ecology=loaded.ecology;view=loaded.view;session.set_site_async_generation(false)
	var before:Dictionary=session.snapshot(ecology);var status:Dictionary=session.survival.vulnerable_ration_view()
	check(status.living==30 and status.vulnerable==0 and not status.enabled,"Actual opening adults have no fabricated child/pregnant/elder cohort")
	check(not session.command({"api":1,"action":"set_vulnerable_ration_priority","enabled":1},_day()).ok and not session.command({"api":1,"action":"set_vulnerable_ration_priority","enabled":true,"extra":true},_day()).ok and equal_value(before,session.snapshot(ecology)),"Invalid player commands leave exact state untouched")
	var panel:=Needs.new();root.add_child(panel);var calls:Array=[]
	var dispatch:=func(enabled:bool)->Dictionary:
		calls.append(enabled);return session.command({"api":1,"action":"set_vulnerable_ration_priority","enabled":enabled},_day())
	panel.configure(Callable(),Callable(),Callable(),dispatch);panel.set_touch_style(50.0,15)
	var ui:Dictionary=session.construction.settlement_needs_snapshot();ui["vulnerable_rations"]=status;panel.update_view(ui)
	check(panel.ration_button!=null and panel.ration_button.custom_minimum_size.y>=48 and not panel.ration_button.disabled,"Ordinary Needs touch control enables optional policy")
	panel.ration_button.pressed.emit()
	check(calls==[true] and session.survival.snapshot().schema==5 and equal_value(before.production,session.snapshot(ecology).production),"Ordinary policy enable, no immediate stock spending")
	check(session.command({"api":1,"action":"set_thermal_clothing_distribution","enabled":true},_day()).ok and session.survival.snapshot().schema==5,"Independent actual clothing policy nested coexistence")
	if not _require(session.save(ecology,PATH,view),"Actual checksummed ordinary schema5 file"):quit(1);return
	var peer=Session.new();peer.configure(world);var restored:Dictionary=peer.restore_file(PATH)
	if not _require(not restored.is_empty() and equal_value(session.snapshot(ecology),peer.snapshot(restored.ecology)),"Exact full ordinary schema5 load with clothing"):quit(1);return
	if not _next() or not advance(peer,restored.ecology,_day(),1):quit(1);return
	var paid:Dictionary=session.snapshot(ecology)
	check(equal_value(paid,peer.snapshot(restored.ecology)),"Exact full ordinary state after real daily allocations with budgets128/1")
	check(session.production.audit().valid and session.survival.living_count()==30,"Real paid actual stock and population conserved")
	if not _require(session.save(ecology,PATH,view),"Checksummed after actual daily allocations"):quit(1);return
	restored=peer.restore_file(PATH)
	if not _require(not restored.is_empty() and equal_value(paid,peer.snapshot(restored.ecology)),"Exact post-allocation ordinary restore"):quit(1);return
	ui=session.construction.settlement_needs_snapshot();ui["vulnerable_rations"]=session.survival.vulnerable_ration_view();panel.update_view(ui)
	check("Disable" in panel.ration_button.text and not panel.ration_button.disabled,"Real settled panel shows current preference, no false cohort")
	panel.ration_button.pressed.emit()
	check(calls==[true,false] and session.survival.snapshot().schema==4 and equal_value(paid.production,session.snapshot(ecology).production) and session.survival.thermal.clothing.enabled,"Disable restores schema4 and keeps independent thermal state and stock")
	panel.free()
	print("VULNERABLE_RATION_SESSION_EVIDENCE ",JSON.stringify({"day":_day(),"alive":session.survival.living_count(),"state_sha":JSON.stringify(paid,"",true,true).sha256_text()}))
	print("VULNERABLE_RATION_SESSION_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
