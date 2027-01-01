extends "res://game/tests/verify_city_forest_survey.gd"
const Ranger=preload("res://game/scripts/city_forest_ranger.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
class FullFixture extends Session:
	# Existing narrow external test-stock exception only. Actual research,
	# paid construction, named duty, ecology, receipt and restore authorities
	# run normally, including forged current-staff rejection.
	func _cross_owner_valid(data:Dictionary,water:Dictionary,cultivated,farmed=null,survived=null,secured=null,demolition_ids:Array=[],care=null,hauling=null,tanks=null,lights=null,comfort=null,market=null,husbandry=null,market_distribution_ids:Array=[],trading=null,sewage=null,power=null)->bool:
		var prior:=_development_fixture;_development_fixture=true
		var ok:=super._cross_owner_valid(data,water,cultivated,farmed,survived,secured,demolition_ids,care,hauling,tanks,lights,comfort,market,husbandry,market_distribution_ids,trading,sewage,power)
		_development_fixture=prior;return ok
func buy_actual(s,id:String,day:int)->bool:
	if s.research.purchased.has(id):return true
	if not s.research.nodes.has(id):return false
	var prior:String=s.research.nodes[id].prior
	return (prior.is_empty() or buy_actual(s,prior,day)) and s.research.buy(id,s.camp.rank,day).ok
func _plan_near(s,w,id:String,anchor:Array,day:int,trees:Array=[]) ->Dictionary:
	for radius in [10,16,24,32,40,55,70,90]:
		for angle in range(0,360,30):
			var p:Array=w.geodesic(anchor[0],anchor[1],radius*cos(deg_to_rad(angle)),radius*sin(deg_to_rad(angle)))
			if not trees.is_empty() and trees.any(func(tree):return w.distance_m(p[0],p[1],tree.lat,tree.lon)>Ranger.REACH-2 or w.distance_m(p[0],p[1],tree.lat,tree.lon)<8.0):continue
			var q:Dictionary=s.construction.assess(id,p[0],p[1],day,s.current_techs(),s.current_era())
			if not q.ok:continue
			var found:Dictionary=s.command({"api":1,"action":"place","definition_id":id,"lat":q.lat,"lon":q.lon,"accept_conditional":true},day)
			if found.ok:return found.instance
	return {}
func _save(s,e,w,day:int)->Dictionary:
	var data:Dictionary=s.snapshot(e);var pt:Array=s.camp.point
	var meters:Array=w.global_meters(pt[0],pt[1]);var region:=Coordinates.region(meters[0],meters[1])
	var ledger:=Regions.new();ledger.configure(w.world_seed);ledger.register_region(region,s.survival.living_count());ledger.claim_active(region);ledger.advance_to(day)
	data.view={"lat":pt[0],"lon":pt[1],"zoom":100,"render_window_km":12,"virtual_position":Coordinates.from_meters(meters[0],meters[1],w.side_length_m),"virtual_region_state":ledger.snapshot()}
	return JSON.parse_string(JSON.stringify(data))
func run()->void:
	var w:=World.new();var e:=Ecology.new();var s:=FullFixture.new()
	if not ck(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"Actual seeded independent city with living ecology"):quit(1);return
	var d:Dictionary=s.construction.definition(Ranger.ID)
	ck(Ranger.matches(d) and s.construction.research_family(Ranger.ID)==Ranger.GATE and Classifier.building(d,s.catalog,s.construction).effects==["staffed_local_forest_protection"],"Exact original forest ranger duty plan and gate")
	var trees:=_cluster(w,s)
	if not ck(trees.size()==3,"Three genuine distinct deterministic timber trees"):quit(1);return
	var first:Dictionary=trees[0];var anchor:Array=[]
	for r in [25,40,60,75]:
		for angle in range(0,360,30):
			var point:Array=w.geodesic(first.lat,first.lon,r*cos(deg_to_rad(angle)),r*sin(deg_to_rad(angle)))
			if Camp.site(w,point[0],point[1]).is_empty():anchor=point;break
		if not anchor.is_empty():break
	if not ck(not anchor.is_empty() and s.found_camp(anchor[0],anchor[1]),"Actual founding on valid dry terrain near forest"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var stock:Dictionary={"hazelnut":8000,"rainwater":8000}
	for stage in s.construction.definition("BLD-000001").stages:
		for r in stage.materials:stock[r]=int(stock.get(r,0))+3*int(stage.materials[r])
	for stage in d.stages:
		for r in stage.materials:stock[r]=int(stock.get(r,0))+int(stage.materials[r])
	for r in stock:ck(s.production.credit_external(r,int(stock[r]),"fixture:forest-ranger:"+str(r)),"Explicit finite QA construction/ration supply")
	var home_sites:Array=[]
	for i in 3:
		var house:=_plan_near(s,w,"BLD-000001",anchor,0)
		if not ck(not house.is_empty() and s.command({"api":1,"action":"set_crew","instance_id":house.id,"workers":4},0).ok,"Actual paid housing and named labor request"):quit(1);return
		home_sites.append(house)
	for tree in trees:ck(s.gathering.register_candidate(tree,tree.lat,tree.lon,true),"Real exact source registration")
	var day:=0
	while day<25 and (s.camp.rank<2 or not home_sites.all(func(b):return s.construction.is_operational(b.id))):
		day+=1
		if not ck(_advance(s,e,day),"Elapsed actual housing and culture day"):quit(1);return
	if not ck(s.camp.rank>=2,"Actual Copper Age milestone"):quit(1);return
	if not ck(s.research.restore({"schema":1,"earned":150,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited research-point fixture"):quit(1);return
	if not ck(buy_actual(s,Ranger.GATE,day) and buy_actual(s,Ranger.WATCH_GATE,day),"Actual ordered original gate and watch research"):quit(1);return
	var outpost:=_plan_near(s,w,Ranger.ID,[first.lat,first.lon],day,trees)
	if not ck(not outpost.is_empty(),"Actual paid outpost near all protected trees"):quit(1);return
	ck(s.command({"api":1,"action":"set_crew","instance_id":outpost.id,"workers":4},day).ok,"Real named construction worker request")
	ck(s.gathering.ranger_protection(first.id).is_empty(),"Incomplete/unassigned outpost cannot protect")
	while day<60 and (not s.construction.is_operational(outpost.id) or int(s.safety.view().get("ranger_count",0))==0):
		day+=1
		if not ck(_advance(s,e,day),"Actual outpost construction and watch-duty day"):quit(1);return
	if not ck(s.construction.is_operational(outpost.id) and int(s.safety.view().get("ranger_count",0))>0,"Actual named ranger watch shifts at completed outpost"):quit(1);return
	for i in d.stages.size():ck(s.production.reservation(s.construction._stage_receipt(outpost.id,i)).status=="consumed","Actual paid construction material stage")
	var patrols:Array=s.safety.staff_assignments().filter(func(row):return row.profession==Ranger.PROFESSION)
	var security:Array=s.safety.staff_assignments().filter(func(row):return row.profession!=Ranger.PROFESSION)
	ck(patrols.size()<=Ranger.SEATS and s.safety._risk(s.safety.staff_assignments())==s.safety._risk(security) and s.safety._recovery(s.safety.staff_assignments())==s.safety._recovery(security),"Separate forestry duties cannot inflate crime risk/recovery benefit")
	for patrol in patrols:ck(patrol.station==outpost.id and s.careers.profile(patrol.entity_id).current_station==outpost.id,"Actual named nonduplicated watch duty at ranger site")
	var far:Array=w.geodesic(outpost.lat,outpost.lon,200,0)
	ck(s.safety.ranger_protection(far[0],far[1],day).is_empty(),"No ranger authority outside local 96m")
	var before:Dictionary=s.production.snapshot()
	var blocked:Dictionary=s.gather_plant(e,first,"wood",first.lat,first.lon)
	ck(not blocked.ok and str(blocked.error).contains("ranger") and s.production.snapshot()==before and e.plants.view(first.id).stage=="mature","Protected source requires real selective reserve; no transfer")
	var selected:Dictionary=s.gather_plant(e,first,"wood_reserve",first.lat,first.lon)
	if not ck(selected.ok and selected.woodland_reserve.size()==2 and s.production.available(selected.resource_id)==selected.units,"Actual existing selective felling transfers one paid finite stock receipt"):quit(1);return
	var second:Dictionary=trees[1]
	var snap:=_save(s,e,w,day)
	var forged:=snap.duplicate(true)
	for row in forged.public_safety.staff:
		if row.profession==Ranger.PROFESSION:
			row.profession="Watch guard";break
	ck(s.load_snapshot(forged).is_empty(),"Ranger masquerading as ordinary crime watch rejected")
	var restored:Dictionary=s.load_snapshot(snap)
	if not ck(not restored.is_empty(),"Exact full actual session save restores ranger duty and woodland receipt"):quit(1);return
	e=restored.ecology;s.construction.require_site_clearance(_clear)
	ck(s.gathering.ranger_protection(second.id).get("station","")==outpost.id and s.gathering.receipts[selected.request_id].woodland_reserve==selected.woodland_reserve,"Restored provider and selective receipt evidence")
	before=s.production.snapshot()
	ck(not s.gather_plant(e,second,"wood",second.lat,second.lon).ok and not s.gather_plant(e,second,"wood_reserve",second.lat,second.lon).ok and s.production.snapshot()==before,"Full-save restored ranger still forbids unprotected or insufficient reserve felling")
	# QA-only condition failure, actual simulation withdraws named outpost
	# workforce and the guard has no residual action.
	s.construction._records[outpost.id].condition=0
	day+=1
	if not ck(_advance(s,e,day),"Actual next workday after outpost failure"):quit(1);return
	ck(int(s.safety.view().get("ranger_count",0))==0 and s.gathering.ranger_protection(second.id).is_empty(),"No staffed functioning outpost: no conservation authority")
	var ordinary:Dictionary=s.gather_plant(e,second,"wood",second.lat,second.lon)
	ck(ordinary.ok and not ordinary.has("woodland_reserve") and s.production.audit().valid,"Ordinary baseline felling remains available when unstaffed")
	print("CITY_RANGER_PROTECTION_QA checks=",checks," failures=",failures," ranger_shifts=",patrols.size()," protected_wood=",selected.units," ordinary_wood=",ordinary.get("units",0))
	s.close_site_clearance();quit(1 if failures else 0)
