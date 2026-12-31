extends SceneTree
const W=preload("res://game/scripts/virtual_world.gd")
const E=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Farm=preload("res://game/scripts/city_crop_farms.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const Coords=preload("res://game/scripts/virtual_world_coordinates.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const FIELD:="PBL-000115"
const SOW_DAY:=240
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
	return ok
func _initialize()->void:call_deferred("run")
func day_to(e,s,target:int)->bool:
	while int(e.tick)/E.DAY_TICKS<target:
		var day:int=int(e.tick)/E.DAY_TICKS+1;var loops:=0
		while int(e.tick)/E.DAY_TICKS<day and loops<2000:e.advance_days(day,128);loops+=1
		if loops>=2000:return false
		loops=0
		while not s.synchronized(day) and loops<2000:
			var result:Dictionary=s.advance(day,128)
			if not result.ok:printerr(result);return false
			loops+=1
		if loops>=2000:return false
	return s.synchronized(target)
func _suitable(w,p:Array,b:Dictionary,day:int)->bool:
	var ch:Dictionary=w.environment.climate(w,p[0],p[1],day+180,b)
	return float(ch.temperature_c)>=7 and float(ch.temperature_c)<=30 and float(ch.humidity)>=.24 and float(ch.daylight_hours)>=6 and not ch.freeze and not ch.storm and not ch.drought and Calendar.season_slot(day)!=3
func find_site(w,s)->Array:
	# Bounded QA discovery on genuine terrain, not a runtime global search.
	# Select a fertile field with sufficient actual seeded weather/harvest
	# season, then let the real farm simulate every day independently.
	for z in range(650000,1450000,50000):
		for x in range(50000,1450000,50000):
			var p:Array=w.from_global_meters(float(x),float(z));var b:Dictionary=w.sample_base(p[0],p[1],0)
			if b.water!="none" or float(w.sample(p[0],p[1],180).soil_fertility)<Farm.SOIL_FERTILE_THRESHOLD or not _suitable(w,p,b,SOW_DAY):continue
			var growth:=0
			for day in range(SOW_DAY+2,SOW_DAY+361):
				if _suitable(w,p,b,day):growth+=1
				if growth>=105:break
			if growth<105:continue
			var q:Dictionary=s.construction.assess(FIELD,p[0],p[1],0,["wood.basic"],"Neolithic",0,"standard",3,3)
			if q.ok:return p
	return []
func checkpoint(w,s,e,point:Array)->Dictionary:
	var data:Dictionary=s.snapshot(e);var p:Array=w.global_meters(point[0],point[1]);var regions:=Regions.new();regions.configure(w.world_seed);var camp_xy:Array=w.global_meters(s.camp.point[0],s.camp.point[1]);var region:=Coords.region(camp_xy[0],camp_xy[1]);regions.register_region(region,30);regions.claim_active(region);regions.advance_to(s.construction.current_day())
	data.view={"lat":point[0],"lon":point[1],"zoom":100.0,"render_window_km":12,"virtual_position":Coords.from_meters(p[0],p[1],w.side_length_m),"virtual_region_state":regions.snapshot()}
	return JSON.parse_string(JSON.stringify(data,"",true,true))
func run()->void:
	var w:=W.new();var e:=E.new();var s:=Session.new(true)
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual seeded V2 independent authority; explicit QA-only finite input fixture"):quit(1);return
	s.set_site_async_generation(false)
	var supply:=Supply.new(s.catalog);var routes:Array=supply.source_routes(Farm.STRAW_RESOURCE,9,true)
	ck(routes.size()==1 and routes[0].kind=="farm" and routes[0].input_id=="bread_wheat" and supply.source_routes(Farm.STRAW_RESOURCE,0,false).is_empty(),"Exact new farm production guide route, no direct Nearby or older-mode fabrication")
	var point:=find_site(w,s)
	if not ck(not point.is_empty(),"Actual eligible seeded wheat field discovered"):quit(1);return
	var campsite:Array=[]
	for direction in 12:
		var angle:=direction*TAU/12.0;var c:Array=w.geodesic(point[0],point[1],40*cos(angle),40*sin(angle))
		if Camp.site(w,c[0],c[1]).is_empty():campsite=c;break
	if not ck(not campsite.is_empty() and s.found_camp(campsite[0],campsite[1]),"Actual untouched safe founding camp"):quit(1);return
	var hearth:Dictionary=s.construction.definition("BLD-000031");var hearth_point:Array=[]
	for distance in [20,30,40,50]:
		for direction in 12:
			var angle:=direction*TAU/12.0;var c:Array=w.geodesic(campsite[0],campsite[1],distance*cos(angle),distance*sin(angle))
			if w.distance_m(c[0],c[1],point[0],point[1])<12.0:continue
			if s.construction.assess(hearth.id,c[0],c[1],0,s.current_techs(),s.current_era()).ok:hearth_point=c;break
		if not hearth_point.is_empty():break
	if not ck(not hearth_point.is_empty(),"Actual Stone Age hearth site"):quit(1);return
	for i in hearth.stages.size():
		for id in hearth.stages[i].materials:ck(s.production.credit_external(id,int(hearth.stages[i].materials[id]),"fixture:hearth:"+str(i)+":"+id),"Finite other starter input")
	var starter:Dictionary=s.construction.place(hearth.id,hearth_point[0],hearth_point[1],0,s.current_techs(),true,s.current_era())
	if not ck(starter.ok and s.construction.set_crew(starter.instance.id,2).ok and day_to(e,s,20) and s.construction.is_operational(starter.instance.id) and s.current_era()=="Neolithic","Actual paid hearth and existing development era progress"):quit(1);return
	var plan:Dictionary=s.construction.placement_definition(FIELD,3,3)
	for i in plan.stages.size():
		for id in plan.stages[i].materials:ck(s.production.credit_external(id,int(plan.stages[i].materials[id]),"fixture:wheatfield:build:"+str(i)+":"+id),"Finite owned construction input")
	var place:Dictionary=s.construction.place(FIELD,point[0],point[1],20,s.current_techs(),true,s.current_era(),0,"standard",3,3)
	if not ck(place.ok,"Actual seeded field placement: "+str(place.get("reason",""))):quit(1);return
	var field:String=place.instance.id
	ck(s.construction.set_crew(field,2).ok,"Actual assigned construction crew")
	if not ck(day_to(e,s,SOW_DAY) and s.construction.is_operational(field),"Actual simulated spring and completed field"):quit(1);return
	ck(s.production.credit_external("bread_wheat",9,"fixture:wheatfield:owned_seed"),"Actual bounded owned seed input, no straw credit")
	var survey:Dictionary=s.command({"api":1,"action":"farm_survey","instance_id":field},SOW_DAY)
	if not ck(survey.ok and survey.survey.fertile_tiles>0,"Actual public dispatcher seeded soil survey and real fertile tile count"):quit(1);return
	var bonus:int=survey.survey.fertile_tiles
	ck(not s.command({"api":1,"action":"farm_sow","instance_id":field,"crop_id":"bread_wheat","soil_survey":9},SOW_DAY).ok,"Caller cannot supply a bonus count")
	var sow:Dictionary=s.command({"api":1,"action":"farm_sow","instance_id":field,"crop_id":"bread_wheat","soil_survey":true},SOW_DAY)
	if not ck(sow.ok,"Actual seeded sow order: "+str(sow.get("reason",""))):quit(1);return
	var cycle:String=sow.id;var day:=SOW_DAY
	ck(s.production.available("bread_wheat")==0 and s.production.available(Farm.STRAW_RESOURCE)==0,"Exact seed debit and no premature output")
	var mid:=checkpoint(w,s,e,point);var mid_loaded:Dictionary=s.load_snapshot(mid)
	if not ck(not mid_loaded.is_empty() and s.farms.snapshot().schema==Farm.SOIL_SCHEMA and s.farms.active.has(field),"Actual whole-session planted v7 checkpoint accepted"):quit(1);return
	e=mid_loaded.ecology
	var cut_day:=-1
	while day<SOW_DAY+730:
		day+=1
		if not day_to(e,s,day):ck(false,"Actual seeded calendar day "+str(day));quit(1);return
		var row:Dictionary=s.farms.rows[cycle]
		if int(row.expired_day)>=0:ck(false,"Actual seeded crop expired");quit(1);return
		if int(row.harvest_order_day)<0 and int(row.growth_days)>=63 and int(row.mature_day)<0 and Calendar.season_slot(day) in Farm.CROPS.bread_wheat.harvest:
			var cut:Dictionary=s.command({"api":1,"action":"farm_harvest_early","instance_id":field},day)
			if not ck(cut.ok,"Actual public dispatcher emergency cut: "+str(cut.get("reason",""))):quit(1);return
			cut_day=day
			var midcut:=checkpoint(w,s,e,point);var cut_loaded:Dictionary=s.load_snapshot(midcut)
			if not ck(not cut_loaded.is_empty() and s.farms.snapshot().schema==Farm.EARLY_SCHEMA and s.farms.rows[cycle].early_harvest and s.farms.rows[cycle].mature_day==-1,"Actual nested whole-session v8/v7 resume before early labor"):quit(1);return
			e=cut_loaded.ecology
		if int(row.harvest_day)>=0:break
	var r:Dictionary=s.farms.rows[cycle];var expected:int=s.farms._straw_units(r)
	ck(cut_day>=SOW_DAY and int(r.fertile_tiles)==bonus and r.early_harvest and int(r.mature_day)==-1 and s.farms.harvested_units(cycle)==floori(float((9+bonus)*3*(10000-int(r.weather_damage_bp))*int(r.growth_days))/float(10000*105)),"Whole session real harvested bonus follows surveyed overlap, frozen ripeness and actual weather")
	if not ck(int(r.harvest_day)==day and expected>0 and s.production.available(Farm.STRAW_RESOURCE)==expected and s.production.available("bread_wheat")==s.farms.harvested_units(cycle) and s.production.audit().valid,"Actual real seeded farm credits grain and nonzero weather-adjusted straw"):quit(1);return
	var saved:=checkpoint(w,s,e,point);var digest:=JSON.stringify(saved,"",true,true).sha256_text();var loaded:Dictionary=s.load_snapshot(saved)
	if not ck(not loaded.is_empty() and JSON.stringify(checkpoint(w,s,loaded.ecology,point),"",true,true).sha256_text()==digest,"Exact whole-session v7 save restores both actual receipt owners"):quit(1);return
	e=loaded.ecology
	var straw_id:String=s.farms._straw_receipt(cycle);var tamper:=saved.duplicate(true);tamper.production.external.erase(straw_id);tamper.production.inventory[Farm.STRAW_RESOURCE]=int(tamper.production.inventory[Farm.STRAW_RESOURCE])-expected
	if int(tamper.production.inventory[Farm.STRAW_RESOURCE])==0:tamper.production.inventory.erase(Farm.STRAW_RESOURCE)
	ck(s.load_snapshot(tamper).is_empty() and JSON.stringify(checkpoint(w,s,e,point),"",true,true).sha256_text()==digest,"Even ledger-consistent missing straw receipt rejected by crop owner without live state change")
	ck(day_to(e,s,day+1),"Actual whole session continuation day")
	var next:=checkpoint(w,s,e,point);var next_hash:=JSON.stringify(next,"",true,true).sha256_text();loaded=s.load_snapshot(saved)
	if not ck(not loaded.is_empty(),"Reopen actual saved harvest for replay"):quit(1);return
	e=loaded.ecology
	ck(day_to(e,s,day+1) and JSON.stringify(checkpoint(w,s,e,point),"",true,true).sha256_text()==next_hash and s.production.available(Farm.STRAW_RESOURCE)==expected,"Exact deterministic whole-session continuation, no duplicate straw")
	print("CROP_EMERGENCY_HARVEST_SESSION_QA checks=",checks," failures=",failures," actual_harvest_day=",day," early_cut_day=",cut_day," frozen_growth=",r.growth_days," fertile_tiles=",bonus," wheat=",s.production.available("bread_wheat")," straw=",expected," damage_bp=",r.weather_damage_bp," checkpoint_sha256=",digest)
	s.close_site_clearance();quit(1 if failures else 0)
