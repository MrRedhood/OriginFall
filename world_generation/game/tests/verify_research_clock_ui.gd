extends "res://game/tests/verify_commissioned_wrought_iron.gd"
const HUD=preload("res://game/scripts/world_hud_layout.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const ResearchClock=preload("res://game/scripts/settlement_research.gd")

func frames(n:int=8)->void:
	for i in n:await process_frame

func click(control:Control)->void:
	var point:=Geo.point(control,control.size*.5)
	ck(Rect2(Vector2.ZERO,Vector2(root.size)).has_point(point),"Physical input within screen")
	for down in [true,false]:
		var ev:=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=down;ev.position=point;ev.global_position=point
		root.push_input(ev,false);await process_frame
	await frames()

func rect(control:Control)->Rect2:
	return Rect2(Geo.point(control,Vector2.ZERO),Geo.point(control,control.size)-Geo.point(control,Vector2.ZERO))

func actual_hud(s,dispatches:Array)->HUD:
	var ui:=Control.new();root.add_child(ui);ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var labels:Array[Label]=[]
	for i in 4:
		var label:=Label.new();ui.add_child(label);labels.append(label)
	var commands:Array[Button]=[]
	for i in 8:
		var button:=Button.new();button.text="Command "+str(i);ui.add_child(button);commands.append(button)
	var actions:Array[Button]=[]
	for i in 4:
		var action:=Button.new();action.text="Action "+str(i);ui.add_child(action);actions.append(action)
	var menu:=Button.new();menu.text="Menu";ui.add_child(menu)
	var clock:=HBoxContainer.new();ui.add_child(clock);var speed:=OptionButton.new();clock.add_child(speed)
	var map:=TextureRect.new();ui.add_child(map)
	var hud:=HUD.new();hud.configure(ui,labels[0],labels[1],labels[2],commands,actions,menu,clock,map,labels[3])
	hud.configure_stocks(func():return s.production.snapshot().inventory)
	hud.enable_city_layout(func(_group):pass,func():return {"population":s.living_population(),"research_points":s.research.points()},func():return s.production.snapshot().inventory,s.catalog)
	hud.configure_time(func():return {"day":s.research.last_day,"speed":0})
	hud.configure_city_research(func(category,offset,limit,search,branch,status):return s.research_view(category,offset,limit,search,branch,status),func(id):dispatches.append(id);return s.command({"api":1,"action":"research_unlock","research_id":id},s.research.last_day))
	return hud

func check_panel(hud,s,screen:Vector2i,active:bool)->void:
	var text:String=hud._research_info.text
	var owner:Dictionary=s.research_view("All",0,1)
	ck(hud._research_dialog.visible and hud._research_title.text=="Research • %d points • schools +%d%%"%[owner.points,owner.institute_bonus],"Actual owner points and school-only boost "+str(screen))
	ck(text.contains("Education clocks") and text.contains("Next earned point") and text.find("Next point estimate:")>=0 and text.find("Next point estimate:")<text.find("Education clocks") and text.find("Education clocks")<text.find("Categories:"),"Point clock now precedes long linked content")
	ck(text.contains("Work-days measure base-rate equivalent progress") and text.contains("no stacking") and text.contains("practical schools also need a recorded teacher"),"Honest rate and staffing semantics")
	ck(text.contains("Unaided discovery · "+("paused" if active else "active")+" · 1 RP/250y base") and text.contains("Starter school · "+("active" if active else "paused")+" · 1 RP/35y base"),"Live active/paused tier follows actual settlement")
	var starter:Dictionary=owner.tiers.filter(func(t):return t.id=="starter")[0]
	ck(text.contains((str(int(starter.progress_days)) if float(starter.progress_days)==floorf(float(starter.progress_days)) else String.num(float(starter.progress_days),2))+"/12775 work-days"),"Actual source progress visible, not inferred")
	ck(text.contains("University · paused · 1 RP/15y base") and text.contains("0/5475 work-days"),"Actual paused university and zero progress explicit")
	ck(text.contains("100% rate") and text.contains("if resumed") and text.contains("device speed may be slower") and text.contains("not a forecast"),"Current rates, paused estimates, and conditional horizon")
	var bounds:=Rect2(Vector2.ZERO,Vector2(screen)).grow(1)
	ck(hud._research_info.is_visible_in_tree() and bounds.encloses(rect(hud._modal_cards[hud._research_dialog])) and bounds.encloses(rect(hud._research_info)) and rect(hud._research_info).size.y>=48 and hud._research_info.scroll_active,"Scrollable details and dialog physically contained "+str(screen))
	for control in [hud._research_filter,hud._research_branch_filter,hud._research_status_filter,hud._research_search,hud._research_unlock,hud._research_prerequisite]:
		if control.visible:ck(bounds.encloses(rect(control)) and rect(control).size.y>=47.5 and rect(control).size.x>=47.5,"Existing physical 48px research tap "+str(control.name))
	print("RESEARCH_CLOCK_LAYOUT ",screen," active=",active," modal=",rect(hud._modal_cards[hud._research_dialog])," detail=",rect(hud._research_info))

func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_factor=.75
	Input.use_accumulated_input=false
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual V2 session"):quit(1);return
	var camp:=temperate_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Actual thirty founders"):quit(1);return
	s.set_site_async_generation(false)
	var dispatches:Array=[]
	var hud:=actual_hud(s,dispatches);await frames()
	for screen in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=screen;await frames(15)
		var before:=JSON.stringify([s.research.snapshot(),s.production.snapshot(),s.construction.snapshot()],"",true,true)
		hud._city_dock_scroll.ensure_control_visible(hud._research_button);await frames()
		await click(hud._research_button)
		ck(hud.open_research_family("medicine_advanced"),"Exact current locked research deep link")
		await frames()
		if hud._research_compact:await click(hud._research_details_button);await frames()
		check_panel(hud,s,screen,false)
		ck(hud._research_prerequisite.visible and not hud._research_prerequisite.disabled and hud._research_unlock.disabled and hud._research_info.text.contains("Remaining research path:") and hud._research_info.text.contains("Novice Medicine") and hud._research_info.text.contains("Intermediate Medicine") and hud._research_info.text.contains("one at a time") and hud._research_info.text.contains("playable families completed") and hud._research_branch_filter.tooltip_text.contains("purchased / playable"),"Actual locked navigation and complete ordered path; no points to buy")
		var prior:String=s.research.nodes["medicine_advanced"].prior
		await click(hud._research_prerequisite)
		ck(hud._research_selection==prior and hud._research_info.text.contains("Education clocks"),"Physical prerequisite route retains clock evidence")
		hud._research_search.text="no_such_research_clock_test";hud._research_offset=0;hud._research_signature="";hud._refresh_research()
		ck(hud._research_rows.is_empty() and hud._research_info.text.contains("No research families match") and hud._research_info.text.contains("Next earned point") and hud._research_info.text.contains("Unaided discovery · active"),"Empty filter retains true clock and no accidental unlock")
		ck(JSON.stringify([s.research.snapshot(),s.production.snapshot(),s.construction.snapshot()],"",true,true)==before and dispatches.is_empty(),"Read-only navigation and clock presentation")
		hud._research_dialog.hide();hud._research_search.text="";hud._research_signature=""
	# Real paid school (no fake progress or artificial stock).
	if not ck(gather_other_stock(w,s,e) and gather_mineral(w,s,"river_pebble",[43804466,87596256],20) and gather_mineral(w,s,"alluvial_clay",[43804467,87596256],8),"Actual finite starter material"):quit(1);return
	var hearth:=paid_plan(w,s,"BLD-000031",camp,0,8)
	if not ck(not hearth.is_empty(),"Actual paid starter school construction"):quit(1);return
	var day:=0
	while day<14:
		day+=1
		if not ck(day_to(e,s,day),"Actual completed city day "+str(day)):quit(1);return
		if s.construction.is_operational(hearth.id):break
	if not ck(s.construction.is_operational(hearth.id) and construction_bills(s,hearth),"Actual operating school"):quit(1);return
	for screen in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=screen;await frames(15)
		ck(hud.open_research_family("medicine_advanced"),"Actual locked family after school completes");await frames()
		if hud._research_compact:await click(hud._research_details_button);await frames()
		check_panel(hud,s,screen,true)
		ck(hud._research_info.text.contains("Next earned point: Starter school") and s.research.points()==0 and dispatches.is_empty(),"True source changed without awarding or buying a point")
		hud._research_dialog.hide()
	# Additional rate formatter proof uses actual canonical school/institute
	# owner calculations in a bounded fixture, not injected production state.
	var fixture:=preload("res://game/tests/verify_city_calendar_research.gd").EducationFixture.new()
	fixture.add("BLD-910015");fixture.add("BLD-000929");fixture.add("BLD-000929")
	var research:=ResearchClock.new();research.advance_day(1,fixture,30)
	var rows:=research.tier_view(fixture,30)
	var boost_text:=HUD._research_clock_text({"tiers":rows,"institute_bonus":research.institute_bonus(fixture,30)})
	ck(boost_text.contains("School boost +20%") and boost_text.contains("University · active · 1 RP/15y base\n1.2/5475 work-days • 120% rate") and boost_text.contains("Unaided discovery · paused · 1 RP/250y base\n0/91250 work-days • 100% rate"),"Canonical actual strongest boost formatter does not stack or accelerate fallback")
	print("RESEARCH_CLOCK_UI_QA checks=",checks," failures=",failures)
	hud._root.queue_free();s.close_site_clearance();await frames();quit(int(failures>0))
