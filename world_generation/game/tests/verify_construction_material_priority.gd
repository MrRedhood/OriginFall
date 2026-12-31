extends "res://game/tests/verify_named_work_priority.gd"
const MaterialMoney=preload("res://game/scripts/city_citizen_money.gd")

func _registry(world,stock,owner,day:int,limit:int)->Registry:
	var camp:=Camp.new();camp.populate(0,0)
	var survival:=Survival.new(world,stock,owner,camp)
	var c:=Career.new(world,owner)
	var registry:=Registry.new();registry.day=day
	for person in survival.all_residents():
		if c.willing(person.entity_id,"builder"):
			registry.people.append(person)
			if registry.people.size()==limit:break
	return registry

func _prepare(world,owner,stock,registry,day:int):
	var c:=Career.new(world,owner)
	check(c.restore({},day-1,registry) and c.prepare_workday(day,registry,stock),"Actual willing worker plan at ordinary day boundary")
	return c

func _partial(owner,day:int)->bool:
	for i in 10000:
		var r:Dictionary=owner.advance_calendar(day,1)
		if not r.ok:return false
		var pending:Dictionary=owner.snapshot().pending
		if not pending.is_empty() and int(pending.cursor)==1:return true
	return false

func _paid_stage(stock,id:String)->Dictionary:return stock.reservation("build:"+id+":stage:0")
func _staged(owner,ids:Array)->Array:
	var out:Array=[]
	for id in ids:out.append(int(owner.get_instance(id).stage_index))
	return out

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	var world:=FixtureWorld.new();world.radius=10240.0
	var stock=Production.new(catalog);var owner=make(world,stock,0,3)
	var ids:Array=[]
	for i in 3:
		var r:Dictionary=owner.place("BLD-000001",0,float(80*i)/world.radius,0,[])
		if not r.ok:quit(1);return
		ids.append(str(r.instance.id))
		check(int(r.instance.crew)==1,"Actual same-scope requested project crew")
	check(stock.credit_external("river_pebble",6,"fixture:priority:finite-pebbles"),"Only one exact original stage can be funded")
	var default_stock:Dictionary=stock.snapshot();var default_buildings:Dictionary=owner.snapshot()
	var registry:=_registry(world,stock,owner,0,3)
	check(registry.people.size()==3,"Three distinct actual willing resident identities")
	if registry.people.size()!=3:quit(1);return
	var money:=MaterialMoney.new(world,owner);var before_money:Dictionary=money.snapshot()
	check(priority(owner,ids[0],0,0,1).ok and priority(owner,ids[1],2,0,1).ok and priority(owner,ids[2],2,0,1).ok,"Explicit low older site and two high sites")
	check(stock.snapshot()==default_stock and money.snapshot()==before_money,"Changing priority never moves stock or charges OriginCoin")
	var prioritized_stock:Dictionary=stock.snapshot();var prioritized_buildings:Dictionary=owner.snapshot()
	var fast:=cloned(world,prioritized_stock,prioritized_buildings)
	var normal:=cloned(world,default_stock,default_buildings)
	var career=_prepare(world,owner,stock,registry,1)
	var fast_career=_prepare(world,fast[1],fast[0],registry,1)
	var norm_career=_prepare(world,normal[1],normal[0],registry,1)
	for pair in [[career,ids],[fast_career,ids],[norm_career,ids]]:
		var plan:Dictionary=pair[0].snapshot().plan.jobs
		for id in pair[1]:check(plan["builder:"+str(id)].people.size()==1,"Every competing project has an actual willing crew, not labor scarcity")
	if not _partial(owner,1):quit(1);return
	var pending:Dictionary=owner.snapshot().pending
	check(pending.order_policy==owner.MATERIAL_PRIORITY_ORDER and pending.ids==[ids[1],ids[2],ids[0]] and pending.cursor==1,"Frozen priority/stable-ID order at interrupted cursor")
	check(_staged(owner,ids)==[0,1,0] and _paid_stage(stock,ids[1]).status=="consumed" and stock.available("river_pebble")==0,"First high project's actual owner consumed all six finite units")
	check(_paid_stage(stock,ids[0]).is_empty() and _paid_stage(stock,ids[2]).is_empty(),"No early debit at either waiting project")
	check(not priority(owner,ids[0],2,0,0).ok,"Cannot change queue while workday in progress")
	var frozen_stock:Dictionary=JSON.parse_string(JSON.stringify(stock.snapshot(),"",true,true))
	var frozen_c:Dictionary=JSON.parse_string(JSON.stringify(owner.snapshot(),"",true,true))
	var peer:=cloned(world,frozen_stock,frozen_c);var peer_c:=Career.new(world,peer[1])
	check(peer_c.restore(JSON.parse_string(JSON.stringify(career.snapshot(),"",true,true)),0,registry,null,null,null,peer[0]) and peer_c.apply_workday(1,peer[0]),"Interrupted named-workday restore")
	var before_bad:Dictionary=peer[1].snapshot()
	for tamper in [0,1,2]:
		var bad:Dictionary=frozen_c.duplicate(true)
		if tamper==0:bad.pending.ids=[ids[2],ids[1],ids[0]]
		elif tamper==1:bad.pending.order_policy="unrecognized"
		else:bad.pending.ids=[ids[1],ids[1],ids[0]]
		check(not peer[1].restore(bad) and peer[1].snapshot()==before_bad,"Reject forged priority cursor/order without changing restored owner")
	check(advance(owner,1,1,true) and advance(peer[1],1,1,true) and advance(fast[1],1,128,true),"Real priority owner completes across distinct work budgets and interrupted save")
	check(owner.snapshot()==peer[1].snapshot() and owner.snapshot()==fast[1].snapshot() and stock.snapshot()==peer[0].snapshot() and stock.snapshot()==fast[0].snapshot(),"Exact state and stock replay; no double consumption")
	check(_staged(owner,ids)==[0,1,0] and stock.audit().valid and stock.available("river_pebble")==0,"Only one high site funded; other high ties lose stable ID order")
	check(career.finish_base_work(1,stock) and career.record_hunt(1,false),"Actual stage work receipt reconciled")
	career.authorize_water(1,0);check(career.record_water(1,null) and career.advance_day(1,registry,null,null).ok,"Actual named work commit")
	check(career.view().current_counts.builder==1,"Only funded project records a completed worker shift")
	if not _partial(normal[1],1):quit(1);return
	check(_staged(normal[1],ids)==[1,0,0] and not normal[1].snapshot().pending.has("order_policy"),"Normal ordering keeps original ID-order pending shape")
	# Emulate pre-change checkpoint from actual prior ID-order work and the
	# exact previously-supported priority preferences (old owner sorted IDs).
	var legacy:Dictionary=normal[1].snapshot()
	legacy.work_priorities=prioritized_buildings.work_priorities.duplicate(true)
	var old_peer:=cloned(world,normal[0].snapshot(),legacy)
	var old_career:=Career.new(world,old_peer[1])
	check(old_career.restore(norm_career.snapshot(),0,registry,null,null,null,old_peer[0]) and old_career.apply_workday(1,old_peer[0]),"Legacy partly observed ID-order day retains old actual authorization")
	check(advance(old_peer[1],1,128,true) and _staged(old_peer[1],ids)==[1,0,0] and old_peer[0].audit().valid,"Legacy queue finishes without reranking or replacing consumed materials")
	check(old_peer[0].reservation("build:"+ids[0]+":stage:0").status=="consumed" and old_peer[0].available("river_pebble")==0,"Existing paid legacy receipt preserved exactly")
	# Independent actual multi-day stage with an already held material lot.
	var hold_stock=Production.new(catalog);var hold_owner=make(world,hold_stock,0,2)
	var h:Array=[]
	for idx in 2:
		var r:Dictionary=hold_owner.place("BLD-000021",0,float(240+80*idx)/world.radius,0,["stone_tools"])
		if not r.ok:quit(1);return
		h.append(str(r.instance.id))
	check(hold_stock.credit_external("oak_branch",8,"fixture:priority:held-branch") and hold_stock.credit_external("river_pebble",2,"fixture:priority:held-stone"),"Only one exact original stand-and-anchor bill")
	var hreg:=_registry(world,hold_stock,hold_owner,0,2);var hcareer=_prepare(world,hold_owner,hold_stock,hreg,1)
	check(advance(hold_owner,1,128,true) and _paid_stage(hold_stock,h[0]).status=="reserved" and hold_owner.get_instance(h[0]).stage_labor>0,"Older site already has exact valid paid escrow")
	var held:Dictionary=_paid_stage(hold_stock,h[0]);hreg.day=1
	check(hcareer.finish_base_work(1,hold_stock) and hcareer.record_hunt(1,false),"First workday recorded");hcareer.authorize_water(1,0);check(hcareer.record_water(1,null) and hcareer.advance_day(1,hreg,null,null).ok,"First actual named day committed")
	check(priority(hold_owner,h[0],0,1,1).ok and priority(hold_owner,h[1],2,1,1).ok and _paid_stage(hold_stock,h[0])==held,"Changing priority cannot move an existing held receipt")
	check(hcareer.prepare_workday(2,hreg,hold_stock) and advance(hold_owner,2,1,true),"Second day real priority queue")
	check(_paid_stage(hold_stock,h[0]).status=="consumed" and _paid_stage(hold_stock,h[1]).is_empty() and hold_stock.audit().valid,"New High cannot steal reserved stock; Low finishes own escrow exactly once")
	print("CONSTRUCTION_MATERIAL_PRIORITY_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
