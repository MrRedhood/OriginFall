extends "res://game/tests/verify_city_civic_variants.gd"
## Existing authored dispensary and existing clinic, one shared stock and
## care ledger. Finite real herb gathering; explicitly labeled controlled
## construction/ration QA stock and Medieval research entitlement.
const Virtual=preload("res://game/scripts/virtual_world.gd")
const SessionOwner=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const DISP:="BLD-910009"

func require(ok:bool,label:String)->bool:
	check(ok,label)
	return ok

func _collect_herbs(w,s,e)->bool:
	# Normal source discovery and gathering only, no herb fixture credits.
	var phase:=float(posmod(w.world_seed,1000003))*TAU/1000003.0
	var vw=w.render_snapshot();var seen:Dictionary={}
	var receipts:=0
	for z in range(800000,1400000,5000):
		for i in range(5):
			var bank:float=(i+.5)*float(w.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			var dry:Array=w.from_global_meters(bank+100,z);vw.set_anchor(dry[0],dry[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in vw.natural_instances(Vector2i(x,zz),180):
						if seen.has(item.id) or item.asset!="PLT-000061":continue
						var r:Dictionary=s.gather_plant(e,item,"edible",item.lat,item.lon)
						if r.ok:receipts+=1;seen[item.id]=true
						if s.production.available("plantain_leaf")>=96:
							print("DISPENSARY_SOURCE actual_finite_leaf=",s.production.available("plantain_leaf")," receipts=",receipts)
							for key in s.production.snapshot().external:check(str(key).begins_with("gather:") and s.production.snapshot().external[key].resource=="plantain_leaf","Every care leaf from actual world plant")
							return true
	return false

func _camp(w)->Array:
	for z in range(50000,1450000,50000):
		for x in range(50000,1450000,50000):
			var p:Array=w.from_global_meters(x,z)
			if Camp.site(w,p[0],p[1]).is_empty():return p
	return []

func _build(w,owner,stock,id:String,camp:Array,day:int,techs:Array,era:String)->String:
	var d:Dictionary=owner.definition(id)
	add_materials(stock,d,"dispensary-paid:"+id)
	for dist in [25,40,60,80,110]:
		for i in 16:
			var angle:=TAU*i/16.0;var p:Array=w.geodesic(camp[0],camp[1],dist*cos(angle),dist*sin(angle))
			var q:Dictionary=owner.assess(id,p[0],p[1],day,techs,era)
			if not q.ok:continue
			var place:Dictionary=owner.place(id,p[0],p[1],day,techs,true,era)
			if not place.ok:continue
			check(owner.set_crew(place.instance.id,8).ok,"Actual paid builder crew "+id)
			return place.instance.id
	return ""

func run()->void:
	var world:=Virtual.new();var s:=SessionOwner.new();var e:=Ecology.new()
	if not require(world.configure_virtual(20261230,1500000,0,9) and e.initialize(world,Plants.new(world.world_seed),null,false) and s.configure(world) and s.ensure_gathering(e),"Actual normal V2 geography, production and gathering"):quit(1);return
	s.set_site_async_generation(false)
	var d:Dictionary=s.construction.definition(DISP)
	check(d.capacity==8 and d.role=="civic" and Campus.visual_pack(DISP,d.pack_file)==Campus.VISUAL_PACK and Campus.visual_id(DISP)==DISP and (s.construction.catalog_fingerprint()=="70df2c9d518092d6fd03c3b17bc29145c6dcd058b32b388d69482edc1d6af54b" or s.construction._predecessor_definition_ids("70df2c9d518092d6fd03c3b17bc29145c6dcd058b32b388d69482edc1d6af54b").has(DISP)),"Exact unchanged dedicated original blueprint, visual and construction fingerprint")
	check(s.research.gates[DISP]=="medicine_intermediate" and "research.medicine_intermediate"==Civic.SPECS[DISP].research and Camp.required(d,s.construction.ERA_ORDER,true)=="Medieval","Existing exact authored research and Medieval era gate")
	check(Playability.building(d,s.catalog,s.construction).effects==["supportive_care"],"Only limited actual supportive-care capability")
	var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction
	check(profiles.definition(DISP).use.contains("No alchemy, spell production"),"Truthful profile, no invented magic")
	if not require(_collect_herbs(world,s,e),"Actual finite named world herb stock, no fake leaves"):quit(1);return
	var stock=s.production
	var original_leaf:int=stock.available("plantain_leaf")
	# Controlled old-schema entitlement accelerates QA Medieval research,
	# not a claim of spontaneous progress. Actual family prices are paid.
	var owner:=Construction.new()
	if not require(owner.configure(world,stock,s.definitions,0,2),"Actual same construction authority and all exact previous definitions"):quit(1);return
	var camp_point:=_camp(world)
	if camp_point.is_empty():quit(1);return
	owner.assign_camp(camp_point);owner.reconcile_city_workforce(30)
	var camp:=Camp.new();camp.populate(camp_point[0],camp_point[1])
	check(stock.credit_external("hazelnut",5000,"fixture:dispensary:food") and stock.credit_external("rainwater",5000,"fixture:dispensary:water"),"Finite explicit QA survival ration stock")
	var survivor:=Survival.new(world,stock,owner,camp)
	var care:=Civic.new(world,stock,owner)
	var research:=Research.new();research.bind(owner,s.catalog,SessionOwner.TECHS)
	var total_cost:int=int(research.nodes["medicine_novice"].cost)+int(research.nodes["medicine_intermediate"].cost)
	check(advance(owner,1,128,true) and survivor.advance_day(1).ok and care.restore({},1,survivor,stock.snapshot()),"Real start-day stock, construction and care owner")
	check(research.restore({"schema":1,"earned":total_cost,"spent":0,"last_day":1,"purchased":{},"legacy":[]},1,6,research.starter),"Explicit inherited finite QA research balance")
	check(not research.buy("medicine_intermediate",6,1).ok,"Cannot skip novice prerequisite")
	check(research.buy("medicine_novice",6,1).ok and not research.buy("medicine_intermediate",5,1).ok,"Novice paid; Intermediate denied in Classical era")
	check(research.buy("medicine_intermediate",6,1).ok and research.points()==0,"Actual ordered Intermediate purchase in Medieval era")
	owner.set_research_gates(research.gates)
	var old_id:=_build(world,owner,stock,Civic.CLINIC,camp_point,1,research.techs(),"Medieval")
	var new_id:=_build(world,owner,stock,DISP,camp_point,1,research.techs(),"Medieval")
	if not require(not old_id.is_empty() and not new_id.is_empty(),"Two real funded authored buildings, not decorative completion"):quit(1);return
	check(not owner.is_operational(new_id),"Uncompleted dispensary provides no care")
	var day:=1;var completed:=false
	for current in range(2,40):
		day=current
		if not require(advance(owner,day,128,true),"Actual elapsed paid construction day"):quit(1);return
		var before:int=stock.available("plantain_leaf")
		var result:Dictionary=care.advance_day(day,survivor,["research.medicine_novice"],"Medieval")
		check(result.ok and care.view().visits.all(func(v):return v.definition_id!=DISP),"The paid site cannot serve without Intermediate research in runtime context")
		check(before-stock.available("plantain_leaf")==int(care.view().visits_today),"Exact old-care leaf debit")
		check(survivor.advance_day(day,80,care.benefits()).ok,"Actual elapsed resident day")
		if owner.is_operational(old_id) and owner.is_operational(new_id):completed=true;break
	if not require(completed,"Both genuine paid authored facilities operational"):quit(1);return
	for id in [old_id,new_id]:
		var original:Dictionary=owner.definition(owner.get_instance(id).definition_id)
		for i in original.stages.size():
			var receipt:Dictionary=stock.reservation("build:"+id+":stage:"+str(i))
			check(receipt.status=="consumed" and receipt.requirements.size()==original.stages[i].materials.size() and original.stages[i].materials.keys().all(func(k):return int(receipt.requirements.get(k,0))==int(original.stages[i].materials[k])),"Exact original paid stage "+id+"/"+str(i))
	var old_state:Dictionary=care.snapshot()
	check(old_state.schema==1 and old_state.history.values().all(func(row):return row.size()==2),"Legacy clinic-only schema and receipt IDs remain exact")
	var old_copy:=Civic.new(world,stock,owner)
	check(old_copy.restore(old_state,day,survivor,stock.snapshot()) and old_copy.snapshot()==old_state,"Actual legacy existing service save restores without rewriting")
	# Both clinics draw from the same finite actual leaves and available
	# workers; active new provenance must coexist with prior old receipts.
	# Even bought research cannot activate the site in an earlier era.
	day+=1;check(advance(owner,day,128,true),"Actual earlier-era probe day")
	var early:Dictionary=care.advance_day(day,survivor,research.techs(),"Classical")
	check(early.ok and care.view().visits.all(func(v):return v.definition_id!=DISP),"Medieval requirement enforced even with owned research")
	check(survivor.advance_day(day,80,care.benefits()).ok,"Actual earlier-era elapsed resident day")
	var found:=false;var visits_saved:=0
	for current in range(day+1,day+8):
		day=current;check(advance(owner,day,128,true),"Actual completed care boundary")
		var before:int=stock.available("plantain_leaf")
		var result:Dictionary=care.advance_day(day,survivor,research.techs(),"Medieval")
		check(result.ok,"Actual named staffed care")
		var v:Dictionary=care.view();var counts:Dictionary={};var people:Dictionary={}
		for item in v.visits:
			check(not people.has(item.entity_id) and care.benefits()[item.entity_id]==2,"One support visit, no duplicate benefit")
			people[item.entity_id]=true;counts[item.definition_id]=int(counts.get(item.definition_id,0))+1
		check(before-stock.available("plantain_leaf")==int(v.visits_today) and int(counts.get(DISP,0))<=4,"One actual owned leaf per patient, measured four-seat limit")
		check(survivor.advance_day(day,80,care.benefits()).ok,"Actual resident wellbeing consumes ordinary rations")
		if counts.has(DISP):
			found=true;visits_saved=int(counts[DISP])
			check(counts.has(Civic.CLINIC) and v.staff.size()==2,"Both actual authored facilities have independent willing named staff and visits")
			break
	if not require(found,"Actual new dispensary visits after Medieval entitlement"):quit(1);return
	var state:Dictionary=care.snapshot();var persisted:Dictionary=stock.snapshot()
	check(state.schema==2 and int(state.history[str(day)].dispensary)==visits_saved,"Exact per-day advanced history subtype")
	var receipt_id:="civic-care:%s:%d:dispensary:%d"%[str(world.world_seed),day,visits_saved]
	check(stock.reservation(receipt_id).status=="consumed" and int(stock.reservation(receipt_id).requirements.plantain_leaf)==int(care.view().visits_today),"Actual aggregate atomic supply receipt retains exact advanced provenance")
	check(care.validate_dispensary_research(research.purchased) and not care.validate_dispensary_research({}) and not care.validate_dispensary_research({"medicine_intermediate":day+1}),"Actual paid research date validates historical advanced visits")
	var restored:=Civic.new(world,stock,owner)
	check(restored.restore(state,day,survivor,persisted) and restored.snapshot()==state and restored.validate_dispensary_research(research.purchased),"Actual new save/receipt/entitlement exact roundtrip")
	check(restored.restore(JSON.parse_string(JSON.stringify(state,"",true,true)),day,survivor,persisted) and restored.snapshot()==state,"Exact new JSON schema roundtrip")
	var corrupt:=state.duplicate(true);corrupt.history[str(day)].erase("dispensary");corrupt.schema=1
	check(not restored.restore(corrupt,day,survivor,persisted),"Reject downcasting new stock receipt to old history")
	corrupt=state.duplicate(true);corrupt.history[str(day)].dispensary+=1
	check(not restored.restore(corrupt,day,survivor,persisted),"Reject fabricated advanced visits")
	corrupt=state.duplicate(true);corrupt.visits.append(corrupt.visits[0])
	check(not restored.restore(corrupt,day,survivor,persisted),"Reject duplicate patient visit")
	check(not restored.restore({},day,survivor,persisted),"Reject missing care owner with spent supplies")
	check(stock.audit().valid and original_leaf-stock.available("plantain_leaf")==care.view().total_clinic_visits,"Perfect finite leaf conservation; no magic production")
	# Reconstruct all four actual owners; exact save retains source credits,
	# building/stock escrow, citizen wellbeing and new care provenance.
	var construction_save:=owner.snapshot();var citizen_save:=survivor.snapshot()
	var replay_stock:=Production.new(s.catalog);var replay_owner:=Construction.new()
	check(replay_stock.restore(persisted) and replay_owner.configure(world,replay_stock,s.definitions,0,2),"Fresh actual stock/construction owners")
	replay_owner.assign_camp(camp_point)
	check(replay_owner.restore(construction_save),"Exact paid old and new building identities restore")
	var replay_citizens:=Survival.new(world,replay_stock,replay_owner,camp)
	check(replay_citizens.restore(citizen_save,day,replay_stock.snapshot()),"Exact authoritative citizen wellbeing restore")
	var replay_care:=Civic.new(world,replay_stock,replay_owner)
	check(replay_care.restore(state,day,replay_citizens,replay_stock.snapshot()) and replay_care.validate_dispensary_research(research.purchased),"Exact new service owner and paid entitlement restoration")
	var next_day:=day+1
	check(advance(owner,next_day,128,true) and advance(replay_owner,next_day,1,true),"Bounded independent replay under budgets128 and1")
	check(care.advance_day(next_day,survivor,research.techs(),"Medieval").ok and replay_care.advance_day(next_day,replay_citizens,research.techs(),"Medieval").ok,"Both replays execute actual finite service")
	check(survivor.advance_day(next_day,80,care.benefits()).ok and replay_citizens.advance_day(next_day,80,replay_care.benefits()).ok,"Both replays execute actual resident day")
	var after:=JSON.stringify([owner.snapshot(),stock.snapshot(),survivor.snapshot(),care.snapshot()],"",true,true).sha256_text()
	var replay_hash:=JSON.stringify([replay_owner.snapshot(),replay_stock.snapshot(),replay_citizens.snapshot(),replay_care.snapshot()],"",true,true).sha256_text()
	check(after==replay_hash,"Exact deterministic four-owner replay under different work budgets")
	print("DISPENSARY_REPLAY sha256=",after)

	print("ALCHEMICAL_SUPPORTIVE_QA checks=",tested," failures=",failed," actual_leaf=",original_leaf," visits=",int(state.history.values().reduce(func(total,row):return int(total)+int(row.clinic),0))," advanced_today=",visits_saved," day=",day," state_sha256=",JSON.stringify([state,persisted],"",true,true).sha256_text())
	s.close_site_clearance();quit(1 if failed else 0)
