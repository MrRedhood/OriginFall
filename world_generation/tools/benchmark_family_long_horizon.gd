extends SceneTree
## Family-owner longevity experiment, NOT a full-game economy/soak.
## The explicit health/housing/food assumptions remove scarcity. Advance on
## every monthly evaluation, exact due birth and old-age death date; between
## those boundaries the family owner has no state-changing work with the
## fixed-health assumption. Historical family validation remains enabled.
const Camp=preload("res://game/scripts/settler_camp.gd")
const Family=preload("res://game/scripts/city_citizen_families.gd")
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const SEED:=20261231
func state()->Dictionary:
	return {"hunger":0,"thirst":0,"cold":0,"heat":0,"wellbeing":75,"withholding":false,"sheltered":true,"death_day":-1,"cause":"","profession":"","basic_withholding":false,"tax_strike":false,"sanitation_exposure":0,"illness_days":0}
func _scenario(opening:int)->Dictionary:
	var camp:=Camp.new();camp.populate(0,0)
	# The larger cohort is an explicitly artificial all-adult opening
	# stress fixture, not the canonical thirty survivors.
	for i in range(30,opening):
		camp.residents.append({"entity_id":"benchmark-%03d"%i,"species_id":"SPC-000001","visual_stage":"adult","sex":"female" if i%2 else "male","display_name":"Benchmark adult %d"%i})
	var f:=Family.new(SEED,camp);var states:Dictionary={};var alive:Dictionary={}
	for id in f.people:states[id]=state();alive[id]=true
	var day:=0;var loops:=0;var peak_living:=opening;var tick:=Time.get_ticks_msec()
	while day<365*2000 and not alive.is_empty() and f.people.size()<Family.MAX_LIFETIME:
		var month:Dictionary=Calendar.date(day)
		var next_day:=day+int(month.month_days)-int(month.day)+1
		for gestation in f.gestations.values():next_day=mini(next_day,int(gestation.due_day))
		for id in alive:
			var p:Dictionary=f.people[id];next_day=mini(next_day,int(p.age_origin_day)+int(p.lifespan_days)-int(p.age_base))
		if next_day<=day:return {"ok":false,"reason":"Invalid event chronology"}
		day=next_day
		for id in alive.keys():
			if f.age_days(id,day)>=int(f.people[id].lifespan_days):
				states[id].death_day=day;states[id].cause="old age";states[id].sheltered=false;alive.erase(id)
		for p in f.advance_day(day,states,Family.MAX_LIVING*14,Family.MAX_LIVING*14,Family.MAX_LIVING):
			states[p.entity_id]=state();alive[p.entity_id]=true
		peak_living=maxi(peak_living,alive.size());loops+=1
	var checked:=Family.new(SEED,camp)
	var ok:=checked.restore(f.snapshot(),day,states)
	return {"ok":ok,"seed":SEED,"opening":opening,"synthetic_opening":opening!=30,"day":day,"years":float(day)/365.0,"lifetime":f.people.size(),"births":f.serial,"living":alive.size(),"peak_living":peak_living,"extinct":alive.is_empty(),"lifetime_cap_reached":f.people.size()==Family.MAX_LIFETIME,"living_limit":Family.MAX_LIVING,"lifetime_limit":Family.MAX_LIFETIME,"events":loops,"family_sha256":JSON.stringify(f.snapshot(),"",true,true).sha256_text(),"elapsed_ms":Time.get_ticks_msec()-tick}
func _initialize()->void:
	var a:=_scenario(30);var b:=_scenario(256)
	print("FAMILY_LONG_HORIZON ",JSON.stringify([a,b],"",true,true))
	quit(0 if a.ok and b.ok else 1)
