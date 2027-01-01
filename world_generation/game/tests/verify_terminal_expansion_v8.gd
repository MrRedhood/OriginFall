extends "res://game/tests/verify_caravan_terminal_trade.gd"
## Exact purchased goods from the actual paid terminal + completed named
## regional delivery. The ordinary inherited scenario retains legacy hashes.
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const INGREDIENT:="nile_tilapia_meat"
const IMPORT_SAVE="user://qa_terminal_expansion_v8.json"

func verify_expanded_terminal(peer,restored:Dictionary,day:int)->bool:
	var site:Dictionary=peer.construction.get_instance(target_id)
	var before_parent:=JSON.parse_string(JSON.stringify(session.snapshot(ecology),"",true,true)) as Dictionary
	var terminal:Dictionary=peer.material_trade_view(target_id,site.lat,site.lon,day)
	check(terminal.ok and terminal.rows.all(func(row):return not Trade.ADDITIONAL_TERMINAL_IMPORTS.has(row.id)) and not peer.material_trade_quote(target_id,"buy",INGREDIENT,1,site.lat,site.lon,day).ok,"Research-gated exact ingredient imports hidden and refused before paid food technology")
	if not _require(peer.command({"api":1,"action":"research_unlock","research_id":"family_1_food"},day).ok,"Unlock actual existing researched food branch; no money or goods grants"):return false
	check(peer.money.public_balance==32 and peer.money.treasury==11968 and peer.production.available(INGREDIENT)==0,"Research creates no player money or imported inventory")
	var metadata:=Supply.new(peer.catalog)
	terminal=peer.material_trade_view(target_id,site.lat,site.lon,day)
	var rows:Array=terminal.rows.filter(func(row):return Trade.ADDITIONAL_TERMINAL_IMPORTS.has(row.id))
	if not _require(rows.size()==9,"Exactly nine researched food opening lots at the actual terminal"):return false
	for id in Trade.ADDITIONAL_TERMINAL_IMPORTS:
		var spec:Dictionary=Trade.import_detail(id)
		if spec.additional_gate!="family_1_food":
			check(rows.all(func(row):return row.id!=id) and not peer.material_trade_quote(target_id,"buy",id,1,site.lat,site.lon,day).ok,"Unresearched industry/advanced stock refused "+id)
			continue
		var imported:Array=rows.filter(func(row):return row.id==id)
		var source:Array=metadata.source_routes(id)
		check(imported.size()==1 and imported[0].merchant==10 and imported[0].owned==0 and imported[0].buy_only and imported[0].buy_price==3 and imported[0].sell_price==0,"Exact finite purchase-only stock "+id)
		check(source.size()==1 and source[0].kind=="finite_external_trade" and source[0].building_ids==[Trade.TERMINAL] and source[0].finite_initial_units==10 and source[0].arrival_required and source[0].purchase_only,"Guide exposes terminal import ONLY, no alias or species extraction "+id)
		check(not peer.material_trade_quote(source_id,"buy",id,1,source_site.lat,source_site.lon,day).ok and not peer.material_trade_quote(target_id,"sale",id,1,site.lat,site.lon,day).ok,"Loading depot purchase and resale denied "+id)
	var no_mutation:Dictionary=peer.snapshot(restored.ecology)
	check(not peer.material_trade_quote(target_id,"buy",INGREDIENT,11,site.lat,site.lon,day).ok and same_world(no_mutation,peer.snapshot(restored.ecology)),"No overstock quote, no state mutation")
	var other:Array=world.geodesic(site.lat,site.lon,240,0)
	check(not peer.material_trade_quote(target_id,"buy",INGREDIENT,1,other[0],other[1],day).ok,"No remote terminal purchase")
	var desk:=Desk.new();root.add_child(desk)
	desk.configure(func(id):return peer.material_trade_view(id,site.lat,site.lon,day),func(id,kind,res,units):return peer.material_trade_quote(id,kind,res,units,site.lat,site.lon,day),func(cmd):return peer.command_material_trade(cmd,site.lat,site.lon,day))
	desk.refresh(target_id)
	check(not _select(desk._resource,INGREDIENT),"Actual terminal desk sale choices never offer import-only items")
	desk._direction.select(1);desk._direction.item_selected.emit(1)
	if not _require(_select(desk._resource,INGREDIENT),"Actual buy UI presents exact Atlantic cod meat"):desk.queue_free();return false
	check(desk._history.text.contains("Terminal purchase only") and desk._history.text.contains("10 opening units"),"Actual trade desk labels finite import provenance")
	desk.max_button.pressed.emit()
	var q:Dictionary=desk._quote.duplicate()
	if not _require(not desk.confirm_button.disabled and q.units==10 and q.amount==30 and q.arrival==session.haul.jobs.keys()[0] and same_world(no_mutation,peer.snapshot(restored.ecology)),"Real terminal Max reviews the one whole finite opening lot without transfer"):desk.queue_free();return false
	desk.confirm_button.pressed.emit();desk.queue_free()
	if not _require(peer.money.public_balance==2 and peer.money.treasury==11998 and peer.production.available(INGREDIENT)==10 and peer.player_trade.snapshot().schema==8,"Explicit real purchase deducts 30 coins and credits exact ten owned raw fish units"):return false
	var receipt:=Trade.receipt("buy",3,target_id,str(q.arrival))
	check(peer.production.snapshot().external[receipt]=={"resource":INGREDIENT,"quantity":10,"hour":day*24},"Exact material acquisition receipt tied to actual arrival")
	check(peer.production.audit().valid and peer.money.audit().valid and peer.money.audit().tax_collected==0 and peer.money.trade_receipts().size()==3,"Actual stock and OriginCoin conserved across all three commerce receipts")
	var after:Dictionary=peer.snapshot(restored.ecology)
	check(not peer.command_material_trade(_trade_command(q),site.lat,site.lon,day).ok and not peer.material_trade_quote(target_id,"buy",INGREDIENT,1,site.lat,site.lon,day).ok and same_world(after,peer.snapshot(restored.ecology)),"Exhaustion and repeated confirmation cannot mint imported fish")
	if not _require(peer.save(restored.ecology,IMPORT_SAVE,restored.view),"Actual checksummed schema8 city save"):return false
	var reread=Session.new();reread.configure(world)
	var reloaded:Dictionary=reread.restore_file(IMPORT_SAVE)
	if not _require(not reloaded.is_empty() and same_world(after,reread.snapshot(reloaded.ecology)),"Real old-history plus schema8 purchase save reopens exactly"):return false
	for schema in range(1,8):
		var forged:Dictionary=after.duplicate(true);forged.player_material_trade.schema=schema
		check(reread.load_snapshot(forged).is_empty(),"New terminal-only lot cannot masquerade as prior schema "+str(schema))
	var forged:Dictionary=after.duplicate(true);forged.player_material_trade.rows[2].erase("arrival")
	check(reread.load_snapshot(forged).is_empty(),"Missing actual delivered regional job rejected")
	forged=after.duplicate(true);forged.player_material_trade.rows[2].resource="atlantic_cod_meat"
	check(reread.load_snapshot(forged).is_empty(),"Wrong exact species rejected")
	forged=after.duplicate(true);forged.research.purchased.erase("family_1_food")
	check(reread.load_snapshot(forged).is_empty(),"Missing original paid food research rejected")
	check(same_world(after,reread.snapshot(reloaded.ecology)),"All bad loads are atomic")
	var drained:Array=reread.material_trade_view(target_id,site.lat,site.lon,day).rows.filter(func(row):return row.id==INGREDIENT)
	check(drained.size()==1 and drained[0].merchant==0 and drained[0].owned==10,"Empty merchant stock survives restoration")
	var parent_after:Dictionary=session.snapshot(ecology)
	for key in ["player_material_trade","production","citizen_money","local_haul","research"]:
		check(same_world(before_parent[key],parent_after[key]),"Parent ordinary authoritative history unchanged "+key)
	reread.close_site_clearance()
	print("TERMINAL_EXPANSION_V8_QA checks=",checks," failures=",failures," imported=10 finite_food_lots=9 spent=30 player=2 merchant=11998 state_sha256=",JSON.stringify(after,"",true,true).sha256_text())
	return true
