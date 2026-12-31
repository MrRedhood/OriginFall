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
	var r:Dictionary=a.survival.advance_day(day,0,benefit,washed,[])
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
	check(h.set_preventive_priority(true,0),"Actual preventive care preference without imposing economic distress")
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

# Generated by the exact prior committed owner, not by obsolete tax logic
# in the current runtime. Real finite legacy income tax, 56 paid shifts,
# eight active strikers and authentic historical decision provenance.
const HISTORICAL_TAX_FIXTURE="res://tests/fixtures/historical_tax_crisis_6fe72ff.json"
const HISTORICAL_TAX_SHA="7b97f0b04c874debb4d37eebde58ec92819eafdf40658f5e792a961f2a2be796"
func tax_test()->void:
	var raw:=FileAccess.get_file_as_string(HISTORICAL_TAX_FIXTURE)
	check(raw.sha256_text()==HISTORICAL_TAX_SHA,"Authentic prior committed paid strike fixture bytes")
	var old:Dictionary=JSON.parse_string(raw)
	if old.is_empty():check(false,"Historical fixture parse");return
	var a:=setup(20.0,{})
	var day:int=old.day
	check(old.writer_commit=="6fe72ff" and old.first_strike==12 and old.tax_shifts==56 and old.peak==8 and old.strikers==8,"Actual old writer evidence, not fabricated current tax")
	var ok:bool=a.stock.restore(old.stock) and a.owner.restore(old.construction) and a.survival.restore(old.survival,day,a.stock.snapshot())
	check(ok,"Exact historical finite ration receipts, construction and active strike restore")
	if not ok:return
	var careers:=Careers.new(a.world,a.owner);var safety:=Safety.new(a.world,a.stock,a.owner,a.camp);var money:=Money.new(a.world,a.owner)
	ok=safety.restore(old.safety,day,a.stock.snapshot(),a.survival) and careers.restore(old.careers,day,a.survival,null,safety) and money.restore(old.money,day,a.survival,careers,safety)
	check(ok,"Actual historical named duty/tax accounts migrate without replaying taxes")
	if not ok:return
	var audit:Dictionary=money.audit();var migrated:Dictionary=money.snapshot()
	check(money.tax_rate==0 and money.has_tax_history() and money.taxed_ids(day).is_empty() and migrated.trade_only.legacy_tax_rate==80,"Historical tax rate retired, receipts retained, no new payer returned")
	for field in ["tax_collected","public_balance","private_total","treasury","total","initial_total","purchase_spent","freight_spent"]:
		check(int(audit[field])==int(old.audit[field]),"No confiscation or new coin on retirement: "+field)
	check(audit.valid and a.survival.crisis_view().tax_strikers==8 and a.survival.validate_tax_history(money),"Historical actual active strike remains authenticated by paid accounts")
	check(not a.survival.validate_tax_history(Money.new(a.world,a.owner)),"Refuse invented historical strikes without money evidence")
	var prior:Array=a.survival.states.keys().filter(func(id):return a.survival.states[id].tax_strike)
	var cash_before:Dictionary=money.snapshot()
	check(not money.set_tax_rate(80,day) and not money.set_tax_rate(0,day) and money.snapshot()==cash_before,"No new tax commands at retired owner, even zero")
	for d in range(day+1,day+8):
		check(advance(a.owner,d,256,true),"Actual completed daily work boundary")
		var patrol:Dictionary=safety.advance_day(d,a.survival,[],"Stone Age",0,careers)
		check(patrol.ok and patrol.staff.all(func(p):return p.entity_id not in prior),"Historical prior strikers excluded until real subsequent recovery")
		check(careers.advance_day(d,a.survival,null,safety).ok and money.advance_day(d,a.survival,careers,safety).ok,"Actual named duty still operates without tax or automatic wages")
		check(money.taxed_ids(d).is_empty() and a.survival.advance_day(d,0,{},[],[]).ok,"Current daily survival receives zero tax and no payer identities")
		var current:Array=a.survival.states.keys().filter(func(id):return a.survival.states[id].tax_strike)
		check(current.is_empty() and a.survival.workforce_capacity()==30,"Existing real historical strike ends on normal tax-free day")
		check(money.audit().valid and int(money.audit().tax_collected)==int(old.audit.tax_collected) and int(money.audit().public_balance)==int(old.audit.public_balance) and money.audit().total==12000,"Legacy coins/taxes preserved; no new transfers without trade")
		prior=current
	var report:Array=a.survival.report_since(0)
	check(report.any(func(e):return str(e.key).begins_with("crisis:strike_start:")) and report.any(func(e):return str(e.key).begins_with("crisis:strike_end:")),"Prior historical strike and actual recovery remain in journal")
	check(not a.survival.report_since(day).any(func(e):return str(e.key).begins_with("crisis:strike_start:")),"No new tax crisis from current retired policy")
	var restored_money:=Money.new(a.world,a.owner)
	check(restored_money.restore(JSON.parse_string(JSON.stringify(money.snapshot(),"",true,true)),day+7,a.survival,careers,safety) and restored_money.snapshot()==money.snapshot(),"Exact next trade-only save retains old actual tax receipts")
	# Preserve explicit synthetic minor/forged tax identity adversarial test
	# against the legacy-compatible survival API, not a public command.
	var child:=setup(20.0,{"hazelnut":1000,"rainwater":1000})
	child.survival.families.people["camp-01"].age_base=6*365;child.survival.families.people["camp-01"].birth_day=-6*365
	check(advance(child.owner,1,256,true),"Synthetic minor fixture boundary")
	var before:Dictionary=child.survival.snapshot()
	check(not child.survival.advance_day(1,80,{},[],["camp-01"]).ok and child.survival.snapshot()==before,"Legacy-compatible direct API rejects minor taxpayer evidence before stock debit")
	check(child.survival.advance_day(1,0,{},[],[]).ok and not child.survival.states["camp-01"].withholding and not child.survival.states["camp-01"].tax_strike,"Minor never works or strikes")
	child.survival.states["camp-01"].death_day=1
	check(child.survival.crisis_status("camp-01").is_empty(),"No current crisis profile after death in explicit synthetic identity fixture")
	print("CRISIS_HISTORICAL_TAX_METRICS prior_strikers=",old.strikers," first=",old.first_strike," historic_paid_shifts=",old.tax_shifts," preserved_tax=",money.audit().tax_collected," conserved_coins=",money.audit().total," workforce_recovered=",a.survival.workforce_capacity())

func run()->void:
	def_data=Facilities.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	disease_test();tax_test()
	print("CITY_CRISIS_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
