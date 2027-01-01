extends "res://game/tests/verify_city_surface_worksites.gd"
const Injury=preload("res://game/scripts/city_occupational_injury.gd")
func run()->void:
	var w:=World.new();ck(w.configure_virtual(20261230),"Actual seeded V2 source")
	var catalog:=Catalog.new()
	var session:=Session.new();ck(catalog.valid and session.configure(w),"Current exact definitions")
	var p:Array=WITNESS["cobble"];var source:=Loose.geographic_source(w,p[0],p[1])
	var stock:=Stock.new(catalog);var owner:=Build.new()
	ck(owner.configure(w,stock,session.definitions,0,16),"Actual finite construction owner")
	var point:Array=[p[4],p[5]];owner.assign_camp(point)
	var camp:=Camp.new();camp.populate(point[0],point[1])
	var surv:=Survival.new(w,stock,owner,camp)
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed),null,false),"Actual world ecology")
	var loose:=Loose.new(e,stock);var surface:=Surface.new()
	ck(loose.valid and surface.configure(w,stock,owner,loose),"Actual surface receipt authority")
	surv.bind_occupational_surface(surface)
	var d:=Assets.definition("BLD-000161")
	for i in d.stages.size():
		var stage:Dictionary=d.stages[i]
		for res in stage.materials:ck(stock.credit_external(res,int(stage.materials[res]),"fixture:injury:stage:"+str(i)+":"+str(res)),"Owned real material")
	ck(stock.credit_external("hazelnut",5000,"fixture:injury:food") and stock.credit_external("spring_water",5000,"fixture:injury:water"),"Finite fixture rations")
	var placed:=owner.place(d.id,p[2],p[3],0,d.techs,true,d.era)
	ck(placed.ok,"Actual source station plan")
	if not placed.ok:quit(1);return
	var inst:String=placed.instance.id
	ck(owner.set_crew(inst,2).ok,"Actual crew hours")
	var career:=Careers.new(w,owner)
	ck(career.restore(null,0,surv,null,null,null,null,null,{},null,null,null,surface),"Actual career authority")
	var day:=0
	while day<5 and not owner.is_operational(inst):
		day+=1
		ck(advance_base(owner,e,loose,day,64) and surface.advance_day(day,[],d.era,0).ok,"Paid actual site build day")
		ck(career.advance_day(day,surv,null,null,null,null,null,surface).ok and surv.advance_day(day,0,{},null,[],{"techs":[],"shifts":career.view().actual_shifts}).ok,"Actual survival day")
	ck(owner.is_operational(inst),"Completed site")
	var at:Dictionary=owner.get_instance(inst)
	ck(surface.bind_source(inst,source.id,at.lat,at.lon,day,d.era).ok,"Actual exact geographic source binding")
	# Select a deterministic controlled QA day and a willing real named
	# worker; no synthetic credit, shift or injury is created by this probe.
	var target_day:=-1;var worker:=""
	for date in range(day+1,day+50):
		if not worker.is_empty():break
		for person in surv.workforce_residents():
			if not career.willing(person.entity_id,"surface_collector"):continue
			var probe:Dictionary={"entity_id":person.entity_id,"station":inst,"source_id":source.id,"resource_id":"cobble","units":2,"day":date,"request_id":"predict-only","receipt_id":"predict-only"}
			if not Injury.injury(probe,w,owner).is_empty():worker=person.entity_id;target_day=date;break
	ck(target_day>day and not worker.is_empty(),"Deterministic test day found for real willing named worker")
	if target_day<=day:quit(1);return
	var serial:=0
	while day<target_day:
		day+=1
		ck(advance_base(owner,e,loose,day,64),"Actual synchronized base calendar")
		var result:=surface.advance_day(day,[worker] if day==target_day else [],d.era,serial)
		ck(result.ok,"Actual surface daily authority")
		serial=int(result.serial)
		ck(career.advance_day(day,surv,null,null,null,null,null,surface).ok,"Actual named career work")
		ck(surv.advance_day(day,0,{},null,[],{"techs":[],"shifts":career.view().actual_shifts}).ok,"Actual survival day")
	var proof:=surface.proof(worker,day);var injury:=surv.occupational_status(worker)
	ck(not proof.is_empty() and career.profile(worker).current_role=="Surface collector" and injury==Injury.injury(proof,w,owner),"Real named paid surface receipt generates exact deterministic injury")
	if injury.is_empty():quit(1);return
	ck(surv.states[worker].withholding and not surv.selected_work_status(worker).available and surv.selected_work_status(worker).status=="Occupational injury recovery","Actual recovery leave reduces workforce")
	ck(not surv.workforce_residents().any(func(person):return person.entity_id==worker),"Injured worker cannot be scheduled tomorrow")
	ck(surv.report_since(day-1).any(func(event):return str(event.key).begins_with("crisis:occupational_injury:") and event.text.contains("Surface worker")),"Actual named injury journal event")
	var snapshot:Dictionary=surv.snapshot();var peer:=Survival.new(w,stock,owner,camp)
	ck(snapshot.schema==Survival.OCCUPATIONAL_SCHEMA and peer.restore(JSON.parse_string(JSON.stringify(snapshot)),day,stock.snapshot()) and peer.validate_occupational_history(surface),"Exact new injury save with real paid surface receipts")
	var forged:Dictionary=snapshot.duplicate(true);forged.occupational.active[worker].until+=1
	ck(not Survival.new(w,stock,owner,camp).restore(forged,day,stock.snapshot()),"Forged recovery duration rejected")
	forged=snapshot.duplicate(true);forged.occupational.active[worker].request_id="manual:999"
	var suspect:=Survival.new(w,stock,owner,camp)
	ck(suspect.restore(forged,day,stock.snapshot()) and not suspect.validate_occupational_history(surface),"Cross-owner surface provenance rejects forged request ID")
	var recovery_day:int=injury.until
	while day<recovery_day:
		day+=1
		ck(advance_base(owner,e,loose,day,64) and surface.advance_day(day,[],d.era,serial).ok,"Actual rest day")
		ck(career.advance_day(day,surv,null,null,null,null,null,surface).ok and surv.advance_day(day,0,{},null,[],{"techs":[],"shifts":career.view().actual_shifts}).ok,"Actual recovery survival")
	ck(surv.occupational_status(worker).is_empty() and not surv.states[worker].withholding and surv.selected_work_status(worker).available,"Recovered citizen returns to actual workforce")
	peer=Survival.new(w,stock,owner,camp)
	ck(peer.restore(surv.snapshot(),day,stock.snapshot()) and peer.validate_occupational_history(surface),"Recovered history save remains valid")
	ck(stock.audit().valid,"No invented material or ration output")
	print("OCCUPATIONAL_INJURY_QA checks=",checks," failures=",failures," onset=",target_day," recovery=",recovery_day," resource=",proof.get("resource_id"))
	quit(1 if failures else 0)
