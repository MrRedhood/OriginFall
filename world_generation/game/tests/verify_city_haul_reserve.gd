extends "res://game/tests/verify_city_local_haul.gd"
## The retained floor is a one-shipment admission check, not a new persistent
## reserve authority. The existing cache/haul ledgers remain the only owners.
func run()->void:
	catalog=Catalog.new()
	def_data=Assets.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var stock:=Production.new(catalog);var owner=make(world,stock)
	var src:=depot(owner,stock,Assets.LOADING,0)
	var dst:=depot(owner,stock,Assets.TERMINAL,140)
	if src.is_empty() or dst.is_empty():quit(1);return
	var haul:=Haul.new(world,stock,owner,owner._basket_storage)
	var carriers:Array=[]
	for n in range(1,3):
		for id in Assets.vehicle(Assets.SLEDGE).materials:
			check(stock.credit_external(id,int(Assets.vehicle(Assets.SLEDGE).materials[id]),"fixture:reserve:carrier:%d:%s"%[n,id]),"Finite paid assembly input")
		var made:Dictionary=haul.assemble(src,Assets.SLEDGE,0,0,owner.current_day(),n,techs,"Stone Age")
		check(made.ok,"Real paid sledge")
		carriers.append(made.vehicle.id)
		step(owner,haul,["porter:%d"%n])
	var first:=deposit(owner,stock,src,"river_gravel",12,"reserve-a")
	var second:=deposit(owner,stock,src,"river_gravel",12,"reserve-b")
	deposit(owner,stock,src,"river_gravel",5,"reserve-tail")
	deposit(owner,stock,src,"river_pebble",24,"other")
	var day:int=owner.current_day()
	var original_stock:Dictionary=stock.snapshot()
	var original_jobs:Dictionary=haul.snapshot()
	for invalid in [-1,321,1.5,"5",true,null,INF,NAN]:
		check(not haul.haul_quote(src,dst,first,carriers[0],0,0,day,null,invalid).ok,"Reject invalid floor")
		check(not haul.request(src,dst,first,carriers[0],0,0,day,1,null,invalid).ok,"Reject invalid command floor")
	check(not haul.haul_quote(src,dst,first,carriers[0],0,0,day,null,18).ok,"Other resource not counted")
	check(not haul.request(src,dst,first,carriers[0],0,0,day,1,null,18).ok,"Insufficient reserve refuses booking")
	check(stock.snapshot()==original_stock and haul.snapshot()==original_jobs and owner.local_cache_view(dst,0,0,day).incoming==0,"Invalid guards leave no fees, serials, locks or receipts")
	var q:Dictionary=haul.haul_quote(src,dst,first,carriers[0],0,0,day,null,17)
	check(q.ok and q.retained_after==17 and q.retain_units==17,"Exact available source projection")
	check(haul.request(src,dst,first,carriers[0],0,0,day,1,null,17).ok,"Accept equality at source floor")
	var stale:Dictionary=haul.haul_quote(src,dst,second,carriers[1],0,0,day,null,6)
	check(not stale.ok and "5 unlocked units" in stale.reason,"Locked first shipment cannot inflate second available stock")
	check(not haul.request(src,dst,second,carriers[1],0,0,day,2,null,6).ok,"Second guard prevents accidental depletion after first booking")
	check(haul.request(src,dst,second,carriers[1],0,0,day,2,null,5).ok,"Second carrier can send another genuinely available lot")
	check(owner._basket_storage.haul_unlocked_units(src,"river_gravel")==5 and owner.local_cache_view(dst,0,0,day).incoming==24,"Exactly five unlocked retained and 24 destination slots claimed")
	var peers:=load_peer(owner,stock,haul)
	check(peers[0]._basket_storage.haul_unlocked_units(src,"river_gravel")==5,"Restore derives both locks without new schema")
	for i in 3:
		step(owner,haul,["porter:1","porter:2"]);step(peers[0],peers[2],["porter:1","porter:2"])
	check(haul.jobs["HAUL-00000001"].status=="delivered" and haul.jobs["HAUL-00000002"].status=="delivered","Two actual journeys finish only after named work")
	check(owner._basket_storage.haul_unlocked_units(src,"river_gravel")==5 and owner._basket_storage.haul_unlocked_units(dst,"river_gravel")==24,"Real retained and delivered stock, no teleport/duplicate")
	check(stock.audit().valid and stock.snapshot()==peers[1].snapshot() and haul.snapshot()==peers[2].snapshot(),"Exact continuation after save with genuine stock conservation")
	print("CITY_HAUL_RESERVE_QA checks=",tested," failures=",failed," retained=5 delivered=24")
	quit(1 if failed else 0)
