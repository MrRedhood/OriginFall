extends "res://game/tests/verify_construction.gd"
const Safety=preload("res://game/scripts/city_public_safety.gd")
const SafetyBuildings=preload("res://game/scripts/city_safety_buildings.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")

func setup()->Dictionary:
	var world:=FixtureWorld.new()
	var stock=Production.new(catalog)
	var owner=make(world,stock,0,16)
	var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	var survival:=Survival.new(world,stock,owner,camp)
	var safety:=Safety.new(world,stock,owner,camp)
	check(stock.credit_external("oak_branch",200,"fixture:safety"),"Finite communal stock")
	return {"world":world,"stock":stock,"owner":owner,"camp":camp,"survival":survival,"safety":safety}

func tick(a:Dictionary,day:int,used:int,techs:Array=[],era:String="Stone Age")->Dictionary:
	check(advance(a.owner,day,128,true),"Actual completed stock boundary "+str(day))
	var result:Dictionary=a.safety.advance_day(day,a.survival,techs,era,used)
	check(result.ok,"Safety step "+str(day))
	return result

# Reference the former root save-proof implementation exactly, including
# its full snapshot and intermediate historical duty projection.
func _legacy_research_proof(safety,purchased:Dictionary)->bool:
	var safety_save:Dictionary=safety.snapshot()
	var staff_checks:Array=[]
	for id in safety_save.last_duty:staff_checks.append({"role":safety_save.last_duty[id].role,"day":safety_save.last_duty[id].day})
	for key in ["cases","prevented"]:
		for incident in safety_save[key].values():
			for duty in incident.staff:staff_checks.append({"role":duty.role,"day":incident.day})
			for duty in incident.get("recovery_staff",[]):staff_checks.append({"role":duty.role,"day":incident.recovered_day})
	for duty in staff_checks:
		if duty.role=="guard":continue
		var family:="safety_watch" if duty.role=="watch" else "safety_police"
		if not purchased.has(family) or int(purchased[family])>int(duty.day):return false
	return true

func _current_research_proof(safety,purchased:Dictionary)->bool:
	return safety.validate_research(purchased) if safety.has_method("validate_research") else _legacy_research_proof(safety,purchased)

# Declared synthetic historical evidence fixture, NOT a multi-century
# gameplay simulation. Rows follow actual deterministic dice and actual
# built/eligible named stations; every theft uses real stock escrow at the
# recorded hour and the entire fabricated scenario must pass Safety.restore.
func _recovery_only_research_fixture(a:Dictionary)->void:
	# Guards may witness an earlier theft without research, but specialized
	# recovery officers need entitlement on recovery day, not theft day.
	var ledger=Production.new(catalog)
	var safety:=Safety.new(a.world,ledger,a.owner,a.camp)
	var full:Array=a.safety.staff_assignments()
	var guards:Array=full.filter(func(row):return row.role=="guard")
	check(ledger.credit_external("oak_branch",10,"fixture:recovery-only-material") and guards.size()==2,"Actual guard-only incident fixture")
	var day:=Safety.INTERVAL*2
	while safety._roll(day,"incident")>=safety._risk(guards):day+=Safety.INTERVAL
	while ledger.clock<day*24:ledger.advance_budget(day*24,10000)
	check(ledger.reserve_inputs({"oak_branch":1},safety._receipt(day)),"Actual recovery-only theft receipt")
	var rd:=day+1
	while safety._roll(rd,"recover:"+str(day))>=safety._recovery(full):rd+=1
	while ledger.clock<rd*24:ledger.advance_budget(rd*24,10000)
	check(ledger.release_reservation(safety._receipt(day)),"Actual recovery specialist releases theft escrow")
	var raw:Dictionary={"schema":Safety.SCHEMA,"start_day":0,"last_day":rd,"staff":[],"last_duty":{},"cases":{str(day):{"day":day,"resource":"oak_branch","units":1,"staff":guards,"recovered_day":rd,"recovery_staff":full}},"prevented":{}}
	check(safety.restore(raw,rd,ledger.snapshot(),a.survival),"Fully validated historical guard theft and specialist recovery")
	var ok:={"safety_watch":rd,"safety_police":rd}
	var late:={"safety_watch":rd,"safety_police":rd+1}
	check(_current_research_proof(safety,ok) and not _current_research_proof(safety,late) and not _current_research_proof(safety,{}),"Recovery-only research required exactly on recovery date")
	check(_current_research_proof(safety,ok)==_legacy_research_proof(safety,ok) and _current_research_proof(safety,late)==_legacy_research_proof(safety,late),"Recovery-only old/new proof exact")

func _large_research_proof_benchmark(a:Dictionary)->void:
	var ledger=Production.new(catalog)
	check(ledger.restore(a.stock.snapshot()),"Real built safety ledger copied")
	var safety:=Safety.new(a.world,ledger,a.owner,a.camp)
	var base:Dictionary=a.safety.snapshot()
	# Begin from an actual early state and preserve its existing cases.
	var staff:Array=base.staff
	check(staff.size()==8,"Actual watch/police/guard staff witnesses")
	if staff.size()!=8:return
	var history:Dictionary=base.duplicate(true)
	var day:int=int(base.last_day)
	var added_cases:=0;var added_prevented:=0;var recovered:=0
	check(ledger.credit_external("oak_branch",10000,"fixture:historical-safety-material"),"Finite fixture communal resources")
	while added_cases+added_prevented<5000:
		day+=1
		if day%Safety.INTERVAL!=0:continue
		var roll:=safety._roll(day,"incident")
		if roll>=Safety.BASE_RISK:continue
		if roll<safety._risk(staff):
			while ledger.clock<day*24:
				if int(ledger.advance_budget(day*24,10000).work)<1:
					check(false,"Actual historical stock clock progressed");return
			var units:=1+safety._roll(day,"units")%3
			if not ledger.reserve_inputs({"oak_branch":units},safety._receipt(day)):
				check(false,"Actual historical theft escrow");return
			var row:Dictionary={"day":day,"resource":"oak_branch","units":units,"staff":staff.duplicate(true),"recovered_day":-1,"recovery_staff":[]}
			var rd:=day+1
			while rd<day+Safety.INTERVAL and safety._roll(rd,"recover:"+str(day))>=safety._recovery(staff):rd+=1
			if rd<day+Safety.INTERVAL:
				while ledger.clock<rd*24:
					if int(ledger.advance_budget(rd*24,10000).work)<1:
						check(false,"Actual recovery stock clock progressed");return
				if not ledger.release_reservation(safety._receipt(day)):
					check(false,"Actual historical theft recovery");return
				row.recovered_day=rd;row.recovery_staff=staff.duplicate(true);recovered+=1
			history.cases[str(day)]=row;added_cases+=1
		else:
			history.prevented[str(day)]={"day":day,"resource":"oak_branch","staff":staff.duplicate(true)};added_prevented+=1
	day+=Safety.INTERVAL
	history.last_day=day
	for person in staff:history.last_duty[person.entity_id]={"day":day,"profession":person.profession,"role":person.role,"station":person.station}
	check(added_cases>0 and recovered>0 and added_prevented>0 and ledger.audit().valid,"Large history includes actual deterministic prevented, reserved, and recovered incidents")
	check(safety.restore(history,day,ledger.snapshot(),a.survival),"All synthetic historical staff, rolls, identities and stock receipts pass full restore")
	var before:Dictionary=safety.snapshot()
	var accepted:={"safety_watch":0,"safety_police":0}
	check(_current_research_proof(safety,accepted),"All historical duties entitled")
	for purchased in [{},{"safety_watch":0},{"safety_watch":0,"safety_police":day},{"safety_watch":day,"safety_police":0},accepted]:
		check(_current_research_proof(safety,purchased)==_legacy_research_proof(safety,purchased),"Exact research missing/date proof equivalent")
	var old:Array[int]=[];var new:Array[int]=[]
	var initial_static:=OS.get_static_memory_usage()
	for i in 9:
		for kind in ([0,1] if i%2==0 else [1,0]):
			var start:=Time.get_ticks_usec()
			var valid:bool
			if kind==0:
				valid=_legacy_research_proof(safety,accepted);old.append(Time.get_ticks_usec()-start)
			else:
				valid=_current_research_proof(safety,accepted);new.append(Time.get_ticks_usec()-start)
			check(valid,"Exact accepted historical entitlement proof")
	old.sort();new.sort()
	print("SAFETY_RESEARCH_PROOF_BENCHMARK cases=",history.cases.size()," prevented=",history.prevented.size()," recovered_added=",recovered," last_day=",day," pairs=",old.size()," legacy_median_us=",old[4]," current_median_us=",new[4]," static_before_bytes=",initial_static," global_static_peak_bytes=",OS.get_static_memory_peak_usage()," owner_sha256=",JSON.stringify(before,"",true,true).sha256_text())
	check(safety.snapshot()==before and ledger.audit().valid,"Read-only proof leaves full history and receipt stock unchanged")

# Legacy journal/HUD queries exactly as previously implemented, inspecting
# the actual owner read-only rather than introducing snapshot copy overhead.
func _legacy_report(safety,day:int)->Array:
	var events:Array=[]
	for c in safety._cases.values():
		var name:=str(safety._stock.catalog.resource(str(c.resource)).get("name",c.resource))
		if int(c.day)>day:events.append({"key":"theft:"+str(c.day),"day":c.day,"kind":"event","text":"Theft reported: %d %s missing from communal stock."%[c.units,name]})
		if int(c.recovered_day)>day and int(c.recovered_day)>0:events.append({"key":"recovery:"+str(c.day),"day":c.recovered_day,"kind":"event","text":"%s (%s) led recovery of %d %s to communal stock."%[c.recovery_staff[0].name,c.recovery_staff[0].profession,c.units,name]})
	for c in safety._prevented.values():
		if int(c.day)>day:events.append({"key":"prevented:"+str(c.day),"day":c.day,"kind":"event","text":"%s (%s) led a patrol that deterred a theft attempt; no communal stock lost."%[c.staff[0].name,c.staff[0].profession]})
	events.sort_custom(func(a,b):return int(a.day)<int(b.day) if int(a.day)!=int(b.day) else str(a.key)<str(b.key))
	return events

func _legacy_view(safety)->Dictionary:
	var missing:Dictionary={};var recovered:=0;var counts:={"guard":0,"watch":0,"police":0}
	for p in safety._staff:counts[p.role]+=1
	for c in safety._cases.values():
		if int(c.recovered_day)>0:recovered+=1
		else:missing[c.resource]=int(missing.get(c.resource,0))+int(c.units)
	return {"ok":true,"day":safety.last_day,"staff":safety._staff.duplicate(true),"guard_count":counts.guard,"watch_count":counts.watch,"police_count":counts.police,"risk_permille":safety._risk(safety._staff),"thefts":safety._cases.size(),"prevented":safety._prevented.size(),"recovered":recovered,"missing_stock":missing,"incidents":_legacy_report(safety,maxi(safety.start_day,safety.last_day-30))}

# Real escrow backing for deliberately synthetic serialized incident history;
# no multi-century ordinary full-city simulation is claimed. After the old
# history passes full owner validation, advance 30 ordinary safety days
# through the actual construction/production boundaries.
func _resource_order_fixture()->void:
	var a:=setup();var ledger=a.stock;var safety=a.safety
	check(ledger.credit_external("river_pebble",100,"fixture:missing-stock-order"),"Finite second material for HUD ordering")
	var raw:Dictionary={"schema":Safety.SCHEMA,"start_day":0,"last_day":0,"staff":[],"last_duty":{},"cases":{},"prevented":{}}
	var day:=0
	for res in ["oak_branch","river_pebble","oak_branch"]:
		day+=Safety.INTERVAL
		while safety._roll(day,"incident")>=Safety.BASE_RISK:day+=Safety.INTERVAL
		while ledger.clock<day*24:ledger.advance_budget(day*24,10000)
		check(ledger.reserve_inputs({res:1},safety._receipt(day)),"Actual mixed-material missing-stock receipt")
		raw.cases[str(day)]={"day":day,"resource":res,"units":1,"staff":[],"recovered_day":-1,"recovery_staff":[]}
	var first:String=raw.cases.keys()[0]
	var recovery_day:=day+1
	while safety._roll(recovery_day,"recover:"+first)>=140:recovery_day+=1
	raw.last_day=recovery_day-1
	while ledger.clock<int(raw.last_day)*24:ledger.advance_budget(int(raw.last_day)*24,10000)
	var owner=Construction.new()
	check(owner.configure(a.world,ledger,def_data,int(raw.last_day),16),"Actual synchronized mixed-material owner")
	owner.assign_camp(a.camp.point)
	var survival:=Survival.new(a.world,ledger,owner,a.camp)
	safety=Safety.new(a.world,ledger,owner,a.camp)
	check(safety.restore(raw,int(raw.last_day),ledger.snapshot(),survival),"Actual mixed-material history validates")
	check(safety.view().missing_stock.keys()==["oak_branch","river_pebble"],"Initial HUD order follows first unresolved occurrence")
	check(advance(owner,recovery_day,128,true) and safety.advance_day(recovery_day,survival,[],"Stone Age",0).ok,"Actual oldest open recovery boundary")
	check(safety.view().missing_stock.keys()==["river_pebble","oak_branch"] and safety.view()==_legacy_view(safety),"Recovering earliest material preserves exact changed HUD key order")
	check(ledger.audit().valid,"Mixed-material recovery conserves stock")

func _day_index_benchmark()->void:
	var a:=setup()
	var ledger=a.stock;var safety=a.safety
	check(ledger.credit_external("oak_branch",20000,"fixture:day-index-stock"),"Finite synthetic material for historical theft escrow")
	var raw:Dictionary={"schema":Safety.SCHEMA,"start_day":0,"last_day":0,"staff":[],"last_duty":{},"cases":{},"prevented":{}}
	var day:=0
	while raw.cases.size()<5000:
		day+=Safety.INTERVAL
		if safety._roll(day,"incident")>=Safety.BASE_RISK:continue
		while ledger.clock<day*24:
			if int(ledger.advance_budget(day*24,10000).work)<1:
				check(false,"Synthetic historical clock advanced through actual stock engine");return
		var units:int=1+safety._roll(day,"units")%3
		if not ledger.reserve_inputs({"oak_branch":units},safety._receipt(day)):
			check(false,"Actual dated held theft receipt");return
		raw.cases[str(day)]={"day":day,"resource":"oak_branch","units":units,"staff":[],"recovered_day":-1,"recovery_staff":[]}
	raw.last_day=day
	var owner=Construction.new()
	check(owner.configure(a.world,ledger,def_data,day,16),"Actual late-calendar construction owner with synchronized stock")
	owner.assign_camp(a.camp.point)
	var survival:=Survival.new(a.world,ledger,owner,a.camp)
	safety=Safety.new(a.world,ledger,owner,a.camp)
	check(safety.restore(raw,day,ledger.snapshot(),survival) and ledger.audit().valid,"All 5000 historical incidents and real escrow validate")
	var before:Dictionary=safety.snapshot()
	var unrecovered:Array=before.cases.keys()
	unrecovered.sort_custom(func(x,y):return int(x)<int(y))
	var duration:Array[int]=[]
	for next_day in range(day+1,day+31):
		check(advance(owner,next_day,128,true),"Actual next stock/day boundary")
		var started:=Time.get_ticks_usec()
		var result:Dictionary=safety.advance_day(next_day,survival,[],"Stone Age",0)
		duration.append(Time.get_ticks_usec()-started)
		check(result.ok and result.events==_legacy_report(safety,next_day-1),"Daily events match legacy chronological journal")
	var view:Dictionary=safety.view()
	check(view.recovered>0 and view==_legacy_view(safety) and ledger.audit().valid,"Named recovery changes actual held stock and exact HUD")
	check(ledger.available("oak_branch")+int(view.missing_stock.get("oak_branch",0))==20200,"Exact held/missing stock conserved")
	for i in range(view.recovered):
		check(int(safety._cases[unrecovered[i]].recovered_day)>day,"Oldest-open incident recovered first")
	for since in [0,day-1,day+1,safety.last_day-64,safety.last_day-30,safety.last_day-1,safety.last_day,safety.last_day+1]:
		check(safety.report_since(since)==_legacy_report(safety,since),"Exact recent/full/empty history query "+str(since))
	var old:Array[int]=[];var current:Array[int]=[]
	for i in 15:
		var first:int=safety.last_day-30
		for method in ([0,1] if i%2==0 else [1,0]):
			var started:=Time.get_ticks_usec()
			var result:Dictionary
			if method==0:
				result=_legacy_view(safety);old.append(Time.get_ticks_usec()-started)
			else:
				result=safety.view();current.append(Time.get_ticks_usec()-started)
			check(result==view and result.incidents==_legacy_report(safety,first),"Exact paired HUD incident/history projection")
	duration.sort();old.sort();current.sort()
	var state:Dictionary=safety.snapshot()
	var stock_save:Dictionary=ledger.snapshot()
	print("SAFETY_DAY_INDEX_BENCHMARK histories=",state.cases.size()+state.prevented.size()," recovered=",view.recovered," days=30 day_median_us=",duration[15]," legacy_view_median_us=",old[7]," current_view_median_us=",current[7]," owner_sha256=",JSON.stringify(state,"",true,true).sha256_text()," stock_sha256=",JSON.stringify(stock_save,"",true,true).sha256_text()," view_sha256=",JSON.stringify(view,"",true,true).sha256_text())
	var peer:=Safety.new(a.world,ledger,owner,a.camp)
	check(peer.restore(state,safety.last_day,stock_save,survival) and peer.view()==view and peer.report_since(0)==safety.report_since(0),"Validated restore rebuilds exact chronological views")
	var malformed:Dictionary=state.duplicate(true);malformed.cases[unrecovered[0]].units=17
	check(not peer.restore(malformed,safety.last_day,stock_save,survival) and peer.snapshot()==state and peer.view()==view,"Rejected malformed replacement leaves derived views and authority unchanged")

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=SafetyBuildings.expand(def_data)
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	var a:=setup();var b:=setup()
	check(not a.safety.advance_day(1,a.survival,[],"Stone Age").ok,"Reject premature day")
	check(a.safety.staff_plan([],"Stone Age",a.survival.workforce_residents(),29).size()==1,"Actual residual workforce permits only one guard")
	check(a.safety.staff_plan([],"Stone Age",a.survival.workforce_residents(),30).is_empty(),"Exhausted shared workforce permits no guards")
	var staff:Array=a.safety.staff_plan([],"Stone Age",a.survival.workforce_residents(),3)
	check(staff.size()==2 and staff[0].entity_id=="camp-04" and staff[1].entity_id=="camp-05","Disjoint deterministic staff after three occupied slots")
	for d in range(1,71):
		tick(a,d,30);tick(b,d,0)
	check(a.safety.view().thefts>0,"Unstaffed settlement actual theft")
	check(a.safety.view().thefts>=b.safety.view().thefts,"Guards reduce deterministic theft attempts")
	check(b.safety.view().guard_count==2 and b.safety.view().risk_permille==280,"Two real starter guards lower risk")
	check(b.safety.last_profession("camp-01")=="Guard","Actual last duty")
	check(a.stock.available("oak_branch")+int(a.safety.view().missing_stock.get("oak_branch",0))==200,"Actual theft stock reservation balances")
	check(b.stock.available("oak_branch")+int(b.safety.view().missing_stock.get("oak_branch",0))==200,"Recoveries return exact finite stock")
	check(a.stock.audit().valid and b.stock.audit().valid,"Production conservation audit")
	check(not a.safety.report_since(0).is_empty(),"Actual incident journal")
	var raw:Dictionary=JSON.parse_string(JSON.stringify(a.safety.snapshot()))
	var stock_raw:Dictionary=JSON.parse_string(JSON.stringify(a.stock.snapshot()))
	var loaded:=Safety.new(a.world,a.stock,a.owner,a.camp)
	check(loaded.restore(raw,70,stock_raw,a.survival),"JSON roundtrip with actual receipts")
	check(JSON.stringify(loaded.snapshot(),"",true)==JSON.stringify(a.safety.snapshot(),"",true),"Exact persistent safety state")
	check(not loaded.restore({},70,stock_raw,a.survival),"Cannot silently migrate away actual theft receipts")
	var bad:Dictionary=raw.duplicate(true)
	var key:String=bad.cases.keys()[0]
	bad.cases[key].units=17
	check(not loaded.restore(bad,70,stock_raw,a.survival),"Reject invented unit count")

	var numeric:Dictionary=raw.duplicate(true)
	numeric.cases[int(key)]=numeric.cases[key];numeric.cases.erase(key)
	check(loaded.restore(numeric,70,stock_raw,a.survival),"Previously accepted direct non-JSON numeric case key retains compatibility")
	check(loaded.report_since(69)==_legacy_report(loaded,69) and loaded.report_since(0)==_legacy_report(loaded,0) and loaded.view()==_legacy_view(loaded),"Noncanonical direct key uses exact historical views")
	check(loaded.restore(raw,70,stock_raw,a.survival) and loaded.view()==_legacy_view(loaded),"Canonical old save rebuilds exact indexes")
	var corrupted:Dictionary=stock_raw.duplicate(true);corrupted.reservations["safety:763:2"]={"status":"reserved","requirements":{"oak_branch":1},"hour":48}
	check(not loaded.restore(raw,70,corrupted,a.survival),"Reject orphan safety reservation")
	var before:int=a.stock.available("oak_branch")
	check(a.safety.advance_day(70,a.survival,[],"Stone Age",0).ok and a.stock.available("oak_branch")==before,"Repeated day does not duplicate work")
	for d in range(71,141):tick(a,d,0)
	check(a.safety.view().recovered>0,"Staff recover actual missing stock")
	check(a.stock.available("oak_branch")+int(a.safety.view().missing_stock.get("oak_branch",0))==200,"Recovery precise conservation")
	check(a.safety.report_since(70).any(func(e):return str(e.key).begins_with("recovery:") and "Arun (Guard)" in e.text),"Named real guard recovery report")
	var new_raw:Dictionary=JSON.parse_string(JSON.stringify(a.safety.snapshot()))
	check(loaded.restore(new_raw,140,a.stock.snapshot(),a.survival),"Recovered cases restore")
	# Actual built and staffed buildings; no research bypass.
	var c:=setup();var specs:=["BLD-000036","BLD-920010"]
	var techs:=["stone_tools","wood.basic","masonry","research.safety_watch","research.safety_police"]
	for i in specs.size():
		var id:String=specs[i];var definition:Dictionary=c.owner.definition(id)
		check(not definition.is_empty(),"Real safety construction definition "+id)
		add_materials(c.stock,definition,id)
		var place:Dictionary=c.owner.place(id,0,float(70+60*i)/c.world.radius,0,techs,false,"Classical")
		check(place.ok,"Actually place "+id+" "+str(place))
		if place.ok:check(c.owner.set_crew(place.instance.id,6).ok,"Actual work crew for "+id)
	for d in range(1,10):tick(c,d,0,techs,"Classical")
	var v:Dictionary=c.safety.view()
	check(v.watch_count==2 and v.police_count==4 and v.risk_permille==25,"Completed staffed watch and police materially reduce risk")
	check(c.safety.staff_plan([],"Classical",c.survival.workforce_residents()).size()==2,"Completed buildings without research do not recruit specialists")
	check(c.safety.staff_plan(techs,"Stone Age",c.survival.workforce_residents()).size()==2,"Era gate preserved")
	check(_current_research_proof(a.safety,{}),"Guard-only history never requires research")
	_recovery_only_research_fixture(c)
	_large_research_proof_benchmark(c)
	_resource_order_fixture()
	_day_index_benchmark()
	for p in c.survival.states.values():p.death_day=9
	check(c.safety.staff_plan(techs,"Classical",c.survival.workforce_residents()).is_empty(),"Dead citizens not staffed")
	print("CITY_PUBLIC_SAFETY_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
