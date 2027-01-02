extends "res://game/tests/verify_city_regional_session.gd"
## Authentic historical start, real finite gathered materials, ordinary
## paid depots/carrier and regional delivery. One finite merchant ledger.
const Trade=preload("res://game/scripts/city_player_material_trade.gd")
const Desk=preload("res://game/ui/material_trade_panel.gd")
const CompactPanel=preload("res://game/scripts/construction_panel.gd")
const CompactGeometry=preload("res://game/scripts/physical_screen_geometry.gd")
const TRADE_SAVE="user://qa_caravan_terminal_trade.json"
const CARGO:="common_reed_fiber"

func _extra_fiber()->bool:
	var phase:=float(posmod(world.world_seed,1000003))*TAU/1000003.0
	var vw=world.render_snapshot()
	for z in range(800000,1400000,5000):
		for i in range(5):
			var bank:float=(i+.5)*float(world.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			var dry:Array=world.from_global_meters(bank+100,z);vw.set_anchor(dry[0],dry[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in vw.natural_instances(Vector2i(x,zz),180+_day()):
						if seen.has(item.id) or item.asset!="PLT-000171":continue
						var r:Dictionary=session.gather_selected_loose(ecology,item,CARGO,item.lat,item.lon)
						if r.ok:gather_checks+=1;seen[item.id]=true
						if session.production.available(CARGO)>=100:return true
	return session.production.available(CARGO)>=100

func _paid(instance:String)->bool:
	var row:Dictionary=session.construction.get_instance(instance)
	if not session.construction.is_operational(instance):return false
	var definition:Dictionary=session.construction.definition(row.definition_id)
	for i in definition.stages.size():
		var r:Dictionary=session.production.reservation("build:"+instance+":stage:"+str(i))
		if r.get("status")!="consumed" or r.get("requirements")!=definition.stages[i].materials:return false
	return true

func _trade_command(q:Dictionary)->Dictionary:
	var out:Dictionary={"api":1,"action":"confirm_material_trade","instance_id":q.instance_id,"kind":q.kind,"resource":q.resource,"units":q.units,"amount":q.amount,"serial":q.serial,"day":q.day}
	if q.has("arrival"):out["arrival"]=q.arrival
	return out

func _select(button:OptionButton,id:String)->bool:
	for i in button.item_count:
		if button.get_item_metadata(i)==id:button.select(i);button.item_selected.emit(i);return true
	return false

# The inherited historical world canonicalizes saved lat/lon at restore;
# compare those coordinates only within 1e-12 radians (~micrometres at this
# virtual-map scale), all quantities, IDs, jobs and money remain exact.
func same_world(a,b,key:String="")->bool:
	if key in ["lat","lon"] and (a is float or a is int) and (b is float or b is int):return absf(float(a)-float(b))<=1e-12
	if a is Dictionary and b is Dictionary:
		if a.size()!=b.size():return false
		for k in a:
			if not b.has(k) or not same_world(a[k],b[k],str(k)):return false
		return true
	if a is Array and b is Array:
		if a.size()!=b.size():return false
		for i in a.size():
			if not same_world(a[i],b[i],key):return false
		return true
	return equal_value(a,b)

# Independent extended commodity test can use the already restored
# historical schema2 peer without changing the original ordinary scenario.
func verify_expanded_terminal(peer,restored:Dictionary,day:int)->bool:return true

func _compact_trade_preview(day:int,job:String,before:Dictionary)->bool:
	root.size=Vector2i(640,320)
	for i in 6:await process_frame
	var panel:=CompactPanel.new();root.add_child(panel);panel.position=Vector2.ZERO;panel.size=root.get_visible_rect().size
	var scale:=CompactGeometry.screen_from_local(panel).y.length()
	panel.set_mobile_touch_style(ceilf(48.0/scale),roundi(14.0/scale))
	if not _require(panel.bind(session.construction,session.production,func():return session.context(target_site.lat,target_site.lon),func(raw):return session.command_material_trade(raw,target_site.lat,target_site.lon,day)),"Actual compact selected terminal construction desk"):panel.queue_free();return false
	panel.bind_material_trade(func(id):return session.material_trade_view(id,target_site.lat,target_site.lon,day),func(id,kind,res,units):return session.material_trade_quote(id,kind,res,units,target_site.lat,target_site.lon,day))
	panel.show();panel._switch_tab(1)
	if not _require(panel.select_building_instance(target_id) and panel._trade_desk.visible,"Actual selected terminal trade card in mobile building panel"):panel.queue_free();return false
	var desk=panel._trade_desk
	if not _require(_select(desk._resource,CARGO) and desk._info.text.contains("Delivery #%d (released)"%int(job.get_slice("-",1))) and not desk._info.text.contains(job) and desk._info.text.contains("24 released"),"Actual 640×320 terminal visible delivered cargo status"):panel.queue_free();return false
	for control in [desk.max_button,desk.quote_button,desk.confirm_button]:
		for i in 6:await process_frame
		panel._tab_scroll.ensure_control_visible(control)
		for i in 6:await process_frame
		var bounds:=Rect2(CompactGeometry.point(control,Vector2.ZERO),CompactGeometry.point(control,control.size)-CompactGeometry.point(control,Vector2.ZERO))
		check(bounds.size.x>=47.5 and bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(bounds),"Actual compact terminal "+str(control.name)+" remains scroll-reachable, >=48px: "+str(bounds))
	check(equal_value(before,session.snapshot(ecology)),"Compact arrival/custody panel is read-only")
	panel.queue_free();await process_frame
	return true

func run()->void:
	var source:=FIXTURES+"schema1_research.json";var read:=Session._read_verified_payload(source)
	if not _require(read.code=="payload" and FileAccess.get_sha256(source)==HASHES.schema1_research,"Authentic previous actual saved city"):quit(1);return
	world=create_world(read.data);session=Session.new()
	if not _require(session.configure(world),"Actual configured deterministic city"):quit(1);return
	var loaded:Dictionary=session.restore_file(source)
	if not _require(not loaded.is_empty(),"Ordinary old public save restore"):quit(1);return
	ecology=loaded.ecology;view=loaded.view;session.set_site_async_generation(false)
	var gate:String=session.research.gates[Assets.TERMINAL]
	if not _require(gate==Trade.TERMINAL_GATE and session.command({"api":1,"action":"research_unlock","research_id":gate},_day()).ok,"Exact terminal research consumes actual inherited points"):quit(1);return
	if not _require(_materials() and _extra_fiber(),"All construction, carrier and cargo materials from real finite wilderness sources plus prior save"):quit(1);return
	if not _require(_find_sites(),"Actual surveyed separate-region dry route"):quit(1);return
	source_id=_build(Assets.LOADING,source_site);target_id=_build(Assets.TERMINAL,target_site)
	if source_id.is_empty() or target_id.is_empty():quit(1);return
	for i in range(12):
		if session.construction.is_operational(source_id) and session.construction.is_operational(target_id):break
		if not _next():quit(1);return
	if not _require(_paid(source_id) and _paid(target_id),"Both exact original logistics depots paid and completed"):quit(1);return
	source_site=session.construction.get_instance(source_id);target_site=session.construction.get_instance(target_id)
	if not _require(session.command({"api":1,"action":"research_unlock","research_id":"currency_cloth"},_day()).ok and session.money.public_balance==0,"Currency entitlement grants no player credits"):quit(1);return
	check(not session.material_trade_view(target_id,target_site.lat,target_site.lon,_day()).ok and not session.material_trade_view(source_id,source_site.lat,source_site.lon,_day()).ok,"No exchange before actual terminal delivery; loading depot not a merchant desk")
	var assembled:Dictionary=session.command_haul({"api":1,"action":"haul_assemble","depot":source_id,"type":Assets.BARROW,"serial":1},source_site.lat,source_site.lon,_day())
	if not _require(assembled.ok,"Actual paid hand barrow"):quit(1);return
	var carrier:String=assembled.vehicle.id
	for i in range(8):
		if session.haul.vehicles[carrier].status=="ready":break
		if not _next():quit(1);return
	if not _require(session.haul.vehicles[carrier].status=="ready","Actual hand barrow assembled with named labor"):quit(1);return
	var cache:Dictionary=session.construction.local_cache_view(source_id,source_site.lat,source_site.lon,_day())
	var lot:Dictionary=session.command_local_cache({"api":1,"action":"cache_deposit","instance_id":source_id,"resource_id":CARGO,"units":24,"serial":cache.next_serial},source_site.lat,source_site.lon,_day())
	if not _require(lot.ok,"Exactly 24 gathered fiber units in actual source custody"):quit(1);return
	var raw:Dictionary={"api":1,"action":"haul_request_quote","source":source_id,"destination":target_id,"lot_id":lot.receipt,"vehicle_id":carrier}
	var q:Dictionary=session.haul_quote(raw,source_site.lat,source_site.lon,_day())
	if not _require(q.ok and q.has("regional") and q.regional.fee_amount==0,"Actual regional cargo quote; no currency toll"):quit(1);return
	raw.action="haul_request";raw.serial=1
	var dispatched:Dictionary=session.command_haul(raw,source_site.lat,source_site.lon,_day())
	if not _require(dispatched.ok,"Actual cargo dispatch"):quit(1);return
	var job:String=dispatched.job.id
	for i in range(12):
		if session.haul.jobs[job].status=="delivered":break
		check(not session.material_trade_view(target_id,target_site.lat,target_site.lon,_day()).ok,"No exchange through queued/in-transit cargo")
		if not _next():quit(1);return
	if not _require(session.haul.jobs[job].status=="delivered","Real named regional delivery completed"):quit(1);return
	var finished:Dictionary=session.haul.jobs[job];var day:int=_day()
	if not _require(finished.regional.loss_units==0 and session.production.reservation(finished.delivery_receipt).requirements=={CARGO:24} and session.production.reservation(finished.delivery_receipt).status=="reserved","Exact regional delivered lot currently held"):quit(1);return
	var tv:Dictionary=session.material_trade_view(target_id,target_site.lat,target_site.lon,day)
	check(tv.ok and tv.player_balance==0 and tv.merchant_balance==12000 and not session.material_trade_quote(target_id,"sale",CARGO,24,target_site.lat,target_site.lon,day).ok,"Actual delivery enables merchant view; held cargo not sellable until retrieved")
	check(tv.arrival_summary.count==1 and tv.arrival_summary.units==24 and tv.arrival_summary.held==24 and tv.arrival_summary.released==0 and tv.arrival_summary.sold==0 and tv.arrival_summary.lost==0 and tv.arrival_summary.lots[0].custody=="held","Actual delivered but held lot has exact read-only custody evidence")
	var owned:int=session.production.available(CARGO)
	var retrieved:Dictionary=session.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":target_id,"lot_id":finished.delivery_receipt},target_site.lat,target_site.lon,day)
	if not _require(retrieved.ok and session.production.available(CARGO)==owned+24 and session.production.reservation(finished.delivery_receipt).status=="released","Retrieve exact whole real delivered lot"):quit(1);return
	var released_status:Dictionary=session.material_trade_view(target_id,target_site.lat,target_site.lon,day).arrival_summary
	check(released_status.held==0 and released_status.released==24 and released_status.sold==0 and released_status.lots[0].custody=="released","Actual retrieved lot releases custody, no new stock")
	q=session.material_trade_quote(target_id,"sale",CARGO,24,target_site.lat,target_site.lon,day)
	if not _require(q.ok and q.arrival==job and q.amount==48,"Exact whole cargo sale quote bound to actual delivered job"):quit(1);return
	check(not session.material_trade_quote(target_id,"sale",CARGO,23,target_site.lat,target_site.lon,day).ok and not session.material_trade_quote(target_id,"sale","cobble",24,target_site.lat,target_site.lon,day).ok,"Partial and unmatched cargo sales rejected")
	var other:Array=world.geodesic(target_site.lat,target_site.lon,240,0)
	check(not session.material_trade_quote(target_id,"sale",CARGO,24,other[0],other[1],day).ok,"Remote terminal quote rejected")
	var bad:=_trade_command(q);bad.arrival="HAUL-99999999"
	var prior:Dictionary=session.snapshot(ecology)
	if not await _compact_trade_preview(day,job,prior):quit(1);return
	check(not session.command_material_trade(bad,target_site.lat,target_site.lon,day).ok and equal_value(prior,session.snapshot(ecology)),"Forged route confirmation changes neither owner")
	var desk:=Desk.new();root.add_child(desk)
	desk.configure(func(site):return session.material_trade_view(site,target_site.lat,target_site.lon,day),func(site,kind,res,units):return session.material_trade_quote(site,kind,res,units,target_site.lat,target_site.lon,day),func(cmd):return session.command_material_trade(cmd,target_site.lat,target_site.lon,day))
	desk.refresh(target_id)
	check(desk._info.text.contains("24 released") and desk._info.text.contains("Delivery #%d (released)"%int(job.get_slice("-",1))) and not desk._info.text.contains(job),"Actual terminal desk explains exact released human-readable delivery number and custody")
	check(desk.visible and not desk.quote_button.disabled and desk.quote_button.custom_minimum_size.y>=48 and desk.confirm_button.custom_minimum_size.y>=48 and _select(desk._resource,CARGO),"Actual touch-sized terminal trade desk")
	desk._keep.value=session.production.available(CARGO)-23
	desk.max_button.pressed.emit()
	check(desk.confirm_button.disabled and equal_value(prior,session.snapshot(ecology)),"Max cannot split a whole delivered lot to fit protected stock")
	desk._keep.value=0;desk.max_button.pressed.emit()
	if not _require(not desk.confirm_button.disabled and desk._quote.units==24 and int(desk._units.value)==24 and desk._quote.arrival==job and desk._quote_label.text.contains("Regional delivery #%d"%int(job.get_slice("-",1))) and not desk._quote_label.text.contains(job) and desk._quote_label.text.contains("24 delivered, 0 lost (released)") and equal_value(prior,session.snapshot(ecology)),"Actual terminal Max reviews exact whole delivery identity without any transfer"):quit(1);return
	desk.confirm_button.pressed.emit()
	var rid:=Trade.receipt("sale",1,target_id,job)
	if not _require(session.money.public_balance==48 and session.money.treasury==11952 and session.production.available(CARGO)==owned and session.production.reservation(rid).requirements=={CARGO:24},"Explicit actual delivery lot sale credits 48 and consumes real units exactly"):quit(1);return
	check(not session.material_trade_quote(target_id,"sale",CARGO,24,target_site.lat,target_site.lon,day).ok and not session.command_material_trade(_trade_command(q),target_site.lat,target_site.lon,day).ok,"One delivery cannot authorize a second sale even if available stock remains")
	desk.refresh(target_id);var after_sale_state:Dictionary=session.snapshot(ecology);desk.max_button.pressed.emit()
	check(desk.confirm_button.disabled and equal_value(after_sale_state,session.snapshot(ecology)),"Used delivery cannot be sold again by Max review")
	desk._direction.select(1);desk._direction.item_selected.emit(1)
	if not _require(_select(desk._resource,"cobble"),"Select actual merchant purchase"):quit(1);return
	var stone:int=session.production.available("cobble")
	desk._units.value=8;desk.quote_button.pressed.emit()
	if not _require(not desk.confirm_button.disabled and desk._quote.arrival==job and desk._quote.amount==16,"Exact real finite purchase quote at delivery terminal"):quit(1);return
	desk.confirm_button.pressed.emit()
	if not _require(session.money.public_balance==32 and session.money.treasury==11968 and session.production.available("cobble")==stone+8 and session.production.snapshot().external[Trade.receipt("buy",2,target_id,job)].quantity==8,"Actual purchase consumes player credits and transfers finite merchant stock"):quit(1);return
	var after:Dictionary=session.material_trade_view(target_id,target_site.lat,target_site.lon,day)
	check(after.arrival_summary.sold==24 and after.arrival_summary.released==0 and after.arrival_summary.lots[0].custody=="sold","Actual sale is reflected in custody summary; imported purchases do not fabricate another arrival")
	check(after.rows.filter(func(r):return r.id==CARGO)[0].merchant==54 and after.rows.filter(func(r):return r.id=="cobble")[0].merchant==32,"Exactly one finite merchant stock pool")
	desk.queue_free();await process_frame
	check(session.production.audit().valid and session.money.audit().valid and session.money.audit().tax_collected==0 and session.money.audit().freight_spent==0 and session.survival.living_count()==30,"No tax/mint/toll: actual stock, residents and OriginCoin conserved")
	check(session.save(ecology,TRADE_SAVE,view),"Actual checksummed terminal commerce save "+str(session.save_status))
	var full:=JSON.parse_string(JSON.stringify(session.snapshot(ecology),"",true,true)) as Dictionary
	var peer=Session.new();peer.configure(world)
	var restored:Dictionary=peer.restore_file(TRADE_SAVE)
	if not _require(not restored.is_empty(),"Ordinary actual full history save reload"):quit(1);return
	var restored_state:Dictionary=peer.snapshot(restored.ecology)
	for key in ["player_material_trade","local_haul","production","citizen_money","citizen_careers"]:
		check(equal_value(restored_state[key],full[key]),"Exact persisted authoritative "+key)
	check(same_world(restored_state,full),"Full restored city equal; only lat/lon normalization permitted at 1e-12 radians")
	var readback:=Session._read_verified_payload(TRADE_SAVE)
	var forged:Dictionary=readback.data.duplicate(true);forged.player_material_trade.rows[0].arrival="HAUL-99999999"
	check(peer.load_snapshot(forged).is_empty(),"Wrong arrival identity rejected")
	forged=readback.data.duplicate(true);forged.player_material_trade.rows[0].erase("arrival")
	check(peer.load_snapshot(forged).is_empty(),"Missing terminal proof rejected")
	forged=readback.data.duplicate(true);forged.player_material_trade.schema=1
	check(peer.load_snapshot(forged).is_empty(),"New arrival proof cannot masquerade as old schema")
	check(equal_value(peer.snapshot(restored.ecology),restored_state),"Tamper rejects leave exact restored game unchanged")
	if not verify_expanded_terminal(peer,restored,day):quit(1);return
	if not _next():quit(1);return
	check(not session.material_trade_view(target_id,target_site.lat,target_site.lon,_day()).ok and session.money.public_balance==32 and session.money.treasury==11968 and session.money.trade_receipts().size()==2,"Next day no new deliveries: closed terminal merchant desk, no passive wealth")
	print("CARAVAN_TERMINAL_TRADE_QA checks=",checks," failures=",failures," day=",day," job=",job," route_m=",finished.distance_m," sold_fiber=24 bought_cobble=8 player=32 merchant=11968 state_sha256=",JSON.stringify(full,"",true,true).sha256_text())
	session.close_site_clearance();peer.close_site_clearance();quit(1 if failures else 0)
