extends "res://game/tests/verify_stone_age_bootstrap.gd"
func write_payload(path:String,data:Dictionary)->void:
	var payload:=JSON.stringify(data,"",true,true)
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify({"sha256":payload.sha256_text(),"payload":payload}));f.close()
func run()->void:
	var w=World.new();ck(w.load_atlas(),"Actual reference atlas")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed),null,false),"Actual canonical ecology")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Actual standalone owner")
	var oak:=plant_at(w,50718072,40507732,"PLT-000026")
	ck(not oak.is_empty(),"Exact actual reference oak")
	if oak.is_empty():quit(1);return
	var first:Dictionary=s.gather_plant(e,oak,"wood",oak.lat,oak.lon)
	ck(first.ok and first.generation==0 and e.plants.view(oak.id).stage=="felled" and s.production.audit().valid,"Actual complete first-generation wood harvest")
	if not first.ok:quit(1);return
	ck(not s.gather_plant(e,oak,"wood",oak.lat,oak.lon).ok,"Actual owner forbids instant re-harvest")
	var good:Dictionary=s.snapshot(e)
	var path:="user://qa_plant_chronology_original.json"
	var forged_path:="user://qa_plant_chronology_forged.json"
	write_payload(path,good)
	var hash:=FileAccess.get_sha256(path)
	var restored:Dictionary=s.restore_file(path)
	ck(not restored.is_empty() and s.production.audit().valid,"Actual valid combined save")
	var before=s.production
	var bad:Dictionary=good.duplicate(true)
	var second:Dictionary=bad.gathering.receipts["manual:1"].duplicate(true)
	second.request_id="manual:2";second.receipt_id="gather:"+str(w.world_seed)+":manual:2";second.generation=1
	bad.gathering.receipts["manual:2"]=second
	bad.gather_serial=2
	bad.ecology.plants.plants[oak.id].generation=1
	bad.ecology.wood_harvested+=int(second.units)
	bad.production.external[second.receipt_id]={"resource":second.resource_id,"quantity":second.units,"hour":second.production_hour}
	bad.production.inventory[second.resource_id]+=int(second.units)
	write_payload(forged_path,bad)
	var forged_hash:=FileAccess.get_sha256(forged_path)
	var got:Dictionary=s.restore_file(forged_path)
	print("PLANT_CHRONOLOGY_FORGED actual_source=",oak.id," initial=",first.units," forged_total=",bad.production.inventory[second.resource_id]," generation1_day0 accepted=",not got.is_empty()," status=",s.save_status)
	ck(got.is_empty() and s.production==before,"Impossible mature generation duplicate rejected without live owner replacement")
	ck(FileAccess.get_sha256(path)==hash and FileAccess.get_sha256(forged_path)==forged_hash,"Original and forged bytes untouched")
	# The same impossible later generation could be restored while standing,
	# before its second receipt is claimed. Prevent live repeat harvest too.
	restored=s.restore_file(path)
	before=s.production
	var standing:Dictionary=good.duplicate(true)
	var row:Dictionary=standing.ecology.plants.plants[oak.id]
	row.generation=1;row.stage="mature";row.growth=e.plants.profiles[oak.asset].growth_ticks;row.last_size=row.growth;row.wood=first.units
	write_payload(forged_path,standing)
	var standing_hash:=FileAccess.get_sha256(forged_path)
	var loaded:Dictionary=s.restore_file(forged_path)
	var duplication:=false
	if not loaded.is_empty():duplication=s.gather_plant(loaded.ecology,oak,"wood",oak.lat,oak.lon).ok
	print("PLANT_CHRONOLOGY_STANDING accepted=",not loaded.is_empty()," live_duplicate=",duplication)
	ck(loaded.is_empty() and s.production==before,"Impossible mature standing generation rejected before live duplicate")
	ck(FileAccess.get_sha256(path)==hash and FileAccess.get_sha256(forged_path)==standing_hash,"Original and standing forgery bytes untouched")
	# Distinct edible receipts from the same known tree generation remain
	# legal, with finite stock debit and actual renewal.
	restored=s.restore_file(path)
	ck(not restored.is_empty(),"Unchanged original file restores after both forgeries")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	var apple:=plant_at(w,50718072,40507731,"PLT-000001")
	ck(not apple.is_empty(),"Actual wild apple")
	if apple.is_empty():quit(1);return
	var fruit_first:Dictionary=s.gather_plant(e,apple,"edible",apple.lat,apple.lon)
	var fruit_second:Dictionary=s.gather_plant(e,apple,"edible",apple.lat,apple.lon)
	ck(fruit_first.ok and fruit_second.ok and fruit_first.generation==0 and fruit_second.generation==0,"Multiple same-generation edible receipts remain legal")
	day_to(e,s,1)
	var fruit_third:Dictionary=s.gather_plant(e,apple,"edible",apple.lat,apple.lon)
	ck(fruit_third.ok and fruit_third.generation==0 and s.production.audit().valid,"Actual edible renewal in same generation")
	ck(not s.load_snapshot(JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))).is_empty(),"Valid same-generation fruit history saved")
	# Actual warm-region breadfruit chosen from prior verified geography.
	# Use ordinary detailed clock to reach a day transition before plant
	# update, then accepted world/session day stepping until genuine maturity.
	var warm_e=Ecology.new();warm_e.initialize(w,Plants.new(w.world_seed),null,false)
	var warm_s=Session.new();warm_s.configure(w);warm_s.ensure_gathering(warm_e)
	var bread:=plant_at(w,68827762,115575381,"PLT-000021")
	ck(not bread.is_empty() and warm_e.register_plant(bread,true),"Actual rainforest breadfruit identity")
	if bread.is_empty():quit(1);return
	var bamboo:=plant_at(w,68827759,115575382,"PLT-000163")
	ck(not bamboo.is_empty() and warm_e.register_plant(bamboo,true),"Second actual plant for partial calendar fixture")
	if bamboo.is_empty():quit(1);return
	for attempt in range(64):
		if warm_e.tick==Ecology.DAY_TICKS:break
		warm_e.advance_to(Ecology.DAY_TICKS,10000)
	for attempt in range(64):
		if warm_s.synchronized(1):break
		warm_s.advance(1,48)
	ck(warm_e.tick==Ecology.DAY_TICKS and warm_e.plants.clock==0 and warm_s.synchronized(1),"Actual early detailed boundary: ecology day1 and plant day0")
	var cut:Dictionary=warm_s.gather_plant(warm_e,bread,"wood",bread.lat,bread.lon)
	ck(cut.ok and cut.generation==0 and cut.ecology_tick==Ecology.DAY_TICKS,"Actual first whole-tree cut at early boundary")
	if not cut.ok:quit(1);return
	var warm_saved:Dictionary=JSON.parse_string(JSON.stringify(warm_s.snapshot(warm_e),"",true,true))
	var warm_restored:Dictionary=warm_s.load_snapshot(warm_saved)
	ck(not warm_restored.is_empty(),"Early detailed boundary save/restored exactly")
	if warm_restored.is_empty():quit(1);return
	warm_e=warm_restored.ecology
	var delay:int=warm_e.plants.profiles[bread.asset].seed_delay_ticks
	var growth:int=warm_e.plants.profiles[bread.asset].growth_ticks
	day_to(warm_e,warm_s,delay-1)
	ck(warm_e.plants.view(bread.id).stage=="felled" and not warm_s.gather_plant(warm_e,bread,"wood",bread.lat,bread.lon).ok,"Actual seed delay before renewal")
	day_to(warm_e,warm_s,delay)
	ck(warm_e.plants.view(bread.id).generation==1 and warm_e.plants.view(bread.id).stage=="seed","Actual local seed-bank regeneration")
	warm_e.advance_days(delay+1,3)
	ck(warm_e.fast_day==delay+1 and warm_e.plants.pending and warm_e.plants.cursor==1,"Actual partial plant-owner day with one of two records processed")
	var partial:Dictionary=JSON.parse_string(JSON.stringify(warm_s.snapshot(warm_e),"",true,true))
	var partial_restored:Dictionary=warm_s.load_snapshot(partial)
	ck(not partial_restored.is_empty() and partial_restored.plants.pending and partial_restored.plants.cursor==1,"Actual partial calendar checkpoint preserves maturity history")
	if partial_restored.is_empty():quit(1);return
	warm_e=partial_restored.ecology
	day_to(warm_e,warm_s,delay+growth-1)
	ck(not warm_s.gather_plant(warm_e,bread,"wood",bread.lat,bread.lon).ok,"Actual new tree cannot be cut before enough elapsed growth")
	var mature_day:=delay+growth
	for day in range(delay+growth,delay+growth+2001):
		day_to(warm_e,warm_s,day);mature_day=day
		if warm_e.plants.view(bread.id).stage=="mature":break
	ck(warm_e.plants.view(bread.id).stage=="mature","Actual natural seed grown to mature through simulated calendar")
	var later:Dictionary=warm_s.gather_plant(warm_e,bread,"wood",bread.lat,bread.lon)
	ck(later.ok and later.generation==1 and warm_s.production.available("breadfruit_tree_log")==2*int(cut.units) and warm_s.production.audit().valid,"Actual later-generation complete wood receipt conserved")
	var later_saved:Dictionary=JSON.parse_string(JSON.stringify(warm_s.snapshot(warm_e),"",true,true))
	var later_restored:Dictionary=warm_s.load_snapshot(later_saved)
	ck(not later_restored.is_empty(),"Valid actual mature-regrowth receipt preserved after save")
	print("PLANT_CHRONOLOGY_ACTUAL_REGROWTH source=",bread.id," delay=",delay," growth=",growth," mature_day=",mature_day," first_ecology_day=",int(cut.ecology_tick)/Ecology.DAY_TICKS," units=",cut.units)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path));DirAccess.remove_absolute(ProjectSettings.globalize_path(forged_path))
	print("PLANT_HARVEST_CHRONOLOGY checks=",checks," failures=",failures)
	quit(1 if failures else 0)
