extends "res://game/tests/verify_construction_material_priority.gd"

func _place(owner,definition:String,x:float,day:int=0)->String:
	var row:Dictionary=owner.place(definition,0,x/10240.0,day,["stone_tools"])
	check(row.ok,"Actual paid-stage candidate "+definition)
	return str(row.instance.id) if row.ok else ""

func _review_ui(owner,stock,ids:Array)->void:
	for size in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=size
		var panel:=PanelScript.new();root.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ctx={"lat":0.0,"lon":0.0,"day":0,"techs":["stone_tools"],"era":"Stone Age","quota_boundary":true}
		check(panel.bind(owner,stock,func():return ctx,func(cmd):signals_seen+=1;return owner.execute_command(cmd)),"Actual ordinary project panel binds")
		panel._switch_tab(1);check(panel.select_building_instance(ids[0]),"Selected contested Low project")
		var scale:=Geometry.window_from_local(panel).y.length();panel.set_mobile_touch_style(ceilf(48.0/scale),roundi(13.0/scale))
		for i in 5:await process_frame
		var m:=Geometry.window_from_local(panel._material_queue_button)
		check(panel._material_queue_button.visible and not panel._material_queue_button.disabled and panel._material_queue_button.size.y*m.y.length()>=47.5 and not panel._material_queue_info.visible,"Explicit review touch floor; no automatic forecast")
		var before:Dictionary=owner.snapshot();var sbefore:Dictionary=stock.snapshot();var command_count:=signals_seen
		await click(panel,panel._material_queue_button)
		check(panel._material_queue_info.visible and "Earlier fresh requests: 1 affordable / 1 short" in panel._material_queue_info.text and "Selected shortage in that scenario: " in panel._material_queue_info.text and "Snapshot only" in panel._material_queue_info.text,"Actual physical tap displays conditional scoped stock competition")
		check(owner.snapshot()==before and stock.snapshot()==sbefore and signals_seen==command_count,"Review never dispatches a command, reserves stock or mutates owner")
		await click(panel,panel._project_priority_button)
		check(owner.work_priority(ids[0])==1 and not panel._material_queue_info.visible,"Changing actual queue rank invalidates displayed review")
		await click(panel,panel._project_priority_button);await click(panel,panel._project_priority_button)
		check(owner.work_priority(ids[0])==0 and stock.snapshot()==sbefore,"Restore original Low priority without changing any stock")
		check(panel.select_building_instance(ids[1]) and not panel._material_queue_info.visible,"Selection invalidates previous snapshot")
		await click(panel,panel._material_queue_button)
		check("Selected shortage in that scenario: none" in panel._material_queue_info.text,"High site review updates to its own available stock")
		panel._switch_tab(0);panel._switch_tab(1)
		check(not panel._material_queue_info.visible,"Leaving Details clears prior review rather than rerunning it")
		panel.queue_free();await process_frame

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"));catalog=Catalog.new()
	check(catalog.valid,"Actual material catalog")
	var world:=FixtureWorld.new();world.radius=10240.0
	var stock=Production.new(catalog);var owner=make(world,stock,0,3)
	var ids:Array=[]
	for i in 3:ids.append(_place(owner,"BLD-000001",float(i*80)))
	if "" in ids:quit(1);return
	check(stock.credit_external("river_pebble",6,"fixture:forecast:finite"),"Only one complete stage owns sufficient available stock")
	check(priority(owner,ids[0],0,0,1).ok and priority(owner,ids[1],2,0,1).ok and priority(owner,ids[2],2,0,1).ok,"Exact existing rank and stable same-priority ties")
	var original:Dictionary=owner.snapshot();var original_stock:Dictionary=stock.snapshot()
	var first:Dictionary=owner.material_queue_forecast(ids[1],0)
	var tied:Dictionary=owner.material_queue_forecast(ids[2],0)
	var low:Dictionary=owner.material_queue_forecast(ids[0],0)
	check(first.ok and first.available_now=={"river_pebble":6} and first.available_after_earlier==first.available_now and first.missing_after_earlier.is_empty() and first.earlier_requests==0,"First high project no earlier material competition")
	check(tied.ok and tied.earlier_requests==1 and tied.earlier_affordable==1 and tied.available_after_earlier=={"river_pebble":0} and tied.missing_after_earlier=={"river_pebble":6},"Equal-priority stable ID order consumes conditional stock")
	check(low.ok and low.earlier_requests==2 and low.earlier_affordable==1 and low.earlier_blocked==1 and low.available_now=={"river_pebble":6} and low.missing_after_earlier=={"river_pebble":6},"Low site reveals hidden competition although current stock alone looks sufficient")
	check(stock.snapshot()==original_stock and owner.snapshot()==original,"All material projections are exact read-only")
	check(not owner.material_queue_forecast(ids[0],1).ok and not owner.material_queue_forecast("missing",0).ok,"Invalid day and unknown project refused")
	await _review_ui(owner,stock,ids)
	var reg:=_registry(world,stock,owner,0,3);var career=_prepare(world,owner,stock,reg,1)
	check(advance(owner,1,128,true) and _staged(owner,ids)==[0,1,0] and stock.available("river_pebble")==0 and stock.audit().valid,"Same conditional work plan produces exact real material allocation")
	check(not owner.material_queue_forecast(ids[0],0).ok,"Old snapshot cannot be presented as current after day changes")
	# Whole-bill affordability, paused requests and no fictitious partial stock.
	var atomic_stock=Production.new(catalog);var atomic_owner=make(world,atomic_stock,0,3)
	var high:=_place(atomic_owner,"BLD-000021",0);var paused:=_place(atomic_owner,"BLD-000001",80);var target:=_place(atomic_owner,"BLD-000001",160)
	if high.is_empty() or paused.is_empty() or target.is_empty():quit(1);return
	check(atomic_stock.credit_external("river_pebble",6,"fixture:forecast:only-stone"),"Actual stock lacks earlier high stage's other input")
	check(priority(atomic_owner,high,2,0,1).ok and priority(atomic_owner,paused,2,0,1).ok and atomic_owner.set_crew(paused,0).ok,"Earlier high blocked and paused whole-bill requests")
	var a:Dictionary=atomic_owner.material_queue_forecast(target,0)
	check(a.ok and a.earlier_requests==1 and a.earlier_blocked==1 and a.earlier_paused==1 and a.earlier_affordable==0 and a.available_after_earlier=={"river_pebble":6} and a.missing_after_earlier.is_empty(),"Unaffordable multi-input bill removes none; paused request removes none")
	var paused_view:Dictionary=atomic_owner.material_queue_forecast(paused,0)
	check(paused_view.ok and paused_view.status=="paused" and paused_view.crew_requested==0,"Paused selected project explicitly cannot submit next new request")
	var areg:=_registry(world,atomic_stock,atomic_owner,0,3);var acareer=_prepare(world,atomic_owner,atomic_stock,areg,1)
	check(advance(atomic_owner,1,128,true) and atomic_owner.get_instance(target).stage_index==1 and _paid_stage(atomic_stock,high).is_empty() and atomic_stock.audit().valid,"Actual owner follows whole-bill projection")
	# Already-paid held stock is not in available inventory and must not
	# be subtracted again in the forecast.
	var hold_stock=Production.new(catalog);var hold_owner=make(world,hold_stock,0,2)
	var held:=_place(hold_owner,"BLD-000021",240);var waiting:=_place(hold_owner,"BLD-000021",320)
	if held.is_empty() or waiting.is_empty():quit(1);return
	check(hold_stock.credit_external("oak_branch",8,"fixture:forecast:held-branch") and hold_stock.credit_external("river_pebble",2,"fixture:forecast:held-pebble"),"One exact escrow stage admitted")
	var hreg:=_registry(world,hold_stock,hold_owner,0,2);var hcareer=_prepare(world,hold_owner,hold_stock,hreg,1)
	check(advance(hold_owner,1,128,true) and _paid_stage(hold_stock,held).status=="reserved","Actual unfinished stage holds complete escrow")
	var held_view:Dictionary=hold_owner.material_queue_forecast(held,1);var wait_view:Dictionary=hold_owner.material_queue_forecast(waiting,1)
	check(held_view.ok and held_view.status=="held" and held_view.held=={"oak_branch":8,"river_pebble":2} and held_view.missing_after_earlier.is_empty(),"Own held receipt distinct from available stock")
	check(wait_view.ok and wait_view.earlier_held==1 and wait_view.earlier_requests==0 and wait_view.available_now=={"oak_branch":0,"river_pebble":0} and wait_view.missing_after_earlier==wait_view.requirements,"Earlier escrow not charged a second time")
	# Existing repair bill uses precise maintenance quantities, not initial cost.
	var repair_stock=Production.new(catalog);var repair_owner=make(world,repair_stock,0,1)
	add_materials(repair_stock,repair_owner.definition("BLD-000001"),"forecast-repair")
	var repair_id:=_place(repair_owner,"BLD-000001",400)
	if repair_id.is_empty():quit(1);return
	check(advance(repair_owner,4,128,true) and repair_owner.request_repair(repair_id).ok,"Actual completed worn building accepts maintenance project")
	var repair_view:Dictionary=repair_owner.material_queue_forecast(repair_id,4)
	check(repair_view.ok and repair_view.stage=="Repair" and repair_view.requirements=={"oak_leaf":3,"willow_twig":1} and repair_view.missing_after_earlier.is_empty(),"Exact paid repair materials, not original construction cost")
	print("CONSTRUCTION_MATERIAL_FORECAST_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
