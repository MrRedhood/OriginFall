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
	ck(not oak.is_empty() and e.register_plant(oak,true),"Exact canonical oak")
	if oak.is_empty():quit(1);return
	var d:Dictionary=s.loose._branch_definition(oak.id,"oak_branch",e.plant_locations)
	var first:Dictionary=s.gather_loose(d.id,oak.lat,oak.lon,0)
	ck(first.ok and first.units==d.capacity and s.loose.sites[d.id].remaining==0,"Actual first-day finite stock exhausted")
	ck(not s.gather_loose(d.id,oak.lat,oak.lon,0).ok,"No second collection before regeneration")
	day_to(e,s,7)
	var second:Dictionary=s.gather_loose(d.id,oak.lat,oak.lon,7)
	ck(second.ok and second.units==1 and s.loose.sites[d.id].regenerated==1,"Actual later 7-day renewal receipt")
	if not second.ok:quit(1);return
	var good:Dictionary=s.snapshot(e)
	var base:="user://qa_loose_chronology_valid.json"
	var forged_path:="user://qa_loose_chronology_forged.json"
	write_payload(base,good)
	var original_hash:=FileAccess.get_sha256(base)
	var restored:Dictionary=s.restore_file(base)
	ck(not restored.is_empty() and s.production.audit().valid,"Actual valid combined save and conserved stock")
	var before=s.production
	# Re-date the second real receipt and its counterpart in the conserved
	# production owner, maintaining final inventory and sum of source units.
	var bad:Dictionary=good.duplicate(true)
	bad.loose.receipts["manual:2"].day=0
	bad.loose.receipts["manual:2"].production_hour=0
	bad.production.external[second.receipt_id].hour=0
	write_payload(forged_path,bad)
	var tampered_hash:=FileAccess.get_sha256(forged_path)
	var forged:Dictionary=s.restore_file(forged_path)
	print("LOOSE_CHRONOLOGY_FORGED actual_source=",d.id," capacity=",d.capacity," initial_units=",first.units," future_units=",second.units," redeclared_day=0 accepted=",not forged.is_empty()," status=",s.save_status)
	ck(forged.is_empty() and s.production==before,"Premature finite receipt rejected without owner replacement")
	ck(FileAccess.get_sha256(base)==original_hash and FileAccess.get_sha256(forged_path)==tampered_hash,"Both saved generations unchanged")
	# Cumulative interval-only maximum would permit seven units after one
	# interval. But the stock was full before the declared first receipt,
	# so refill capacity was unavailable; same-day aggregate is impossible.
	bad=good.duplicate(true)
	bad.loose.receipts["manual:1"].day=7
	bad.loose.receipts["manual:1"].production_hour=7*24
	bad.production.external[first.receipt_id].hour=7*24
	ck(s.load_snapshot(bad).is_empty() and s.production==before,"No accumulated renewal while pool remained full")
	# A forged unconsumed regenerated unit after a full prior pool and only a
	# late harvest must also fail even when every receipt itself fits.
	bad.loose.receipts.erase("manual:2");bad.loose_serial=1
	bad.production.external.erase(second.receipt_id)
	bad.production.inventory.oak_branch=first.units
	bad.loose.sites[d.id].consumed=first.units
	bad.loose.sites[d.id].remaining=1
	ck(s.load_snapshot(bad).is_empty() and s.production==before,"Final claimed remainder cannot exceed maximum capacity-capped chronology")
	# Actual legitimate source remains available for another renewal, no
	# source/receipt mutation as a side effect of the failed restorations.
	restored=s.restore_file(base)
	ck(not restored.is_empty(),"Original survives all failed restore paths")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	day_to(e,s,14)
	var third:Dictionary=s.gather_loose(d.id,oak.lat,oak.lon,14)
	ck(third.ok and third.units==1 and s.production.available("oak_branch")==int(first.units)+2 and s.production.audit().valid,"Actual subsequent renewal conservative and valid")
	ck(not s.load_snapshot(JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))).is_empty(),"Actual multiple renewal history exact replay valid")
	# A real freshwater pool can support multiple same-day receipts both
	# from its initial stock and following several days of scheduled refill.
	var water_e=Ecology.new();water_e.initialize(w,Plants.new(w.world_seed),null,false)
	var water_s=Session.new();water_s.configure(w);water_s.ensure_gathering(water_e)
	var water:Dictionary={}
	for river in w.features.rivers:
		for cell in river.path:
			var pt:Array=w.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH))
			for z in range(-2,3):
				for x in range(-2,3):
					var q:Array=w.geodesic(pt[0],pt[1],x*32,z*32)
					var ix:Array=water_s.loose._site_indices(q[0],q[1])
					var candidate:Dictionary=water_s.loose._site_definition(ix[0],ix[1])
					if candidate.get("resource_id")!="river_freshwater" or not water_s.loose._water_open(candidate,0):continue
					var open:=true
					for day in range(1,4):
						if not water_s.loose._water_open(candidate,day) or w.sample(candidate.lat,candidate.lon,180+day).climate.drought:open=false;break
					if open:water=candidate;break
				if not water.is_empty():break
			if not water.is_empty():break
		if not water.is_empty():break
	ck(not water.is_empty(),"Actual viable 3-day freshwater site")
	if water.is_empty():quit(1);return
	var receipts0:=0
	for attempt in range(8):
		if not water_s.gather_loose(water.id,water.lat,water.lon,0).ok:break
		receipts0+=1
	ck(receipts0>=2 and water_s.production.available("river_freshwater")==water.capacity,"Multiple actual initial same-day receipts")
	day_to(water_e,water_s,3)
	var receipts3:=0
	for attempt in range(8):
		if not water_s.gather_loose(water.id,water.lat,water.lon,3).ok:break
		receipts3+=1
	ck(receipts3>=2 and water_s.production.available("river_freshwater")==int(water.capacity)+12,"Multiple actual same-day receipts following renewal")
	var water_saved:Dictionary=JSON.parse_string(JSON.stringify(water_s.snapshot(water_e),"",true,true))
	ck(not water_s.load_snapshot(water_saved).is_empty() and water_s.production.audit().valid,"Valid same-day ordered receipts and source saved exactly")
	# Arithmetic helper test, not a claim of a 40-million-day simulated
	# history: only the actual receipt days and capped intervals are visited.
	var extreme:Dictionary={"definition":water,"registered_day":0,"last_day":40000000,"remaining":0}
	ck(water_s.loose._possible_renewable_history(extreme,{0:int(water.capacity),40000000:int(water.capacity)}),"Bounded arithmetic across extreme permitted elapsed day")
	print("LOOSE_CHRONOLOGY_ACTUAL water=",water.id," initial=",water.capacity," day0_receipts=",receipts0," day3_receipts=",receipts3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(base));DirAccess.remove_absolute(ProjectSettings.globalize_path(forged_path))
	print("LOOSE_CHRONOLOGY checks=",checks," failures=",failures)
	quit(1 if failures else 0)
