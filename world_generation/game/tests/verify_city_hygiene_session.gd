extends "res://game/tests/verify_city_communal_leisure_session.gd"
const HygieneCatalog=preload("res://game/scripts/city_hygiene_catalog.gd")
func run()->void:
	var w:=Virtual.new()
	ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded V2 world")
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual seeded ecology")
	var s:=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Actual full V2 session catalog")
	var count:int=s.definitions.records.size();var prior_count:=688
	ck(count>=691 and s.definitions.records.slice(prior_count,prior_count+HygieneCatalog.IDS.size()).map(func(d):return d.id)==HygieneCatalog.IDS and prior_count in s.definitions.compatible_prefix_counts,"Exact prior construction fingerprint prefix")
	var camp:=_safe_camp(w)
	ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and s.hygiene!=null,"Actual founding camp, no synthetic population or stock")
	if camp.is_empty():quit(1);return
	var prior:Dictionary=s.definitions.duplicate(true);prior.records.resize(prior_count);prior.compatible_prefix_counts=prior.compatible_prefix_counts.filter(func(n):return n<prior_count)
	var old_owner:=Construction.new();var old_stock:=Stock.new(s.catalog)
	ck(old_stock.restore(s.production.snapshot()) and old_owner.configure(w,old_stock,prior,0,2),"Actual previous owner")
	old_owner.assign_camp(camp)
	var old:Dictionary=_checkpoint(w,s,e);old.erase("hygiene_care");old.construction.catalog_fingerprint=old_owner.catalog_fingerprint()
	# Prior published catalog has one fewer recipe and no hygiene owner;
	# regenerate its exact production catalog fingerprint via immutable
	# registered compatibility metadata, not a guessed hash.
	# The current fixture knows only the actual source catalog; old
	# construction migration still proves exact prefix and no invented visits.
	# Production restore has separate exact parent-digest fixtures.
	var migrated:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(old,"",true,true)))
	ck(not migrated.is_empty() and s.hygiene.synchronized(0) and s.hygiene.expected_reservation_ids().is_empty(),"Prior construction catalog/owner migrates without fabricated service")
	if migrated.is_empty():quit(1);return
	e=migrated.ecology;day_to(e,s,1)
	ck(s.synchronized(1) and s.hygiene.synchronized(1) and s.hygiene.benefits().is_empty(),"Actual no-service day fully synchronized")
	var current:=_checkpoint(w,s,e)
	ck(s.sewer!=null and s.sewer.snapshot().is_empty() and not current.has("wastewater"),"Legacy settlement gets inert owner without new ledger entries")
	for kind in s.sewer.TYPES:
		var family:String=s.construction.research_family(kind)
		print("AS_U03_GATE ",kind," ",family," ",s.construction.definition(kind).techs)
		ck(not family.is_empty(),"Actual endpoint research family")
	var bad:=current.duplicate(true)
	bad.wastewater={"schema":1,"history":[]}
	ck(s.load_snapshot(bad).is_empty() and _checkpoint(w,s,e)==current,"Malformed utility fails before mutation")
	ck(not s.command({"api":1,"action":"install_sewer","source":"x","lift":"y","yard":"z"},1).ok and not s.command({"api":1,"action":"disconnect_sewer"},1).ok and _checkpoint(w,s,e)==current,"No premature installation or free pipe refund")
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(current,"",true,true)))
	ck(not restored.is_empty() and s.hygiene.snapshot()==current.hygiene_care and s.production.audit().valid,"Actual combined current full save exact restore")
	if restored.is_empty():quit(1);return
	e=restored.ecology;day_to(e,s,2)
	var target:=_checkpoint(w,s,e)
	var replay:Dictionary=s.load_snapshot(current)
	ck(not replay.is_empty(),"Actual checkpoint replay begins")
	if replay.is_empty():quit(1);return
	e=replay.ecology;day_to(e,s,2)
	ck(JSON.stringify(_checkpoint(w,s,e),"",true,true)==JSON.stringify(target,"",true,true),"Exact deterministic complete next day")
	print("CITY_HYGIENE_SESSION_QA checks=",checks," failures=",failures," predecessor=",prior_count," active=",count)
	quit(1 if failures else 0)
