extends "res://game/tests/verify_city_legacy_migrations.gd"
const Hud=preload("res://game/scripts/world_hud_layout.gd")
const SAVE="user://qa_retail_reserve_session.json"

func run()->void:
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(SAVE+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+ext))
	var source:=FIXTURES+"schema1_research.json"
	var read:=Session._read_verified_payload(source)
	check(read.code=="payload" and FileAccess.get_sha256(source)==HASHES.schema1_research,"Authentic historical ordinary fixture")
	if read.code!="payload":quit(1);return
	var world=create_world(read.data);var s=Session.new()
	check(s.configure(world),"Actual full Session")
	var restored:Dictionary=s.restore_file(source)
	check(not restored.is_empty(),"Actual old ordinary save restored")
	if restored.is_empty():quit(1);return
	var e=restored.ecology;var view:Dictionary=restored.view
	var day:int=s.construction.current_day()
	check(s.snack_market.reserve_view(s.survival).days==1 and not s.snack_market.snapshot().has("ration_reserve_days"),"Old save retains historical default")
	check(not s.command({"api":1,"action":"set_retail_ration_reserve","days":3},day).ok,"Public command rejects before researched currency")
	check(s.command({"api":1,"action":"research_unlock","research_id":"currency_cloth"},day).ok and s.money.active(),"Actual saved research points unlock currency")
	var provider:=func()->Dictionary:
		var row:Dictionary=s.money.view();row["ready"]=s.synchronized(s.construction.current_day());row["wellbeing"]=s.survival.mean_wellbeing();row["retail_reserve"]=s.snack_market.reserve_view(s.survival);return row
	var command:=func(days:int)->Dictionary:return s.command({"api":1,"action":"set_retail_ration_reserve","days":days},s.construction.current_day())
	# Actual Finance panel widgets on a compact landscape surface. The
	# standalone UI harness supplies a genuine Session rather than fake data.
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED;root.content_scale_factor=1.0;root.size=Vector2i(640,320)
	var surface:=Control.new();root.add_child(surface);surface.size=Vector2(640,320)
	var row:=HBoxContainer.new();surface.add_child(row)
	var hud:=Hud.new();hud._root=surface;hud._city_dock_row=row;hud._pending=true
	hud.configure_city_finance(provider,Callable(),command)
	hud._finance_button.pressed.emit()
	await process_frame;await process_frame
	hud._fit_modal(hud._finance_dialog)
	check(hud._finance_dialog.visible and not hud._finance_reserve_apply.disabled and hud._finance_reserve_apply.custom_minimum_size.y>=48 and hud._finance_reserve_days.value==1,"Real touch controls show historical setting")
	check(Rect2(Vector2.ZERO,surface.size).grow(2).encloses(hud._modal_cards[hud._finance_dialog].get_global_rect()),"Finance dialog remains inside compact landscape")
	check(hud._modal_cards[hud._finance_dialog].get_global_rect().grow(2).encloses(hud._finance_reserve_apply.get_global_rect()),"Reserve touch action remains inside actual modal")
	var stock:Dictionary=s.production.snapshot();var money:Dictionary=s.money.snapshot()
	hud._finance_reserve_days.value=5;hud._finance_reserve_apply.pressed.emit()
	check(s.snack_market.reserve_view(s.survival).days==5 and "protects 5 game days" in hud._finance_detail.text,"Actual Finance press changes real session policy and live label")
	check(s.production.snapshot()==stock and s.money.snapshot()==money,"Changing reserve creates no stock or money")
	check(not s.command({"api":1,"action":"set_retail_ration_reserve","days":31},day).ok and not s.command({"api":1,"action":"set_retail_ration_reserve","days":2.5},day).ok,"Public API rejects invalid days")
	check(s.save(e,SAVE,view),"Actual checksummed ordinary world with new market policy")
	var peer=Session.new();peer.configure(world)
	var peer_restored:Dictionary=peer.restore_file(SAVE)
	check(not peer_restored.is_empty() and peer.snack_market.snapshot()==s.snack_market.snapshot() and peer.snack_market.reserve_view(peer.survival).days==5,"Actual persisted policy restores through ordinary file reader")
	if peer_restored.is_empty():quit(1);return
	var target_day:=day+1
	check(advance(s,e,target_day,128) and advance(peer,peer_restored.ecology,target_day,1),"Both real worlds complete next day at distinct budgets")
	check(equal_value(s.snack_market.snapshot(),peer.snack_market.snapshot()) and equal_value(s.production.snapshot(),peer.production.snapshot()) and s.money.audit().valid and peer.money.audit().valid,"Exact restored next-day stock/market state")
	check(s.command({"api":1,"action":"set_retail_ration_reserve","days":1},target_day).ok and s.snack_market.snapshot().schema==1 and not s.snack_market.snapshot().has("ration_reserve_days"),"Public reset restores historical schema")
	surface.queue_free();await process_frame
	print("CITY_RETAIL_RATION_SESSION_QA checks=",checks," failures=",failures," old_sha=",HASHES.schema1_research)
	quit(1 if failures else 0)
