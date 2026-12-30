extends "res://game/tests/verify_city_citizen_careers.gd"
const Money=preload("res://game/scripts/city_citizen_money.gd")

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=SafetyBuildings.expand(def_data)
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	var world:=FixtureWorld.new()
	var stock=Production.new(catalog)
	var owner=make(world,stock,0,16)
	var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	var survival:=Survival.new(world,stock,owner,camp)
	var registry:=Registry.new();registry.people=survival.all_residents()
	registry.people.append({"entity_id":"test-child","display_name":"Child fixture","birth_day":-6*365,"joined_day":0,"alive":true,"death_day":-1,"opening_resident":false})
	var careers:=Careers.new(world,owner)
	var safety:=Safety.new(world,stock,owner,camp);var education:=Education.new(owner)
	var money:=Money.new(world,owner)
	check(money.initialize(registry),"Explicit finite opening grant")
	check(money.audit().valid and money.treasury==11700 and money.profile("camp-01").balance==10,"12,000 credits total, opening transfer once")
	check(money.initialize(registry) and money.treasury==11700,"Repeated initialization no mint")
	check(money.profile("test-child").balance==0,"Child zero balance")
	check(not money.advance_day(1,registry,careers,safety).ok,"Cannot pay before actual shifts")
	var techs:=["stone_tools","wood.basic","masonry","research.safety_watch","research.safety_police"]
	for i in 3:
		var id:String=["BLD-000031","BLD-000036","BLD-920010"][i]
		add_materials(stock,owner.definition(id),id)
		var p:Dictionary=owner.place(id,0,float(70+60*i)/world.radius,0,techs,false,"Classical")
		check(p.ok,"Actual construction "+id)
		if p.ok:check(owner.set_crew(p.instance.id,6).ok,"Actual work crew")
	for d in range(1,241):
		check(advance(owner,d,128,true),"Actual construction calendar")
		var patrol:Dictionary=safety.advance_day(d,registry,techs,"Classical",0,careers)
		check(patrol.ok,"Actual police and guard shifts")
		var ids:Array=[]
		for p in patrol.staff:ids.append(p.entity_id)
		check(education.advance_day(d,registry,techs,"Classical",0,careers,ids).ok,"Actual teacher shifts")
		check(careers.advance_day(d,registry,education,safety).ok,"Career validates actual work")
		check(money.advance_day(d,registry,careers,safety).ok,"Money commits actual salaries and living costs")
		registry.day=d
		check(money.audit().valid,"Constant finite credit supply")
		if d==30:
			var shifts:Dictionary=careers.view().actual_shifts
			for id in shifts:
				var profile:=money.profile(id)
				check(profile.last_income==Money.PAY[shifts[id].role] and profile.last_living_cost==2,"Differentiated actual wage and expense")
			check(money.profile("test-child").living_cost_unpaid==0 and money.profile("test-child").living_cost_paid==0,"No minor cost")
			var unemployed:=""
			for p in registry.workforce_residents():
				if not shifts.has(p.entity_id):unemployed=p.entity_id;break
			check(not unemployed.is_empty() and money.profile(unemployed).last_income==0 and money.profile(unemployed).balance>=0,"No fabricated wages or negative wallet for unassigned adult")
	var totals:=money.view()
	check(totals.misconduct_cases>0 and totals.recovered>0,"Actual nonviolent treasury diversion and restitution")
	check(totals.treasury+totals.private_total==Money.TOTAL_CREDITS,"Conservation after corruption/recovery")
	check(money.report_since(0,registry).any(func(e):return str(e.key).begins_with("money-misconduct:")),"Named genuine misconduct journal")
	check(money.report_since(0,registry).any(func(e):return str(e.key).begins_with("money-recovery:")),"Named genuine recovery journal")
	var saved:=money.snapshot();var raw:Dictionary=JSON.parse_string(JSON.stringify(saved))
	var loaded:=Money.new(world,owner)
	check(loaded.restore(raw,240,registry,careers,safety),"JSON money restored with actual careers")
	check(JSON.stringify(loaded.snapshot())==JSON.stringify(saved),"Exact money persistence")
	var bad:Dictionary=raw.duplicate(true);bad.treasury+=1
	check(not loaded.restore(bad,240,registry,careers,safety),"Minted treasury refused")
	bad=raw.duplicate(true);bad.accounts["camp-01"].balance+=1
	check(not loaded.restore(bad,240,registry,careers,safety),"Invented personal balance rejected")
	bad=raw.duplicate(true);bad.accounts["camp-01"].due.guard+=9999
	check(not loaded.restore(bad,240,registry,careers,safety),"Unworked salary rejected")
	var key:String=raw.cases.keys()[0]
	bad=raw.duplicate(true);bad.cases[key].amount=99
	check(not loaded.restore(bad,240,registry,careers,safety),"Fabricated corruption amount rejected")
	check(money.advance_day(240,registry,careers,safety).events.is_empty() and money.snapshot()==saved,"Repeated day cannot pay twice")
	check(loaded.snapshot()==saved,"Failed restore atomic")
	# A birth occurring after today's monetary boundary has no account until
	# tomorrow; restoration preserves that exact pending account initialization.
	registry.people.append({"entity_id":"test-newborn","display_name":"Newborn fixture","birth_day":240,"joined_day":240,"alive":true,"death_day":-1,"opening_resident":false})
	check(Money.new(world,owner).restore(raw,240,registry,careers,safety),"Same-day newborn after ledger boundary restores")
	var migrated_registry:=Registry.new();migrated_registry.day=240;migrated_registry.people=registry.people.duplicate(true)
	migrated_registry.people[0].death_day=100;migrated_registry.people[0].alive=false
	var migrated:=Money.new(world,owner)
	check(migrated.restore({},240,migrated_registry,careers,safety),"Progressed pre-money save initializes at current day")
	check(migrated.profile(str(migrated_registry.people[0].entity_id)).balance==0 and migrated.treasury==11710,"Dead original receives no retroactive endowment")
	check(Money.new(world,owner).restore(migrated.snapshot(),240,migrated_registry,careers,safety),"Migrated deceased opening basis restores exactly")
	print("CITY_MONEY_FIXTURE ",JSON.stringify(totals))
	print("CITY_MONEY_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
