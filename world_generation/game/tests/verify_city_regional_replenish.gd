extends "res://game/tests/verify_city_regional_haul.gd"

func run()->void:
	var started:=Time.get_ticks_msec()
	real_world=Virtual.new()
	check(real_world.configure_virtual(SEED),"Actual deterministic 1500km virtual world")
	catalog=Catalog.new()
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Assets.expand(base)
	var stock=Production.new(catalog);var owner=make(real_world,stock,0,16)
	var match_site:=find_corridor(owner)
	check(not match_site.is_empty(),"Actual dry bounded route survey between distinct real 10km regions")
	if match_site.is_empty():quit(1);return
	source_id=_build(owner,stock,Assets.LOADING,match_site.source)
	destination_id=_build(owner,stock,Assets.TERMINAL,match_site.destination)
	if source_id.is_empty() or destination_id.is_empty():quit(1);return
	check(advance(owner,20,128,true) and owner.is_operational(source_id) and owner.is_operational(destination_id),"Both real authored depot types now operational")
	var src:Dictionary=owner.get_instance(source_id);var dst:Dictionary=owner.get_instance(destination_id)
	source_geo=[src.lat,src.lon];destination_geo=[dst.lat,dst.lon]
	var geometry:=Route.corridor(real_world,src,dst)
	check(not geometry.is_empty() and int(geometry.distance_m)>10000 and int(geometry.source_region)!=int(geometry.destination_region),"Actual tile-snapped remote depots retain surveyed corridor")
	if geometry.is_empty():quit(1);return
	var haul=Haul.new(real_world,stock,owner,owner._basket_storage)
	var camp:=Camp.new();camp.populate(src.lat,src.lon)
	var survival:=Survival.new(real_world,stock,owner,camp)
	var registry:=Registry.new();registry.people=survival.all_residents();registry.day=owner.current_day()
	var careers:=Careers.new(real_world,owner);var money:=Money.new(real_world,owner)
	check(careers.restore(null,registry.day,registry) and money.restore(null,registry.day,registry,careers,null,null,haul),"Start actual named owners in barter without phantom work/coins")
	var carriers:Array=[]
	for n in range(1,4):carriers.append(_carrier(owner,stock,haul,n))
	if carriers.has(""):quit(1);return
	for i in 2:
		if not _day(owner,haul,careers,money,registry):quit(1);return
	check(carriers.all(func(id):return haul.vehicles[id].status=="ready"),"All three real paid carriers assembled by willing citizens")
	var wood:=_load_lot(owner,stock,source_id,"oak_branch",12,"policy-first")
	_load_lot(owner,stock,source_id,"oak_branch",12,"policy-second")
	_load_lot(owner,stock,source_id,"oak_branch",5,"policy-tail")
	var day:int=owner.current_day()
	check(haul.set_regional_replenishment(source_id,destination_id,"oak_branch",12,5,0,src.lat,src.lon,day,money).ok,"Explicit barter-era zero fee policy")
	check(haul.snapshot().schema==Haul.REGIONAL_REPLENISH_SCHEMA and haul.jobs.is_empty(),"Schema4 policy without instant shipment")
	var key:String=haul._rule_key(source_id,destination_id,"oak_branch")
	var peer:=_peer(owner,stock,haul,careers,money,registry)
	if peer.is_empty():quit(1);return
	check(haul.regional_policy_money_valid(money) and not haul.regional_policy_money_valid(null),"Actual money boundary required even in barter")
	for field in ["fee_cap","last_checked_day","created_day","resource","target","retain"]:
		var bad:Dictionary=haul.snapshot();bad.replenishment[key][field]="forged"
		check(not peer.haul.restore(bad,day),"Reject corrupted regional policy "+field)
	var invalid:Dictionary=haul.snapshot();invalid.replenishment[key].last_checked_day=day+1
	check(not peer.haul.restore(invalid,day),"Reject future checked day")
	check(peer.haul.snapshot()==haul.snapshot(),"Failed validation leaves recovered owner unchanged")
	check(_day(owner,haul,careers,money,registry,64,true),"Actual day with no haul crew")
	haul.schedule_regional_replenishment(owner.current_day()-1,money)
	check(haul.jobs.is_empty(),"Stale day cannot reserve or mutate")
	haul.schedule_regional_replenishment(owner.current_day(),money)
	var id: String="HAUL-00000001"
	check(haul.jobs.size()==1 and haul.jobs[id].source_lot==wood and haul.jobs[id].status=="queued" and haul.jobs[id].regional.fee_amount==0,"First genuine escrow without fabricated money or travel")
	check(haul.storage.haul_unlocked_units(source_id,"oak_branch")==17 and haul.storage.haul_unlocked_units(destination_id,"oak_branch")==0,"Only real whole lot locked, no instant arrival")
	check(_day(owner,haul,careers,money,registry,64,true),"No named worker day leaves cargo queued")
	haul.schedule_regional_replenishment(owner.current_day(),money)
	check(haul.jobs.size()==1 and haul.jobs[id].status=="queued" and haul.vehicles[carriers[1]].location==source_id and haul.vehicles[carriers[1]].active_job=="","Incoming target covered despite second idle carrier and source surplus")
	for i in range(12):
		if haul.jobs[id].status=="delivered":break
		check(_day(owner,haul,careers,money,registry),"Actual named journey advances")
		haul.schedule_regional_replenishment(owner.current_day(),money)
	check(haul.jobs[id].status=="delivered" and haul.vehicles[carriers[0]].location==destination_id and haul.jobs.size()==1,"No automatic empty return or duplicate booking")
	check(haul.storage.haul_unlocked_units(source_id,"oak_branch")==17 and haul.storage.haul_unlocked_units(destination_id,"oak_branch")==12 and stock.audit().valid and money.audit().valid,"Exact source, destination, stock and money at completion")
	var completed:=_peer(owner,stock,haul,careers,money,registry)
	check(not completed.is_empty(),"Completed regional policy with remaining actual carrier restores")
	check(haul.remove_replenishment(key,owner.current_day()).ok and haul.snapshot().schema==Haul.REGIONAL_SCHEMA,"Stop rule preserves prior trips and old regional schema")
	print("CITY_REGIONAL_REPLENISH_QA checks=",tested," failures=",failed," elapsed_ms=",Time.get_ticks_msec()-started)
	quit(1 if failed else 0)
