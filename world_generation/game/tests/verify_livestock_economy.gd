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

func _copy_state(w,base:Dictionary)->Dictionary:
	var p=Production.new(catalog)
	var ps:Dictionary=_json(base.stock.snapshot())
	check(p.restore(ps),"Production stock and receipts restore")
	var c=Construction.new()
	check(c.configure(w,p,def_data,0,16) and c.restore(_json(base.owner.snapshot())),"Real construction geometry and progress restore")
	var e=Life.new()
	check(e.initialize(w,Plants.new(w.world_seed),null,false) and e.restore(_json(base.life.snapshot())),"Animal registry, pen and pending ration restore")
	c.livestock_count=Callable(e,"pasture_count")
	c.livestock_status=Callable(e,"pasture_view")
	check(e.husbandry.validate_owners(c,e,ps,c.current_day()),"Restored pen, anchor, stock credits and consumption agree")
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
	# Real project pane, actual session owner, actual physical click. This
	# is not a synthetic signal or a separate mock breeding authority.
	root.size=Vector2i(640,320)
	var panel=PanelScript.new()
	root.add_child(panel)
	panel.position=Vector2(20,20);panel.size=Vector2(600,750)
	check(panel.bind(owner,p,func():return session.context(b.lat,b.lon),func(cmd):return session.command(cmd,target)) and panel.select_building_instance(b.id),"Actual workshop bound to livestock session")
	panel._switch_tab(1);panel.set_mobile_touch_style(120,32)
	for n in range(5):await process_frame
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
		var restore_hash:String=restored.ecology.state_hash()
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
		check(replacement.command(request,target).ok and restored.ecology.husbandry.snapshot()==default_husbandry and restored.ecology.state_hash()==before_policy_hash,"Reset to geometric target restores exact legacy ecology state hash")


# Two actual copies from the same six constructed and populated plots. One
# available worker and one remaining stock unit: the preferred pen must
# receive both without retroactive reassignment or duplicate spending.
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
	var replay:=_copy_state(w,protected)
	for fixture in [normal,protected,replay]:
		while int(fixture.life.tick)/Life.DAY_TICKS<day+1:fixture.life.advance_days(day+1,7 if fixture==replay else 128)
	check(protected.life.state_hash()==replay.life.state_hash(),"Protected supply and ration consumption replay exactly across step budgets")
	if not witness.is_empty():check(int(protected.life.entities[witness].hunger)>int(normal.life.entities[witness].hunger),"Lack of dedicated fodder raises actual hunger, not a free replacement")
	var after:Dictionary=protected.life.husbandry.snapshot()
	check(replay.life.husbandry.snapshot()==after,"Saved supply history and future protection unchanged after deterministic consumption")
	if not witness.is_empty():
		print("LIVESTOCK_STAPLE_PROTECTION_EVIDENCE ",JSON.stringify({"day":day,"pens":protected.life.husbandry.pens.size(),"barley_before":before_barley,"normal_barley":normal.stock.available("barley"),"protected_barley":protected.stock.available("barley"),"normal_paid":normal_paid,"protected_paid":protected_paid,"dedicated_fodder_units":1,"actor":witness,"normal_hunger":normal.life.entities[witness].hunger,"protected_hunger":protected.life.entities[witness].hunger,"state_sha256":protected.life.state_hash()}))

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
	_triage_fixture(w,base,arrival+1)
	_staples_fixture(w,base,arrival+1)
	var peer:=_copy_state(w,base)
	var policy_branch:=_copy_state(w,base)
	var poultry_pen:String=plots["PBL-000099"]
	check(policy_branch.life.husbandry.set_breeding_target(policy_branch.owner.get_instance(poultry_pen),0),"Separate exact replay branch pauses new poultry conceptions before incubation")
	var policy_exercised:=false
	var births:=0
	var first_milk_day:=-1
	var poultry_max:=0
	var capacity_ok:=true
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
	print("LIVESTOCK_ECONOMY_QA checks=",tested," failures=",failed," days=600 pens=",plots.size()," initial_animals=",discovered.size()," births=",births," milk=",p.available("cow_milk")," eggs=",p.available("chicken_egg")," wool=",p.available("sheep_wool")," receipts=",receipts.size()+produced.size()," forage_grown=",regenerated," grazed=",grazed," milk_day=",first_milk_day," runtime_ms=",(Time.get_ticks_usec()-start_time)/1000," ecology_hash=",e.state_hash())
	quit(1 if failed else 0)
