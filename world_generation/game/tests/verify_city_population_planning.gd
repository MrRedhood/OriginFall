extends "res://game/tests/verify_city_citizen_families.gd"
const Civil=preload("res://game/scripts/settlement_calendar.gd")

func check_interim()->void:
	var f:=Families.new(45,null)
	f.people={"a":{"opening_resident":true},"b":{"opening_resident":true}}
	f.pairs={"a":{"father_id":"b"}}
	var tents:=[{"id":"portable","capacity":4,"interim":true}]
	var proposed:=f.household_plan(1,["a","b"],tents,"a")
	check(proposed.reserved==0 and proposed.split==1,"Interim beds cannot authorize a new pregnancy")
	f.gestations={"a":{"father_id":"b"}}
	var displaced:=f.household_plan(1,["a","b"],tents)
	check(displaced.reserved==1 and displaced.together==1,"Already expecting family keeps an interim birth bed")
	f.settle_homes(displaced)
	var moved:=f.household_plan(2,["a","b"],tents+[{"id":"house","capacity":3}])
	check(moved.sites.house.people==["a","b"] and moved.sites.house.expected==1 and moved.sites.portable.remaining==4,"Family and birth reservation move together")
	f.people.c={"opening_resident":true}
	f.people.d={"opening_resident":true}
	f.pairs.c={"father_id":"d"}
	f.gestations={"c":{"father_id":"d"}}
	var crowded:=f.household_plan(2,["a","b","c","d"],tents+[{"id":"house","capacity":3}],"a")
	check(crowded.split==1 and crowded.sites.house.people==["c","d"],"New proposal cannot displace an expecting family into interim beds")
	var original:=def_data
	def_data=preload("res://game/scripts/city_portable_shelter_catalog.gd").expand(original)
	var t:=fixture(false)
	def_data=original
	var s:Survival=t.survival
	var houses:=["BLD-001346","BLD-001348","BLD-000014","BLD-000014","BLD-000014"]
	for i in houses.size():
		var d:Dictionary=t.owner.definition(houses[i])
		add_materials(t.stock,d,"reception"+str(i),4)
		var point:Array=t.world.geodesic(0,0,60.0+50.0*i,0.0)
		var site:Dictionary=t.owner.place(d.id,point[0],point[1],t.owner.current_day(),d.techs,false,d.era)
		check(site.ok,"Place actual housing "+houses[i]+" "+str(site.get("reason","")))
		if not site.ok:return
		check(t.owner.set_crew(site.instance.id,6).ok,"Authorize housing crew")
		if i!=3:continue
		for day in range(1,91):
			if not step(t,day).get("ok",false):return
		var offer:=s.immigration_offer(90)
		check(offer.get("interim")==8 and offer.reason.is_empty(),"All arrivals use interim beds before expansion")
		if not offer.reason.is_empty():return
		check(s.decide_immigration(90,90,true).ok,"Admit group into actual portable shelters")
		var summary:Dictionary=s.population_planning_report(90).households
		check(summary.permanent_slots==6 and summary.slots>summary.permanent_slots,"Permanent family spaces exclude interim beds")
		check(summary.interim_beds==16 and summary.interim>=8 and summary.registered==38,"Interim count reflects both paid portable buildings")
		for index in 8:
			check(s.home_report(Families.traveller_id(90,index),90).get("interim",false),"Arrival assigned an interim address")
		var copy:=Survival.new(t.world,t.stock,t.owner,t.camp)
		check(copy.restore(s.snapshot(),90,t.stock.snapshot()) and copy.population_planning_report(90).households==summary,"Interim addresses restore without a second registry")
		check(s.population_planning_report(90).households==summary,"Repeated inspection leaves registrations intact")
	for day in range(91,151):
		if not step(t,day).get("ok",false):return
	var after:Dictionary=s.population_planning_report(150).households
	check(after.interim==0 and after.interim_reserved==0 and after.registered==38,"New longhouse releases all interim beds")
	var restored:=Survival.new(t.world,t.stock,t.owner,t.camp)
	check(restored.restore(s.snapshot(),150,t.stock.snapshot()) and restored.families.residences==s.families.residences and t.stock.audit().valid,"Permanent addresses survive reload with conserved inventory")

func check_winter_admission()->void:
	var t:=fixture(false)
	var s:Survival=t.survival
	var d:Dictionary=t.owner.definition("BLD-000031")
	var hearths:Array=[]
	for i in 3:
		var hut:Dictionary=t.owner.definition("BLD-000005")
		for offset in [Vector2(-10,0),Vector2(10,0),Vector2(0,10)]:
			add_materials(t.stock,hut,"roundhouse"+str(i)+str(int(offset.x)+10))
			var pos:Array=t.world.geodesic(0,0,80.0+50.0*i+offset.x,offset.y)
			var placed:Dictionary=t.owner.place(hut.id,pos[0],pos[1],0,hut.techs,false,hut.era)
			check(placed.ok and t.owner.set_crew(placed.instance.id,2).ok,"Build roundhouse within hearth radius")
			if not placed.ok:return
		add_materials(t.stock,d,"warmth"+str(i))
		var point:Array=t.world.geodesic(0,0,80.0+50.0*i,0.0)
		var site:Dictionary=t.owner.place(d.id,point[0],point[1],0,d.techs,false,d.era)
		check(site.ok,"Place hearth between roundhouses "+str(i)+" "+str(site.get("reason","")))
		if not site.ok:return
		hearths.append(site.instance.id)
		if i<2:check(t.owner.set_crew(site.instance.id,2).ok,"Authorize first two hearths")
		else:check(t.owner.set_crew(site.instance.id,0).ok,"Keep third hearth unfinished")
	for day in range(1,91):
		if not step(t,day).get("ok",false):return
	t.world.temperatures[180+104]=10.0
	var mild:=s.immigration_offer(90)
	check(mild.reason.is_empty() and mild.heating.days==1 and mild.heating.uncovered>=8 and not mild.heating.warning.is_empty(),"A cool last forecast day warns without vetoing")
	t.world.temperatures[180+104]=0.0
	check(not s.decide_immigration(90,90,true).ok and s.immigration_offer(90).reason.contains("coverage"),"Freezing weather requires coverage for incoming residents")
	check(t.owner.set_crew(hearths[2],2).ok,"Authorize last hearth")
	var day:=90
	while day<116 and not t.owner.is_operational(hearths[2]):
		day+=1
		if not step(t,day).get("ok",false):return
	check(t.owner.is_operational(hearths[2]),"All three actual hearths completed before offer expiry")
	t.world.temperatures.clear()
	for offset in range(1,15):t.world.temperatures[180+day+offset]=-3.0
	var cold:=s.immigration_offer(day)
	check(cold.heating.required==42 and cold.heating.hearths==3 and cold.heating.uncovered==0 and cold.reason.contains("firewood"),"Fourteen cold days need exactly 42 dry firewood for three occupied hearths")
	check(t.stock.credit_external("dry_firewood",42,"test:winter_reserve"),"Provide finite heating reserve")
	var stock:Dictionary=t.stock.snapshot()
	var before:=s.snapshot()
	check(s.immigration_offer(day).reason.is_empty() and s.snapshot()==before and t.stock.snapshot()==stock,"Preview never consumes fuel or changes registrations")
	check(t.stock.reserve_inputs({"dry_firewood":1},"test:hold_fuel") and not s.decide_immigration(day,90,true).ok and s.snapshot()==before,"Committed stock cannot authorize admission")
	check(t.stock.release_reservation("test:hold_fuel") and s.decide_immigration(day,90,true).ok and t.stock.available("dry_firewood")==42,"Exact available reserve admits group without advance debit")
	check(advance(t.owner,day+1,512,true) and s.advance_day(day+1,0,{},[],[],{"techs":[],"shifts":{},"visits":[],"travellers":[]}).ok,"Settle first real winter day")
	check(s.thermal.fuel_on_day(day+1)==3 and t.stock.available("dry_firewood")==39 and t.stock.audit().valid,"Only daily receipts spend actual firewood")

func check_immigration()->void:
	var bare:=fixture(false)
	for day in range(1,121):
		if not step(bare,day).get("ok",false):return
		if day==119:
			var waiting:Dictionary=bare.survival.immigration_offer(day)
			check(waiting.open and waiting.reason.contains("beds") and not bare.survival.decide_immigration(day,90,true).ok,"No beds on final offer day")
	check(not bare.survival.immigration_offer(120).open and not bare.survival.decide_immigration(120,90,false).ok,"Expired offers cannot be answered")
	var t:=fixture(true)
	var s:Survival=t.survival
	for day in range(1,91):
		if not step(t,day).get("ok",false):return
		if day==89:check(not s.immigration_offer(day).open,"No advance admission")
	var before:=s.snapshot()
	var offer:=s.immigration_offer(90)
	check(offer.open and offer.deadline==119 and offer.reason.is_empty() and s.snapshot()==before,"Offer opens for 30 days without changing stock or people")
	check(not s.decide_immigration(90,455,true).ok,"Future offer rejected")
	check(t.stock.reserve_inputs({"spring_water":t.stock.available("spring_water")},"test:hold_water"),"Commit water before decision")
	check(not s.decide_immigration(90,90,true).ok and s.snapshot()==before,"Water shortage blocks admission without consuming offer")
	check(t.stock.release_reservation("test:hold_water"),"Release water")
	var alternate:=Survival.new(t.world,t.stock,t.owner,t.camp)
	check(alternate.restore(before,90,t.stock.snapshot()) and alternate.decide_immigration(90,90,false).ok,"Decline on a separate save")
	check(alternate.restore(alternate.snapshot(),90,t.stock.snapshot()) and not alternate.decide_immigration(90,90,true).ok and alternate.living_count()==30,"Decline survives reload")
	var stock:Dictionary=t.stock.snapshot()
	check(s.decide_immigration(90,90,true).ok and s.living_count()==38 and s.workforce_capacity()==38 and t.stock.snapshot()==stock,"Acceptance adds eight adults without retroactive ration charges")
	check(not s.decide_immigration(90,90,true).ok and s.families.residences.size()==38,"Each arrival gets one home and cannot enter twice")
	check(s.arrival_count()==8 and s.monthly_birth_counts().is_empty() and s.life_history_page(90,"birth").get("total",-1)==0,"Arrival counts never appear in birth history")
	var saved:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(),"",true,true))
	check(alternate.restore(saved,90,stock) and alternate.living_count()==38 and alternate.birth_count()==0,"Arrival day reload separates arrivals from births")
	var bad:=saved.duplicate(true)
	bad.families.people["arrival-90-0"].age_base=0
	check(not alternate.restore(bad,90,stock) and alternate.living_count()==38,"Altered newcomer fails atomically")
	bad=saved.duplicate(true);bad.families.migration.days.append(90)
	check(not alternate.restore(bad,90,stock),"Duplicate wave rejected")
	var result:=step(t,91)
	check(result.get("food")==38 and result.get("water")==38 and s.population_planning_report(91).lifetime_births==0,"Next daily rations include arrivals exactly once")
	check(alternate.restore(s.snapshot(),91,t.stock.snapshot()) and alternate.snapshot()==s.snapshot(),"Next-day migration state round trips")

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"));catalog=Catalog.new()
	check(catalog.valid,"Actual stock catalog")
	check_interim()
	check_winter_admission()
	check_immigration()
	var a:=fixture(true)
	var initial:Dictionary=a.survival.population_planning_report(0)
	check(initial.population==30 and initial.male==10 and initial.female==20 and initial.adults==30 and initial.minors==0 and initial.available_adults==30,"Exact established camp demography")
	check(initial.ages.adult==30 and initial.ages.infant==0 and initial.ages.elder==0,"Actual opening age stages")
	check(initial.housing.capacity==0 and initial.housing.shortage==30 and initial.housing.spare==0 and initial.housing.sheltered==0 and initial.housing.not_sheltered==30,"Planned housing never counted as usable places")
	check(initial.history.size()==1 and initial.month.name=="July" and initial.month.year==1 and initial.month.births==0 and initial.month.deaths==0,"No invented pre-founding month counts")
	check(a.survival.population_planning_report(1).is_empty(),"Future unsettled demographic projection rejected")
	var day:=0
	var first_birth:=-1
	var housing_seen:=false
	for target in range(1,1081):
		day=target
		var result:=step(a,day)
		if not result.get("ok",false):quit(1);return
		if not housing_seen and a.owner.is_operational("BUILD-00000003"):
			housing_seen=true
			var home:Dictionary=a.survival.population_planning_report(day)
			check(home.housing.capacity==45 and home.housing.shortage==0 and home.housing.spare==15 and home.housing.sheltered==30 and home.housing.not_sheltered==0,"Three actual longhouses provide exactly 45 usable places and protect 30 citizens")
		if not result.get("births",[]).is_empty():first_birth=day;break
	check(housing_seen and first_birth>0,"Actual built housing and independently chosen birth reached within finite test")
	if first_birth<=0:quit(1);return
	var report:Dictionary=a.survival.population_planning_report(day)
	var plan:Dictionary=a.survival._current_households()
	check(report.households.slots==9 and report.households.together>=1 and report.households.split==0,"Three operating longhouses provide nine family spaces")
	var newborn:String="born-000001"
	var parent:String=a.survival.families.people[newborn].mother_id
	check(plan.assigned[newborn].id==plan.assigned[parent].id,"Newborn and living guardian share one assigned home")
	var positions:Dictionary=a.survival._thermal_positions(a.survival.states.keys(),plan.assigned,{})
	check(positions[newborn].id==positions[parent].id and positions[parent].kind=="shelter","Shared home supplies thermal location when off duty")
	var assigned:Dictionary=a.survival.home_report(newborn,day)
	check(assigned.assigned and assigned.site==plan.assigned[parent].id and assigned.residents<=assigned.capacity and not assigned.has("distance_m"),"Newborn bed report has a real site and no workplace")
	var other_site:="BUILD-00000003" if assigned.site!="BUILD-00000003" else "BUILD-00000001"
	var location:Dictionary=a.survival.home_report(parent,day,other_site)
	check(location.distance_m in [50,100] and a.survival.home_report(parent,day+1).is_empty(),"Measured home-to-site distance and stale day rejection")
	var live_count:int=a.survival.living_count()
	var births:int=a.survival.birth_count()
	check(births>0 and report.lifetime_births==births and report.lifetime_deaths==0 and report.population==live_count and report.population==30+births,"Actual birth count adds real living identities without fabricating adults")
	check(report.ages.infant==births and report.minors==births and report.adults==30 and report.available_adults==a.survival.workforce_capacity(),"Actual newborns contribute dependency population, never adult workforce")
	var sheltered:=0
	for st in a.survival.states.values():
		if st.death_day<0 and st.sheltered:sheltered+=1
	check(report.housing.capacity==45 and report.housing.sheltered==sheltered and report.housing.not_sheltered==live_count-sheltered and report.housing.spare==45-live_count,"Living shelter evidence and current capacity gap distinct, newborn assignment not invented")
	check(report.history.size()<=12 and report.month.births==a.survival.births_this_month(day),"Bounded monthly trend and exact actual current birth total")
	var month_counts:Dictionary=a.survival.monthly_birth_counts()
	for row in report.history:
		var key:="%d-%02d"%[int(row.year),int(row.month)+1]
		check(int(row.births)==int(month_counts.get(key,0)) and int(row.deaths)==0,"Each displayed birth month reconciles to actual existing family ledger "+key)
	var before:=JSON.stringify([a.survival.snapshot(),a.owner.snapshot(),a.stock.snapshot()],"",true,true)
	check(a.survival.population_planning_report(day)==report and JSON.stringify([a.survival.snapshot(),a.owner.snapshot(),a.stock.snapshot()],"",true,true)==before,"Repeated population report changes neither owned resources nor saved events")
	var restored:=Survival.new(a.world,a.stock,a.owner,a.camp)
	var saved:Dictionary=JSON.parse_string(JSON.stringify(a.survival.snapshot(),"",true,true))
	check(restored.restore(saved,day,a.stock.snapshot()) and restored.population_planning_report(day)==report,"Exact same demographics from existing saved survival schema and receipt owners")
	check(restored._current_households()==plan,"Exact household reconstruction from prior save fields")
	check(saved.families.schema==2 and saved.families.residences.size()==live_count and assigned.settled and report.households.registered==live_count,"Living residents and newborn have saved homes")
	var original:Dictionary=restored.snapshot()
	var bad:Dictionary=saved.duplicate(true)
	bad.families.residences[parent]="BUILD-99999999"
	check(not restored.restore(bad,day,a.stock.snapshot()) and restored.snapshot()==original,"Unknown dwelling rejected atomically")
	bad=saved.duplicate(true)
	for id in bad.families.residences:bad.families.residences[id]="BUILD-00000001"
	check(not restored.restore(bad,day,a.stock.snapshot()) and restored.snapshot()==original,"Overcrowded dwelling rejected atomically")
	bad=saved.duplicate(true)
	bad.families.residences["missing"]=assigned.site
	check(not restored.restore(bad,day,a.stock.snapshot()),"Unknown occupant rejected")
	var legacy:Dictionary=saved.duplicate(true)
	legacy.families.erase("residences");legacy.families.schema=1
	check(restored.restore(legacy,day,a.stock.snapshot()) and restored.families.residences.is_empty(),"Legacy family save opens without fabricated registrations")
	check(advance(a.owner,day+1,512,true) and restored.advance_day(day+1).ok and restored.families.residences.size()==live_count,"Homes settle on the first completed day after migration")
	# Cross two offers between actual sites after migrating the housing registry.
	var homes:Dictionary=restored.registered_locations()
	var workers:Array=[]
	var sites:Array=[]
	for person in restored.workforce_residents():
		var worker:=str(person.entity_id)
		if not homes.has(worker):continue
		var home:Dictionary=homes[worker]
		if workers.size() and homes[workers[0]].id==home.id:continue
		var building:Dictionary=a.owner.definition("BLD-000014")
		add_materials(a.stock,building,"commute"+str(workers.size()),4)
		var point:Array=a.world.geodesic(home.lat,home.lon,0,50.0)
		var site:Dictionary=a.owner.place(building.id,point[0],point[1],day+1,building.techs,false,"Neolithic")
		if site.ok:
			workers.append(worker)
			sites.append(site.instance.id)
		if workers.size()==2:break
	check(workers.size()==2,"Two new construction sites near different registered homes")
	if workers.size()==2:
		var careers=preload("res://game/scripts/city_citizen_careers.gd").new(a.world,a.owner)
		var offers:Dictionary={}
		for i in 2:offers[sites[i]]={"role":"builder","station":sites[i],"people":[workers[1-i]]}
		var crossed:Dictionary=offers.duplicate(true)
		careers._match_sites(offers,homes,a.stock,true)
		check(offers[sites[0]].people==[workers[0]] and offers[sites[1]].people==[workers[1]],"Normal offers swap toward registered homes")
		var changed:Dictionary=a.owner.execute_command({"api":1,"action":"set_work_priority","work_id":sites[0],"priority":2,"day":day+1,"expected_priority":1})
		check(changed.ok,"Raise one site priority")
		careers._match_sites(crossed,homes,a.stock,true)
		check(crossed[sites[0]].people==[workers[1]] and crossed[sites[1]].people==[workers[0]],"Priority protects both existing offers")
	# A separate genuine resource-exhaustion scenario records actual deaths.
	var world:=Ground.new();var stock=Production.new(catalog);var owner=make(world,stock,0,2);var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	var survival:=Survival.new(world,stock,owner,camp)
	var d={"world":world,"stock":stock,"owner":owner,"camp":camp,"survival":survival}
	var death_day:=0
	for target in range(1,15):
		death_day=target
		var result:=step(d,target)
		if not result.get("ok",false):quit(1);return
		if survival.living_count()==0:break
	var deaths:Dictionary=survival.population_planning_report(death_day)
	check(deaths.population==0 and deaths.minors==0 and deaths.adults==0 and deaths.available_adults==0 and deaths.male==0 and deaths.female==0,"Deceased citizens excluded from all current age and availability groups")
	check(deaths.lifetime_deaths==30 and deaths.lifetime_births==0 and deaths.month.deaths==30 and deaths.month.births==0,"All actual deaths remain in monthly and lifetime totals")
	check(deaths.housing.shortage==0 and deaths.housing.sheltered==0 and deaths.housing.not_sheltered==0,"No phantom housing demand from dead population")
	check(deaths.ages.values().all(func(n):return n==0),"No historical dead residents counted in age distribution")
	check(stock.audit().valid and a.stock.audit().valid,"Both real populations retain conserved inventory")
	# Synthetic demographic boundary fixture only: test every age stage
	# cutoff without simulating a second multidecade population. No save,
	# source canon, or production birth state is modified.
	var ages:=fixture(false);var ids:Array=ages.survival.families.people.keys()
	var test_ages:=[0,1,2,5,6,11,12,17,18,59,60,70]
	for i in test_ages.size():
		var person:Dictionary=ages.survival.families.people[ids[i]]
		person.age_base=test_ages[i]*365;person.birth_day=-test_ages[i]*365
	var boundary:Dictionary=ages.survival.population_planning_report(0)
	check(boundary.ages=={"infant":2,"young-child":2,"child":2,"adolescent":2,"adult":20,"elder":2},"Exact six engine age bands across every boundary")
	check(boundary.minors==8 and boundary.adults==22 and boundary.available_adults==22,"Elder citizens remain adults; only minors consume youth dependency category")
	print("CITY_POPULATION_PLANNING_QA checks=%d failures=%d first_birth_day=%d birth_count=%d death_day=%d history_months=%d"%[tested,failed,first_birth,births,death_day,report.history.size()])
	quit(1 if failed else 0)
