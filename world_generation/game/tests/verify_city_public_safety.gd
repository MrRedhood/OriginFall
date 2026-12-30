extends "res://game/tests/verify_construction.gd"
const Safety=preload("res://game/scripts/city_public_safety.gd")
const SafetyBuildings=preload("res://game/scripts/city_safety_buildings.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")

func setup()->Dictionary:
	var world:=FixtureWorld.new()
	var stock=Production.new(catalog)
	var owner=make(world,stock,0,16)
	var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	var survival:=Survival.new(world,stock,owner,camp)
	var safety:=Safety.new(world,stock,owner,camp)
	check(stock.credit_external("oak_branch",200,"fixture:safety"),"Finite communal stock")
	return {"world":world,"stock":stock,"owner":owner,"camp":camp,"survival":survival,"safety":safety}

func tick(a:Dictionary,day:int,used:int,techs:Array=[],era:String="Stone Age")->Dictionary:
	check(advance(a.owner,day,128,true),"Actual completed stock boundary "+str(day))
	var result:Dictionary=a.safety.advance_day(day,a.survival,techs,era,used)
	check(result.ok,"Safety step "+str(day))
	return result

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=SafetyBuildings.expand(def_data)
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	var a:=setup();var b:=setup()
	check(not a.safety.advance_day(1,a.survival,[],"Stone Age").ok,"Reject premature day")
	check(a.safety.staff_plan([],"Stone Age",a.survival.workforce_residents(),29).size()==1,"Actual residual workforce permits only one guard")
	check(a.safety.staff_plan([],"Stone Age",a.survival.workforce_residents(),30).is_empty(),"Exhausted shared workforce permits no guards")
	var staff:Array=a.safety.staff_plan([],"Stone Age",a.survival.workforce_residents(),3)
	check(staff.size()==2 and staff[0].entity_id=="camp-04" and staff[1].entity_id=="camp-05","Disjoint deterministic staff after three occupied slots")
	for d in range(1,71):
		tick(a,d,30);tick(b,d,0)
	check(a.safety.view().thefts>0,"Unstaffed settlement actual theft")
	check(a.safety.view().thefts>=b.safety.view().thefts,"Guards reduce deterministic theft attempts")
	check(b.safety.view().guard_count==2 and b.safety.view().risk_permille==280,"Two real starter guards lower risk")
	check(b.safety.last_profession("camp-01")=="Guard","Actual last duty")
	check(a.stock.available("oak_branch")+int(a.safety.view().missing_stock.get("oak_branch",0))==200,"Actual theft stock reservation balances")
	check(b.stock.available("oak_branch")+int(b.safety.view().missing_stock.get("oak_branch",0))==200,"Recoveries return exact finite stock")
	check(a.stock.audit().valid and b.stock.audit().valid,"Production conservation audit")
	check(not a.safety.report_since(0).is_empty(),"Actual incident journal")
	var raw:Dictionary=JSON.parse_string(JSON.stringify(a.safety.snapshot()))
	var stock_raw:Dictionary=JSON.parse_string(JSON.stringify(a.stock.snapshot()))
	var loaded:=Safety.new(a.world,a.stock,a.owner,a.camp)
	check(loaded.restore(raw,70,stock_raw,a.survival),"JSON roundtrip with actual receipts")
	check(JSON.stringify(loaded.snapshot(),"",true)==JSON.stringify(a.safety.snapshot(),"",true),"Exact persistent safety state")
	check(not loaded.restore({},70,stock_raw,a.survival),"Cannot silently migrate away actual theft receipts")
	var bad:Dictionary=raw.duplicate(true)
	var key:String=bad.cases.keys()[0]
	bad.cases[key].units=17
	check(not loaded.restore(bad,70,stock_raw,a.survival),"Reject invented unit count")
	var corrupted:Dictionary=stock_raw.duplicate(true);corrupted.reservations["safety:763:2"]={"status":"reserved","requirements":{"oak_branch":1},"hour":48}
	check(not loaded.restore(raw,70,corrupted,a.survival),"Reject orphan safety reservation")
	var before:int=a.stock.available("oak_branch")
	check(a.safety.advance_day(70,a.survival,[],"Stone Age",0).ok and a.stock.available("oak_branch")==before,"Repeated day does not duplicate work")
	for d in range(71,141):tick(a,d,0)
	check(a.safety.view().recovered>0,"Staff recover actual missing stock")
	check(a.stock.available("oak_branch")+int(a.safety.view().missing_stock.get("oak_branch",0))==200,"Recovery precise conservation")
	check(a.safety.report_since(70).any(func(e):return str(e.key).begins_with("recovery:") and "Arun (Guard)" in e.text),"Named real guard recovery report")
	var new_raw:Dictionary=JSON.parse_string(JSON.stringify(a.safety.snapshot()))
	check(loaded.restore(new_raw,140,a.stock.snapshot(),a.survival),"Recovered cases restore")
	# Actual built and staffed buildings; no research bypass.
	var c:=setup();var specs:=["BLD-000036","BLD-920010"]
	var techs:=["stone_tools","wood.basic","masonry","research.safety_watch","research.safety_police"]
	for i in specs.size():
		var id:String=specs[i];var definition:Dictionary=c.owner.definition(id)
		check(not definition.is_empty(),"Real safety construction definition "+id)
		add_materials(c.stock,definition,id)
		var place:Dictionary=c.owner.place(id,0,float(70+60*i)/c.world.radius,0,techs,false,"Classical")
		check(place.ok,"Actually place "+id+" "+str(place))
		if place.ok:check(c.owner.set_crew(place.instance.id,6).ok,"Actual work crew for "+id)
	for d in range(1,10):tick(c,d,0,techs,"Classical")
	var v:Dictionary=c.safety.view()
	check(v.watch_count==2 and v.police_count==4 and v.risk_permille==25,"Completed staffed watch and police materially reduce risk")
	check(c.safety.staff_plan([],"Classical",c.survival.workforce_residents()).size()==2,"Completed buildings without research do not recruit specialists")
	check(c.safety.staff_plan(techs,"Stone Age",c.survival.workforce_residents()).size()==2,"Era gate preserved")
	for p in c.survival.states.values():p.death_day=9
	check(c.safety.staff_plan(techs,"Classical",c.survival.workforce_residents()).is_empty(),"Dead citizens not staffed")
	print("CITY_PUBLIC_SAFETY_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
