extends "res://game/tests/verify_construction.gd"
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")

class Ground extends FixtureWorld:
	var temp:=20.0
	var sampled_day:=-1
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		sampled_day=_day
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"temp":temp,"climate":{"temperature_c":temp}}
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+north/radius,lon+east/radius]

func setup(temp:float,supplies:Dictionary)->Dictionary:
	var world:=Ground.new();world.temp=temp
	var stock=Production.new(catalog)
	var owner=make(world,stock,0,2)
	var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	for id in supplies:check(stock.credit_external(id,int(supplies[id]),"fixture:survival:"+id),"Finite fixture "+id)
	return {"world":world,"stock":stock,"owner":owner,"camp":camp,"survival":Survival.new(world,stock,owner,camp)}

func tick(a:Dictionary,day:int)->Dictionary:
	check(advance(a.owner,day,128,true),"Actual completed construction/production boundary "+str(day))
	var r:Dictionary=a.survival.advance_day(day)
	check(r.ok,"Actual daily survival step "+str(day))
	return r

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"));catalog=Catalog.new()
	check(catalog.valid,"Real production catalog")
	var a:=setup(20.0,Camp.SUPPLIES)
	check(a.survival.living_count()==30 and a.survival.workforce_capacity()==30,"Original stable thirty-citizen camp")
	check(not a.survival.advance_day(1).ok,"Cannot run survival before authoritative stock day")
	for day in range(1,4):
		var r:=tick(a,day)
		check(r.food==30 and r.water==30 and a.survival.living_count()==30,"One finite ration of food and water per resident")
		check(a.world.sampled_day==180+day,"Actual climate uses V2 July seasonal offset")
		check(a.stock.available("hazelnut")==90-30*day and a.stock.available("rainwater")==90-30*day,"Exact consumed stock, no duplicate")
		check(a.stock.reservation("survival:763:"+str(day)).status=="consumed","Actual consumed ration receipt")
		var ta:int=a.survival.total_food
		check(a.survival.advance_day(day).ok and a.survival.total_food==ta,"Repeated boundary cannot spend stock twice")
	var day4:=tick(a,4)
	check(day4.food==0 and day4.water==0 and day4.events.size()==2 and day4.events.any(func(e):return str(e.key).begins_with("survival:water_shortage:")),"Actual shortage warnings before deaths")
	for d in range(5,10):tick(a,d)
	check(a.survival.living_count()==30,"No dehydration death before first tolerance threshold on day ten")
	check(a.survival.workforce_capacity()<30 and a.survival.report_since(0).any(func(e):return str(e.key).begins_with("protest:start:")),"Unmet necessities trigger real voluntary labor withdrawal")
	check(a.survival.report_since(0).any(func(e):return str(e.key).begins_with("survival:thirst_danger:")),"Danger warning precedes named death")
	var d10:=tick(a,10)
	check(d10.deaths.size()==10 and d10.living==20,"Staggered dehydration onset, not simultaneous extinction")
	check(d10.deaths.all(func(e):return e.cause=="dehydration" and not str(e.name).is_empty() and e.profession.is_empty() and e.day==10),"Death report has actual name/cause/day; no invented profession")
	var raw:Dictionary=JSON.parse_string(JSON.stringify(a.survival.snapshot()))
	var stock_raw:Dictionary=JSON.parse_string(JSON.stringify(a.stock.snapshot()))
	var loaded:=Survival.new(a.world,a.stock,a.owner,a.camp)
	check(loaded.restore(raw,10,stock_raw),"JSON survival save restores and cross-validates ledger")
	check(JSON.stringify(loaded.snapshot())==JSON.stringify(a.survival.snapshot()),"Exact survival round-trip")
	check(loaded.expected_reservation_ids().size()==3 and loaded.living_count()==20,"Exact owned ration receipt and living roster restore")
	check(loaded.report_since(9).filter(func(e):return str(e.key).begins_with("death:")).size()==10,"Stable death reports after reload")
	var bad:=raw.duplicate(true);bad.total_food=91
	check(not loaded.restore(bad,10,stock_raw),"Tampered ration total rejected")
	bad=raw.duplicate(true);bad.states["camp-01"].death_day=1;bad.states["camp-01"].cause="natural cause"
	check(not loaded.restore(bad,10,stock_raw),"Invented death record rejected")
	var altered:=stock_raw.duplicate(true);altered.reservations["survival:763:1"].status="released"
	check(not loaded.restore(raw,10,altered),"Unconsumed receipt rejected")
	tick(a,11);tick(a,12)
	check(a.survival.living_count()==0 and a.survival.workforce_capacity()==0 and a.survival.living_residents().is_empty(),"Actual extinction and no dead workers")
	check(a.survival.report_since(0).filter(func(e):return str(e.key).begins_with("death:")).size()==30,"All identities remain in persistent death history")
	check(a.stock.audit().valid,"Ration resource conservation audit")
	tick(a,13)
	check(a.survival.living_count()==0 and a.survival.ration_days==3,"No rations credited to dead population")

	var recover:=setup(20.0,{"hazelnut":90,"rainwater":90})
	for d in range(1,10):tick(recover,d)
	check(recover.survival.workforce_capacity()<30,"Protest fixture withdrew labor")
	check(recover.stock.credit_external("hazelnut",200,"fixture:recovery:food") and recover.stock.credit_external("rainwater",200,"fixture:recovery:water"),"Actual finite relief stock")
	for d in range(10,14):tick(recover,d)
	check(recover.survival.living_count()==30 and recover.survival.workforce_capacity()==30,"Rations restore survival and voluntary work")
	check(recover.survival.report_since(9).any(func(e):return str(e.key).begins_with("protest:end:")),"Return-to-work report follows actual replenishment")

	var starve:=setup(20.0,{"spring_water":1000,"wheat_flour":100,"deer_hide":100,"bread_wheat":100})
	for d in range(1,22):tick(starve,d)
	check(starve.survival.living_count()==30,"Hunger alone has sustained variable tolerance")
	check(starve.stock.available("wheat_flour")==100 and starve.stock.available("deer_hide")==100 and starve.stock.available("bread_wheat")==100,"Non-meal materials and seed stores are not silently consumed")
	var hunger:=tick(starve,22)
	check(not hunger.deaths.is_empty() and hunger.deaths.all(func(e):return e.cause=="starvation"),"Starvation with adequate water can cause real deaths")

	var cold:=setup(-7.0,{"hazelnut":1000,"spring_water":1000})
	var shelter:Dictionary=cold.owner.definition("BLD-000001")
	add_materials(cold.stock,shelter,"survival-shelter")
	var point:Array=cold.world.geodesic(0,0,60,0)
	var planned:Dictionary=cold.owner.place("BLD-000001",point[0],point[1],0,[],false,"Stone Age")
	check(planned.ok,"Actual shelter blueprint planned")
	if planned.ok:check(cold.owner.set_crew(planned.instance.id,2).ok,"Actual crew assignment")
	for d in range(1,6):tick(cold,d)
	check(cold.survival.last_summary.sheltered>0,"Operational actual shelter supplies bounded protection")
	check(cold.survival.states.values().any(func(st):return st.sheltered and st.cold<10),"Shelter lowers cold exposure")
	var cold_deaths:Array=[]
	for d in range(6,11):
		var r:=tick(cold,d);cold_deaths.append_array(r.deaths)
	check(not cold_deaths.is_empty() and cold_deaths.all(func(e):return e.cause=="cold exposure"),"Sustained actual cold can kill without adequate shelter")
	check(cold.stock.audit().valid,"Shelter and ration ledgers remain conserved")

	var hot:=setup(55.0,{"hazelnut":1000,"spring_water":1000})
	var heat_deaths:Array=[]
	for d in range(1,6):heat_deaths.append_array(tick(hot,d).deaths)
	check(not heat_deaths.is_empty() and heat_deaths.all(func(e):return e.cause=="heat exposure"),"Sustained actual extreme heat can kill despite adequate ration water")

	var legacy:=setup(20.0,{})
	check(advance(legacy.owner,10,128,true),"Legacy fixture completed day")
	check(legacy.survival.restore({},10,legacy.stock.snapshot()) and legacy.survival.start_day==10 and legacy.survival.last_day==10 and legacy.survival.living_count()==30,"Legacy save migrates at its date without inventing earlier deaths or rations")
	check(legacy.survival.report_since(0).is_empty(),"No fabricated historical events on migration")
	print("CITY_CITIZEN_SURVIVAL_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
