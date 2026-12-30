extends "res://game/tests/verify_city_citizen_survival.gd"
const Civic=preload("res://game/scripts/city_civic_services.gd")
const Campus=preload("res://game/scripts/campus_catalog.gd")
const CivicCatalog=preload("res://game/scripts/civic_catalog.gd")

func care_setup(with_supply:bool=true)->Dictionary:
	var result:=setup(20.0,{"hazelnut":5000,"rainwater":5000})
	result.owner.reconcile_city_workforce(30)
	result["civic"]=Civic.new(result.world,result.stock,result.owner)
	if with_supply:
		check(result.stock.credit_external("plantain_leaf",500,"fixture:care:herb"),"Own finite gatherable clinic material")
		check(result.stock.credit_external("linen_cloth",500,"fixture:care:linen"),"Own finite hospital linen material")
	return result
func building(a:Dictionary,id:String,pos:int)->String:
	var d:Dictionary=a.owner.definition(id)
	check(not d.is_empty(),"Real existing visual/gameplay definition "+id)
	if d.is_empty():return ""
	add_materials(a.stock,d,"care:"+id,20)
	var techs:Array=d.techs.duplicate();techs.append_array(["research.medicine_novice","research.medicine_advanced"])
	var planned:Dictionary=a.owner.place(id,0,float(pos)/a.world.radius,0,techs,false,"Industrial")
	check(planned.ok,"Actual campus placement "+id+" "+str(planned.get("reason","")))
	if not planned.ok:return ""
	check(a.owner.set_crew(planned.instance.id,10).ok,"Assign actual construction workers")
	return str(planned.instance.id)
func care_tick(a:Dictionary,day:int,techs:Array,used:int=0,occupied:Array=[])->Dictionary:
	check(advance(a.owner,day,1024,true),"Actual completed stock boundary "+str(day))
	var result:Dictionary=a.civic.advance_day(day,a.survival,techs,"Industrial",used,null,occupied)
	check(result.ok,"Actual care planning "+str(day))
	var survived:Dictionary=a.survival.advance_day(day,80,a.civic.benefits())
	check(survived.ok,"Apply genuine care benefits and finite physical rations")
	return result
func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Campus.expand(def_data);def_data=CivicCatalog.expand(def_data)
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	var treated:=care_setup();var no_supply:=care_setup(false);var locked:=care_setup()
	var clinic:=building(treated,Civic.CLINIC,150);var hospital:=building(treated,Civic.HOSPITAL,250)
	var other_clinic:=building(no_supply,Civic.CLINIC,150);var other_hospital:=building(no_supply,Civic.HOSPITAL,250)
	var locked_clinic:=building(locked,Civic.CLINIC,150)
	var techs:=["research.medicine_novice","research.medicine_advanced"]
	check(not treated.civic.advance_day(1,treated.survival,techs,"Industrial").ok,"Reject uncompleted stock boundary")
	var seen_clinic:=false;var seen_hospital:=false;var named:=false
	for day in range(1,40):
		var result:=care_tick(treated,day,techs)
		care_tick(no_supply,day,techs)
		care_tick(locked,day,[])
		var view:Dictionary=treated.civic.view()
		if view.clinic_visits_today>0:seen_clinic=true
		if view.hospital_visits_today>0:seen_hospital=true
		if result.crew_spent_today>0:
			named=true
			check(result.crew_spent_today==view.staff.size(),"Count named care workers actually delivering service")
			check(view.visits_today<=maxi(0,view.staff.size()*6),"Bound genuine patient capacity")
			check(treated.stock.reservation("civic-care:763:"+str(day)).status=="consumed","Real finite-care receipt")
		check(no_supply.civic.view().visits_today==0,"No materials: no fabricated service")
		check(locked.civic.view().visits_today==0,"No research: no fabricated service")
	check(seen_clinic and seen_hospital and named,"Both actual permitted facilities deliver staffed visits")
	check(treated.owner.is_operational(clinic) and treated.owner.is_operational(hospital) and no_supply.owner.is_operational(other_clinic) and no_supply.owner.is_operational(other_hospital) and locked.owner.is_operational(locked_clinic),"Control facilities genuinely constructed")
	check(treated.survival.mean_wellbeing()>no_supply.survival.mean_wellbeing(),"Measurable relief vs same buildings not supplied")
	check(treated.survival.total_food==no_supply.survival.total_food and treated.survival.total_water==no_supply.survival.total_water,"Physical consumption unchanged")
	var v:Dictionary=treated.civic.view()
	check(treated.stock.available("plantain_leaf")==500-int(v.total_clinic_visits)-int(v.total_hospital_visits),"Exact herb conservation")
	check(treated.stock.available("linen_cloth")==500-int(v.total_hospital_visits),"Exact cloth conservation")
	check(treated.stock.audit().valid and not treated.civic.report_since(0).is_empty(),"Actual audit and journal")
	var raw:Dictionary=JSON.parse_string(JSON.stringify(treated.civic.snapshot()))
	var loaded:=Civic.new(treated.world,treated.stock,treated.owner)
	check(loaded.restore(raw,39,treated.survival,treated.stock.snapshot()),"Validated save/load with source ledger")
	check(JSON.stringify(loaded.snapshot(),"",true)==JSON.stringify(treated.civic.snapshot(),"",true),"Exact restore state")
	var corrupt:=raw.duplicate(true);var key:String=corrupt.history.keys()[0];corrupt.history[key].clinic+=1
	check(not loaded.restore(corrupt,39,treated.survival,treated.stock.snapshot()),"Reject tampered visit receipt")
	check(treated.civic.advance_day(39,treated.survival,techs,"Industrial").crew_spent_today==0,"Repeated completed day no duplicate work")
	var old:int=treated.stock.available("plantain_leaf")
	care_tick(treated,40,techs,30)
	check(treated.civic.view().visits_today==0 and treated.stock.available("plantain_leaf")==old,"No free workforce, no visits or consumed resources")
	var occupied:Array=[]
	for p in treated.survival.workforce_residents():occupied.append(p.entity_id)
	care_tick(treated,41,techs,0,occupied)
	check(treated.civic.staff_assignments().is_empty(),"No duplicated existing named workers")
	var before_care:Dictionary=treated.civic.snapshot()
	check(advance(treated.owner,42,1024,true),"Completed stock pending civic step")
	var previous:=Civic.new(treated.world,treated.stock,treated.owner)
	check(previous.restore(before_care,42,treated.survival,treated.stock.snapshot()),"Mid-step restore before civic day")
	check(not treated.survival.advance_day(42,80,{"nonexistent":3}).ok,"Invalid benefit fails at actual boundary")
	var plan:Dictionary=treated.civic.advance_day(42,treated.survival,techs,"Industrial")
	check(plan.ok and treated.civic.view().visits_today>0,"Mid-step care visits consumed before survival")
	var mid:=Civic.new(treated.world,treated.stock,treated.owner)
	check(mid.restore(treated.civic.snapshot(),42,treated.survival,treated.stock.snapshot()),"Mid-step restore after civic before survival")
	check(mid.benefits()==treated.civic.benefits(),"Pending actual relief preserved without duplicate consumption")
	check(mid.advance_day(42,treated.survival,techs,"Industrial").crew_spent_today==0,"Resumption does not repeat paid visit")
	check(treated.survival.advance_day(42,80,mid.benefits()).ok,"Restored actual benefits reach survival exactly once")
	check(not Civic.new(treated.world,treated.stock,treated.owner).restore({},42,treated.survival,treated.stock.snapshot()),"Missing history cannot orphan real civic receipts")
	var migrated:=Civic.new(no_supply.world,no_supply.stock,no_supply.owner)
	check(migrated.restore({},39,no_supply.survival,no_supply.stock.snapshot()) and migrated.synchronized(39) and migrated.expected_reservation_ids().is_empty(),"Legacy migration at real completed day with no fabricated receipts")

	print("CITY_CIVIC_SERVICES_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
