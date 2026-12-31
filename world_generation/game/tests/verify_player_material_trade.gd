extends "res://game/tests/verify_winnowing_yard.gd"
## Normal seeded settlement, exact paid original yard and ordinary actual
## public money owner. No fixture stocks, fees, taxes, wages or passive
## player balance grants. Explicitly accelerate inherited research points
## only; every construction/job and material is actually paid/acquired.
const Trade=preload("res://game/scripts/city_player_material_trade.gd")
const TradePanel=preload("res://game/scripts/construction_panel.gd")

func exact_geometry()->bool:
	var path:="res://game/building_assets/"+Trade.PACK
	var bytes:=FileAccess.get_file_as_bytes(path)
	if not ck(bytes.size()==Trade.PACK_BYTES and FileAccess.get_sha256(path)==Trade.PACK_SHA256,"Original exact authored trade-yard pack"):return false
	var scene:PackedScene=load(path)
	if not ck(scene!=null,"Actual imported trade yard pack"):return false
	var model:=scene.instantiate()
	for role in Trade.TRIANGLES:
		var mesh:=model.find_child(Trade.ID+"_"+str(role),true,false) as MeshInstance3D
		if not ck(mesh!=null and mesh.mesh!=null and mesh.mesh.get_faces().size()/3==int(Trade.TRIANGLES[role]),"Actual authored LOD "+str(role)):model.free();return false
		var a:=mesh.mesh.get_aabb();ck(absf(a.position.y)<.001 and absf(a.size.x-11.65)<.001 and absf(a.size.z-9.85)<.001 and absf(a.size.y-4.6)<.001,"Centered exact source geometry fits unchanged 13×11 site")
	model.free();return failures==0

func trade_command(q:Dictionary)->Dictionary:
	return {"api":1,"action":"confirm_material_trade","instance_id":q.instance_id,"kind":q.kind,"resource":q.resource,"units":q.units,"amount":q.amount,"serial":q.serial,"day":q.day}

func select_resource(picker:OptionButton,resource:String)->bool:
	for i in picker.item_count:
		if picker.get_item_metadata(i)==resource:picker.select(i);picker.item_selected.emit(i);return true
	return false

func run()->void:
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual ordinary V2 world/owners"):quit(1);return
	s.set_site_async_generation(false)
	var d:Dictionary=s.construction.definition(Trade.ID)
	ck(Trade.matches(d) and d.stages.map(func(q):return q.materials)==[{"cobble":30},{"oak_log":20},{"river_gravel":30}] and s.research.gates[Trade.ID]==Trade.GATE and Playability.building(d,s.catalog,s.construction).effects==["finite_player_material_trade"],"Exact historical 130-hour paid yard and original gate; no new plan or asset")
	if not exact_geometry():quit(1);return
	var camp:=find_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and gather_other_stock(w,s,e) and collect_sources(w,s) and gather_mineral(w,s,"cobble",[43811962,87578895],70) and gather_mineral(w,s,"river_gravel",[43804466,87596256],70),"All actual initial and finite seeded wilderness material/food/water"):quit(1);return
	if not ck(s.money.has_method("trade_receipts") and s.money.has_method("trade_commit") and not s.money.active() and s.money.public_balance==0,"Combined actual trading-only money owner, no initial currency"):quit(1);return
	var starter:=build_paid(w,s,"BLD-000031",camp,0)
	if not ck(not starter.is_empty(),"Actual paid starter stage"):quit(1);return
	var day:=0
	for at in range(1,25):
		day=at
		if not ck(day_to(e,s,day),"Elapsed actual named construction day"):quit(1);return
		if s.current_era()=="Neolithic" and s.construction.is_operational(starter.id):break
	if not ck(s.current_era()=="Neolithic" and s.research.restore({"schema":1,"earned":10,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Actual Neolithic completed structure; explicit inherited QA point acceleration only"):quit(1);return
	for gate in [Trade.GATE,"currency_cloth"]:
		var r:Dictionary=s.command({"api":1,"action":"research_unlock","research_id":gate},day)
		if not ck(r.ok,"Actual ordered point purchase "+gate):quit(1);return
	if not ck(s.money.active() and s.money.public_balance==0 and s.money.treasury==12000 and s.money.trade_receipts().is_empty(),"Actual finite external trade reserve; player has zero OriginCoin after currency research"):quit(1);return
	var site:=find_site(w,s,Trade.ID,camp,day)
	if not ck(not site.is_empty(),"Real local drained unobstructed site"):quit(1);return
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":Trade.ID,"lat":site[0],"lon":site[1],"accept_conditional":true},day)
	if not ck(placed.ok and int(placed.get("origincoin_paid",-1))==0,"Actual ordinary placement accepted at zero OriginCoin, no fee"):quit(1);return
	var trade_site:Dictionary=placed.instance
	if not ck(s.command({"api":1,"action":"set_crew","instance_id":trade_site.id,"workers":8},day).ok and s.money.public_balance==0,"Actual voluntary crew request and zero player balance"):quit(1);return
	var second:=find_site(w,s,Trade.ID,camp,day)
	if not ck(not second.is_empty(),"Second actual drained site, not another stock pool"):quit(1);return
	var other:Dictionary=s.command({"api":1,"action":"place","definition_id":Trade.ID,"lat":second[0],"lon":second[1],"accept_conditional":true},day)
	if not ck(other.ok and s.command({"api":1,"action":"set_crew","instance_id":other.instance.id,"workers":8},day).ok,"Second original site paid under the same trade reserve"):quit(1);return
	var second_site:Dictionary=other.instance
	ck(not s.material_trade_quote(trade_site.id,"sale","oak_log",1,trade_site.lat,trade_site.lon,day).ok,"Incomplete yard cannot broker trades")
	for at in range(day+1,day+20):
		day=at
		if not ck(day_to(e,s,day),"Elapsed real yard labor"):quit(1);return
		if s.construction.is_operational(trade_site.id) and s.construction.is_operational(second_site.id):break
	if not ck(s.construction.is_operational(trade_site.id) and s.construction.is_operational(second_site.id) and s.money.public_balance==0 and s.money.treasury==12000,"Paid yard complete; no passive credits, wages or fees"):quit(1);return
	for i in d.stages.size():
		var bill:Dictionary=s.production.reservation("build:"+trade_site.id+":stage:"+str(i))
		ck(bill.status=="consumed" and bill.requirements==d.stages[i].materials,"Exact paid original material bill")
	var original:=checkpoint(w,s,e,camp)
	var view:Dictionary=s.material_trade_view(trade_site.id,trade_site.lat,trade_site.lon,day)
	ck(view.ok and view.rows.size()==Trade.INITIAL.size() and Trade.LEGACY_INITIAL.size()==5 and Trade.NEW_GOODS.size()==12 and view.player_balance==0 and view.merchant_balance==12000 and view.rows.all(func(row):return int(row.merchant)==int(Trade.INITIAL[row.id])),"Explicit finite abstract counterpart lot; no player stock injection")
	var remote:Array=w.geodesic(trade_site.lat,trade_site.lon,240,0)
	ck(not s.material_trade_quote(trade_site.id,"sale","oak_log",1,remote[0],remote[1],day).ok and not s.material_trade_quote(starter.id,"sale","oak_log",1,starter.lat,starter.lon,day).ok,"Remote or wrong site cannot trade")
	ck(not s.material_trade_quote(trade_site.id,"buy","oak_log",1,trade_site.lat,trade_site.lon,day).ok and not s.material_trade_quote(trade_site.id,"sale","oak_log",25,trade_site.lat,trade_site.lon,day).ok and not s.material_trade_quote(trade_site.id,"sale","oak_log",1.5,trade_site.lat,trade_site.lon,day).ok,"Zero buyer credits and invalid quantities rejected")
	ck(not s.material_trade_quote(trade_site.id,"buy","oak_log",24,trade_site.lat,trade_site.lon,day).ok and not s.material_trade_quote(trade_site.id,"sale","glass_pane",1,trade_site.lat,trade_site.lon,day).ok,"Finite merchant capacity; unsupported resources denied")
	ck(checkpoint(w,s,e,camp)==original,"Views and rejected quotes alter no stock, credits or owner history")
	# A rejected in-flight internal stock mutation unwinds only its own exact
	# uncommitted receipt, leaving all earlier genuine receipts unchanged.
	ck(s.production.begin_trade_material("sale","oak_log",1,1,day,trade_site.id),"Prepare exact fresh in-flight trade")
	ck(s.production.snapshot().is_empty() and s.snapshot(e).is_empty() and not s.production.advance_budget(day*24+1,1).complete,"Cannot serialize or step a half-committed trade")
	ck(s.production.finish_trade_material(1,false) and checkpoint(w,s,e,camp)==original,"Atomic fresh stock rollback only, no fake settled sale")
	ck(not s.production.credit_external("cobble",1,Trade.receipt("buy",1,trade_site.id)) and not s.production.reserve_inputs({"oak_log":1},Trade.receipt("sale",1,trade_site.id)),"Generic receipt APIs cannot forge typed trade ownership")
	var panel:=TradePanel.new();root.add_child(panel)
	if not ck(panel.bind(s.construction,s.production,func():return s.context(trade_site.lat,trade_site.lon),func(raw):return s.command_material_trade(raw,trade_site.lat,trade_site.lon,day)),"Actual mobile construction desk with local trade dispatch"):quit(1);return
	panel.bind_material_trade(func(id):return s.material_trade_view(id,trade_site.lat,trade_site.lon,day),func(id,kind,res,units):return s.material_trade_quote(id,kind,res,units,trade_site.lat,trade_site.lon,day))
	panel.show();panel._switch_tab(1)
	if not ck(panel.select_building_instance(trade_site.id) and panel._trade_desk.visible and panel._trade_desk.quote_button.custom_minimum_size.y>=48 and panel._trade_desk.confirm_button.custom_minimum_size.y>=48,"Actual selected physical yard trade desk and mobile touch controls"):quit(1);return
	var desk=panel._trade_desk
	if not ck(select_resource(desk._resource,"oak_log"),"Actual UI selects the exact available material"):quit(1);return
	desk._units.value=10
	var logs:int=s.production.available("oak_log")
	desk._keep.value=logs-9
	desk.quote_button.pressed.emit()
	ck(desk.confirm_button.disabled and checkpoint(w,s,e,camp)==original,"Mobile reserve prevents excessive sale")
	desk._keep.value=logs-10
	desk.quote_button.pressed.emit()
	if not ck(not desk.confirm_button.disabled and desk._quote.amount==30 and checkpoint(w,s,e,camp)==original,"Read-only actual sale quote, explicit confirm required"):quit(1);return
	var old_quote:Dictionary=desk._quote.duplicate(true)
	var blocked:=trade_command(old_quote)
	blocked.keep=logs-9
	ck(not s.command_material_trade(blocked,trade_site.lat,trade_site.lon,day).ok and checkpoint(w,s,e,camp)==original,"Live stock rechecked before transfer")
	blocked.keep=-1
	ck(not s.command_material_trade(blocked,trade_site.lat,trade_site.lon,day).ok,"Negative stock floor rejected")
	desk.confirm_button.pressed.emit()
	if not ck(s.money.public_balance==30 and s.money.treasury==11970 and s.production.available("oak_log")==logs-10 and s.production.reservation(Trade.receipt("sale",1,trade_site.id)).requirements=={"oak_log":10},"Actual UI sale: ten owned logs move to partner and exactly 30 credits transfer to player"):quit(1);return
	var saved_sale:=checkpoint(w,s,e,camp)
	ck(not s.command_material_trade(trade_command(old_quote),trade_site.lat,trade_site.lon,day).ok and checkpoint(w,s,e,camp)==saved_sale,"Stale duplicate confirmation no second credit")
	var after_sale:Dictionary=s.material_trade_view(trade_site.id,trade_site.lat,trade_site.lon,day)
	ck(after_sale.rows.filter(func(r):return r.id=="oak_log")[0].merchant==30,"Sold stock enters same finite counterpart inventory")
	var other_view:Dictionary=s.material_trade_view(second_site.id,second_site.lat,second_site.lon,day)
	ck(other_view.ok and other_view.rows==after_sale.rows and other_view.merchant_balance==after_sale.merchant_balance and other_view.player_balance==after_sale.player_balance,"A second actual paid yard exposes the SAME finite merchant stock and coin pool")
	desk._direction.select(1);desk._direction.item_selected.emit(1)
	if not ck(select_resource(desk._resource,"alluvial_clay"),"Select actual finite counterpart material"):quit(1);return
	desk._units.value=10;desk.quote_button.pressed.emit()
	if not ck(not desk.confirm_button.disabled and desk._quote.amount==20,"Actual buy quote 10×2 credits"):quit(1);return
	var bad:Dictionary=trade_command(desk._quote);bad.amount=1
	ck(not s.command_material_trade(bad,trade_site.lat,trade_site.lon,day).ok and checkpoint(w,s,e,camp)==saved_sale,"Price tampering refused before both ledgers")
	var clay:int=s.production.available("alluvial_clay")
	desk.confirm_button.pressed.emit()
	if not ck(s.money.public_balance==10 and s.money.treasury==11990 and s.production.available("alluvial_clay")==clay+10 and s.money.trade_receipts().size()==2,"Actual UI purchase: finite ten clay and exact twenty credits debited"):quit(1);return
	var current:Dictionary=s.material_trade_view(trade_site.id,trade_site.lat,trade_site.lon,day)
	ck(current.rows.filter(func(r):return r.id=="alluvial_clay")[0].merchant==20 and current.rows.filter(func(r):return r.id=="oak_log")[0].merchant==30,"Shared counterpart stock is finite and never replicated per offer")
	var exact_buy:Dictionary=s.production.snapshot().external[Trade.receipt("buy",2,trade_site.id)]
	ck(exact_buy=={"resource":"alluvial_clay","quantity":10,"hour":day*24} and s.production.audit().valid and s.money.audit().valid,"Exact typed purchase provenance and both ledger invariants")
	ck(panel.select_building_instance(starter.id) and not panel._trade_desk.visible,"Other building cannot inherit trade controls")
	panel.queue_free();await process_frame
	var full:=checkpoint(w,s,e,camp);var restored:=s.load_snapshot(full)
	if not ck(not restored.is_empty() and checkpoint(w,s,restored.ecology,camp)==full,"Full trade and money owner save restores exactly"):quit(1);return
	e=restored.ecology
	var forged:=full.duplicate(true);forged.erase("player_material_trade")
	ck(s.load_snapshot(forged).is_empty(),"Missing trade owner with actual money or stock receipts rejected")
	forged=full.duplicate(true);forged.player_material_trade.rows[0].amount+=1
	ck(s.load_snapshot(forged).is_empty(),"Tampered amount cannot match money receipt")
	forged=full.duplicate(true);forged.player_material_trade.rows[0].instance_id=starter.id
	ck(s.load_snapshot(forged).is_empty(),"Unrelated completed site cannot authorize trade history")
	forged=full.duplicate(true);forged.player_material_trade.rows[0].instance_id=second_site.id
	ck(s.load_snapshot(forged).is_empty(),"Even another genuine paid yard cannot replace the receipt-bound historical site")
	forged=full.duplicate(true);forged.player_material_trade.rows[1].resource="oak_log"
	ck(s.load_snapshot(forged).is_empty(),"Wrong purchase provenance rejected")
	ck(checkpoint(w,s,e,camp)==full,"Rejected restores retain current exact state")
	var h:=JSON.stringify(full,"",true,true).sha256_text()
	var source:=Source.new();ck(source.configure(w,s.construction),"Actual read-only visual source")
	var presenter:=Presenter.new();root.add_child(presenter)
	if not ck(presenter.bind_source(source),"Actual original trade yard renderer binding"):quit(1);return
	w.set_anchor(trade_site.lat,trade_site.lon)
	for lod in [[0.0,"R0"],[150.0,"R1"],[380.0,"R2"]]:
		var cam:Array=w.geodesic(trade_site.lat,trade_site.lon,float(lod[0]),0.0);var wanted:String=Trade.ID+"_"+str(lod[1]);var deadline:=Time.get_ticks_msec()+15000
		while Time.get_ticks_msec()<deadline:
			presenter.refresh(cam[0],cam[1],420)
			if presenter.view_snapshot().meshes.get(trade_site.id,{}).get("mesh")==wanted:break
			await process_frame
		ck(presenter.view_snapshot().meshes.get(trade_site.id,{}).get("mesh")==wanted,"Actual authored placed market LOD "+wanted)
	presenter.queue_free();await process_frame
	if not ck(day_to(e,s,day+1) and s.money.public_balance==10 and s.money.treasury==11990 and s.money.trade_receipts().size()==2,"No automatic player credit or merchant restock on next completed day"):quit(1);return
	var after_day:Dictionary=s.material_trade_view(trade_site.id,trade_site.lat,trade_site.lon,day+1)
	ck(after_day.rows.filter(func(r):return r.id=="alluvial_clay")[0].merchant==20,"Same finite partner after elapsed day")
	ck(after_day.sales_days==1 and after_day.standing==1,"One selling day survives reload and time advancement")
	for count in [4,6]:
		var sale:Dictionary=s.material_trade_quote(trade_site.id,"sale","alluvial_clay",count,trade_site.lat,trade_site.lon,day+1)
		if not ck(sale.ok and s.command_material_trade(trade_command(sale),trade_site.lat,trade_site.lon,day+1).ok,"Second selling day with two lots"):quit(1);return
	var rep:Dictionary=s.material_trade_view(second_site.id,second_site.lat,second_site.lon,day+1)
	ck(rep.sales_days==2 and rep.standing==2 and rep.next_level_days==5,"Same-day splits cannot inflate shared standing")
	var flow:Dictionary=rep.rows.filter(func(r):return r.id=="alluvial_clay")[0].activity
	ck(flow=={"sold":10,"bought":10,"earned":10,"spent":20},"Per-resource history tracks both flows and actual coin")
	var buy:Dictionary=s.material_trade_quote(trade_site.id,"buy","alluvial_clay",10,trade_site.lat,trade_site.lon,day+1)
	if not ck(buy.ok and buy.amount==19 and buy.saving==1 and s.command_material_trade(trade_command(buy),trade_site.lat,trade_site.lon,day+1).ok,"Earned discount affects actual payment"):quit(1);return
	var discounted:=checkpoint(w,s,e,camp)
	var loaded:=s.load_snapshot(discounted)
	ck(not loaded.is_empty() and s.money.public_balance==1 and s.money.treasury==11999 and s.money.audit().valid and s.production.audit().valid and checkpoint(w,s,loaded.ecology,camp)==discounted,"Discount and conserved stock survive save reload")
	ck(Trade.standing(20)==5 and Trade.discount(20,24)==9 and Trade.discount(20,1)==0,"Highest tariff preserves merchant margin")
	print("PLAYER_MATERIAL_TRADE_QA checks=",checks," failures=",failures," day=",day," sold_logs=10 bought_clay=10 player_before=0 player_after=10 merchant_after=11990 state_sha256=",h)
	s.close_site_clearance();quit(1 if failures else 0)
