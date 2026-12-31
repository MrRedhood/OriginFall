extends "res://game/tests/verify_research_clock_ui.gd"

func press(point:Vector2,down:bool)->void:
	var ev:=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=down;ev.position=point;ev.global_position=point
	root.push_input(ev,false);await frames()

func select_status(hud,id:String)->void:
	for i in hud._research_status_filter.item_count:
		if str(hud._research_status_filter.get_item_metadata(i))==id:
			hud._research_status_filter.select(i);hud._research_status_filter.item_selected.emit(i);break
	await frames()

func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_factor=.75;root.size=Vector2i(640,320)
	Input.use_accumulated_input=false
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual world"):quit(1);return
	var camp:=temperate_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and day_to(e,s,1),"Actual founders and day1"):quit(1);return
	if not ck(s.research.restore({"schema":1,"earned":24,"spent":0,"last_day":1,"purchased":{},"legacy":[]},1,s.camp.rank,s.research.starter),"Explicit historical earned-balance QA fixture only"):quit(1);return
	var dispatches:Array=[];var hud:=actual_hud(s,dispatches);await frames(15)
	hud._open_research();await select_status(hud,"ready")
	if not ck(hud._research_rows.size()>=2 and not hud._research_unlock.disabled,"Actual ready list has two families"):quit(1);return
	var first:String=hud._research_selection
	var point:=Geo.point(hud._research_unlock,hud._research_unlock.size*.5)
	await press(point,true)
	ck(hud._research_unlock.button_pressed and hud._research_action_ticket.family==first,"Actual held physical press captures exact family")
	var original:Dictionary=s.command({"api":1,"action":"research_unlock","research_id":first},1)
	if not ck(original.ok,"Legitimate exact completed-day purchase occurs while touch held"):quit(1);return
	var after_first:int=s.research.spent
	hud._refresh_research();await frames()
	ck(hud._research_selection.is_empty() and hud._research_unlock.disabled and hud._research_rows.size()>0 and hud._research_info.text.contains("Select a technology family"),"Periodic disappearance cannot silently select or arm remaining family")
	await press(point,false)
	ck(dispatches.is_empty() and s.research.spent==after_first and s.research.purchased.has(first),"Original physical release cannot spend another family")
	hud._research_unlock.pressed.emit()
	ck(dispatches.is_empty() and s.research.spent==after_first,"Unarmed stale signal cannot spend")
	# Deliberate explicit row selection and valid new touch still works.
	var next:String=hud._research_rows[0].id
	hud._research_list.select(0);hud._research_list.item_selected.emit(0);await frames()
	ck(hud._research_selection==next and not hud._research_unlock.disabled,"Explicit selection arms real current ready family")
	# Without periodic refresh, a new owner must reject a held touch even
	# if the same family IDs and balance exist. Keep the other real ready
	# family unspent until the final deliberate new-tap regression.
	var guard_id:=next
	ck(not s.research.purchased.has(guard_id),"Other actual family remains unspent")
	var saved:=checkpoint(w,s,e,camp)
	var old_owner:String=str(s.research.get_instance_id())
	var old_spent:int=s.research.spent
	point=Geo.point(hud._research_unlock,hud._research_unlock.size*.5)
	await press(point,true)
	ck(hud._research_action_ticket.owner==old_owner,"Held touch pins actual owner")
	var loaded:=s.load_snapshot(saved)
	if not ck(not loaded.is_empty() and str(s.research.get_instance_id())!=old_owner,"Real full snapshot replaces research owner"):quit(1);return
	e=loaded.ecology
	await press(point,false)
	ck(dispatches.is_empty() and s.research.spent==old_spent and not s.research.purchased.has(guard_id) and hud._research_selection.is_empty() and hud._research_unlock.disabled,"Unrefreshed held touch fails closed across real owner replacement")
	# Exact read-only prerequisite is also bound to the pressed owner and
	# source. A legitimate intervening prerequisite purchase invalidates an
	# existing touch even when the original family remains on screen.
	if not ck(hud.open_research_family("medicine_advanced") and hud._research_prerequisite.visible,"Actual locked advanced family has prerequisite"):quit(1);return
	await frames()
	var previous:String=hud._research_selection
	var prior:String=hud._research_rows[0].missing_prerequisite_id
	point=Geo.point(hud._research_prerequisite,hud._research_prerequisite.size*.5)
	await press(point,true)
	ck(hud._research_action_ticket.family==previous and hud._research_action_ticket.target==prior,"Actual prerequisite press captures source and target")
	var new_snapshot:=checkpoint(w,s,e,camp)
	loaded=s.load_snapshot(new_snapshot)
	if not ck(not loaded.is_empty(),"Second real owner replacement"):quit(1);return
	e=loaded.ecology
	await press(point,false)
	ck(hud._research_selection.is_empty() and dispatches.is_empty() and s.research.spent==old_spent,"Stale prerequisite held across owner replacement cannot navigate")
	# A new exact deliberate navigation remains permitted.
	ck(hud.open_research_family("medicine_advanced") and hud._research_prerequisite.visible,"Fresh exact prerequisite review")
	await click(hud._research_prerequisite)
	ck(hud._research_selection==prior and dispatches.is_empty() and s.research.spent==old_spent,"Fresh physical prerequisite follows only exact target without spending")
	# Text changes invalidate actions before the next periodic refresh.
	ck(hud.open_research_family(guard_id) and not hud._research_unlock.disabled,"Fresh eligible family after prior navigation")
	await frames()
	point=Geo.point(hud._research_unlock,hud._research_unlock.size*.5)
	await press(point,true)
	hud._research_search.text="id:medicine_advanced";hud._research_search.text_changed.emit("id:medicine_advanced")
	ck(hud._research_unlock.disabled and hud._research_action_ticket.is_empty(),"Search editing immediately disarms previous visible action")
	await press(point,false)
	hud._refresh_research()
	ck(hud._research_selection=="medicine_advanced" and dispatches.is_empty() and s.research.spent==old_spent,"Explicit new search selects its own result without stale spending")
	# Explicit exact new selection and new physical touch still work.
	ck(hud.open_research_family(next) and not hud._research_unlock.disabled,"Deliberate exact new family selection remains available");await frames()
	await click(hud._research_unlock)
	ck(dispatches==[next] and s.research.purchased.has(next) and s.research.spent==after_first+int(s.research.nodes[next].cost),"Deliberate exact fresh physical tap spends only its displayed family once")
	print("RESEARCH_ACTION_IDENTITY_QA checks=",checks," failures=",failures," exact_initial=",first," valid_new=",next," spends=",s.research.spent," dispatched=",dispatches)
	hud._root.queue_free();s.close_site_clearance();await frames();quit(int(failures>0))
