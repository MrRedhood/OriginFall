extends "res://game/tests/verify_city_wheat_residue_session.gd"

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
	var permission:Dictionary={"api":1,"action":"farm_auto_harvest","instance_id":field,"enabled":true}
	var invalid:=permission.duplicate(true);invalid.enabled=1
	ck(not s.command(invalid,SOW_DAY).ok and not s.command(permission,SOW_DAY+1).ok,"Public dispatcher rejects malformed policy and stale calendar")
	ck(s.command(permission,SOW_DAY).ok and s.farms.auto_harvest.has(field),"Actual public dispatcher commits opt-in policy")
	var sow:Dictionary=s.farms.sow(field,"bread_wheat",SOW_DAY,s.current_techs(),s.current_era())
	if not ck(sow.ok,"Actual seeded sow order: "+str(sow.get("reason",""))):quit(1);return
	var cycle:String=sow.id;var day:=SOW_DAY
	ck(s.production.available("bread_wheat")==0 and s.production.available(Farm.STRAW_RESOURCE)==0,"Exact seed debit and no premature output")
	var mid:=checkpoint(w,s,e,point);var mid_loaded:Dictionary=s.load_snapshot(mid)
	if not ck(not mid_loaded.is_empty() and s.farms.snapshot().schema==Farm.AUTO_HARVEST_SCHEMA and s.farms.active.has(field) and s.farms.auto_harvest.has(field),"Actual whole-session planted policy checkpoint accepted"):quit(1);return
	e=mid_loaded.ecology
	var ordered:=-1
	while day<SOW_DAY+730:
		day+=1
		if not day_to(e,s,day):ck(false,"Actual seeded calendar day "+str(day));quit(1);return
		var row:Dictionary=s.farms.rows[cycle]
		if int(row.expired_day)>=0:ck(false,"Actual seeded crop expired");quit(1);return
		if int(row.harvest_order_day)==day:
			ordered=day
			ck(row.harvest_work==0 and Calendar.season_slot(day) in Farm.CROPS.bread_wheat.harvest,"Actual season-aware order with no premature work")
		if int(row.harvest_day)>=0:break
	var r:Dictionary=s.farms.rows[cycle];var expected:int=s.farms._straw_units(r)
	if not ck(ordered>=0 and int(r.harvest_day)>ordered and expected>0 and s.production.available(Farm.STRAW_RESOURCE)==expected and s.production.available("bread_wheat")==s.farms.harvested_units(cycle) and s.production.audit().valid,"Actual named labor and seasonal auto-order conserve grain/straw"):quit(1);return
	var saved:=checkpoint(w,s,e,point);var digest:=JSON.stringify(saved,"",true,true).sha256_text();var loaded:Dictionary=s.load_snapshot(saved)
	if not ck(not loaded.is_empty() and JSON.stringify(checkpoint(w,s,loaded.ecology,point),"",true,true).sha256_text()==digest,"Exact whole-session v4 policy and receipt restore"):quit(1);return
	e=loaded.ecology
	var tamper:=saved.duplicate(true);tamper.farms.auto_harvest["invalid_field"]=true
	ck(s.load_snapshot(tamper).is_empty() and JSON.stringify(checkpoint(w,s,e,point),"",true,true).sha256_text()==digest,"Forged automatic field identity rejected atomically")
	permission.enabled=false
	ck(s.command(permission,day).ok and not s.farms.auto_harvest.has(field) and s.farms.snapshot().schema==Farm.RESIDUE_SCHEMA,"Public dispatcher cancels future policy, preserves completed crop legacy format")
	ck(day_to(e,s,day+1) and s.production.available(Farm.STRAW_RESOURCE)==expected,"Ordinary continuation cannot duplicate output or auto-plant crop")
	print("CROP_AUTO_HARVEST_SESSION_QA checks=",checks," failures=",failures," ordered_day=",ordered," harvest_day=",day," wheat=",s.production.available("bread_wheat")," straw=",expected," checkpoint_sha256=",digest)
	s.close_site_clearance();quit(1 if failures else 0)
