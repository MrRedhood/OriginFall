extends SceneTree
## Checksummed saves were emitted by exact historical Session.save writers;
## no schema/fingerprint rewriting in the positive compatibility fixtures.
const V=preload("res://game/scripts/virtual_world.gd")
const C=preload("res://game/scripts/virtual_world_coordinates.gd")
const R=preload("res://game/scripts/virtual_region_state.gd")
const World=preload("res://planet_world.gd")
const Roster=preload("res://game/scripts/v1_roster_policy.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const FIXTURES="res://tests/fixtures/city_legacy/"
const BASE="user://qa_city_legacy_"
const HASHES={
	"currency_catalog":"3180b8c82d338d4c4a97b8da1d4782edbe96a6056513549009a45b7776a84ed6",
	"pre_research":"fe95861856ba21e55770f824bd6ea7aa5c6bc09267d8fc6f48a37ca2054be27d",
	"schema1_research":"921b00f4338b6e38147895f99c1a90554ded8ec935d8287a6314c1a36342b12a",
	"legacy_money":"2de87f656786715b650e89110ca45f3d80ff14cab764d2bbe284a14efb052f3e",
	"pre_livestock":"44d24e5357ca39d764d642c3ddbee2c289de6948746abc1178a7a196b498c91b",
}
const ORIGINAL_NEOLITHIC_SKILLS=["stone_tools","wood.basic","wood.drying","stone.cut","stone.aggregate","fiber.prepare","fiber.rope","food.hearth","woven_fiber","earth_masonry","fired_ceramics","food.dairy","food.mill","fiber.spin","fiber.weave","ceramic.basic","food.baking","food.preserve","food.refined","food.starch","fiber.felt","fiber.leather","food.prepare","food.ferment"]
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)
func _initialize()->void:call_deferred("run")
func cleanup()->void:
	var directory=DirAccess.open("user://")
	for name in directory.get_files():
		if name.begins_with("qa_city_legacy_"):directory.remove(name)
func create_world(data:Dictionary):
	var seed:=int(str(data.world_seed))
	var side:=C.SIDE_M if data.atlas==V.atlas_identity(seed,C.SIDE_M) else C.LEGACY_SIDE_M
	var fauna:=Roster.revision_for_saved_digest(data.ecology.get("v1_fauna_roster_sha256"))
	var flora:=World.saved_flora_revision(data,seed)
	var w=V.new()
	return w if fauna>=0 and flora>=0 and w.configure_virtual(seed,side,fauna,flora) else null
func advance(s,e,day:int,budget:int)->bool:
	var attempts:=0
	while int(e.tick)/Ecology.DAY_TICKS<day or not e.pending.is_empty() or e.plants.pending:
		attempts+=1
		if attempts>10000:return false
		e.advance_days(day,budget)
	attempts=0
	while not s.synchronized(day):
		attempts+=1
		if attempts>10000:return false
		var result:Dictionary=s.advance(day,budget)
		if not result.ok:
			printerr("Advance failed ",result);return false
	return true
func view_for(s,old:Dictionary,day:int)->Dictionary:
	var view:=old.duplicate(true)
	var ledger=R.new()
	if not ledger.restore(view.virtual_region_state) or not ledger.advance_to(day):return {}
	var p:Array=s.world.global_meters(s.camp.point[0],s.camp.point[1])
	var region:=C.region(p[0],p[1],s.world.side_length_m)
	if not ledger.record_active_mortality(region,s.survival.living_count()):return {}
	view.virtual_region_state=ledger.snapshot()
	if view.has("city_journal"):
		var journal=Journal.new()
		if not journal.restore(view.city_journal,day-1):return {}
		journal.observe_calendar(day,s.survival.living_count(),"")
		journal.observe_projects(day,{"ok":true,"rows":[]},s.construction)
		view.city_journal=journal.snapshot()
	return view
# Godot JSON numbers are floats while restored ledger counters are
# normalized integers. Compare number values, not Variant storage types.
# Geometry gets a separate exact tile-or-submicrometre position check.
func equal_value(a,b,path:String="")->bool:
	if typeof(a) in [TYPE_INT,TYPE_FLOAT] and typeof(b) in [TYPE_INT,TYPE_FLOAT]:
		return float(a)==float(b)
	if a is Dictionary and b is Dictionary:
		if a.size()!=b.size():return false
		for key in a:
			if not b.has(key) or not equal_value(a[key],b[key],path+"/"+str(key)):return false
		return true
	if a is Array and b is Array:
		if a.size()!=b.size():return false
		for i in a.size():
			if not equal_value(a[i],b[i],path+"/"+str(i)):return false
		return true
	return a==b
func first_difference(a,b,path:String="")->String:
	if equal_value(a,b):return ""
	if a is Dictionary and b is Dictionary:
		for key in a:
			if not b.has(key):return path+"/"+str(key)+" missing"
			var mismatch:=first_difference(a[key],b[key],path+"/"+str(key))
			if not mismatch.is_empty():return mismatch
		for key in b:
			if not a.has(key):return path+"/"+str(key)+" extra"
	elif a is Array and b is Array:
		for i in mini(a.size(),b.size()):
			var mismatch:=first_difference(a[i],b[i],path+"/"+str(i))
			if not mismatch.is_empty():return mismatch
	return path+" "+str(a)+" != "+str(b)
func compare_owned(old:Dictionary,s,e,label:String)->void:
	var fresh:Dictionary=s.snapshot(e)
	for field in ["inventory","external","reservations","jobs"]:
		check(equal_value(old.production[field],fresh.production[field]),label+" preserves production "+field)
	check(s.production.audit().valid,label+" real production audit")
	check(equal_value(old.camp,fresh.camp),label+" exact founder identity and location")
	check(old.construction.buildings.size()==fresh.construction.buildings.size(),label+" construction identity count")
	for i in old.construction.buildings.size():
		var before:Dictionary=old.construction.buildings[i]
		var after:Dictionary=fresh.construction.buildings[i]
		for field in ["id","definition_id","height_m","status","created_day","condition","stage_index","stage_labor","accepted_techs","construction_era"]:
			check(before[field]==after[field],label+" exact "+str(before.id)+" "+field)
		check(before.has("tiles")==after.has("tiles") and equal_value(before.get("tiles"),after.get("tiles")),label+" exact original tile footprint or absence")
		check(s.world.distance_m(float(before.lat),float(before.lon),float(after.lat),float(after.lon))<0.000001,label+" no geometry repositioning beyond submicrometre JSON normalization")
	check(e.husbandry.pens.is_empty() and e.husbandry.history.is_empty(),label+" no invented livestock from absent optional component")
	if old.has("research"):
		for field in ["earned","spent","last_day","purchased"]:
			check(equal_value(old.research[field],fresh.research[field]),label+" exact historical research "+field)
		check(s.research.points()==int(old.research.earned)-int(old.research.spent),label+" no research refund or duplicate award")
	else:
		check(s.research.points()==0 and s.current_techs()==ORIGINAL_NEOLITHIC_SKILLS,label+" only genuinely historical auto-unlocked technologies")
		check("research.outdoor_lighting" not in s.current_techs() and "research.surface_collection" not in s.current_techs() and "masonry.adobe" not in s.current_techs(),label+" no modern grants in old Neolithic snapshot")
	if old.has("citizen_money"):
		var money:Dictionary=fresh.citizen_money
		for field in ["start_day","last_day","treasury","cases","last_shifts"]:
			check(equal_value(old.citizen_money[field],money[field]),label+" preserves OriginCoin "+field)
		check(equal_value(old.citizen_money.accounts.keys(),money.accounts.keys()),label+" stable wallet IDs")
		for id in old.citizen_money.accounts:
			var wallet:Dictionary=old.citizen_money.accounts[id]
			var new_wallet:Dictionary=money.accounts[id]
			for field in wallet:
				if field in ["due","paid"]:
					for role in wallet[field]:check(wallet[field][role]==new_wallet[field].get(role,-1),label+" "+id+" "+field+" "+role)
				else:check(wallet[field]==new_wallet[field],label+" "+id+" "+field)
		if old.citizen_money.has("currency"):
			var old_currency:Dictionary=old.citizen_money.currency.duplicate(true);old_currency.tax_rate=0
			check(equal_value(old_currency,money.currency),label+" exact currency progression, public balance and purchases; former tax rate retired")
		else:
			check(money.currency.legacy and money.currency.stage==0 and money.currency.tax_rate==0 and money.currency.public_balance==0,label+" historical finite credit converted into legacy cloth currency, no free money")
	else:
		check(not s.money.purchase_state().active and fresh.citizen_money.accounts.is_empty() and fresh.citizen_money.treasury==0,label+" pre-currency remains barter")
	if not old.has("citizen_survival"):
		check(s.survival.start_day==int(old.construction.day) and s.survival.last_day==int(old.construction.day),label+" no retroactive survival")
		check(s.survival.ration_days==0 and s.survival.living_count()==30,label+" no invented rations/death")
func verify_legacy_capture()->void:
	var source:=FIXTURES+"legacy_livestock.json"
	var expected:="b93d72993754457edde7f3aaea3c271b016f05d660418a9a9ef4356cafbfa5b8"
	check(FileAccess.get_sha256(source)==expected,"Actual fdfe pre-husbandry capture fixture bytes")
	var read:=Session._read_verified_payload(source)
	check(read.code=="payload","Actual old capture checksum")
	if read.code!="payload":return
	var old:Dictionary=read.data
	check(not old.ecology.has("managed_livestock") and old.ecology.managed_receipts.size()==1,"Original writer has unique capture, no new pen ledger")
	var w=create_world(old)
	if w==null:check(false,"Old capture world");return
	# The historical writer deliberately used labelled finite fixture
	# supplies, never grants accepted by the ordinary playable save path.
	var public=Session.new()
	check(public.configure(w) and public.restore_file(source).is_empty(),"Ordinary player authority rejects development fixture supplies")
	var a=Session.new(true);var b=Session.new(true)
	check(a.configure(w) and b.configure(w),"Explicit historical QA session")
	var loaded:Dictionary=a.restore_file(source)
	var peer:Dictionary=b.restore_file(source)
	check(not loaded.is_empty() and not peer.is_empty(),"Current whole-session authority restores genuine old delivered animal")
	if loaded.is_empty() or peer.is_empty():return
	var e=loaded.ecology
	var id:="M:20261230:1";var receipt:="stray:SEED:20261230:38862:45602";var pen:="BUILD-00000001"
	# Original writer stored exact IEEE-754 actor values alongside JSON
	# decimals. Check the authoritative bit companion, not lossy JSON parse.
	var exact_actors:Dictionary=old.ecology.entities.duplicate(true)
	check(e._decode_precision(old.ecology,exact_actors)!=null,"Original historical actor precision sidecar validated")
	check(equal_value(e.snapshot().entities[id],exact_actors[id]) and equal_value(e.snapshot().precision,old.ecology.precision),"Exact historical animal identity, health, age, coordinates, bearing and biological state")
	check(equal_value(e.managed_receipts,old.ecology.managed_receipts),"Original admission receipt retained without duplication")
	check(e.husbandry.pen_for(receipt)==pen and e.husbandry.count(pen)==1,"Legacy receipt reconciles against exact existing home geometry immediately")
	check(e.husbandry.last_day==30 and e.husbandry.history.is_empty(),"No invented retrospective feed, products or days")
	check(equal_value(a.production.snapshot().inventory,old.production.inventory) and equal_value(a.production.snapshot().external,old.production.external) and equal_value(a.production.snapshot().reservations,old.production.reservations),"Migration changes no owned material or historical stock receipt")
	check(e.pasture_count(a.construction.get_instance(pen))==1 and e.pasture_view(a.construction.get_instance(pen)).animals==1,"Restored pen operational count and visible roster agree")
	check(advance(a,e,31,1) and advance(b,peer.ecology,31,128),"Advance original captured animal using different work budgets")
	check(e.husbandry.prepare(31,e,a.construction,a.production,["qa-keeper"],"Neolithic") and peer.ecology.husbandry.prepare(31,peer.ecology,b.construction,b.production,["qa-keeper"],"Neolithic"),"First actual managed daily provision after migration")
	check(e.husbandry.history.size()==1 and e.husbandry.last_day==31,"Only new day's livestock history created")
	var now:Dictionary=a.snapshot(e)
	check(equal_value(now,b.snapshot(peer.ecology)),"Old capture deterministic actual next-day upkeep")
	check(e.husbandry.prepare(31,e,a.construction,a.production,["qa-keeper"],"Neolithic") and equal_value(a.snapshot(e),now),"Replayed day cannot consume or credit a second time")
	check(a.production.audit().valid and e.husbandry.validate_owners(a.construction,e,a.production.snapshot(),31),"New stock and capture ownership conservation")
	var view:Dictionary=loaded.view.duplicate(true)
	var ledger=R.new()
	check(ledger.restore(view.virtual_region_state) and ledger.advance_to(31),"Old fixture region calendar advanced")
	view.virtual_region_state=ledger.snapshot()
	var destination:=BASE+"legacy_livestock.json"
	check(DirAccess.copy_absolute(source,destination)==OK and a.save(e,destination,view),"Migrated captured animal uses current real writer")
	check(FileAccess.get_sha256(destination+".prev")==expected,"Original animal generation preserved exactly")
	var restored=Session.new(true)
	check(restored.configure(w),"Restore current animal fixture")
	var reopened:Dictionary=restored.restore_file(destination)
	check(not reopened.is_empty(),"Current managed animal snapshot reload")
	if reopened.is_empty():return
	check(equal_value(restored.snapshot(reopened.ecology),now),"Current staged animal, receipt and ration survive save/resume exactly")
	var bad:=now.duplicate(true);bad["view"]=view
	bad.ecology.erase("managed_livestock")
	check(restored.load_snapshot(bad).is_empty(),"Cannot erase charged husbandry history from a current save")
	print("CITY_LEGACY_LIVESTOCK_EVIDENCE ",JSON.stringify({"identity":id,"receipt":receipt,"pen":pen,"day":31,"state_sha256":JSON.stringify(now,"",true,true).sha256_text(),"save_sha256":FileAccess.get_sha256(destination),"history":e.husbandry.history.size()}))

func run()->void:
	cleanup()
	for name in HASHES:
		var started:=Time.get_ticks_msec()
		var source:String=FIXTURES+name+".json"
		check(FileAccess.get_sha256(source)==HASHES[name],name+" exact historical writer bytes")
		var read:=Session._read_verified_payload(source)
		check(read.code=="payload",name+" actual valid checksum")
		if read.code!="payload":continue
		var old:Dictionary=read.data
		var w=create_world(old)
		check(w!=null and w.side_length_m==1500000,name+" exact historical map and flora/fauna revision")
		if w==null:continue
		var a=Session.new();var b=Session.new()
		check(a.configure(w) and b.configure(w),name+" current independent sessions")
		var loaded:Dictionary=a.restore_file(source)
		var peer:Dictionary=b.restore_file(source)
		check(not loaded.is_empty() and not peer.is_empty(),name+" restores authentic historical commit")
		if loaded.is_empty() or peer.is_empty():continue
		var e=loaded.ecology
		compare_owned(old,a,e,name)
		check(equal_value(loaded.view,old.view),name+" exact virtual position, region and HUD/calendar credit preserved")
		if old.view.has("city_journal"):
			var journal=Journal.new()
			check(journal.restore(loaded.view.city_journal,int(old.construction.day)) and equal_value(journal.snapshot(),old.view.city_journal),name+" historical HUD events restore")
		if name=="schema1_research":
			check(a.current_era()=="Copper Age" and a.research.historical_purchases.get("medicine_novice")==3 and a.research.purchased.medicine_novice==20,name+" historical school-earned points and old paid purchase date/cost retained")
		if name=="currency_catalog":
			check(a.current_era()=="Bronze Age" and a.money.purchase_state().stage_index==1 and a.money.purchase_state().tax_rate==0 and a.money.purchase_state().public_balance>0,name+" real historical tax balance preserved; no operative tax, metal OriginCoin")
			var def:Dictionary=a.construction.definition("LGT-000002")
			check(Playability.building(def,a.catalog,a.construction).get("status")=="reference_only",name+" formerly buildable exterior not misrepresented as operational now")
			check(a.construction.instance_count()==5,name+" previously built reference exterior retained")
		var day:=int(old.construction.day)+1
		check(advance(a,e,day,1) and advance(b,peer.ecology,day,128),name+" bounded next-day continuation with 1 vs 128 work budget")
		var now:Dictionary=a.snapshot(e)
		var other:Dictionary=b.snapshot(peer.ecology)
		check(equal_value(now,other),name+" exact deterministic owner snapshots across work budgets "+first_difference(now,other))
		var view:=view_for(a,loaded.view,day)
		check(not view.is_empty(),name+" updated coherent authoritative region/HUD view")
		var destination:String=BASE+name+".json"
		check(DirAccess.copy_absolute(source,destination)==OK,name+" original bytes copied to isolated save slot")
		check(a.save(e,destination,view),name+" actual current writer migration "+str(a.save_status))
		check(FileAccess.get_sha256(destination+".prev")==HASHES[name],name+" original historical generation preserved exactly")
		var restored=Session.new()
		check(restored.configure(w),name+" reload config")
		var reopened:Dictionary=restored.restore_file(destination)
		check(not reopened.is_empty(),name+" reload migrated current schema")
		if reopened.is_empty():continue
		var replayed:Dictionary=restored.snapshot(reopened.ecology)
		check(equal_value(replayed,now) and equal_value(reopened.view,view),name+" migrated state exact across save/resume "+first_difference(replayed,now)+" view "+first_difference(reopened.view,view))
		# Corrupt semantically coherent checksum to exercise validators, then verify refusal
		# cannot change already-loaded authoritative stock or simulation day.
		var bad:=now.duplicate(true);bad["view"]=view.duplicate(true)
		bad.erase("research")
		check(restored.load_snapshot(bad).is_empty() and equal_value(restored.snapshot(reopened.ecology),now),name+" refuse missing new research authority without altering live state")
		bad=now.duplicate(true);bad["view"]=view.duplicate(true)
		bad.view.virtual_position.region_id=-1
		check(restored.load_snapshot(bad).is_empty() and equal_value(restored.snapshot(reopened.ecology),now),name+" reject corrupted spatial identity without state mutation")
		if view.has("city_journal"):
			bad=now.duplicate(true);bad["view"]=view.duplicate(true);bad.view.erase("city_journal")
			check(restored.load_snapshot(bad).is_empty(),name+" reject half-present HUD snapshot")
		var note:Dictionary={"fixture":name,"day":day,"save_sha256":FileAccess.get_sha256(destination),"state_sha256":JSON.stringify(now,"",true,true).sha256_text(),"elapsed_ms":Time.get_ticks_msec()-started,"receipts":now.production.external.size()+now.production.reservations.size()}
		print("CITY_LEGACY_MIGRATION_EVIDENCE ",JSON.stringify(note))
		if name=="currency_catalog":
			# A crashed current generation must not silently roll back money or
			# technology state. Recovery preserves the historical fallback.
			var corrupted:=FileAccess.open(destination,FileAccess.WRITE)
			corrupted.store_string(JSON.stringify({"sha256":"broken","payload":"{}"}));corrupted.close()
			var damaged_sha:=FileAccess.get_sha256(destination)
			check(restored.restore_file(destination).is_empty() and restored.save_status.get("previous_available")==true,name+" explicit recovery required")
			check(equal_value(restored.snapshot(reopened.ecology),now),name+" failed load did not mutate current owners")
			check(not restored.save(reopened.ecology,destination,view),name+" normal save protects unreadable committed current")
			var recovered:Dictionary=restored.restore_previous(destination)
			check(not recovered.is_empty() and recovered.restore_generation=="previous",name+" explicit exact historical previous restore")
			if not recovered.is_empty():
				check(restored.money.purchase_state().stage_index==1 and restored.money.purchase_state().tax_rate==0,name+" recovered money state")
				check(restored.save_recovered(recovered.ecology,destination,recovered.view),name+" explicit recovered save")
				var damaged_preserved:=false
				for file in DirAccess.open("user://").get_files():
					if file.begins_with("qa_city_legacy_currency_catalog.json") and FileAccess.get_sha256("user://"+file)==damaged_sha:damaged_preserved=true
				check(damaged_preserved,name+" damaged bytes preserved for diagnosis")
	verify_legacy_capture()
	cleanup()
	print("CITY_LEGACY_MIGRATION_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
