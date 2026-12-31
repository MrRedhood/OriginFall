extends "res://game/tests/verify_construction.gd"
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Families=preload("res://game/scripts/city_citizen_families.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")

class Ground extends FixtureWorld:
	var temperatures:Dictionary={}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"temp":temperatures.get(_day,20.0),"climate":{"temperature_c":temperatures.get(_day,20.0)}}
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+north/radius,lon+east/radius]

func fixture(support:bool)->Dictionary:
	var w:=Ground.new();var p=Production.new(catalog);var c=make(w,p,0,2);var camp:=Camp.new()
	camp.populate(0,0);c.assign_camp(camp.point)
	check(p.credit_external("hazelnut",100000,"test:family_food") and p.credit_external("spring_water",100000,"test:family_water"),"Actual owned finite family scenario stock")
	if support:
		for i in 3:
			var d:Dictionary=c.definition("BLD-000014");add_materials(p,d,"family-home"+str(i),4)
			var point:Array=w.geodesic(0,0,80.0+float(i)*50.0,0)
			var site:Dictionary=c.place(d.id,point[0],point[1],0,d.techs,false,"Neolithic")
			check(site.ok,"Actual longhouse construction "+str(i))
			if site.ok:check(c.set_crew(site.instance.id,8).ok,"Eight actual construction workers")
	return {"world":w,"stock":p,"owner":c,"camp":camp,"survival":Survival.new(w,p,c,camp)}

func step(a:Dictionary,day:int)->Dictionary:
	if not advance(a.owner,day,512,true):
		check(false,"Authoritative daily work "+str(day));return {}
	var r:Dictionary=a.survival.advance_day(day)
	if not r.ok:check(false,"Daily citizen boundary "+str(day))
	return r

# Synthetic lookup stress only, no fabricated simulation population or save.
# Compare original scan semantics including exact one-year and opening rules.
func benchmark_recent_parents()->void:
	var registry:=Families.new(761,null)
	var day:=20000
	for i in range(Families.MAX_LIFETIME-2):
		registry.people["fixture-%d"%i]={"opening_resident":i<30,"mother_id":"mother-%d"%(i%128),"father_id":"father-%d"%(i%128),"birth_day":day-(i*137)%4000}
	var pairs_to_check:Array=[]
	for i in 128:pairs_to_check.append(["mother-%d"%i,"father-%d"%i])
	# Include parents exactly 365 days after birth, absent IDs, and opening
	# identities: they must not falsely block a subsequent pregnancy.
	registry.people["fixture-boundary"]={"opening_resident":false,"mother_id":"boundary-m","father_id":"boundary-f","birth_day":day-365}
	registry.people["fixture-opening"]={"opening_resident":true,"mother_id":"opening-m","father_id":"opening-f","birth_day":day}
	pairs_to_check.append_array([["boundary-m","boundary-f"],["opening-m","opening-f"],["missing-m","missing-f"]])
	var slow_times:Array[int]=[];var fast_times:Array[int]=[]
	var same:=true;var digest:=""
	for repeat in 10:
		var start:=Time.get_ticks_usec();var prior:Array[bool]=[]
		for pair in pairs_to_check:
			var blocked:=false
			for p in registry.people.values():
				if not p.opening_resident and (p.mother_id==pair[0] or p.father_id==pair[1]) and day-int(p.birth_day)<365:blocked=true;break
			prior.append(blocked)
		slow_times.append(Time.get_ticks_usec()-start)
		start=Time.get_ticks_usec();var recent:=registry.recent_parent_index(day);var next:Array[bool]=[]
		for pair in pairs_to_check:next.append(recent.has(pair[0]) or recent.has(pair[1]))
		fast_times.append(Time.get_ticks_usec()-start)
		same=same and prior==next;digest=JSON.stringify(next).sha256_text()
	check(same,"Exact original recent-parent decisions for bounded large lifetime lookup")
	check(not registry.recent_parent_index(day).has("boundary-m") and not registry.recent_parent_index(day).has("opening-m"),"Opening and exact 365-day cases do not falsely block")
	slow_times.sort();fast_times.sort()
	print("FAMILY_RECENT_PARENT_BENCH synthetic_identities=",registry.people.size()," pairs=",pairs_to_check.size()," old_median_us=",slow_times[5]," index_median_us=",fast_times[5]," digest=",digest)

func check_household_limits()->void:
	var registry:=Families.new(11,null)
	var ids:Array=["a","b","c","d"]
	for id in ids:registry.people[id]={"opening_resident":true}
	registry.pairs={"a":{"father_id":"b"},"c":{"father_id":"d"}}
	registry.gestations={"a":{"father_id":"b"},"c":{"father_id":"d"}}
	var small:=registry.household_plan(0,ids,[{"id":"one","capacity":7}])
	check(small.slots==1 and small.together==1 and small.split==1 and small.reserved==1 and small.sites.one.remaining==2,"A second household needs its own space even with spare beds")
	var large:=registry.household_plan(0,ids,[{"id":"two","capacity":8}])
	check(large.slots==2 and large.reserved==2 and large.split==0 and large.assigned.size()==4,"Larger home accepts both families and reserves both births")
	ids.reverse()
	check(registry.household_plan(0,ids,[{"id":"two","capacity":8}])==large,"Registry input order cannot decide a housing tie")
	registry.settle_homes(large)
	var new_homes:=[{"id":"closer","capacity":3},{"id":"two","capacity":8}]
	var stable:=registry.household_plan(1,ids,new_homes)
	check(stable.assigned.a.id=="two" and stable.assigned.c.id=="two","New smaller home does not uproot existing households")
	var relocated:=registry.household_plan(2,ids,[{"id":"replacement","capacity":8}])
	check(relocated.assigned.a.id=="replacement" and relocated.assigned.c.id=="replacement","Closed home cannot grant shelter")
	registry.gestations.clear()
	var guests:=registry.household_plan(3,["a","b","c","d","0"],new_homes)
	check(guests.assigned["0"].id=="closer" and guests.assigned.a.id=="two","Boarders keep their beds ahead of an earlier-sorting newcomer")
	registry.gestations={"a":{},"c":{}}
	var closed:=registry.household_plan(0,ids,[])
	check(closed.assigned.is_empty() and closed.reserved==0 and closed.split==2,"Closed sites cannot hold phantom reservations")

func check_courtyard()->void:
	var town:=fixture(false)
	var d:Dictionary=town.owner.definition("BLD-000015")
	add_materials(town.stock,d,"courtyard-test",4)
	var point:Array=town.world.geodesic(0,0,90,0)
	var build:Dictionary=town.owner.place(d.id,point[0],point[1],0,d.techs,false,d.era)
	check(build.ok,"Build a real courtyard home")
	if not build.ok:return
	check(town.survival._homes().is_empty(),"An unfinished courtyard offers no beds")
	check(town.owner.set_crew(build.instance.id,8).ok and advance(town.owner,40,512,true),"Finish courtyard with actual workers")
	var homes:Array=town.survival._homes()
	check(homes.size()==1 and homes[0].get("courtyard",false) and homes[0].capacity==8,"Only operational courtyard supplies eight beds")
	if homes.is_empty():return
	var yard:String=homes[0].id
	var cabin:={"id":"cabin","capacity":4}
	homes.push_front(cabin)
	var f:=Families.new(11,null)
	var yes:Array=[]
	var no:Array=[]
	for n in 32:
		var id:="elder-"+str(n)
		f.people[id]={"opening_resident":true,"age_origin_day":40,"age_base":60*365}
		if f.wants_courtyard(id,40):yes.append(id)
		else:no.append(id)
	check(yes.size()>=2 and no.size()>0,"Individual elder choices vary")
	if yes.size()<2 or no.is_empty():return
	var a:String=yes[0];var b:String=yes[1];var c:String=no[0]
	f.people[a].age_base-=1
	check(not f.wants_courtyard(a,40),"Day before the elder threshold is ineligible")
	f.people[a].age_base+=1
	f.residences={a:"cabin",b:"cabin",c:"cabin"}
	var plan:=f.household_plan(40,[a,c],homes)
	check(plan.assigned[a].id==yard and plan.assigned[c].id=="cabin" and plan.sites.cabin.remaining==3,"Only a willing elder releases a bed")
	check(plan==f.household_plan(40,[c,a],homes) and f.residences[a]=="cabin","Repeated forecasts are stable and read only")
	f.people["parent"]={"opening_resident":true,"age_base":25*365,"age_origin_day":40}
	f.residences["parent"]=yard
	f.gestations["parent"]={}
	var booked:=f.household_plan(40,[a,"parent"],[cabin,{"id":yard,"capacity":2,"courtyard":true}])
	check(booked.reserved==1 and booked.sites[yard].expected==1 and booked.assigned[a].id=="cabin","Volunteers cannot use an expected child's bed")
	f.gestations.clear()
	f.pairs[a]={"father_id":c}
	check(f.household_plan(40,[a,c],homes).sites[yard].people.is_empty(),"Partner declining prevents a move")
	check(f.household_plan(40,[a],homes).sites[yard].people.is_empty(),"Partner absent from shelter list cannot consent")
	f.pairs[a].father_id=b
	var tight:=[cabin,{"id":"small","capacity":1,"courtyard":true}]
	check(f.household_plan(40,[a,b],tight).sites.small.people.is_empty(),"One vacancy cannot split partners")
	f.people["child"]={"opening_resident":false,"age_base":365,"age_origin_day":40,"mother_id":a,"father_id":b}
	check(f.household_plan(40,[a,b,"child"],homes).sites.cabin.people.size()==3,"Dependent children keep their guardians")
	plan=f.household_plan(40,[a,b],homes)
	check(plan.sites.cabin.remaining==4 and plan.sites[yard].remaining==6,"Mutual move releases both family beds")
	f.settle_homes(plan)
	check(f.residences[a]==yard and f.residences[b]==yard,"Day-end registration stores both choices")
	check(f.household_plan(41,[a,b],homes)==plan,"Courtyard residents retain their beds")
	check(f.household_plan(41,[a,b],[cabin]).sites.cabin.people.size()==2,"Closure returns residents to available housing")

func run()->void:
	check_household_limits()
	benchmark_recent_parents()
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"));catalog=Catalog.new()
	check(catalog.valid,"Actual stock catalog")
	check_courtyard()
	var a:=fixture(true)
	check(Families.family_stress(0,0,0,0)==0 and Families.family_stress(30,40,2250,0)==0,"Healthy founding town with spare capacity has no stress")
	check(Families.family_stress(30,30,2250,0)==15 and Families.family_stress(30,40,1950,3)==14,"Housing, wellbeing and illness contribute independently")
	check(Families.family_stress(190,300,14250,0)==20 and Families.family_stress(256,0,0,256)==100,"Population pressure and total stress bounded")
	var family=a.survival.families
	check(not family._postpone("m","f","1",0) and family._postpone("m","f","1",100) and family._postpone("m","f","2",50)==family._postpone("m","f","2",50),"Seeded family timing respects stress limits")
	var original:Array=a.camp.residents.duplicate(true)
	var replay:=Families.new(a.world.world_seed,a.camp)
	var fragmented:Array=[]
	for n in 45:fragmented.append({"id":"single-%d"%n,"capacity":1})
	var awaiting:Dictionary={}
	var birth_day:=-1
	var birth_rows:Array=[]
	var newborn_id:=""
	var found_pregnancy:=false
	var conception_restore:=false
	var no_early_birth:=true
	var capacity_valid:=true
	var marriage_seen:=false
	var withdrawal_seen:=false
	var dating_seen:=false
	for day in range(1,1081):
		var prior_pairs:Dictionary=a.survival.families.pairs.duplicate(true)
		var result:=step(a,day)
		if result.is_empty() or not result.get("ok",false):quit(1);return
		for mother in prior_pairs:
			var father:String=str(prior_pairs[mother].father_id)
			if Families.month_key(day)!=Families.month_key(day-1) and (a.survival.families._ends_relationship(mother,Families.month_key(day)) or a.survival.families._ends_relationship(father,Families.month_key(day))):
				if a.survival.families.relationship(mother).status=="single" and a.survival.families.relationship(father).status=="single":withdrawal_seen=true
		for mother in a.survival.families.pairs:
			var pair:Dictionary=a.survival.families.pairs[mother]
			if pair.status=="dating":dating_seen=true
			if pair.status=="married" and not marriage_seen:
				marriage_seen=true
				var father:String=str(pair.father_id);var married:int=int(pair.married_day)
				check(a.survival.families.wants_marriage(mother,married) and a.survival.families.wants_marriage(father,married),"Marriage follows separate mutual choices")
				check(a.survival.families.relationship(father).partner_id==mother and a.survival.families.relationship(mother).partner_id==father,"Persistent reciprocal dating or marriage status")
		if not found_pregnancy:
			replay.advance_day(day,a.survival.states,100000,100000,a.survival._housing_capacity(),fragmented)
		if not found_pregnancy and not a.survival.families.gestations.is_empty():
			check(replay.gestations.is_empty() and replay.pairs==a.survival.families.pairs,"Same relationships and total beds cannot start a family across one-bed homes")
			var allocation:Dictionary=a.survival._current_households()
			check(allocation.reserved==a.survival.families.gestations.size() and allocation.assigned.size()==30,"Pregnancy reserves a bed without adding a resident")
			var emergency:Dictionary=family.household_plan(day,a.survival.states.keys(),[{"id":"temporary","capacity":30}])
			check(emergency.assigned.size()==30 and emergency.reserved==0,"Living residents keep beds after loss of housing")
			found_pregnancy=true
			var mother:String=str(a.survival.families.gestations.keys()[0])
			var gestation:Dictionary=a.survival.families.gestations[mother].duplicate(true)
			awaiting={"mother":mother,"father":gestation.father_id,"conception_day":gestation.conception_day,"due_day":gestation.due_day}
			check(int(gestation.due_day)-int(gestation.conception_day)==Families.GESTATION_DAYS,"Abstract gestation lasts exact 274 completed days")
			check(int(a.survival.families.pairs[mother].bond_months)>=3,"Conception requires sustained mutual adult contacts")
			check(a.survival.families.pairs[mother].status=="dating","Parenthood does not require marriage or an education status")
			check(gestation.mother_willing and gestation.father_willing and a.survival.families.wants_child(mother,day) and a.survival.families.wants_child(gestation.father_id,day),"Both parents independently chose parenthood")
			check(a.survival.families.adult(mother,day) and a.survival.families.adult(gestation.father_id,day),"No minor participants")
			check(a.survival._housing_capacity()>=31 and a.stock.available("spring_water")>=31*Families.DESIRED_FOOD_DAYS,"Conception reflects actual spare shelter and finite reserve")
			var raw:Dictionary=JSON.parse_string(JSON.stringify(a.survival.snapshot()))
			var stock_raw:Dictionary=JSON.parse_string(JSON.stringify(a.stock.snapshot()))
			var loaded:=Survival.new(a.world,a.stock,a.owner,a.camp)
			conception_restore=loaded.restore(raw,day,stock_raw)
			check(conception_restore and JSON.stringify(loaded.snapshot())==JSON.stringify(a.survival.snapshot()),"Pregnancy, consent state, relationships and receipts restore exactly")
		if found_pregnancy and day<int(awaiting.due_day):
			for person in a.survival.all_residents():
				if person.mother_id==awaiting.mother and person.father_id==awaiting.father:no_early_birth=false
		if not result.births.is_empty():
			birth_rows.append_array(result.births)
			for row in result.births:
				if found_pregnancy and row.mother_id==awaiting.mother and row.father_id==awaiting.father and newborn_id.is_empty():
					newborn_id=row.entity_id;birth_day=day
		if a.survival.living_count()>Families.MAX_LIVING or a.survival.all_residents().size()>Families.MAX_LIFETIME:capacity_valid=false
		if day>int(awaiting.get("due_day",1080))+10 and not newborn_id.is_empty() and marriage_seen and withdrawal_seen:break
	check(dating_seen and marriage_seen and withdrawal_seen,"Dating, optional marriage, and independent relationship withdrawal occur")
	check(found_pregnancy and conception_restore,"Supported camp genuinely reaches a persistent voluntary pregnancy")
	check(no_early_birth,"No newborn appears before gestation finishes")
	check(not newborn_id.is_empty() and birth_day==int(awaiting.get("due_day",-1)),"Newborn actually arrives at exact due day")
	check(capacity_valid and a.survival.birth_count()>0 and a.survival.living_count()==30+a.survival.birth_count(),"Population grows only by genuine births and respects cap")
	check(a.camp.residents==original,"Canonical opening 30 identities remain unchanged")
	var all:Array=a.survival.all_residents();var ids:Dictionary={};var names:Dictionary={}
	for person in all:
		ids[person.entity_id]=true;names[person.display_name]=true
	check(ids.size()==all.size() and names.size()==all.size(),"Persistent generated IDs and names never repeat")
	var child:Dictionary={}
	for person in all:
		if person.entity_id==newborn_id:child=person
	check(not child.is_empty() and child.visual_stage=="infant" and child.age_days<18*365 and child.mother_id==awaiting.mother and child.father_id==awaiting.father,"Actual infant life stage and persistent parentage")
	check(a.survival.workforce_capacity()==30 and not a.survival.workforce_residents().any(func(r):return r.entity_id==newborn_id),"Newborn not part of adult workforce")
	check(a.survival.monthly_birth_counts().get(Families.month_key(birth_day),0)>=1 and a.survival.births_this_month(birth_day)>=1,"Monthly birth count uses actual civil month")
	var total:=0
	for n in a.survival.monthly_birth_counts().values():total+=int(n)
	check(total==a.survival.birth_count(),"Monthly counts cover all born residents exactly")
	check(a.survival.report_since(birth_day-1).any(func(e):return e.key=="birth:"+newborn_id),"Persistent named birth journal event")
	check(a.survival.families._close_kin(newborn_id,awaiting.mother) and a.survival.families._close_kin(newborn_id,awaiting.father),"Parent-child pairing refused by known kinship")
	if not child.is_empty():
		var age_zero:int=a.survival.families.age_days(newborn_id,birth_day)
		check(age_zero==0 and not a.survival.families.adult(newborn_id,birth_day+18*365-1) and a.survival.families.adult(newborn_id,birth_day+18*365),"Exact maturation boundary on elapsed game time")
		var lifedays:int=a.survival.families.people[newborn_id].lifespan_days
		var clean:=Survival._initial_state()
		check(Survival._cause(newborn_id,clean,birth_day+lifedays-1,a.survival.families)=="" and Survival._cause(newborn_id,clean,birth_day+lifedays,a.survival.families)=="old age","Born citizen has finite deterministic natural lifespan")
	var current:int=a.survival.last_day
	var birth_receipt:Dictionary=a.stock.reservation("survival:763:"+str(birth_day))
	var next_receipt:Dictionary=a.stock.reservation("survival:763:"+str(birth_day+1))
	var birth_consumed:int=int(birth_receipt.requirements.get("hazelnut",0))
	var next_consumed:int=int(next_receipt.requirements.get("hazelnut",0))
	check(next_consumed>birth_consumed,"Newborn receives owned household rations starting next completed day")
	var final_state:Dictionary=JSON.parse_string(JSON.stringify(a.survival.snapshot()))
	var final_stock:Dictionary=JSON.parse_string(JSON.stringify(a.stock.snapshot()))
	var restored:=Survival.new(a.world,a.stock,a.owner,a.camp)
	check(restored.restore(final_state,current,final_stock) and JSON.stringify(restored.snapshot())==JSON.stringify(a.survival.snapshot()),"Dynamic registry, age, births, gestations and ration history save/restore")
	var tamper:=final_state.duplicate(true)
	if not newborn_id.is_empty():
		tamper.families.people[newborn_id].mother_id=newborn_id
		check(not restored.restore(tamper,current,final_stock),"Corrupted self-parentage rejected")
	check(a.stock.audit().valid,"Growing population stock ledger conservation audit")
	# An actual born dependent is subject to the same finite survival model.
	# Drain the test fixture's owned water explicitly, not via fake death flags.
	var remaining_water:int=a.stock.available("spring_water")
	check(a.stock.reserve_inputs({"spring_water":remaining_water},"test:family_water_exhaustion") and a.stock.consume_reservation("test:family_water_exhaustion"),"Actual finite water exhaustion")
	for d in range(current+1,current+7):
		var deprived:=step(a,d)
		if deprived.is_empty() or not deprived.ok:quit(1);return
	var lost:Dictionary=a.survival.states.get(newborn_id,{})
	check(int(lost.get("death_day",-1))>current and lost.get("cause")=="dehydration","Born infant can actually die when dependent water rations run out")
	check(a.survival.birth_count()>=1 and a.survival.all_residents().any(func(person):return person.entity_id==newborn_id and not person.alive),"Dead born resident stays in birth and identity history")
	check(a.survival.report_since(current).any(func(e):return e.key=="death:"+newborn_id and e.name==child.display_name),"Born citizen named death appears in historical journal")
	check(a.survival.monthly_death_counts().get(Families.month_key(int(lost.get("death_day",-1))),0)>=1,"Actual born death contributes to civil monthly counts")
	var dead_child_save:Dictionary=JSON.parse_string(JSON.stringify(a.survival.snapshot()))
	var dead_child_load:=Survival.new(a.world,a.stock,a.owner,a.camp)
	check(dead_child_load.restore(dead_child_save,a.survival.last_day,JSON.parse_string(JSON.stringify(a.stock.snapshot()))),"Born citizen death and parentage survive save/load")


	# A healthy but unsheltered camp has no artificial pregnancies in spite
	# of abundant food/water; no forced births for population pressure.
	var b:=fixture(false)
	for day in range(1,500):
		var row:=step(b,day)
		if row.is_empty() or not row.ok:quit(1);return
	check(b.survival.pregnancy_count()==0 and b.survival.birth_count()==0 and b.survival.living_count()==30,"No births or pregnancies when actual spare shelter is absent")
	# The previous survival schema has no historical birth or age records.
	var legacy:Dictionary=b.survival.snapshot();legacy.erase("families");legacy.schema=1;legacy.summary.erase("births")
	for st in legacy.states.values():
		for field in Survival.CRISIS_FIELDS:st.erase(field)
	var migrated:=Survival.new(b.world,b.stock,b.owner,b.camp)
	check(migrated.restore(JSON.parse_string(JSON.stringify(legacy)),b.survival.last_day,b.stock.snapshot()) and migrated.birth_count()==0 and migrated.living_count()==30,"Schema 1 preserves actual prior population without inventing historical births")
	print("CITY_CITIZEN_FAMILIES_QA checks=",tested," failures=",failed," births=",a.survival.birth_count()," first_birth=",birth_day," pregnant=",a.survival.pregnancy_count())
	quit(1 if failed else 0)
