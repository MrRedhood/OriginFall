extends "res://game/tests/verify_city_crop_farms.gd"
const Career=preload("res://game/scripts/city_citizen_careers.gd")
const CareerFixture=preload("res://game/tests/verify_city_citizen_careers.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Safety=preload("res://game/scripts/city_public_safety.gd")
const Money=preload("res://game/scripts/city_citizen_money.gd")

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var w:=FieldWorld.new();var p=Production.new(catalog);var day:=240
	check(prod_advance(p,day*24,10000),"Exact spring clock")
	var owner=make(w,p,day,16)
	var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	var field:=_field(w,p,owner,"PBL-000115",750100,20,20,day)
	var def:Dictionary=owner.definition("BLD-000133");add_materials(p,def,"named-workshop")
	var point:Array=w.from_global_meters(750200,751000)
	var place:Dictionary=owner.place("BLD-000133",point[0],point[1],day,["wood.basic"],false,"Neolithic")
	check(place.ok,"Actual workshop place")
	if field.is_empty() or not place.ok:quit(1);return
	var workshop:String=place.instance.id
	owner.set_crew(field,4);owner.set_crew(workshop,4)
	day=280
	check(advance(owner,day,1000,true) and owner.is_operational(field) and owner.is_operational(workshop),"Actual completed workplaces")
	var farms:=Farm.new(w,p,owner)
	check(p.credit_external("bread_wheat",400,"named:wheat") and farms.sow(field,"bread_wheat",day,["wood.basic"],"Neolithic").ok,"Actual finite seed debit")
	check(p.credit_external("oak_log",10,"named:oak"),"Actual stock input")
	var job:Dictionary=owner.start_recipe(workshop,"split_oak_log",["wood.basic"],"Neolithic",2)
	check(job.ok,"Actual production recipe started")
	var building_def:Dictionary=owner.definition("BLD-000001");add_materials(p,building_def,"named-building")
	point=w.from_global_meters(750300,751000)
	place=owner.place("BLD-000001",point[0],point[1],day,[],false,"Neolithic")
	check(place.ok,"Actual construction order")
	if not place.ok or not job.ok:quit(1);return
	var building:String=place.instance.id;owner.set_crew(building,4)
	var s:=Survival.new(w,p,owner,camp)
	var registry:=CareerFixture.Registry.new();registry.people=s.all_residents();registry.day=day
	var careers:=Career.new(w,owner)
	check(careers.restore({},day,registry),"Legacy career start day")
	var money:=Money.new(w,owner);check(money.restore({},day,registry,careers),"Legacy barter money start day")
	check(money.sync_currency(["research.currency_cloth"],registry,day),"Actual currency enable fixture")
	var next:=day+1
	check(careers.prepare_workday(next,registry,p,farms),"Named willing authorization before actual work")
	var plan:Dictionary=careers.snapshot().plan
	check(plan.jobs.has("builder:"+building) and plan.jobs.has("craftsman:"+str(job.job_id)),"Actual builder and production positions mapped")
	var all_ids:Array=[]
	for row in plan.jobs.values():
		for id in row.people:
			check(id not in all_ids and careers.willing(id,row.role),"Voluntary distinct worker")
			all_ids.append(id)
	check(careers.farm_capacity(next)>0,"Named willing farm pool")
	var saved:=careers.snapshot()
	var loaded:=Career.new(w,owner)
	check(loaded.restore(JSON.parse_string(JSON.stringify(saved)),day,registry,null,null,null,p,farms),"Pending named plan restores before calendar")
	check(JSON.stringify(loaded.snapshot())==JSON.stringify(saved),"Exact pending plan")
	check(loaded.apply_workday(next,p),"Restore rebinds transient owner caps")
	careers=loaded
	var partial:Dictionary=owner.advance_calendar(next,1)
	check(partial.ok and partial.pending,"Actual bounded mid-work calendar")
	var resumed:=Career.new(w,owner)
	check(resumed.restore(JSON.parse_string(JSON.stringify(careers.snapshot())),owner.current_day(),registry,null,null,null,p,farms),"Named plan restores after partial production/calendar work")
	check(resumed.apply_workday(next,p),"Partial save rebinds exact caps")
	careers=resumed
	check(advance(owner,next,1000,true),"Actual authorized work boundary")
	check(farms.advance_budget(next,128,0,careers.farm_capacity(next)).complete,"Actual authorized crop work")
	check(careers.finish_base_work(next,p,farms),"Actual labor receipt reconciliation")
	check(careers.authorize_hunt(next)==true,"Two free willing hunters are available")
	check(careers.record_hunt(next,false),"No hunt attempted means no named hunter income")
	check(careers.authorize_water(next,0).is_empty() and careers.record_water(next,null),"No water service means explicit zero collection")
	var used_ids:=careers.occupied_work_ids(next)
	var safety:=Safety.new(w,p,owner,camp);check(safety.restore({},day,p.snapshot(),null),"Legacy safety checkout")
	var patrol:Dictionary=safety.advance_day(next,registry,["wood.basic"],"Neolithic",0,careers,used_ids)
	check(patrol.ok,"Actual safety uses residual named roster")
	for r in patrol.staff:check(r.entity_id not in used_ids,"No duplicate safety labor")
	check(careers.advance_day(next,registry,null,safety).ok,"Actual completed careers")
	var v:Dictionary=careers.view().current_counts
	check(v.builder>0 and v.craftsman>0 and v.farmer>0 and v.hunter==0,"Real construction, craft and farming professions, no fake hunt")
	check(p.available("green_firewood")==8 and p.audit().valid,"Finite real produced recipe output")
	check(careers.view().actual_shifts.size()==v.builder+v.craftsman+v.farmer+v.guard,"Exclusive shift totals")
	check(money.advance_day(next,registry,careers,safety).ok and money.audit().valid,"Actual expanded-work career and coin conservation")
	for id in careers.view().actual_shifts:
		var role:String=careers.view().actual_shifts[id].role
		check(money.profile(id).last_income==0,"Actual role has no automatic wage")
		if role=="craftsman":
			var specialty:Dictionary=careers.workplace_specialty(id,p)
			check(specialty.recipe_id=="split_oak_log" and specialty.station_id==workshop,"Actual specialty uses canonical job and station")
	registry.day=next
	var raw:=careers.snapshot()
	var restored:=Career.new(w,owner)
	check(restored.restore(JSON.parse_string(JSON.stringify(raw)),next,registry,null,safety,null,p,farms),"Completed named receipts reconcile against actual owners")
	var legacy:Dictionary=raw.duplicate(true);legacy.schema=2
	for key in ["plan","last_plan"]:
		for extension_key in ["water_authorized","water_done","water_offered","water_receipts"]:legacy[key].erase(extension_key)
	var migrated:=Career.new(w,owner)
	check(migrated.restore(legacy,next,registry,null,safety,null,p,farms) and migrated.snapshot()==raw,"Previous named plan schema migrates without fabricated water shifts")
	var bad:=raw.duplicate(true)
	bad.last_plan.worked["invented"]={"role":"builder","station":building}
	check(not restored.restore(bad,next,registry,null,safety,null,p,farms),"Fabricated named work rejected")
	check(careers.advance_day(next,registry,null,safety).events.is_empty(),"Repeated day does not issue new work")
	# A real planned construction cannot advance just because its requested
	# crew is nonzero when the only available adult refuses that profession.
	var refuse_world:=FixtureWorld.new();var refuse_stock=Production.new(catalog)
	var refuse_owner=make(refuse_world,refuse_stock,0,1);refuse_owner.assign_camp([0.0,0.0])
	var refuse_career:=Career.new(refuse_world,refuse_owner);var refuse_registry:=CareerFixture.Registry.new()
	for person in registry.people:
		if not refuse_career.willing(person.entity_id,"builder"):refuse_registry.people=[person];break
	check(refuse_registry.people.size()==1,"Independent builder refusal fixture")
	add_materials(refuse_stock,refuse_owner.definition("BLD-000001"),"refuse")
	var refusal:Dictionary=refuse_owner.place("BLD-000001",0,0.0000001,0,[],false,"Stone Age")
	check(refusal.ok,"Actual requested construction despite unavailable willing worker")
	if refusal.ok:
		refuse_owner.set_crew(refusal.instance.id,1)
		check(refuse_career.prepare_workday(1,refuse_registry,refuse_stock),"Refusal still permits empty authorized day")
		check(advance(refuse_owner,1,128,true) and refuse_career.finish_base_work(1,refuse_stock),"No unauthorized physical work")
		var r:Dictionary=refuse_owner.get_instance(refusal.instance.id)
		check(r.stage_index==0 and r.stage_labor==0 and r.crew==1 and r.receipt.is_empty(),"Actual progress zero while requested maximum remains one")
		check(refuse_career.record_hunt(1,false) and refuse_career.authorize_water(1,0).is_empty() and refuse_career.record_water(1,null) and refuse_career.advance_day(1,refuse_registry,null,null).ok and refuse_career.view().current_counts.builder==0,"No unperformed shift or fabricated builder")
	print("CITY_NAMED_WORK_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
