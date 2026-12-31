extends "res://game/tests/verify_city_local_haul.gd"
const Careers=preload("res://game/scripts/city_citizen_careers.gd")
const Money=preload("res://game/scripts/city_citizen_money.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")

class Registry:
	var day:=0
	var people:Array[Dictionary]=[]
	func synchronized(d:int)->bool:return d==day
	func all_residents()->Array[Dictionary]:return people
	func workforce_residents()->Array[Dictionary]:
		var out:Array[Dictionary]=[]
		for p in people:
			if p.alive and day-int(p.birth_day)>=18*365:out.append(p)
		return out

func step_named(owner,haul,careers,money,registry,blocked:Array)->Array:
	var d:int=owner.current_day()+1
	check(advance(owner,d,37,true),"Real completed physical workday")
	var offers:Array=careers.haul_candidates(d,blocked,registry,null,32)
	for id in offers:check(id not in blocked and careers.willing(id,"hauler"),"Willing named hauler not already allocated")
	var result:Dictionary=haul.advance_day(d,offers)
	check(result.ok,"Actual transport advances only offered labor")
	check(careers.advance_day(d,registry,null,null,null,haul).ok,"Career consumes actual transport proof")
	var prior:int=money.treasury
	check(money.advance_day(d,registry,careers).ok,"Exact trade-only accounting owner")
	check(money.audit().valid,"OriginCoin supply remains conserved")
	var actual:Dictionary=careers.view().actual_shifts
	check(actual.size()==result.assignments.size(),"No extra careers from unused offered workers")
	for row in result.assignments:
		check(actual[row.entity_id].role=="hauler" and actual[row.entity_id].station==row.station and haul.proof(row.entity_id,d)==row,"Hauler profession tied to actual work receipt")
		check(int(money.snapshot().accounts[row.entity_id].last_due)==0 and money.profile(row.entity_id).last_income==0,"Real haul shift has no automatic wage")
		check(careers.last_profession(row.entity_id)=="Hauler","Actual worker gets profession label")
	check(money.treasury<=Money.TOTAL_CREDITS and prior<=Money.TOTAL_CREDITS,"No invented wage funding")
	registry.day=d
	return result.get("assignments",[])

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual immutable production catalog")
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Assets.expand(base)
	var stock=Production.new(catalog);var owner=make(world,stock)
	var src:=depot(owner,stock,Assets.LOADING,0)
	var dst:=depot(owner,stock,Assets.TERMINAL,140)
	if src.is_empty() or dst.is_empty():quit(1);return
	var haul:=Haul.new(world,stock,owner,owner._basket_storage)
	var camp:=Camp.new();camp.populate(0,0)
	var survival:=Survival.new(world,stock,owner,camp)
	var registry:=Registry.new();registry.people=survival.all_residents();registry.day=owner.current_day()
	registry.people.append({"entity_id":"underage-fixture","display_name":"Underage fixture","birth_day":registry.day-6*365,"joined_day":0,"death_day":-1,"alive":true,"opening_resident":false})
	var careers:=Careers.new(world,owner);var money:=Money.new(world,owner)
	check(careers.restore(null,registry.day,registry) and money.restore(null,registry.day,registry,careers),"Migrate prior owner without phantom professions")
	check(money.sync_currency(["research.currency_cloth"],registry,registry.day),"Fixture currency approval creates reserved trade ledger")
	check(careers.snapshot().schema==3 and money.snapshot().schema==Money.TRADE_ONLY_SCHEMA,"Pre-haul schema layouts preserved")
	var legacy_money:=Money.new(world,owner);var legacy_careers:=Careers.new(world,owner)
	check(legacy_careers.restore(JSON.parse_string(JSON.stringify(careers.snapshot())),registry.day,registry,null,null,null,null,null,{},null,haul),"Old career schema without transport history")
	check(legacy_money.restore(JSON.parse_string(JSON.stringify(money.snapshot())),registry.day,registry,legacy_careers),"Old money account shape restores")
	var unwilling:="";var adults:Array=[]
	for p in registry.workforce_residents():
		adults.append(p.entity_id)
		if not careers.willing(p.entity_id,"hauler"):unwilling=p.entity_id
	check(not unwilling.is_empty(),"Actual autonomy refusal exists")
	var chosen:=careers.choose(adults,"hauler")
	check(not chosen.is_empty() and not chosen==unwilling,"Deterministic named volunteer")
	var spec:=Assets.vehicle(Assets.SLEDGE)
	for res in spec.materials:check(stock.credit_external(res,int(spec.materials[res]),"fixture:paid:carrier:"+res),"Finite carrier input")
	var made:Dictionary=haul.assemble(src,Assets.SLEDGE,0,0,registry.day,1,techs,"Stone Age")
	check(made.ok,"Actual paid assembly queued")
	if not made.ok:quit(1);return
	var no_workers:=step_named(owner,haul,careers,money,registry,adults)
	check(no_workers.is_empty() and haul.vehicles[made.vehicle.id].status=="assembling","No available workers, no shift or wage")
	var actual:=step_named(owner,haul,careers,money,registry,[chosen])
	check(actual.size()==1 and str(actual[0].entity_id)!=chosen and str(actual[0].action)=="assemble","Actual willing substitute assembly")
	check(careers.snapshot().schema==4 and money.snapshot().schema==Money.TRADE_ONLY_SCHEMA,"Hauler-specific versioned histories activate only after real work")
	var worker:String=actual[0].entity_id
	check(careers.profile(worker).work_history.hauler.days==1 and money.snapshot().accounts[worker].due.hauler==0,"Actual one named haul day, no salary")
	var lot:=deposit(owner,stock,src,"river_gravel",12,"career-stone")
	var job:Dictionary=haul.request(src,dst,lot,made.vehicle.id,0,0,registry.day,1)
	check(job.ok,"Actual finite source lot queued for carrier")
	for i in 3:step_named(owner,haul,careers,money,registry,[])
	check(haul.jobs[job.job.id].status=="delivered","Actual named travel completes exact cargo delivery")
	var peer:=load_peer(owner,stock,haul)
	var c2:=Careers.new(world,peer[0]);var m2:=Money.new(world,peer[0])
	var career_save:Dictionary=JSON.parse_string(JSON.stringify(careers.snapshot()))
	var money_save:Dictionary=JSON.parse_string(JSON.stringify(money.snapshot()))
	check(c2.restore(career_save,registry.day,registry,null,null,null,peer[1],null,{},null,peer[2]),"Historical haul worker evidence cross-validates career save")
	check(m2.restore(money_save,registry.day,registry,c2),"Actual career and trade-only money restore")
	check(JSON.stringify(c2.snapshot())==JSON.stringify(careers.snapshot()) and JSON.stringify(m2.snapshot())==JSON.stringify(money.snapshot()),"Exact role and money replay")
	var forged:Dictionary=career_save.duplicate(true)
	forged.records.erase(worker)
	check(not c2.restore(forged,registry.day,registry,null,null,null,peer[1],null,{},null,peer[2]),"Deleted historical worker proof rejected")
	var bad_money:Dictionary=money_save.duplicate(true)
	bad_money.accounts[worker].due.hauler+=3
	check(not m2.restore(bad_money,registry.day,registry,c2),"Made-up extra wage rejected")
	check(not c2.restore(career_save,registry.day,registry),"Cannot restore logistics professions without authoritative haul history")
	check(not c2.restore(null,registry.day,registry,null,null,null,peer[1],null,{},null,peer[2]),"Cannot silently discard entire existing career history")
	var erased:Dictionary={"schema":3,"start_day":registry.day,"last_day":registry.day,"records":{},"shifts":{},"events":[],"plan":{},"last_plan":{}}
	check(not c2.restore(erased,registry.day,registry,null,null,null,peer[1],null,{},null,peer[2]),"Cannot hide historic haul evidence via forged newer career start")
	var same:=c2.snapshot()
	check(c2.advance_day(registry.day,registry,null,null,null,peer[2]).ok and c2.snapshot()==same,"Verified same-day career replay cannot double count")
	check(careers.profile("underage-fixture").last_profession.is_empty(),"No child haul work")
	check(careers.profile(unwilling).last_profession.is_empty(),"No reluctant haul work")
	print("CITY_HAUL_CAREERS_QA checks=",tested," failures=",failed," shifts=",haul.lifetime_assignments().size())
	quit(1 if failed else 0)
