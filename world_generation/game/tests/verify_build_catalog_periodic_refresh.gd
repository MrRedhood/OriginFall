extends "res://game/tests/verify_city_sewer_connected_session.gd"
const Menu=preload("res://game/ui/build_catalog.gd")
const Desk=preload("res://game/scripts/construction_panel.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
func frames()->void:
	for i in 6:await process_frame
func press(button:Button,down:bool,point:Vector2)->void:
	var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=point;event.global_position=point
	root.push_input(event,false);await process_frame
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	var compact:bool=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1"
	root.size=Vector2i(640,320);Input.use_accumulated_input=false
	await frames()
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual current settlement owners"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000031",1,"build-guide-hearth") and s.production.credit_external("hazelnut",3000,"fixture:build-guide:food") and s.production.credit_external("spring_water",3000,"fixture:build-guide:water"),"Actual original founders, explicit finite paid fixture stock"):quit(1);return
	var hearth:=request("BLD-000031",750030,750030,8)
	if not need(not hearth.is_empty(),"Actual starter hearth placed with real named request"):quit(1);return
	var parent:=Control.new();root.add_child(parent);parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var desk:=Desk.new();parent.add_child(desk)
	if not need(desk.bind(s.construction,s.production,func():return s.context(camp[0],camp[1])),"Actual bound construction menu"):quit(1);return
	var view:=Menu.new();view.configure(parent,desk);desk.catalog=view
	if compact and not need(view.set_v1_mode(true),"Actual compact V1 roster and card policy"):quit(1);return
	var previewed:Array[String]=[];var research_opened:Array=[]
	view.preview_requested.connect(func(id):previewed.append(id))
	view.configure_research_shortcut(func(id):return s.research.locked_playable_building_family(id),func(id,family):
		if s.research.locked_playable_building_family(id)!=family:return false
		research_opened.append([id,family]);return true)
	view.open();await frames()
	view.all_plans.set_pressed_no_signal(true);view._refresh_access(true);await frames()
	var by_family:Dictionary={}
	for d in view.entries:
		if d.get("playability")!="playable" or not view.locked.has(d.id):continue
		var reason:String=view.locked[d.id]
		if not reason.begins_with("Research "):continue
		var gate:String=reason.get_slice(",",0)
		if not by_family.has(gate):by_family[gate]={"bare":[],"others":[]}
		if reason==gate+", Neolithic":by_family[gate].bare.append(d.id)
		elif reason.begins_with(gate+","):by_family[gate].others.append(d.id)
	var query:="";var target:=""
	for gate in by_family:
		if not by_family[gate].bare.is_empty() and not by_family[gate].others.is_empty():
			query=gate+",";target=by_family[gate].bare[0]
			print("CANDIDATE ",gate," bare=",by_family[gate].bare.slice(0,3)," others=",by_family[gate].others.slice(0,3))
			break
	if not need(not target.is_empty(),"Actual normal age-sensitive search query has a chosen and remaining locked card"):quit(1);return
	view.search.text=query;view._populate();await frames()
	var ids:Array=view.matches.map(func(d):return d.id);var index:=ids.find(target)
	if not need(index>=0 and ids.size()>1,"Actual copied lock query before age advance "+query):quit(1);return
	view._select(index);await frames()
	check(view.selection.id==target and view.research_shortcut.visible and not view.research_shortcut.disabled,"Exact selected locked family before era advancement")
	var tap:=Geo.point(view.research_shortcut,view.research_shortcut.size*.5)
	await press(view.research_shortcut,true,tap)
	if not need(step_with_ecology(4) and s.current_era()=="Neolithic" and paid(hearth),"Actual elapsed named paid hearth advances era while held"):quit(1);return
	view._refresh_access();await frames()
	check(not view.matches.any(func(d):return d.id==target) and not view.matches.is_empty(),"Normal era progression changes searchable lock reason and selected card disappears while alternatives remain")
	check(view.selection.is_empty() and view.preview.disabled and not view.research_shortcut.visible and view.info.text.contains("Choose another plan"),"Periodic refresh clears invalid selection and requires deliberate card choice")
	await press(view.research_shortcut,false,tap)
	print("ACTUAL_RELEASE research=",research_opened," preview=",previewed)
	check(research_opened.is_empty() and previewed.is_empty(),"Pending physical research action never retargets a different card")
	var next_tap:=Geo.point(view.preview,view.preview.size*.5)
	await press(view.preview,true,next_tap);await press(view.preview,false,next_tap)
	check(research_opened.is_empty() and previewed.is_empty(),"Subsequent physical tap on disabled action cannot retarget")
	view._refresh_access();await frames()
	check(view.selection.is_empty() and view.preview.disabled,"Same context refresh never auto-selects remaining plan")
	var next_id:String=view.matches[0].id
	var next_family:String=s.research.locked_playable_building_family(next_id)
	var before_read:=JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)
	view._select(0);await frames()
	check(view.selection.id==next_id and view.research_shortcut.visible and not view.research_shortcut.disabled,"Deliberate card selection restores exact action")
	next_tap=Geo.point(view.research_shortcut,view.research_shortcut.size*.5)
	await press(view.research_shortcut,true,next_tap);await press(view.research_shortcut,false,next_tap)
	check(research_opened==[[next_id,next_family]] and previewed.is_empty(),"Actual deliberate research tap navigates chosen card only")
	check(JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)==before_read,"Read-only navigation preserves actual owners")
	# Queue two ordinary paid homes before reopening, then let real elapsed
	# construction trigger Copper while menu remains open on a valid card.
	if not need(seed_bill("BLD-000001",2,"build-guide-homes"),"Finite actual new housing bill"):quit(1);return
	var a:=request("BLD-000001",750060,750030,4);var b:=request("BLD-000001",750080,750030,4)
	if not need(not a.is_empty() and not b.is_empty(),"Actual two ordinary queued housing plans"):quit(1);return
	desk.show();view.open();await frames()
	view.search.text="";view._populate();await frames()
	var starter_id:="BLD-000001";var starter_index:=view.matches.map(func(d):return d.id).find(starter_id)
	if not need(starter_index>=0,"Actual starter housing available in broad build menu"):quit(1);return
	view._select(starter_index);await frames()
	var bar:=view.scroll.get_h_scroll_bar();view.scroll.scroll_horizontal=mini(900,int(bar.max_value-bar.page));await frames()
	var prior_scroll:=view.scroll.scroll_horizontal
	var ibar:=view.info.get_v_scroll_bar();ibar.value=maxf(0,ibar.max_value-ibar.page)*.35
	var prior_detail:float=ibar.value
	check(prior_scroll>0 and prior_detail>0,"Actual moved both horizontal browse and rich cost scroll")
	var preview_point:=Geo.point(view.preview,view.preview.size*.5)
	await press(view.preview,true,preview_point)
	if not need(step_with_ecology(12) and s.current_era()=="Copper Age" and paid(a) and paid(b),"Actual elapsed paid homes trigger Copper progression"):quit(1);return
	view._refresh_access();await frames()
	check(view.selection.id==starter_id and not view.preview.disabled,"Still-valid exact starter card unchanged through normal era progression")
	check(abs(view.scroll.scroll_horizontal-prior_scroll)<=1 and absf(ibar.value-clampf(prior_detail,0,maxf(0,ibar.max_value-ibar.page)))<=1,"Periodic progression preserves both scroll positions")
	await press(view.preview,false,preview_point)
	check(previewed.is_empty() or previewed==[starter_id],"Held preview release never targets other plan")
	if previewed.is_empty():
		preview_point=Geo.point(view.preview,view.preview.size*.5)
		await press(view.preview,true,preview_point);await press(view.preview,false,preview_point)
	check(previewed==[starter_id] and desk._current_def==starter_id,"Actual physical preview opens only retained selected starter plan")
	# The established owner binding guard must still stop stale menu actions
	# after switching to a distinct actual construction owner.
	desk.show();view.open();await frames()
	view.search.text="BLD-000001";view._populate();await frames()
	check(view.selection.id==starter_id,"Explicit new search keeps normal first choice")
	var peer=Session.new()
	if not need(peer.configure(w) and peer.found_camp(camp[0],camp[1]),"Actual separate new owner with its own history"):quit(1);return
	preview_point=Geo.point(view.preview,view.preview.size*.5)
	await press(view.preview,true,preview_point)
	check(desk.bind(peer.construction,peer.production,func():return peer.context(camp[0],camp[1])),"Actual workshop owner rebound")
	await frames()
	await press(view.preview,false,preview_point)
	check(previewed==[starter_id] and not view.visible,"Current owner guard cancels pending previous-owner preview")
	parent.queue_free();peer.close_site_clearance();s.close_site_clearance();await frames();print("BUILD_CATALOG_REFRESH_QA checks=",checks," failures=",failures," compact=",compact);quit(int(failures>0))
