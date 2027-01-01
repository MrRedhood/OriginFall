extends "res://game/tests/verify_construction.gd"
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Life=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Plot=preload("res://game/scripts/livestock_plot_catalog.gd")
const Managed=preload("res://game/scripts/managed_livestock.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const AnimalProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const Preview=preload("res://planet_preview.gd")
const LivingView=preload("res://game/scripts/living_world.gd")
const TECHS:=["wood.basic"]
const KEEPERS:=["keeper-1","keeper-2","keeper-3","keeper-4","keeper-5","keeper-6"]
class LifetimeFixture:
	var residents:Array=[]
	func all_residents()->Array:return residents

func _json(value):return JSON.parse_string(JSON.stringify(value,"",true,true))

func _boundary(state:Dictionary,target:int,budget:int,workers:Array=KEEPERS)->bool:
	var life=state.life;var owner=state.owner;var stock=state.stock
	while int(life.tick)/Life.DAY_TICKS<target:
		var step:Dictionary=life.advance_days(target,budget)
		if step.work<=0 and step.busy:return false
	if not advance(owner,target,budget,true):return false
	return life.husbandry.prepare(target,life,owner,stock,workers,"Neolithic")

func _copy_state(w,base:Dictionary,people=null)->Dictionary:
	var p=Production.new(catalog)
	var ps:Dictionary=_json(base.stock.snapshot())
	check(p.restore(ps),"Production stock and receipts restore")
	var c=Construction.new()
	check(c.configure(w,p,def_data,0,16) and c.restore(_json(base.owner.snapshot())),"Real construction geometry and progress restore")
	var e=Life.new()
	check(e.initialize(w,Plants.new(w.world_seed),null,false) and e.restore(_json(base.life.snapshot())),"Animal registry, pen and pending ration restore")
	c.livestock_count=Callable(e,"pasture_count")
	c.livestock_status=Callable(e,"pasture_view")
	check(e.husbandry.validate_owners(c,e,ps,c.current_day(),people),"Restored pen, anchor, stock credits and consumption agree")
	return {"stock":p,"owner":c,"life":e}

func _place_plot(w,p,c,id:String,index:int)->Dictionary:
	var size:=20 if id==Plot.PASTURE else 10
	var depth:=20 if id=="PBL-000204" else size
	var d:Dictionary=Plot.definition(id,size,depth)
	add_materials(p,d,id)
	for n in range(500):
		var point:Array=w.from_global_meters(15016+32*((n*3739+index*173)%46870),15016+32*((n*2903+index*797)%46871))
		var quote:Dictionary=c.assess(id,point[0],point[1],0,TECHS,"Neolithic",0,"standard",size,depth)
		if not quote.get("ok",false):continue
		var result:Dictionary=c.place(id,point[0],point[1],0,TECHS,false,"Neolithic",0,"standard",size,depth)
		if result.ok:
			check(c.set_crew(result.instance.id,4 if id=="PBL-000204" else 2).ok,"Named plot construction labor · "+id)
			return result.instance
	check(false,"No valid real seeded building placement · "+id)
	return {}

# Measure just the changed membership phase on real six-plot reservations,
# after the full husbandry owner validation has passed. Includes index
# construction; no timing assertion or physical-device inference.
func _benchmark_owner_index(stock,owner_receipts:Array)->void:
	var ledger:Dictionary=stock.reservations_snapshot()
	var groups:Array=[[],[],[],[],owner_receipts]
	var keys:Array=ledger.keys()
	var before_hash:=JSON.stringify(ledger,"",true,true).sha256_text()
	var before_owner_hash:=JSON.stringify(owner_receipts).sha256_text()
	var legacy_times:Array[int]=[];var indexed_times:Array[int]=[]
	var legacy_hits:Array=[];var indexed_hits:Array=[]
	var index_bytes:=0
	# Alternate order to reduce systematic warm-cache bias.
	for sample in range(6):
		for method in ([0,1] if sample%2==0 else [1,0]):
			var started:=Time.get_ticks_usec()
			var hits:Array=[]
			if method==0:
				for id in keys:
					if id in groups[0] or id in groups[1] or id in groups[2] or id in groups[3] or id in groups[4]:hits.append(id)
				legacy_times.append(Time.get_ticks_usec()-started)
				legacy_hits=hits
			else:
				var memory_before:=OS.get_static_memory_usage()
				var index:=Session._reservation_owner_index(groups)
				index_bytes=maxi(index_bytes,OS.get_static_memory_usage()-memory_before)
				for id in keys:
					if index.has(id):hits.append(id)
				indexed_times.append(Time.get_ticks_usec()-started)
				indexed_hits=hits
		check(legacy_hits==indexed_hits and indexed_hits.size()==owner_receipts.size(),"Exact real owner membership agrees in paired scan "+str(sample))
	check(JSON.stringify(stock.reservations_snapshot(),"",true,true).sha256_text()==before_hash and JSON.stringify(owner_receipts).sha256_text()==before_owner_hash and stock.audit().valid,"Owner index is transient, leaves validated ledger and receipt sequence unchanged")
	var sorted_old:=legacy_times.duplicate();sorted_old.sort()
	var sorted_new:=indexed_times.duplicate();sorted_new.sort()
	print("RECEIPT_OWNER_INDEX_BENCHMARK ",JSON.stringify({"scope":"six real pens, actual validated owner membership scan only; includes index construction; host Godot not full-save time or Android FPS","pens":6,"days":600,"reservations":keys.size(),"array_owner_ids":owner_receipts.size(),"non_array_owner_reservations":keys.size()-indexed_hits.size(),"same_hits":legacy_hits==indexed_hits,"legacy_usec":legacy_times,"indexed_usec":indexed_times,"legacy_median_usec":(sorted_old[2]+sorted_old[3])/2.0,"indexed_median_usec":(sorted_new[2]+sorted_new[3])/2.0,"index_static_bytes_delta_max":index_bytes,"reservation_snapshot_sha256":before_hash,"owner_ids_sha256":before_owner_hash}))

func _full_save_fixture(w,position:Dictionary,source:Dictionary)->void:
	# Explicit development fixture only; no human grants, no false
	# player-era entitlement. This exercises the complete combined save
	# validator, not only the livestock component's local snapshot method.
	var session=Session.new(true)
	var e=Life.new()
	if not session.configure(w) or not e.initialize(w,Plants.new(w.world_seed),null,false) or not session.ensure_gathering(e):
		check(false,"Full save fixture session setup");return
	var p=session.production;var owner=session.construction
	var d:=Plot.definition("PBL-000099",10,10)
	var req:Dictionary={}
	for stage in d.stages:
		for id in stage.materials:req[id]=int(req.get(id,0))+int(stage.materials[id])
	for id in req:
		check(p.credit_external(id,int(req[id])+100,"fixture:full-livestock:"+id),"Explicit finite full-save construction fixture "+id)
	# The isolated fixture already proved real terrain suitability in its
	# separately constructed enclosure. Bypass only the extra vegetation
	# stage; production receipts, tile occupation and construction are real.
	owner._site_clearance_required=false
	var placed:Dictionary=owner.place("PBL-000099",position.lat,position.lon,0,TECHS,false,"Neolithic",0,"standard",10,10)
	check(placed.ok,"Actual construction owner in full save fixture")
	if not placed.ok:return
	check(owner.set_crew(placed.instance.id,2).ok,"Actual full-save enclosure labor")
	var b:Dictionary=placed.instance
	var target:=30
	for day in range(1,target+1):
		while int(e.tick)/Life.DAY_TICKS<day:e.advance_days(day,128)
		var settled:=false
		for attempt in 200:
			var step:Dictionary=session.advance(day,1000)
			if not step.ok:check(false,"Full save calendar "+str(step));return
			if not step.pending:settled=true;break
		if not settled:check(false,"Full save fixture calendar failed");return
	check(owner.structurally_ready(b.id),"Full-save pen completed")
	b=owner.get_instance(b.id)
	check(e.admit_managed(source.receipt,source.model,b.lat,b.lon,1,0,b).size()==1,"Real seeded receipt assigned in complete session")
	var captured:String=e.husbandry.members[b.id].keys()[0]
	var unprepared:=Profiles.managed_livestock_observed(e,owner,null,captured)
	check(unprepared.get("Managed enclosure","").contains(b.id) and unprepared.get("Assigned food / water","").contains("No assigned ration"),"New actual managed animal correctly shows no assigned ration before preparation")
	check(p.credit_external("barley",100,"fixture:full-livestock:feed") and p.credit_external("river_freshwater",100,"fixture:full-livestock:water"),"Explicit finite full-save animal fixture supplies")
	check(e.husbandry.prepare(target,e,owner,p,["fixture-keeper"],"Neolithic"),"Actual finite livestock provisioning at full save day")
	target+=1
	while int(e.tick)/Life.DAY_TICKS<target:e.advance_days(target,128)
	for attempt in 200:
		var step:Dictionary=session.advance(target,1000)
		if not step.ok:check(false,"Full save fixture follow-up calendar");return
		if not step.pending:break
	check(e.husbandry.prepare(target,e,owner,p,["fixture-keeper"],"Neolithic"),"Actual consumed ration and output in complete save")
	var default_husbandry:Dictionary=e.husbandry.snapshot()
	var before_policy_stock:Dictionary=p.snapshot()
	var before_policy_hash:String=e.state_hash()
	var physical_capacity:int=e.husbandry.capacity(b.id)
	var request:={"api":1,"action":"set_livestock_breeding_target","instance_id":b.id,"target":physical_capacity}
	check(session.command(request,target).ok and e.state_hash()==before_policy_hash and not e.husbandry.pens[b.id].has("breed_target"),"Default breeding command is exact legacy no-op")
	for invalid_target in [-1,physical_capacity+1,1.5,"2",true]:
		var bad:=request.duplicate(true);bad.target=invalid_target
		check(not session.command(bad,target).ok,"Reject malformed breeding target "+str(invalid_target))
	var bad_id:=request.duplicate(true);bad_id.instance_id="nonexistent-pen"
	check(not session.command(bad_id,target).ok and not session.command(request,target+1).ok,"Reject nonexistent pen and calendar mismatch")
	check(e.state_hash()==before_policy_hash and p.snapshot()==before_policy_stock,"Rejected targets mutate neither animal identity nor paid stock")
	var priority_request:={"api":1,"action":"set_livestock_supply_priority","instance_id":b.id,"priority":1}
	check(session.command(priority_request,target).ok and e.state_hash()==before_policy_hash,"Default priority is exact legacy no-op")
	for invalid_priority in [-1,3,1.5,"2",true]:
		var bad:=priority_request.duplicate(true);bad.priority=invalid_priority
		check(not session.command(bad,target).ok,"Reject malformed supply priority "+str(invalid_priority))
	check(not session.command(priority_request,target+1).ok and e.state_hash()==before_policy_hash and p.snapshot()==before_policy_stock,"Priority rejects wrong calendar without stock/identity change")
	var triage_request:={"api":1,"action":"set_livestock_welfare_triage","instance_id":b.id,"enabled":false}
	check(session.command(triage_request,target).ok and e.state_hash()==before_policy_hash,"Default welfare triage is exact legacy no-op")
	for invalid_enabled in [-1,0,1,"true",null]:
		var bad:=triage_request.duplicate(true);bad.enabled=invalid_enabled
		check(not session.command(bad,target).ok,"Reject malformed welfare policy "+str(invalid_enabled))
	check(not session.command(triage_request,target+1).ok and e.state_hash()==before_policy_hash and p.snapshot()==before_policy_stock,"Welfare policy rejects wrong calendar without change")
	var staples_request:={"api":1,"action":"set_livestock_protect_staples","instance_id":b.id,"enabled":false}
	check(session.command(staples_request,target).ok and e.state_hash()==before_policy_hash,"Default staples policy is exact legacy no-op")
	for invalid_enabled in [-1,0,1,"true",null]:
		var bad:=staples_request.duplicate(true);bad.enabled=invalid_enabled
		check(not session.command(bad,target).ok,"Reject malformed staple protection "+str(invalid_enabled))
	check(not session.command(staples_request,target+1).ok and e.state_hash()==before_policy_hash and p.snapshot()==before_policy_stock,"Staple protection rejects wrong calendar without change")
	var collection_request:={"api":1,"action":"set_livestock_collection_limit","instance_id":b.id,"resource_id":"domestic_chicken_manure","limit":Managed.COLLECTION_UNLIMITED}
	check(session.command(collection_request,target).ok and e.state_hash()==before_policy_hash,"Unlimited collection is exact legacy no-op")
	for invalid_limit in [-1,Managed.COLLECTION_UNLIMITED+1,1.5,"2",true]:
		var bad:=collection_request.duplicate(true);bad.limit=invalid_limit
		check(not session.command(bad,target).ok,"Reject malformed collection limit "+str(invalid_limit))
	var wrong_product:=collection_request.duplicate(true);wrong_product.resource_id="cow_milk"
	check(not session.command(wrong_product,target).ok and not session.command(collection_request,target+1).ok and e.state_hash()==before_policy_hash and p.snapshot()==before_policy_stock,"Collection limits reject incompatible products and wrong boundary without mutation")
	# Real project pane, actual session owner, actual physical click. This
	# is not a synthetic signal or a separate mock breeding authority.
	root.size=Vector2i(640,320)
	var panel=PanelScript.new()
	root.add_child(panel)
	panel.position=Vector2(20,20);panel.size=Vector2(600,750)
	check(panel.bind(owner,p,func():return session.context(b.lat,b.lon),func(cmd):return session.command(cmd,target)) and panel.select_building_instance(b.id),"Actual workshop bound to livestock session")
	panel._switch_tab(1);panel.set_mobile_touch_style(120,32)
	for n in range(5):await process_frame
	check(panel._work_label.text.contains("Adult males/females:") and panel._work_label.text.contains("(missing adult)"),"Actual single captured animal shows missing opposite-sex adult without promising conception")
	check(panel._livestock_breeding_box.is_visible_in_tree() and panel._livestock_target.max_value==physical_capacity and panel._livestock_target.value==physical_capacity,"Actual breeding controls visible with real capacity")
	panel._livestock_target.value=0
	panel.refresh()
	check(panel._livestock_target.value==0,"Live refresh preserves unapplied target draft")
	panel._tab_scroll.ensure_control_visible(panel._livestock_apply)
	for n in range(8):await process_frame
	var button:=panel._livestock_apply as Button
	var point_px:=Geometry.point(button,button.size*.5)
	check(button.size.y*Geometry.window_from_local(button).y.length()>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).has_point(point_px),"Mobile apply has real physical touch target")
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.position=point_px;event.global_position=point_px;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed
		root.push_input(event,false)
	for n in range(4):await process_frame
	check(panel.shown_state().ok and e.husbandry.breeding_target(b.id)==0 and panel._work_label.text.contains("New breeding: paused"),"Actual mobile apply pauses new breeding and displays authority receipt")
	check(p.snapshot()==before_policy_stock and e.husbandry.count(b.id)==1 and e.husbandry.capacity(b.id)==physical_capacity,"Policy changes neither inventory, animal count, nor physical capacity")
	check(panel._livestock_priority.selected==1,"Real workshop presents preexisting normal priority")
	panel._livestock_priority.select(2);panel.refresh()
	check(panel._livestock_priority.selected==2,"Unapplied priority survives live refresh")
	panel._tab_scroll.ensure_control_visible(panel._livestock_apply_priority)
	for n in range(8):await process_frame
	var priority_button:=panel._livestock_apply_priority as Button
	var priority_px:=Geometry.point(priority_button,priority_button.size*.5)
	check(priority_button.size.y*Geometry.window_from_local(priority_button).y.length()>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).has_point(priority_px),"Priority apply has physical mobile touch target")
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.position=priority_px;event.global_position=priority_px;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed
		root.push_input(event,false)
	for n in range(4):await process_frame
	check(panel.shown_state().ok and e.husbandry.supply_priority(b.id)==2 and panel._work_label.text.contains("Keeper & supplies: High"),"Actual mobile priority command and authority view")
	check(p.snapshot()==before_policy_stock and e.husbandry.count(b.id)==1,"Priority does not retroactively spend paid stock")
	check(not panel._livestock_triage_enabled,"Project pane initializes welfare policy from actual authority")
	panel._tab_scroll.ensure_control_visible(panel._livestock_triage)
	for n in range(8):await process_frame
	var triage_button:=panel._livestock_triage as Button
	var triage_px:=Geometry.point(triage_button,triage_button.size*.5)
	check(triage_button.size.y*Geometry.window_from_local(triage_button).y.length()>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).has_point(triage_px),"Welfare toggle physical mobile touch target")
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.position=triage_px;event.global_position=triage_px;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed
		root.push_input(event,false)
	for n in range(4):await process_frame
	check(panel.shown_state().ok and e.husbandry.welfare_triage(b.id) and panel._work_label.text.contains("Welfare-first: enabled"),"Actual mobile welfare policy updates real owner and display")
	check(p.snapshot()==before_policy_stock and e.husbandry.count(b.id)==1,"Welfare changes no paid rations or population")
	check(not panel._livestock_staples_enabled,"Actual Projects pane initializes staple policy")
	panel._tab_scroll.ensure_control_visible(panel._livestock_staples)
	for n in range(8):await process_frame
	var staples_button:=panel._livestock_staples as Button
	var staples_px:=Geometry.point(staples_button,staples_button.size*.5)
	check(staples_button.size.y*Geometry.window_from_local(staples_button).y.length()>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).has_point(staples_px),"Staple protection physical mobile touch target")
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.position=staples_px;event.global_position=staples_px;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed
		root.push_input(event,false)
	for n in range(4):await process_frame
	check(panel.shown_state().ok and e.husbandry.protect_staples(b.id) and panel._work_label.text.contains("Staple protection: enabled") and panel._work_label.text.contains("Last paid supplies:"),"Real mobile policy and actual paid-supply view")
	check(p.snapshot()==before_policy_stock and e.husbandry.count(b.id)==1,"Staple protection changes no previous paid rations or population")
	check(panel._livestock_collection_rows.has("domestic_chicken_manure"),"Actual owned chicken product exposed in collection menu")
	panel._livestock_collection_picker.select(panel._livestock_collection_rows.find("domestic_chicken_manure"));panel._update_livestock_collection_draft()
	panel._livestock_collection_spin.value=0
	panel._tab_scroll.ensure_control_visible(panel._livestock_collection_apply)
	for n in range(8):await process_frame
	var collection_button:=panel._livestock_collection_apply as Button
	var collection_px:=Geometry.point(collection_button,collection_button.size*.5)
	check(collection_button.size.y*Geometry.window_from_local(collection_button).y.length()>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).has_point(collection_px),"Physical mobile collection-limit touch target")
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.position=collection_px;event.global_position=collection_px;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed
		root.push_input(event,false)
	for n in range(4):await process_frame
	check(panel.shown_state().ok and e.husbandry.collection_limit(b.id,"domestic_chicken_manure")==0 and panel._livestock_collection_info.text.contains("Collection paused"),"Real mobile collection control changes owner and displays policy")
	check(p.snapshot()==before_policy_stock and e.husbandry.count(b.id)==1,"Collection policy never retroactively changes stock or removes animals")
	panel.queue_free()
	for n in range(2):await process_frame
	var saved:Dictionary=session.snapshot(e)
	var region=Regions.new();region.configure(w.world_seed,int(w.side_length_m)/Coordinates.REGION_M);region.advance_to(target)
	var point:Array=w.global_meters(b.lat,b.lon)
	saved["view"]={"lat":b.lat,"lon":b.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(point[0],point[1],w.side_length_m),"virtual_region_state":region.snapshot()}
	var replacement=Session.new(true)
	check(replacement.configure(w),"Replacement complete independent session")
	var restored:Dictionary=replacement.load_snapshot(_json(saved))
	check(not restored.is_empty(),"Full independent session restores managed capture, paid supply and collected output")
	if not restored.is_empty():
		check(restored.ecology.husbandry.snapshot()==e.husbandry.snapshot() and replacement.production.snapshot()==p.snapshot(),"Full save retains exact managed ledger and production receipts")
		check(replacement.construction.is_operational(b.id),"Restored completed pen remains operational")
		check(restored.ecology.husbandry.breeding_target(b.id)==0 and restored.ecology.husbandry.pens[b.id].breed_target is int,"Full JSON save restores explicit integral breeding policy")
		check(restored.ecology.husbandry.supply_priority(b.id)==2 and restored.ecology.husbandry.pens[b.id].supply_priority is int,"Full JSON save keeps exact integer supply priority")
		check(restored.ecology.husbandry.welfare_triage(b.id),"Full save persists real welfare policy")
		check(restored.ecology.husbandry.protect_staples(b.id),"Full save persists actual staple policy")
		check(restored.ecology.husbandry.collection_limit(b.id,"domestic_chicken_manure")==0 and restored.ecology.husbandry.pens[b.id].collection_limits.domestic_chicken_manure is int,"Full JSON save keeps explicit zero integral collection cap")
		var restore_hash:String=restored.ecology.state_hash()
		for invalid_limits in [{},{"cow_milk":1},{"domestic_chicken_manure":Managed.COLLECTION_UNLIMITED},{"domestic_chicken_manure":-1},{"domestic_chicken_manure":1.5},{"domestic_chicken_manure":true},[]]:
			var invalid_cap:Dictionary=_json(saved);invalid_cap.ecology.managed_livestock.pens[b.id].collection_limits=invalid_limits
			check(replacement.load_snapshot(invalid_cap).is_empty() and restored.ecology.state_hash()==restore_hash,"Reject invalid/noncanonical collection-limit save "+str(invalid_limits))
		for invalid_enabled in [false,0,1,"true",null]:
			var tampered_staples:Dictionary=_json(saved);tampered_staples.ecology.managed_livestock.pens[b.id].protect_staples=invalid_enabled
			check(replacement.load_snapshot(tampered_staples).is_empty() and restored.ecology.state_hash()==restore_hash,"Reject invalid/noncanonical staple protection "+str(invalid_enabled))
		for invalid_enabled in [false,0,1,"true",null]:
			var tampered_triage:Dictionary=_json(saved);tampered_triage.ecology.managed_livestock.pens[b.id].welfare_triage=invalid_enabled
			check(replacement.load_snapshot(tampered_triage).is_empty() and restored.ecology.state_hash()==restore_hash,"Reject invalid/noncanonical welfare save "+str(invalid_enabled))
		for invalid_priority in [-1,1,3,0.5,"2",true]:
			var tampered_priority:Dictionary=_json(saved);tampered_priority.ecology.managed_livestock.pens[b.id].supply_priority=invalid_priority
			check(replacement.load_snapshot(tampered_priority).is_empty() and restored.ecology.state_hash()==restore_hash,"Reject invalid/noncanonical priority without mutating live save "+str(invalid_priority))
		for invalid_target in [-1,physical_capacity,physical_capacity+1,0.5,"1"]:
			var tampered_policy:Dictionary=_json(saved);tampered_policy.ecology.managed_livestock.pens[b.id].breed_target=invalid_target
			check(replacement.load_snapshot(tampered_policy).is_empty() and restored.ecology.state_hash()==restore_hash,"Reject invalid/noncanonical policy save without changing live owner "+str(invalid_target))
	# Test the actual final cross-owner orphan scan and independent external
	# collision guard on the real full-session fixture. The development
	# supply credit is legitimate only in this fixture; no new owner is made.
	var supplied_id:String=e.husbandry.external_ids()[0]
	check(session._cross_owner_valid(saved,session.water_service.snapshot(),session.cultivation,session.farms,null,null,owner.expected_demolition_external_ids(),null,null,session.raw_tanks,null,null,null,e.husbandry),"Final combined cross-owner scan accepts actual complete owner ledger")
	check(not session._cross_owner_valid(saved,session.water_service.snapshot(),session.cultivation,session.farms,null,null,[supplied_id],null,null,session.raw_tanks,null,null,null,e.husbandry),"Duplicate external ID across demolition and real livestock owner remains rejected")
	var orphan_stock=Production.new(catalog)
	check(orphan_stock.restore(_json(saved.production)),"Restore actual stock for balanced orphan tamper")
	var orphan_id:="fixture:orphan-reservation"
	check(orphan_stock.reserve_inputs({"barley":1},orphan_id) and orphan_stock.consume_reservation(orphan_id) and orphan_stock.audit().valid,"Orphan tamper is balanced, valid production stock with no corresponding owner")
	var poisoned:Dictionary=_json(saved)
	poisoned.production=orphan_stock.snapshot()
	check(not session._cross_owner_valid(poisoned,session.water_service.snapshot(),session.cultivation,session.farms,null,null,owner.expected_demolition_external_ids(),null,null,session.raw_tanks,null,null,null,e.husbandry),"Final indexed reconciliation rejects unowned balanced reservation")
	var live_before:Dictionary=replacement.production.snapshot()
	check(replacement.load_snapshot(poisoned).is_empty() and replacement.production.snapshot()==live_before,"Full restore rejects orphan without mutating currently loaded stock")
	poisoned=_json(saved)
	poisoned.ecology.erase("managed_livestock")
	check(replacement.load_snapshot(poisoned).is_empty(),"Complete session rejects disappeared livestock owner while receipt ledger remains")
	poisoned=_json(saved)
	var key:String=e.husbandry.external_ids()[0]
	poisoned.production.external[key].quantity+=1
	check(replacement.load_snapshot(poisoned).is_empty(),"Complete session rejects corrupted livestock output credit")
	# Forge a matching stock ledger and output history; pure production
	# conservation still balances, but a poultry pen can never milk cattle.
	poisoned=_json(saved)
	var old_receipt:String=e.husbandry.external_ids()[0]
	var old_id:String=poisoned.production.external[old_receipt].resource
	var units:int=poisoned.production.external[old_receipt].quantity
	var history_key:=old_receipt.trim_prefix("livestock:").trim_suffix(":output:"+old_id)
	var forged_receipt:=old_receipt.trim_suffix(old_id)+"cow_milk"
	poisoned.production.external.erase(old_receipt)
	poisoned.production.external[forged_receipt]={"resource":"cow_milk","quantity":units,"hour":target*24}
	var inv:Dictionary=poisoned.production.inventory
	inv[old_id]=int(inv[old_id])-units
	if inv[old_id]==0:inv.erase(old_id)
	inv["cow_milk"]=units
	var row:Dictionary=poisoned.ecology.managed_livestock.history[history_key]
	row.outputs.erase(old_id);row.outputs["cow_milk"]=units
	var pen:Dictionary=poisoned.ecology.managed_livestock.pens[b.id]
	pen.outputs.erase(old_id);pen.outputs["cow_milk"]=units
	var stock_only=Production.new(catalog)
	check(stock_only.restore(poisoned.production) and stock_only.audit().valid,"Forged product fixture has exactly balanced production stock")
	check(replacement.load_snapshot(poisoned).is_empty(),"Matching stock forgery rejected because poultry plot cannot yield cow milk")
	var people:=LifetimeFixture.new();people.residents=[{"entity_id":"fixture-keeper","alive":false}]
	check(e.husbandry.validate_owners(owner,e,p.snapshot(),target,people),"A historical deceased but genuine keeper ID remains valid")
	people.residents=[]
	check(not e.husbandry.validate_owners(owner,e,p.snapshot(),target,people),"Forged absent keeper identity rejected")
	if not restored.is_empty():
		check(replacement.command(priority_request,target).ok,"Reset supply priority to canonical absent field")
		check(replacement.command(triage_request,target).ok,"Reset welfare-first to canonical absent field")
		check(replacement.command(staples_request,target).ok,"Reset staple protection to canonical absent field")
		check(replacement.command(collection_request,target).ok and not restored.ecology.husbandry.pens[b.id].has("collection_limits"),"Reset collection limit to absent field")
		check(replacement.command(request,target).ok and restored.ecology.husbandry.snapshot()==default_husbandry and restored.ecology.state_hash()==before_policy_hash,"Reset to geometric target restores exact legacy ecology state hash")


# Two actual copies from the same six constructed and populated plots. One
# available worker and one remaining stock unit: the preferred pen must
# receive both without retroactive reassignment or duplicate spending.
# Two actual owned cattle pens collect from the same inventory stock space.
# Create the extra admitted cattle only in this divergent fixture, keeping
# the original six-pen reference replay and biological state unchanged.
func _collection_limit_fixture(w,base:Dictionary,day:int,pasture_id:String,barn_id:String)->void:
	var branch:=_copy_state(w,base)
	var pasture:Dictionary=branch.owner.get_instance(pasture_id)
	var life=branch.life
	var admitted:=""
	for n in range(24000):
		var pt:Array=w.from_global_meters(16+32*((n*3739)%46870),16+32*((n*2903)%46871))
		var site:Dictionary=life.animal_discovery_site(pt[0],pt[1])
		if site.get("model")!="PAN-000026" or life.managed_receipts.has(site.receipt):continue
		var ids:Array=life.admit_managed(site.receipt,site.model,pasture.lat,pasture.lon,1,0,pasture)
		if ids.size()==1:admitted=ids[0];break
	check(not admitted.is_empty(),"Additional actual cattle capture admitted to a different compatible constructed pen")
	if admitted.is_empty():return
	check(_boundary(branch,day,128),"Both cattle pens receive actual rations before collection")
	var control:=_copy_state(w,branch);var capped:=_copy_state(w,branch)
	var resource:="cattle_manure"
	var existing:int=control.stock.available(resource)
	var limit:=existing+1
	var before:Dictionary=capped.stock.snapshot()
	for id in [pasture_id,barn_id]:
		check(capped.life.husbandry.set_collection_limit(capped.owner.get_instance(id),resource,limit),"Set actual compatible per-pen stock ceiling")
	check(capped.stock.snapshot()==before,"Policy does not modify current stock")
	check(_boundary(control,day+1,128) and _boundary(capped,day+1,7),"Both branches settle actual following collection day")
	var control_units:int=control.stock.available(resource)-existing
	var capped_units:int=capped.stock.available(resource)-existing
	check(control_units>=2 and capped_units==1,"Shared ceiling across two real pens credits only one unit, despite multiple eligible products")
	for id in [pasture_id,barn_id]:
		var a:Dictionary=control.life.husbandry.pens[id];var b:Dictionary=capped.life.husbandry.pens[id]
		check(a.rations==b.rations and a.keepers==b.keepers and a.forage==b.forage,"Collection cap changes no actual rations, keepers or grazing")
	check(control.life.entities==capped.life.entities and control.life.husbandry.assignments==capped.life.husbandry.assignments,"Collection cap changes no animal biology, IDs or ownership")
	check(capped.stock.audit().valid and capped.life.husbandry.validate_owners(capped.owner,capped.life,capped.stock.snapshot(),day+1),"Capped receipt history reconciles with actual stock")
	var replay:=_copy_state(w,capped)
	check(replay.life.husbandry.snapshot()==capped.life.husbandry.snapshot(),"Collection caps and paid history survive JSON restoration")
	for id in [pasture_id,barn_id]:
		check(replay.life.husbandry.set_collection_limit(replay.owner.get_instance(id),resource,0),"Zero explicitly pauses future collection")
	var paused_before:int=replay.stock.available(resource)
	check(_boundary(replay,day+2,128) and replay.stock.available(resource)==paused_before,"Zero cap blocks further actual goods but does not pause day")
	for id in [pasture_id,barn_id]:
		check(replay.life.husbandry.set_collection_limit(replay.owner.get_instance(id),resource,Managed.COLLECTION_UNLIMITED) and not replay.life.husbandry.pens[id].has("collection_limits"),"Removing limit canonicalizes optional policy")
	check(_boundary(replay,day+3,128) and replay.stock.available(resource)>paused_before,"Actual collection resumes after policy reset")
	print("LIVESTOCK_COLLECTION_LIMIT_EVIDENCE ",JSON.stringify({"resource":resource,"actual_start_stock":existing,"limit":limit,"unrestricted_day":control_units,"capped_day":capped_units,"after_paused_day":paused_before,"after_resumed_day":replay.stock.available(resource)}))

func _priority_fixture(w,base:Dictionary,day:int)->void:
	var control:=_copy_state(w,base);var edited:=_copy_state(w,base)
	var ids:Array=control.life.husbandry.pens.keys();ids.sort()
	var normal_id:String=ids[day%ids.size()]
	var high_id:String=ids[(day+1)%ids.size()]
	for fixture in [control,edited]:
		var stock=fixture.stock
		var amount:int=stock.available("river_freshwater")-1
		check(amount>0 and stock.reserve_inputs({"river_freshwater":amount},"fixture:priority-held-water"),"Actual scarce water reservation leaves one available unit")
		check(stock.available("river_freshwater")==1,"One available water unit, not a fabricated shortage")
	check(edited.life.husbandry.set_supply_priority(edited.owner.get_instance(high_id),2),"High priority set on different actual managed plot")
	check(edited.life.husbandry.set_supply_priority(edited.owner.get_instance(normal_id),0),"Previously first plot explicitly set low")
	for fixture in [control,edited]:
		check(_boundary(fixture,day,128,["keeper-1"]),"Actual scarcity provisioning under selected policy")
		check(fixture.stock.audit().valid and fixture.life.husbandry.validate_owners(fixture.owner,fixture.life,fixture.stock.snapshot(),day),"Scarcity state preserves actual stock and animal receipt owners")
		check(fixture.stock.available("river_freshwater")==0,"Precisely one remaining available water unit is consumed")
	var c:Dictionary=control.life.husbandry.pens
	var e:Dictionary=edited.life.husbandry.pens
	check(c[normal_id].keepers==["keeper-1"] and c[high_id].keepers.is_empty(),"Default rotated pen receives actual scarce worker")
	check(e[high_id].keepers==["keeper-1"] and e[normal_id].keepers.is_empty(),"High precedence changes real scarce worker allocation")
	var cr=control.life.husbandry.history[Managed._key(normal_id,day)]
	var er=edited.life.husbandry.history[Managed._key(high_id,day)]
	check(int(cr.inputs.get("river_freshwater",0))==1 and int(er.inputs.get("river_freshwater",0))==1,"Exactly one paid freshwater unit allocated to intended pen in each branch")
	check(control.life.entities.keys()==edited.life.entities.keys() and control.life.husbandry.assignments==edited.life.husbandry.assignments,"Scarce allocation changes neither lifetime IDs nor pen ownership")
	var before:Dictionary=edited.life.husbandry.snapshot()
	check(edited.life.husbandry.prepare(day,edited.life,edited.owner,edited.stock,["keeper-1"],"Neolithic") and edited.life.husbandry.snapshot()==before,"Same day cannot reallocate or charge twice")
	var replay:=_copy_state(w,edited)
	check(replay.life.husbandry.snapshot()==before,"Priority and actual shortage survive roundtrip")

# Do not create or manipulate condition values. Use two exact real states
# of the same managed herd after normal calendar advancement. Select an
# enclosure whose observed vulnerable animal is not its lowest stable ID.
func _triage_fixture(w,base:Dictionary,day:int)->void:
	var control:=_copy_state(w,base);var edited:=_copy_state(w,base)
	for fixture in [control,edited]:
		var life=fixture.life
		while int(life.tick)/Life.DAY_TICKS<day:life.advance_days(day,128)
		check(advance(fixture.owner,day,128,true),"Actual normal herd physiology and production reach next boundary")
	var life=control.life
	var selected:=""
	var first:="";var urgent:=""
	var pen_ids:Array=life.husbandry.pens.keys();pen_ids.sort()
	for id in pen_ids:
		var ids:Array=life.husbandry.members.get(id,{}).keys();ids.sort()
		if ids.size()<2:continue
		var ranked:=ids.duplicate()
		ranked.sort_custom(func(a,b):return Managed._triage_score(life.entities[a])>Managed._triage_score(life.entities[b]) if Managed._triage_score(life.entities[a])!=Managed._triage_score(life.entities[b]) else str(a)<str(b))
		if ranked[0]!=ids[0]:
			selected=id;first=ids[0];urgent=ranked[0];break
	check(not selected.is_empty(),"Seeded actual herd has unequal observed welfare needs")
	if selected.is_empty():return
	var ordinary:Dictionary=life.entities[first];var vulnerable:Dictionary=life.entities[urgent]
	check(Managed._triage_score(vulnerable)>Managed._triage_score(ordinary),"Selected actor has higher actual observed welfare urgency")
	for fixture in [control,edited]:
		var stock=fixture.stock
		var h=fixture.life.husbandry
		check(h.set_supply_priority(fixture.owner.get_instance(selected),2),"Both branches allocate this real pen first")
		check(stock.reserve_inputs({"river_freshwater":stock.available("river_freshwater")-1},"fixture:triage-held-water"),"Actual owned water held except one unit")
	check(edited.life.husbandry.set_welfare_triage(edited.owner.get_instance(selected),true),"Welfare triage enabled on real owned pen")
	for fixture in [control,edited]:
		check(fixture.life.husbandry.prepare(day,fixture.life,fixture.owner,fixture.stock,["keeper-1"],"Neolithic"),"Actual finite welfare allocation completes")
		check(fixture.stock.available("river_freshwater")==0 and fixture.stock.audit().valid and fixture.life.husbandry.validate_owners(fixture.owner,fixture.life,fixture.stock.snapshot(),day),"One stock unit and owner ledger conserved")
	var c:Dictionary=control.life.husbandry.pens[selected].rations
	var e:Dictionary=edited.life.husbandry.pens[selected].rations
	check(int(c[first].water_assigned)==1 and int(c[urgent].water_assigned)==0,"Original ID order receives scarce water")
	check(int(e[first].water_assigned)==0 and int(e[urgent].water_assigned)==1,"Real welfare ordering prioritizes vulnerable actor")
	check(control.life.entities==edited.life.entities and control.life.husbandry.assignments==edited.life.husbandry.assignments,"Allocation never modifies actor health or identity before consumption")
	var before:Dictionary=edited.life.husbandry.snapshot()
	var replay:=_copy_state(w,edited)
	check(replay.life.husbandry.snapshot()==before,"Welfare and actual scarce allocations survive JSON")
	for fixture in [control,edited,replay]:
		while int(fixture.life.tick)/Life.DAY_TICKS<day+1:fixture.life.advance_days(day+1,7 if fixture==replay else 128)
	check(edited.life.state_hash()==replay.life.state_hash(),"Actual welfare ration consumption deterministic across step budgets and restored state")
	check(int(edited.life.entities[urgent].thirst)<int(control.life.entities[urgent].thirst),"Actual allocated water reduces vulnerable animal thirst next day")

# One explicit animal goes first, independently of triage. The existing
# keeper/stock authority must still be present, and no direct health boost.
func _selected_care_fixture(w,base:Dictionary,day:int)->void:
	var control:=_copy_state(w,base);var chosen:=_copy_state(w,base);var unattended:=_copy_state(w,base)
	for fixture in [control,chosen,unattended]:
		while int(fixture.life.tick)/Life.DAY_TICKS<day:fixture.life.advance_days(day,128)
		check(advance(fixture.owner,day,128,true),"Actual selected animal daily boundary")
	var selected:="";var first:="";var target:=""
	for pen in control.life.husbandry.pens:
		var ids:Array=control.life.husbandry.members.get(pen,{}).keys();ids.sort()
		if ids.size()<2:continue
		selected=pen;first=ids[0];target=ids.back();break
	check(not selected.is_empty() and first!=target,"Actual two distinct members share the same pen")
	if selected.is_empty():return
	for fixture in [control,chosen,unattended]:
		var h=fixture.life.husbandry
		check(h.set_supply_priority(fixture.owner.get_instance(selected),2),"Same actual enclosure receives first stock allocation")
		check(fixture.stock.reserve_inputs({"river_freshwater":fixture.stock.available("river_freshwater")-1},"fixture:target-held-water"),"Hold owned water except exactly one unit")
	var selected_animal:Dictionary=chosen.life.entities[target]
	var record:Dictionary=chosen.owner.get_instance(selected)
	var h=chosen.life.husbandry
	var other_pen:String=h.pens.keys().filter(func(id):return id!=selected)[0]
	check(not h.set_care_target(chosen.owner.get_instance(other_pen),selected_animal,true) and not h.set_care_target(record,{},true) and not h.set_care_target(record,selected_animal,1),"Reject wrong pen, absent actor and nonboolean target preference")
	var before_stock:Dictionary=chosen.stock.snapshot()
	check(h.set_care_target(record,selected_animal,true) and chosen.stock.snapshot()==before_stock and chosen.life.entities==control.life.entities,"Selected living animal preference never spends stock or alters physiology immediately")
	check(unattended.life.husbandry.set_care_target(unattended.owner.get_instance(selected),unattended.life.entities[target],true),"Same target in no-willing-worker scenario")
	for fixture in [control,chosen,unattended]:
		var workers:Array=[] if fixture==unattended else ["keeper-1"]
		check(fixture.life.husbandry.prepare(day,fixture.life,fixture.owner,fixture.stock,workers,"Neolithic"),"Actual finite day preparation")
		check(fixture.stock.audit().valid and fixture.life.husbandry.validate_owners(fixture.owner,fixture.life,fixture.stock.snapshot(),day),"All actual supply receipts reconcile")
	var c:Dictionary=control.life.husbandry.pens[selected].rations
	var r:Dictionary=chosen.life.husbandry.pens[selected].rations
	var u:Dictionary=unattended.life.husbandry.pens[selected].rations
	check(c[first].water_assigned==1 and c[target].water_assigned==0 and r[first].water_assigned==0 and r[target].water_assigned==1,"Exactly one available water unit goes first to selected animal rather than ordinary stable actor order")
	check(chosen.life.husbandry.pens[selected].keepers==["keeper-1"] and unattended.life.husbandry.pens[selected].keepers.is_empty() and u[target].water_assigned==0 and unattended.stock.available("river_freshwater")==1,"No willing worker means no stock delivery or phantom ration")
	var replay:=_copy_state(w,chosen)
	check(replay.life.husbandry.care_target(selected)==target and replay.life.husbandry.snapshot()==h.snapshot(),"Exact selected animal and ration policy restored")
	for invalid in ["unknown",control.life.husbandry.members[other_pen].keys()[0],""]:
		var corrupted:Dictionary=_json(chosen.life.snapshot());corrupted.managed_livestock.pens[selected].care_target=invalid
		var next:=Life.new();check(next.initialize(w,Plants.new(w.world_seed),null,false) and not next.restore(corrupted),"Reject forged/cross-pen/empty care target")
	for fixture in [chosen,control,replay]:
		while int(fixture.life.tick)/Life.DAY_TICKS<day+1:fixture.life.advance_days(day+1,7 if fixture==replay else 128)
	check(chosen.life.state_hash()==replay.life.state_hash() and int(chosen.life.entities[target].thirst)<int(control.life.entities[target].thirst),"Target consumed actual ration and reduced thirst; restored work-budget replay exact")
	# Actual owner kill method clears pending preference and leaves all
	# historical supply/identity records unchanged; no player kill action.
	var before:Dictionary=h.history.duplicate(true)
	chosen.life._kill(chosen.life.entities[target],"fixture mortality")
	check(h.care_target(selected).is_empty() and not chosen.life.entities[target].alive and h.history==before and not h.set_care_target(record,chosen.life.entities[target],true),"Actual death clears preference, rejects deceased target and preserves supply history")
	print("LIVESTOCK_SELECTED_CARE_EVIDENCE ",JSON.stringify({"day":day,"pen":selected,"selected":target,"ordinary":first,"paid_water":int(r[target].water_assigned),"thirst_after":chosen.life.entities[target].thirst,"control_thirst":control.life.entities[target].thirst,"keeper":"keeper-1","scope":"actual seeded herd and finite ration; no medical efficacy claim"}))

# Exact selected-pen stock check against finite ordinary stock. The
# preparation shares its actor-ration calculation; the check is not a
# reservation or an extra day's simulation.
func _supply_check_fixture(w,base:Dictionary,day:int)->void:
	var state:=_copy_state(w,base);var h=state.life.husbandry
	var pen: String=""
	for id in h.pens:
		if h.count(id)>=2:pen=id;break
	check(not pen.is_empty(),"Actual populated multi-animal pen for supply check")
	if pen.is_empty():return
	var record:Dictionary=state.owner.get_instance(pen)
	check(h.set_supply_priority(record,2),"Selected actual pen receives first subsequent allocation")
	var water:int=state.stock.available("river_freshwater")
	check(water>1 and state.stock.reserve_inputs({"river_freshwater":water-1},"fixture:next-supply-check"),"Finite actual unreserved water reduced to one unit")
	var before:Dictionary=state.stock.snapshot()
	var before_hash:String=state.life.state_hash()
	var ready:Dictionary=h.supply_check(record,state.life,state.owner,state.stock,"Neolithic",day,["keeper-1","keeper-1"])
	check(ready.ok and ready.animals==h.count(pen) and ready.eligible_keepers==1 and ready.keeper_need==1 and ready.animals_served==h.count(pen),"Exact actual pen needs and deduplicated named candidates")
	check(ready.water_from_stock==1 and ready.water_short==ready.water_need-1 and ready.inputs.get("river_freshwater")==1,"Real one-unit free water and exact unmet requirement; held stock unavailable")
	check(ready.food_from_forage+ready.food_from_stock+ready.food_short==ready.food_need and ready.food_from_forage<=h.pens[pen].forage,"Existing finite forage and stored food contribution reconcile")
	var no_workers:Dictionary=h.supply_check(record,state.life,state.owner,state.stock,"Neolithic",day,[])
	check(no_workers.ok and no_workers.animals_served==0 and no_workers.water_from_stock==0 and no_workers.food_from_stock==0 and no_workers.food_from_forage==ready.food_from_forage,"No actual eligible worker means no stored supply delivery, remaining local grazing only")
	check(state.stock.snapshot()==before and state.life.state_hash()==before_hash,"Repeated supply checks never mutate current rations, identities, stock or history")
	check(not h.supply_check(record,state.life,state.owner,state.stock,"Neolithic",day+1,[]).ok and not h.supply_check({},state.life,state.owner,state.stock,"Neolithic",day,[]).ok,"Reject unknown pen and unavailable future boundary")
	check(_boundary(state,day+1,128,["keeper-1"]),"Next actual prepared ration uses same finite stock and real keeper")
	var assigned:int=0
	for r in h.pens[pen].rations.values():assigned+=int(r.water_assigned)
	check(assigned==ready.water_from_stock and h.history["%s:%d"%[pen,day+1]].inputs.get("river_freshwater")==1 and state.stock.available("river_freshwater")==0 and state.stock.audit().valid,"Actual following preparation debits exactly reviewed water; complete owner ledger conserved")
	print("LIVESTOCK_SUPPLY_CHECK_EVIDENCE ",JSON.stringify({"pen":pen,"day":day,"water_need":ready.water_need,"free_water":ready.water_from_stock,"water_short":ready.water_short,"food_need":ready.food_need,"food_from_stock":ready.food_from_stock,"forage":ready.food_from_forage,"real_next_water":assigned,"no_worker_water":no_workers.water_from_stock,"state_sha256":before_hash}))

# Identical actual six-pen branches, same available workers and finite
# stored feed. Merely opting out of staple fallback preserves barley
# without producing free rations when dedicated fodder runs low.
func _staples_fixture(w,base:Dictionary,day:int)->void:
	var normal:=_copy_state(w,base);var protected:=_copy_state(w,base)
	for fixture in [normal,protected]:
		check(fixture.stock.credit_external("duckweed_biomass",1,"fixture:staple-protection-fodder"),"Explicit finite fixture-owned dedicated fodder unit")
	for id in protected.life.husbandry.pens.keys():
		check(protected.life.husbandry.set_protect_staples(protected.owner.get_instance(id),true),"Enable protection for real completed managed pen")
	var before_barley:int=protected.stock.available("barley")
	for fixture in [normal,protected]:
		check(_boundary(fixture,day,128),"Actual daily provisioning under plant-feed policy")
		check(fixture.stock.available("duckweed_biomass")==0 and fixture.stock.audit().valid and fixture.life.husbandry.validate_owners(fixture.owner,fixture.life,fixture.stock.snapshot(),day),"Real dedicated fodder unit debited exactly once with owner checks")
	check(normal.stock.available("barley")<before_barley and protected.stock.available("barley")==before_barley,"Protection keeps shared barley in actual settlement stock instead of consuming fallback")
	var witness:=""
	var normal_paid:=0;var protected_paid:=0
	for pen in normal.life.husbandry.pens:
		var normal_row:Dictionary=normal.life.husbandry.history.get(Managed._key(pen,day),{})
		var protected_row:Dictionary=protected.life.husbandry.history.get(Managed._key(pen,day),{})
		normal_paid+=int(normal_row.get("inputs",{}).get("barley",0))
		protected_paid+=int(protected_row.get("inputs",{}).get("barley",0))
		if not protected_row.is_empty():
			var view:Dictionary=protected.life.husbandry.view(protected.owner.get_instance(pen),protected.life)
			check(view.last_supply==protected_row.inputs and view.protect_staples,"Displayed paid supply breakdown matches authoritative history")
		for id in normal.life.husbandry.pens[pen].rations:
			var a:Dictionary=normal.life.husbandry.pens[pen].rations[id]
			var b:Dictionary=protected.life.husbandry.pens[pen].rations[id]
			if int(a.food_assigned)>int(b.food_assigned):witness=id
	check(normal_paid==before_barley-normal.stock.available("barley") and protected_paid==0,"Actual stock savings agree with dated supply receipts")
	check(not witness.is_empty() and normal.life.entities==protected.life.entities and normal.life.husbandry.assignments==protected.life.husbandry.assignments,"No free feed or identity changes; a real animal receives fewer feed units")
	if not witness.is_empty():
		var animal:Dictionary=protected.life.entities[witness]
		var readiness:Dictionary=protected.life.husbandry.production_readiness(animal,protected.life,protected.owner,protected.stock,"Neolithic",day)
		check(readiness.ration_recorded and not readiness.ration_ready,"Actual short feed assignment visible as incomplete production support")
	var replay:=_copy_state(w,protected)
	for fixture in [normal,protected,replay]:
		while int(fixture.life.tick)/Life.DAY_TICKS<day+1:fixture.life.advance_days(day+1,7 if fixture==replay else 128)
	check(protected.life.state_hash()==replay.life.state_hash(),"Protected supply and ration consumption replay exactly across step budgets")
	if not witness.is_empty():check(int(protected.life.entities[witness].hunger)>int(normal.life.entities[witness].hunger),"Lack of dedicated fodder raises actual hunger, not a free replacement")
	var after:Dictionary=protected.life.husbandry.snapshot()
	check(replay.life.husbandry.snapshot()==after,"Saved supply history and future protection unchanged after deterministic consumption")
	if not witness.is_empty():
		print("LIVESTOCK_STAPLE_PROTECTION_EVIDENCE ",JSON.stringify({"day":day,"pens":protected.life.husbandry.pens.size(),"barley_before":before_barley,"normal_barley":normal.stock.available("barley"),"protected_barley":protected.stock.available("barley"),"normal_paid":normal_paid,"protected_paid":protected_paid,"dedicated_fodder_units":1,"actor":witness,"normal_hunger":normal.life.entities[witness].hunger,"protected_hunger":protected.life.entities[witness].hunger,"state_sha256":protected.life.state_hash()}))

func _keeper_fixture(w,base:Dictionary,day:int)->void:
	# Separate named-settlement owner is a real normal camp. Reuse the six
	# actual construction/capture populations only as explicit test context.
	var session:=Session.new()
	check(session.configure(w),"Named keeper fixture ordinary settlement setup")
	var point:Array=[]
	for z in [50000,150000,250000,350000,450000]:
		for x in [50000,150000,250000,350000,450000]:
			var p:Array=w.from_global_meters(x,z)
			if Session.Camp.site(w,p[0],p[1]).is_empty():point=p;break
		if not point.is_empty():break
	check(not point.is_empty() and session.found_camp(point[0],point[1]),"Found actual 30 citizens for keeper eligibility")
	if point.is_empty() or session.survival==null:return
	var people=session.survival
	var workers:Array=people.idle_search_ids(day,[])
	check(workers.size()>=3,"Actual adult ready/willing keeper identities")
	if workers.size()<3:return
	var preferred:String=workers.back();var generic:String=workers.front()
	var branch:=_copy_state(w,base)
	var h=branch.life.husbandry
	var ids:Array=h.pens.keys();ids.sort()
	var first:String=ids[day%ids.size()];var chosen:String=ids[(day+1)%ids.size()]
	var target:Dictionary=branch.owner.get_instance(chosen)
	check(h.set_preferred_keeper(target,preferred),"Assign actual eligible named keeper preference to completed pen")
	check(not h.set_preferred_keeper(branch.owner.get_instance(first),preferred),"Reject preferred citizen duplication across two actual pens")
	check(_boundary(branch,day,128,[generic,preferred]),"Actual named keeper shift and finite rations")
	check(h.pens[chosen].keepers==[preferred] and h.pens[first].keepers==[generic],"Named keeper reserved for chosen pen; generic worker follows original ordering")
	check(h.validate_owners(branch.owner,branch.life,branch.stock.snapshot(),day,people),"Preferred and active workers cross-check genuine resident identity and adulthood")
	var replay:=_copy_state(w,branch,people)
	check(replay.life.husbandry.snapshot()==h.snapshot(),"Actual named keeper and daily supplies survive JSON")
	var invalid:Dictionary=branch.life.snapshot();invalid.managed_livestock.pens[first].preferred_keeper=preferred
	var life_invalid:=Life.new();life_invalid.initialize(w,Plants.new(w.world_seed),null,false)
	check(not life_invalid.restore(_json(invalid)),"Save rejects same preferred keeper for multiple pens")
	invalid=branch.life.snapshot();invalid.managed_livestock.pens[chosen].preferred_keeper="forged-keeper"
	check(life_invalid.restore(_json(invalid)) and not life_invalid.husbandry.validate_owners(branch.owner,life_invalid,branch.stock.snapshot(),day,people),"Component cannot validate forged identity against real resident owner")
	# Test refusal/death as explicit controlled state in actual survival
	# owner; the scheduler receives the same genuine idle-worker filter.
	people.states[preferred].withholding=true
	var after_refusal:Array=people.idle_search_ids(day+1,[])
	check(preferred not in after_refusal,"Actual citizen refusing work is excluded before livestock scheduler")
	check(h.set_supply_priority(target,2),"Preferred plot receives first remaining generic chance")
	check(_boundary(branch,day+1,128,[generic] if generic in after_refusal else []),"Refused preference falls back without forced labor")
	check(preferred not in h.pens[chosen].keepers and h.pens[chosen].keepers==[generic],"Fallback actual eligible worker, never refusing keeper")
	people.states[preferred].withholding=false;people.states[preferred].death_day=day+1
	var after_death:Array=people.idle_search_ids(day+2,[])
	check(preferred not in after_death,"Deceased identity excluded by actual resident owner")
	check(_boundary(branch,day+2,128,[generic] if generic in after_death else []),"Death preference falls back without resurrecting a worker")
	check(h.pens[chosen].keepers==[generic] and h.preferred_keeper(chosen)==preferred and h.validate_owners(branch.owner,branch.life,branch.stock.snapshot(),day+2,people),"Deceased former adult preference retained as history; no assigned shift")
	check(h.set_preferred_keeper(target,"") and not h.pens[chosen].has("preferred_keeper"),"Clear preference canonically without rewriting history")
	session.close_site_clearance()

func _keeper_full_session()->void:
	# Authentic ordinary historical save already reached Copper Age with
	# earned research and living citizens. No synthetic material grant.
	var source:="res://tests/fixtures/city_legacy/schema1_research.json"
	var read:=Session._read_verified_payload(source)
	check(read.code=="payload","Actual historical normal-settlement checksum")
	if read.code!="payload":return
	var data:Dictionary=read.data;var seed:=int(str(data.world_seed))
	var roster=preload("res://game/scripts/v1_roster_policy.gd")
	var world_script=preload("res://planet_world.gd")
	var w:=Virtual.new()
	var fauna:int=roster.revision_for_saved_digest(data.ecology.get("v1_fauna_roster_sha256"))
	var flora:int=world_script.saved_flora_revision(data,seed)
	check(w.configure_virtual(seed,Coordinates.SIDE_M,fauna,flora),"Exact historical ordinary world")
	var s:=Session.new();check(s.configure(w),"Ordinary keeper integration session")
	var loaded:Dictionary=s.restore_file(source)
	check(not loaded.is_empty() and s.survival!=null,"Actual normal historical session restores full resident authority")
	if loaded.is_empty():return
	var life=loaded.ecology
	s.set_site_async_generation(false)
	var day:int=s.construction.current_day()
	var gate:String=s.research.gates.get(Plot.PASTURE,"")
	if not gate.is_empty() and not s.research.purchased.has(gate):
		var researched:Dictionary=s.command({"api":1,"action":"research_unlock","research_id":gate},day)
		check(researched.ok,"Actual previously earned points unlock pasture family "+str(researched))
		if not researched.ok:return
	# Gather real reed fiber from existing resource route. Bounded QA scan
	# over river neighbourhoods, not a player grant or simulated material.
	var phase:=float(posmod(seed,1000003))*TAU/1000003.0
	var view=w.render_snapshot();var seen:Dictionary={}
	for z in range(800000,1400000,5000):
		if s.production.available("common_reed_fiber")>=10:break
		for i in range(5):
			if s.production.available("common_reed_fiber")>=10:break
			var bank:float=(i+.5)*float(w.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			var dry:Array=w.from_global_meters(bank+100,z)
			view.set_anchor(dry[0],dry[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in view.natural_instances(Vector2i(x,zz),180+day):
						if item.asset!="PLT-000171" or seen.has(item.id):continue
						seen[item.id]=true
						var r:Dictionary=s.gather_selected_loose(life,item,"common_reed_fiber",item.lat,item.lon)
						if r.ok and s.production.available("common_reed_fiber")>=10:break
	check(s.production.available("common_reed_fiber")>=10,"Actual gathered finite reed for normal pen")
	if s.production.available("common_reed_fiber")<10:return
	var site:Array=[]
	for radius in [25,40,55,70,85,100,150]:
		for i in 16:
			var a:=i*TAU/16.0
			var p:Array=w.geodesic(s.camp.point[0],s.camp.point[1],radius*cos(a),radius*sin(a))
			if s.construction.assess(Plot.PASTURE,p[0],p[1],day,s.current_techs(),s.current_era(),0,"standard",10,10).ok:site=p;break
		if not site.is_empty():break
	check(not site.is_empty(),"Actual valid owned pasture site in ordinary world")
	if site.is_empty():return
	var placement:Dictionary=s.command({"api":1,"action":"place","definition_id":Plot.PASTURE,"lat":site[0],"lon":site[1],"plot_width":10,"plot_depth":10,"accept_conditional":true},day)
	check(placement.ok,"Actual normal pasture placement command "+str(placement.get("reason","")))
	if not placement.ok:return
	var pen:String=placement.instance.id
	check(s.command({"api":1,"action":"set_crew","instance_id":pen,"workers":12},day).ok,"Request actual named builders")
	for attempt in range(4):
		day+=1
		while int(life.tick)/Life.DAY_TICKS<day:life.advance_days(day,128)
		for n in range(300):
			if s.synchronized(day):break
			var result:Dictionary=s.advance(day,128)
			if not result.ok:check(false,"Real normal pasture construction calendar "+str(result));return
		if s.construction.structurally_ready(pen):break
	check(s.synchronized(day) and s.construction.structurally_ready(pen),"Actual paid construction with named residents and calendar")
	if not s.construction.structurally_ready(pen):return
	var record:Dictionary=s.construction.get_instance(pen)
	var discovered:Dictionary={}
	for n in range(24000):
		var p:Array=w.from_global_meters(16+32*((n*3739)%46870),16+32*((n*2903)%46871))
		var found:Dictionary=life.animal_discovery_site(p[0],p[1])
		if not found.is_empty() and Plot.supports_species(Plot.PASTURE,life.profiles[found.model].species_key):discovered=found;break
	check(not discovered.is_empty(),"Real seeded eligible capture source")
	if discovered.is_empty():return
	# Explicit test adapter admission from exact seeded source to the real
	# completed pen (the existing escort test separately covers delivery).
	check(life.admit_managed(discovered.receipt,discovered.model,record.lat,record.lon,1,0,record).size()==1,"Real seeded managed identity admitted to normal construction owner")
	check(life.husbandry.prepare(day,life,s.construction,s.production,[],s.current_era()),"First calendar boundary without allocating any claimed worker")
	check(s.synchronized(day),"Normal session authoritative command boundary")
	var options:Dictionary=s.livestock_keeper_options(pen)
	check(options.get("options",[]).size()>=3 and options.options.size()<=34,"Bounded actual eligible named keeper options")
	if options.get("options",[]).size()<3:return
	var chosen:String=options.options.back().id
	var request:={"api":1,"action":"set_livestock_preferred_keeper","instance_id":pen,"keeper_id":chosen}
	var hash_before:String=life.state_hash();var stock_before:Dictionary=s.production.snapshot()
	for invalid in [42,null,"not-a-citizen"]:
		var bad:=request.duplicate(true);bad.keeper_id=invalid
		check(not s.command(bad,day).ok,"Reject invalid keeper command "+str(invalid))
	check(not s.command(request,day+1).ok and life.state_hash()==hash_before,"Reject future-day keeper command without state change")
	# Actual Projects mobile touch and authority; no direct signal dispatch.
	root.size=Vector2i(640,320)
	var panel=PanelScript.new();root.add_child(panel);panel.position=Vector2(20,20);panel.size=Vector2(600,750)
	check(panel.bind(s.construction,s.production,func():return s.context(record.lat,record.lon),func(cmd):return s.command(cmd,day)) and panel.select_building_instance(pen),"Bind actual normal keeper Projects UI")
	panel.bind_livestock_keeper_options(s.livestock_keeper_options)
	panel.bind_livestock_supply_check(s.livestock_supply_check)
	panel._switch_tab(1);panel.set_mobile_touch_style(120,32)
	for n in range(5):await process_frame
	check(panel._livestock_keeper_box.is_visible_in_tree() and panel._livestock_keeper_rows.size()==options.options.size(),"Actual bounded named options shown")
	panel._livestock_keeper_picker.select(options.options.size()-1);panel.refresh()
	check(panel._livestock_keeper_rows[panel._livestock_keeper_picker.selected].id==chosen,"Live refresh retains unapplied named preference")
	panel._tab_scroll.ensure_control_visible(panel._livestock_keeper_apply)
	for n in range(8):await process_frame
	var button:=panel._livestock_keeper_apply as Button
	var px:=Geometry.point(button,button.size*.5)
	check(button.size.y*Geometry.window_from_local(button).y.length()>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).has_point(px),"Named keeper applies via physical mobile touch target")
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.position=px;event.global_position=px;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed;root.push_input(event,false)
	for n in range(4):await process_frame
	check(panel.shown_state().ok and life.husbandry.preferred_keeper(pen)==chosen and panel._work_label.text.contains(str(options.options.back().name)),"Actual player preference command and named display")
	check(s.production.snapshot()==stock_before,"Preferred worker policy does not spend or reserve supplies prematurely")
	var checked:Dictionary=s.livestock_supply_check(pen)
	check(checked.ok and checked.animals==1 and checked.eligible_keepers==mini(32,s._idle_searchers(day+1,[]).size()),"Actual normal session supply reader uses current willing adult owner without promising workers")
	check(not s.livestock_supply_check("forged-pen").ok,"Normal session rejects unavailable pen")
	panel._tab_scroll.ensure_control_visible(panel._livestock_supply_button)
	for n in 8:await process_frame
	var supply_button:Button=panel._livestock_supply_button
	var supply_point:=Geometry.point(supply_button,supply_button.size*.5)
	check(supply_button.is_visible_in_tree() and not supply_button.disabled and supply_button.size.y*Geometry.window_from_local(supply_button).y.length()>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).has_point(supply_point),"Actual visible mobile supply button is touch-sized")
	var before_supply:String=life.state_hash()
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.position=supply_point;event.global_position=supply_point;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed;root.push_input(event,false)
	for n in 4:await process_frame
	check(panel._livestock_supply_info.visible and panel._livestock_supply_check==checked and panel._livestock_supply_info.text.contains("Water (game units): %d needed"%checked.water_need) and panel._livestock_supply_info.text.contains("not a reservation") and panel._livestock_supply_info.text.contains("already prepared"),"Physical player supply check displays actual requirements and unpaid future caveat")
	check(life.state_hash()==before_supply and s.production.snapshot()==stock_before,"Actual UI supply check changes neither stock nor animal authority")
	# Explicit presentation-only stale stock receipt, not a fake resource change.
	panel._livestock_supply_check.stock_revision-=1;panel.refresh()
	check(not panel._livestock_supply_info.visible and panel._livestock_supply_check.is_empty(),"Refresh hides a stale stock-revision estimate")
	panel.queue_free();await process_frame
	var save:Dictionary=s.snapshot(life)
	var xy:Array=w.global_meters(s.camp.point[0],s.camp.point[1]);var ledger=Regions.new();ledger.configure(w.world_seed)
	var region:=Coordinates.region(xy[0],xy[1]);ledger.register_region(region,s.survival.living_count());ledger.claim_active(region);ledger.advance_to(day)
	save.view={"lat":s.camp.point[0],"lon":s.camp.point[1],"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(xy[0],xy[1],w.side_length_m),"virtual_region_state":ledger.snapshot()}
	var replacement:=Session.new();check(replacement.configure(w),"Ordinary combined replacement session")
	var restored:Dictionary=replacement.load_snapshot(_json(save))
	check(not restored.is_empty() and restored.ecology.husbandry.preferred_keeper(pen)==chosen,"Full ordinary save validates exact real preferred citizen")
	if restored.is_empty():return
	var bad:Dictionary=_json(save);bad.ecology.managed_livestock.pens[pen].preferred_keeper="forged"
	check(replacement.load_snapshot(bad).is_empty(),"Full normal validator rejects forged preferred identity")
	var next:=day+1
	while int(restored.ecology.tick)/Life.DAY_TICKS<next:restored.ecology.advance_days(next,128)
	for n in range(300):
		if replacement.synchronized(next):break
		var result:Dictionary=replacement.advance(next,128)
		if not result.ok:check(false,"Actual normal named keeper day "+str(result));return
	var actual:Array=restored.ecology.husbandry.pens[pen].keepers
	check(replacement.synchronized(next) and chosen in actual and replacement.production.audit().valid,"Actual ordinary scheduler assigns named willing preference with finite stock")
	check(chosen not in replacement.careers.occupied_work_ids(next) and not replacement.careers.view().actual_shifts.has(chosen),"Named keeper was not simultaneously assigned an existing profession work shift")
	var next_save:Dictionary=replacement.snapshot(restored.ecology)
	ledger.advance_to(next);ledger.record_active_mortality(region,replacement.survival.living_count())
	next_save.view=save.view.duplicate(true);next_save.view.virtual_region_state=ledger.snapshot()
	var next_hash:String=restored.ecology.state_hash()
	var next_loaded:Dictionary=replacement.load_snapshot(_json(next_save))
	check(not next_loaded.is_empty() and next_loaded.ecology.husbandry.pens[pen].keepers==actual and next_loaded.ecology.state_hash()==next_hash,"Completed real named shift and policy also restore exactly through combined owner validation")
	if next_loaded.is_empty():return
	var replay:Dictionary=replacement.load_snapshot(_json(save))
	check(not replay.is_empty(),"Restore pre-assignment checkpoint for independent work-budget replay")
	if replay.is_empty():return
	while int(replay.ecology.tick)/Life.DAY_TICKS<next:replay.ecology.advance_days(next,1)
	for n in range(3000):
		if replacement.synchronized(next):break
		var result:Dictionary=replacement.advance(next,1)
		if not result.ok:check(false,"Actual one-unit keeper replay "+str(result));return
	check(replacement.synchronized(next) and replay.ecology.state_hash()==next_hash and _json(replacement.production.snapshot())==_json(next_save.production),"Real ordinary named shift, supplies and ecology replay identically at one-unit budget")
	# Real selected animal and completed named keeper day in an ordinary
	# session. Dispatch method is the exact one invoked on animal ray taps.
	var actor_id:String=replay.ecology.husbandry.members[pen].keys()[0]
	var actor:Dictionary=replay.ecology.entities[actor_id]
	var ration:Dictionary=replay.ecology.husbandry.pens[pen].rations[actor_id]
	var before_inspect:Dictionary=replacement.production.snapshot()
	var scene:=Preview.new();var local:=LivingView.new()
	scene.world=w;scene.workshop=replacement;scene.living=local
	local.world=w;local.ecology=replay.ecology;local.plants=replay.ecology.plants;local.ready_for_life=true
	var care:Dictionary=scene._selected_managed_livestock_observed(actor_id)
	check(care.get("Managed enclosure","")==str(replacement.construction.definition(record.definition_id).name)+" · "+pen and care.get("Managed life stage","")==str(actor.life_stage).capitalize(),"Actual selected managed record shows exact pen and life stage")
	check(care.get("Care ledger","")=="Last prepared day %d, for game day %d"%[next,next+1],"Care label distinguishes preparation day from applicable day")
	check(care.get("Assigned food (game units)","")=="%d / %d needed · %d remaining · %d local forage"%[int(ration.food_assigned),int(ration.food_need),int(ration.food_left),int(ration.grazed)] and care.get("Assigned water (game units)","")=="%d / %d needed · %d remaining"%[int(ration.water_assigned),int(ration.water_need),int(ration.water_left)],"Individual displayed ration equals exact selected owner row, not aggregate")
	var keeper_name:String=replacement.survival.resident_profile(chosen).display_name
	check(care.get("Last allocated pen shift","").contains(keeper_name) and care.get("Last allocated pen shift","").contains("pen-wide"),"Actual named shift visible without falsely assigning individual caretaker")
	check(care.has("Production readiness (not a forecast)") and care.get("Production support","").contains("Next shift and biology may change") and care.get("Last matching pen products","").contains("not individual credits"),"Selected card separates current readiness, real support and actual pen-only product receipts")

	check(scene._selected_managed_livestock_observed("W:unowned-absent").is_empty(),"Absent/wild actor does not obtain managed status")
	local.focus_job=Thread.new()
	var blocked:=scene._selected_managed_livestock_observed(actor_id)
	check(blocked.has("Care details") and not blocked.has("Managed enclosure"),"Unsafe focus window does not read mutable owner details")
	local.focus_job=null
	var profiles:=Profiles.new(replacement.catalog)
	var profile:Dictionary=profiles.inspect(actor.model_id,actor_id,care)
	var animal_panel:=AnimalProfilePanel.new();root.add_child(animal_panel)
	check(animal_panel.open_profile(profile) and animal_panel.body.scroll_active and animal_panel.body.text.begins_with("Managed enclosure"),"Actual scrollable asset card places actionable care before catalog description")
	check(animal_panel.body.text.count("Assigned food (game units)")==1 and animal_panel.body.text.contains(keeper_name),"No duplicate care section or accidental name loss")
	check(animal_panel.body.text.count("Production readiness (not a forecast)")==1 and animal_panel.body.text.find("Production readiness")<animal_panel.body.text.find("Category"),"Actual readiness placed once before static catalog on scroll card")
	check(replay.ecology.state_hash()==next_hash and replacement.production.snapshot()==before_inspect,"Inspection, busy denial and actual profile rendering are read-only")
	scene.profile_panel=animal_panel;scene.selected_natural_id=actor_id
	check(care.get("Care priority eligible",false) and not care.get("Care priority active",true) and scene._gather_actions(profile).any(func(action):return action.kind=="managed_priority"),"Actual managed individual card exposes ration-priority action")
	check(animal_panel.open_profile(profile,scene._gather_actions(profile),scene._queue_selected_gather),"Actual selected-animal UI sends queued care action")
	await process_frame
	var care_button:Button=animal_panel.action_bar.get_child(0)
	var touch:=Geometry.point(care_button,care_button.size*0.5)
	check(care_button.text.contains("ration priority") and care_button.custom_minimum_size.y>=48 and Rect2(Vector2.ZERO,Vector2(root.size)).has_point(touch),"Actual selected animal care action has a visible touch-sized button")
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=pressed;event.position=touch;event.global_position=touch;root.push_input(event,false)
	await process_frame
	check(scene.pending_gather.get("kind")=="managed_priority" and scene.pending_gather.get("item",{}).get("id")==actor_id and scene.pending_gather.get("item",{}).get("enabled")==true,"Actual physical card button queues exact selected target, not an anonymous herd")
	var selected_request:Dictionary=scene.pending_gather
	scene.pending_gather={}
	if not selected_request.is_empty():
		var request_result:Dictionary=scene._selected_livestock_priority_request(str(selected_request.item.id),bool(selected_request.item.enabled),next)
		check(request_result.ok and replay.ecology.husbandry.care_target(pen)==actor_id and replacement.production.snapshot()==before_inspect,"Exact queued production dispatcher requests already-owned animal's future care with no immediate debit")
		animal_panel.update_action_observed(scene._selected_managed_livestock_observed(actor_id))
		check(animal_panel.body.text.contains("First claim on future ordinary pen rations"),"Acknowledged UI reflects actual target, not guaranteed treatment")
		check(not scene._selected_livestock_priority_request("W:unowned-absent",true,next).ok and not scene._selected_livestock_priority_request(actor_id,true,next+1).ok,"Unified real command rejects unavailable and unsettled target")
		var care_save:Dictionary=replacement.snapshot(replay.ecology)
		care_save.view=next_save.view.duplicate(true)
		var target_restored:=Session.new();check(target_restored.configure(w),"Independent save restore setup for selected animal")
		var managed_loaded:Dictionary=target_restored.load_snapshot(_json(care_save))
		check(not managed_loaded.is_empty() and managed_loaded.ecology.husbandry.care_target(pen)==actor_id,"Complete combined session save restores requested individual")
		target_restored.close_site_clearance()
		check(scene._selected_livestock_priority_request(actor_id,false,next).ok and replay.ecology.husbandry.care_target(pen).is_empty() and replay.ecology.state_hash()==next_hash,"Clear selected target, canonical former schema/hash preserved")
	scene.profile_panel=null;animal_panel.queue_free();await process_frame
	scene.living=null;local.free();scene.free()
	print("LIVESTOCK_KEEPER_SESSION_EVIDENCE ",JSON.stringify({"day":next,"pen":pen,"preferred":chosen,"actual":actual,"population":replacement.survival.living_count(),"stock_valid":replacement.production.audit().valid,"state_sha256":next_hash}))
	s.close_site_clearance();replacement.close_site_clearance()

func _ledger_limit_fixtures(w,base:Dictionary,day:int)->void:
	var blocked:=_copy_state(w,base)
	var life=blocked.life;var stock=blocked.stock;var owner=blocked.owner
	while int(life.tick)/Life.DAY_TICKS<day:life.advance_days(day,128)
	check(advance(owner,day,128,true),"Actual next construction/stock boundary before livestock cap preflight")
	var ledger:Dictionary=stock.economy_index_snapshot()
	var needed:int=stock.MAX_RECEIPTS-ledger.external.size()-ledger.reservations.size()
	var filled:=0
	for n in needed:
		if not stock.credit_external("oak_branch",1,"fixture:livestock-receipt-cap:"+str(n)):break
		filled+=1
	check(filled==needed,"Real production receipt capacity filled by isolated fixture")

	var diagnostic:=Session.new(true)
	diagnostic.production=stock
	diagnostic.gathering=Session.Gather.new(life,stock)
	var before_report:Dictionary=diagnostic.ledger_capacity_report()
	check(before_report.owners.production_receipts.remaining==0 and before_report.owners.production_receipts.status=="full" and "production_receipts" in before_report.warnings,"Bounded diagnostics expose real full production receipt ledger")
	check(before_report.owners.production_jobs.used==ledger.jobs.size() and before_report.owners.production_active_jobs.used==stock.active_jobs().size(),"Diagnostic job counts match real existing jobs")
	check(Session._ledger_headroom(89,100).status=="ok" and Session._ledger_headroom(90,100).status=="warning" and Session._ledger_headroom(100,100).status=="full","Diagnostic warns at exact 90-percent threshold")
	var before_pens:Dictionary=life.husbandry.pens.duplicate(true)
	var before_inventory:Dictionary=stock.inventory_snapshot()
	check(not stock.credit_external("oak_branch",1,"fixture:over-receipt-cap") and stock.last_error.contains("receipt limit"),"Global external credit reports receipt exhaustion, not duplicate ID")
	check(stock.available("oak_branch")>0 and not stock.reserve_inputs({"oak_branch":1},"fixture:over-reservation-cap") and stock.last_error.contains("receipt limit"),"Stocked reservation reports receipt exhaustion, not missing stock")
	check(stock.inventory_snapshot()==before_inventory,"Both explicit receipt cap refusals preserve stock")
	var before_history:int=life.husbandry.history.size()
	var before_day:int=life.husbandry.last_day
	check(not life.husbandry.prepare(day,life,owner,stock,KEEPERS,"Neolithic") and life.husbandry.last_error.contains("receipt limit"),"Production receipt limit refuses the entire livestock day explicitly")
	check(life.husbandry.pens==before_pens and life.husbandry.history.size()==before_history and life.husbandry.last_day==before_day and stock.inventory_snapshot()==before_inventory,"Global receipt limit changes neither pen rations, clock, history nor stock")
	# Engineer only the local history capacity condition, not a fabricated
	# valid save. The prior actual pen state remains untouched on rejection.
	for n in range(Managed.MAX_HISTORY-before_history-2):life.husbandry.history["fixture:history-cap:"+str(n)]={}
	var capped:int=life.husbandry.history.size()
	check(not life.husbandry.prepare(day,life,owner,stock,KEEPERS,"Neolithic") and life.husbandry.last_error.contains("history limit"),"Per-livestock history limit refuses the complete daily transaction")
	check(life.husbandry.pens==before_pens and life.husbandry.history.size()==capped and life.husbandry.last_day==before_day and stock.inventory_snapshot()==before_inventory,"History capacity preflight changes neither old ration nor shared stock")
	var receipt_count_before:int=stock.receipt_capacity_remaining()
	var observed:Dictionary=diagnostic.ledger_capacity_report()
	check(observed.owners.livestock_history.used==capped and observed.owners.livestock_history.remaining==2 and observed.owners.livestock_history.status=="warning","Diagnostic reports exact remaining owner rows despite an atomic multi-row day refusing")
	check(observed.last_reasons.livestock==life.husbandry.last_error and "history limit" in observed.last_reasons.livestock,"Actual owner refusal reason preserved in diagnostics")
	observed.owners.livestock_history.used=-1
	check(diagnostic.ledger_capacity_report().owners.livestock_history.used==capped and stock.receipt_capacity_remaining()==receipt_count_before,"Diagnostic is a detached view with no receipt mutation")
	var small=Production.new(catalog)
	check(small.credit_external("river_freshwater",1,"fixture:one-water"),"Single finite supply unit")
	var first:={"livestock:A:0:supply":{"river_freshwater":1}}
	var too_many:=first.duplicate(true);too_many["livestock:B:0:supply"]={"river_freshwater":1}
	check(not small.commit_livestock_day(too_many,{}) and small.available("river_freshwater")==1 and small.reservation("livestock:A:0:supply").is_empty(),"Two pens cannot spend the same last water unit")
	var goods:={"livestock:A:0:output:chicken_egg":{"resource":"chicken_egg","quantity":1}}
	check(small.commit_livestock_day(first,goods) and small.available("river_freshwater")==0 and small.available("chicken_egg")==1 and small.audit().valid,"Actual single atomic stock debit and product credit balance")
	check(not small.commit_livestock_day(first,goods) and small.available("chicken_egg")==1 and small.audit().valid,"Atomic day receipt replay cannot duplicate goods")

# Same real six-plot world and exact animal owner. Switching a target on
# during an actual ongoing incubation must not abort the gestation.
func _continue_incubation(w,base:Dictionary,pen:String,parent_id:String,day:int)->void:
	var branch:=_copy_state(w,base)
	var life=branch.life;var parent:Dictionary=life.entities[parent_id]
	var gestation:Dictionary=parent.lifecycle.gestation.duplicate(true)
	var due:=int(gestation.due_day)
	var event:="animal_birth:"+parent_id+":"+str(int(parent.lifecycle.birth_serial))+":"+str(due)
	var stock:Dictionary=branch.stock.snapshot()
	var count_before:int=life.husbandry.count(pen)
	var profile_before:String=life.state_hash()
	var observed:=Profiles.managed_livestock_observed(life,branch.owner,null,parent_id)
	check(observed.get("Actual reproduction status","")=="Incubating · due game day %d"%due and life.state_hash()==profile_before,"Actual ongoing incubation and due day shown without mutating lifecycle")
	var readiness:Dictionary=life.husbandry.production_readiness(parent,life,branch.owner,branch.stock,"Neolithic",day)
	var egg_rows:Array=readiness.goods.filter(func(row):return row.id=="chicken_egg")
	check(not egg_rows.is_empty() and not egg_rows[0].biological_ready and str(egg_rows[0].biological_blocker).contains("incubation"),"Actual incubating hen cannot yield food eggs in selection readiness")

	check(life.husbandry.set_breeding_target(branch.owner.get_instance(pen),0),"Pause new breeding during actual incubation")
	var input:Dictionary=life._life_input(parent)
	check(not bool(input.conception_allowed) and bool(input.breeding_allowed) and parent.lifecycle.gestation==gestation and branch.stock.snapshot()==stock,"Conception target does not change gestation, wellbeing gate or finite stock")
	for advance_day in range(day+1,due+2):
		if not _boundary(branch,advance_day,64):check(false,"Paused target's real incubation calendar");return
	check(life.birth_events.has(event) and int(life.birth_events.get(event,0))>0 and life.husbandry.count(pen)>count_before,"Existing healthy incubation actually delivers offspring under paused target")
	check(life.husbandry.count(pen)<=life.husbandry.capacity(pen) and life.husbandry.breeding_target(pen)==0 and branch.stock.audit().valid and life.husbandry.validate_owners(branch.owner,life,branch.stock.snapshot(),branch.owner.current_day()),"Continued incubation respects actual geometric capacity and conservation")

func run()->void:
	# Fixture represents a mature Neolithic workforce and stock. Each
	# enclosure is actually built; captured animals use genuine seeded
	# model/receipt identity via the existing delivery boundary, not test actors.
	var w:=Virtual.new()
	if not w.configure_virtual(20261230):check(false,"V2 world");quit(1);return
	catalog=Catalog.new()
	def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var p=Production.new(catalog)
	var c=make(w,p,0,16)
	var e=Life.new()
	if not e.initialize(w,Plants.new(w.world_seed),null,false):check(false,"Ecology initialized");quit(1);return
	c.livestock_count=Callable(e,"pasture_count");c.livestock_status=Callable(e,"pasture_view")
	check(e.v1_fauna_policy().restricted,"Actual V2 managed births run under bounded V1 fauna policy")
	var plots:Dictionary={}
	for i in Plot.LIVESTOCK_IDS.size():
		var id:String=Plot.LIVESTOCK_IDS[i]
		var b:=_place_plot(w,p,c,id,i)
		if b.is_empty():quit(1);return
		plots[id]=str(b.id)
	var arrival:=30
	check(advance(c,arrival,10000,true),"Six genuine enclosure constructions complete")
	while int(e.tick)/Life.DAY_TICKS<arrival:e.advance_days(arrival,300)
	for id in plots:
		check(c.structurally_ready(plots[id]) and not c.is_operational(plots[id]),"Empty real pen is structurally ready but not operational · "+id)
	check(p.credit_external("barley",100000,"fixture:livestock:feed") and p.credit_external("river_freshwater",100000,"fixture:livestock:water"),"Finite fixture-owned feed and water")
	# Collect genuine stable discoverable source identities from the same world.
	var wanted:Dictionary={"PAN-000051":2,"PAN-000026":3,"PAN-000004":1,"PAN-000005":1,"PAN-000020":2,"PAN-000001":1,"PAN-000002":1,"PAN-000023":1}
	var assigned:Dictionary={"PAN-000051":Plot.PASTURE,"PAN-000026":Plot.BARN,"PAN-000004":"PBL-000093","PAN-000005":"PBL-000093","PAN-000020":"PBL-000098","PAN-000001":"PBL-000099","PAN-000002":"PBL-000099","PAN-000023":"PBL-000204"}
	var discovered:Dictionary={}
	var used:Dictionary={}
	for n in range(24000):
		if wanted.values().all(func(q):return int(q)==0):break
		var pt:Array=w.from_global_meters(16+32*((n*3739)%46870),16+32*((n*2903)%46871))
		var site:Dictionary=e.animal_discovery_site(pt[0],pt[1])
		if site.is_empty() or not wanted.has(site.model) or wanted[site.model]<=0 or used.has(site.receipt):continue
		var record:Dictionary=c.get_instance(plots[assigned[site.model]])
		var receipt:String=site.receipt
		var ids:Array=e.admit_managed(receipt,site.model,record.lat,record.lon,1,0,record)
		check(ids.size()==1,"Seeded source delivered once to compatible constructed pen · "+site.model)
		if ids.size()!=1:quit(1);return
		check(e.admit_managed(receipt,site.model,record.lat,record.lon,1,0,record).is_empty(),"One capture receipt cannot create a duplicate animal")
		discovered[ids[0]]=receipt;used[receipt]=true;wanted[site.model]-=1
	check(wanted.values().all(func(q):return int(q)==0),"All six plot fixtures acquired actual compatible animals")
	if not wanted.values().all(func(q):return int(q)==0):quit(1);return
	# Preserve the first twelve deterministic capture IDs and add the
	# extra search-only donkey cohort afterwards; never edit biological sex.
	var donkey_sexes:Dictionary={}
	var donkey_count:=0
	var draft:Dictionary=c.get_instance(plots["PBL-000204"])
	for n in range(24000):
		if donkey_count>=3 and donkey_sexes.size()==2:break
		if donkey_count>=5:break
		var pt:Array=w.from_global_meters(16+32*((n*3739)%46870),16+32*((n*2903)%46871))
		var site:Dictionary=e.animal_discovery_site(pt[0],pt[1])
		if site.get("model")!="PAN-000024" or used.has(site.receipt):continue
		var ids:Array=e.admit_managed(site.receipt,site.model,draft.lat,draft.lon,1,0,draft)
		check(ids.size()==1,"Search-only adult donkey received valid built draft pen")
		if ids.size()!=1:quit(1);return
		discovered[ids[0]]=site.receipt;used[site.receipt]=true
		donkey_sexes[e.entities[ids[0]].sex]=true;donkey_count+=1
	check(donkey_count>=3 and donkey_sexes.size()==2,"Actual deterministic donkey cohort contains both sexes")
	for id in plots:
		var b:Dictionary=c.get_instance(plots[id])
		check(c.is_operational(b.id) and int(e.pasture_count(b))>0,"Actual managed herd activates each of six plots · "+id)
		check(c.progress(b.id).get("livestock",{}).capacity==int(b.plot_width*b.plot_depth/20),"Tile-area capacity is used by live building presentation")
	var first:String=discovered.keys()[0]
	var parent:Dictionary=e.entities[first]
	var first_pen:Dictionary=c.get_instance(e.husbandry.pen_for(parent.owner))
	var wrong:Dictionary=c.get_instance(plots["PBL-000093"] if first_pen.id!=plots["PBL-000093"] else plots[Plot.BARN])
	check(not e.husbandry.can_assign(wrong,parent.species_key,"stray:SEED:fake",1),"Incompatible plot admission refused")
	var unfinished:Dictionary=first_pen.duplicate(true);unfinished.status="planned"
	check(not e.husbandry.can_assign(unfinished,parent.species_key,"stray:SEED:unfinished",1),"Unfinished pen cannot admit managed animals")
	check(e.admit_managed("stray:SEED:"+str(w.world_seed)+":0:0",parent.species_id,first_pen.lat,first_pen.lon,1,0,first_pen).is_empty(),"Forged wilderness source cannot mint managed population")
	var far:Array=w.geodesic(parent.home_lat,parent.home_lon,200,0)
	check(not e.husbandry.contains_destination(parent,far[0],far[1],w),"Managed enclosure rejects external roaming")
	var base:={"stock":p,"owner":c,"life":e}
	check(_boundary(base,arrival,64),"Initial finite keeper provisioning")
	var initial_stock:int=p.available("river_freshwater")
	check(initial_stock<100000 and e.husbandry.last_day==arrival,"Provisioning really debits the owned water ledger")
	var initial_state:Dictionary=e.husbandry.snapshot()
	check(e.husbandry.prepare(arrival,e,c,p,KEEPERS,"Neolithic") and e.husbandry.snapshot()==initial_state and p.available("river_freshwater")==initial_stock,"Same completed day is idempotent")
	_priority_fixture(w,base,arrival+1)
	_collection_limit_fixture(w,base,arrival+1,plots[Plot.PASTURE],plots[Plot.BARN])
	_triage_fixture(w,base,arrival+1)
	_supply_check_fixture(w,base,arrival)
	_selected_care_fixture(w,base,arrival+1)
	_staples_fixture(w,base,arrival+1)
	_keeper_fixture(w,base,arrival+1)
	var peer:=_copy_state(w,base)
	var policy_branch:=_copy_state(w,base)
	var poultry_pen:String=plots["PBL-000099"]
	check(policy_branch.life.husbandry.set_breeding_target(policy_branch.owner.get_instance(poultry_pen),0),"Separate exact replay branch pauses new poultry conceptions before incubation")
	var policy_exercised:=false
	var births:=0
	var first_milk_day:=-1
	var poultry_max:=0
	var capacity_ok:=true
	var production_witnesses:Dictionary={}
	var juvenile_witness:=false
	var male_egg_witness:=false
	var start_time:=Time.get_ticks_usec()
	for day in range(arrival+1,arrival+601):
		if day==arrival+50:
			peer.life.advance_days(day,1)
			var partial_hash:String=peer.life.state_hash()
			check(peer.life.fast_day==day,"One-work-unit partial livestock day is actually in progress")
			peer=_copy_state(w,peer)
			check(peer.life.state_hash()==partial_hash,"Mid-day save preserves pending animal work and partly consumed rations")
		if not _boundary(base,day,64) or not _boundary(peer,day,7):check(false,"Daily bounded ecology, construction and stock boundary · "+str(day));quit(1);return
		if not policy_exercised:
			if not _boundary(policy_branch,day,7):check(false,"Paused conception replay day "+str(day));quit(1);return
			for animal_id in e.husbandry.members.get(poultry_pen,{}):
				var actor:Dictionary=e.entities[animal_id]
				if actor.lifecycle.gestation.is_empty():continue
				var paused_actor:Dictionary=policy_branch.life.entities[animal_id]
				check(paused_actor.alive and paused_actor.lifecycle.gestation.is_empty() and paused_actor.lifecycle.pending_birth.is_empty() and not bool(policy_branch.life._life_input(paused_actor).conception_allowed),"Same stable fed animal starts incubation normally but never under paused target")
				check(policy_branch.life.husbandry.count(poultry_pen)==2 and policy_branch.stock.audit().valid,"Paused new breeding preserves original actual poultry pair and owned stock")
				_continue_incubation(w,base,poultry_pen,animal_id,day)
				policy_exercised=true;policy_branch={};break
		# Observe actual production readiness without editing any actor state.
		# Collect first mature day evidence from each real output and one
		# genuine juvenile; no invented ages, pregnancy or stock credits.
		if production_witnesses.size()<3 or not juvenile_witness or not male_egg_witness:
			for actor in e.entities.values():
				if not actor.alive or e.husbandry.pen_for(actor.owner).is_empty():continue
				var readiness:Dictionary=e.husbandry.production_readiness(actor,e,c,p,"Neolithic",day)
				if not juvenile_witness and actor.life_stage=="juvenile":
					check(readiness.condition_blocker=="Adult life stage required" and readiness.goods.all(func(row):return not row.biological_ready),"Actual juvenile selected readiness excludes adult output")
					juvenile_witness=true
				for item in readiness.goods:
					if item.id=="chicken_egg" and actor.sex=="male" and not male_egg_witness and readiness.condition_blocker.is_empty():
						check(not item.biological_ready and item.biological_blocker=="Female adult required","Actual well male chicken cannot supply food eggs");male_egg_witness=true
					if item.id not in ["cow_milk","chicken_egg","sheep_wool"] or production_witnesses.has(item.id) or not item.biological_ready or not readiness.last_pen_products.has(item.id):continue
					check(item.era_allowed and item.id in e.husbandry._goods(actor,e,day) and int(readiness.last_pen_products[item.id])>0,"Actual owned pen product receipt and matching individual biological readiness · "+str(item.id))
					var earlier:Dictionary=e.husbandry.production_readiness(actor,e,c,p,"Stone Age",day)
					var locked:Array=earlier.goods.filter(func(row):return row.id==item.id)
					check(not locked.is_empty() and locked[0].biological_ready and not locked[0].era_allowed,"Exact earlier-era stock gate stays separate from biological readiness · "+str(item.id))
					production_witnesses[item.id]={"day":day,"pen_units":readiness.last_pen_products[item.id],"actor":actor.id}
		births=int(e.event_counts.births)
		if first_milk_day<0 and p.available("cow_milk")>0:first_milk_day=day
		poultry_max=maxi(poultry_max,int(e.pasture_count(c.get_instance(plots["PBL-000099"]))))
		for id in plots:
			var b:Dictionary=c.get_instance(plots[id])
			if int(e.pasture_count(b))>int(b.plot_width*b.plot_depth/20):capacity_ok=false
		if day in [arrival+30,arrival+90,arrival+180,arrival+300,arrival+600]:
			check(e.state_hash()==peer.life.state_hash() and p.snapshot()==peer.stock.snapshot(),"Deterministic 64-vs-7 work budget replay · day "+str(day))
			peer=_copy_state(w,peer)
	check(policy_exercised,"Deterministic real fixture exercised both paused conception and existing incubation")
	check(production_witnesses.size()==3 and juvenile_witness and male_egg_witness,"All actual milk, egg, wool, juvenile and male readiness witnesses observed")
	print("LIVESTOCK_PRODUCTION_READINESS_EVIDENCE ",JSON.stringify({"products":production_witnesses,"juvenile":juvenile_witness,"male_egg":male_egg_witness}))

	check(capacity_ok,"No pen exceeds its capacity through births or catch-up")
	check(poultry_max==5,"Ten-by-ten poultry plot reaches, but does not exceed, five-animal capacity")
	check(first_milk_day>=arrival+283,"No milk before actual cattle gestation and calving")
	var regenerated:=0;var grazed:=0
	for row in e.husbandry.history.values():regenerated+=int(row.forage_growth);grazed+=int(row.forage_used)
	check(regenerated>0 and grazed>0 and grazed<=regenerated,"Finite seasonal managed forage capacity regenerates and is actually consumed")
	check(births>0 and e.birth_events.size()>0,"Real gestation/incubation elapsed and produced unique juvenile identities")
	var juveniles:=0
	var donkey_births:=0
	for a in e.entities.values():
		if str(a.id).begins_with("B:"):
			juveniles+=1
			if a.species_key=="donkey":donkey_births+=1
			check(e.husbandry.pen_for(a.owner)!="" and e.husbandry.pen_for(a.owner)==e.husbandry.pen_for(e.entity_record(a.mother_id).get("owner","")),"Offspring inherits original managed acquisition receipt and pen")
	check(juveniles>0,"Managed lifecycle yielded retained real juvenile actors")
	check(donkey_births>0,"Actual search-only donkey lifecycle admits its checked foal overlay")
	check(p.available("chicken_egg")>0 and p.available("domestic_turkey_eggs")>0 and p.available("sheep_wool")>0 and p.available("cow_milk")>0,"Fed adult layers, shear cycle and actual lactation yield eggs, wool and milk")
	check(p.available("horse_manure")>0 and p.available("domestic_ostrich_manure")>0,"Draft barn and ostrich plot provide catalog outputs")
	check(p.audit().valid,"Actual production ledger conserves all finite inventory")
	check(e.husbandry.validate_owners(c,e,p.snapshot(),c.current_day()),"All husbandry receipt histories reconcile with actual ledger")
	var raw:Dictionary=e.snapshot()
	var invalid:Dictionary=raw.duplicate(true)
	var raw_pen:String=invalid.managed_livestock.pens.keys()[0]
	invalid.managed_livestock.pens[raw_pen].forage+=1
	var badlife=Life.new();badlife.initialize(w,Plants.new(w.world_seed),null,false)
	check(not badlife.restore(invalid),"Tampered managed grass stock rejects load")
	var missing_stock:Dictionary=p.snapshot()
	var receipts:Array=e.husbandry.supply_ids()
	check(not receipts.is_empty(),"Supply audit exposes actual consumed receipts")
	_benchmark_owner_index(p,receipts)
	missing_stock.reservations.erase(receipts[0])
	check(not e.husbandry.validate_owners(c,e,missing_stock,c.current_day()),"Missing husbandry supply reservation rejects owner reconciliation")
	missing_stock=p.snapshot()
	var produced:Array=e.husbandry.external_ids()
	check(not produced.is_empty(),"Output audit exposes actual credit receipts")
	missing_stock.external[produced[0]].quantity+=1
	check(not e.husbandry.validate_owners(c,e,missing_stock,c.current_day()),"Tampered product quantity rejects owner reconciliation")
	var chicken_source:Dictionary={}
	for actor in discovered:
		if e.entities[actor].species_id=="PAN-000001":chicken_source=e.discovery_for_receipt(discovered[actor]);break
	check(not chicken_source.is_empty(),"Actual adult chicken source for complete session save")
	if not chicken_source.is_empty():await _full_save_fixture(w,c.get_instance(plots["PBL-000099"]),chicken_source)
	var deprived:=_copy_state(w,base)
	var prior_deaths:int=deprived.life.event_counts.deaths
	var goods_before:int=deprived.stock.available("chicken_egg")
	# No idle keepers, so no collected products or new water/stock rations.
	for day in range(arrival+601,arrival+615):
		if not _boundary(deprived,day,64,[]):check(false,"Deprived herd day");quit(1);return
	check(deprived.stock.available("chicken_egg")==goods_before,"No worker does not fabricate collected goods")
	check(int(deprived.life.event_counts.deaths)>prior_deaths,"Deprived animals suffer existing mortality rather than immortal herd stock")
	_ledger_limit_fixtures(w,base,arrival+601)
	await _keeper_full_session()
	print("LIVESTOCK_ECONOMY_QA checks=",tested," failures=",failed," days=600 pens=",plots.size()," initial_animals=",discovered.size()," births=",births," milk=",p.available("cow_milk")," eggs=",p.available("chicken_egg")," wool=",p.available("sheep_wool")," receipts=",receipts.size()+produced.size()," forage_grown=",regenerated," grazed=",grazed," milk_day=",first_milk_day," runtime_ms=",(Time.get_ticks_usec()-start_time)/1000," ecology_hash=",e.state_hash())
	quit(1 if failed else 0)
