extends "res://game/tests/verify_construction.gd"
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
const Cultivation=preload("res://game/scripts/cultivation.gd")
const HUDLayout=preload("res://game/scripts/world_hud_layout.gd")
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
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
	check(restored.restore(JSON.parse_string(JSON.stringify(raw)),limit+3,0,[]) and restored.snapshot()==raw,"Schema 4 retains exact fallback balance and work")
	var corrupt:=raw.duplicate(true);corrupt.fallback_work+=1
	check(not Research.new().restore(corrupt,limit+3,0,[]),"Fractional fallback work rejected")
	corrupt=raw.duplicate(true);corrupt.fallback_work=(limit+3)*100
	check(not Research.new().restore(corrupt,limit+3,0,[]),"Impossible overlapping school and unaided work rejected")
	var old:=raw.duplicate(true);old.schema=2;old.erase("fallback_work");old.erase("historical_purchases");old.earned=0
	var from_v2:=Research.new()
	check(from_v2.restore(old,limit+3,0,[]) and from_v2.fallback_work==0 and from_v2.tier_work.starter==120,"Schema 2 preserves tier work without retroactive fallback points")

func check_catalog_pages(research,owner)->void:
	var view:Dictionary=research.view(owner,0,5)
	var recipe_ids:Dictionary={};var grant_ids:Dictionary={}
	for row in research.nodes.values():
		for recipe in row.recipes:recipe_ids[recipe.id]=true
		for grant in row.grants:grant_ids[grant]=true
	var filtered:Dictionary=research.query(owner,0,5,"All",0,1,"no_such_family_qa")
	for summary in [view,filtered]:
		check(summary.grant_count==grant_ids.size() and summary.recipe_count==recipe_ids.size(),"Distinct catalog totals survive search and pagination")
		check(summary.gated_building_count==research.gates.size() and summary.purchased_count==research.purchased.size(),"Building gates and research progress use the ledger")
	print("REAL_RESEARCH_CATALOG families=",view.node_count," branches=",view.branch_count," gated_buildings=",research.gates.size()," recipes=",recipe_ids.size()," grants=",grant_ids.size())
	check(view.max_nodes==20000 and view.max_branches==500 and view.catalog_valid,"Documented catalog bounds")
	var playable:int=research.nodes.values().filter(func(n):return n.playability=="playable").size()
	check(view.playable_node_count==playable and view.reference_node_count==view.node_count-playable and view.purchased_playable_count==0,"Playable progression excludes reference-only research")
	var branch_playable:=0;var branch_reference:=0
	for branch in view.branches:
		check(branch.playable_count+branch.reference_count==branch.count and branch.purchased_playable_count==0,"Exact playable/reference branch counts "+str(branch.id))
		branch_playable+=int(branch.playable_count);branch_reference+=int(branch.reference_count)
	check(branch_playable==playable and branch_reference==view.reference_node_count and filtered.playable_node_count==playable,"Whole-catalog progression remains independent of page/filter")
	check(view.total==research.nodes.size() and view.branch_count==view.branches.size() and view.branch_count>5,"Actual family and purpose branch catalog")
	var found:Dictionary={}
	var offset:=0
	while offset>=0:
		var page:Dictionary=research.query(owner,0,5,"All",offset,7)
		check(page.nodes.size()<=7 and page.total==view.total,"Bounded stable research page")
		for row in page.nodes:
			check(not found.has(row.id) and not row.description.is_empty() and research.branches.has(row.branch_id),"Research row unique, explained and indexed by real branch")
			check(row.ready==(not row.unlocked and row.requirements_left.is_empty()),"Readiness agrees with displayed blockers")
			check(row.missing_prerequisite_id==(str(row.prior) if row.status=="locked" and not str(row.prior).is_empty() and not research.purchased.has(row.prior) else ""),"Exact read-only missing prerequisite navigation identity")
			found[row.id]=true
		offset=page.next_offset
	check(found.size()==view.total,"Pagination covers each actual node exactly once")
	var expected:Dictionary={"ready":[],"locked":[],"researched":[],"reference":[]}
	for row in view.nodes:
		var state:="researched" if row.unlocked else "reference" if row.get("playability")=="reference_only" else "ready" if row.ready else "locked"
		expected[state].append(row.id)
		check(row.status==state,"Exact status classification agrees with real prerequisites")
	var before:Dictionary=research.snapshot()
	var status_total:=0
	for status in expected:
		var page:Dictionary=research.query(owner,0,5,"All",0,200,"","",[],status)
		check(page.total==expected[status].size() and page.nodes.map(func(n):return n.id)==expected[status],"Filter before pagination: "+status)
		check(page.status_counts==view.status_counts and int(page.status_counts[status])==page.total,"Counts independent of selected status")
		status_total+=page.total
	check(status_total==view.total and research.snapshot()==before,"Status filters cover all nodes, no research mutation")
	check(research.query(owner,0,5,"All",0,10,"","",[],"invalid").total==0,"Unknown status cannot expose other families")
	var medicine:Dictionary=research.query(owner,0,5,"Medical",0,1,"BLD-910003")
	check(medicine.total==1 and medicine.nodes[0].id=="medicine_novice","Category + actual unlock search")
	var exact:Dictionary=research.query(owner,0,5,"All",0,10,"id:medicine_advanced")
	check(exact.total==1 and exact.nodes[0].id=="medicine_advanced" and exact.nodes[0].missing_prerequisite_id=="medicine_intermediate","Exact family search with authoritative immediate prerequisite")
	check(research.query(owner,0,5,"All",0,10,"id:medicine_").total==0 and research.query(owner,0,5,"All",0,10,"id:").total==0,"Exact ID lookup rejects prefix and empty target")
	check(research.query(owner,0,5,"All",0,10,"id:medicine_novice").nodes[0].missing_prerequisite_id.is_empty(),"First tier has no prior navigation")
	check(research.snapshot()==before,"All prerequisite links and exact searches remain read-only")
	for building_id in research.gates:
		var family:String=str(research.gates[building_id]);var family_row:Dictionary=research.nodes[family]
		var expected_family:=family if not research.purchased.has(family) and family_row.get("playability")=="playable" and family_row.buildings.any(func(b):return b.id==building_id and b.get("playability")=="playable") else ""
		check(research.locked_playable_building_family(building_id)==expected_family,"Read-only exact operational locked building family "+building_id)
	check(research.locked_playable_building_family("not_a_real_building").is_empty(),"Unknown building cannot expose a research family")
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
	check(r.query(EducationFixture.new(),0,5,"Stress",0,3,"","",[],"ready").total==0 and r.query(EducationFixture.new(),0,5,"Stress",0,3,"","",[],"locked").total==20000,"Large catalog status filtering before copying page")

func check_currency_costs(owner)->void:
	var r:=Research.new()
	r.bind(owner,catalog,preload("res://game/scripts/independent_session.gd").TECHS)
	for node in r.nodes.values():check(node.cost>=1 and node.cost<=5,"Research cost 1–5 · "+node.id)
	var fixture:Dictionary={"schema":1,"earned":25,"spent":0,"last_day":10,"purchased":{},"legacy":[]}
	check(r.restore(fixture,10,r.ages.size()-1,r.starter),"Earned points legacy fixture")
	check(not r.techs().has("research.currency_cloth"),"No initial OriginCoin entitlement")
	var ready_currency:Dictionary=r.query(owner,0,5,"Currency",0,20,"","",[],"ready")
	check(ready_currency.total==1 and ready_currency.nodes[0].id=="currency_cloth" and ready_currency.status_counts.locked==3,"Only affordable prerequisite-free current era currency is ready")
	check(not r.buy("currency_digital",r.ages.size()-1,10).ok and r.points()==25,"Digital cannot skip predecessors")
	check(not r.buy("currency_metal",r.ages.size()-1,10).ok,"Metal cannot skip cloth")
	check(r.buy("currency_cloth",0,10).ok and r.points()==24 and "research.currency_cloth" in r.techs(),"Cloth available at Stone Age for one point")
	check(not r.buy("currency_metal",0,10).ok and not r.buy("currency_paper",r.ages.size()-1,10).ok,"Era and prerequisite checked separately")
	check(r.buy("currency_metal",r.ages.find("Copper Age"),10).ok and r.points()==22,"Metal after cloth for two points")
	check(r.buy("currency_paper",r.ages.find("Classical"),10).ok and r.points()==19,"Paper after metal for three points")
	check(r.buy("currency_digital",r.ages.find("Modern"),10).ok and r.points()==14,"Digital after paper for five points")
	var reloaded:=Research.new();reloaded.bind(owner,catalog,r.starter)
	check(reloaded.restore(JSON.parse_string(JSON.stringify(r.snapshot())),10,r.ages.size()-1,r.starter) and reloaded.snapshot()==r.snapshot(),"Exact currency ladder persistence")
	var corrupt:=r.snapshot();corrupt.purchased.erase("currency_cloth");corrupt.spent-=1
	check(not reloaded.restore(corrupt,10,r.ages.size()-1,r.starter),"Corrupted save cannot skip currency predecessor")
	var currency:=r.query(owner,r.ages.size()-1,5,"Currency")
	check(currency.total==4 and currency.nodes[0].cost==1 and currency.nodes[3].prerequisite.contains("Paper"),"Visible four-tier currency chain and prices")
	var currency_branch:Dictionary=currency.branches.filter(func(b):return b.id=="currency")[0]
	check(currency.purchased_playable_count==4 and currency_branch.purchased_playable_count==4 and currency_branch.playable_count==4,"Paid playable research reflected in exact branch progress")
	check(r.query(owner,r.ages.size()-1,5,"Currency",0,2,"","",[],"researched").total==4 and r.query(owner,r.ages.size()-1,5,"Currency",0,20,"","",[],"ready").total==0,"Actual paid research filters and bounded page")
	var chosen:=""
	for n in r.nodes.values():
		if str(n.id).begins_with("family_") and not str(n.prior).is_empty():chosen=n.id;break
	check(not chosen.is_empty() and not r.buy(chosen,r.ages.size()-1,10).ok,"Later generic domain requires preceding technology")
	# Existing saves keep actual old charges, including >5 points, and keep
	# formerly legal later-tier purchases that had no predecessor.
	var old:Dictionary={"schema":3,"earned":100,"spent":int(r.nodes[chosen].legacy_cost)+27,"last_day":10,"purchased":{"medicine_novice":1,"medicine_intermediate":2,"medicine_advanced":3,chosen:4},"legacy":[],"previous_earned":100,"tier_work":{"starter":0,"elementary":0,"high":0,"university":0},"fallback_work":0}
	var migrated:=Research.new();migrated.bind(owner,catalog,r.starter)
	check(migrated.restore(old,10,r.ages.size()-1,r.starter) and migrated.spent==old.spent and migrated.purchased.has(chosen),"Old prices and formerly legal advanced purchase preserved without refund")
	var view:Dictionary=migrated.query(owner,r.ages.size()-1,5,"Medical",0,20,"Advanced Medicine")
	check(view.nodes.size()==1 and view.nodes[0].cost<=5 and view.nodes[0].paid_cost==16 and view.nodes[0].legacy_cost_preserved,"Historical price remains visible beside capped current price")
	var v4:=migrated.snapshot();var again:=Research.new();again.bind(owner,catalog,r.starter)
	check(again.restore(v4,10,r.ages.size()-1,r.starter) and again.snapshot()==v4,"Migrated historical purchase ledger exact roundtrip")
	v4.historical_purchases.medicine_advanced=1
	check(not again.restore(v4,10,r.ages.size()-1,r.starter),"Tampered historical charge rejected")

func check_material_research(owner)->void:
	var policy=preload("res://game/scripts/city_construction_upgrades.gd")
	var r:=Research.new()
	r.bind(owner,catalog,preload("res://game/scripts/independent_session.gd").TECHS)
	var initial:=r.snapshot()
	var route:Dictionary=r.query(owner,0,30,"All",0,1,"id:material_modular_fabrication").nodes[0].remaining_path
	var ladder:Array=["material_efficiency","material_efficiency_advanced","material_precision_prefab","material_modular_fabrication"]
	check(route.remaining_steps==4 and route.total_cost==17 and route.shortfall==17 and route.era=="Space Age" and route.omitted_steps==0,"Actual four-tier construction savings budget, no unearned points")
	check(route.next_steps.map(func(n):return n.id)==ladder and route.next_steps.map(func(n):return n.cost)==[2,5,5,5],"Exact unowned purchase order and prices")
	var detail:=HUDLayout._research_path_text(route)
	check(detail.contains("17 RP across 4 families") and detail.contains("Earn 17 more RP") and detail.contains("Space Age"),"Real chain UI shows complete budget and later era")
	check(r.snapshot()==initial,"Query never purchases or changes clock")
	# Legacy points fixture only; the real research owner validates each
	# ordered purchase and exposes tokens to the existing construction owner.
	check(r.restore({"schema":1,"earned":25,"spent":0,"last_day":10,"purchased":{},"legacy":[]},10,r.ages.size()-1,r.starter),"Historical earned-balance fixture")
	check(not r.buy(ladder[3],r.ages.size()-1,10).ok and r.points()==25,"Modular fabrication cannot skip prior tiers")
	var previous_cost:=0
	for i in ladder.size():
		var row:Dictionary=r.nodes[ladder[i]]
		check(row.playability=="playable" and row.cost>=1 and row.cost<=5,"Owner-backed research node "+str(row.id))
		check(not r.buy(row.id,int(row.rank)-1,10).ok,"Cannot skip minimum age for "+str(row.id))
		check(r.buy(row.id,int(row.rank),10).ok,"Actual paid research "+str(row.id))
		previous_cost+=int(row.cost)
		check(r.spent==previous_cost and owner.construction_upgrade_effects(r.techs()).material_pct==[5,10,15,20][i],"Actual construction owner reads the purchased method only")
		check(not r.buy(row.id,int(row.rank),10).ok and r.spent==previous_cost,"No repeat purchase")
		var remaining:Dictionary=r.query(owner,int(row.rank),30,"All",0,1,"id:material_modular_fabrication").nodes[0].remaining_path
		check(remaining.remaining_steps==3-i and remaining.total_cost==17-previous_cost and remaining.shortfall==0,"Exact path budget decreases after successful purchase")
	check(policy.materials({"oak_log":20,"cobble":1},owner.construction_upgrade_effects(r.techs()).material_pct)=={"oak_log":16,"cobble":1},"20% whole-unit construction saving with one-unit floor")
	var saved:=r.snapshot()
	var another:=Research.new();another.bind(owner,catalog,r.starter)
	check(another.restore(JSON.parse_string(JSON.stringify(saved)),10,r.ages.size()-1,r.starter) and another.snapshot()==saved and owner.construction_upgrade_effects(another.techs()).material_pct==20,"Exact current research restore and effective construction costs")
	var invalid:=saved.duplicate(true);invalid.purchased.erase(ladder[2]);invalid.spent-=5
	check(not another.restore(invalid,10,r.ages.size()-1,r.starter),"Tampered current save cannot bypass precision prerequisite")
	var historic:=saved.duplicate(true);historic.historical_purchases[ladder[2]]=5
	check(not another.restore(historic,10,r.ages.size()-1,r.starter),"New methods cannot claim nonexistent legacy price")

func check_long_research_path()->void:
	var r:=Research.new();r.ages=["Stone Age"]
	for i in 12:
		var id:="path_"+str(i)
		r._node(id,id,0,1,"path_"+str(i-1) if i>0 else "").playability="playable"
	var route:=r._remaining_path("path_11",0,4)
	check(route.remaining_steps==12 and route.total_cost==12 and route.shortfall==8 and route.omitted_steps==4 and route.next_steps.size()==8,"Long chain retains exact totals with bounded eight-step display")
	check(route.next_steps.front().id=="path_0" and route.next_steps.back().id=="path_7","Long chain previews the earliest payable steps")
	r.purchased["path_4"]=1
	route=r._remaining_path("path_11",0,4)
	check(route.remaining_steps==7 and route.total_cost==7 and route.next_steps.front().id=="path_5","Owned predecessor stops traversal, preserving legitimate historic purchases")
	r.purchased.clear()
	r.nodes.path_0.prior="path_11"
	check(r._remaining_path("path_11",0,4).is_empty(),"Invalid cyclic path fails closed")

func run()->void:
	check_education_clocks()
	check_fallback_clock()
	check_horizon_report()
	check_catalog_capacity()
	check_long_research_path()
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
	check_currency_costs(owner)
	check_material_research(owner)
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
	var before:=research.points();var cost:int=research.nodes.medicine_novice.cost;var purchase:=research.buy("medicine_novice",0,6)
	check(purchase.ok and research.points()==before-cost,"One real point purchase")
	check(research.locked_building("BLD-910003").is_empty() and research.locked_building("BLD-000116").is_empty(),"Both related medicine buildings opened")
	check(research.techs().has("research.medicine_novice"),"Actual placement permission token")
	var clinic:Dictionary=owner.assess("BLD-910003",200.0/world.radius,0.0,6,research.techs(),"Stone Age")
	var herbal:Dictionary=owner.assess("BLD-000116",300.0/world.radius,0.0,6,research.techs(),"Stone Age")
	check(clinic.ok and herbal.ok,"Both concrete building placement authorities accept purchased novice family")
	check(research.locked_playable_building_family("BLD-910003").is_empty() and research.locked_playable_building_family("BLD-000116").is_empty(),"Actual paid family no longer exposes locked build-card navigation")
	check(not research.buy("medicine_novice",0,6).ok and research.points()==before-cost,"No duplicate purchase")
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

func check_horizon_report()->void:
	var empty:=EducationFixture.new();var r:=Research.new()
	var start:=r.snapshot()
	var fallback:=Research.horizon_summary(r.tier_view(empty,30),0,99993)
	check(fallback.active and fallback.tier_names==["Unaided discovery"] and fallback.remaining_days==250*365,"Exact next active unaided point at approved 250-year interval")
	check(is_equal_approx(float(fallback.real_seconds_1x),150.0*3600.0) and fallback.other_receipts_if_daily_survival==8743,"Exact civil-month nominal time and conditional receipt-only remainder")
	var schools:=EducationFixture.new();schools.add("BLD-000031")
	var starter:=Research.horizon_summary(r.tier_view(schools,30),0,12000)
	check(starter.remaining_days==35*365 and is_equal_approx(float(starter.real_seconds_1x),21.0*3600.0) and starter.other_receipts_if_daily_survival==-775,"Starter clock and conditional shortfall use actual 35-year threshold")
	check(r.snapshot()==start,"Research horizon is read-only")
	var line:String=HUDLayout._research_horizon_text(starter)
	check(line.contains("21h") and line.contains("775 short") and line.contains("if one survival receipt/day") and line.contains("device speed may be slower") and line.contains("not a forecast"),"Player text distinguishes conditional nominal clock and actual receipt shortfall")
	line=HUDLayout._research_horizon_text(fallback)
	check(line.contains("150h") and line.contains("8743 slots") and line.contains("Other owner limits"),"Player report states upper-bound remaining work rather than promising 250 years")
	var absent:=Research.horizon_summary(r.tier_view(empty,0),0,99993)
	check(not absent.active and not absent.has("remaining_days") and HUDLayout._research_horizon_text(absent).contains("No active point clock"),"Extinct/no-clock state makes no time promise")
	r.advance_day(1,empty,30)
	var progressed:=Research.horizon_summary(r.tier_view(empty,30),1,99992)
	check(progressed.remaining_days==250*365-1 and is_equal_approx(float(progressed.real_seconds_1x),150.0*3600.0-180.0/31.0),"Actual fractional civil-month clock after one July day")
	var one_day:=Research.horizon_summary([{"active":true,"name":"test","remaining_days":1}],30,0)
	check(is_equal_approx(float(one_day.real_seconds_1x),180.0/31.0) and one_day.other_receipts_if_daily_survival==-1,"Exact final July day at boundary and zero remaining receipts")
	var distinct:=Research.horizon_summary([{"active":true,"name":"First","remaining_days":3},{"active":false,"name":"Paused","remaining_days":1},{"active":true,"name":"Second","remaining_days":3}],31,8)
	check(distinct.tier_names==["First","Second"] and distinct.remaining_days==3 and distinct.other_receipts_if_daily_survival==5,"Concurrent active tie and faster paused tier correctly distinguished")
	schools.add("BLD-000929")
	var accelerated:=Research.horizon_summary(r.tier_view(schools,30),r.last_day,100000)
	check(accelerated.remaining_days==ceili(float(35*365*100)/120),"Actual strongest active 20% institute affects displayed school horizon exactly")
	# Actual seeded V2 workshop report, not a caller-supplied receipt number.
	var w:=Virtual.new();check(w.configure_virtual(20261230,1500000,0,9),"Real seeded world for research horizon")
	var session:=Session.new();check(session.configure(w),"Actual research and production owners")
	var pt:Array=w.from_global_meters(800000,50000)
	check(session.found_camp(pt[0],pt[1]),"Actual thirty founding citizens and base stock")
	var view:Dictionary=session.research_view("All",0,1)
	var receipt_slots:int=Production.MAX_RECEIPTS-int(session.production.ledger_capacity_counts().receipts)
	check(view.horizon.receipt_remaining==receipt_slots and view.horizon.remaining_days==250*365 and view.horizon.as_of_day==session.research.last_day,"Query reports actual owner counters, not catalog/page estimate")
	var saved:Dictionary=session.research.snapshot()
	check(session.production.credit_external("oak_branch",1,"fixture:research-horizon-receipt"),"One legitimate finite fixture receipt")
	var second:Dictionary=session.research_view("All",0,1,"no_such_family")
	check(second.horizon.receipt_remaining==receipt_slots-1 and second.horizon.remaining_days==view.horizon.remaining_days and session.research.snapshot()==saved,"Actual receipt count follows authority despite empty filter; no clock or balance mutation")
	# Exercise the actual description pane's no-match branch: hiding all
	# catalog results must not hide the independent research-point clock.
	var hud:=HUDLayout.new()
	hud._research_info=RichTextLabel.new();hud._research_unlock=Button.new()
	hud._research_progress=HUDLayout._research_horizon_text(second.horizon)
	hud._research_rows=[];hud._research_selection=""
	hud._describe_research()
	check(hud._research_info.text.contains("No research families") and hud._research_info.text.contains("Next earned point") and hud._research_info.text.contains(str(receipt_slots-1)) and hud._research_unlock.disabled,"Actual empty-filter description still exposes research horizon without fake unlock")
	hud._research_info.free();hud._research_unlock.free()
