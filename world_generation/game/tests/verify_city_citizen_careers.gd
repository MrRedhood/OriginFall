extends "res://game/tests/verify_construction.gd"
const Careers=preload("res://game/scripts/city_citizen_careers.gd")
const Safety=preload("res://game/scripts/city_public_safety.gd")
const SafetyBuildings=preload("res://game/scripts/city_safety_buildings.gd")
const Education=preload("res://game/scripts/city_citizen_education.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const FlatWorld=preload("res://game/tests/verify_city_blueprint_planning.gd").FlatWorld

class TimedCareers extends Careers:
	var take_us:Dictionary={}
	var prepare_us:Array[int]=[]
	var identity_us:Array[int]=[]
	var identity_rows:Array[int]=[]
	var legacy_projection:=false
	func _daily_people(survival,ids:Array)->Dictionary:
		var started:=Time.get_ticks_usec()
		var result:Dictionary
		if legacy_projection:
			var people:=_people(survival)
			result={"ok":people.size()<=MAX_PEOPLE,"people":people}
		else:result=super._daily_people(survival,ids)
		identity_us.append(Time.get_ticks_usec()-started)
		identity_rows.append(result.people.size())
		return result
	func _init(w,owner)->void:super(w,owner)
	func _take(pool:Array,role:String,count:int)->Array:
		var started:=Time.get_ticks_usec()
		var result:Array=super._take(pool,role,count)
		take_us[role]=int(take_us.get(role,0))+Time.get_ticks_usec()-started
		return result
	func _take_workday(available:Dictionary,orders:Dictionary,cursors:Dictionary,role:String,count:int)->Array:
		var started:=Time.get_ticks_usec()
		var result:Array=super._take_workday(available,orders,cursors,role,count)
		take_us[role]=int(take_us.get(role,0))+Time.get_ticks_usec()-started
		return result
	func prepare_workday(day:int,survival,production,farms=null)->bool:
		var started:=Time.get_ticks_usec()
		var ok:=super.prepare_workday(day,survival,production,farms)
		prepare_us.append(Time.get_ticks_usec()-started)
		return ok

class Registry:
	var day:=0
	var people:Array[Dictionary]=[]
	func synchronized(d:int)->bool:return day==d
	func all_residents()->Array[Dictionary]:return people
	func workforce_residents()->Array[Dictionary]:
		var out:Array[Dictionary]=[]
		for p in people:
			if p.alive and day-int(p.birth_day)>=18*365:out.append(p)
		return out

func _flat_clear(_a:float,_b:float,_c:float,_d:float,_day:int)->Dictionary:
	return {"ok":true,"clear":true,"status":"clear","reason":"Declared flat benchmark","obstruction_count":0,"obstructions":[]}

# Explicit synthetic enlarged camp only; ordinary 30-person fixture remains
# the actual canonical start. All advancement, construction, supply receipts,
# daily volunteering, careers and survival still run the real session owners.
func _daily_session(population:int,sites:int,legacy_projection:bool=false)->Dictionary:
	var w:=FlatWorld.new()
	check(w.configure_virtual(20261231),"Actual virtual coordinates")
	var s:=Session.new()
	check(s.configure(w,catalog),"Real V2 daily simulation owners")
	var home:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(home[0],home[1]),"Actual original founding settlement")
	if s.camp==null:return {}
	if population>30:
		for i in range(30,population):
			s.camp.residents.append({"entity_id":"benchmark-%03d"%i,"species_id":"SPC-000001","visual_stage":"adult","sex":"female" if i%2 else "male","display_name":"Benchmark adult %d"%i})
		s.survival=Session.Survival.new(w,s.production,s.construction,s.camp)
		s.safety=Session.PublicSafety.new(w,s.production,s.construction,s.camp)
		s.money=Session.CityMoney.new(w,s.construction)
		check(s.money.initialize(s.survival),"Synthetic larger camp genuine money authority")
	s.careers=TimedCareers.new(w,s.construction)
	s.careers.legacy_projection=legacy_projection
	check(s.living_population()==population and s.construction.reconcile_city_workforce(population),"Exact existing bounded population/workforce")
	var life=Ecology.new()
	check(life.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(life),"Actual ecology and source owners")
	s.set_site_async_generation(false)
	s.construction.require_site_clearance(_flat_clear)
	check(s.production.credit_external("hazelnut",population*30,"fixture:daily-food") and s.production.credit_external("spring_water",population*30,"fixture:daily-water"),"Finite real survival stock")
	var definition:Dictionary=s.construction.definition("BLD-000003")
	var materials:Dictionary={}
	for stage in definition.stages:
		for res in stage.materials:materials[res]=int(materials.get(res,0))+int(stage.materials[res])*sites
	for res in materials:check(s.production.credit_external(res,materials[res],"fixture:daily-build:"+res),"Finite real project material")
	var created:=0
	for i in sites:
		var pt:Array=w.from_global_meters(750030+(i%8)*12,750030+int(i/8)*12)
		var plan:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000003","lat":pt[0],"lon":pt[1],"accept_conditional":true},0)
		if not plan.ok or not s.command({"api":1,"action":"set_crew","instance_id":plan.instance.id,"workers":2},0).ok:
			check(false,"Actual active worksite admission "+str(plan));break
		created+=1
	check(created==sites,"Actual named construction worksite count")
	if created!=sites:return {}
	return {"session":s,"life":life,"timed":s.careers}

func _daily_workload(population:int,sites:int,budget:int,legacy_projection:bool=false)->Dictionary:
	var fixture:=_daily_session(population,sites,legacy_projection)
	if fixture.is_empty():return {}
	var s=fixture.session;var life=fixture.life
	var times:Array[int]=[]
	var named_shifts:=0
	var farmer_offers:=0
	for day in range(1,9):
		var started:=Time.get_ticks_usec()
		while int(life.tick)/Ecology.DAY_TICKS<day:life.advance_days(day,128)
		var guard:=0
		while not s.synchronized(day):
			var r:Dictionary=s.advance(day,budget);guard+=1
			if not r.ok or guard>10000:
				check(false,"Actual full daily advance "+str(r));s.close_site_clearance();return {}
		times.append(Time.get_ticks_usec()-started)
		var actual:Dictionary=s.careers.view().actual_shifts
		named_shifts+=actual.size()
		farmer_offers+=s.careers.snapshot().last_plan.farm_pool.size()
		check(actual.size()<=population and s.production.audit().valid and s.living_population()==population,"Day named ownership and finite ration/material stock conserved")
	var timed=fixture.timed
	var prep:Array=timed.prepare_us.duplicate();prep.sort();times.sort()
	var identity:Array=timed.identity_us.duplicate();identity.sort()
	var projection_rows:=0
	for n in timed.identity_rows:projection_rows+=int(n)
	var data:Dictionary=s.snapshot(life)
	var result:Dictionary={"population":population,"sites":sites,"days":8,"budget":budget,"named_shifts":named_shifts,"farmer_offers":farmer_offers,"completed":s.construction.finished_structures(),"elapsed_median_us":times[4],"prepare_median_us":prep[4],"daily_identity_median_us":identity[4],"daily_identity_rows":projection_rows,"legacy_identity_projection":legacy_projection,"take_us":timed.take_us.duplicate(),"owner_sha256":JSON.stringify(data,"",true,true).sha256_text()}
	# Actual post-day continuity records are used; reference repeated choose
	# exactly as the previous batch implementation, including ties/refusals.
	var pool:Array=[]
	# New compact evidence is exact and independent of mutable UI graph rows.
	for id in s.survival.states:
		var full:Dictionary=s.survival.resident_profile(id)
		var evidence:Dictionary=s.survival.career_identity(id)
		check(evidence=={"birth_day":full.birth_day,"joined_day":full.joined_day,"death_day":full.death_day,"display_name":full.display_name},"Exact historical identity fields only")
	check(s.survival.career_identity("missing-citizen").is_empty(),"Unknown exact identity fails closed")
	for p in s.survival.workforce_residents():pool.append(str(p.entity_id))
	pool.sort();pool.reverse()
	for role in ["farmer","builder","craftsman","water_collector"]:
		for count in [0,1,4,8,32,pool.size()]:
			var expected:Array=[];var left:Array=pool.duplicate()
			for i in mini(count,left.size()):
				var id:String=s.careers.choose(left,role)
				if id.is_empty():break
				left.erase(id);expected.append(id)
			var trial:Array=pool.duplicate()
			check(s.careers._take(trial,role,count)==expected and trial==left,"Exact ranked volunteers/remaining order "+role+" "+str(count))
	# Interleave distinct role priorities, exhausting some candidates before
	# returning to a previously prepared role. No reused or forced worker.
	var remaining:Array=pool.duplicate()
	var available:Dictionary={}
	for id in remaining:available[id]=true
	var orders:Dictionary={};var cursors:Dictionary={}
	for shift in [["builder",5],["craftsman",7],["builder",9],["farmer",4],["craftsman",12],["builder",population]]:
		var expected:Array=[]
		for i in mini(int(shift[1]),remaining.size()):
			var id:String=s.careers.choose(remaining,shift[0])
			if id.is_empty():break
			remaining.erase(id);expected.append(id)
		check(s.careers._take_workday(available,orders,cursors,shift[0],shift[1])==expected and available.keys()==remaining,"Exact interleaved shared-worker ranking across priorities")
	# Noncanonical duplicate pools retain the original private batch behavior.
	var duplicate_pool:Array=[]
	for i in 12:duplicate_pool.append(pool[0])
	var duplicate_expected:Array=[];var duplicate_left:Array=duplicate_pool.duplicate()
	for i in 12:
		var id:String=s.careers.choose(duplicate_left,"farmer")
		if id.is_empty():break
		duplicate_left.erase(id);duplicate_expected.append(id)
	check(s.careers._take(duplicate_pool,"farmer",12)==duplicate_expected and duplicate_pool==duplicate_left,"Duplicate noncanonical candidate fallback equivalent")
	s.close_site_clearance()
	return result

func _daily_workforce_benchmark()->void:
	for scale in [[30,8],[256,64]]:
		var a:=_daily_workload(scale[0],scale[1],256,true)
		var b:=_daily_workload(scale[0],scale[1],7)
		check(not a.is_empty() and not b.is_empty() and a.owner_sha256==b.owner_sha256 and a.named_shifts==b.named_shifts and a.farmer_offers==b.farmer_offers,"Actual completed daily state matches old full roster/new exact shift projection and work budgets 256 and 7")
		check(int(b.daily_identity_rows)==int(b.named_shifts) and int(a.daily_identity_rows)==8*int(scale[0]),"Actual career evidence resolves only assigned identities, old path projects every lifetime resident")
		print("DAILY_WORKFORCE_BENCHMARK ",JSON.stringify([a,b],"",true,true))

func commute_tests(careers,world)->void:
	var east:=100.0/float(world.radius)
	var homes:={"west":{"id":"west-home","lat":0.0,"lon":0.0},"east":{"id":"east-home","lat":0.0,"lon":east}}
	var left:=["east"];var right:=["west"]
	var slots:=[{"people":left,"index":0,"site":"left","lat":0.0,"lon":0.0},{"people":right,"index":0,"site":"right","lat":0.0,"lon":east}]
	check(careers._shorten_commutes(slots,homes)==1 and left==["west"] and right==["east"],"Two willing workers exchange crossed routes and keep both jobs filled")
	check(careers._shorten_commutes(slots,homes)==0,"Optimized assignments are stable")
	homes.east.lon=-east
	homes.west.lon=-east*2
	check(careers._shorten_commutes(slots,homes)==0 and left==["west"],"No worker accepts a longer trip to subsidize another")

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
	registry.people.append({"entity_id":"test-child","display_name":"Child fixture","birth_day":-6*365,"joined_day":0,"alive":true,"death_day":-1})
	var careers:=Careers.new(world,owner)
	commute_tests(careers,world)
	var safety:=Safety.new(world,stock,owner,camp);var education:=Education.new(owner)
	var refuses:=""
	for p in registry.workforce_residents():
		if not careers.willing(p.entity_id,"guard"):refuses=p.entity_id;break
	check(not refuses.is_empty() and careers.choose([refuses],"guard").is_empty(),"Meaningful independent refusal even if only candidate")
	check(careers.preferences("camp-01")!=careers.preferences("camp-02"),"Individual career interests differ")
	check(careers.preferences("camp-01")==Careers.new(world,owner).preferences("camp-01"),"Same seed and identity reproducible preferences")
	check(not careers.willing("camp-01","lawyer") and careers.choose(["camp-01"],"business_owner").is_empty(),"Aspirations cannot fabricate unavailable jobs")
	check(careers.profile("camp-01").last_profession.is_empty(),"Unworked citizen not assigned fake profession")
	var techs:=["stone_tools","wood.basic","masonry","research.safety_watch","research.safety_police"]
	for i in 3:
		var id:String=["BLD-000031","BLD-000036","BLD-920010"][i]
		add_materials(stock,owner.definition(id),id)
		var p:Dictionary=owner.place(id,0,float(70+60*i)/world.radius,0,techs,false,"Classical")
		check(p.ok,"Actual construction "+id)
		if p.ok:check(owner.set_crew(p.instance.id,6).ok,"Real work crew")
	for d in range(1,12):
		check(advance(owner,d,128,true),"Actual calendar boundary")
		var used:=3
		var patrol:Dictionary=safety.advance_day(d,registry,techs,"Classical",used,careers)
		check(patrol.ok,"Willing actual guard shifts")
		var ids:Array=[]
		for duty in patrol.staff:
			ids.append(duty.entity_id)
			check(careers.willing(duty.entity_id,duty.role) and duty.entity_id not in ["camp-01","camp-02","camp-03"],"Volunteer and unclaimed labor")
		var learning:Dictionary=education.advance_day(d,registry,techs,"Classical",used,careers,ids)
		check(learning.ok,"Actual education after safety")
		for t in education.view().teachers:
			check(t.entity_id not in ids and t.entity_id not in ["camp-01","camp-02","camp-03"] and careers.willing(t.entity_id,"teacher"),"Teacher willing, disjoint from all earlier work")
		var result:=careers.advance_day(d,registry,education,safety)
		check(result.ok,"Validated career day "+str(d))
		registry.day=d
	check(careers.view().current_counts.police==4 and careers.view().current_counts.watch==2 and careers.view().current_counts.teacher==1,"Actual completed buildings provide specialist careers")
	check(careers.profile("test-child").last_profession.is_empty() and education.profile("test-child").stages[0].attendance_days>0,"Child studies, never works adult career")
	check(careers.report_since(0).size()>0 and careers.report_since(0).all(func(e):return e.text.contains("chose and worked a shift")),"Named real career history")
	var saved:=careers.snapshot();var raw:Dictionary=JSON.parse_string(JSON.stringify(saved))
	var loaded:=Careers.new(world,owner)
	check(loaded.restore(raw,11,registry,education,safety),"Validated JSON career restore")
	check(JSON.stringify(loaded.snapshot())==JSON.stringify(saved),"Exact deterministic saved state")
	var key:String=raw.shifts.keys()[0]
	var bad:Dictionary=raw.duplicate(true);bad.shifts[key].station="invented"
	check(not loaded.restore(bad,11,registry,education,safety),"Invented workplace rejected")
	bad=raw.duplicate(true);bad.records[key].last_role="lawyer"
	check(not loaded.restore(bad,11,registry,education,safety),"Invented profession rejected")
	check(careers.advance_day(11,registry,education,safety).events.is_empty() and careers.snapshot()==saved,"Same-day idempotence")
	check(loaded.snapshot()==saved,"Failed restore is atomic")
	_daily_workforce_benchmark()
	print("CITY_CAREERS_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
