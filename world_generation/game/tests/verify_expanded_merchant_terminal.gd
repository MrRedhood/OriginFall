extends "res://game/tests/verify_caravan_terminal_trade.gd"
## Verify schema2 arrival history upgrades to schema3 through a second real
## paid, occupied, finite cargo trip using the newly traded branch commodity.
const NEW_CARGO:="oak_branch"
const EXPANDED_SAVE="user://qa_expanded_terminal_trade.json"

func _advance_peer_branch()->bool:
	if session.production.available(NEW_CARGO)>=40:return true
	var phase:=float(posmod(world.world_seed,1000003))*TAU/1000003.0
	var vw=world.render_snapshot()
	for z in range(800000,1400000,5000):
		for i in range(5):
			var bank:float=(i+.5)*float(world.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			var dry:Array=world.from_global_meters(bank+100,z);vw.set_anchor(dry[0],dry[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in vw.natural_instances(Vector2i(x,zz),180+_day()):
						if item.asset!="PLT-000026" or seen.has(item.id):continue
						var r:Dictionary=session.gather_selected_loose(ecology,item,NEW_CARGO,item.lat,item.lon)
						if r.ok:gather_checks+=1;seen[item.id]=true
						if session.production.available(NEW_CARGO)>=40:return true
	return false

func verify_expanded_terminal(peer,restored:Dictionary,day:int)->bool:
	var original=session;var prior_ecology=ecology;var prior_view:Dictionary=view
	var old:Dictionary=original.player_trade.snapshot()
	if not _require(old.schema==2 and old.rows.size()==2 and equal_value(peer.player_trade.snapshot(),old),"Exact old-five schema2 terminal trade and arrival history"):return false
	session=peer;ecology=restored.ecology;view=restored.view;session.set_site_async_generation(false)
	# A second actual carrier from the real loading depot, while the first
	# remains at the destination. No teleportation, no free stock or return.
	if not _require(_advance_peer_branch(),"Actual further seeded oak branch gathering for carrier and new traded cargo"):return false
	var assembled:Dictionary=session.command_haul({"api":1,"action":"haul_assemble","depot":source_id,"type":Assets.BARROW,"serial":2},source_site.lat,source_site.lon,_day())
	if not _require(assembled.ok,"Second actual paid barrow at original loading depot"):return false
	var carrier:String=assembled.vehicle.id
	for i in range(8):
		if session.haul.vehicles[carrier].status=="ready":break
		if not _next():return false
	if not _require(session.haul.vehicles[carrier].status=="ready","Second legitimate carrier completed with named labor"):return false
	var cache:Dictionary=session.construction.local_cache_view(source_id,source_site.lat,source_site.lon,_day())
	var lot:Dictionary=session.command_local_cache({"api":1,"action":"cache_deposit","instance_id":source_id,"resource_id":NEW_CARGO,"units":24,"serial":cache.next_serial},source_site.lat,source_site.lon,_day())
	if not _require(lot.ok,"Actual newly tradable 24 branches owned and escrowed"):return false
	var raw:Dictionary={"api":1,"action":"haul_request","source":source_id,"destination":target_id,"lot_id":lot.receipt,"vehicle_id":carrier,"serial":2}
	var dispatched:Dictionary=session.command_haul(raw,source_site.lat,source_site.lon,_day())
	if not _require(dispatched.ok,"Real second regional convoy without currency toll"):return false
	var job:String=dispatched.job.id
	for i in range(12):
		if session.haul.jobs[job].status=="delivered":break
		if not _next():return false
	if not _require(session.haul.jobs[job].status=="delivered" and session.haul.jobs[job].regional.loss_units==0,"Actual 12 km second convoy completed with distinct named shift receipts"):return false
	var new_day:int=_day();var row:Dictionary=session.haul.jobs[job]
	var v:Dictionary=session.material_trade_view(target_id,target_site.lat,target_site.lon,new_day)
	if not _require(v.ok and v.rows.filter(func(r):return r.id==NEW_CARGO)[0].merchant==0 and not session.material_trade_quote(target_id,"buy",NEW_CARGO,1,target_site.lat,target_site.lon,new_day).ok,"Existing merchant credits cannot invent newly tradable branch stock"):return false
	check(not session.material_trade_quote(target_id,"sale",NEW_CARGO,24,target_site.lat,target_site.lon,new_day).ok,"Held actual new cargo not sellable before real retrieval")
	var owned:int=session.production.available(NEW_CARGO)
	if not _require(session.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":target_id,"lot_id":row.delivery_receipt},target_site.lat,target_site.lon,new_day).ok and session.production.available(NEW_CARGO)==owned+24,"Retrieve exact owned newly tradable branch cargo"):return false
	var q:Dictionary=session.material_trade_quote(target_id,"sale",NEW_CARGO,24,target_site.lat,target_site.lon,new_day)
	if not _require(q.ok and q.arrival==job and q.amount==24 and q.serial==3 and session.command_material_trade(_trade_command(q),target_site.lat,target_site.lon,new_day).ok and session.money.public_balance==56 and session.production.available(NEW_CARGO)==owned,"Actual new regional cargo sale consumes owned units and transfers only partner OriginCoin"):return false
	check(not session.material_trade_quote(target_id,"sale",NEW_CARGO,24,target_site.lat,target_site.lon,new_day).ok,"New expanded commodity arrival cannot be reused")
	q=session.material_trade_quote(target_id,"buy",NEW_CARGO,3,target_site.lat,target_site.lon,new_day)
	if not _require(q.ok and q.arrival==job and q.amount==6 and q.serial==4 and session.command_material_trade(_trade_command(q),target_site.lat,target_site.lon,new_day).ok and session.money.public_balance==50 and session.money.treasury==11950 and session.production.available(NEW_CARGO)==owned+3,"Actual finite newly tradable goods purchase returns exactly three branches"):return false
	var mixed:Dictionary=session.player_trade.snapshot()
	check(mixed.schema==3 and mixed.rows.size()==4 and equal_value(mixed.rows.slice(0,2),old.rows) and mixed.rows[2].arrival==job and mixed.rows[3].arrival==job,"Schema3 preserves both exact historical schema2 terminal arrival rows")
	check(session.production.reservation(Trade.receipt("sale",3,target_id,job)).requirements=={NEW_CARGO:24} and session.production.snapshot().external[Trade.receipt("buy",4,target_id,job)].quantity==3,"Exact typed new commodity stock and route receipt identities")
	v=session.material_trade_view(target_id,target_site.lat,target_site.lon,new_day)
	check(v.rows.filter(func(r):return r.id==NEW_CARGO)[0].merchant==21 and v.rows.filter(func(r):return r.id==CARGO)[0].merchant==54 and v.rows.filter(func(r):return r.id=="cobble")[0].merchant==32 and session.production.audit().valid and session.money.audit().valid,"Shared merchant retains exact old and new physical stocks, no new pool")
	if not _require(session.save(ecology,EXPANDED_SAVE,view),"Actual checksummed schema3 mixed regional commerce save "+str(session.save_status)):return false
	var review=Session.new();review.configure(world);var actual:Dictionary=review.restore_file(EXPANDED_SAVE)
	if not _require(not actual.is_empty(),"Ordinary schema3 mixed historical arrival restore"):return false
	var full:Dictionary=session.snapshot(ecology);var loaded:Dictionary=review.snapshot(actual.ecology)
	for key in ["player_material_trade","local_haul","production","citizen_money","citizen_careers"]:check(equal_value(full[key],loaded[key]),"Exact expanded restored authority "+key)
	check(same_world(full,loaded),"Full actual expanded city equal excluding only submicrometre lat/lon normalization")
	var read:=Session._read_verified_payload(EXPANDED_SAVE)
	for schema in [1,2]:
		var forged:Dictionary=read.data.duplicate(true);forged.player_material_trade.schema=schema
		check(review.load_snapshot(forged).is_empty(),"Reject expanded commodity under old receipt schema "+str(schema))
	var wrong:Dictionary=read.data.duplicate(true);wrong.player_material_trade.rows[2].arrival=old.rows[0].arrival
	check(review.load_snapshot(wrong).is_empty() and equal_value(review.snapshot(actual.ecology),loaded),"Reject recasting a new trade as prior genuine terminal arrival; preserve actual state")
	# Direct owner restore is transactional as well as the outer save reader.
	# A malformed first receipt must not erase the derived one-sale index.
	var direct_before:Dictionary=review.player_trade.snapshot();var sales_before:Dictionary=review.player_trade._used_arrival_sales.duplicate()
	var invalid_direct:Dictionary=direct_before.duplicate(true);invalid_direct.rows[0].amount+=1
	check(not review.player_trade.restore(invalid_direct,new_day,loaded.production) and equal_value(review.player_trade.snapshot(),direct_before) and review.player_trade._used_arrival_sales==sales_before and sales_before.size()==2,"Direct malformed restore preserves both exact history and one-use arrival protection")
	check(review.player_trade.restore(direct_before,new_day,loaded.production) and review.player_trade._used_arrival_sales==sales_before,"Valid direct restore derives the same one-use arrival protection")
	check(equal_value(original.player_trade.snapshot(),old),"Independent proof peer preserves original schema2 game")
	print("EXPANDED_MERCHANT_TERMINAL_QA checks=",checks," failures=",failures," day=",new_day," job=",job," new=oak_branch sold24 bought3 player=50 merchant=11950 state_sha256=",JSON.stringify(full,"",true,true).sha256_text())
	review.close_site_clearance();session=original;ecology=prior_ecology;view=prior_view;return failures==0
