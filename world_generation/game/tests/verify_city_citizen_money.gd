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
	check(money.initialize(registry),"Initialize barter mode")
	check(money.audit().valid and money.treasury==0 and money.profile("camp-01").balance==0 and money.view().accounts==0,"No OriginCoin before research")
	check(money.initialize(registry) and money.treasury==0,"Repeated initialization cannot mint")
	check(not money.set_tax_rate(10,0) and not money.sync_currency(["research.currency_metal"],registry,0),"No pre-research tax or skipped phase")
	check(Money.new(world,owner).restore(JSON.parse_string(JSON.stringify(money.snapshot())),0,registry,careers,safety),"Barter JSON restore")
	check(money.profile("test-child").balance==0,"Child zero balance")
	check(not money.advance_day(1,registry,careers,safety).ok,"Cannot pay before actual shifts")
	var techs:=["stone_tools","wood.basic","masonry","research.safety_watch","research.safety_police"]
	for i in 3:
		var id:String=["BLD-000031","BLD-000036","BLD-920010"][i]
		add_materials(stock,owner.definition(id),id)
		var p:Dictionary=owner.place(id,0,float(70+60*i)/world.radius,0,techs,false,"Classical")
		check(p.ok,"Actual construction "+id)
		if p.ok:check(owner.set_crew(p.instance.id,6).ok,"Actual work crew")
	var tech_currency:Array=[]
	var purchased:Dictionary={}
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
		if d==1:
			check(money.treasury==0 and money.profile("camp-01").total_income==0 and money.profile("camp-01").living_cost_paid==0,"Barter actual worked day pays and charges nothing")
			tech_currency.append("research.currency_cloth");purchased.currency_cloth=d
			check(money.sync_currency(tech_currency,registry,d),"Paid cloth research activates OriginCoin")
			check(money.treasury==11700 and money.profile("camp-01").balance==10 and money.public_balance==0 and money.audit().total==12000,"Finite one-time issuance plus adult personal grant")
			check(money.sync_currency(tech_currency,registry,d) and money.treasury==11700,"Repeated currency unlock cannot mint")
		if d==20:
			check(money.set_tax_rate(25,d),"Income tax policy configured")
			check(not money.set_tax_rate(-1,d) and not money.set_tax_rate(101,d),"Invalid tax percentages rejected")
		if d==40:
			check(money.public_balance>0 and money.audit().tax_collected==money.public_balance,"Actual income taxes fund separate public budget")
			var price:=Money.building_price(owner.placement_definition("BLD-000031"))
			check(price==2 and money.can_purchase(price,d),"Real stage labor price")
			var point:=float(300)/world.radius
			var plan:Dictionary=owner.place("BLD-000031",0,point,d,techs,false,"Classical")
			check(plan.ok,"Actual new placement")
			if plan.ok:
				var before:int=money.public_balance
				check(not money.purchase(plan.instance.id,price+1,d),"Reject incorrect fee")
				check(money.purchase(plan.instance.id,price,d) and money.public_balance==before-price,"Charge exact public fee")
				check(not money.purchase(plan.instance.id,price,d),"Reject double payment")
				check(not money.rollback_purchase(plan.instance.id,d),"No refund for living placement")
			plan=owner.place("BLD-000031",0,float(350)/world.radius,d,techs,false,"Classical")
			check(plan.ok and money.purchase(plan.instance.id,price,d),"Actual second paid placement")
			if plan.ok:
				var before:int=money.public_balance
				check(owner.cancel(plan.instance.id).ok and money.rollback_purchase(plan.instance.id,d) and money.public_balance==before+price,"Actual canceled placement rollback")
				check(not money.rollback_purchase(plan.instance.id,d),"Repeated rollback rejected")
			plan=owner.place("BLD-000031",0,float(400)/world.radius,d,techs,false,"Classical")
			check(plan.ok and not money.void_failed_purchase(plan.instance.id,d),"Cannot void an active unpaid placement")
			if plan.ok:
				var before:int=money.public_balance
				check(owner.cancel(plan.instance.id).ok and money.void_failed_purchase(plan.instance.id,d) and money.public_balance==before,"Failed payment cancel retains zero-effect receipt")
		if d in [60,120,180]:
			var next_id:String={60:"currency_metal",120:"currency_paper",180:"currency_digital"}[d]
			tech_currency.append("research."+next_id);purchased[next_id]=d
			var before:=money.audit()
			check(money.sync_currency(tech_currency,registry,d) and money.audit()==before,"Research upgrades monetary representation without balance change")
			check(money.validate_currency(tech_currency,purchased),"Phase agrees with paid research")
		if d==200:check(money.set_tax_rate(100,d),"100 percent tax accepted")
		if d==201:
			check(money.view().last_totals.tax_collected==money.view().last_totals.wages_paid and money.audit().valid,"100 percent only actual gross wage, finite public transfer")
			check(money.set_tax_rate(25,d),"Restore normal tax policy")
		if d==210:check(money.set_tax_rate(0,d),"Zero tax accepted")
		if d==211:
			check(money.view().last_totals.tax_collected==0,"Zero tax produces no public revenue")
			check(money.set_tax_rate(25,d),"Restore normal tax policy after zero rate")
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
	check(totals.treasury+totals.private_total+totals.public_balance==Money.TOTAL_CREDITS,"Conservation after corruption/recovery and taxes")
	check(money.report_since(0,registry).any(func(e):return str(e.key).begins_with("money-misconduct:")),"Named genuine misconduct journal")
	check(money.report_since(0,registry).any(func(e):return str(e.key).begins_with("money-recovery:")),"Named genuine recovery journal")
	var saved:=money.snapshot();var raw:Dictionary=JSON.parse_string(JSON.stringify(saved))
	var loaded:=Money.new(world,owner)
	check(loaded.restore(raw,240,registry,careers,safety),"JSON money restored with actual careers")
	check(JSON.stringify(loaded.snapshot())==JSON.stringify(saved),"Exact money persistence")
	var schema2:Dictionary=raw.duplicate(true);schema2.schema=2
	for a in schema2.accounts.values():
		for role in Money.PAY:
			if not Money.PREVIOUS_PAY.has(role):a.paid.erase(role);a.due.erase(role)
	var migrated2:=Money.new(world,owner)
	check(migrated2.restore(schema2,240,registry,careers,safety) and migrated2.snapshot()==saved,"Exact previous OriginCoin ledger migration with expanded role maps")
	var schema3:Dictionary=raw.duplicate(true);schema3.schema=3
	for a in schema3.accounts.values():a.paid.erase("water_collector");a.due.erase("water_collector")
	var migrated3:=Money.new(world,owner)
	check(migrated3.restore(schema3,240,registry,careers,safety) and migrated3.snapshot()==saved,"Exact previous nine-role OriginCoin ledger migration without water wages")
	check(loaded.validate_currency(tech_currency,purchased),"Loaded stage matches paid research")
	var fake_days:=purchased.duplicate();fake_days.currency_paper=119
	check(not loaded.validate_currency(tech_currency,fake_days),"Wrong currency research date rejected")
	var purchase_id:String=raw.currency.purchases.keys()[0]
	var no_receipt:Dictionary=raw.duplicate(true);no_receipt.currency.purchases.erase(purchase_id)
	check(not loaded.restore(no_receipt,240,registry,careers,safety),"Missing post-unlock construction receipt rejected")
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
	check(migrated.restore({},240,migrated_registry,careers,safety) and migrated.treasury==0,"Progressed pre-money save initializes barter")
	check(not migrated.validate_currency(tech_currency,purchased),"Missing money state cannot match already purchased currency")
	var old_accounts:Dictionary={}
	for person in migrated_registry.people:
		var grant:=10 if bool(person.get("opening_resident",false)) and bool(person.alive) else 0
		var a:=money._new_account(grant);a.erase("tax_paid");a.erase("tax_carry");a.erase("last_tax")
		for role in Money.PAY:
			if not Money.PREVIOUS_PAY.has(role):a.paid.erase(role);a.due.erase(role)
		old_accounts[person.entity_id]=a
	var legacy:Dictionary={"schema":1,"start_day":240,"last_day":240,"treasury":11710,"accounts":old_accounts,"cases":{},"last_shifts":{},"last_totals":{}}
	check(migrated.restore(legacy,240,migrated_registry,careers,safety),"Explicit legacy active money snapshot preserves balances")
	check(migrated.validate_currency([]) and migrated.profile(str(migrated_registry.people[0].entity_id)).balance==0 and migrated.treasury==11710,"Dead original receives no retroactive endowment, grandfathered cloth")
	check(Money.new(world,owner).restore(migrated.snapshot(),240,migrated_registry,careers,safety),"Migrated deceased opening basis restores exactly")
	print("CITY_MONEY_FIXTURE ",JSON.stringify(totals))
	print("CITY_MONEY_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
