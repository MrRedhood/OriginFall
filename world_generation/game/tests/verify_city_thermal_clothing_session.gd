extends "res://game/tests/verify_city_regional_session.gd"
const Clothing=preload("res://game/scripts/city_thermal_clothing.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Needs=preload("res://game/scripts/world_needs_panel.gd")
const CLOTHING_SAVE="user://qa_thermal_clothing_session.json"

func run()->void:
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(CLOTHING_SAVE+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(CLOTHING_SAVE+ext))
	var source:=FIXTURES+"schema1_research.json";var read:=Session._read_verified_payload(source)
	if not _require(read.code=="payload" and FileAccess.get_sha256(source)==HASHES.schema1_research,"Actual prior ordinary save"):quit(1);return
	world=create_world(read.data);session=Session.new();session.configure(world)
	var loaded:Dictionary=session.restore_file(source)
	if not _require(not loaded.is_empty(),"Actual ordinary historical Session restore"):quit(1);return
	ecology=loaded.ecology;view=loaded.view;session.set_site_async_generation(false)
	var profiles:=Profiles.new(session.catalog);profiles.construction_catalog=session.construction
	profiles.bind_gameplay_scope(world,ecology,session.production)
	check("Enable distribution in Needs" in profiles.definition("WEA-000109").use and "hot-weather comfort" in profiles.definition("WEA-000134").use,"Two exact visual profiles accurately advertise only verified adult thermal use")
	check(Clothing.use_text("apparel_cotton_tunic",session.construction).is_empty() and Clothing.use_text(Clothing.WINTER,null).is_empty(),"Other apparel or unbound reference scope gains no function")
	var prior:Dictionary=session.snapshot(ecology)
	check(not session.command({"api":1,"action":"set_thermal_clothing_distribution","enabled":1},_day()).ok and equal_value(prior,session.snapshot(ecology)),"Reject nonboolean public command without live mutation")
	var panel:=Needs.new();root.add_child(panel);var dispatched:Array=[]
	var dispatch:=func(value:bool)->Dictionary:
		dispatched.append(value)
		return session.command({"api":1,"action":"set_thermal_clothing_distribution","enabled":value},_day())
	panel.configure(Callable(),dispatch);panel.set_touch_style(50.0,15)
	var ui:Dictionary=session.construction.settlement_needs_snapshot();ui["thermal_clothing"]=session.survival.thermal_clothing_view()
	panel.update_view(ui)
	check(panel.clothing_button!=null and panel.clothing_button.custom_minimum_size.y>=48 and not panel.clothing_button.disabled,"Real ordinary Needs policy touch entry")
	panel.clothing_button.pressed.emit()
	var opted:Dictionary=session.snapshot(ecology)
	check(dispatched==[true] and opted.citizen_survival.thermal.schema==2 and opted.citizen_survival.thermal.clothing.enabled and opted.citizen_survival.thermal.day==-1,"Public opt-in exact nested policy before first modern measured day")
	check(equal_value(prior.production,opted.production),"Opt-in does not grant or spend stock")
	if not _require(session.save(ecology,CLOTHING_SAVE,view),"Checksummed ordinary enabled-policy save"):quit(1);return
	var peer=Session.new();peer.configure(world)
	var restored:Dictionary=peer.restore_file(CLOTHING_SAVE)
	if not _require(not restored.is_empty() and equal_value(opted,peer.snapshot(restored.ecology)),"Normal public reader preserves explicit policy without artificial measurement"):quit(1);return
	if not _next() or not advance(peer,restored.ecology,_day(),1):quit(1);return
	var own:Dictionary=session.snapshot(ecology)
	check(equal_value(own,peer.snapshot(restored.ecology)),"Exact normal owner continuation with budgets128/1")
	check(own.citizen_survival.thermal.clothing.history.is_empty() and session.production.available(Clothing.WINTER)==0 and session.production.available(Clothing.SUMMER)==0,"No available finished garments means no mythical insulation or issue")
	ui=session.construction.settlement_needs_snapshot();ui["thermal_clothing"]=session.survival.thermal_clothing_view();panel.update_view(ui)
	check("Pause" in panel.clothing_button.text and not panel.clothing_button.disabled,"Actual ordinary state refresh offers pause")
	panel.clothing_button.pressed.emit()
	check(dispatched==[true,false] and not session.survival.thermal.clothing.enabled and session.survival.snapshot().thermal.schema==1,"Pause before any issue returns exact previous thermal shape")
	check(session.production.audit().valid and session.survival.living_count()==30,"Normal conserved inventory and people")
	panel.free()
	print("CITY_THERMAL_CLOTHING_SESSION_QA checks=",checks," failures=",failures," sha=",JSON.stringify(session.survival.snapshot(),"",true,true).sha256_text())
	quit(1 if failures else 0)
