extends "res://game/tests/verify_winnowing_yard.gd"
## Normal seeded settlement, exact paid original yard and ordinary actual
## public money owner. No fixture stocks, fees, taxes, wages or passive
## player balance grants. Explicitly accelerate inherited research points
## only; every construction/job and material is actually paid/acquired.
const Trade=preload("res://game/scripts/city_player_material_trade.gd")
const TradePanel=preload("res://game/scripts/construction_panel.gd")
const TradeGeometry=preload("res://game/scripts/physical_screen_geometry.gd")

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

# An isolated restore of the actual paid yard adds only temporary holds
# of owned material. The normal city fixture and its trade history remain
# exactly unchanged; there is no synthetic stock or currency grant.
func verify_live_review_refresh(w,source:Dictionary,site:Dictionary,day:int)->bool:
	var peer:=Session.new()
	if not ck(peer.configure(w) and not peer.load_snapshot(source).is_empty(),"Actual paid city restored independently for incoming reservation test"):return false
	var desk:=preload("res://game/ui/material_trade_panel.gd").new();root.add_child(desk)
	desk.configure(func(id):return peer.material_trade_view(id,site.lat,site.lon,day),func(id,kind,res,units):return peer.material_trade_quote(id,kind,res,units,site.lat,site.lon,day),func(cmd):return peer.command_material_trade(cmd,site.lat,site.lon,day))
	desk.refresh(site.id)
	var owned:int=peer.production.available("oak_log")
	if not ck(owned>10 and select_resource(desk._resource,"oak_log"),"Actual existing available owned logs for reserve-change test"):desk.free();peer.close_site_clearance();return false
	desk._units.value=10;desk._keep.value=owned-10
	if not ck(peer.production.reserve_inputs({"oak_log":1},"fixture:trade-review:first-hold"),"Ordinary stock owner reserves one existing log between the displayed view and Review"):desk.free();peer.close_site_clearance();return false
	var stock_before:Dictionary=peer.production.snapshot();var money_before:Dictionary=peer.money.snapshot();var trade_before:Dictionary=peer.player_trade.snapshot()
	if not ck(peer.material_trade_quote(site.id,"sale","oak_log",10,site.lat,site.lon,day).ok,"Bare owner quantity remains valid although manual protection now fails"):desk.free();peer.close_site_clearance();return false
	desk.quote_button.pressed.emit()
	if not ck(desk.confirm_button.disabled and desk._quote.is_empty() and desk._quote_label.text.contains("Reduce the sale") and peer.production.snapshot()==stock_before and peer.money.snapshot()==money_before and peer.player_trade.snapshot()==trade_before,"Fresh normal Review rejects updated stock-protection breach before enabling Confirm"):desk.free();peer.close_site_clearance();return false
	desk._keep.value=0
	desk._stocked.button_pressed=true;desk._search.text="oak_log";desk._search.text_changed.emit(desk._search.text)
	if not ck(desk._goods.size()==1 and desk._selected_id()=="oak_log","Filtered selected resource remains while a positive available balance exists"):desk.free();peer.close_site_clearance();return false
	if not ck(peer.production.reserve_inputs({"oak_log":owned-1},"fixture:trade-review:second-hold"),"Reserve all remaining owned logs through the real stock owner"):desk.free();peer.close_site_clearance();return false
	stock_before=peer.production.snapshot()
	desk.quote_button.pressed.emit()
	if not ck(desk._goods.is_empty() and desk._selected_id().is_empty() and desk.confirm_button.disabled and desk._quote.is_empty() and peer.production.snapshot()==stock_before and peer.money.snapshot()==money_before and peer.player_trade.snapshot()==trade_before,"Fresh normal Review clears a now-empty selected Stocked row; no hidden replacement or transfer"):desk.free();peer.close_site_clearance();return false
	if not ck(peer.production.release_reservation("fixture:trade-review:first-hold"),"Real owner restores one held log without inventing goods"):desk.free();peer.close_site_clearance();return false
	desk.refresh(site.id)
	ck(desk._goods.size()==1 and desk._selected_id().is_empty() and desk.confirm_button.disabled and desk.quote_button.disabled,"Recovered matching row never auto-selects itself after disappearing; explicit selection required")
	desk.free();peer.close_site_clearance();return failures==0

func trade_pointer(point:Vector2,down:bool)->void:
	var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=point;event.global_position=point
	root.push_input(event,false)
	await process_frame

func trade_rect(control:Control)->Rect2:
	return Rect2(TradeGeometry.point(control,Vector2.ZERO),TradeGeometry.point(control,control.size)-TradeGeometry.point(control,Vector2.ZERO))

func run()->void:
	root.size=Vector2i(640,320)
	for i in 6:await process_frame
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
	ck(view.ok and exact_early_trade_rows(s,view.rows,true) and Trade.LEGACY_INITIAL.size()==5 and Trade.NEW_GOODS.size()==12 and view.player_balance==0 and view.merchant_balance==12000,"Explicit finite abstract counterpart lot, exact era-eligible zero-stock exports; no player stock injection")
	var expected_goods:int=view.rows.size()
	var remote:Array=w.geodesic(trade_site.lat,trade_site.lon,240,0)
	ck(not s.material_trade_quote(trade_site.id,"sale","oak_log",1,remote[0],remote[1],day).ok and not s.material_trade_quote(starter.id,"sale","oak_log",1,starter.lat,starter.lon,day).ok,"Remote or wrong site cannot trade")
	ck(not s.material_trade_quote(trade_site.id,"buy","oak_log",1,trade_site.lat,trade_site.lon,day).ok and not s.material_trade_quote(trade_site.id,"sale","oak_log",25,trade_site.lat,trade_site.lon,day).ok and not s.material_trade_quote(trade_site.id,"sale","oak_log",1.5,trade_site.lat,trade_site.lon,day).ok,"Zero buyer credits and invalid quantities rejected")
	ck(not s.material_trade_quote(trade_site.id,"buy","oak_log",24,trade_site.lat,trade_site.lon,day).ok and not s.material_trade_quote(trade_site.id,"sale","glass_pane",1,trade_site.lat,trade_site.lon,day).ok,"Finite merchant capacity; unsupported resources denied")
	ck(checkpoint(w,s,e,camp)==original,"Views and rejected quotes alter no stock, credits or owner history")
	if not verify_live_review_refresh(w,original,trade_site,day):quit(1);return
	ck(checkpoint(w,s,e,camp)==original,"Independent reserve-refresh test leaves original exact city unchanged")
	# A rejected in-flight internal stock mutation unwinds only its own exact
	# uncommitted receipt, leaving all earlier genuine receipts unchanged.
	ck(s.production.begin_trade_material("sale","oak_log",1,1,day,trade_site.id),"Prepare exact fresh in-flight trade")
	ck(s.production.snapshot().is_empty() and s.snapshot(e).is_empty() and not s.production.advance_budget(day*24+1,1).complete,"Cannot serialize or step a half-committed trade")
	ck(s.production.finish_trade_material(1,false) and checkpoint(w,s,e,camp)==original,"Atomic fresh stock rollback only, no fake settled sale")
	ck(not s.production.credit_external("cobble",1,Trade.receipt("buy",1,trade_site.id)) and not s.production.reserve_inputs({"oak_log":1},Trade.receipt("sale",1,trade_site.id)),"Generic receipt APIs cannot forge typed trade ownership")
	var panel:=TradePanel.new();root.add_child(panel);panel.position=Vector2.ZERO;panel.size=root.get_visible_rect().size
	var scale:=TradeGeometry.screen_from_local(panel).y.length()
	panel.set_mobile_touch_style(ceilf(48.0/scale),roundi(14.0/scale))
	if not ck(panel.bind(s.construction,s.production,func():return s.context(trade_site.lat,trade_site.lon),func(raw):return s.command_material_trade(raw,trade_site.lat,trade_site.lon,day)),"Actual mobile construction desk with local trade dispatch"):quit(1);return
	panel.bind_material_trade(func(id):return s.material_trade_view(id,trade_site.lat,trade_site.lon,day),func(id,kind,res,units):return s.material_trade_quote(id,kind,res,units,trade_site.lat,trade_site.lon,day))
	panel.show();panel._switch_tab(1)
	if not ck(panel.select_building_instance(trade_site.id) and panel._trade_desk.visible and panel._trade_desk.quote_button.custom_minimum_size.y>=48 and panel._trade_desk.confirm_button.custom_minimum_size.y>=48,"Actual selected physical yard trade desk and mobile touch controls"):quit(1);return
	var desk=panel._trade_desk
	if not ck(select_resource(desk._resource,"oak_log"),"Actual UI selects the exact available material"):quit(1);return
	ck(desk.max_button.custom_minimum_size.x>=48 and desk.max_button.custom_minimum_size.y>=48,"Max review is a distinct mobile-size control")
	# Refreshing an open dropdown must never reinterpret a held tap on
	# an old index after search/stock changes the rendered row list.
	desk._resource.show_popup();await process_frame
	if not ck(desk._resource.get_popup().visible and desk._resource.item_count==expected_goods,"Actual trade dropdown open with all original goods"):quit(1);return
	desk._search.text="oak_log";desk._search.text_changed.emit(desk._search.text);await process_frame
	if not ck(not desk._resource.get_popup().visible and desk._resource.item_count==1 and desk._selected_id()=="oak_log","Changed filtered rows close prior popup and preserve exact still-present ID"):quit(1);return
	desk._resource.show_popup();await process_frame
	desk._search.text="OAK LOG";desk._search.text_changed.emit(desk._search.text);await process_frame
	ck(desk._resource.get_popup().visible and desk._resource.item_count==1 and desk._selected_id()=="oak_log","Equivalent search retains unchanged rendered popup and selected ID")
	desk._search.text="alluvial clay";desk._search.text_changed.emit(desk._search.text);await process_frame
	ck(not desk._resource.get_popup().visible and desk._selected_id().is_empty() and desk.confirm_button.disabled and checkpoint(w,s,e,camp)==original,"Different filtered row closes popup, removes prior ID and creates no transaction")
	desk._search.text="";desk._search.text_changed.emit("")
	if not ck(select_resource(desk._resource,"oak_log"),"Explicitly restore exact good after popup refresh test"):quit(1);return
	# Search and stock availability are presentation-only filters backed by
	# the ordinary merchant view. They never create a trade or auto-select
	# a different ID when the old one disappears from filtered rows.
	for i in 6:await process_frame
	panel._tab_scroll.ensure_control_visible(desk._search)
	for i in 6:await process_frame
	var search_bounds:=trade_rect(desk._search);var stocked_bounds:=trade_rect(desk._stocked)
	if not ck(search_bounds.size.x>=47.5 and search_bounds.size.y>=47.5 and stocked_bounds.size.x>=47.5 and stocked_bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(search_bounds) and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(stocked_bounds),"Compact physical trade search and stocked filter each retain a complete 48px target"):quit(1);return
	await trade_pointer(search_bounds.get_center(),true);await trade_pointer(search_bounds.get_center(),false)
	if not ck(desk._search.has_focus(),"Actual physical touch focuses trade search"):quit(1);return
	for ch in "OAK LOG":
		var key:=InputEventKey.new();key.pressed=true;key.unicode=ch.unicode_at(0);key.keycode=ch.unicode_at(0);root.push_input(key,false);await process_frame
	ck(desk._search.text=="OAK LOG" and desk._goods.size()==1 and desk._selected_id()=="oak_log" and desk._filter_status.text.contains("1 / %d"%expected_goods),"Typed case-insensitive multiword name/ID search retains exact selected good")
	desk.quote_button.pressed.emit()
	ck(not desk.confirm_button.disabled and desk._quote.resource=="oak_log","Filtered exact good still reviews a real quote")
	desk._search.text="unavailable-zz999";desk._search.text_changed.emit(desk._search.text)
	ck(desk._goods.is_empty() and desk._resource.selected<0 and desk.confirm_button.disabled and desk.max_button.disabled and desk.quote_button.disabled and desk._filter_status.text.contains("No matching"),"No-match filter clears quote and disables actions rather than selecting another material")
	desk.confirm_button.pressed.emit();desk.max_button.pressed.emit()
	ck(checkpoint(w,s,e,camp)==original,"No-match direct and Max actions alter neither ledger")
	desk._search.text="";desk._search.text_changed.emit("")
	ck(desk._goods.size()==expected_goods and desk._resource.selected<0 and desk.confirm_button.disabled and desk.max_button.disabled,"Clearing search does not silently choose a replacement resource")
	var category:String=view.rows.filter(func(r):return r.id=="oak_log")[0].category
	desk._search.text=category;desk._search.text_changed.emit(category)
	if not ck(not category.is_empty() and desk._goods.any(func(r):return r.id=="oak_log") and desk._goods.size()<expected_goods and desk._resource.selected<0,"Exact category search narrows current authority goods without assigning a resource"):quit(1);return
	desk._search.text="oak_log";desk._search.text_changed.emit(desk._search.text)
	if not ck(desk._goods.size()==1 and select_resource(desk._resource,"oak_log") and not desk._filter_status.text.contains("Select a good"),"Exact asset ID search lets player explicitly reselect that good and clears the selection prompt"):quit(1);return
	desk._search.text="";desk._search.text_changed.emit("")
	for i in 6:await process_frame
	panel._tab_scroll.ensure_control_visible(desk._stocked)
	for i in 6:await process_frame
	await trade_pointer(trade_rect(desk._stocked).get_center(),true);await trade_pointer(trade_rect(desk._stocked).get_center(),false)
	ck(desk._stocked.button_pressed and desk._goods.map(func(r):return r.id)==view.rows.filter(func(r):return r.owned>0).map(func(r):return r.id) and desk._selected_id()=="oak_log","Physical Stocked control uses exact owned sale inventory and retains selected ID")
	desk._direction.select(1);desk._direction.item_selected.emit(1)
	ck(desk._goods.map(func(r):return r.id)==view.rows.filter(func(r):return r.merchant>0).map(func(r):return r.id) and desk._selected_id()=="oak_log","Changing direction filters exact merchant purchase inventory, not fabricated availability")
	desk.max_button.pressed.emit()
	ck(desk.confirm_button.disabled and checkpoint(w,s,e,camp)==original,"Zero-credit max purchase is refused without any transfer")
	desk._direction.select(0);desk._direction.item_selected.emit(0)
	for i in 6:await process_frame
	panel._tab_scroll.ensure_control_visible(desk._stocked)
	for i in 6:await process_frame
	await trade_pointer(trade_rect(desk._stocked).get_center(),true);await trade_pointer(trade_rect(desk._stocked).get_center(),false)
	ck(not desk._stocked.button_pressed and desk._goods.size()==expected_goods and desk._selected_id()=="oak_log","Disabling Stocked restores full genuine menu and retains selected good")
	desk._units.value=1;desk.quote_button.pressed.emit()
	if not ck(not desk.confirm_button.disabled and desk._quote.resource=="oak_log","Real quote available for direct identity guard test"):quit(1);return
	for index in desk._resource.item_count:
		if desk._resource.get_item_metadata(index)=="alluvial_clay":desk._resource.select(index);break
	desk.confirm_button.pressed.emit()
	ck(desk.confirm_button.disabled and desk._quote_label.text.contains("selection changed") and checkpoint(w,s,e,camp)==original,"Even a selection update without signal cannot dispatch a quote for the wrong visible resource")
	if not ck(select_resource(desk._resource,"oak_log"),"Restore exact good after unsignaled selection guard"):quit(1);return
	var logs:int=s.production.available("oak_log")
	desk._keep.value=logs-9
	for i in 6:await process_frame
	panel._tab_scroll.ensure_control_visible(desk.max_button)
	for i in 6:await process_frame
	var max_bounds:=trade_rect(desk.max_button)
	if not ck(max_bounds.size.x>=47.5 and max_bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(max_bounds),"Physical compact 640×320 Max button remains within display and at least 48px: "+str(max_bounds)):quit(1);return
	var tap:=max_bounds.get_center()
	await trade_pointer(tap,true)
	if not ck(desk._armed_actions.has("MaterialTradeMax"),"Actual physical Max touch arms exact current UI identity"):quit(1);return
	if not ck(select_resource(desk._resource,"alluvial_clay"),"Change actual good while Max pointer held"):quit(1);return
	await trade_pointer(tap,false)
	ck(desk.confirm_button.disabled and desk._quote.is_empty() and checkpoint(w,s,e,camp)==original,"Stale held Max touch cannot review a different good or transfer stock")
	if not ck(select_resource(desk._resource,"oak_log"),"Restore exact original good"):quit(1);return
	await trade_pointer(tap,true)
	if not ck(desk._armed_actions.has("MaterialTradeMax"),"Second held Max press before a filter change"):quit(1);return
	desk._search.text="alluvial_clay";desk._search.text_changed.emit(desk._search.text)
	await trade_pointer(tap,false)
	ck(desk._selected_id().is_empty() and desk.confirm_button.disabled and desk._quote.is_empty() and checkpoint(w,s,e,camp)==original,"Held Max cannot create a quote for a newly filtered resource")
	desk._search.text="";desk._search.text_changed.emit("")
	if not ck(select_resource(desk._resource,"oak_log"),"Restore exact original good after filtering"):quit(1);return
	desk._keep.value=logs-9
	for i in 6:await process_frame
	panel._tab_scroll.ensure_control_visible(desk.max_button)
	for i in 6:await process_frame
	tap=trade_rect(desk.max_button).get_center()
	for repeat in 2:
		await trade_pointer(tap,true)
		await trade_pointer(tap,false)
		ck(not desk.confirm_button.disabled and int(desk._units.value)==9 and desk._quote.units==9 and desk._quote.keep==logs-9 and checkpoint(w,s,e,camp)==original,"Repeated physical Max review honors stock protection and changes neither ledger")
	desk._keep.value=logs;desk.max_button.pressed.emit()
	ck(desk.confirm_button.disabled and desk._quote_label.text.contains("protected stock floor") and checkpoint(w,s,e,camp)==original,"All owned stock protected, including on Max review")
	desk._units.value=10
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
	for i in 6:await process_frame
	panel._tab_scroll.ensure_control_visible(desk.confirm_button)
	for i in 6:await process_frame
	var confirm_bounds:=trade_rect(desk.confirm_button)
	if not ck(confirm_bounds.size.x>=47.5 and confirm_bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(confirm_bounds),"Physical compact confirm control remains touch sized"):quit(1);return
	await trade_pointer(confirm_bounds.get_center(),true)
	if not ck(desk._armed_actions.has("ConfirmMaterialTrade"),"Actual physical confirm touch arms the reviewed quote"):quit(1);return
	desk._units.value=9;desk.quote_button.pressed.emit()
	await trade_pointer(confirm_bounds.get_center(),false)
	if not ck(checkpoint(w,s,e,camp)==original,"Held confirmation cannot spend or sell a different newly reviewed quantity"):quit(1);return
	desk._units.value=10;desk.quote_button.pressed.emit()
	desk.confirm_button.pressed.emit()
	if not ck(s.money.public_balance==30 and s.money.treasury==11970 and s.production.available("oak_log")==logs-10 and s.production.reservation(Trade.receipt("sale",1,trade_site.id)).requirements=={"oak_log":10},"Actual UI sale: ten owned logs move to partner and exactly 30 credits transfer to player"):quit(1);return
	var saved_sale:=checkpoint(w,s,e,camp)
	ck(not s.command_material_trade(trade_command(old_quote),trade_site.lat,trade_site.lon,day).ok and checkpoint(w,s,e,camp)==saved_sale,"Stale duplicate confirmation no second credit")
	var after_sale:Dictionary=s.material_trade_view(trade_site.id,trade_site.lat,trade_site.lon,day)
	ck(after_sale.rows.filter(func(r):return r.id=="oak_log")[0].merchant==30,"Sold stock enters same finite counterpart inventory")
	var other_view:Dictionary=s.material_trade_view(second_site.id,second_site.lat,second_site.lon,day)
	ck(other_view.ok and other_view.rows==after_sale.rows and other_view.merchant_balance==after_sale.merchant_balance and other_view.player_balance==after_sale.player_balance,"A second actual paid yard exposes the SAME finite merchant stock and coin pool")
	desk._direction.select(1);desk._direction.item_selected.emit(1)
	desk._search.text="alluvial clay";desk._search.text_changed.emit(desk._search.text)
	if not ck(desk._goods.size()==1 and select_resource(desk._resource,"alluvial_clay"),"Select exact filtered finite counterpart material"):quit(1);return
	desk.max_button.pressed.emit()
	ck(desk._search.text=="alluvial clay" and desk._goods.size()==1 and desk._selected_id()=="alluvial_clay","Fresh Max reread preserves filter and exact selected ID across live owner balance change")
	ck(not desk.confirm_button.disabled and desk._quote.units==15 and int(desk._units.value)==15 and desk._quote.amount==30 and checkpoint(w,s,e,camp)==saved_sale,"Max purchase refreshes real credits after prior sale and reviews exactly 15 affordable units without spending")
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
	ck(panel.select_building_instance(starter.id) and not panel._trade_desk.visible and desk._search.text.is_empty() and desk._all_goods.is_empty(),"Other building cannot inherit trade controls or stale search data")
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

# Historical ordinary goods remain exact while newly admitted manufactured
# goods may appear as zero-origin export-only rows at their actual era.
# Derive the complete expected set from the authored output catalog, not
# the view count itself. No external import is admitted in these early rows.
static func exact_early_trade_rows(owner,rows:Array,opening_base:bool=false)->bool:
	var expected:Dictionary=Trade.INITIAL.duplicate()
	var exports:Dictionary={}
	for id in Trade.TextileExports.ids()+Trade.WoodExports.ids()+Trade.MasonryExports.ids():
		if owner.catalog.has_resource(id) and owner.catalog.era_allows(owner.current_era(),str(owner.catalog.resource(id).get("era",""))):
			expected[id]=0;exports[id]=true
	var seen:Dictionary={}
	for row in rows:
		if not expected.has(row.id) or seen.has(row.id):return false
		seen[row.id]=true
		if exports.has(row.id):
			if row.merchant!=0 or not row.get("sale_only",false) or not row.get("player_sales_only",false) or row.buy_price!=0 or row.sell_price!=Trade.sale_only_price(row.id):return false
		elif opening_base and int(row.merchant)!=int(expected[row.id]):return false
	return seen.size()==expected.size()
