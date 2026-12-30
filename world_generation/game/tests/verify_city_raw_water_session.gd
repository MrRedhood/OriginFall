extends "res://game/tests/verify_city_communal_leisure_session.gd"
const RawCatalog=preload("res://game/scripts/city_raw_water_catalog.gd")
func run()->void:
	var w:=Virtual.new()
	ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded V2 virtual world")
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual ecology authority")
	var s:=Session.new();ck(s.configure(w) and s.ensure_gathering(e) and s.raw_tanks!=null,"Actual configured raw-water authority")
	var count:int=s.definitions.records.size();var prior_count:=677
	ck(s.definitions.records.slice(prior_count,681).map(func(d):return d.id)==RawCatalog.IDS and prior_count in s.definitions.compatible_prefix_counts,"Exact prior catalog prefix plus four water facilities")
	var camp:=_safe_camp(w)
	ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Actual founding camp, no synthetic stock")
	if camp.is_empty():quit(1);return
	var old_catalog:Dictionary=s.definitions.duplicate(true)
	old_catalog.records.resize(prior_count);old_catalog.compatible_prefix_counts=old_catalog.compatible_prefix_counts.filter(func(n):return n<prior_count)
	var old_owner:=Construction.new();var old_stock:=Stock.new(s.catalog)
	ck(old_stock.restore(s.production.snapshot()) and old_owner.configure(w,old_stock,old_catalog,0,2),"Exact previous production and construction catalog")
	old_owner.assign_camp(camp)
	var previous:=_checkpoint(w,s,e);previous.erase("raw_water_tanks");previous.erase("outdoor_lighting");previous.construction.catalog_fingerprint=old_owner.catalog_fingerprint()
	var migrated:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(previous,"",true,true)))
	ck(not migrated.is_empty() and s.raw_tanks.synchronized(0) and s.raw_tanks.expected_reservation_ids().is_empty(),"Previous exact session without tanks restores cleanly")
	if migrated.is_empty():quit(1);return
	e=migrated.ecology
	day_to(e,s,1)
	ck(s.synchronized(1) and s.raw_tanks.synchronized(1),"Actual raw-water daily service synchronized without transfers")
	var now:=_checkpoint(w,s,e)
	ck(now.has("raw_water_tanks") and now.raw_water_tanks.serial==0,"Raw-water state persisted without fictional stock")
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(now,"",true,true)))
	ck(not restored.is_empty() and s.raw_tanks.snapshot()==now.raw_water_tanks and s.production.audit().valid,"Current combined JSON checkpoint exact restoration")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	day_to(e,s,2)
	var target:=_checkpoint(w,s,e)
	var replay:Dictionary=s.load_snapshot(now)
	ck(not replay.is_empty(),"Exact current checkpoint replay")
	if replay.is_empty():quit(1);return
	e=replay.ecology;day_to(e,s,2)
	ck(JSON.stringify(_checkpoint(w,s,e),"",true,true)==JSON.stringify(target,"",true,true),"Deterministic actual next-day continuation")
	print("CITY_RAW_WATER_SESSION_QA checks=",checks," failures=",failures," predecessor=",prior_count," active=",count)
	quit(1 if failures else 0)
