extends "res://game/tests/verify_city_citizen_families.gd"
const Gear=preload("res://game/scripts/city_thermal_clothing.gd")

func clone(a:Dictionary)->Dictionary:
	var stock:=Production.new(catalog);var owner=make(a.world,stock,0,2);owner.assign_camp(a.camp.point)
	var city:=Survival.new(a.world,stock,owner,a.camp)
	# Old controlled huge-sphere fixture geometry is cloned raw to avoid its
	# existing sub-ULP decimal drift, while actual stock and survival roundtrip.
	var ok:bool=stock.restore(JSON.parse_string(JSON.stringify(a.stock.snapshot(),"",true,true))) and owner.restore(a.owner.snapshot()) and city.restore(JSON.parse_string(JSON.stringify(a.survival.snapshot(),"",true,true)),a.survival.last_day,stock.snapshot())
	check(ok,"Actual finite stock, completed housing, relationships and family authority clone")
	return {"world":a.world,"stock":stock,"owner":owner,"camp":a.camp,"survival":city} if ok else {}

func drain(a:Dictionary,keep:int)->bool:
	for resource in ["hazelnut","spring_water"]:
		var count:int=a.stock.available(resource)-keep
		if count<0:return false
		if count>0 and (not a.stock.reserve_inputs({resource:count},"fixture:shortage:"+resource+":"+str(a.survival.last_day)) or not a.stock.consume_reservation("fixture:shortage:"+resource+":"+str(a.survival.last_day))):return false
	return true

func state(a:Dictionary)->String:return JSON.stringify([a.survival.snapshot(),a.stock.snapshot(),a.owner.snapshot()],"",true,true).sha256_text()

func actual_shortage(a:Dictionary,label:String)->bool:
	var legacy:=clone(a);var priority:=clone(a)
	if legacy.is_empty() or priority.is_empty():return false
	var day:int=a.survival.last_day;var city=priority.survival
	var ids:Array=[]
	for id in city.states:
		if int(city.states[id].death_day)<0:ids.append(id)
	var risk:Array=ids.filter(func(id):return city._vulnerable(id,day+1))
	check(not risk.is_empty() and risk.size()<ids.size(),label+" actual vulnerable family cohort")
	check(ids.all(func(id):return int(city.states[id].hunger)==0 and int(city.states[id].thirst)==0),label+" equal actual existing deprivation")
	var old_order:Array=city._order(ids,"hunger",day+1);var old_first:String=old_order[0]
	if old_first in risk:check(false,label+" fixture needs ordinary first non-vulnerable recipient");return false
	var before_stock:Dictionary=priority.stock.snapshot()
	check(city.set_vulnerable_ration_priority(true,day),"Actual settled owner opts in")
	check(priority.stock.snapshot()==before_stock and city.snapshot().schema==5 and city.snapshot().vulnerable_rations,"Opt-in only persists future policy without stock change")
	var raw:Dictionary=JSON.parse_string(JSON.stringify(city.snapshot(),"",true,true));var peer:=Survival.new(priority.world,priority.stock,priority.owner,priority.camp)
	check(peer.restore(raw,day,priority.stock.snapshot()) and peer.snapshot()==city.snapshot(),"Exact schema5 actual family prior save restore")
	for value in [false,1,"true"]:
		var bad:=raw.duplicate(true);bad.vulnerable_rations=value
		check(not peer.restore(bad,day,priority.stock.snapshot()),"Reject malformed policy type/value")
	var wrong:=raw.duplicate(true);wrong.schema=3
	check(not peer.restore(wrong,day,priority.stock.snapshot()),"Reject old schema with unrecognized priority field")
	var unknown:=raw.duplicate(true);unknown.erase("vulnerable_rations")
	check(not peer.restore(unknown,day,priority.stock.snapshot()),"Reject schema5 missing priority fact")
	var abundant:Dictionary=city._allocate(ids,city._water_ids,"thirst",day+1)
	check(abundant==legacy.survival._allocate(ids,legacy.survival._water_ids,"thirst",day+1),"No priority or safe-water lot reordering when all receive rations")
	var other:String=old_first;city.states[other].hunger=3;city.states[other].thirst=2
	check(city._order(ids,"hunger",day+1,true)[0]==other and city._order(ids,"thirst",day+1,true)[0]==other,"Greater existing adult deprivation beats all equal vulnerable candidates")
	city.states[other].hunger=0;city.states[other].thirst=0
	var order:Array=city._order(ids,"hunger",day+1,true)
	check(order[0] in risk and order.filter(func(id):return id in risk)==old_order.filter(func(id):return id in risk),"Risk priority only reorders groups, exact rotating tie order retained within group")
	check(city._sheltered(ids,day+1,20.0)==legacy.survival._sheltered(ids,day+1,20.0) and city._order(ids,"cold",day+1)==legacy.survival._order(ids,"cold",day+1),"Shelter and thermal ordering unchanged")
	if not drain(legacy,1) or not drain(priority,1):check(false,"Actual fixture drains finite stocks to one food and water");return false
	var restored:=clone(priority)
	if restored.is_empty():return false
	var b:=step(legacy,day+1);var c:=step(priority,day+1)
	if b.is_empty() or c.is_empty():return false
	check(advance(restored.owner,day+1,1,true) and restored.survival.advance_day(day+1).ok and state(restored)==state(priority),"Budget1/512 exact post-shortage state with real paid receipt")
	var actual:String=order[0]
	check((city.families.age_days(actual,day+1)<Families.ADULT_DAYS) if label=="actual born children" else city.families.gestations.has(actual),"Actual named target is the asserted natural family cohort")
	check(int(legacy.survival.states[old_first].hunger)==0 and int(legacy.survival.states[actual].hunger)==1 and int(legacy.survival.states[actual].thirst)==1,"Default actual finite ration left vulnerable equal-need resident unfed")
	check(int(city.states[actual].hunger)==0 and int(city.states[actual].thirst)==0 and int(city.states[old_first].hunger)==1 and int(city.states[old_first].thirst)==1,"Opt-in changes actual paid finite ration recipient only")
	var receipt_id:String=city._receipt(day+1)
	check(priority.stock.reservation(receipt_id).requirements=={"hazelnut":1,"spring_water":1} and priority.stock.snapshot()==legacy.stock.snapshot(),"Identical one food and water receipt and conserved production stocks")
	check(priority.stock.audit().valid and city.living_count()==legacy.survival.living_count(),"No manufactured supplies, births, deaths or immunity")
	var q:Dictionary=city.vulnerable_ration_view()
	check(q.enabled and q.vulnerable==risk.size() and q.vulnerable_hunger==risk.size()-1 and q.vulnerable_thirst==risk.size()-1,"Actual current vulnerable need counts after paid shortage")
	var paid_stock:Dictionary=priority.stock.snapshot();var paid_state:Dictionary=city.snapshot()
	check(city.set_vulnerable_ration_priority(false,day+1) and city.snapshot().schema==3 and not city.snapshot().has("vulnerable_rations"),"Disable restores prior persistence shape")
	var downgraded:Dictionary=city.snapshot();paid_state.schema=3;paid_state.erase("vulnerable_rations")
	check(downgraded==paid_state and priority.stock.snapshot()==paid_stock and peer.restore(downgraded,day+1,paid_stock),"Disable preserves exact consumed stock, all citizen states and historical receipts")
	print("VULNERABLE_RATION_EVIDENCE ",JSON.stringify({"cohort":label,"day":day+1,"risk":risk.size(),"legacy":old_first,"priority":actual,"food":1,"water":1,"state_sha":state(priority)}))
	return true

func run()->void:
	catalog=Catalog.new();def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var a:=fixture(true);var city=a.survival
	check(city.snapshot().schema==3 and not city.vulnerable_ration_view().enabled and city.vulnerable_ration_view().vulnerable==0,"No invented risk group or enabled policy in original camp")
	var pregnancy:=false;var birth:=false
	for day in range(1,1081):
		var r:=step(a,day)
		if r.is_empty() or not r.ok:quit(1);return
		var risks:Dictionary=city.vulnerable_ration_view();var alive:Array=city.states.keys()
		var first:String=city._order(alive,"hunger",day+1)[0]
		if not pregnancy and risks.pregnant>0 and not city._vulnerable(first,day+1):
			pregnancy=actual_shortage(a,"actual voluntary pregnancy")
			if not pregnancy:quit(1);return
		if pregnancy and not birth and risks.children>0 and not city._vulnerable(first,day+1):
			birth=actual_shortage(a,"actual born children")
			if not birth:quit(1);return
		if pregnancy and birth:break
	check(pregnancy and birth,"Autonomous natural family progression produces both real target cohorts")
	# Explicit synthetic elder comparator only: not a natural ageing, save,
	# or demographic claim. Existing living adult reaches exact 60-year band.
	var person:String=city.states.keys()[0];var p:Dictionary=city.families.people[person];var stamp:int=city.last_day
	var original:Dictionary=p.duplicate(true);p.age_base=60*365-1;p.age_origin_day=stamp
	check(not city._vulnerable(person,stamp) or city.families.gestations.has(person),"Synthetic elder before exact threshold")
	p.age_base=60*365;check(city._vulnerable(person,stamp),"Synthetic elder included at exact 60 years")
	city.families.people[person]=original
	# Schema5 with actual thermal owner opt-in (without invented observations).
	check(city.set_thermal_clothing_distribution(true,stamp) and city.set_vulnerable_ration_priority(true,stamp),"Independent thermal and vulnerability policies coexist")
	var thermal_before:Dictionary=city.snapshot().thermal
	var together:Dictionary=JSON.parse_string(JSON.stringify(city.snapshot(),"",true,true));var peer:=Survival.new(a.world,a.stock,a.owner,a.camp)
	check(together.schema==5 and together.has("thermal") and together.thermal.schema==2 and peer.restore(together,stamp,a.stock.snapshot()) and peer.snapshot()==city.snapshot(),"Schema5 coexists with actual clothing nested schema2 and exact restore")
	check(city.set_vulnerable_ration_priority(false,stamp) and city.snapshot().schema==4 and city.snapshot().thermal==thermal_before,"Disable only ration policy, preserve thermal state shape")
	print("VULNERABLE_RATION_PRIORITY_QA checks=",tested," failures=",failed," natural_day=",stamp)
	quit(1 if failed else 0)
