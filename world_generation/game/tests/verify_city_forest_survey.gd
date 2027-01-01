extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",msg)
	return ok
func _initialize()->void:call_deferred("run")
const Forest=preload("res://game/scripts/city_forest_survey_report.gd")
const Notice=preload("res://game/scripts/city_public_notice_board.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
class SurveyFixture extends Session:
	func current_era()->String:return "Modern"
func _clear(_a:float,_b:float,_c:float,_d:float,_day:int)->Dictionary:
	return {"ok":true,"clear":true,"status":"clear","obstruction_count":0,"obstructions":[]}
func _buy(r,id:String)->bool:
	if r.purchased.has(id):return true
	if not r.nodes.has(id):return false
	var prior:String=r.nodes[id].prior
	return (prior.is_empty() or _buy(r,prior)) and r.buy(id,8,0).ok
func _advance(s,e,day:int)->bool:
	for i in 2000:
		if int(e.tick)/e.DAY_TICKS>=day:break
		e.advance_days(day,128)
	for i in 500:
		if s.synchronized(day):return int(e.tick)/e.DAY_TICKS==day
		if not s.advance(day,1000).ok:return false
	return false
func _cluster(w,s)->Array:
	var anchors:Array=[[-0.000120, -0.000138],w.from_global_meters(750000,1000000)]
	for z in range(700000,1350000,70000):
		for x in range(200000,1300000,100000):anchors.append(w.from_global_meters(x,z))
	for anchor in anchors:
		if not w.valid_location(anchor[0],anchor[1]) or w.sample_base(anchor[0],anchor[1],180).water!="none":continue
		var view=w.render_snapshot();view.set_anchor(anchor[0],anchor[1])
		var rows:Array=[]
		for z in range(-1,2):
			for x in range(-1,2):
				for item in view.natural_instances(Vector2i(x,z),180):
					if s.gathering.bindings.get(item.asset,{}).get("lanes",{}).has("wood"):rows.append(item)
		for first in rows:
			var found:Array=[first]
			for other in rows:
				if other.id!=first.id and w.distance_m(first.lat,first.lon,other.lat,other.lon)<=96.0 and not found.any(func(r):return r.id==other.id):found.append(other)
				if found.size()==3:return found
	return []

func run()->void:
	var w:=World.new();var e:=Ecology.new();var s:=SurveyFixture.new()
	if not ck(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"Actual seeded ecology and independent city"):quit(1);return
	var d:Dictionary=s.construction.definition(Forest.ID)
	ck(Forest.matches(d) and Notice.matches(d) and Classifier.building(d,s.catalog,s.construction).effects==["authoritative_forest_survey"],"Exact original paid forest survey identity")
	var trees:=_cluster(w,s)
	if not ck(trees.size()==3,"Actual deterministic nearby timber trees"):quit(1);return
	var first:Dictionary=trees[0]
	var anchor:Array=[]
	for r in [25,40,60,75]:
		for angle in range(0,360,30):
			var point:Array=w.geodesic(first.lat,first.lon,r*cos(deg_to_rad(angle)),r*sin(deg_to_rad(angle)))
			if Camp.site(w,point[0],point[1]).is_empty():anchor=point;break
		if not anchor.is_empty():break
	if not ck(not anchor.is_empty() and s.found_camp(anchor[0],anchor[1]),"Actual valid dry founding site near timber"):quit(1);return
	s.construction.require_site_clearance(_clear)
	s.camp.rank=8;s.research.earned=200
	var gate:String=s.research.gates[Forest.ID]
	if not ck(_buy(s.research,gate),"Actual ordered historic research with explicit QA point fixture"):quit(1);return
	var site_point:Array=[]
	for r in [10,20,30,40,50,60]:
		for angle in range(0,360,30):
			var point:Array=w.geodesic(first.lat,first.lon,r*cos(deg_to_rad(angle)),r*sin(deg_to_rad(angle)))
			var q:Dictionary=s.construction.assess(Forest.ID,point[0],point[1],0,s.current_techs(),s.current_era())
			if q.ok:site_point=[q.lat,q.lon];break
		if not site_point.is_empty():break
	if not ck(not site_point.is_empty(),"Actual suitable surveyed original hut footprint"):quit(1);return
	var stock:Dictionary={"hazelnut":5000,"rainwater":5000}
	for stage in d.stages:
		for r in stage.materials:stock[r]=int(stock.get(r,0))+int(stage.materials[r])
	for r in stock:ck(s.production.credit_external(r,int(stock[r]),"fixture:forest-survey:"+str(r)),"Finite owned test construction/ration stock")
	var p:Dictionary=s.command({"api":1,"action":"place","definition_id":Forest.ID,"lat":site_point[0],"lon":site_point[1],"accept_conditional":true},0)
	if not ck(p.ok,"Actual paid forest hut placement"):quit(1);return
	var hut:Dictionary=p.instance
	ck(s.command({"api":1,"action":"set_crew","instance_id":hut.id,"workers":4},0).ok,"Actual requested named construction labor")
	var journal:=Journal.new();journal.observe_calendar(0,s.survival.living_count(),"")
	ck(not s.notice_board_view(hut.id,hut.lat,hut.lon,0,journal).ok,"Incomplete hut grants no report")
	for tree in trees:ck(s.gathering.register_candidate(tree,tree.lat,tree.lon,true),"Actual deterministic validated materialized tree "+tree.id)
	var day:=0
	while day<30 and not s.construction.is_operational(hut.id):
		day+=1
		if not ck(_advance(s,e,day),"Exact elapsed construction and ecology day"):quit(1);return
		journal.observe_calendar(day,s.survival.living_count(),"")
	if not ck(s.construction.is_operational(hut.id),"Actual paid original hut completed"):quit(1);return
	for i in d.stages.size():ck(s.production.reservation(s.construction._stage_receipt(hut.id,i)).status=="consumed","Exact stage material receipt")
	var original_stock:Dictionary=s.production.snapshot();var original_ecology:Dictionary=e.snapshot();var original_journal:=journal.snapshot()
	var r:Dictionary=s.notice_board_view(hut.id,hut.lat,hut.lon,day,journal)
	if not ck(r.ok and r.has("forest_survey"),"Actual completed hut reads authoritative forest survey"):quit(1);return
	var survey:Dictionary=r.forest_survey
	ck(survey.trees>0 and survey.totals.mature>0 and survey.totals.wood>0 and survey.nearest.size()<=Forest.DETAILS,"Bounded actual materialized mature wood evidence")
	for row in survey.nearest:
		var real:Dictionary=e.plants.view(row.id)
		ck(e.plant_locations.has(row.id) and real.asset==row.asset and real.generation==row.generation and real.wood==row.wood,"Exact current existing source identity, generation and stock")
	var nearest:Dictionary=survey.nearest[0]
	var loc:Dictionary=e.plant_locations[nearest.id]
	var item:Dictionary={}
	for tree in trees:
		if tree.id==nearest.id:item=tree
	if not ck(not item.is_empty() and nearest.wood>0,"Actual original registered selected source"):quit(1);return
	ck(s.production.snapshot()==original_stock and e.snapshot()==original_ecology and journal.snapshot()==original_journal,"Survey creates no stocks, ecology registration or history")
	var far:Array=w.geodesic(hut.lat,hut.lon,300,0)
	ck(not s.notice_board_view(hut.id,far[0],far[1],day,journal).ok and not s.notice_board_view(hut.id,hut.lat,hut.lon,day+1,journal).ok,"Range and game-day guard")
	ck(Notice.text(r).contains("not settlement inventory"),"Truthful readable bounded survey")
	var transfer:Dictionary=s.gather_plant(e,item,"wood",loc.lat,loc.lon)
	if not ck(transfer.ok,"Actual existing tree felling outside report"):quit(1);return
	var next:Dictionary=s.notice_board_view(hut.id,hut.lat,hut.lon,day,journal)
	ck(next.ok and next.forest_survey.totals.wood==survey.totals.wood-int(transfer.units) and next.forest_survey.totals.mature==survey.totals.mature-1,"Survey reflects actual depletion from real gather receipt")
	ck(s.production.audit().valid,"Finite stock conservation")
	print("CITY_FOREST_SURVEY_QA checks=",checks," failures=",failures," observed=",survey.trees," wood_before=",survey.totals.wood," felled=",transfer.units)
	s.close_site_clearance();quit(1 if failures else 0)
