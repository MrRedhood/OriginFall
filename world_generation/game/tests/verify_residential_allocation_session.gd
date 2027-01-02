extends "res://game/tests/verify_city_sewer_connected_session.gd"
const Allocation=preload("res://game/scripts/city_residential_allocation.gd")
const HOUSE="BLD-000016"
const HUD=preload("res://game/scripts/world_hud_layout.gd")
const Geom=preload("res://game/scripts/physical_screen_geometry.gd")
var hud
var ui:Control
var ui_point:Array=[]
func _frames(n:int=8)->void:
	for i in n:await process_frame
func _rect(c:Control)->Rect2:
	return Rect2(Geom.point(c,Vector2.ZERO),Geom.point(c,c.size)-Geom.point(c,Vector2.ZERO))
func _press(c:Control)->void:
	var at:=Geom.point(c,c.size*.5)
	for down in [true,false]:
		var ev:=InputEventMouseButton.new();ev.position=at;ev.global_position=at;ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=down
		root.push_input(ev,false);await process_frame
	await _frames()
func _prepare_hud()->void:
	root.content_scale_size=Vector2i(960,600);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_factor=.75;root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	ui=Control.new();root.add_child(ui);ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var labels:Array=[]
	for i in 4:
		var l:=Label.new();ui.add_child(l);labels.append(l)
	var commands:Array=[];var actions:Array=[]
	for i in 8:
		var b:=Button.new();b.text="Action";ui.add_child(b);commands.append(b)
	for i in 4:
		var b:=Button.new();b.text="Build";ui.add_child(b);actions.append(b)
	var m:=Button.new();ui.add_child(m)
	var clock:=HBoxContainer.new();ui.add_child(clock);clock.add_child(OptionButton.new())
	var map:=TextureRect.new();ui.add_child(map);map.hide()
	hud=HUD.new();hud.configure(ui,labels[0],labels[1],labels[2],commands,actions,m,clock,map,labels[3])
	hud.configure_needs(func():return {"ok":false},Callable())
	hud.configure_stocks(func():return s.production.inventory_snapshot())
	hud.enable_city_layout(func(_g):pass,func():return {"population":s.living_population(),"temperature":23,"research_points":s.research.points()},func():return s.production.inventory_snapshot(),s.catalog)
	hud.configure_city_residential(func():return Allocation.eligible(s),func():return s.residential_view(day),func(id,orientation):return s.residential_review(id,ui_point,orientation,day),func(cmd):return s.command(cmd,day),func(id):return str(s.catalog.resource(id).get("name","Unknown material")))
	hud.configure_time(func():return {"day":day,"speed":1.0})
func _open_parcel_panel(screen:Vector2i,enabled:bool=true)->void:
	root.size=screen;await _frames(14)
	await _press(hud._city_menu_toggle)
	var action:Button=hud._city_menu_tiles["Residential parcels"]
	check(action.visible==enabled,"Actual researched HUD gate "+str(screen))
	if not enabled:
		hud.close_details_if_open();return
	var bounds:=Rect2(Vector2.ZERO,Vector2(screen)).grow(1.5)
	check(bounds.encloses(_rect(action)) and _rect(action).size.y>=47.5,"Physical 48px residential menu entry "+str(screen))
	await _press(action)
	check(hud._residential_dialog.visible and not hud._city_menu_panel.visible and bounds.encloses(_rect(hud._modal_cards[hud._residential_dialog])),"Actual bounded dedicated parcel modal "+str(screen))
	var panel=hud._residential_panel
	for c in [panel.home,panel.rotation_button,panel.review_button,panel.enable_button,panel.parcel,panel.disable_button]:
		check(bounds.encloses(_rect(c)) and _rect(c).size.x>=47.5 and _rect(c).size.y>=47.5,"48px actual "+str(screen)+" "+c.name+" "+str(_rect(c)))
	check(not is_instance_valid(hud._planning_button),"No generic Plan mode restored")

func run()->void:
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,15) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Real independent owners; explicit flat climate QA fixture"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1],"normal",true) and seed_bill("BLD-000001",24,"residential-housing") and s.production.credit_external("hazelnut",60000,"fixture:residential:food") and s.production.credit_external("spring_water",60000,"fixture:residential:water"),"Real founders, finite labelled stock, automatic named construction"):quit(1);return
	var homes:Array=[]
	for i in 24:
		var id:=request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9)
		if not need(not id.is_empty(),"Actual normal house order"):quit(1);return
		homes.append(id)
	check(not Allocation.eligible(s) and not s.residential_review(HOUSE,camp,0,0).ok,"No residential allocation at founding")
	_prepare_hud();await _open_parcel_panel(Vector2i(640,320),false)
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age" and s.construction.finished_structures()>=20,"Actual elapsed and paid milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":200,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit QA-only point acceleration"):quit(1);return
	check(not s.command({"api":1,"action":"research_unlock","research_id":Allocation.GATE},day).ok,"No early-era entitlement")
	var road_gate:String=s.research.gates.get(Routes.ROAD_ID,"")
	if not need(buy_gate(road_gate) and seed_bill(Routes.ROAD_ID,1,"residential-road"),"Real researched dirt road and its owned bill"):quit(1);return
	var road_id:=request(Routes.ROAD_ID,750180,750090)
	if not need(not road_id.is_empty() and step_with_ecology(140) and s.current_era()=="Industrial" and s.construction.is_operational(road_id),"Actual 140 days, enough paid structures and maintained road"):quit(1);return
	check(not s.command({"api":1,"action":"research_unlock","research_id":Allocation.GATE},day).ok,"Cannot skip ordered construction predecessor")
	if not need(buy_gate(Allocation.PRIOR) and buy_gate(Allocation.GATE) and Allocation.eligible(s) and buy_gate(s.research.gates.get(HOUSE,"")),"Actual sequential Industrial research and Classical housing family"):quit(1);return
	var road:Dictionary=s.construction.get_instance(road_id)
	var t:Dictionary=road.tiles
	var pt:Array=w.from_global_meters(float(t.x+t.width)+4.0,float(t.z)+14.5)
	var q:Dictionary=s.residential_review(HOUSE,pt,0,day)
	if not need(q.ok,"Exact clear 8×7m parcel alongside real road: "+str(q)):quit(1);return
	check(q.demand.unmet_beds==0,"Existing occupied/committed beds exclude unnecessary housing demand")
	check(not s.residential_review(HOUSE,w.from_global_meters(750220,750220),0,day).ok,"No positive road frontage rejected")
	var raw:={"api":1,"action":"create_residential_parcel","definition_id":HOUSE,"point":pt,"orientation":0,"token":q.token}
	var owner_before:Dictionary=s.production.snapshot()
	var count_before:int=s.construction.instance_count()
	ui_point=w.from_global_meters(750220,750220);await _open_parcel_panel(Vector2i(640,320))
	var panel=hud._residential_panel
	await _press(panel.review_button)
	check(panel.enable_button.disabled and not panel.detail.text.contains("BLD-"),"Actual off-road review disables enable with player-readable explanation")
	ui_point=pt;await _press(panel.review_button)
	check(not panel.enable_button.disabled and panel.detail.text.contains("Fired-Brick Cottage") and panel.detail.text.contains("maintained road frontage") and not panel.detail.text.contains("BLD-"),"Actual reviewed paid home/road detail by name")
	await _press(panel.enable_button)
	check(s.residential_allocation.rows.size()==1 and s.production.snapshot()==owner_before and s.construction.instance_count()==count_before,"Actual compact opt-in creates no stock or construction")
	hud.close_details_if_open()
	check(not s.command(raw,day).ok,"Stale duplicate confirmation rejected")
	check(not s.evaluate_residential(day) and s.construction.instance_count()==count_before,"Actual need is zero, no home spawned")
	for i in range(14):
		var id:String=homes[i]
		if not need(s.command({"api":1,"action":"demolish","instance_id":id},day).ok,"Actual ordinary paid shelter removal creates real unmet needs"):quit(1);return
	var remaining:Dictionary=s.residential_allocation.demand(s,day)
	check(remaining.unmet_beds>0,"Actual destroyed capacity creates unmet resident beds")
	var q2:Dictionary=s.residential_review(HOUSE,w.from_global_meters(float(t.x+t.width)+4.0,float(t.z)+24.5),0,day)
	if not need(q2.ok,"Second real road-front parcel"):quit(1);return
	ui_point=q2.point;await _open_parcel_panel(Vector2i(1600,720))
	await _press(panel.review_button);await _press(panel.enable_button)
	check(s.residential_allocation.rows.size()==2,"Actual wide second explicit authorization")
	hud.close_details_if_open()
	var wait_serial:int=s.construction.construction_serial()
	check(step_with_ecology(day+1) and s.construction.construction_serial()==wait_serial and s.residential_allocation.rows.all(func(row):return row.site.is_empty()),"Real unmet housing waits when owned bill is unavailable")
	if not need(seed_bill(HOUSE,2,"residential-exact-homes"),"Labelled fixture materials, no free output"):quit(1);return
	var serial_before:int=s.construction.construction_serial()
	if not need(step_with_ecology(day+1),"Completed authoritative day invokes parcel allocation"):quit(1);return
	var rows:Array=s.residential_allocation.rows
	if not need(rows.size()==2 and not str(rows[0].site).is_empty() and rows[1].site=="" and s.construction.construction_serial()==serial_before+1,"Exactly one ordinary construction request"):printerr(rows);quit(1);return
	var site:String=rows[0].site
	var record:Dictionary=s.construction.get_instance(site)
	check(record.status=="planned" and record.residential_parcel==rows[0].id and record.definition_id==HOUSE and s.money.public_balance==0 and "research."+Allocation.GATE in record.accepted_techs,"Real ordinary planned record, no OriginCoin")
	check(not s.evaluate_residential(day) and s.construction.construction_serial()==serial_before+1,"No duplicate same day")
	await _open_parcel_panel(Vector2i(1600,720))
	panel.parcel.select(1);panel.parcel.item_selected.emit(1)
	await _press(panel.disable_button)
	check(not rows[1].enabled,"Actual wide disable prevents future order")
	hud.close_details_if_open()
	var saved:=checkpoint()
	var restored:Dictionary=s.load_snapshot(saved)
	if not need(not restored.is_empty(),"Whole-session replay including active parcel and ordinary plan"):quit(1);return
	e=restored.ecology
	check(checkpoint()==saved,"Exact save roundtrip")
	var bad:=saved.duplicate(true);bad.erase("residential_allocation")
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Orphan tagged construction rejected atomically")
	bad=saved.duplicate(true);bad.residential_allocation.rows[0].site=road_id
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Unrelated road cannot masquerade as residential parcel")
	bad=saved.duplicate(true);bad.residential_allocation.rows[0].site_day+=1
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Forged order chronology rejected")
	bad=saved.duplicate(true);bad.residential_allocation.rows[0].tiles.x+=1
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Changed parcel cannot claim paid site")
	s.construction.require_site_clearance(_clear)
	if not need(step_with_ecology(day+40) and s.construction.is_operational(site),"Actual named material and labor completes allocated home"):printerr("HOME_PROGRESS ",s.construction.progress(site)," ",s.construction.get_instance(site));quit(1);return
	check(s.production.audit().valid and paid(site) and s.construction.construction_serial()==serial_before+1 and s.money.public_balance==0,"Exact paid stages, valid stock, disabled second parcel, no currency")
	var final:=checkpoint();restored=s.load_snapshot(final)
	check(not restored.is_empty(),"Completed allocated home replay")
	if not restored.is_empty():e=restored.ecology;check(checkpoint()==final,"Completed parcel exact save normalization")
	await _open_parcel_panel(Vector2i(640,320))
	panel.parcel.select(0);panel.parcel.item_selected.emit(0);await _press(panel.disable_button)
	check(not s.residential_allocation.rows[0].enabled and s.construction.is_operational(site),"Actual compact disable never demolishes paid home")
	hud.close_details_if_open()
	var third_point:Array=w.from_global_meters(float(t.x+t.width)+4.0,float(t.z)+34.5)
	var q3:Dictionary=s.residential_review(HOUSE,third_point,0,day)
	if not need(q3.ok and s.command({"api":1,"action":"create_residential_parcel","definition_id":HOUSE,"point":q3.point,"orientation":0,"token":q3.token},day).ok,"Third independently reviewed parcel"):quit(1);return
	if not need(step_with_ecology(day+1) and not str(s.residential_allocation.rows[2].site).is_empty(),"Real remaining need generates third parcel order"):quit(1);return
	var third_site:String=s.residential_allocation.rows[2].site
	check(s.command({"api":1,"action":"cancel","instance_id":third_site},day).ok and not s.residential_allocation.rows[2].enabled and s.construction.get_instance(third_site).status=="cancelled","Real ordinary cancellation immediately disables parcel")
	var cancel_serial:int=s.construction.construction_serial()
	check(step_with_ecology(day+1) and s.construction.construction_serial()==cancel_serial,"No future auto recreation after cancel")
	var cancellation:=checkpoint();restored=s.load_snapshot(cancellation)
	check(not restored.is_empty(),"Full cancelled parcel replay")
	if not restored.is_empty():e=restored.ecology;check(checkpoint()==cancellation,"Exact cancelled state roundtrip")
	ui.queue_free();await _frames()
	print("RESIDENTIAL_ALLOCATION_SESSION_QA checks=",checks," failures=",failures," day=",day," site=",site)
	quit(1 if failures else 0)
