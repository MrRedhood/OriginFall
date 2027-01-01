extends "res://game/tests/verify_warehouse_material_trade.gd"
## Builds on ordinary finite material/recipe acquisition; extends a separately
## restored exact legacy merchant state so the parent scenario stays unchanged.
const TradeFixture=preload("res://game/tests/verify_player_material_trade.gd")
const TradeDesk=preload("res://game/ui/material_trade_panel.gd")

func _gather_small(w,s,e,id:String,day:int)->bool:
	if s.production.available(id)>=2:return true
	var phase:=float(posmod(w.world_seed,1000003))*TAU/1000003.0
	var vw=w.render_snapshot()
	for z in range(800000,1400000,5000):
		for i in 5:
			var bank:float=(i+.5)*float(w.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			var dry:Array=w.from_global_meters(bank+100,z);vw.set_anchor(dry[0],dry[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in vw.natural_instances(Vector2i(x,zz),180+day):
						if id=="wild_apple" and s.gathering.bindings.has(item.asset) and s.gathering.bindings[item.asset].lanes.get("edible")==id:
							s.gather_plant(e,item,"edible",item.lat,item.lon)
						elif (id=="oak_branch" and item.asset=="PLT-000026") or (id=="willow_twig" and item.asset=="PLT-000055") or (id=="common_reed_culm" and item.asset=="PLT-000171"):
							s.gather_selected_loose(e,item,id,item.lat,item.lon)
						if s.production.available(id)>=2:return true
	return false

# Independent copy of the actual paid city. The only synthetic action is
# a fixture hold of already owned edible stock (no credit or new goods);
# it simulates other pending uses without contaminating the ordinary save.
func verify_export_floor(w,s,e,camp:Array,yard:Dictionary,day:int)->bool:
	var source:=checkpoint(w,s,e,camp)
	var guard:=Session.new()
	if not ck(guard.configure(w) and not guard.load_snapshot(source).is_empty(),"Exact actual city cloned for reserve boundary proof"):return false
	var available:int=guard.survival.ration_food_available()
	var required:int=guard.survival.living_count()*Trade.FOOD_RESERVE_DAYS
	var stale:Dictionary=guard.material_trade_quote(yard.id,"sale","wild_apple",2,yard.lat,yard.lon,day)
	if not ck(stale.ok and available>required+2 and guard.production.available("wild_apple")>=2,"Actual initial abundant edible stock and valid sale quote"):return false
	var to_hold:=available-required-1
	var held:Dictionary={}
	for id in guard.survival._food_ids:
		var retain:=2 if id=="wild_apple" else 0
		var take:=mini(to_hold,maxi(0,int(guard.production.available(id))-retain))
		if take>0:held[id]=take;to_hold-=take
		if to_hold==0:break
	if not ck(to_hold==0 and guard.production.reserve_inputs(held,"fixture:food-export-reserve-hold"),"Actual stock owner escrows already owned food, leaving exactly one surplus unit"):return false
	var view:Dictionary=guard.material_trade_view(yard.id,yard.lat,yard.lon,day)
	var rows:Array=view.rows.filter(func(r):return r.id=="wild_apple")
	if not ck(rows[0].food_reserve=={"people":guard.survival.living_count(),"available":required+1,"required":required,"surplus":1,"days":1},"Actual reserve uses every eligible unreserved edible resource and real living population"):return false
	var stock_before:Dictionary=guard.production.snapshot()
	var coins_before:Dictionary=guard.money.snapshot()
	var trade_before:Dictionary=guard.player_trade.snapshot()
	var deny:Dictionary=guard.material_trade_quote(yard.id,"sale","wild_apple",2,yard.lat,yard.lon,day)
	if not ck(not deny.ok and str(deny.reason).contains("Food export protected") and not guard.command_material_trade(trade_cmd(stale),yard.lat,yard.lon,day).ok and guard.production.snapshot()==stock_before and guard.money.snapshot()==coins_before and guard.player_trade.snapshot()==trade_before,"New quote and stale confirmation both reject a protected ration breach atomically"):return false
	var desk:=TradeDesk.new();root.add_child(desk)
	desk.configure(func(site):return guard.material_trade_view(site,yard.lat,yard.lon,day),func(site,kind,resource,units):return guard.material_trade_quote(site,kind,resource,units,yard.lat,yard.lon,day),func(cmd):return guard.command_material_trade(cmd,yard.lat,yard.lon,day))
	desk.refresh(yard.id)
	for at in desk._resource.item_count:
		if desk._resource.get_item_metadata(at)=="wild_apple":desk._resource.select(at);desk._resource.item_selected.emit(at);break
	desk._units.value=2;desk.quote_button.pressed.emit()
	if not ck(desk.confirm_button.disabled and desk._history.text.contains("1 surplus") and desk._quote_label.text.contains("Food export protected"),"Actual trade UI blocks protected export and explains remaining ration surplus"):desk.queue_free();return false
	desk.max_button.pressed.emit()
	if not ck(not desk.confirm_button.disabled and desk._quote.units==1 and int(desk._units.value)==1 and guard.production.snapshot()==stock_before and guard.money.snapshot()==coins_before and guard.player_trade.snapshot()==trade_before,"Max review uses exactly the one surplus ration and never consumes it"):desk.queue_free();return false
	desk.queue_free()
	var single:Dictionary=guard.material_trade_quote(yard.id,"sale","wild_apple",1,yard.lat,yard.lon,day)
	var before_coin:int=guard.money.public_balance
	if not ck(single.ok and guard.command_material_trade(trade_cmd(single),yard.lat,yard.lon,day).ok and guard.money.public_balance==before_coin+Trade.price("sale","wild_apple") and guard.survival.ration_food_available()==required and guard.production.audit().valid and guard.money.audit().valid,"Exactly surplus one physical unit sold, next-day food and finite money conserved"):return false
	if not ck(not guard.material_trade_quote(yard.id,"sale","wild_apple",1,yard.lat,yard.lon,day).ok,"No further export at exact next-day ration floor"):return false
	var reverted:Dictionary=guard.load_snapshot(source)
	if not ck(not reverted.is_empty(),"Restore original ordinary save after separate fixture branch"):return false
	if not ck(checkpoint(w,guard,reverted.ecology,camp)==source and guard.survival.ration_food_available()==available,"Restore derives same reserve without persisting or inventing history"):return false
	guard.close_site_clearance()
	return true

func verify_expansion(w,s,e,camp:Array,yard:Dictionary,hearth:Dictionary,split:Dictionary,dryer:Dictionary,day:int)->bool:
	var prior:=checkpoint(w,s,e,camp);var peer:=Session.new()
	if not ck(peer.configure(w),"Configure independent actual prior city for expanded goods"):return false
	var restored:Dictionary=peer.load_snapshot(prior)
	if not ck(not restored.is_empty() and peer.money.public_balance==15 and peer.player_trade.snapshot().schema==1 and checkpoint(w,peer,restored.ecology,camp)==prior,"Authentic legacy 5-good receipt schema1 still restores exactly"):return false
	var ec=restored.ecology;peer.set_site_async_generation(false)
	# These whole-lot recipes use actual paid open workshops and named labor.
	# Any zero left after the parent construction sequence is replenished
	# with a real additional batch, not a stock or fixture credit.
	if peer.production.available("common_reed_thatch")<2:
		day=job_day(peer,ec,hearth.id,"reed_thatch_handbundle",day)
		if not ck(day>=0,"Actual extra handbound reed thatch batch"):return false
	if peer.production.available("green_firewood")<2:
		day=job_day(peer,ec,split.id,"split_oak_log",day)
		if not ck(day>=0,"Actual extra green firewood batch"):return false
	if peer.production.available("dry_firewood")<2:
		while peer.production.available("green_firewood")<12:
			day=job_day(peer,ec,split.id,"split_oak_log",day)
			if not ck(day>=0,"Actual green stock for fuel drying"):return false
		day=job_day(peer,ec,dryer.id,"dry_firewood",day)
		if not ck(day>=0,"Actual extra dry fuel batch"):return false
	for id in ["oak_branch","willow_twig","common_reed_culm","wild_apple"]:
		if not ck(_gather_small(w,peer,ec,id,day),"Actual available raw plant/fruit stock "+id):return false
	var before:Dictionary=peer.material_trade_view(yard.id,yard.lat,yard.lon,day)
	if not ck(before.ok and TradeFixture.exact_early_trade_rows(peer,before.rows) and Trade.LEGACY_INITIAL.size()==5 and Trade.NEW_GOODS.size()==12 and before.player_balance==15 and before.merchant_balance==11985,"Exactly 17 original goods plus era-admitted zero-stock exports; original pool reserved, no new player or merchant wealth"):return false
	var expected:=15;var serial:=2
	for id in Trade.NEW_GOODS:
		var rows:Array=peer.material_trade_view(yard.id,yard.lat,yard.lon,day).rows.filter(func(row):return row.id==id)
		if not ck(rows.size()==1 and rows[0].merchant==0 and rows[0].player_sales_only and peer.catalog.has_resource(id) and peer.production.available(id)>=2,"Verified exact available owned new stock and zero initial merchant stock "+id):return false
		var owned:int=peer.production.available(id)
		var denied:Dictionary=peer.material_trade_quote(yard.id,"buy",id,1,yard.lat,yard.lon,day)
		if not ck(not denied.ok,"Merchant cannot invent new stock even though player has credits: "+id):return false
		var q:Dictionary=peer.material_trade_quote(yard.id,"sale",id,2,yard.lat,yard.lon,day)
		var sale_price:int=Trade.price("sale",id);var buy_price:int=Trade.price("buy",id)
		if not ck(q.ok and q.serial==serial and sale_price>=1 and buy_price==sale_price+1 and buy_price<=Trade.MAX_UNIT_PRICE and q.amount==sale_price*2,"Exact integer bounded price "+id):return false
		if id=="wild_apple":
			if not verify_export_floor(w,peer,ec,camp,yard,day):return false
			if not ck(q.get("warning","").contains("rations") and rows[0].food,"Actual food sale flags finite ration risk before confirmation"):return false
			var desk:=TradeDesk.new();root.add_child(desk)
			desk.configure(func(site):return peer.material_trade_view(site,yard.lat,yard.lon,day),func(site,kind,resource,units):return peer.material_trade_quote(site,kind,resource,units,yard.lat,yard.lon,day),func(cmd):return peer.command_material_trade(cmd,yard.lat,yard.lon,day))
			desk.refresh(yard.id)
			for at in desk._resource.item_count:
				if desk._resource.get_item_metadata(at)==id:desk._resource.select(at);desk._resource.item_selected.emit(at);break
			desk._units.value=2;desk.quote_button.pressed.emit()
			if not ck(not desk.confirm_button.disabled and desk._quote_label.text.contains("rations"),"Visible actual trade UI food caution"):desk.queue_free();return false
			desk.queue_free()
		var sale:Dictionary=peer.command_material_trade(trade_cmd(q),yard.lat,yard.lon,day);expected+=2*sale_price
		if not ck(sale.ok and peer.money.public_balance==expected and peer.production.available(id)==owned-2 and peer.production.reservation(Trade.receipt("sale",serial,yard.id)).requirements=={id:2},"Actual sale consumes exact owned item and credits only finite partner "+id):return false
		serial+=1
		q=peer.material_trade_quote(yard.id,"buy",id,1,yard.lat,yard.lon,day)
		if not ck(q.ok and q.amount==buy_price and q.serial==serial,"Only real seller supplied stock can be purchased "+id):return false
		var purchase:Dictionary=peer.command_material_trade(trade_cmd(q),yard.lat,yard.lon,day);expected-=buy_price
		if not ck(purchase.ok and peer.money.public_balance==expected and peer.production.available(id)==owned-1 and peer.production.snapshot().external[Trade.receipt("buy",serial,yard.id)].quantity==1,"Exact buy re-credits one owned unit and debits credits "+id):return false
		serial+=1
		var final:Dictionary=peer.material_trade_view(yard.id,yard.lat,yard.lon,day).rows.filter(func(row):return row.id==id)[0]
		checkpoint(w,peer,ec,camp)
		if not ck(final.merchant==1 and not peer.material_trade_quote(yard.id,"buy",id,2,yard.lat,yard.lon,day).ok,"Finite counterparty retains precisely one actual unrepurchased unit "+id):return false
	var full:=checkpoint(w,peer,ec,camp)
	if not ck(full.player_material_trade.schema==3 and full.player_material_trade.rows.size()==25 and peer.money.trade_receipts().size()==25 and peer.money.treasury==12000-expected and peer.production.audit().valid and peer.money.audit().valid,"Expanded schema3 mixed genuine legacy+12 sale/rebuy rows conserves both ledgers"):return false
	var final_load:Dictionary=peer.load_snapshot(full)
	if not ck(not final_load.is_empty() and checkpoint(w,peer,final_load.ecology,camp)==full,"Exact full expanded merchant city save roundtrip"):return false
	for schema in [1,2]:
		var forged:=full.duplicate(true);forged.player_material_trade.schema=schema
		if not ck(peer.load_snapshot(forged).is_empty(),"Expanded goods cannot masquerade in historical schema "+str(schema)):return false
	var forgery:=full.duplicate(true);forgery.player_material_trade.rows[1].resource="wild_apple"
	if not ck(peer.load_snapshot(forgery).is_empty() and checkpoint(w,peer,final_load.ecology,camp)==full,"Altered exact resource proof rejected; current city unchanged"):return false
	if not ck(checkpoint(w,s,e,camp)==prior,"Proof peer did not modify original historical schema1 city"):return false
	print("EXPANDED_MERCHANT_GOODS_QA checks=",checks," failures=",failures," goods=17 new_goods=12 transactions=25 day=",day," player=",expected," merchant=",12000-expected," state_sha256=",JSON.stringify(full,"",true,true).sha256_text())
	peer.close_site_clearance();return failures==0
