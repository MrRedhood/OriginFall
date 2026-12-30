extends "res://game/tests/verify_city_communal_leisure_session.gd"
const Practical=preload("res://game/scripts/city_practical_school_catalog.gd")
const SCHOOL_ID="BLD-000854"
func _school_site(w,s,point:Array)->Dictionary:
	for distance in [35,50,65,80,100]:
		for i in 12:
			var angle:=i*TAU/12.0
			var p:Array=w.geodesic(point[0],point[1],distance*cos(angle),distance*sin(angle))
			var q:Dictionary=s.construction.assess(SCHOOL_ID,p[0],p[1],0,s.current_techs(),s.current_era())
			if q.get("ok",false) and q.get("result")!="prohibited":return {"lat":p[0],"lon":p[1]}
	return {}
func run()->void:
	var w:=Virtual.new();ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded V2 terrain")
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual seeded ecology")
	var s:=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Actual full expanded V2 session")
	var count:int=s.definitions.records.size();var prior_count:=707
	ck(count>=716 and prior_count==707 and 691 in s.definitions.compatible_prefix_counts and 707 in s.definitions.compatible_prefix_counts and s.definitions.records.slice(prior_count,prior_count+Practical.IDS.size()).map(func(d):return d.id)==Practical.IDS,"Exact sixth and stockpile predecessor fingerprints retained")
	var camp:=_safe_camp(w)
	ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Actual starting camp, no synthetic stock")
	if camp.is_empty():quit(1);return
	var prior:Dictionary=s.definitions.duplicate(true);prior.records.resize(prior_count);prior.compatible_prefix_counts=prior.compatible_prefix_counts.filter(func(n):return n<prior_count)
	var old_owner:=Construction.new();var old_stock:=Stock.new(s.catalog)
	ck(old_stock.restore(s.production.snapshot()) and old_owner.configure(w,old_stock,prior,0,2),"Actual previous construction owner")
	old_owner.assign_camp(camp)
	var old:Dictionary=_checkpoint(w,s,e);old.construction.catalog_fingerprint=old_owner.catalog_fingerprint()
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(old,"",true,true)))
	ck(not restored.is_empty() and s.education.practical_staffed_ids().is_empty(),"Exact former 707-definition complete save migrates")
	if restored.is_empty():quit(1);return
	e=restored.ecology;s.set_site_async_generation(false)
	var site:=_school_site(w,s,camp)
	ck(not site.is_empty(),"Actual surveyed local starter school site")
	if site.is_empty():quit(1);return
	var purchased:Dictionary=s.command({"api":1,"action":"place","definition_id":SCHOOL_ID,"lat":site.lat,"lon":site.lon,"accept_conditional":true},0)
	ck(purchased.ok,"Actual free starter blueprint uses owned construction stock")
	if not purchased.ok:quit(1);return
	var sid:String=purchased.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":sid,"workers":8},0).ok,"Actual willing construction request")
	var built_day:=0
	for day in range(1,7):
		day_to(e,s,day)
		if s.construction.is_operational(sid):built_day=day;break
	ck(built_day>0 and s.synchronized(built_day),"Actual practical school completes")
	if built_day==0:quit(1);return
	ck(s.education.teacher_assignments().is_empty() and s.education.practical_staffed_ids().is_empty() and s.education.view().attendance.is_empty(),"All-adult initial camp no invented teaching or pupils")
	ck(s.research.active_tiers(s.construction,s.living_population(),s.education.practical_staffed_ids()).is_empty() and int(s.research.tier_work.starter)==0,"Unstaffed specialty site contributes no phantom grade-point progress")
	var saved:=_checkpoint(w,s,e)
	restored=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not restored.is_empty() and s.construction.is_operational(sid) and s.education.validate_practical_mentors(s.careers),"Actual constructed school and no-class checkpoint restore")
	if restored.is_empty():quit(1);return
	e=restored.ecology;day_to(e,s,built_day+1)
	var target:=_checkpoint(w,s,e)
	restored=s.load_snapshot(saved)
	ck(not restored.is_empty(),"Exact checkpoint replay starts")
	if restored.is_empty():quit(1);return
	e=restored.ecology;day_to(e,s,built_day+1)
	ck(JSON.stringify(_checkpoint(w,s,e),"",true,true)==JSON.stringify(target,"",true,true) and s.production.audit().valid,"Exact deterministic next-day continuation")
	print("CITY_PRACTICAL_SCHOOL_SESSION_QA checks=",checks," failures=",failures," active=",count," built_day=",built_day)
	quit(1 if failures else 0)
