extends "res://game/tests/verify_city_life_history.gd"
## Host-only presentation benchmark. The thirty-citizen baseline is an
## actual 32-day fed family/workshop simulation. For 256 and 4096 bounded
## history sizes, append explicitly synthetic retained birth/death lookup
## records after the real simulation, then replay only the journal. Those
## stress records are not valid full-game saves or naturally achieved
## populations. Both paths use the same actual owner map methods.

func _sample(survival,legacy:bool)->Dictionary:
	var journal:=Journal.new();var reports:=CountedMonthReporter.new(survival)
	journal.observe_calendar(0,30,"")
	var started:=Time.get_ticks_usec()
	for day in range(1,33):
		if legacy:_legacy_population_months(journal,day-1,day,reports)
		else:journal.observe_population_months(day-1,day,reports)
		journal.observe_calendar(day,30,"")
	return {"elapsed_us":Time.get_ticks_usec()-started,"birth_reads":reports.birth_calls,"death_reads":reports.death_calls,"snapshot":journal.snapshot()}

func _bench(survival,scale:int)->Dictionary:
	var old_times:Array[int]=[];var new_times:Array[int]=[]
	var old_reads:=0;var new_reads:=0;var digest:=""
	for iteration in 9:
		var a:Dictionary={};var b:Dictionary={}
		if iteration%2==0:a=_sample(survival,true);b=_sample(survival,false)
		else:b=_sample(survival,false);a=_sample(survival,true)
		check(a.snapshot==b.snapshot,"Exact prior journal snapshot in paired replay")
		old_times.append(a.elapsed_us);new_times.append(b.elapsed_us)
		old_reads=int(a.birth_reads)+int(a.death_reads);new_reads=int(b.birth_reads)+int(b.death_reads)
		digest=JSON.stringify(a.snapshot,"",true,true).sha256_text()
	old_times.sort();new_times.sort()
	return {"identities":scale,"synthetic_history":scale>30,"days":32,"old_owner_map_reads":old_reads,"new_owner_map_reads":new_reads,"old_owner_identity_visits":old_reads*scale,"new_owner_identity_visits":new_reads*scale,"old_median_us":old_times[4],"new_median_us":new_times[4],"journal_sha256":digest}

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"));catalog=Catalog.new()
	check(catalog.valid,"Actual resource catalogue")
	var a:=fixture(true)
	for day in range(1,33):
		if not step(a,day).get("ok",false):quit(1);return
	var survival=a.survival
	check(survival.states.size()==30 and survival.living_count()==30,"Real thirty-person family scenario without fabricated events")
	for scale in [30,256,4096]:
		# Only explicit lookup stress; do not advance or save these records.
		for i in range(survival.states.size(),scale):
			var id:="synthetic-archive-%06d"%i
			survival.families.people[id]={"entity_id":id,"display_name":"Synthetic archive profile "+str(i),"opening_resident":false,"birth_day":1+i%20}
			survival.states[id]={"death_day":21+i%9,"profession":"","cause":"old age"}
		check(survival.states.size()==scale,"Exact declared lookup fixture size")
		print("JOURNAL_MONTH_ROLLOVER_BENCHMARK ",JSON.stringify(_bench(survival,scale),"",true,true))
	print("JOURNAL_MONTH_ROLLOVER_BENCHMARK_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
