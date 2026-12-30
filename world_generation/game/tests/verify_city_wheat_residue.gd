extends "res://game/tests/verify_city_crop_weather.gd"
## Actual farm owner, work/day machinery, construction and production stock.
## Climate fixture deliberately creates deterministic 20% weather damage;
## fixture stock is explicitly finite and only used to test capacity refusal.
func run()->void:
	catalog=Catalog.new();check(catalog.valid and catalog.has_resource(Farm.STRAW_RESOURCE),"Existing exact wheat straw catalog identity")
	def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var a:=fixture();var b:=fixture();var id:String=a.farms._cycle_id(1)
	check(a.farms.snapshot().schema==Farm.RESIDUE_SCHEMA and a.farms._residue_enabled(a.farms.rows[id]),"New planted wheat has exact residue policy")
	var prior:Dictionary=b.farms.snapshot();prior.schema=Farm.SCHEMA;prior.policy=Farm.POLICY;prior.erase("residue_legacy_cycles")
	var old:=Farm.new(b.world,b.stock,b.owner)
	check(old.restore(JSON.parse_string(JSON.stringify(prior)),b.day,b.stock.snapshot()) and old.snapshot()==prior and old.residue_legacy_cycles==1 and not old._residue_enabled(old.rows[id]),"Authentic current v2 active wheat migrated without retroactive residue or altered weather contract")
	b.farms=old
	var day:int=a.day
	while day<int(a.sown)+365:
		day+=1
		if not _day(a.owner,a.farms,day,1) or not _day(b.owner,b.farms,day,128):check(false,"Actual crop calendar advance");quit(1);return
		var r:Dictionary=a.farms.rows[id]
		if int(r.mature_day)>=0 and Calendar.season_slot(day) in Farm.CROPS.bread_wheat.harvest:
			check(a.farms.harvest(a.field,day).ok and b.farms.harvest(b.field,day).ok,"Completed mature wheat actual harvest order")
			break
	check(a.farms.rows[id].harvest_order_day==day and a.farms._straw_units(a.farms.rows[id])==320 and a.farms.rows[id].weather_damage_bp==2000,"Weather reduces 400 potential straw to 320 alongside unchanged grain calculation")
	check(a.stock.available("bread_wheat_straw")==0 and b.stock.available("bread_wheat_straw")==0,"No crop-derived straw prior to work")
	# Fill exact straw capacity with a separately recorded stock fixture;
	# both outputs must wait, even when grain alone would fit.
	check(a.stock.credit_external(Farm.STRAW_RESOURCE,Production.MAX_STOCK,"fixture:full_straw_capacity"),"Finite full straw destination fixture")
	var pregrain:int=a.stock.available("bread_wheat")
	var grain_receipt:String=a.farms._harvest_receipt(id);var straw_receipt:String=a.farms._straw_receipt(id)
	day+=1;check(_day(a.owner,a.farms,day,1) and _day(b.owner,b.farms,day,128),"Actual harvest labor while second lane is full")
	var blocked:Dictionary=a.farms.rows[id]
	check(int(blocked.harvest_work)==400 and int(blocked.harvest_day)==-1 and a.stock.available("bread_wheat")==pregrain and a.stock.available(Farm.STRAW_RESOURCE)==Production.MAX_STOCK and a.farms.expected_external_ids().is_empty(),"Full straw capacity prevents partial grain credit or premature completion")
	var stock_full:Dictionary=a.stock.snapshot();var rev:int=a.stock.economy_revision()
	check(not a.stock.commit_wheat_harvest(grain_receipt,960,320) and a.stock.snapshot()==stock_full and a.stock.economy_revision()==rev,"Atomic owner rejects full destination without mutation")
	check(not a.stock.commit_wheat_harvest(grain_receipt,960,321) and a.stock.snapshot()==stock_full,"Mismatched quantity refused before either credit")
	check(not a.stock.commit_wheat_harvest("farm:763:FIELD-CYCLE-00512:harvest",960,320) and a.stock.snapshot()==stock_full,"Missing exact consumed seed receipt denied")
	var save:Dictionary=a.farms.snapshot();var loaded:=Farm.new(a.world,a.stock,a.owner)
	check(loaded.restore(JSON.parse_string(JSON.stringify(save)),day,stock_full) and loaded.snapshot()==save,"Actual capacity-blocked completed work survives restore with no outputs")
	a.farms=loaded
	# Create exactly enough room by a real finite-consumption stock receipt.
	check(a.stock.reserve_inputs({Farm.STRAW_RESOURCE:320},"fixture:consume_straw_to_free_space") and a.stock.consume_reservation("fixture:consume_straw_to_free_space"),"Actual destination room freed through owning ledger")
	day+=1;check(_day(a.owner,a.farms,day,128) and _day(b.owner,b.farms,day,128),"Next eligible calendar boundary commits only once")
	var final:Dictionary=a.stock.snapshot();var grain:Dictionary=final.external.get(grain_receipt,{});var straw:Dictionary=final.external.get(straw_receipt,{})
	check(a.farms.harvested_units(id)==960 and grain.get("quantity")==960 and straw.get("quantity")==320 and grain.get("hour")==day*24 and straw.get("hour")==day*24 and a.stock.available("bread_wheat")==pregrain+960 and a.stock.available(Farm.STRAW_RESOURCE)==Production.MAX_STOCK,"Actual pair credited atomically after capacity opened: 960 grain + 320 straw")
	check(a.farms.expected_external_ids()==[grain_receipt,straw_receipt] and a.stock.audit().valid,"Actual ordered receipt pair and reconciled stock")
	check(not a.stock.commit_wheat_harvest(grain_receipt,960,320) and a.stock.snapshot()==final and not a.farms.harvest(a.field,day).ok,"Replay or duplicate user harvest cannot mint output")
	var now:Dictionary=a.farms.snapshot();loaded=Farm.new(a.world,a.stock,a.owner)
	check(loaded.restore(JSON.parse_string(JSON.stringify(now)),day,final) and loaded.snapshot()==now,"Completed v3 exact receipt roundtrip")
	var tampered:Dictionary=final.duplicate(true);tampered.external[straw_receipt].quantity=321
	check(not loaded.restore(now,day,tampered),"Forged straw quantity rejected")
	tampered=final.duplicate(true);tampered.external[straw_receipt].hour-=24
	check(not loaded.restore(now,day,tampered),"Forged independent straw timing rejected")
	tampered=final.duplicate(true);tampered.external.erase(straw_receipt)
	check(not loaded.restore(now,day,tampered),"Missing half of atomic receipt rejected")
	var downgraded:=now.duplicate(true);downgraded.schema=Farm.SCHEMA;downgraded.policy=Farm.POLICY;downgraded.erase("residue_legacy_cycles")
	check(not loaded.restore(downgraded,day,final),"Cannot reinterpret current credited straw as former schema")
	check(b.farms.harvested_units(id)==960 and b.stock.available(Farm.STRAW_RESOURCE)==0 and b.farms.expected_external_ids().size()==1 and b.farms.snapshot().schema==Farm.SCHEMA and b.stock.audit().valid,"Authentic v2 existing wheat remains weather-adjusted grain only, not retroactive straw")
	var legacy_done:Dictionary=b.farms.snapshot();var old_done:=Farm.new(b.world,b.stock,b.owner)
	check(old_done.restore(JSON.parse_string(JSON.stringify(legacy_done)),day,b.stock.snapshot()) and old_done.snapshot()==legacy_done,"Actual progressed complete v2 crop history retains exact schema")
	b.farms=old_done
	# The next planted wheat cycle after v2 migration must actually get the
	# new co-product, not just advertise a forecast.
	var next_day:=day
	while next_day<day+366 and Calendar.season_slot(next_day) not in Farm.CROPS.bread_wheat.sow:
		next_day+=1
		if not _day(b.owner,b.farms,next_day,128):check(false,"Advance old farm to next legal spring");quit(1);return
	check(b.farms.sow(b.field,"bread_wheat",next_day,["wood.basic"],"Neolithic").ok,"New real planting cycle after legacy migration")
	var second:String=b.farms._cycle_id(2)
	check(b.farms.snapshot().schema==Farm.RESIDUE_SCHEMA and b.farms.residue_legacy_cycles==1 and not b.farms._residue_enabled(b.farms.rows[id]) and b.farms._residue_enabled(b.farms.rows[second]),"Old cycle remains grandfathered; new cycle policy persisted independently")
	var limit:=next_day+400
	while next_day<limit:
		next_day+=1
		if not _day(b.owner,b.farms,next_day,64):check(false,"Actual subsequent farm cycle");quit(1);return
		var r:Dictionary=b.farms.rows[second]
		if int(r.mature_day)>=0 and int(r.harvest_order_day)<0 and Calendar.season_slot(next_day) in Farm.CROPS.bread_wheat.harvest:check(b.farms.harvest(b.field,next_day).ok,"Actual second mature wheat harvest ordered")
		if int(r.harvest_day)>=0:break
	check(b.farms.harvested_units(second)==1200 and b.stock.available(Farm.STRAW_RESOURCE)==400 and b.farms.expected_external_ids().size()==3 and b.stock.audit().valid,"Actual new post-migration crop: 1200 grain + 400 straw; old single receipt intact")
	old_done=Farm.new(b.world,b.stock,b.owner)
	check(old_done.restore(JSON.parse_string(JSON.stringify(b.farms.snapshot())),next_day,b.stock.snapshot()) and old_done.snapshot()==b.farms.snapshot(),"Mixed v2/v3 history restores exactly")
	# Spend harvested straw in an exact existing starter cottage cost; no
	# straw fixture credit on this migrated owner's ledger.
	var cottage:Dictionary=b.owner.definition("BLD-000011")
	check(cottage.name=="Wattle-and-Daub Cottage" and int(cottage.stages[2].materials.get(Farm.STRAW_RESOURCE,0))==22,"Exact canonical cottage residue requirement")
	for i in cottage.stages.size():
		for resource in cottage.stages[i].materials:
			if resource!=Farm.STRAW_RESOURCE:check(b.stock.credit_external(resource,int(cottage.stages[i].materials[resource]),"fixture:cottage_other:"+str(i)+":"+resource),"Finite other construction input "+resource)
	var point:Array=b.world.from_global_meters(750300,751000)
	var placed:Dictionary=b.owner.place(cottage.id,point[0],point[1],next_day,cottage.techs,true,"Neolithic")
	if not check_result(placed):quit(1);return
	var instance:String=placed.instance.id
	check(b.owner.set_crew(instance,8).ok,"Actual cottage construction labor")
	for i in range(1,40):
		next_day+=1
		if not _day(b.owner,b.farms,next_day,128):check(false,"Actual cottage work calendar");quit(1);return
		if b.owner.is_operational(instance):break
	var cost:Dictionary=b.stock.reservation("build:"+instance+":stage:2")
	check(b.owner.is_operational(instance) and cost.get("status")=="consumed" and int(cost.get("requirements",{}).get(Farm.STRAW_RESOURCE,0))==22 and b.stock.available(Farm.STRAW_RESOURCE)==378 and b.stock.audit().valid,"Actual starter cottage consumes 22 of 400 harvested straw, leaving 378")
	print("WHEAT_RESIDUE_METRICS damaged_grain=960 straw=320 old_v2_straw=0 next_grain=1200 next_straw=400 atomic_capacity_refusal=true")
	print("CITY_WHEAT_RESIDUE_QA checks=",tested," failures=",failed);quit(1 if failed else 0)

func check_result(placed:Dictionary)->bool:
	check(bool(placed.get("ok",false)),"Actual candidate cottage placed: "+str(placed.get("reason","")))
	return bool(placed.get("ok",false))
