extends "res://game/tests/verify_city_blueprint_planning.gd"
const Targeted=preload("res://game/scripts/city_targeted_care.gd")
const Civic=preload("res://game/scripts/city_civic_services.gd")
class ModernSession extends Session:
	func current_era()->String:return "Modern"

func run()->void:
	var w:=FlatWorld.new();check(w.configure_virtual(20270102),"Controlled city")
	var s:=ModernSession.new();check(s.configure(w),"Real session")
	if not s.ready:quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(camp[0],camp[1]),"Actual settlement")
	s.camp.rank=8;s.research.earned=1000
	var ordinary_ids:Array=Targeted.IDS.filter(func(id):return id not in Targeted.TRAUMA_IDS)
	var supplies:Dictionary={"hazelnut":20000,"rainwater":20000,"plantain_leaf":1000,"linen_cloth":1000}
	for id in ordinary_ids:
		var d:Dictionary=s.construction.definition(id)
		var spec:=Targeted.spec(id)
		check(Targeted.matches(d),"Exact retained identity and paid shell "+id+" "+str(d.name)+" "+str(spec.name))
		check(Classifier.building(d,s.catalog,s.construction).effects==["staffed_targeted_supportive_care"],"Genuine targeted service classification")
		check(_fixture_buy(s.research,str(s.research.gates[id]),8) and _fixture_buy(s.research,spec.gate,8),"Ordered original and medicine research")
		for stage in d.stages:
			for res in stage.materials:supplies[res]=int(supplies.get(res,0))+int(stage.materials[res])
	for res in supplies:check(s.production.credit_external(res,int(supplies[res]),"fixture:targeted-care:"+str(res)),"Explicit finite fixture supply")
	var sites:Array=[]
	for i in ordinary_ids.size():
		var p:=place(s,ordinary_ids[i],750022+(i%4)*24,750022+floori(float(i)/4)*24)
		check(p.ok,"Paid actual site "+str(ordinary_ids[i])+" "+str(p.get("blockers",p.get("reason",""))))
		if not p.ok:continue
		sites.append(p.instance)
		check(s.command({"api":1,"action":"set_crew","instance_id":p.instance.id,"workers":0},0).ok,"Actual work initially unassigned")
	if sites.size()!=ordinary_ids.size():quit(1);return
	var day:=0
	while day<120:
		var unfinished:Array=[]
		for site in sites:
			if not s.construction.is_operational(site.id):unfinished.append(site)
		if unfinished.is_empty():break
		for site in unfinished.slice(0,3):
			check(s.command({"api":1,"action":"set_crew","instance_id":site.id,"workers":4},day).ok,"Actual construction labor")
		day+=1
		if not _advance(s,day):check(false,"Advance day");quit(1);return
	for site in sites:
		check(s.construction.is_operational(site.id),"Completed paid specialty "+site.definition_id)
		for stage in s.construction.definition(site.definition_id).stages.size():
			check(s.production.reservation(s.construction._stage_receipt(site.id,stage)).get("status")=="consumed","Actual build material receipt")
	# The fixture deliberately populates the cohort registry, not a claim
	# that the founding session organically achieved a pregnancy or birth.
	var f=s.survival.families
	var birth:Dictionary=f._write_birth("camp-11",{"father_id":"camp-01","conception_day":day-275},day-1)
	s.survival.states[birth.entity_id]=Survival._initial_state()
	f.gestations["camp-12"]={"father_id":"camp-02","conception_day":day,"due_day":day+274,"mother_willing":true,"father_willing":true}
	var visited:Dictionary={}
	for site in sites:
		# QA-only condition toggle isolates each already-paid site; no
		# player repair shortcut or new medical behavior is installed.
		for other in sites:s.construction._records[other.id].condition=10000 if other.id==site.id else 0
		var spec:=Targeted.spec(site.definition_id)
		for id in s.survival.states:
			if s.survival.states[id].death_day>=0:continue
			s.survival.states[id].wellbeing=60
			s.survival.states[id].cold=0
			s.survival.states[id].heat=0
		if spec.cohort=="urgent":
			# The test uses existing real counters, not fictional injury.
			for resident in s.survival.states:
				if s.survival.states[resident].death_day>=0:continue
				for field in Survival.DANGER_THRESHOLDS:s.survival.states[resident][field]=0
			var field:String=["hunger","thirst","cold"][Targeted.EMERGENCY_IDS.find(str(site.definition_id))]
			s.survival.states["camp-14"][field]=int(Survival.DANGER_THRESHOLDS[field])
			s.survival.states["camp-15"][field]=int(Survival.DANGER_THRESHOLDS[field])-1
			check(s.survival.urgent_danger("camp-14") and not s.survival.urgent_danger("camp-15"),"Exact danger boundary, merely low wellbeing or subthreshold need not eligible")
		s.survival.states["camp-13"].illness_days=3
		s.survival.states["camp-13"].sanitation_exposure=8
		var eligible:Dictionary={}
		var ctx:=Targeted.context(s.survival,day+1)
		for p in s.survival.living_residents():
			if Targeted.eligible(spec,p,s.survival,day+1,ctx):eligible[p.entity_id]=true
		check(not eligible.is_empty(),"Actual eligible cohort "+str(spec.cohort))
		var herb:int=s.production.available("plantain_leaf")
		var linen:int=s.production.available("linen_cloth")
		day+=1
		check(_advance(s,day),"Actual owner integration and survival workday")
		var view:Dictionary=s.civic.view()
		var visits:Array=view.visits.filter(func(v):return v.definition_id==site.definition_id)
		check(visits.size()>0 and visits.size()<=int(spec.seats),"Finite paid cohort visits "+site.definition_id)
		for v in visits:
			check(eligible.has(v.entity_id) and v.station==site.id and s.civic.benefits().get(v.entity_id)==spec.relief,"Exact eligible recipient and real supportive benefit")
		check(s.production.available("plantain_leaf")==herb-visits.size() and s.production.available("linen_cloth")==linen-(visits.size() if spec.tier=="hospital" else 0),"Finite owned supplies debit")
		if not visits.is_empty():visited[site.definition_id]=true
		var snap:Dictionary=s.civic.snapshot()
		var copy:=Civic.new(w,s.production,s.construction)
		check(copy.restore(JSON.parse_string(JSON.stringify(snap)),day,s.survival,s.production.snapshot()),"Typed owner save/restore")
		check(copy.validate_dispensary_research(s.research.purchased),"Exact paid-site history and research proof")
		var invalid:Dictionary=s.research.purchased.duplicate(true);invalid.erase(spec.gate)
		check(not copy.validate_dispensary_research(invalid),"Missing medicine gate cannot validate specialty receipts")
		var forged:Dictionary=snap.duplicate(true)
		if forged.history.get(str(day),{}).has("targeted"):
			forged.history[str(day)].targeted[site.definition_id]+=1
			check(not Civic.new(w,s.production,s.construction).restore(forged,day,s.survival,s.production.snapshot()),"Tampered specialty count rejected")
		check(s.production.audit().valid,"Real supply ledger valid")
	check(visited.size()==ordinary_ids.size(),"Every exact medical site served intended cohort")
	print("CITY_TARGETED_CARE_QA checks=",checks," failures=",failures," served_sites=",visited.size()," day=",day)
	s.close_site_clearance();quit(1 if failures else 0)
