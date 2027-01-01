extends "res://game/tests/verify_city_surface_worksites.gd"
const Injury=preload("res://game/scripts/city_occupational_injury.gd")
const Targeted=preload("res://game/scripts/city_targeted_care.gd")
const Civic=preload("res://game/scripts/city_civic_services.gd")
func buy(research,id:String)->bool:
	if research.purchased.has(id):return true
	if not research.nodes.has(id):return false
	var prior:String=research.nodes[id].prior
	if not prior.is_empty() and not buy(research,prior):return false
	return research.buy(id,8,0).ok
func run()->void:
	var w:=World.new();ck(w.configure_virtual(20261230),"Actual seeded V2 source")
	var catalog:=Catalog.new()
	var session:=Session.new();ck(catalog.valid and session.configure(w),"Original construction catalog")
	var p:Array=WITNESS["cobble"];var source:=Loose.geographic_source(w,p[0],p[1])
	var stock:=Stock.new(catalog);var owner:=Build.new()
	ck(owner.configure(w,stock,session.definitions,0,16),"Actual finite construction owner")
	var point:Array=[p[4],p[5]];owner.assign_camp(point)
	var camp:=Camp.new();camp.populate(point[0],point[1])
	var surv:=Survival.new(w,stock,owner,camp)
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed),null,false),"Actual world ecology")
	var loose:=Loose.new(e,stock);var surface:=Surface.new()
	ck(loose.valid and surface.configure(w,stock,owner,loose),"Actual finite source owner")
	surv.bind_occupational_surface(surface)
	var research:=Research.new();research.bind(owner,catalog,Session.TECHS);research.earned=1000
	var d:=Assets.definition("BLD-000161")
	for i in d.stages.size():
		for res in d.stages[i].materials:ck(stock.credit_external(res,int(d.stages[i].materials[res]),"fixture:trauma:source:"+str(i)+":"+str(res)),"Finite source stage")
	ck(stock.credit_external("hazelnut",8000,"fixture:trauma:food") and stock.credit_external("spring_water",8000,"fixture:trauma:water") and stock.credit_external("plantain_leaf",20,"fixture:trauma:herb") and stock.credit_external("linen_cloth",10,"fixture:trauma:linen"),"Finite ration and care stock")
	var placed:=owner.place(d.id,p[2],p[3],0,research.techs(),true,"Modern")
	ck(placed.ok,"Actual source site plan")
	if not placed.ok:quit(1);return
	var inst:String=placed.instance.id;ck(owner.set_crew(inst,2).ok,"Named source build crew")
	var sites:Array=[]
	for definition in Targeted.TRAUMA_IDS:
		d=owner.definition(definition)
		ck(Targeted.matches(d) and buy(research,str(owner.research_family(definition))) and buy(research,Targeted.spec(definition).gate),"Exact trauma plan and ordered research")
		for i in d.stages.size():
			for res in d.stages[i].materials:ck(stock.credit_external(res,int(d.stages[i].materials[res]),"fixture:trauma:"+definition+":"+str(i)+":"+str(res)),"Finite exact facility stage")
		for distance in [35,50,70,90,110,130]:
			var found:=false
			for angle in 16:
				var a:float=angle*TAU/16.0
				var loc:Array=w.geodesic(point[0],point[1],distance*cos(a),distance*sin(a))
				var quote:Dictionary=owner.assess(definition,loc[0],loc[1],0,research.techs(),"Modern")
				if not quote.ok:continue
				var plan:=owner.place(definition,quote.lat,quote.lon,0,research.techs(),true,"Modern")
				if not plan.ok:continue
				sites.append(plan.instance);ck(owner.set_crew(plan.instance.id,4).ok,"Actual named trauma crew");found=true;break
			if found:break
	ck(sites.size()==3,"Every exact trauma facility on real eligible terrain")
	if sites.size()!=3:quit(1);return
	var career:=Careers.new(w,owner);var civic:=Civic.new(w,stock,owner)
	ck(career.restore(null,0,surv,null,null,null,null,null,{},null,null,null,surface),"Actual career authority")
	var day:=0
	while day<50 and (not owner.is_operational(inst) or not sites.all(func(site):return owner.is_operational(site.id))):
		day+=1
		ck(advance_base(owner,e,loose,day,128) and surface.advance_day(day,[],"Modern",0).ok,"Actual paid staged construction")
		ck(civic.advance_day(day,surv,research.techs(),"Modern",0,career,[]).ok and career.advance_day(day,surv,null,null,civic,null,null,surface).ok and surv.advance_day(day,0,civic.benefits(),null,[],{"techs":research.techs(),"shifts":career.view().actual_shifts}).ok,"Actual civic/career/survival day")
	ck(owner.is_operational(inst) and sites.all(func(site):return owner.is_operational(site.id)),"All paid sites complete")
	var at:Dictionary=owner.get_instance(inst)
	ck(surface.bind_source(inst,source.id,at.lat,at.lon,day,"Modern").ok,"Actual finite geographic source")
	var target_day:=-1;var worker:=""
	for date in range(day+1,day+80):
		if not worker.is_empty():break
		for person in surv.workforce_residents():
			if not career.willing(person.entity_id,"surface_collector"):continue
			var probe:Dictionary={"entity_id":person.entity_id,"station":inst,"source_id":source.id,"resource_id":"cobble","units":2,"day":date,"request_id":"predict-only","receipt_id":"predict-only"}
			var result:=Injury.injury(probe,w,owner)
			if not result.is_empty() and int(result.until)-date>=4:worker=person.entity_id;target_day=date;break
	ck(target_day>day and not worker.is_empty(),"Deterministic long recovery day for real willing surface worker")
	if target_day<=day:quit(1);return
	var serial:=0
	while day<target_day:
		day+=1;ck(advance_base(owner,e,loose,day,128),"Actual calendar")
		ck(civic.advance_day(day,surv,research.techs(),"Modern",0,career,[]).ok and civic.view().visits.is_empty(),"No invented trauma patient without real injury")
		var result:=surface.advance_day(day,[worker] if day==target_day else [],"Modern",serial);serial=int(result.serial)
		ck(result.ok and career.advance_day(day,surv,null,null,civic,null,null,surface).ok and surv.advance_day(day,0,civic.benefits(),null,[],{"techs":research.techs(),"shifts":career.view().actual_shifts}).ok,"Actual source shift and survival")
	var injury:=surv.occupational_status(worker)
	ck(not injury.is_empty() and injury==Injury.injury(surface.proof(worker,day),w,owner),"Actual owned source receipt caused nonfatal injury")
	if injury.is_empty():quit(1);return
	var original_end:int=injury.until
	var served:=0
	for site in sites:
		# Explicit QA isolation of already-paid and completed facilities.
		for other in sites:owner._records[other.id].condition=10000 if other.id==site.id else 0
		day+=1;ck(advance_base(owner,e,loose,day,128),"Actual supportive day")
		var before_herb:int=stock.available("plantain_leaf");var before_linen:int=stock.available("linen_cloth")
		ck(civic.advance_day(day,surv,research.techs(),"Modern",0,career,[]).ok,"Real willing named civic care")
		var visits:Array=civic.view().visits
		ck(visits.size()==1 and visits[0].entity_id==worker and visits[0].definition_id==site.definition_id and visits[0].worker_id!=worker,"Exact trauma facility and actually injured recipient")
		if visits.size()==1:served+=1
		var spec:=Targeted.spec(site.definition_id)
		ck(stock.available("plantain_leaf")==before_herb-1 and stock.available("linen_cloth")==before_linen-(1 if spec.tier=="hospital" else 0),"Actual finite supportive materials")
		ck(surface.advance_day(day,[],"Modern",serial).ok and career.advance_day(day,surv,null,null,civic,null,null,surface).ok and surv.advance_day(day,0,civic.benefits(),null,[],{"techs":research.techs(),"shifts":career.view().actual_shifts}).ok,"Actual same day's survival support")
		ck(surv.occupational_status(worker).get("until")==original_end,"No invented instant clinical recovery")
		var copy:=Civic.new(w,stock,owner)
		ck(copy.restore(JSON.parse_string(JSON.stringify(civic.snapshot())),day,surv,stock.snapshot()) and copy.validate_trauma_history(surface,surv),"Exact actual historical injury and paid trauma owner restore")
		var forged:Dictionary=civic.snapshot()
		if not forged.visits.is_empty():
			var healthy:=""
			for citizen in surv.living_residents():
				if citizen.entity_id!=worker and citizen.entity_id!=forged.visits[0].worker_id:healthy=citizen.entity_id;break
			forged.visits[0].entity_id=healthy
			var suspect:=Civic.new(w,stock,owner)
			ck(suspect.restore(forged,day,surv,stock.snapshot()) and not suspect.validate_trauma_history(surface,surv),"Cross-owner verification rejects fictitious trauma patient")
	ck(served==3 and stock.audit().valid,"All three genuine paid trauma care sites, no resource minting")
	print("TRAUMA_CARE_QA checks=",checks," failures=",failures," served_sites=",served," injury_day=",target_day)
	quit(1 if failures else 0)
