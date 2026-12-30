extends "res://game/tests/verify_staffed_water_service.gd"
const Career=preload("res://game/scripts/city_citizen_careers.gd")
const CareerFixture=preload("res://game/tests/verify_city_citizen_careers.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Safety=preload("res://game/scripts/city_public_safety.gd")
const Money=preload("res://game/scripts/city_citizen_money.gd")

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	var w:=RainWorld.new();var p=Production.new(catalog);var owner=make(w,p)
	var water:=Water.new(w,p,owner)
	var camp:=Camp.new();camp.populate(0.0,0.0);owner.assign_camp(camp.point)
	add_materials(p,owner.definition(Water.BASIN_TYPE),"career-basin")
	var placement:Dictionary=owner.place(Water.BASIN_TYPE,0.0,50.0/w.radius,0,["stone_tools"],false,"Stone Age")
	check(placement.ok,"Actual catchment construction")
	if not placement.ok:quit(1);return
	var id:String=placement.instance.id;var day:=0
	while day<12 and not water.basins.has(id):
		day+=1;check(_day(owner,water,day),"Actual catchment completed day")
	check(water.basins.has(id) and water.basins[id].remaining==0,"No retrospective water")
	var survival:=Survival.new(w,p,owner,camp)
	var registry:=CareerFixture.Registry.new();registry.people=survival.all_residents();registry.day=day
	# Registry fixture includes only visible adults; one birth-stage child may
	# never be offered the adult collection occupation.
	registry.people.append({"entity_id":"child-water","display_name":"Child fixture","birth_day":day-5*365,"joined_day":0,"alive":true,"death_day":-1,"opening_resident":false})
	var careers:=Career.new(w,owner);check(careers.restore({},day,registry),"Career starts before first collection day")
	var money:=Money.new(w,owner)
	check(money.restore({},day,registry,careers) and money.sync_currency(["research.currency_cloth"],registry,day),"Actual finite wage ledger activated")
	var safety:=Safety.new(w,p,owner,camp);check(safety.restore({},day,p.snapshot()),"Safety actual owner")
	var next:=day+1
	check(careers.prepare_workday(next,registry,p),"Voluntary named plan before actual calendar")
	check(_day(owner,water,next),"Actual rain fills finite basin")
	check(careers.finish_base_work(next,p) and careers.record_hunt(next,false),"Reconcile earlier work")
	var offered:=careers.authorize_water(next,32)
	check(offered.size()>2 and not offered.has("child-water") and offered.all(func(who):return careers.willing(who,"water_collector")),"Only willing independent adults offered")
	check(careers.occupied_work_ids(next).is_empty(),"Unused offers do not consume labor")
	var result:=water.collect_for_workers(next,offered,0.0,0.0,12)
	check(result.ok and result.assignments.size()==2 and result.collected==12 and p.available("rainwater")==12,"Two real workers collect finite 10+2 raw water")
	check(careers.record_water(next,water),"Actual collection receipts reconcile")
	var used:=careers.occupied_work_ids(next)
	check(used.size()==2 and used.has(result.assignments[0].entity_id) and used.has(result.assignments[1].entity_id),"Only productive identities occupy shifts")
	check(careers.record_water(next,water) and water.collect_for_workers(next,offered,0.0,0.0,100).replayed,"Replay does not repeat water or wages")
	var patrol:Dictionary=safety.advance_day(next,registry,["stone_tools"],"Stone Age",0,careers,used)
	check(patrol.ok and patrol.staff.all(func(row):return not used.has(row.entity_id)),"Actual water and guard shifts disjoint")
	check(careers.advance_day(next,registry,null,safety).ok and careers.view().current_counts.water_collector==2,"Two actual Water collector professions")
	check(money.advance_day(next,registry,careers,safety).ok and money.audit().valid,"Water shift salary conserved")
	for worker in used:
		check(careers.profile(worker).current_role=="Water collector" and money.profile(worker).last_income==3,"Only worked water receipt yields three OriginCoin")
	registry.day=next
	var saved:=careers.snapshot();var loaded:=Career.new(w,owner)
	check(loaded.restore(JSON.parse_string(JSON.stringify(saved)),next,registry,null,safety,null,p,null,{},water) and loaded.snapshot()==saved,"Exact water career restore against real receipt")
	var bad:=saved.duplicate(true)
	bad.plan.water_receipts[0].receipt_id="forged";bad.last_plan.water_receipts[0].receipt_id="forged"
	check(not loaded.restore(bad,next,registry,null,safety,null,p,null,{},water),"Forged water receipt rejected")
	bad=saved.duplicate(true);bad.plan.water_receipts.pop_back();bad.last_plan.water_receipts.pop_back()
	check(not loaded.restore(bad,next,registry,null,safety,null,p,null,{},water),"Missing actual water receipt rejected")
	# Next day still has enough stored water; authorization cannot become a
	# salary. Previous day's receipt remains verifiable after staffed_day moves.
	day=next;next+=1
	check(careers.prepare_workday(next,registry,p) and _day(owner,water,next) and careers.finish_base_work(next,p) and careers.record_hunt(next,false),"Next named day boundary")
	offered=careers.authorize_water(next,32)
	result=water.collect_for_workers(next,offered,0.0,0.0,12)
	check(result.ok and result.collected==0 and careers.record_water(next,water),"No work if stock target met")
	check(careers.occupied_work_ids(next).is_empty(),"No idle collector occupies another position")
	var pending:=careers.snapshot();var resumed:=Career.new(w,owner)
	check(resumed.restore(JSON.parse_string(JSON.stringify(pending)),next,registry,null,safety,null,p,null,{},water),"Prior actual receipt survives next staffed-day partial save")
	bad=pending.duplicate(true)
	bad.last_plan.worked.erase(used[0])
	check(not resumed.restore(bad,next,registry,null,safety,null,p,null,{},water),"Historical actual water receipt cannot omit occupational shift")
	check(safety.advance_day(next,registry,["stone_tools"],"Stone Age",0,resumed,[]).ok and resumed.advance_day(next,registry,null,safety).ok,"No-water day completes")
	check(money.advance_day(next,registry,resumed,safety).ok and resumed.view().current_counts.water_collector==0,"Unused offers have no water income")
	for worker in used:check(money.profile(worker).current_daily_salary!=3 or resumed.profile(worker).current_role=="Guard","No fabricated water salary; other actual work allowed")
	check(p.audit().valid and water.summary().conserved and money.audit().valid,"Physical and money ledgers conserved")
	print("CITY_WATER_CAREER_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
