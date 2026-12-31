extends "res://game/tests/verify_city_citizen_careers.gd"
## Reproducible host-only benchmark. Full 30/256 daily simulations use the
## same fixture and budget on both implementations. The maximum-lifetime
## case deliberately inserts synthetic deceased profile records *after* an
## actual named workday, then reruns that exact career commit independently.
## It does not claim these 4096 identities arose naturally or form a valid
## full-world save; it isolates the lifetime-projection cost without stock,
## consent, genealogy or historical resource claims.

func _commit_sample(s,legacy:bool,plan:Dictionary)->Dictionary:
	var owner:=TimedCareers.new(s.world,s.construction)
	owner.legacy_projection=legacy
	owner._plan=plan.duplicate(true)
	var started:=Time.get_ticks_usec()
	var result:Dictionary=owner.advance_day(1,s.survival,s.education,s.safety,s.civic,s.haul,s.hygiene,s.surface_worksites,s.snack_market)
	var elapsed:=Time.get_ticks_usec()-started
	check(result.ok,"Actual work-owner commit under synthetic archive projection workload")
	return {"elapsed_us":elapsed,"identity_us":owner.identity_us[0] if not owner.identity_us.is_empty() else -1,"rows":owner.identity_rows[0] if not owner.identity_rows.is_empty() else -1,"snapshot":owner.snapshot(),"events":result.get("events",[])}

func _archive_probe(population:int,sites:int)->Dictionary:
	var fixture:=_daily_session(population,sites)
	if fixture.is_empty():return {}
	var s=fixture.session;var life=fixture.life
	while int(life.tick)/Ecology.DAY_TICKS<1:life.advance_days(1,128)
	var guard:=0
	while not s.synchronized(1):
		var step:Dictionary=s.advance(1,256);guard+=1
		if not step.ok or guard>10000:check(false,"Real workday could not complete");return {}
	var expected:Dictionary=s.careers.snapshot()
	var plan:Dictionary=expected.last_plan
	var ids:Array=expected.shifts.keys();ids.sort()
	check(not ids.is_empty(),"Actual named paid worksite shifts present")
	# No actual simulation uses these noncanonical records: they exist only
	# to measure how the old projection scans a maximal historical registry.
	var original_id:String=s.survival.states.keys()[0]
	var original:Dictionary=s.survival.families.people[original_id]
	for n in range(population,Survival.Families.MAX_LIFETIME):
		var key:="archive-%06d"%n
		var p:Dictionary=original.duplicate(true)
		p.entity_id=key;p.display_name="Synthetic deceased profile "+str(n)
		s.survival.families.people[key]=p
		var st:Dictionary=s.survival._initial_state();st.death_day=0;st.cause="old age"
		s.survival.states[key]=st
	check(s.survival.lifetime_resident_count()==Survival.Families.MAX_LIFETIME and s.survival.living_count()==population,"Synthetic projection stress exactly at existing lifetime limit")
	var old_times:Array[int]=[];var new_times:Array[int]=[];var old_whole:Array[int]=[];var new_whole:Array[int]=[]
	var old_rows:=0;var new_rows:=0
	for i in 7:
		var a:=_commit_sample(s,true,plan);var b:=_commit_sample(s,false,plan)
		check(a.snapshot==b.snapshot and a.snapshot==expected and a.events==b.events,"Exact current-day career state and event equality")
		old_times.append(a.identity_us);new_times.append(b.identity_us);old_whole.append(a.elapsed_us);new_whole.append(b.elapsed_us)
		old_rows=int(a.rows);new_rows=int(b.rows)
	old_times.sort();new_times.sort();old_whole.sort();new_whole.sort()
	var owner:=TimedCareers.new(s.world,s.construction);owner.legacy_projection=true
	var old_data:Dictionary=owner._daily_people(s.survival,ids)
	owner.legacy_projection=false
	var new_data:Dictionary=owner._daily_people(s.survival,ids)
	var evidence={"lifetime":s.survival.lifetime_resident_count(),"living":population,"actual_shifts":ids.size(),"old_projection_rows":old_rows,"new_projection_rows":new_rows,"old_projection_json_bytes":JSON.stringify(old_data.people).to_utf8_buffer().size(),"new_projection_json_bytes":JSON.stringify(new_data.people).to_utf8_buffer().size(),"old_identity_median_us":old_times[3],"new_identity_median_us":new_times[3],"old_whole_commit_median_us":old_whole[3],"new_whole_commit_median_us":new_whole[3],"career_sha256":JSON.stringify(expected,"",true,true).sha256_text()}
	s.close_site_clearance()
	return evidence

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual resource catalogue")
	for scale in [[30,8],[256,64]]:
		var old:=_daily_workload(scale[0],scale[1],256,true)
		var newer:=_daily_workload(scale[0],scale[1],256,false)
		check(old.owner_sha256==newer.owner_sha256 and old.named_shifts==newer.named_shifts,"Actual full owner and named shift hashes unchanged at equal budget")
		print("CAREER_IDENTITY_DAILY ",JSON.stringify([old,newer],"",true,true))
		var evidence:=_archive_probe(scale[0],scale[1])
		print("CAREER_IDENTITY_ARCHIVE_STRESS ",JSON.stringify(evidence,"",true,true))
	print("CAREER_IDENTITY_BENCHMARK_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
