extends "res://game/tests/verify_city_communal_leisure_session.gd"
const Shops=preload("res://game/scripts/city_snack_market_catalog.gd")
const Public=preload("res://game/scripts/city_civic_variant_catalog.gd")
func run()->void:
	var w:=Virtual.new();ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded V2 terrain")
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual ecology authority")
	var s:=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Actual V2 full configured workshop")
	var count:int=s.definitions.records.size();var prior_count:=745
	var extensions:Array=s.definitions.records.slice(750,2360)
	ck(count==(2364+2+int(preload("res://game/scripts/city_census_office.gd").enabled())+int(preload("res://game/scripts/city_grain_elevator.gd").enabled())+int(preload("res://game/scripts/city_manual_reserve_depot.gd").enabled())+int(preload("res://game/scripts/city_glass_workshop.gd").enabled())+int(preload("res://game/scripts/city_segmented_raw_tank.gd").enabled())+int(preload("res://game/scripts/city_seed_bank.gd").enabled())+int(preload("res://game/scripts/city_wood_tool_workshop.gd").enabled())+int(preload("res://game/scripts/city_wood_tub_workshop.gd").enabled())+int(preload("res://game/scripts/city_cobbler_workshop.gd").enabled())) and 2362 in s.definitions.compatible_prefix_counts and s.definitions.records.slice(2362,2364).map(func(d):return d.id)==["BLD-930003","BLD-930004"] and 2360 in s.definitions.compatible_prefix_counts and s.definitions.records.slice(2360,2362).map(func(d):return d.id)==["BLD-930001","BLD-930002"] and 2361 in s.definitions.compatible_prefix_counts and extensions.size()==1610 and extensions.all(func(row):return row.has("exterior_style")) and 750 in s.definitions.compatible_prefix_counts and 735 in s.definitions.compatible_prefix_counts and 745 in s.definitions.compatible_prefix_counts and 747 in s.definitions.compatible_prefix_counts and s.definitions.records.slice(745,747).map(func(d):return d.id)==Public.PUBLIC_LEISURE_IDS and s.definitions.records.slice(747,750).map(func(d):return d.id)==Shops.SPECIALTY_IDS,"Exact previous catalog prefix plus two public venues, three specialty storefronts and appended exterior plans")
	var camp:=_safe_camp(w)
	ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and s.snack_market!=null and not s.money.active(),"Actual 30-person barter-era arrival")
	if camp.is_empty():quit(1);return
	var prior:Dictionary=s.definitions.duplicate(true);prior.records.resize(prior_count);prior.compatible_prefix_counts=prior.compatible_prefix_counts.filter(func(n):return n<prior_count)
	var old_owner:=Construction.new();var old_stock:=Stock.new(s.catalog)
	ck(old_stock.restore(s.production.snapshot()) and old_owner.configure(w,old_stock,prior,0,2),"Exact earlier construction owner")
	old_owner.assign_camp(camp)
	var old:Dictionary=_checkpoint(w,s,e);old.construction.catalog_fingerprint=old_owner.catalog_fingerprint()
	var migrated:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(old,"",true,true)))
	ck(not migrated.is_empty() and s.snack_market.synchronized(0) and s.snack_market.expected_money_receipts().is_empty(),"Previous exact 745-catalog save with market owner migrates without invented coins, staff or stock")
	if migrated.is_empty():quit(1);return
	e=migrated.ecology
	day_to(e,s,1)
	ck(s.synchronized(1) and s.snack_market.synchronized(1) and s.snack_market.sales_on_day(1).is_empty() and not s.money.active(),"Actual complete first barter-era day, no fabricated market")
	var current:=_checkpoint(w,s,e)
	ck(current.has("snack_market") and not current.citizen_money.has("market_payments") and int(current.citizen_money.schema)<7 and int(current.citizen_careers.schema)<6,"Current no-market checkpoint retains established older money/career schema")
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(current,"",true,true)))
	ck(not restored.is_empty() and s.snack_market.snapshot()==current.snack_market and s.money.audit().valid,"Actual current complete JSON checkpoint exact restore")
	if restored.is_empty():quit(1);return
	e=restored.ecology;day_to(e,s,2)
	var target:=_checkpoint(w,s,e)
	var replay:Dictionary=s.load_snapshot(current)
	ck(not replay.is_empty(),"Exact current checkpoint replay")
	if replay.is_empty():quit(1);return
	e=replay.ecology;day_to(e,s,2)
	ck(JSON.stringify(_checkpoint(w,s,e),"",true,true)==JSON.stringify(target,"",true,true) and s.production.audit().valid and s.money.audit().valid,"Actual deterministic full next-day continuation")
	print("CITY_SPECIALTY_PUBLIC_SESSION_QA checks=",checks," failures=",failures," predecessor=",prior_count," active=",count)
	quit(1 if failures else 0)
