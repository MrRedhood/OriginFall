extends "res://game/tests/verify_city_communal_leisure_session.gd"
## Real full-session integration (no fabricated resource credits or cohorts).
func run()->void:
	var w:=Virtual.new();ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded virtual world")
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual loaded ecology")
	var s:=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Actual full V2 independent session")
	var camp:=_safe_camp(w)
	ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Actual untouched founding camp")
	if camp.is_empty():quit(1);return
	day_to(e,s,2)
	if not s.synchronized(2):ck(false,"Full daily crisis boundary synchronized");quit(1);return
	var current:Dictionary=_checkpoint(w,s,e)
	ck(int(current.citizen_survival.schema)==4 and int(current.citizen_survival.thermal.day)==2 and current.citizen_survival.thermal.latest.size()==30 and current.citizen_survival.thermal.fuel_history.is_empty() and int(current.farms.schema)==2,"Current authoritative nested schemas include real measurements, no invented heat")
	var actual_rain_days:=0
	for day in [1,2]:
		var receipt:Dictionary=s.production.reservation("survival:%s:%d"%[str(w.world_seed),day])
		if int(receipt.get("requirements",{}).get("rainwater",0))==30:actual_rain_days+=1
	ck(actual_rain_days==2 and s.survival.crisis_view().ill==0 and s.survival.states.values().all(func(st):return st.sanitation_exposure==2),"Actual consumed rainwater and absence of completed wash visits reach survival owner, no instant illness")
	ck(s.production.audit().valid and s.money.audit().valid and s.survival.validate_tax_history(s.money),"Actual stock and money authorities remain conserved")
	var loaded:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(current,"",true,true)))
	ck(not loaded.is_empty() and s.survival.snapshot()==current.citizen_survival and s.farms.snapshot()==current.farms,"Exact current full JSON save including crisis and farm policy")
	if loaded.is_empty():quit(1);return
	e=loaded.ecology
	# Representative pre-upgrade nested schema fixture: no crisis fields
	# or weather accounting existed in the old save. Preserve every actual
	# receipt, population and event; migration may not invent exposure.
	var pre_thermal:=current.duplicate(true);pre_thermal.citizen_survival.schema=3;pre_thermal.citizen_survival.erase("thermal")
	var prior:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(pre_thermal,"",true,true)))
	ck(not prior.is_empty() and s.survival.thermal_status("camp-01").is_empty() and s.survival.states.values().all(func(st):return st.sanitation_exposure==2),"Prior actual crisis schema preserves exposure without inventing thermal observations")
	if prior.is_empty():quit(1);return
	var old:=pre_thermal.duplicate(true);old.citizen_survival.schema=2
	for st in old.citizen_survival.states.values():
		for field in Session.Survival.CRISIS_FIELDS:st.erase(field)
	old.farms.schema=1;old.farms.policy="city_crop_field_work_v1";old.farms.erase("legacy_cycles")
	var migrated:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(old,"",true,true)))
	ck(not migrated.is_empty() and s.survival.crisis_view().ill==0 and s.survival.crisis_view().tax_strikers==0 and s.survival.states.values().all(func(st):return st.sanitation_exposure==0),"Old full checkpoint migrates without fake historical sickness or exposure")
	ck(s.survival.total_water==current.citizen_survival.total_water and s.survival.total_food==current.citizen_survival.total_food and s.survival.living_count()==30 and s.farms.legacy_cycles==0,"Old actual ration ownership and empty field history are preserved")
	if migrated.is_empty():quit(1);return
	# Reopen the exact current state and compare its next real day with
	# a second complete restore, not a detached survival-only replay.
	loaded=s.load_snapshot(current);ck(not loaded.is_empty(),"Reopen current checkpoint after migration probe")
	if loaded.is_empty():quit(1);return
	e=loaded.ecology;day_to(e,s,3)
	var target:Dictionary=_checkpoint(w,s,e)
	loaded=s.load_snapshot(current);ck(not loaded.is_empty(),"Exact full replay source")
	if loaded.is_empty():quit(1);return
	e=loaded.ecology;day_to(e,s,3)
	var final:Dictionary=_checkpoint(w,s,e)
	var digest:String=JSON.stringify(final,"",true,true).sha256_text()
	ck(s.synchronized(3) and digest==JSON.stringify(target,"",true,true).sha256_text(),"Exact complete daily crisis continuation")
	var bad:=final.duplicate(true);bad.citizen_survival.states["camp-01"].illness_days=8
	ck(s.load_snapshot(bad).is_empty() and JSON.stringify(_checkpoint(w,s,e),"",true,true).sha256_text()==digest,"Invalid illness cannot alter published session authority")
	print("CITY_CRISIS_SESSION_QA checks=",checks," failures=",failures," day=",s.construction.current_day()," digest=",digest)
	s.close_site_clearance();quit(1 if failures else 0)
