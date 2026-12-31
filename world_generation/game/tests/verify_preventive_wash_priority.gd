extends "res://game/tests/verify_city_crisis.gd"
const Needs=preload("res://game/scripts/world_needs_panel.gd")

func _copy(a:Dictionary,h)->Dictionary:
	var stock:=Production.new(catalog)
	if not check_restore(stock.restore(JSON.parse_string(JSON.stringify(a.stock.snapshot(),"",true,true))),"Actual finite stock restored"):return {}
	# The legacy giant-sphere fixture has a known sub-micrometre JSON
	# coordinate decimal round-trip. Clone the exact authoritative geometry
	# here; actual hygiene, survival and production still use JSON below.
	# Ordinary V2 whole-session JSON/checksummed replay is a separate test.
	var owner=make(a.world,stock,0,2);owner.assign_camp(a.camp.point)
	if not check_restore(owner.restore(a.owner.snapshot()),"Actual paid bathhouse exact owner snapshot restored"):return {}
	var survival:=Survival.new(a.world,stock,owner,a.camp);var day:int=owner.current_day()
	if not check_restore(survival.restore(JSON.parse_string(JSON.stringify(a.survival.snapshot(),"",true,true)),day,stock.snapshot()),"Actual exposure and resident state restored"):return {}
	var hygiene:=Hygiene.new(a.world,stock,owner,a.camp)
	if not check_restore(hygiene.restore(JSON.parse_string(JSON.stringify(h.snapshot(),"",true,true)),day,survival,stock.snapshot()),"Actual past hygiene receipts and policy restored"):return {}
	return {"world":a.world,"stock":stock,"owner":owner,"camp":a.camp,"survival":survival,"hygiene":hygiene}

func check_restore(ok:bool,label:String)->bool:check(ok,label);return ok

func _state(a:Dictionary,h)->Dictionary:
	return {"production":a.stock.snapshot(),"construction":a.owner.snapshot(),"survival":a.survival.snapshot(),"hygiene":h.snapshot()}

func _step(a:Dictionary,h,day:int,techs:Array,budget:int=256,occupied:Array=[],care:Array=[])->Dictionary:
	if not check_restore(advance(a.owner,day,budget,true),"Actual day construction/stock complete"):return {}
	var before:Dictionary={}
	for id in a.survival.states:before[id]=a.survival.sanitation_need(id)
	var rain:int=a.stock.available("rainwater")
	var served:Dictionary=h.advance_day(day,a.survival,techs,"Classical",occupied,care)
	if not check_restore(served.ok,"Actual named voluntary hygiene service"):return {}
	var washed:Array=h.washed_ids();var workers:Array=[]
	for row in h.staff_assignments():workers.append(row.entity_id)
	for id in washed:check(id not in occupied and id not in care and id not in workers,"Preventive visit never duplicates work, prior care or own staff")
	check(rain-a.stock.available("rainwater")==washed.size()*2,"Exact paid bath-water debit per actual visit")
	if not washed.is_empty():check(a.stock.reservation("hygiene-care:763:"+str(day)).status=="consumed","Actual finite named wash receipt")
	var result:Dictionary=a.survival.advance_day(day,0,h.benefits(),washed,[])
	if not check_restore(result.ok and result.food==30 and result.water==30 and result.living==30,"Actual daily human rations and population preserved"):return {}
	for id in washed:
		check(int(a.survival.states[id].sanitation_exposure)==maxi(0,int(before[id].exposure)-2),"Actual named paid wash reduces real exposure, no invented cure")
	return {"washed":washed,"before":before,"workers":workers}

func _total_exposure(a:Dictionary)->int:
	var n:=0
	for id in a.survival.states:n+=int(a.survival.states[id].sanitation_exposure)
	return n

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"));def_data=Facilities.expand(def_data);catalog=Catalog.new()
	# Exactly twelve days of clean spring-water, thereafter genuine raw
	# rainwater. Fixture supplies are finite, no synthetic exposed states.
	var a:=setup(20.0,{"hazelnut":3000,"spring_water":360,"rainwater":3000})
	var spec:Dictionary=a.owner.definition(Facilities.BATH);add_materials(a.stock,spec,"preventive-bath")
	var pos:Array=a.world.geodesic(0,0,40,0)
	var placed:Dictionary=a.owner.place(Facilities.BATH,pos[0],pos[1],0,WASH_TECHS,false,spec.era)
	if not check_restore(placed.ok and a.owner.set_crew(placed.instance.id,2).ok,"Actual owned bathhouse construction"):quit(1);return
	var h:=Hygiene.new(a.world,a.stock,a.owner,a.camp)
	for day in range(1,14):
		if _step(a,h,day,[]).is_empty():quit(1);return
	check(a.owner.is_operational(placed.instance.id),"Actual researched-service building completed, still locked from service in the fixture")
	check(a.survival.states.values().all(func(st):return st.wellbeing>=95 and st.sanitation_exposure==1 and st.illness_days==0),"Actual previous day raw-water exposure despite healthy wellbeing, no synthetic disease")
	var baseline:=_copy(a,h)
	if baseline.is_empty():quit(1);return
	var survey:Dictionary=h.preventive_view(a.survival,WASH_TECHS,"Classical")
	var before:Dictionary=_state(a,h)
	check(not survey.enabled and survey.exposed==30 and survey.ill==0 and survey.eligible_risk==30 and survey.wash_sites==1 and survey.paid_wash_today==0,"Read-only actual potential queue and eligible site")
	check(_state(a,h)==before,"Repeated queue reads never allocate or spend")
	var panel:=Needs.new();root.add_child(panel);var calls:Array=[]
	var dispatch:=func(value:bool)->Dictionary:
		calls.append(value)
		return {"ok":h.set_preventive_priority(value,a.owner.current_day()),"reason":"Preventive wash priority set"}
	panel.configure(Callable(),Callable(),dispatch);panel.set_touch_style(48.0,15)
	var ui:Dictionary=a.owner.settlement_needs_snapshot();ui["preventive_wash"]=survey;panel.update_view(ui)
	check(panel.wash_button!=null and panel.wash_button.custom_minimum_size.y>=48 and not panel.wash_button.disabled and "Enable" in panel.wash_button.text,"Touch policy reflects actual read-only queue")
	panel.wash_button.pressed.emit()
	check(calls==[true] and h.snapshot().schema==3 and h.snapshot().preventive_priority and a.stock.snapshot()==before.production,"Explicit opt-in only changes policy, not old stock")
	check(not h.set_preventive_priority(false,a.owner.current_day()+1),"Cannot mutate preference at future busy day")
	var prior:=_step(a,h,14,WASH_TECHS)
	var usual:=_step(baseline,baseline.hygiene,14,WASH_TECHS)
	if prior.is_empty() or usual.is_empty():quit(1);return
	check(prior.washed.size()>0 and usual.washed.is_empty(),"Actual high-wellbeing exposed people now eligible; historical service does not spend on them")
	check(_total_exposure(a)<_total_exposure(baseline),"Measured preventive exposure benefit vs identical legacy allocation")
	var peer:=_copy(a,h)
	if peer.is_empty():quit(1);return
	check(h.snapshot()==peer.hygiene.snapshot(),"Exact opt-in schema3 save/load with actual consumed named visits")
	var bad:Dictionary=h.snapshot();bad.preventive_priority=false
	check(not peer.hygiene.restore(bad,14,peer.survival,peer.stock.snapshot()),"Reject malformed enabled policy")
	bad=h.snapshot();bad.schema=1
	check(not peer.hygiene.restore(bad,14,peer.survival,peer.stock.snapshot()),"Reject unsupported policy on legacy format")
	# Differing real exposure has developed. Exclude two real identities as
	# already occupied and under other care to preserve existing boundaries.
	var occupied:Array=["camp-02"];var care:Array=["camp-03"]
	var next:=_step(a,h,15,WASH_TECHS,256,occupied,care)
	var replay:=_step(peer,peer.hygiene,15,WASH_TECHS,1,occupied,care)
	if next.is_empty() or replay.is_empty():quit(1);return
	var actual:Dictionary=_state(a,h);var other_state:Dictionary=_state(peer,peer.hygiene)
	for key in actual:
		if not equal_value_for_wash(actual[key],other_state[key]):printerr("DIFF ",key," ",_diff(actual[key],other_state[key]))
	check(equal_value_for_wash(actual,other_state),"Exact full actual policy and stock continuation at work budgets 256/1")
	var chosen:Array=next.washed
	for id in chosen:
		for other in next.before:
			if other in chosen or other in next.workers or other in occupied or other in care or next.before[other].is_empty() or h._roll(15,other,placed.instance.id)<250:continue
			check(int(next.before[id].exposure)>=int(next.before[other].exposure),"Eligible higher exposure takes precedence over lower-risk unserved volunteers")
	# Actual water ration guard remains unchanged.
	var free:int=a.stock.available("rainwater")
	check(a.stock.reserve_inputs({"rainwater":free-30},"fixture:protected-preventive-water"),"Other real hold leaves exactly thirty human ration units")
	var dry:=_step(a,h,16,WASH_TECHS)
	check(not dry.is_empty() and dry.washed.is_empty(),"Priority cannot redirect protected water reserve")
	check(a.stock.release_reservation("fixture:protected-preventive-water"),"Release real held water")
	var resumed:=_step(a,h,17,WASH_TECHS)
	check(not resumed.is_empty() and not resumed.washed.is_empty(),"Actual available water resumes named prevention")
	ui=a.owner.settlement_needs_snapshot();ui["preventive_wash"]=h.preventive_view(a.survival,WASH_TECHS,"Classical");panel.update_view(ui)
	check("Disable" in panel.wash_button.text and not panel.wash_button.disabled,"Actual completed service refresh offers disable")
	panel.wash_button.pressed.emit()
	check(calls==[true,false] and h.snapshot().schema==1 and h.expected_reservation_ids().size()>0,"Disable preserves all actual historical wash receipts in prior schema")
	check(a.stock.audit().valid and a.survival.living_count()==30,"Population and finite inventory remain conserved")
	panel.free()
	print("PREVENTIVE_WASH_PRIORITY_QA checks=",tested," failures=",failed," first_priority_visits=",prior.washed.size()," baseline_visits=",usual.washed.size())
	quit(1 if failed else 0)

func equal_value_for_wash(a,b)->bool:
	if typeof(a) in [TYPE_INT,TYPE_FLOAT] and typeof(b) in [TYPE_INT,TYPE_FLOAT]:return float(a)==float(b)
	if a is Dictionary and b is Dictionary:
		if a.size()!=b.size():return false
		for k in a:
			if not b.has(k) or not equal_value_for_wash(a[k],b[k]):return false
		return true
	if a is Array and b is Array:
		if a.size()!=b.size():return false
		for i in a.size():
			if not equal_value_for_wash(a[i],b[i]):return false
		return true
	return a==b


func _diff(a,b,path:String="")->String:
	if equal_value_for_wash(a,b):return ""
	if a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):return path+"/"+str(k)+" absent"
			var r:=_diff(a[k],b[k],path+"/"+str(k))
			if not r.is_empty():return r
	if a is Array and b is Array:
		if a.size()!=b.size():return path+" count"
		for i in a.size():
			var r:=_diff(a[i],b[i],path+"/"+str(i))
			if not r.is_empty():return r
	return path+" "+JSON.stringify(a,"",true,true)+" != "+JSON.stringify(b,"",true,true)
