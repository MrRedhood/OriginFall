extends "res://game/tests/verify_construction.gd"
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
const Cultivation=preload("res://game/scripts/cultivation.gd")
class VirtualFixture extends FixtureWorld:
	func virtual_contract()->String:return "originfall.virtual_square.v2"

class EducationFixture:
	var records:Array=[]
	func add(definition_id:String,operational:bool=true)->void:
		records.append({"id":str(records.size()),"definition_id":definition_id,"working":operational})
	func list_instances()->Array:return records
	func is_operational(id:String)->bool:return records[int(id)].working

func check_education_clocks()->void:
	var schools:=EducationFixture.new()
	for tier in ["BLD-000031","BLD-000031","PBL-000045","BLD-910011","BLD-910015","BLD-910001"]:schools.add(tier)
	var r:=Research.new()
	# Exactly one independent clock per education tier, not per building.
	var expected:=0
	for day in range(1,35*365+1):
		r.advance_day(day,schools,30)
		var points:=0
		for years in Research.TIER_YEARS.values():
			@warning_ignore("integer_division")
			points+=day/(int(years)*365)
		if points!=expected or day==35*365:
			check(r.points()==points,"Exact tier threshold on day "+str(day))
			expected=points
	check(r.points()==5,"At 35 years: two university points and one per other tier")
	var labs:=EducationFixture.new()
	for i in 10:labs.add("BLD-000928",i<7)
	check(r.institute_bonus(labs,30)==3 and r.active_tiers(labs,30).is_empty(),"Duplicate basic institutes give only 3%, never earn points")
	labs.add("BLD-910010")
	check(r.institute_bonus(labs,30)==10,"Intermediate institute provides 10% instead of stacking")
	labs.add("BLD-000929");labs.add("BLD-000929")
	check(r.institute_bonus(labs,30)==20,"Advanced institute provides 20%; duplicates and lower tiers do not stack")
	var only_labs:=Research.new();only_labs.advance_day(1,labs,30)
	check(only_labs.earned==0 and only_labs.tier_work.starter==0,"Institute-only settlement advances no school clock")
	var one:=EducationFixture.new();one.add("BLD-000031");one.add("BLD-000928")
	var accelerated:=Research.new()
	check(accelerated.institute_bonus(one,30)==3,"One working institute adds exactly 3%")
	var threshold:=ceili(float(35*365*100)/103)
	for day in range(1,threshold):
		accelerated.advance_day(day,one,30)
	check(accelerated.points()==0,"No early accelerated point")
	accelerated.advance_day(threshold,one,30)
	check(accelerated.points()==1,"First accelerated point at exact integer work threshold")
	var advanced:=EducationFixture.new();advanced.add("BLD-910015");advanced.add("BLD-000929")
	var fast:=Research.new()
	var fast_threshold:=ceili(float(15*365*100)/120)
	for day in range(1,fast_threshold):fast.advance_day(day,advanced,30)
	check(fast.points()==0,"Advanced boost cannot award early")
	fast.advance_day(fast_threshold,advanced,30)
	check(fast.points()==1 and fast.tier_work.university==fast_threshold*120,"Advanced university earns exactly one point at 20% faster rate")
	advanced.records[1].working=false
	fast.advance_day(fast_threshold+1,advanced,30)
	check(fast.tier_work.university==fast_threshold*120+100,"Broken advanced institute removes boost without losing progress")
	var snapshot:=accelerated.snapshot()
	var resumed:=Research.new()
	check(resumed.restore(JSON.parse_string(JSON.stringify(snapshot)),threshold,0,[]) and resumed.snapshot()==snapshot,"Partial bonus work and completed points survive restore")
	one.records[0].working=false
	resumed.advance_day(threshold+1,one,30)
	check(resumed.tier_work==accelerated.tier_work,"Broken school pauses clock even with institute")
	resumed.advance_day(threshold+2,one,0)
	check(resumed.tier_work==accelerated.tier_work,"No residents means no education progress")
	var invalid:=resumed.snapshot();invalid.tier_work.starter+=35*365*100
	check(not Research.new().restore(invalid,threshold+2,0,[]),"Invalid research work rejected")

func check_fallback_clock()->void:
	var empty:=EducationFixture.new()
	var r:=Research.new()
	var limit:=Research.FALLBACK_YEARS*365
	# A research institute alone must not accelerate unaided discovery.
	empty.add("BLD-000929")
	for day in range(1,limit):r.advance_day(day,empty,5)
	check(r.points()==0 and r.fallback_work==(limit-1)*100,"No premature unaided discovery at 249 years + 364 days")
	r.advance_day(limit,empty,5)
	check(r.points()==1 and r.fallback_work==Research.FALLBACK_INTERVAL,"Exact first point after 250 uneducated game years")
	r.advance_day(limit,empty,5)
	check(r.points()==1 and r.fallback_work==Research.FALLBACK_INTERVAL,"Duplicate day cannot yield fallback credit")
	empty.add("BLD-000031")
	r.advance_day(limit+1,empty,5)
	check(r.fallback_work==Research.FALLBACK_INTERVAL and r.tier_work.starter==120,"Operational school pauses unaided clock, uses own boosted clock")
	empty.records[1].working=false
	r.advance_day(limit+2,empty,5)
	r.advance_day(limit+3,empty,0)
	check(r.fallback_work==Research.FALLBACK_INTERVAL+100 and r.tier_work.starter==120,"Nonworking school resumes unaided clock; extinct population stops both")
	var raw:=r.snapshot();var restored:=Research.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(raw)),limit+3,0,[]) and restored.snapshot()==raw,"Schema 3 retains exact fallback balance and work")
	var corrupt:=raw.duplicate(true);corrupt.fallback_work+=1
	check(not Research.new().restore(corrupt,limit+3,0,[]),"Fractional fallback work rejected")
	corrupt=raw.duplicate(true);corrupt.fallback_work=(limit+3)*100
	check(not Research.new().restore(corrupt,limit+3,0,[]),"Impossible overlapping school and unaided work rejected")
	var old:=raw.duplicate(true);old.schema=2;old.erase("fallback_work");old.earned=0
	var from_v2:=Research.new()
	check(from_v2.restore(old,limit+3,0,[]) and from_v2.fallback_work==0 and from_v2.tier_work.starter==120,"Schema 2 preserves tier work without retroactive fallback points")

func check_catalog_pages(research,owner)->void:
	var view:Dictionary=research.view(owner,0,5)
	var recipe_ids:Dictionary={};var grant_ids:Dictionary={}
	for row in research.nodes.values():
		for recipe in row.recipes:recipe_ids[recipe.id]=true
		for grant in row.grants:grant_ids[grant]=true
	print("REAL_RESEARCH_CATALOG families=",view.node_count," branches=",view.branch_count," gated_buildings=",research.gates.size()," recipes=",recipe_ids.size()," grants=",grant_ids.size())
	check(view.max_nodes==20000 and view.max_branches==500 and view.catalog_valid,"Documented catalog bounds")
	check(view.total==research.nodes.size() and view.branch_count==view.branches.size() and view.branch_count>5,"Actual family and purpose branch catalog")
	var found:Dictionary={}
	var offset:=0
	while offset>=0:
		var page:Dictionary=research.query(owner,0,5,"All",offset,7)
		check(page.nodes.size()<=7 and page.total==view.total,"Bounded stable research page")
		for row in page.nodes:
			check(not found.has(row.id) and not row.description.is_empty() and research.branches.has(row.branch_id),"Research row unique, explained and indexed by real branch")
			found[row.id]=true
		offset=page.next_offset
	check(found.size()==view.total,"Pagination covers each actual node exactly once")
	var medicine:Dictionary=research.query(owner,0,5,"Medical",0,1,"BLD-910003")
	check(medicine.total==1 and medicine.nodes[0].id=="medicine_novice","Category + actual unlock search")
	var builds:Dictionary=research.query(owner,0,5,"All",0,200,"","construction")
	check(builds.total==3 and builds.nodes.size()==3,"Three construction method tiers grouped by purpose")
	for row in builds.nodes:check(not row.methods.is_empty(),"Mechanical effect has visible method description")
	check(research.query(owner,0,5,"NoSuchCategory").total==0,"Unknown category cannot expose unrelated entries")
	check(research.query(owner,0,5,"All",99999,1000000).nodes.is_empty(),"Out-of-range page safe")

func check_catalog_capacity()->void:
	var r:=Research.new()
	r.ages=["Stone Age"]
	# Synthetic records test the capacity contract only; they are not
	# persisted, granted or included in the production gameplay catalog.
	for i in Research.MAX_NODES:
		var id:="stress%03d_%05d"%[i%Research.MAX_BRANCHES,i]
		var row:Dictionary=r._node(id,id,0,1)
		r._tag(row,"Stress")
	r._reindex()
	var page:Dictionary=r.query(EducationFixture.new(),0,5,"Stress",19800,10000)
	check(page.catalog_valid and page.node_count==20000 and page.branch_count==500 and page.nodes.size()==200 and page.next_offset==-1,"20,000-record / 500-branch synthetic capacity; page hard-capped at 200")
	check(r.query(EducationFixture.new(),0,5,"Stress",0,3,"","stress123").total==40,"Large catalog branch query counts true matching records")

func run()->void:
	check_education_clocks()
	check_fallback_clock()
	check_catalog_capacity()
	var month:=0.0;var count:=0
	for d in 365:
		month+=Calendar.day_seconds(d)
		if Calendar.date(d+1).month!=Calendar.date(d).month:
			check(absf(month-180.0)<0.000001,"exact 180-second month at 1x")
			month=0;count+=1
	check(count==12 and Calendar.date(365).year==2,"12 months civil calendar")
	for asset in Calendar.SOW:
		check(Calendar.HARVEST.has(asset),"Crop has sow and harvest windows "+asset)
		for day in [0,49,141,240,364]:
			var start:=Calendar.first_harvest_day(asset,day)
			check(start>=day and start<=day+365 and Calendar.harvest_allowed(asset,start),"Exact next seasonal harvest")
	var crop:=Cultivation.new(null,null,null)
	var row:Dictionary={"id":"PLOT-00001","planted_day":0,"harvest_day":-1,"seasonal_policy":Cultivation.CITY_SEASON_POLICY}
	var mature:=Cultivation.MATURITY_DAYS
	var start:=Calendar.first_harvest_day(Cultivation.ASSET,mature)
	check(crop._window_start(row)==start and crop._state(row,start)=="ready","Mature orchard waits until eligible seasonal harvest")
	if start>mature:check(crop._state(row,mature)=="season_wait","Off-season mature crop cannot be harvested")
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=preload("res://game/scripts/campus_catalog.gd").expand(def_data)
	var routes=preload("res://game/scripts/pedestrian_path_catalog.gd")
	def_data=preload("res://game/scripts/early_workplace_catalog.gd").expand(routes.expand_road(routes.expand(def_data)))
	def_data=preload("res://game/scripts/river_workplace_catalog.gd").expand(def_data)
	def_data=preload("res://game/scripts/civic_catalog.gd").expand(def_data)
	var world:=VirtualFixture.new()
	var stock=Production.new(catalog)
	var owner=make(world,stock,0,2)
	owner.assign_camp([0.0,0.0])
	var research:=Research.new();research.bind(owner,catalog,preload("res://game/scripts/independent_session.gd").TECHS)
	check(research.locked_building("BLD-000031").is_empty() and research.locked_building("BLD-910003")=="Novice Medicine" and research.locked_building("BLD-000116")=="Novice Medicine","Starter school free research; shared medicine gate")
	check_catalog_pages(research,owner)
	var categories:Array=research.view(owner,0,30).categories
	print("RESEARCH_CATEGORIES ",categories)
	for category in ["Buildings","Food","Plants","Animals","People","Materials","Tools","Transport","Clothes","Utilities","Landscape"]:
		check(category in categories,"Research category filter "+category)
	check(not research.buy("medicine_novice",0,0).ok and research.points()==0,"No free technology points")
	var locked:Dictionary=owner.assess("BLD-910003",200.0/world.radius,0.0,0,research.techs(),"Stone Age")
	check(not locked.ok and "research" in " ".join(locked.get("blockers",[])).to_lower(),"Actual clinic placement authority rejects unresearched medicine")
	add_materials(stock,owner.definition("BLD-000031"),"school",8)
	var built:Dictionary=owner.place("BLD-000031",100.0/world.radius,0.0,0,research.techs())
	check(built.ok,"Actual starter education hearth planned")
	if not built.ok:quit(1);return
	var id:String=built.instance.id
	check(owner.set_crew(id,0).ok,"Unassigned actual building")
	var journal:=Journal.new();journal.observe_calendar(0,30,"")
	journal.observe_projects(0,owner.settlement_needs_snapshot(),owner)
	check(journal.pending.get("id","")==id,"Actual project raises decision")
	var assigned:Dictionary=owner.set_crew(id,2)
	journal.resolve(0,"two",assigned)
	check(assigned.ok and journal.pending.is_empty() and owner.get_instance(id).crew==2,"Decision committed actual crew order")
	for day in range(1,7):
		check(advance(owner,day,48,true),"Real day "+str(day))
		research.advance_day(day,owner,30)
		journal.observe_calendar(day,30,"")
		journal.observe_projects(day,owner.settlement_needs_snapshot(),owner)
		var earned:=research.earned;research.advance_day(day,owner,30)
		check(research.earned==earned,"Daily points never double-credit")
	check(owner.is_operational(id) and research.points()==0 and int(research.tier_work.starter)>0,"Operational school accumulates work but no point before 35 years")
	check(journal.entries.any(func(e):return str(e.text).contains("completed.")),"Project result recorded")
	# Real schema-1 migration preserves already-owned points from the old
	# daily-rate build; validate purchase/placement without fast-forwarding
	# the construction fixture by 105 years.
	var old:Dictionary={"schema":1,"earned":3,"spent":0,"last_day":6,"purchased":{},"legacy":[]}
	check(research.restore(JSON.parse_string(JSON.stringify(old)),6,0,research.starter) and research.previous_earned==3,"Legacy earned/owned points retained; old daily rate retired")
	var before:=research.points();var purchase:=research.buy("medicine_novice",0,6)
	check(purchase.ok and research.points()==before-3,"One real point purchase")
	check(research.locked_building("BLD-910003").is_empty() and research.locked_building("BLD-000116").is_empty(),"Both related medicine buildings opened")
	check(research.techs().has("research.medicine_novice"),"Actual placement permission token")
	var clinic:Dictionary=owner.assess("BLD-910003",200.0/world.radius,0.0,6,research.techs(),"Stone Age")
	var herbal:Dictionary=owner.assess("BLD-000116",300.0/world.radius,0.0,6,research.techs(),"Stone Age")
	check(clinic.ok and herbal.ok,"Both concrete building placement authorities accept purchased novice family")
	check(not research.buy("medicine_novice",0,6).ok and research.points()==before-3,"No duplicate purchase")
	check(not research.buy("medicine_advanced",0,6).ok,"Advanced medicine prerequisite and era")
	var snapshot:=research.snapshot()
	var restored:=Research.new();restored.bind(owner,catalog,research.starter)
	check(restored.restore(JSON.parse_string(JSON.stringify(snapshot)),6,0,research.starter) and restored.snapshot()==snapshot,"Research ledger exact restore")
	var bad:=snapshot.duplicate(true);bad.spent=999
	check(not restored.restore(bad,6,0,research.starter),"Corrupt research balance refused")
	var history:=journal.snapshot();var new_journal:=Journal.new()
	check(new_journal.restore(history,6) and new_journal.snapshot()==history,"Event journal exact restore")
	new_journal.observe_calendar(365,30,"Storm")
	check(new_journal.entries.any(func(e):return e.kind=="calendar") and new_journal.entries.any(func(e):return e.kind=="season"),"Month/season arrivals in history")
	print("CITY_CALENDAR_RESEARCH_QA checks=",tested," failures=",failed," families=",research.nodes.size()," gated_buildings=",research.gates.size()," points=",research.points())
	quit(1 if failed else 0)
