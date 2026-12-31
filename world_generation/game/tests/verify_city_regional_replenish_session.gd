extends "res://game/tests/verify_city_regional_session.gd"
const HaulUI=preload("res://game/scripts/city_haul_panel.gd")
const REPLENISH_SAVE="user://qa_regional_replenishment.json"

func run():
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(REPLENISH_SAVE+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(REPLENISH_SAVE+ext))
	var started:=Time.get_ticks_msec()
	var source:=FIXTURES+"schema1_research.json"
	var read:=Session._read_verified_payload(source)
	if not _require(read.code=="payload" and FileAccess.get_sha256(source)==HASHES.schema1_research,"Authentic old ordinary historical save"):quit(1);return
	world=create_world(read.data)
	session=Session.new()
	if not _require(session.configure(world),"Configure actual ordinary Session"):quit(1);return
	var loaded:Dictionary=session.restore_file(source)
	if not _require(not loaded.is_empty(),"Restore authentic historical game"):quit(1);return
	ecology=loaded.ecology;view=loaded.view
	session.set_site_async_generation(false)
	var gate:String=session.research.gates[Assets.TERMINAL]
	print("Gate ",gate)
	if not _require(session.command({"api":1,"action":"research_unlock","research_id":gate},_day()).ok,"Spend actual saved school points on terminal gate"):quit(1);return
	if not _require(_materials(),"Finite natural materials and food/water via normal validated owner"):print("STOCK ",session.production.inventory_snapshot()," gather=",gather_checks);quit(1);return
	print("STOCK ",session.production.inventory_snapshot()," gather=",gather_checks)
	if not _require(_find_sites(),"Actual unobstructed separate-region construction sites"):quit(1);return
	source_id=_build(Assets.LOADING,source_site);target_id=_build(Assets.TERMINAL,target_site)
	if source_id.is_empty() or target_id.is_empty():quit(1);return
	for i in range(12):
		if session.construction.is_operational(source_id) and session.construction.is_operational(target_id):break
		if not _next():quit(1);return
	if not _require(session.construction.is_operational(source_id) and session.construction.is_operational(target_id),"Both actual depots complete"):print(session.construction.get_instance(source_id),session.construction.get_instance(target_id));quit(1);return
	source_site=session.construction.get_instance(source_id);target_site=session.construction.get_instance(target_id)
	if not _require(session.command({"api":1,"action":"research_unlock","research_id":"currency_cloth"},_day()).ok and session.command({"api":1,"action":"set_origincoin_tax","percent":100},_day()).ok,"Unlock currency with actual school points and tax"):quit(1);return
	var assembled:Dictionary=session.command_haul({"api":1,"action":"haul_assemble","depot":source_id,"type":Assets.BARROW,"serial":1},source_site.lat,source_site.lon,_day())
	if not _require(assembled.ok,"Real paid barrow assembly "+str(assembled)):quit(1);return
	var carrier:String=assembled.vehicle.id
	for i in range(8):
		if session.haul.vehicles[carrier].status=="ready" and session.money.public_balance>=2:break
		if not _next():quit(1);return
	if not _require(session.haul.vehicles[carrier].status=="ready" and session.money.public_balance>=2,"Named paid shifts, actual public tax fund"):quit(1);return
	var cache:Dictionary=session.construction.local_cache_view(source_id,source_site.lat,source_site.lon,_day())
	var loaded_cargo:Dictionary=session.command_local_cache({"api":1,"action":"cache_deposit","instance_id":source_id,"resource_id":"oak_branch","units":12,"serial":cache.next_serial},source_site.lat,source_site.lon,_day())
	if not _require(loaded_cargo.ok,"Actual wilderness-derived material into source escrow"):quit(1);return
	cache=session.construction.local_cache_view(source_id,source_site.lat,source_site.lon,_day())
	var tail:Dictionary=session.command_local_cache({"api":1,"action":"cache_deposit","instance_id":source_id,"resource_id":"oak_branch","units":5,"serial":int(cache.next_serial)},source_site.lat,source_site.lon,_day())
	if not _require(tail.ok,"Five additional real retained units "+str(tail)+" available="+str(session.production.available("oak_branch"))):quit(1);return
	var raw:Dictionary={"api":1,"action":"haul_regional_replenish_set","source":source_id,"destination":target_id,"resource":"oak_branch","target":12,"retain":5,"fee_cap":1}
	var saved:Dictionary=session.snapshot(ecology)
	check(not session.command_haul(raw,target_site.lat,target_site.lon,_day()).ok,"Remote actor cannot authorize regional policy")
	raw.fee_cap=1.5
	check(not session.command_haul(raw,source_site.lat,source_site.lon,_day()).ok,"Fractional cap rejected")
	check(equal_value(saved,session.snapshot(ecology)),"Invalid actions preserve all authoritative owners")
	raw.fee_cap=1
	if not _require(session.command_haul(raw,source_site.lat,source_site.lon,_day()).ok,"Explicit one-coin ceiling may wait"):quit(1);return
	if not _next():quit(1);return
	check(session.haul.jobs.is_empty() and session.money.audit().freight_spent==0 and session.haul.storage.haul_unlocked_units(source_id,"oak_branch")==17,"Actual two-coin route refuses underfunded authorization without stock or fee")
	var panel:=HaulUI.new();root.add_child(panel)
	var provider:=func():return session.haul_view(source_site.lat,source_site.lon,_day())
	var quote:=func(cmd):return session.haul_quote(cmd,source_site.lat,source_site.lon,_day())
	var calls:Array=[]
	var dispatch:=func(cmd):calls.append(cmd.duplicate(true));return session.command_haul(cmd,source_site.lat,source_site.lon,_day())
	panel.bind(provider,quote,dispatch);panel.open_panel();panel.set_mobile_touch_style(50,15)
	for i in panel.lot_picker.item_count:
		if panel.lot_picker.get_item_metadata(i)==loaded_cargo.receipt:panel.lot_picker.select(i);panel.lot_picker.item_selected.emit(i)
	panel.reserve_picker.select(2);panel.reserve_picker.item_selected.emit(2)
	panel.replenish_target_picker.select(3)
	check(panel.regional_replenish_button.disabled and panel.replenish_button.disabled,"Separate local control and explicit regional cap prohibit accidental auto-fee")
	panel.regional_fee_picker.select(2);panel.regional_fee_picker.item_selected.emit(2)
	check(not panel.regional_replenish_button.disabled and panel.regional_replenish_button.custom_minimum_size.y>=48 and "Freight toll: 2" in panel.route_details.text,"Touch control and real quote disclose two-coin fee")
	panel.regional_replenish_button.pressed.emit()
	check(calls.size()==1 and calls[0].action=="haul_regional_replenish_set" and calls[0].fee_cap==2 and calls[0].retain==5 and calls[0].target==12,"Actual touch sends explicit target, floor and fee ceiling")
	panel.queue_free()
	check(session.haul.jobs.is_empty() and session.haul.snapshot().schema==4,"Opt-in does not dispatch immediately")
	if not _next():quit(1);return
	var job: String="HAUL-00000001"
	if not _require(session.haul.jobs.has(job) and session.haul.jobs[job].status=="queued" and session.haul.jobs[job].regional.fee_amount==2,"After actual tax settlement reserve cargo and pay exact ordinary regional fee"):quit(1);return
	check(session.haul.storage.haul_unlocked_units(source_id,"oak_branch")==5 and session.money.audit().freight_spent==2 and session.money.audit().freight_fees==1,"Five actual source units retained and exactly one two-coin fee")
	var same:Dictionary=session.snapshot(ecology)
	session.haul.schedule_regional_replenishment(_day(),session.money)
	check(equal_value(same,session.snapshot(ecology)),"Repeated completed day cannot duplicate reservation or fee")
	if not _require(session.save(ecology,REPLENISH_SAVE,view),"Real schema4 checksummed save with queued regional policy"):quit(1);return
	var queued_peer=Session.new();queued_peer.configure(world)
	check(not queued_peer.restore_file(REPLENISH_SAVE).is_empty(),"Actual pending policy/cargo/fee restore")
	if not _next():quit(1);return
	if not _require(session.haul.jobs[job].status=="outbound","Actual outbound cargo prior to save"):quit(1);return
	if not _require(session.save(ecology,REPLENISH_SAVE,view),"Real checksummed Session.save after regional dispatch "+str(session.save_status)):quit(1);return
	var peer=Session.new()
	peer.configure(world)
	var restored:Dictionary=peer.restore_file(REPLENISH_SAVE)
	if not _require(not restored.is_empty(),"Ordinary public reader accepts actual freight save "+str(peer.save_status)):quit(1);return
	for i in range(12):
		if session.haul.jobs[job].status=="delivered":break
		if not _next() or not advance(peer,restored.ecology,_day(),1):quit(1);return
	if not _require(session.haul.jobs[job].status=="delivered","Regional delivery complete"):quit(1);return
	var own:Dictionary=session.snapshot(ecology);var other:Dictionary=peer.snapshot(restored.ecology)
	var cargo_equal=equal_value(own.local_haul,other.local_haul) and equal_value(own.production,other.production) and equal_value(own.citizen_money,other.citizen_money) and equal_value(own.citizen_careers,other.citizen_careers)
	check(cargo_equal,"Exact authoritative cargo, stock, money and career state across real file and budgets")
	var finished:Dictionary=session.haul.jobs[job]
	check(session.haul.vehicles[carrier].location==target_id and session.haul.jobs.size()==1 and session.money.audit().freight_fees==1,"Carrier remains at actual destination; no empty return, duplicate shipment or extra fee")
	check(session.survival.living_count()==30 and session.production.audit().valid and session.money.audit().valid,"All actual inhabitants alive; stock and currency ledger conserved")
	check(finished.regional.loss_units==0 and session.production.reservation(finished.delivery_receipt).requirements=={"oak_branch":12},"Exactly 12 real wilderness oak branches at destination; no invented cargo or loss")
	check(session.save(ecology,REPLENISH_SAVE,view),"Actual completed state saves")
	check(not peer.restore_file(REPLENISH_SAVE).is_empty(),"Actual completed state reloads")
	print("CITY_REGIONAL_REPLENISH_EVIDENCE ",JSON.stringify({"gathers":gather_checks,"source":source_site.id,"target":target_site.id,"route":session.haul.jobs[job],"money":session.money.audit(),"alive":session.survival.living_count(),"save_bytes":FileAccess.get_file_as_bytes(REPLENISH_SAVE).size(),"cargo_sha":JSON.stringify(own.local_haul,"",true,true).sha256_text(),"elapsed_ms":Time.get_ticks_msec()-started}))
	print("CITY_REGIONAL_REPLENISH_SESSION_QA checks=",checks," failures=",failures);quit(1 if failures else 0)
