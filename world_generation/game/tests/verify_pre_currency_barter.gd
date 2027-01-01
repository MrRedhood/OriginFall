extends "res://game/tests/verify_player_material_trade.gd"
## Genuine paid supply yard, actual wilderness stock and named citizens.
## Research points accelerate only the historic QA clock, not money or goods.

func barter_command(q:Dictionary)->Dictionary:
	return {"api":1,"action":"confirm_material_barter","instance_id":q.instance_id,"give_resource":q.give_resource,"give_units":q.give_units,"take_resource":q.take_resource,"take_units":q.take_units,"value":q.value,"serial":q.serial,"day":q.day}

func barter(s,site:Dictionary,give:String,units:int,take:String,day:int)->Dictionary:
	var q:Dictionary=s.material_barter_quote(site.id,give,units,take,site.lat,site.lon,day)
	if not q.ok:return q
	return s.command_material_barter(barter_command(q),site.lat,site.lon,day)

func row(view:Dictionary,id:String)->Dictionary:
	for r in view.rows:
		if r.id==id:return r
	return {}

func actual_paid(s,site:Dictionary)->bool:
	var definition:Dictionary=s.construction.definition(site.definition_id)
	for i in definition.stages.size():
		var receipt:Dictionary=s.production.reservation("build:"+site.id+":stage:"+str(i))
		if receipt.get("status")!="consumed" or receipt.get("requirements")!=definition.stages[i].materials:return false
	return true

func food_reserve_check(w,source:Dictionary,site:Dictionary,day:int)->bool:
	var peer:=Session.new()
	if not ck(peer.configure(w) and not peer.load_snapshot(source).is_empty(),"Independent genuine pre-currency city restore for food reserve"):return false
	var stock:int=peer.survival.ration_food_available()
	var required:int=peer.survival.living_count()*Trade.FOOD_RESERVE_DAYS
	var apple:int=peer.production.available("wild_apple")
	if not ck(stock>required+2 and apple>=2 and peer.material_barter_quote(site.id,"wild_apple",2,"cobble",site.lat,site.lon,day).ok,"Actual surplus edible apples may be offered before reserving next-day food"):peer.close_site_clearance();return false
	var to_hold:=stock-required
	var held:Dictionary={}
	for id in peer.survival._food_ids:
		var keep:=2 if id=="wild_apple" else 0
		var take:=mini(to_hold,maxi(0,int(peer.production.available(id))-keep))
		if take>0:held[id]=take;to_hold-=take
		if to_hold==0:break
	if not ck(to_hold==0 and peer.production.reserve_inputs(held,"fixture:barter-food-hold") and peer.survival.ration_food_available()==required,"Actual owned edible stock held, preserving precisely tomorrow's required rations"):peer.close_site_clearance();return false
	var before:Dictionary=peer.production.snapshot();var money_before:Dictionary=peer.money.snapshot()
	var denied:Dictionary=peer.material_barter_quote(site.id,"wild_apple",2,"cobble",site.lat,site.lon,day)
	ck(not denied.ok and str(denied.reason).contains("Food barter protected") and peer.production.snapshot()==before and peer.money.snapshot()==money_before and peer.player_trade.snapshot().is_empty(),"Barter cannot consume protected food or create coin/receipt")
	peer.close_site_clearance();return failures==0

func run()->void:
	root.size=Vector2i(640,320)
	for i in 6:await process_frame
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual ordinary V2 world and owners"):quit(1);return
	s.set_site_async_generation(false)
	if not exact_geometry():quit(1);return
	var camp:=find_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and gather_other_stock(w,s,e) and collect_sources(w,s) and gather_mineral(w,s,"cobble",[43811962,87578895],70) and gather_mineral(w,s,"river_gravel",[43804466,87596256],70),"All actual finite seeded wilderness and opening stock"):quit(1);return
	var starter:=build_paid(w,s,"BLD-000031",camp,0)
	if not ck(not starter.is_empty(),"Actual ordinary paid starter stage"):quit(1);return
	var day:=0
	for at in range(1,25):
		day=at
		if not ck(day_to(e,s,day),"Elapsed named construction day"):quit(1);return
		if s.current_era()=="Neolithic" and s.construction.is_operational(starter.id):break
	if not ck(s.current_era()=="Neolithic" and s.research.restore({"schema":1,"earned":10,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Actual Neolithic completed structure; explicit inherited QA research-point acceleration only"):quit(1);return
	if not ck(s.command({"api":1,"action":"research_unlock","research_id":Trade.GATE},day).ok and not s.money.active() and s.money.public_balance==0 and s.money.treasury==0,"Actual Neolithic Industry unlocked without currency"):quit(1);return
	var coords:=find_site(w,s,Trade.ID,camp,day)
	if not ck(not coords.is_empty(),"Actual first drained trade site"):quit(1);return
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":Trade.ID,"lat":coords[0],"lon":coords[1],"accept_conditional":true},day)
	if not ck(placed.ok and s.command({"api":1,"action":"set_crew","instance_id":placed.instance.id,"workers":8},day).ok,"Actual paid first barter yard"):quit(1);return
	var yard:Dictionary=placed.instance
	coords=find_site(w,s,Trade.ID,camp,day)
	if not ck(not coords.is_empty(),"Actual second drained trade site"):quit(1);return
	var placed2:Dictionary=s.command({"api":1,"action":"place","definition_id":Trade.ID,"lat":coords[0],"lon":coords[1],"accept_conditional":true},day)
	if not ck(placed2.ok and s.command({"api":1,"action":"set_crew","instance_id":placed2.instance.id,"workers":8},day).ok,"Actual paid second barter yard"):quit(1);return
	var other:Dictionary=placed2.instance
	ck(not s.material_barter_quote(yard.id,"oak_log",2,"cobble",yard.lat,yard.lon,day).ok,"Unbuilt yard denies barter")
	for at in range(day+1,day+20):
		day=at
		if not ck(day_to(e,s,day),"Actual elapsed real yard workday"):quit(1);return
		if s.construction.is_operational(yard.id) and s.construction.is_operational(other.id):break
	if not ck(s.construction.is_operational(yard.id) and s.construction.is_operational(other.id) and actual_paid(s,yard) and actual_paid(s,other) and not s.money.active() and s.money.public_balance==0 and s.money.treasury==0,"Both exact construction bills consumed; money still zero and inactive"):quit(1);return
	var original:=checkpoint(w,s,e,camp)
	var view:Dictionary=s.material_trade_view(yard.id,yard.lat,yard.lon,day)
	ck(not view.ok and view.barter_mode and view.barter_ok and view.barter_serial==1 and view.rows.size()==17 and view.rows.all(func(r):return Trade.INITIAL.has(r.id) and not r.get("sale_only",false)) and row(view,"cobble").merchant==40,"Actual pre-currency barter visible, no ordinary paid trade")
	var remote:Array=w.geodesic(yard.lat,yard.lon,240,0)
	ck(not s.material_barter_quote(yard.id,"oak_log",2,"cobble",remote[0],remote[1],day).ok and not s.material_barter_quote(starter.id,"oak_log",2,"cobble",starter.lat,starter.lon,day).ok,"Remote or wrong site refused")
	for args in [["oak_log",1,"cobble"],["oak_log",25,"cobble"],["oak_log",2,"oak_log"],["oak_log",2,"cast_bronze"],["oak_log",2,"wild_apple"],["oak_log",1.5,"cobble"]]:
		ck(not s.material_barter_quote(yard.id,args[0],args[1],args[2],yard.lat,yard.lon,day).ok,"Invalid, indivisible or unavailable exact exchange refused "+str(args))
	ck(not s.material_trade_quote(yard.id,"sale","oak_log",2,yard.lat,yard.lon,day).ok and checkpoint(w,s,e,camp)==original,"No OriginCoin trade or ledger mutation before explicit confirmation")
	if not food_reserve_check(w,original,yard,day):quit(1);return
	ck(checkpoint(w,s,e,camp)==original,"Isolated ration-floor test leaves original city unchanged")
	var q:Dictionary=s.material_barter_quote(yard.id,"oak_log",2,"cobble",yard.lat,yard.lon,day)
	if not ck(q.ok and q.give_units==2 and q.take_units==3 and q.value==6 and q.serial==1,"Two actual logs for exactly three finite cobble units, no residual credit"):quit(1);return
	var bad:=barter_command(q);bad.take_units=4
	ck(not s.command_material_barter(bad,yard.lat,yard.lon,day).ok and checkpoint(w,s,e,camp)==original,"Forged incoming quantity refused atomically")
	bad=barter_command(q);bad.value=1
	ck(not s.command_material_barter(bad,yard.lat,yard.lon,day).ok and checkpoint(w,s,e,camp)==original,"Forged value refused atomically")
	bad=barter_command(q);bad.serial=2
	ck(not s.command_material_barter(bad,yard.lat,yard.lon,day).ok and checkpoint(w,s,e,camp)==original,"Forged serial refused atomically")
	ck(not s.production.credit_external("cobble",1,Trade.barter_receipt("take",1,yard.id)) and not s.production.reserve_inputs({"oak_log":1},Trade.barter_receipt("give",1,yard.id)),"Ordinary generic receipt APIs cannot forge typed barter stock")
	var panel:=TradePanel.new();root.add_child(panel);panel.enable_city_style();panel.position=Vector2.ZERO;panel.size=root.get_visible_rect().size
	var scale:=TradeGeometry.screen_from_local(panel).y.length()
	panel.set_mobile_touch_style(ceilf(48.0/scale),roundi(14.0/scale))
	var sent:Array[Dictionary]=[]
	var dispatch:=func(raw:Dictionary):
		sent.append(raw.duplicate(true))
		if raw.action=="confirm_material_barter":return s.command_material_barter(raw,yard.lat,yard.lon,day)
		return s.command_material_trade(raw,yard.lat,yard.lon,day)
	if not ck(panel.bind(s.construction,s.production,func():return s.context(yard.lat,yard.lon),dispatch),"Actual compact construction desk dispatch"):quit(1);return
	panel.bind_material_trade(func(id):return s.material_trade_view(id,yard.lat,yard.lon,day),func(id,kind,res,units):return s.material_trade_quote(id,kind,res,units,yard.lat,yard.lon,day),func(id,give,units,take):return s.material_barter_quote(id,give,units,take,yard.lat,yard.lon,day))
	panel.show();panel._switch_tab(1)
	if not ck(panel.select_building_instance(yard.id) and panel._trade_desk._barter_desk.visible and not panel._trade_desk._currency_box.visible,"Actual placed yard displays barter interface before currency"):quit(1);return
	var desk=panel._trade_desk._barter_desk
	if not ck(select_resource(desk._give,"oak_log") and select_resource(desk._take,"cobble"),"Actual exact owned/merchant goods selected"):quit(1);return
	desk._units.value=2
	for i in 6:await process_frame
	panel._tab_scroll.ensure_control_visible(desk.review)
	for i in 6:await process_frame
	var review_bounds:=trade_rect(desk.review)
	if not ck(review_bounds.size.x>=47.5 and review_bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(review_bounds),"Physical compact Review at least 48px"):quit(1);return
	await trade_pointer(review_bounds.get_center(),true);await trade_pointer(review_bounds.get_center(),false)
	if not ck(not desk.confirm.disabled and desk._quote.give_resource=="oak_log" and desk._quote.take_units==3 and sent.is_empty() and checkpoint(w,s,e,camp)==original,"Physical Review exact exchange only; no transaction yet"):quit(1);return
	for i in 6:await process_frame
	panel._tab_scroll.ensure_control_visible(desk.confirm)
	for i in 6:await process_frame
	var confirm_bounds:=trade_rect(desk.confirm)
	if not ck(confirm_bounds.size.x>=47.5 and confirm_bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(confirm_bounds),"Physical compact Confirm at least 48px"):quit(1);return
	await trade_pointer(confirm_bounds.get_center(),true)
	desk._units.value=4;desk.review.pressed.emit()
	await trade_pointer(confirm_bounds.get_center(),false)
	ck(sent.is_empty() and checkpoint(w,s,e,camp)==original,"Held confirmation cannot exchange different newly reviewed quantity")
	desk._units.value=2;desk.review.pressed.emit()
	var logs:int=s.production.available("oak_log");var stone:int=s.production.available("cobble")
	desk.confirm.pressed.emit()
	if not ck(sent.size()==1 and s.production.available("oak_log")==logs-2 and s.production.available("cobble")==stone+3 and s.money.public_balance==0 and s.money.treasury==0 and not s.money.active() and s.money.trade_receipts().is_empty(),"Actual physical goods move once; no currency owner change"):quit(1);return
	var barter_state:Dictionary=s.player_trade.snapshot()
	ck(barter_state.schema==6 and barter_state.rows.is_empty() and barter_state.barter.size()==1 and s.production.reservation(Trade.barter_receipt("give",1,yard.id)).requirements=={"oak_log":2} and s.production.snapshot().external[Trade.barter_receipt("take",1,yard.id)].quantity==3,"Exact two typed stock receipts; independent currency row list empty")
	var after:=checkpoint(w,s,e,camp)
	ck(not s.command_material_barter(barter_command(q),yard.lat,yard.lon,day).ok and checkpoint(w,s,e,camp)==after,"Replayed barter quote cannot duplicate incoming goods")
	var other_view:Dictionary=s.material_trade_view(other.id,other.lat,other.lon,day)
	ck(other_view.barter_ok and row(other_view,"cobble").merchant==37 and row(other_view,"oak_log").merchant==22,"Both paid yards share one finite stock pool")
	# Consume the original finite merchant stone lot exactly, using actual
	# previously owned logs and branches. No new stock or money is granted.
	for exchange in [["oak_log",16],["oak_branch",24],["oak_branch",2]]:
		var settled:=barter(s,other,exchange[0],exchange[1],"cobble",day)
		if not ck(settled.ok,"Actual successive stone barter "+str(exchange)):quit(1);return
	view=s.material_trade_view(yard.id,yard.lat,yard.lon,day)
	if not ck(row(view,"cobble").merchant==0 and not s.material_barter_quote(yard.id,"oak_log",2,"cobble",yard.lat,yard.lon,day).ok and s.money.trade_receipts().is_empty(),"Exact finite merchant stone exhaustion, no automatic restock"):quit(1);return
	panel.queue_free();await process_frame
	var saved:=checkpoint(w,s,e,camp)
	var loaded:=s.load_snapshot(saved)
	if not ck(not loaded.is_empty() and checkpoint(w,s,loaded.ecology,camp)==saved and not s.money.active(),"Ordinary pre-currency barter save restores exact paired receipts"):quit(1);return
	e=loaded.ecology
	var forged:=saved.duplicate(true);forged.player_material_trade.barter[0].take_units+=1
	ck(s.load_snapshot(forged).is_empty(),"Tampered barter incoming count rejected")
	forged=saved.duplicate(true);forged.player_material_trade.erase("barter")
	ck(s.load_snapshot(forged).is_empty(),"Missing barter history cannot authorize actual receipts")
	forged=saved.duplicate(true);forged.player_material_trade.barter[0].instance_id=other.id
	ck(s.load_snapshot(forged).is_empty(),"Unrelated paid yard cannot authorize exact paired receipts")
	forged=saved.duplicate(true);forged.player_material_trade.barter[0].value+=1
	ck(s.load_snapshot(forged).is_empty(),"Tampered exact value rejected")
	ck(checkpoint(w,s,e,camp)==saved,"All forged restore attempts preserve current live city")
	# Currency transition keeps the exact same merchant stock and requires
	# actually selling goods before the player may purchase with credits.
	if not ck(day_to(e,s,day+1),"Actual next completed day, no automatic merchant restock"):quit(1);return
	day+=1
	view=s.material_trade_view(yard.id,yard.lat,yard.lon,day)
	ck(view.barter_ok and row(view,"cobble").merchant==0,"Exhausted stock persists across real day")
	if not ck(s.command({"api":1,"action":"research_unlock","research_id":"currency_cloth"},day).ok and s.money.active() and s.money.public_balance==0 and s.money.treasury==12000,"Actual currency research activates finite merchant credits only; no player grant"):quit(1);return
	view=s.material_trade_view(yard.id,yard.lat,yard.lon,day)
	ck(view.ok and not view.barter_mode and not view.barter_ok and row(view,"cobble").merchant==0 and not s.material_barter_quote(yard.id,"oak_log",2,"cobble",yard.lat,yard.lon,day).ok,"Currency UI switches; no retroactive stock reset or barter after research")
	var restored_panel:=TradePanel.new();root.add_child(restored_panel)
	if not ck(restored_panel.bind(s.construction,s.production,func():return s.context(yard.lat,yard.lon),dispatch),"Actual new construction panel binds restored owners"):quit(1);return
	restored_panel.bind_material_trade(func(id):return s.material_trade_view(id,yard.lat,yard.lon,day),func(id,kind,res,units):return s.material_trade_quote(id,kind,res,units,yard.lat,yard.lon,day),func(id,give,units,take):return s.material_barter_quote(id,give,units,take,yard.lat,yard.lon,day))
	restored_panel.show();restored_panel._switch_tab(1)
	ck(restored_panel.select_building_instance(yard.id) and restored_panel._trade_desk._currency_box.visible and not restored_panel._trade_desk._barter_desk.visible,"Actual restored yard selects only currency controls after research, no stale barter")
	restored_panel.queue_free();await process_frame
	var sale:Dictionary=s.material_trade_quote(yard.id,"sale","oak_log",2,yard.lat,yard.lon,day)
	if not ck(sale.ok and s.command_material_trade(trade_command(sale),yard.lat,yard.lon,day).ok and s.money.public_balance==6,"Actual post-barter sale earns exactly six OriginCoin"):quit(1);return
	var buy:Dictionary=s.material_trade_quote(yard.id,"buy","alluvial_clay",2,yard.lat,yard.lon,day)
	if not ck(buy.ok and s.command_material_trade(trade_command(buy),yard.lat,yard.lon,day).ok and s.money.public_balance==2,"Actual currency purchase uses earned credits only"):quit(1);return
	var mixed:=checkpoint(w,s,e,camp)
	ck(mixed.player_material_trade.schema==6 and mixed.player_material_trade.rows.size()==2 and mixed.player_material_trade.barter.size()==4 and s.money.trade_receipts().size()==2 and s.production.audit().valid and s.money.audit().valid,"Actual mixed save has four physical barter histories, two currency receipts and conserved ledgers")
	loaded=s.load_snapshot(mixed)
	if not ck(not loaded.is_empty() and checkpoint(w,s,loaded.ecology,camp)==mixed,"Mixed barter/currency save roundtrip exact"):quit(1);return
	e=loaded.ecology
	forged=mixed.duplicate(true);forged.player_material_trade.barter[0].day=day
	ck(s.load_snapshot(forged).is_empty() and checkpoint(w,s,e,camp)==mixed,"Post-dated historical barter proof refused; exact current state retained")
	print("PRE_CURRENCY_BARTER_QA checks=",checks," failures=",failures," barter=",mixed.player_material_trade.barter.size()," currency=",mixed.player_material_trade.rows.size()," merchant_cobble=",row(view,"cobble").merchant," day=",day," state_sha256=",JSON.stringify(mixed,"",true,true).sha256_text())
	s.close_site_clearance();quit(1 if failures else 0)
