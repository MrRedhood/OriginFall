extends "res://game/tests/verify_staffed_water_service.gd"
const Tanks=preload("res://game/scripts/city_raw_water_catalog.gd")
const TankOwner=preload("res://game/scripts/city_raw_water_tanks.gd")
const TankPanel=preload("res://game/scripts/city_raw_water_panel.gd")
func _tank_day(owner,water,tanks,day:int)->bool:
	return _day(owner,water,day) and tanks.advance_day(day).ok
func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var before_count:int=def_data.records.size()
	def_data=Tanks.expand(def_data)
	catalog=Catalog.new()
	check(catalog.valid and def_data.records.size()==before_count+4 and def_data.compatible_prefix_counts.back()==before_count,"Exact append-only four source identities")
	var w:=RainWorld.new();var p=Production.new(catalog);var owner=make(w,p)
	owner.assign_camp([0.0,-200.0/w.radius])
	var water:=Water.new(w,p,owner);var tanks:=TankOwner.new(w,p,owner,water)
	check(water.valid and not Tanks.has("BLD-000654") and not Tanks.has("BLD-000664"),"No invented intake or treatment")
	for id in Tanks.IDS:
		var d:Dictionary=owner.definition(id);var mesh:=Tanks.mesh(id);var source:Array=Tanks.ROWS[id]
		check(d==Tanks.definition(id) and not d.is_empty() and d.source_mesh_sha256==source[6],"Actual construction validates exact authored source")
		check(mesh!=null and mesh.get_faces().size()/3<=200 and mesh.get_aabb().size.x<=float(d.site_width_m)+.001 and mesh.get_aabb().size.z<=float(d.site_depth_m)+.001 and mesh.get_aabb().position.y>=-.001 and Tanks.picture(id)!=null,"Bounded measured compact geometry")
		for stage in d.stages:
			for resource in stage.materials:check(catalog.has_resource(resource),"Actual construction input")
	add_materials(p,owner.definition(Water.BASIN_TYPE),"raw-basin",12)
	var basin:Dictionary=owner.place(Water.BASIN_TYPE,0.0,0.0,0,["stone_tools"],false,"Stone Age")
	check(basin.ok,"Actual finite source basin")
	if not basin.ok:quit(1);return
	var source_id:String=basin.instance.id
	check(owner.set_crew(source_id,2).ok,"Actual basin build labor")
	var ids:Array[String]=[]
	for i in Tanks.IDS.size():
		var id:String=Tanks.IDS[i];var d:Dictionary=owner.definition(id)
		add_materials(p,d,"raw-tank:"+id,8)
		var t:Array=d.techs.duplicate();t.append("research."+Tanks.gate(id))
		var placed:Dictionary=owner.place(id,0.0,float(28+32*i)/w.radius,0,t,false,d.era)
		check(placed.ok,"Actual local tank construction "+id+" "+str(placed.get("reason","")))
		if not placed.ok:quit(1);return
		ids.append(str(placed.instance.id));check(owner.set_crew(placed.instance.id,5).ok,"Actual tank labor")
	var day:=0
	while day<45:
		day+=1;check(_tank_day(owner,water,tanks,day),"Actual daily ownership boundary")
		if ids.all(func(id):return owner.is_operational(id)) and water.basins.has(source_id) and int(water.basins[source_id].remaining)>=32:break
	check(ids.all(func(id):return owner.is_operational(id)) and water.basins.has(source_id),"All four actual facilities operational")
	var available:int=p.available("rainwater");var captured:int=water.basins[source_id].remaining
	var bad:=tanks.transfer(source_id,ids[0],11,0,0,day,1)
	check(not bad.ok and int(water.basins[source_id].remaining)==captured,"Oversized transfer leaves source and ledger unchanged")
	bad=tanks.transfer(source_id,ids[0],1,0,1000.0/w.radius,day,1)
	check(not bad.ok and int(water.basins[source_id].remaining)==captured,"Remote transfer denied before debit")
	# Duplicate valid-looking held ID is rejected atomically by the actual
	# source/production owners, with neither external credit nor debit.
	check(p.credit_external("river_pebble",1,"raw-water-tank:"+str(w.world_seed)+":9999"),"Create occupied receipt namespace fixture")
	var initial_serial:int=water.collection_serial;var initial_snapshot:Dictionary=water.snapshot()
	bad=water.collect_to_reservation(source_id,1,0,0,day,initial_serial+1,"raw-water-tank:"+str(w.world_seed)+":9999")
	check(not bad.ok and water.snapshot()==initial_snapshot and p.available("rainwater")==available,"Duplicate atomic reservation proves zero partial acquisition")
	var before:Dictionary=p.snapshot()
	check(not p.credit_external_reserved("oak_branch",1,"utility:rain:forged","raw-water-tank:forged") and p.snapshot()==before,"Wrong atomic source type rejected")
	var transfer_ids:Array[String]=[]
	for i in ids.size():
		var q:=tanks.transfer(source_id,ids[i],4,0,0,day,i+1)
		check(q.ok and not q.replayed,"Actual finite transfer to approved destination")
		if not q.ok:quit(1);return
		transfer_ids.append(q.id)
		check(tanks.view(ids[i]).in_transit==4 and tanks.view(ids[i]).stored==0 and not tanks.withdraw(q.id,0,0,day).ok,"No early arrival or available inventory")
		var pending_access:=tanks.access_view(ids[i],0,0,day)
		check(not pending_access.ready and pending_access.in_transit==4 and pending_access.withdrawable_lots==0 and str(pending_access.reason).contains("arrived") and not tanks.withdrawal_quote(q.id,0,0,day).ok,"Incoming exclusive lot is visible but not withdrawable")
		var held:int=p.reservation(q.receipt_id).requirements.rainwater
		check(held==4 and p.reservation(q.receipt_id).status=="reserved" and p.available("rainwater")==available,"Atomic exclusive held units, no visible credit")
		check(tanks.transfer(source_id,ids[i],4,0,0,day,i+1).replayed and not tanks.transfer(source_id,ids[i],5,0,0,day,i+1).ok,"Idempotent exact replay, conflicting payload rejected")
	check(int(water.basins[source_id].remaining)==captured-16 and p.audit().valid and water.summary().conserved,"Exact physical debit across four tanks")
	var copy_stock=Production.new(catalog);var copy_owner=Construction.new()
	check(copy_stock.restore(p.snapshot()) and copy_owner.configure(w,copy_stock,def_data,0,2),"Actual restore owner pair")
	copy_owner.assign_camp(owner.camp_center)
	check(copy_owner.restore(owner.snapshot()),"Actual constructed facilities restore")
	var copy_water:=Water.new(w,copy_stock,copy_owner);check(copy_water.restore(JSON.parse_string(JSON.stringify(water.snapshot()))),"Actual source held receipt restore")
	var copy_tanks:=TankOwner.new(w,copy_stock,copy_owner,copy_water)
	check(copy_tanks.restore(JSON.parse_string(JSON.stringify(tanks.snapshot())),day) and copy_tanks.snapshot()==tanks.snapshot(),"Exact in-transit restore")
	var tampered:=tanks.snapshot();tampered.rows[transfer_ids[0]].source_request=tampered.rows[transfer_ids[1]].source_request
	check(not copy_tanks.restore(tampered,day) and not copy_tanks.restore({},day),"Mismatched source and missing authority rejected")
	check(tanks.cancel(transfer_ids[0],0,0,day).ok and p.available("rainwater")==available+4 and tanks.view(ids[0]).free==Tanks.capacity(Tanks.IDS[0]),"Cancellation releases exact held quantity locally")
	check(not tanks.cancel(transfer_ids[0],0,0,day).ok,"No repeat release")
	check(tanks.stored_stock_snapshot().is_empty(),"All pending/cancelled raw-water reservations excluded from stored Town stock")
	day+=1;check(_tank_day(owner,water,tanks,day),"Actual dated arrival boundary")
	check(tanks.stored_stock_snapshot()=={"rainwater":12},"Only three actual arrived tank lots count toward stored Town stock")
	for i in range(1,4):
		check(tanks.view(ids[i]).stored==4 and tanks.view(ids[i]).in_transit==0 and tanks.has_held_stock(ids[i]),"Real stored quantity and demolition protection")
		var stock_before_access:Dictionary=p.snapshot();var owner_before_access:Dictionary=tanks.snapshot()
		var access:=tanks.access_view(ids[i],0,0,day)
		check(access.ready and access.withdrawable_lots==1 and access.largest_withdrawal_units==4 and access.reach_m==TankOwner.REACH_M and tanks.withdrawal_quote(transfer_ids[i],0,0,day).units==4,"Exact arrived lot and shared ordinary withdrawal quote")
		check(not tanks.access_view(ids[i],0,1000.0/w.radius,day).ready and not tanks.withdrawal_quote(transfer_ids[i],0,1000.0/w.radius,day).ok and not tanks.withdrawal_quote(transfer_ids[i],0,0,day-1).ok,"Remote and stale withdrawal preflight rejected")
		check(p.snapshot()==stock_before_access and tanks.snapshot()==owner_before_access,"Actual water access inspection is read-only")
		check(tanks.withdraw(transfer_ids[i],0,0,day).ok and not tanks.withdraw(transfer_ids[i],0,0,day).ok and not tanks.has_held_stock(ids[i]),"Withdraw same exact escrow once")
	check(p.available("rainwater")==available+16 and p.available("potable_water")==0 and p.audit().valid and water.summary().conserved,"All four exact raw-water ownership transfers conserved")
	check(tanks.stored_stock_snapshot().is_empty(),"Retrieved raw-water lot appears free, not doubly in stored Town stock")
	# Fill the smallest destination with real weather and exact lots until
	# its incoming+stored capacity reaches 32, then reject another unit.
	var smallest:String=ids[1]
	var remainder:=Tanks.capacity(Tanks.IDS[1])
	while remainder>0:
		var n:=mini(10,remainder)
		var q:=tanks.transfer(source_id,smallest,n,0,0,day,tanks.serial+1)
		check(q.ok,"Fill actual smallest tank with finite basin stock")
		if not q.ok:break
		remainder-=n;day+=1;check(_tank_day(owner,water,tanks,day),"Actual weather and transfer day")
	check(remainder==0 and tanks.view(smallest).stored==32 and tanks.view(smallest).free==0,"Exact finite destination capacity")
	var full_access:Dictionary=tanks.access_view(smallest,0,0,day)
	check(full_access.ready and full_access.withdrawable_lots==4 and full_access.largest_withdrawal_units==10,"Full tank reports four real selectable whole lots, not an invented 32-unit single withdrawal")
	check(not tanks.transfer(source_id,smallest,1,0,0,day,tanks.serial+1).ok and p.audit().valid and water.summary().conserved,"Overflow denied without new water")
	# Real UI view comes from exact authority near the empty first tank.
	var panel:=TankPanel.new();root.add_child(panel)
	var dispatched:Array=[]
	panel.configure(func(cmd):dispatched.append(cmd.duplicate(true)))
	panel.set_mobile_touch_style(52,16)
	var initial_view:=tanks.ui_view(ids[0],0,0,day)
	var physical_before:=p.snapshot();var tanks_before:=tanks.snapshot()
	panel.update_selection({"raw_tank_boundary":true},ids[0],initial_view)
	check(panel.visible and panel.source_picker.item_count==1 and not panel.transfer_button.disabled and panel.withdraw_button.disabled and panel.cancel_button.disabled,"Actual usable touch source picker")
	check(panel.source_picker.custom_minimum_size.y>=48 and panel.transfer_button.custom_minimum_size.y>=48 and p.snapshot()==physical_before and tanks.snapshot()==tanks_before,"Read-only modal and large touch controls")
	panel.amount.value=2;panel.transfer_button.pressed.emit()
	check(dispatched.size()==1 and dispatched[0]=={"api":1,"action":"raw_tank_transfer","source":source_id,"destination":ids[0],"units":2,"serial":tanks.serial+1},"Exact versioned transfer dispatch")
	var c:Dictionary=dispatched[0];var transfer:=tanks.transfer(c.source,c.destination,c.units,0,0,day,c.serial)
	check(transfer.ok,"Actual UI command ownership")
	panel.update_view(tanks.ui_view(ids[0],0,0,day))
	check(not panel.cancel_button.disabled and panel.withdraw_button.disabled,"Pending exact lot cannot be withdrawn")
	panel.cancel_button.pressed.emit()
	check(dispatched.size()==2 and dispatched[-1].action=="raw_tank_cancel" and dispatched[-1].transfer_id==transfer.id,"Exact cancel dispatch")
	check(tanks.cancel(transfer.id,0,0,day).ok,"Actual cancellation ownership")
	panel.update_view(tanks.ui_view(ids[0],0,1000.0/w.radius,day))
	check(panel.transfer_button.disabled and panel.withdraw_button.disabled and panel.cancel_button.disabled,"Remote modal never offers unavailable action")
	panel.update_view(tanks.ui_view(ids[1],0,0,day))
	check(panel.transfer_button.disabled and not panel.withdraw_button.disabled and panel.cancel_button.disabled,"Full tank withdraw-only controls")
	panel.withdraw_button.pressed.emit()
	check(dispatched.size()==3 and dispatched[-1].action=="raw_tank_withdraw" and dispatched[-1].destination==ids[1],"Exact stored lot dispatch")
	check(tanks.withdraw(dispatched[-1].transfer_id,0,0,day).ok and p.audit().valid and water.summary().conserved,"UI withdrawal preserves exact conservation")
	panel.update_selection({"raw_tank_boundary":false},ids[1],tanks.ui_view(ids[1],0,0,day))
	check(panel.transfer_button.disabled and panel.withdraw_button.disabled and panel.cancel_button.disabled,"Unsafe command boundary disables all buttons")
	panel.queue_free()
	var pending_transfer:=tanks.transfer(source_id,ids[0],3,0,0,day,tanks.serial+1)
	check(pending_transfer.ok,"Real finite transfer before freeze")
	var raw_before:int=p.available("rainwater")
	w.freezing=true;day+=1
	check(_tank_day(owner,water,tanks,day) and tanks.ui_view(ids[0],0,0,day).lots[0].status=="waiting" and not tanks.withdraw(pending_transfer.id,0,0,day).ok and int(p.available("rainwater"))==raw_before,"Frozen destination waits without teleporting or releasing stock")
	var frozen_existing:Dictionary=tanks.access_view(smallest,0,0,day)
	check(frozen_existing.stored>0 and not frozen_existing.ready and frozen_existing.withdrawable_lots==0 and str(frozen_existing.reason).contains("frozen"),"Already stored water can freeze without losing its ownership or offering withdrawal")
	w.freezing=false;day+=1
	check(_tank_day(owner,water,tanks,day) and tanks.view(ids[0]).stored==3 and tanks.withdraw(pending_transfer.id,0,0,day).ok and p.available("rainwater")==raw_before+3,"Thaw completes dated actual transfer and exact release")
	# Actual finite fixture fills the communal stock ceiling, not the tank.
	var remaining_lots:Array=tanks.ui_view(smallest,0,0,day).lots.filter(func(row):return row.status=="stored")
	check(not remaining_lots.is_empty(),"Actual stored lot available before destination capacity test")
	if remaining_lots.is_empty():quit(1);return
	var held_id:String=remaining_lots[0].id
	var fill_units:int=Production.MAX_STOCK-p.available("rainwater")
	check(fill_units>0 and p.credit_external("rainwater",fill_units,"fixture:raw-water:communal-capacity"),"Explicit finite communal stock-cap fixture")
	var pre_full_stock:Dictionary=p.snapshot();var pre_full_tank:Dictionary=tanks.snapshot()
	var full_destination:Dictionary=tanks.access_view(smallest,0,0,day)
	check(full_destination.stored>0 and not full_destination.ready and str(full_destination.reason).contains("Communal stock") and not tanks.withdrawal_quote(held_id,0,0,day).ok and not tanks.withdraw(held_id,0,0,day).ok,"No whole-lot release into saturated communal stock")
	check(not water.manual_collection_quote(source_id,0,0,day).ok and p.snapshot()==pre_full_stock and tanks.snapshot()==pre_full_tank,"Full communal stock blocks actual basin and tank access without custody mutation")
	check(p.reserve_inputs({"rainwater":p.available("rainwater")},"fixture:raw-water:restore-room") and p.consume_reservation("fixture:raw-water:restore-room"),"Explicit finite fixture consumption frees communal room")
	# The true production cap needs two free receipt slots, not just one.
	# Keep the original exact atomic rejection and last-slot test, now also
	# against the same real paid basin and stored tank receipts.
	var capped=p;var slots:int=capped.receipt_capacity_remaining();var baseline_pebbles:int=capped.available("river_pebble");var fill_ok:=true
	for n in range(slots-1):
		if not capped.credit_external("river_pebble",1,"ceiling:%d"%n):fill_ok=false;break
	check(fill_ok and capped.receipt_capacity_remaining()==1 and capped.available("river_pebble")==baseline_pebbles+slots-1,"Actual ledger with exactly one remaining receipt slot")
	check(water.manual_collection_quote(source_id,0,0,day).ok,"One free receipt permits an actual next manual collection")
	var revision:int=capped.economy_revision()
	var next_external:String=water._collection_id(water.collection_serial+1);var held_probe:="raw-water-tank:"+str(w.world_seed)+":ceiling-probe"
	check(not capped.credit_external_reserved("rainwater",1,next_external,held_probe) and capped.economy_revision()==revision and capped.available("rainwater")==0 and capped.reservation(held_probe).is_empty(),"Two-slot atomic rejection creates neither entry")
	check(capped.credit_external("river_pebble",1,"ceiling:last") and capped.audit().valid,"Final slot still usable after rejection")
	var pre_cap_water:Dictionary=water.snapshot()
	var blocked_collection:Dictionary=water.manual_collection_quote(source_id,0,0,day)
	check(not blocked_collection.ok and str(blocked_collection.reason).contains("receipt capacity") and not water.collect(source_id,1,0,0,day,water.collection_serial+1).ok and water.snapshot()==pre_cap_water,"Full receipt history blocks next manual collection even with finite liquid basin stock")
	check(tanks.withdrawal_quote(held_id,0,0,day).ok and tanks.withdraw(held_id,0,0,day).ok and capped.receipt_capacity_remaining()==0 and capped.audit().valid and water.summary().conserved,"Existing tank receipt can still release exactly once at full ledger without a new receipt")
	print("CITY_RAW_WATER_TANKS_QA checks=",tested," failures=",failed," transfers=",tanks.serial)
	quit(1 if failed else 0)
