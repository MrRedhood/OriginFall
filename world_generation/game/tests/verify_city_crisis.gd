extends "res://game/tests/verify_city_citizen_survival.gd"
const Hygiene=preload("res://game/scripts/city_hygiene_care.gd")
const Facilities=preload("res://game/scripts/city_hygiene_catalog.gd")
const Careers=preload("res://game/scripts/city_citizen_careers.gd")
const Safety=preload("res://game/scripts/city_public_safety.gd")
const Money=preload("res://game/scripts/city_citizen_money.gd")
const WASH_TECHS:=["masonry","research.family_5_civic"]

func disease_step(a:Dictionary,day:int,h=null)->Dictionary:
	if not advance(a.owner,day,256,true):check(false,"Completed disease stock boundary");return {}
	var washed:Array=[];var benefit:Dictionary={}
	if h!=null:
		var before:int=a.stock.available("rainwater")
		var v:Dictionary=h.advance_day(day,a.survival,WASH_TECHS,"Medieval")
		check(v.ok,"Actual sanitation service day")
		washed=h.washed_ids();benefit=h.benefits()
		check(before-int(a.stock.available("rainwater"))==washed.size()*2,"Only finite paid wash visits supply sanitation coverage")
	var before:Dictionary={}
	for id in washed:before[id]=a.survival.states[id].sanitation_exposure
	var r:Dictionary=a.survival.advance_day(day,40,benefit,washed,[])
	check(r.ok and r.food==30 and r.water==30 and r.living==30,"Actual food/water and population conserved through nonfatal illness")
	for id in washed:check(int(a.survival.states[id].sanitation_exposure)==maxi(0,int(before[id])-2),"Actual paid wash reduced named resident exposure")
	return r

func disease_test()->void:
	var exposed:=setup(20.0,{"hazelnut":4000,"rainwater":4000})
	var replay:=setup(20.0,{"hazelnut":4000,"rainwater":4000})
	var protected:=setup(20.0,{"hazelnut":4000,"spring_water":4000})
	var served:=setup(20.0,{"hazelnut":4000,"rainwater":4000})
	var d:Dictionary=served.owner.definition(Facilities.BATH)
	add_materials(served.stock,d,"crisis-bath",20)
	var pos:Array=served.world.geodesic(0,0,40,0)
	var bath:Dictionary=served.owner.place(Facilities.BATH,pos[0],pos[1],0,WASH_TECHS,false,d.era)
	check(bath.ok and served.owner.set_crew(bath.instance.id,2).ok,"Actual owned sanitation facility, not a counter")
	if not bath.ok:return
	var h:=Hygiene.new(served.world,served.stock,served.owner,served.camp)
	var day:=0;var max_ill:=0;var total_ill:=0;var total_served_ill:=0;var actual_washes:=0;var restored_at:=-1
	while day<35:
		day+=1
		var a:=disease_step(exposed,day);var b:=disease_step(replay,day);var clean:=disease_step(protected,day);var wash:=disease_step(served,day,h)
		if a.is_empty() or b.is_empty() or clean.is_empty() or wash.is_empty():return
		var v:Dictionary=exposed.survival.crisis_view();var cv:Dictionary=protected.survival.crisis_view();var sv:Dictionary=served.survival.crisis_view()
		max_ill=maxi(max_ill,int(v.ill));total_ill+=int(v.ill);total_served_ill+=int(sv.ill);actual_washes+=h.washed_ids().size()
		check(cv.ill==0 and cv.exposed==0,"Protected-source rations do not create sanitation illness")
		if day<Survival.EXPOSURE_ONSET:check(v.ill==0,"No instant illness from isolated unsafe ration")
		check(v.ill_adults==30-exposed.survival.workforce_capacity(),"Actual autonomous labor capacity declines with illness")
		check(exposed.survival.snapshot()==replay.survival.snapshot(),"Deterministic exact daily crisis state")
		if restored_at<0 and int(v.ill)>0:
			var ill_ids:Array=exposed.survival.states.keys().filter(func(id):return int(exposed.survival.states[id].illness_days)>0)
			var status:Dictionary=exposed.survival.crisis_status(str(ill_ids[0]))
			check(status.illness_days>0 and status.size()==3 and exposed.survival.crisis_status("unknown").is_empty(),"Exact optional living crisis profile, no fabricated identity")
			var saved:Dictionary=exposed.survival.snapshot();var loaded:=Survival.new(exposed.world,exposed.stock,exposed.owner,exposed.camp)
			check(loaded.restore(JSON.parse_string(JSON.stringify(saved)),day,exposed.stock.snapshot()) and loaded.snapshot()==saved,"Active illness and exposure exact save/load")
			var bad:Dictionary=saved.duplicate(true);bad.states["camp-01"].illness_days=Survival.ILLNESS_MAX_DAYS+1
			check(not loaded.restore(bad,day,exposed.stock.snapshot()) and loaded.snapshot()==saved,"Out-of-range illness rejected atomically")
			exposed.survival=loaded;restored_at=day
	check(max_ill>0 and restored_at>=Survival.EXPOSURE_ONSET,"Sustained service gap produces genuine deterministic outbreak")
	check(actual_washes>0 and h.expected_reservation_ids().size()>0 and served.stock.audit().valid,"Actual completed bath visits had finite owned supplies")
	check(total_served_ill<total_ill,"Actual paid sanitation visits reduce cumulative illness burden")
	var crisis_events:Array=exposed.survival.report_since(0)
	check(crisis_events.any(func(e):return str(e.key).begins_with("crisis:illness_start:")) and crisis_events.all(func(e):return str(e.text).length()<=512),"Actual bounded disease reports, no fabricated names")
	# Switch both deterministic trajectories to actual protected supply; no
	# manual cure, no stock reset, no dependence on wall-clock time.
	for a in [exposed,replay]:check(a.stock.credit_external("spring_water",1000,"crisis:recovery:protected"),"Actual protected supply introduced")
	for i in range(1,9):
		day+=1;disease_step(exposed,day);disease_step(replay,day)
		check(exposed.survival.snapshot()==replay.survival.snapshot(),"Exact post-load recovery replay")
	check(exposed.survival.crisis_view().ill==0 and exposed.survival.crisis_view().exposed==0 and exposed.survival.workforce_capacity()==30,"Protected water restores workforce naturally")
	check(exposed.survival.report_since(0).any(func(e):return str(e.key).begins_with("crisis:illness_end:")),"Actual recovery journal")
	check(exposed.stock.audit().valid and exposed.survival.total_water==day*30 and exposed.survival.total_food==day*30,"All crisis rations conserved exactly")
	# Old schema 2 had no clinical/strike state. Migrate only its actual
	# previous fields; no new historic event or illness may be invented.
	var legacy:Dictionary=protected.survival.snapshot();legacy.schema=2
	for st in legacy.states.values():
		for field in Survival.CRISIS_FIELDS:st.erase(field)
	var older:=Survival.new(protected.world,protected.stock,protected.owner,protected.camp)
	check(older.restore(legacy,35,protected.stock.snapshot()) and older.snapshot()==protected.survival.snapshot(),"Lossless real schema 2 migration")
	var invalid:Dictionary=protected.survival.snapshot();invalid.states["camp-01"].sanitation_exposure=7
	check(not older.restore(invalid,35,protected.stock.snapshot()),"Cannot invent exposure without any consumed vulnerable water")
	print("CRISIS_DISEASE_METRICS max_ill=",max_ill," illness_person_days=",total_ill," served_person_days=",total_served_ill," wash_visits=",actual_washes," restored_day=",restored_at," recovery_day=",day," digest=",JSON.stringify(exposed.survival.snapshot(),"",true,true).sha256_text())

func tax_test()->void:
	var a:=setup(20.0,{"hazelnut":4000,"spring_water":4000})
	var careers:=Careers.new(a.world,a.owner);var safety:=Safety.new(a.world,a.stock,a.owner,a.camp);var money:=Money.new(a.world,a.owner)
	check(money.initialize(a.survival) and money.sync_currency(["research.currency_cloth"],a.survival,0) and money.set_tax_rate(80,0),"Actual finite currency activation and high income taxation")
	var peak:=0;var strike_started:=-1;var tax_shifts:=0;var initial_population:int=a.survival.living_count();var prior:Array=[]
	for day in range(1,36):
		check(advance(a.owner,day,256,true),"Actual completed daily work boundary")
		var patrol:Dictionary=safety.advance_day(day,a.survival,[],"Stone Age",0,careers)
		check(patrol.ok and patrol.staff.all(func(p):return p.entity_id not in prior),"Prior strikers excluded from actual next-day guard assignments")
		check(careers.advance_day(day,a.survival,null,safety).ok and money.advance_day(day,a.survival,careers,safety).ok,"Actual career and finite wage/tax transaction")
		var payers:Array=money.taxed_ids(day);tax_shifts+=payers.size()
		check(payers.all(func(id):return money.profile(id).last_tax>0 and money.profile(id).last_income>0),"Tax owner supplies only actual positive income-tax payments")
		check(a.survival.advance_day(day,80 if day<=28 else 0,{},[],payers).ok,"Actual taxation affects citizen decisions")
		var view:Dictionary=a.survival.crisis_view();peak=maxi(peak,int(view.tax_strikers))
		var current:Array=[]
		for id in a.survival.states:
			if a.survival.states[id].tax_strike:current.append(id)
		for id in current:
			check(money.has_paid_tax(id) and a.survival.families.adult(id,day) and (id in prior or id in payers),"Only adult actual taxpayers independently begin strikes")
		check(a.survival.workforce_capacity()==initial_population-current.size() and money.audit().valid,"Real labor capacity and OriginCoin remain conserved")
		if strike_started<0 and not current.is_empty():
			check(a.survival.crisis_status(str(current[0])).tax_strike,"Actual current strike available to individual profile")
			strike_started=day
			var saved:Dictionary=a.survival.snapshot();var loaded:=Survival.new(a.world,a.stock,a.owner,a.camp)
			check(loaded.restore(saved,day,a.stock.snapshot()) and loaded.snapshot()==saved and loaded.validate_tax_history(money),"Active strike save/load verifies currency history")
			check(not loaded.validate_tax_history(Money.new(a.world,a.owner)),"Cannot restore invented currency strike without tax owner")
			a.survival=loaded
		prior=current
		if day==28:check(money.set_tax_rate(0,day),"Actual tax policy reduction effective next game day")
	check(peak>0 and strike_started>0 and tax_shifts>0,"High real paid tax causes voluntary strike, not nominal rate alone")
	check(a.survival.crisis_view().tax_strikers==0 and a.survival.workforce_capacity()==initial_population,"Tax reduction ends voluntary strike")
	var report:Array=a.survival.report_since(0)
	check(report.any(func(e):return str(e.key).begins_with("crisis:strike_start:")) and report.any(func(e):return str(e.key).begins_with("crisis:strike_end:")),"Named aggregate strike and recovery report")
	# Explicit synthetic age fixture, no saving of changed opening history.
	var child:=setup(20.0,{"hazelnut":1000,"rainwater":1000})
	child.survival.families.people["camp-01"].age_base=6*365;child.survival.families.people["camp-01"].birth_day=-6*365
	check(advance(child.owner,1,256,true),"Synthetic minor fixture boundary")
	var before:Dictionary=child.survival.snapshot()
	check(not child.survival.advance_day(1,80,{},[],["camp-01"]).ok and child.survival.snapshot()==before,"Minor tax/strike evidence rejected before any stock debit")
	check(child.survival.advance_day(1,80,{},[],[]).ok and not child.survival.states["camp-01"].withholding and not child.survival.states["camp-01"].tax_strike,"Minor never works or strikes")
	child.survival.states["camp-01"].death_day=1
	check(child.survival.crisis_status("camp-01").is_empty(),"No current crisis profile after death in explicit synthetic identity fixture")
	print("CRISIS_TAX_METRICS peak_strikers=",peak," first_strike=",strike_started," taxed_shifts=",tax_shifts," tax_collected=",money.audit().tax_collected," conserved_coins=",money.audit().total," workforce_recovered=",a.survival.workforce_capacity())

func run()->void:
	def_data=Facilities.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	disease_test();tax_test()
	print("CITY_CRISIS_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
