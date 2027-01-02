extends "res://game/tests/verify_tailor_workshop_session.gd"
## Real seeded materials, unchanged ordinary paid exteriors, named local
## collectors, one finite loose-stock owner, and exact replay.
const Geology=preload("res://game/scripts/loose_sources.gd")
const Aliases=preload("res://game/scripts/city_forage_worksite_aliases.gd")
const Camps=preload("res://game/scripts/settler_camp.gd")
const Fixtures={
 "flint":[43806804,87558996,0.0006389016272556614,-0.0006805626554815548,["BLD-000163","BLD-001701"]],
 "chert":[43806808,87559000,0.0006390451150306564,-0.0006804191676768057,["BLD-001702","BLD-001742"]],
 "alluvial_clay":[43804931,87559434,0.0005717134765463872,-0.0006649762661690163,["BLD-001009","BLD-000168"]],
 "limestone":[43808683,87559669,0.0007063050096274281,-0.0006562773745921747,["BLD-001709","BLD-001749"]]
}
func place_local_site(id:String,camp:Array,src:Dictionary,needs_source:bool)->String:
	var origin:Array=w.global_meters(camp[0],camp[1])
	for distance in [24,36,48,60,72,84]:
		for angle in 16:
			var theta:=TAU*angle/16.0
			var x:float=origin[0]+distance*cos(theta)
			var z:float=origin[1]+distance*sin(theta)
			var p:Array=w.from_global_meters(x,z)
			var reach:float=w.distance_m(p[0],p[1],src.lat,src.lon)
			if reach<18 or reach>88:continue
			if needs_source and (not Geology.dry_pebble_route(w,p[0],p[1],src,day) or not Geology.dry_pebble_route(w,camp[0],camp[1],{"lat":p[0],"lon":p[1]},day)):continue
			var quote:Dictionary=s.construction.assess(id,p[0],p[1],day,s.current_techs(),s.current_era())
			if not quote.get("ok",false):continue
			var made:=request(id,x,z,8)
			if not made.is_empty():return made
	return ""

func run_resource(resource:String)->bool:
	day=0
	var f:Array=Fixtures[resource]
	w=World.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Real V2 world and normal owners "+resource):return false
	var source:=Geology.geographic_source(w,int(f[0]),int(f[1]))
	var camp:Array=[f[2],f[3]]
	if not need(source.get("resource_id")==resource and source.interval==0 and source.rate==0 and Camps.site(w,camp[0],camp[1]).is_empty() and s.found_camp(camp[0],camp[1]),"Exact finite seeded source and real thirty original residents "+resource):return false
	s.construction.require_site_clearance(_clear)
	s.set_site_async_generation(false)
	if not need(s.production.credit_external("hazelnut",16000,"fixture:mineral:food") and s.production.credit_external("spring_water",16000,"fixture:mineral:water") and seed_bill("BLD-000001",1,"mineral-home"),"Explicit ordinary ration/build input fixtures only"):return false
	var home:=place_local_site("BLD-000001",camp,source,false)
	if not need(not home.is_empty() and step_with_ecology(8) and paid(home) and s.current_era()!="Stone Age","Actual paid home, elapsed era milestone"):return false
	if not need(s.research.restore({"schema":1,"earned":100,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit research-point fixture"):return false
	var sites:Dictionary={}
	for id in f[4]:
		var d:Dictionary=s.construction.definition(id)
		check(Aliases.is_surface(id) and Aliases.matches(d) and d.role=="exterior" and Aliases.gate(id)==str(s.research.gates.get(id,"")) and Classifier.building(d,s.catalog,s.construction).effects==["finite_surface_collection"],"Exact unchanged paid exterior and actual operation "+id)
		check(Aliases.supports(id,source,w),"Canonical selected source and no substitute "+resource)
		var forged:=d.duplicate(true);forged.site_width_m+=1
		check(not Aliases.matches(forged),"Different footprint rejected "+id)
		var wrong:=source.duplicate(true);wrong.resource_id="cobble"
		check(not Aliases.supports(id,wrong,w),"Wrong material rejected "+id)
		if not need(buy_gate(Aliases.gate(id)) and seed_bill(id,1,"mineral:"+id),"Actual purchase and finite construction inputs "+id):return false
		var inst:=place_local_site(id,camp,source,true)
		if not need(not inst.is_empty(),"Actual legal paid placement and dry source route "+id):return false
		sites[id]=inst
		check(s.surface_worksites.view(inst,camp[0],camp[1],day,s.current_era()).is_empty(),"Unfinished site does not work "+id)
	if not need(step_with_ecology(day+30) and sites.values().all(func(id):return paid(id) and s.construction.is_operational(id)),"Both actual paid sites completed "+resource):return false
	var initial:int=s.production.available(resource)
	var transferred:=0
	for id in f[4]:
		var instance:String=sites[id]
		var r:Dictionary=s.construction.get_instance(instance)
		var v:Dictionary=s.surface_worksites.view(instance,r.lat,r.lon,day,s.current_era())
		check(v.ready and v.kind=="surface_collection" and v.candidates.any(func(c):return c.id==source.id and c.bind_ready),"Actual nearby exact visible source option "+id)
		var bad:Dictionary=s.command_surface_worksite({"api":1,"action":"surface_bind","instance_id":instance,"source_id":"SITE:fake"},r.lat,r.lon,day)
		check(not bad.ok,"Invented loose source rejected "+id)
		var before:int=s.production.available(resource)
		var q:Dictionary=s.command_surface_worksite({"api":1,"action":"surface_bind","instance_id":instance,"source_id":source.id},r.lat,r.lon,day)
		if not need(q.ok and s.production.available(resource)==before,"Exact binding creates no stock "+id+" "+str(q)):return false
		if not need(step_with_ecology(day+1),"Real next daily boundary and named collector shifts "+id):return false
		var work:Array=s.surface_worksites.daily_assignments(day)
		var units:=0
		for row in work:
			if row.station!=instance:continue
			check(row.resource_id==resource and row.source_id==source.id and s.loose.receipts.has(row.request_id) and s.careers.profile(row.entity_id).current_role==Aliases.profession(id),"Actual named citizen and exact source receipt "+id)
			units+=int(row.units)
		if not need(units>0 and units<=4 and s.production.available(resource)==before+units,"Actual finite units enter shared stock "+id):return false
		transferred+=units
		if not need(s.command_surface_worksite({"api":1,"action":"surface_clear","instance_id":instance},r.lat,r.lon,day).ok,"Stop collection without resetting source "+id):return false
		if id!=f[4][-1] and not need(step_with_ecology(day+1),"Shared source daily cap advances without stock creation"):return false
	var saved:=checkpoint()
	check(s.production.available(resource)==initial+transferred and s.loose.sites[source.id].remaining==source.capacity-transferred and s.loose.sites[source.id].regenerated==0 and s.production.audit().valid,"Exact shared finite stock and total conservation "+resource)
	var invalid:=saved.duplicate(true)
	invalid.surface_worksites.history[0].units+=1
	check(s.load_snapshot(invalid).is_empty() and checkpoint()==saved,"Forged quantity rejected atomically "+resource)
	invalid=saved.duplicate(true)
	var target_id:String=sites[f[4][-1]]
	for row in invalid.construction.buildings:
		if row.id==target_id:row.accepted_techs.erase("research."+Aliases.gate(f[4][-1]))
	check(s.load_snapshot(invalid).is_empty() and checkpoint()==saved,"Historical shell missing research entitlement cannot claim work receipts "+resource)
	var restored:Dictionary=s.load_snapshot(saved)
	if not need(not restored.is_empty(),"Actual complete world restored "+resource):return false
	e=restored.ecology
	if not need(normalized(s.surface_worksites.snapshot())==saved.surface_worksites and checkpoint().loose==saved.loose and s.production.audit().valid,"Actual exact shared source and named work receipts restored "+resource):return false
	print("FINITE_SURFACE_RESOURCE ",resource," two sites named, ",transferred," actual units; remaining ",s.loose.sites[source.id].remaining)
	s.close_site_clearance()
	return true

func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	for resource in Fixtures:
		if not run_resource(resource):quit(1);return
	print("FINITE_SURFACE_ALIASES_QA checks=",checks," failures=",failures," sites=8")
	quit(int(failures>0))
