extends "res://game/tests/verify_city_sewer_connected_session.gd"
## Controlled flat site and finite labelled QA stock/RP balance, but real
## elapsed era, paid research, named seasonal survival and construction.
const HammerPolicy=preload("res://game/scripts/city_construction_upgrades.gd")
const YardId=Plots.STORAGE_YARD
func yard(x:float,z:float,width:int,depth:int)->Dictionary:
	var p:Array=w.from_global_meters(x,z)
	return s.command({"api":1,"action":"place","definition_id":YardId,"lat":p[0],"lon":p[1],"plot_width":width,"plot_depth":depth,"accept_conditional":true},day)
func named_at(id:String,action:String)->Array:
	var record:Dictionary=s.construction.get_instance(id)
	var rows:Array=[]
	var visuals:Dictionary=s.careers.construction_visual_assignments(day)
	for person in visuals:
		var view:Dictionary=visuals[person]
		if view.get("storage_delivery",false) or view.action!=action or w.distance_m(view.site[0],view.site[1],record.lat,record.lon)>.001:continue
		rows.append({"name":person,"view":view})
	return rows
func pause(id:String,enabled:bool)->bool:
	var q:Dictionary=s.construction.automatic_work_quote(id)
	return q.ok and s.command({"api":1,"action":"set_automatic_work","instance_id":id,"day":day,"expected_crew":q.crew,"expected_waiting":q.waiting,"enabled":enabled},day).ok
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual session authorities under declared flat site QA"):quit(1);return
	s.construction.require_site_clearance(_clear);s.set_site_async_generation(false)
	var p:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(p[0],p[1],"easy",true) and s.construction.automatic_construction and seed_bill("BLD-000001",24,"hammer-housing") and s.production.credit_external("hazelnut",40000,"fixture:hammer:food") and s.production.credit_external("spring_water",40000,"fixture:hammer:water"),"Finite explicit fixtures and automatic named construction"):quit(1);return
	var homes:Array=[]
	for i in 24:
		var q:=place(s,"BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.)*9)
		if not need(q.ok,"Real home placement "+str(i)):quit(1);return
		homes.append(q.instance.id)
	if not need(step_with_ecology(30) and homes.all(func(id):return paid(id) and s.construction.is_operational(id)),"Elapsed real construction and all housing bills consumed"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":30,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit migrated QA RP balance only"):quit(1);return
	if not need(step_with_ecology(140) and s.current_era()=="Industrial" and s.living_population()>0,"Actually elapsed Industrial era with paid housing"):quit(1);return
	if not need(buy_gate("construction_mechanization") and HammerPolicy.MECHANIZATION in s.current_techs() and s.research.spent>0,"Ordered paid construction research supplies exact twenty percent"):quit(1);return
	for resource in ["oak_branch","river_pebble"]:
		if not need(s.production.credit_external(resource,180,"fixture:hammer:exact-finite:"+resource),"Finite physical material fixture "+resource):quit(1);return
	var source:=yard(750105,750020,12,12)
	if not need(source.ok,"Actual paid open storage donor plan"):quit(1);return
	var source_id:String=source.instance.id
	if not need(step_with_ecology(day+8) and s.construction.is_operational(source_id),"Named workers complete actual source warehouse"):quit(1);return
	var source_site:Dictionary=s.construction.get_instance(source_id)
	var lots:=0
	while s.production.available("river_pebble")>0 and lots<40:
		var cache:Dictionary=s.construction.local_cache_view(source_id,source_site.lat,source_site.lon,day)
		var n:int=mini(10,s.production.available("river_pebble"))
		var transfer:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":source_id,"resource_id":"river_pebble","units":n,"serial":cache.next_serial},source_site.lat,source_site.lon,day)
		if not transfer.ok:printerr(transfer);break
		lots+=1
	if not need(lots>=9 and s.production.available("river_pebble")==0,"Exact physical pebble lot custody prior to named hauling"):quit(1);return
	var plan:=yard(750105,750060,13,25)
	var paused:=yard(750135,750060,2,2)
	if not need(plan.ok and paused.ok,"Exact tall-workload adjustable plan and separate paused position"):quit(1);return
	var id:String=plan.instance.id;var off:String=paused.instance.id
	if not need(int(plan.instance.construction_upgrade.speed_pct)==20 and pause(off,false),"Accepted speed and explicit pause"):quit(1);return
	var priority:Dictionary=s.construction.work_priority_quote(id)
	if not need(priority.ok and s.command({"api":1,"action":"set_work_priority","work_id":id,"day":day,"expected_priority":priority.priority,"priority":2},day).ok,"Actual high-priority project"):quit(1);return
	var bill:Dictionary=s.construction._stage_materials(plan.instance,s.construction._record_definition(plan.instance),0)
	var required:int=s.construction._material_units(bill)
	if not need(s.construction.automatic_useful_crew(plan.instance)==ceili(float(required)/24) and required>48,"Several separate real carrier shifts required; research does not hurry physical goods"):quit(1);return
	if not need(step_with_ecology(day+1),"Actual paid material delivery day"):quit(1);return
	var carrier_rows:=named_at(id,"collect");var carried:=0;var from_store:=0
	for row in carrier_rows:
		var per:=0
		for leg in row.view.get("routes",[]):
			per+=int(leg.units)
			if leg.site_id==source_id:from_store+=int(leg.units)
		check(per>0 and per<=24,"Each exact named carrier respects the shift unit cap")
		carried+=per
	var record:Dictionary=s.construction.get_instance(id)
	var rec:String="build:"+id+":stage:0"
	print("HAMMER_DELIVERY carriers=",carrier_rows.size()," required=",required," carried=",carried," from_store=",from_store," delivered=",record.delivered_units)
	if not need(carrier_rows.size()==ceili(float(required)/24) and carried==required and from_store==bill.river_pebble and record.stage_labor==0 and s.production.reservation(rec).requirements==bill,"Actual distinct simultaneous carriers with real source-store lots and exact stage escrow before any hammer"):quit(1);return
	check(s.construction.progress(off).material_done==0 and s.construction.work_priority(id)==2,"Pause and priority remain effective")
	# 13×25=163 paid stage hours. First 16 shifts yield 153 whole
	# researched hours and 60/100 remainder; second single named shift
	# yields 10, not 9, so a second hammer is unnecessary.
	if not need(step_with_ecology(day+1),"First actual researched hammer workday"):quit(1);return
	record=s.construction.get_instance(id)
	var first:=named_at(id,"build").size()
	print("HAMMER_FIRST workers=",first," state=",record.stage_labor," remainder=",record.labor_remainder)
	if not need(first==16 and record.stage_labor==153 and record.labor_remainder==60 and s.construction.automatic_useful_crew(record)==1,"Real exact carried fractional remainder makes one later name sufficient"):quit(1);return
	var saved:=checkpoint();var loaded:Dictionary=s.load_snapshot(saved)
	if not need(not loaded.is_empty(),"Full save with exact accepted research, stock and fraction"):quit(1);return
	e=loaded.ecology
	check(s.construction.get_instance(id).labor_remainder==60 and s.construction.automatic_useful_crew(s.construction.get_instance(id))==1,"Reload retains exact fraction and smallest actual named offer")
	if not need(step_with_ecology(day+1),"Final named hammer workday"):quit(1);return
	var final_hammers:=named_at(id,"build").size()
	check(final_hammers==1 and s.construction.is_operational(id) and s.production.reservation(rec).status=="consumed" and s.production.reservation(rec).requirements==bill and s.construction.progress(id).labor_done==163,"One actual named shift completes full exact material-paid stage, not two")
	check(s.construction.progress(off).material_done==0 and s.production.audit().valid and s.living_population()>0,"No paused material use or stock corruption; genuine survivors remain")
	print("AUTOMATIC_HAMMER_CAPACITY_QA checks=",checks," failures=",failures," carriers=",carrier_rows.size()," first_hammers=",first," last_hammers=",final_hammers," day=",day)
	s.close_site_clearance();quit(int(failures>0))
