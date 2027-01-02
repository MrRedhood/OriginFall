extends "res://game/tests/verify_city_local_haul.gd"
const HaulUI=preload("res://game/scripts/city_haul_panel.gd")

func run()->void:
	catalog=Catalog.new()
	def_data=Assets.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var stock:=Production.new(catalog);var owner=make(world,stock)
	var src:=depot(owner,stock,Assets.LOADING,0)
	var dst:=depot(owner,stock,Assets.TERMINAL,140)
	if src.is_empty() or dst.is_empty():quit(1);return
	var haul:=Haul.new(world,stock,owner,owner._basket_storage)
	for n in range(1,4):
		for id in Assets.vehicle(Assets.SLEDGE).materials:
			check(stock.credit_external(id,int(Assets.vehicle(Assets.SLEDGE).materials[id]),"fixture:replenish:carrier:%d:%s"%[n,id]),"Finite paid assembly inputs")
		var made:Dictionary=haul.assemble(src,Assets.SLEDGE,0,0,owner.current_day(),n,techs,"Stone Age")
		check(made.ok,"Real paid carrier")
		step(owner,haul,["porter:%d"%n])
	for n in 3:deposit(owner,stock,src,"river_gravel",12,"replenish-%d"%n)
	deposit(owner,stock,src,"river_gravel",5,"replenish-tail")
	var day:int=owner.current_day()
	var before:=haul.snapshot()
	check(before.schema==Haul.SCHEMA and not before.has("replenishment"),"Legacy no-policy snapshot unchanged")
	check(not haul.set_replenishment(src,dst,"river_gravel",321,5,0,0,day).ok,"Reject target beyond destination capacity")
	check(not haul.set_replenishment(src,dst,"river_gravel",24,161,0,0,day).ok,"Reject reserve above source capacity")
	check(not haul.set_replenishment(src,dst,"unknown_resource",24,5,0,0,day).ok,"Reject unsupported resource")
	check(not haul.set_replenishment(src,dst,"river_gravel",24,5,500/world.radius,0,day).ok,"Reject distant command")
	world.blocked=true
	check(not haul.set_replenishment(src,dst,"river_gravel",24,5,0,0,day).ok,"Reject unsafe initial corridor")
	world.blocked=false
	check(haul.snapshot()==before,"Invalid policies leave state unchanged")
	# Actual touch panel issues the standing instruction using real authority.
	var calls:Array=[]
	var provider:=func()->Dictionary:
		var d:int=owner.current_day()
		return {"ok":true,"haul":haul.view(d),"endpoints":[owner.local_cache_view(src,0,0,d),owner.local_cache_view(dst,0,0,d)]}
	var quote:=func(cmd:Dictionary)->Dictionary:
		if cmd.action=="haul_request_quote":return haul.haul_quote(cmd.source,cmd.destination,cmd.lot_id,cmd.vehicle_id,0,0,owner.current_day(),null,cmd.get("retain_units",0))
		return {"ok":false}
	var dispatch:=func(cmd:Dictionary)->Dictionary:
		calls.append(cmd.duplicate(true))
		if cmd.action=="haul_replenish_set":return haul.set_replenishment(cmd.source,cmd.destination,cmd.resource,cmd.target,cmd.retain,0,0,owner.current_day())
		if cmd.action=="haul_replenish_remove":return haul.remove_replenishment(cmd.rule_id,owner.current_day())
		return {"ok":false}
	var panel:=HaulUI.new()
	root.add_child(panel);panel.bind(provider,quote,dispatch);panel.open_panel();panel.set_mobile_touch_style(48,15)
	panel.reserve_picker.select(2);panel.reserve_picker.item_selected.emit(2)
	panel.replenish_target_picker.select(5)
	check(not panel.replenish_button.disabled and panel.replenish_button.custom_minimum_size.y>=48 and panel.replenish_target_picker.custom_minimum_size.y>=48,"Usable real touch controls for reserve and target")
	panel.replenish_button.pressed.emit()
	var key:=haul._rule_key(src,dst,"river_gravel")
	check(calls.size()==1 and calls[0]=={"api":1,"action":"haul_replenish_set","source":src,"destination":dst,"resource":"river_gravel","target":24,"retain":5},"Explicit opt-in exact route command")
	check(haul.snapshot().schema==Haul.REPLENISH_SCHEMA and haul.jobs.is_empty() and "target 24" in panel.replenish_details.text,"Policy persists and does not book immediate work")
	var peer:=load_peer(owner,stock,haul)
	check(peer[2].snapshot()==haul.snapshot(),"Exact policy save/load")
	for field in ["target","retain","resource","source","created_day"]:
		var invalid:=haul.snapshot()
		invalid.replenishment[key][field]="forged"
		check(not peer[2].restore(invalid,day),"Reject corrupt policy "+field)
	check(peer[2].snapshot()==haul.snapshot(),"Failed policy restores preserve valid state")
	# A blocked subsequent day schedules nothing. Repeated same-day call
	# cannot enqueue another shift.
	world.blocked=true
	step(owner,haul,[]);step(peer[0],peer[2],[])
	check(haul.jobs.is_empty(),"Flooded route pauses auto booking")
	world.blocked=false
	step(owner,haul,[]);step(peer[0],peer[2],[])
	check(haul.jobs.size()==2 and haul.jobs["HAUL-00000001"].status=="queued" and haul.jobs["HAUL-00000002"].status=="queued","Two actual paid idle carriers reserve target on first completed day")
	check(haul.advance_day(owner.current_day(),[]).replayed and haul.jobs.size()==2,"Same-day repeated calendar cannot book another job")
	check(owner.local_cache_view(dst,0,0,owner.current_day()).incoming==24 and owner._basket_storage.haul_unlocked_units(src,"river_gravel")==17,"Destination capacity and exact distinct whole source lots committed")
	step(owner,haul,["porter:1","porter:2"]);step(peer[0],peer[2],["porter:1","porter:2"])
	check(haul.jobs.size()==2 and haul.jobs["HAUL-00000001"].status=="outbound" and haul.jobs["HAUL-00000002"].status=="outbound","Both independently paid carriers begin only with actual named workers")
	step(owner,haul,["porter:1","porter:2"]);step(peer[0],peer[2],["porter:1","porter:2"])
	check(haul.jobs.size()==2 and owner._basket_storage.haul_unlocked_units(src,"river_gravel")==17,"Incoming target already covered, no third shipment")
	for n in 2:
		step(owner,haul,["porter:1","porter:2"]);step(peer[0],peer[2],["porter:1","porter:2"])
	check(haul.jobs["HAUL-00000001"].status=="delivered" and haul.jobs["HAUL-00000002"].status=="delivered" and owner._basket_storage.haul_unlocked_units(dst,"river_gravel")==24,"Actual journeys deliver stock target without overfill")
	check(haul.snapshot()==peer[2].snapshot() and stock.snapshot()==peer[1].snapshot(),"Deterministic continued policy and cargo ownership after save")
	# Actual withdrawal makes destination deficient again. The third
	# carrier remains at source and is available, not teleported back.
	for pair in [[owner,haul],[peer[0],peer[2]]]:
		var result:Dictionary=pair[0].transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":dst,"lot_id":pair[1].jobs["HAUL-00000001"].delivery_receipt},0,0,pair[0].current_day())
		check(result.ok,"Actual destination withdrawal")
	step(owner,haul,[]);step(peer[0],peer[2],[])
	check(haul.jobs.size()==3 and haul.jobs["HAUL-00000003"].vehicle_id=="CARRIER-00000003" and owner._basket_storage.haul_unlocked_units(src,"river_gravel")==5,"Actual third idle carrier replenishes after withdrawal; retain five units")
	panel.refresh(true)
	check("Target already covered" in panel.replenish_details.text and not panel.remove_replenish_button.disabled,"Actual incoming target and stop control visible")
	panel.remove_replenish_button.pressed.emit()
	check(calls[-1].action=="haul_replenish_remove" and not haul.snapshot().has("replenishment") and haul.jobs["HAUL-00000003"].status=="queued","Removing rule does not destroy queued cargo")
	check(peer[2].remove_replenishment(key,peer[0].current_day()).ok,"Same explicit removal on restored branch")
	for n in 3:
		step(owner,haul,["porter:3"]);step(peer[0],peer[2],["porter:3"])
	check(haul.jobs.size()==3 and haul.jobs["HAUL-00000003"].status=="delivered" and owner._basket_storage.haul_unlocked_units(dst,"river_gravel")==24,"Existing job completes through ordinary paid travel after removal")
	check(stock.audit().valid and haul.snapshot()==peer[2].snapshot() and stock.snapshot()==peer[1].snapshot(),"Final no-rule legacy schema and every receipt conserved")
	# Available stock cannot summon a vehicle parked at the opposite depot.
	var spent:Dictionary=owner.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":dst,"lot_id":haul.jobs["HAUL-00000002"].delivery_receipt},0,0,owner.current_day())
	check(spent.ok,"Actual withdrawal creates deficit again")
	deposit(owner,stock,src,"river_gravel",12,"no-carrier")
	check(haul.set_replenishment(src,dst,"river_gravel",24,5,0,0,owner.current_day()).ok,"Explicit route again with surplus stock")
	step(owner,haul,["porter:1","porter:2","porter:3"])
	check(haul.jobs.size()==3 and owner._basket_storage.haul_unlocked_units(src,"river_gravel")==17,"No idle carrier at source: no fabricated return or new trip")
	check(haul.remove_replenishment(key,owner.current_day()).ok,"Remove waiting route")
	var accepted:Array=[]
	for res in catalog.resource_ids():
		if not owner._basket_storage.haul_accepts_resource(stock,Assets.LOADING,res) or not owner._basket_storage.haul_accepts_resource(stock,Assets.TERMINAL,res):continue
		var enabled:Dictionary=haul.set_replenishment(src,dst,res,1,0,0,0,owner.current_day())
		if accepted.size()<Haul.MAX_REPLENISH_RULES:
			check(enabled.ok,"Bounded actual resource rule")
			accepted.append(haul._rule_key(src,dst,res))
		else:
			check(not enabled.ok,"Seventeenth real resource rule fails closed");break
	check(accepted.size()==Haul.MAX_REPLENISH_RULES and haul.snapshot().replenishment.size()==Haul.MAX_REPLENISH_RULES,"Exactly bounded rule capacity")
	for id in accepted:check(haul.remove_replenishment(id,owner.current_day()).ok,"Explicit rule removal")
	panel.queue_free()
	print("CITY_HAUL_REPLENISH_QA checks=",tested," failures=",failed," retained=5 target=24 trips=3")
	quit(1 if failed else 0)
