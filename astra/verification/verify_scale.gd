extends "res://game/tests/verify_city_citizen_survival.gd"
const Research=preload("res://game/scripts/settlement_research.gd")
const Index=preload("res://game/astra/receipt_index.gd")
const Families=preload("res://game/scripts/city_citizen_families.gd")
const HUD=preload("res://game/scripts/world_hud_layout.gd")
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const LongDays:=Research.FALLBACK_YEARS*Research.DAYS_PER_YEAR

func _mixed_receipts()->void:
	var stock:=Production.new(catalog)
	var idx:=Index.new()
	check(stock.credit_external("hazelnut",10,"fixture:mixed"),"Finite mixed ledger")
	for i in 4:
		var key:="mixed:"+str(i)
		check(stock.reserve_inputs({"hazelnut":i+1},key),"Mixed reservation "+key)
		if i<2:
			check(stock.consume_reservation(key) and idx.append(key,stock.reservation(key)),"Actual consumption "+key)
		elif i==2:
			check(stock.release_reservation(key),"Refund before checkpoint")
		else:
			check(not idx.append(key,stock.reservation(key)),"Unspent hold excluded")
	var good:Dictionary=idx.snapshot()
	var out:=Index.new()
	for field in ["missing","released","held","bill","duplicate","unknown"]:
		var bad:=good.duplicate(true)
		match field:
			"missing":
				bad.entries.pop_back()
				bad.bills.pop_back()
			"released":bad.entries[1][0]="mixed:2"
			"held":bad.entries[1][0]="mixed:3"
			"bill":bad.bills[0].hazelnut+=1
			"duplicate":bad.entries[1]=bad.entries[0].duplicate()
			"unknown":bad.entries[1][0]="mixed:4"
		check(not out.restore(bad,stock) and out.snapshot().entries.is_empty(),"Atomic refusal "+field)
	check(out.restore(good,stock) and out.snapshot()==good and stock.audit().valid,"Retry after failure preserves stock and index")
	var detached:Dictionary=out.lookup("mixed:0")
	detached.requirements.hazelnut=8
	check(out.lookup("mixed:0")==stock.reservation("mixed:0"),"Returned bill cannot mutate index")

func _horizon()->void:
	var w:=Ground.new()
	var stock:=Production.new(catalog)
	var owner=make(w,stock)
	var research:=Research.new()
	var resumed:=Research.new()
	var start:=Time.get_ticks_usec()
	for day in range(1,LongDays+1):
		research.advance_day(day,owner,30)
		if day==365*35:
			check(resumed.restore(JSON.parse_string(JSON.stringify(research.snapshot())),day,0,[]),"35-year research checkpoint")
		if day>365*35:resumed.advance_day(day,owner,30)
		if day==LongDays-1:check(research.earned==0,"No early technology at 249 years")
	check(research.earned==1 and JSON.stringify(research.snapshot())==JSON.stringify(resumed.snapshot()),"Exact 250-year no-school clock and resumed replay")
	var forged:=research.snapshot()
	forged.earned=2
	check(not Research.new().restore(forged,LongDays,0,[]),"Unearned research rejected")
	print("AS_Q04_RESEARCH ",LongDays," days us=",Time.get_ticks_usec()-start," points=",research.earned)
	var idx:=Index.new()
	var count:=Production.MAX_RECEIPTS-1
	var item:="hazelnut"
	check(stock.credit_external(item,count+1,"fixture:finite"),"Explicit finite benchmark lot")
	start=Time.get_ticks_usec()
	for n in count:
		var key:="bench:"+str(n)
		if not stock.advance_budget((n+1)*24,32).complete or not stock.reserve_inputs({item:1},key) or not stock.consume_reservation(key) or not idx.append(key,stock.reservation(key)):
			check(false,"Receipt append failed at "+str(n));return
	check(stock.receipt_capacity_remaining()==0 and stock.available(item)==1 and not stock.reserve_inputs({item:1},"bench:extra") and stock.available(item)==1,"Full ledger rejects without losing retained unit")
	check(not idx.append("bench:0",stock.reservation("bench:0")) and idx.lookup("bench:0")==stock.reservation("bench:0"),"Index prevents duplicate admission")
	var elapsed:=Time.get_ticks_usec()-start
	var orig:=stock.snapshot()
	var restored:=Production.new(catalog)
	check(restored.restore(orig) and restored.audit().valid and restored.snapshot()==orig,"Unmodified production restore and exact stock at limit")
	var snap:=idx.snapshot()
	var compact:=JSON.stringify(snap)
	var raw_size:=JSON.stringify(orig.reservations).length()
	var decoded:=Index.new()
	check(decoded.restore(JSON.parse_string(compact),restored) and JSON.stringify(decoded.snapshot())==compact,"Lossless compact index replay")
	snap.entries[0][1]=0
	check(not Index.new().restore(snap,stock),"Forged consumption hour fails")
	snap.entries.pop_back()
	check(not Index.new().restore(snap,stock),"Truncated index fails")
	print("AS_Q04_LEDGER count=",count," original_bytes=",raw_size," index_bytes=",compact.length()," append_us=",elapsed," peak_static=",OS.get_static_memory_peak_usage())
	for rate in [1,2,4,8]:
		print("AS_Q04_BOUND receipts_per_day=",rate," last_whole_day=",floori(float(count)/rate))

func _residents(n:int)->void:
	var c:=Camp.new()
	c.populate(0,0)
	var f:=Families.new(763,c)
	var day:=Families.FIRST_OFFER
	while f.people.size()<n:
		f.welcome(day)
		day+=365
	var ids:Array=f.people.keys().slice(0,n)
	var homes:Array=[]
	for i in ceili(n/4.0):homes.append({"id":"fixture-"+str(i),"capacity":4})
	var values:Array=[]
	var baseline:=""
	var valid:=true
	for i in 31:
		var start:=Time.get_ticks_usec()
		var result:Dictionary=f.household_plan(day,ids,homes,"",false)
		values.append(Time.get_ticks_usec()-start)
		var encoded:=JSON.stringify(result,"",true)
		if i==0:baseline=encoded
		valid=valid and result.assigned.size()==n and encoded==baseline
	check(valid,"Actual household solver repeatability "+str(n))
	values.sort()
	print("AS_Q12_HOUSEHOLDS ids=",n," sites=",homes.size()," samples=31 p50_us=",values[15]," p95_us=",values[29]," max_us=",values[30]," static_bytes=",OS.get_static_memory_usage())

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new()
	check(catalog.valid,"Actual catalog")
	for n in [30,130,256]:_residents(n)
	for speed in HUD.CITY_SPEEDS:
		if speed<=0:continue
		var seconds:=0.0
		for d in 365:seconds+=Calendar.day_seconds(d)/speed
		check(is_equal_approx(seconds*speed,2160.0),"Twelve calendar months at "+str(speed))
	_mixed_receipts()
	_horizon()
	print("ASTRA_SCALE_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
