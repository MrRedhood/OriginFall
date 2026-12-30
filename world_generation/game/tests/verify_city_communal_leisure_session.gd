extends "res://game/tests/verify_stone_age_bootstrap.gd"
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Variants=preload("res://game/scripts/city_civic_variant_catalog.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Stock=preload("res://production_engine.gd")
const ID:="PBL-000044"
const Coords=preload("res://game/scripts/virtual_world_coordinates.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
func _checkpoint(w,s,e)->Dictionary:
	var data:Dictionary=s.snapshot(e);var point:Array=s.camp.point;var m:Array=w.global_meters(point[0],point[1]);var region:=Coords.region(m[0],m[1])
	var ledger:=Regions.new();ledger.configure(w.world_seed);ledger.register_region(region,s.survival.living_count());ledger.claim_active(region);ledger.advance_to(s.construction.current_day())
	data.view={"lat":point[0],"lon":point[1],"zoom":100,"render_window_km":12,"virtual_position":Coords.from_meters(m[0],m[1],w.side_length_m),"virtual_region_state":ledger.snapshot()}
	return data

func _safe_camp(w)->Array:
	for z in range(50000,1450000,50000):
		for x in range(50000,1450000,50000):
			var point:Array=w.from_global_meters(float(x),float(z))
			if Camp.site(w,point[0],point[1]).is_empty():return point
	return []
func _site(w,s,point:Array)->Dictionary:
	for distance in [25,40,55,70]:
		for i in 12:
			var angle:=i*TAU/12.0
			var p:Array=w.geodesic(point[0],point[1],distance*cos(angle),distance*sin(angle))
			var q:Dictionary=s.construction.assess(ID,p[0],p[1],0,s.current_techs(),s.current_era())
			if q.get("ok",false) and q.get("result")!="prohibited":return {"lat":p[0],"lon":p[1]}
	return {}
func run()->void:
	var w:=Virtual.new()
	ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded V2 virtual world")
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual animal and flora authority")
	var s:=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Real V2 workshop and ecology")
	s.set_site_async_generation(false)
	ck(s.definitions.records.size()>=654 and 649 in s.definitions.compatible_prefix_counts and s.definitions.records.slice(649,654).map(func(d):return d.id)==Variants.LEISURE_IDS,"Exact 649-definition previous prefix")
	var camp:=_safe_camp(w)
	ck(not camp.is_empty(),"Real safe terrain camp")
	if camp.is_empty():quit(1);return
	ck(s.found_camp(camp[0],camp[1]) and s.survival.living_count()==30,"Found actual starting camp and residents")
	var prior:=s.definitions.duplicate(true);prior.records.resize(649);prior.compatible_prefix_counts=prior.compatible_prefix_counts.filter(func(count):return count<649)
	var old_owner:=Construction.new();var old_stock:=Stock.new(s.catalog)
	var stock_ok:=old_stock.restore(s.production.snapshot());var owner_ok:=old_owner.configure(w,old_stock,prior,0,2)
	ck(stock_ok and owner_ok,"Exact previous catalog owner")
	old_owner.assign_camp(camp)
	var old:Dictionary=_checkpoint(w,s,e)
	var live:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(old,"",true,true)))
	ck(not live.is_empty(),"Current day-zero full JSON checkpoint restores")
	if not live.is_empty():e=live.ecology
	old.erase("communal_leisure");old.erase("local_haul");old.construction.catalog_fingerprint=old_owner.catalog_fingerprint()
	var previous:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(old,"",true,true)))
	ck(not previous.is_empty() and s.leisure.benefits().is_empty(),"Actual prior 649-definition session restores without invented leisure")
	if previous.is_empty():quit(1);return
	e=previous.ecology
	s.set_site_async_generation(false)
	var site:=_site(w,s,camp)
	ck(not site.is_empty(),"Real suitable local council site")
	if site.is_empty():quit(1);return
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":ID,"lat":site.lat,"lon":site.lon,"accept_conditional":true},0)
	ck(placed.ok,"Actual council construction command "+str(placed.get("reason","")))
	if not placed.ok:quit(1);return
	var inst:String=placed.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":8},0).ok,"Requested maximum actual builder crew")
	var visit_day:=0
	for day in range(1,8):
		day_to(e,s,day)
		if not s.synchronized(day):break
		if s.leisure.benefits().is_empty():continue
		visit_day=day;break
	ck(visit_day>0 and s.construction.is_operational(inst),"Actual council used by named citizens on completed day")
	if visit_day==0:quit(1);return
	var occupied:Array=s.careers.occupied_work_ids(visit_day)
	for duty in s.safety.staff_assignments():occupied.append(duty.entity_id)
	for teacher in s.education.teacher_assignments():occupied.append(teacher.entity_id)
	for pupil in s.education.view().attendance:occupied.append(pupil.entity_id)
	for care in s.civic.staff_assignments():occupied.append(care.entity_id)
	occupied.append_array(s.civic.benefits().keys())
	for id in s.leisure.benefits():ck(id not in occupied,"No real double work/education/care")
	ck(s.leisure.report_since(visit_day-1).size()==1 and s.leisure.report_since(visit_day-1)[0].text.length()<=240,"Actual named bounded journal")
	ck(s.production.audit().valid and s.survival.living_count()>0,"Finite actual stock and living residents")
	var saved:Dictionary=_checkpoint(w,s,e)
	var invalid:=saved.duplicate(true);invalid.erase("communal_leisure")
	ck(s.load_snapshot(invalid).is_empty(),"A built leisure venue cannot lose its authority from save")
	invalid=saved.duplicate(true);invalid.communal_leisure.visits.append(invalid.communal_leisure.visits[0])
	ck(s.load_snapshot(invalid).is_empty(),"Combined save rejects duplicate attendance")
	var role_overlap:=false
	for p in s.survival.all_residents():
		if p.entity_id not in occupied or not p.alive or s.leisure._roll(visit_day,p.entity_id,inst)<250:continue
		invalid=saved.duplicate(true);invalid.communal_leisure.visits[0].entity_id=p.entity_id;invalid.communal_leisure.visits[0].name=p.display_name
		role_overlap=true
		ck(s.load_snapshot(invalid).is_empty(),"Cross-owner save rejects otherwise willing already-occupied citizen")
		break
	ck(role_overlap,"Actual occupied citizen eligible for cross-owner forgery fixture")
	var loaded:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not loaded.is_empty() and s.leisure.snapshot()==saved.communal_leisure,"Actual combined JSON checkpoint preserves named visits")
	if loaded.is_empty():quit(1);return
	e=loaded.ecology
	day_to(e,s,visit_day+1)
	var target:Dictionary=_checkpoint(w,s,e)
	var replay:Dictionary=s.load_snapshot(saved)
	ck(not replay.is_empty(),"Actual checkpoint replay start")
	if replay.is_empty():quit(1);return
	e=replay.ecology;day_to(e,s,visit_day+1)
	var actual:Dictionary=_checkpoint(w,s,e)
	ck(JSON.stringify(actual,"",true,true)==JSON.stringify(target,"",true,true),"Actual full deterministic day continuation")
	print("CITY_LEISURE_SESSION_QA checks=",checks," failures=",failures," first_visit_day=",visit_day," visits=",saved.communal_leisure.visits.size())
	quit(1 if failures else 0)
