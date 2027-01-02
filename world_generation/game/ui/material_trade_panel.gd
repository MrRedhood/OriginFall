extends VBoxContainer
## Selected, physically placed materials-yard desk. Quotes are read-only;
## only the explicit confirmation button submits the exact quote token.
const UITheme=preload("res://game/ui/workbench_theme.gd")
const DeskStyle=preload("res://game/ui/compact_management_ui.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const BarterDesk=preload("res://game/ui/material_barter_panel.gd")
var _view_provider:Callable
var _quote_provider:Callable
var _dispatch:Callable
var _barter_quote_provider:Callable
var _currency_box:VBoxContainer
var _barter_desk
var _site:=""
var _quote:Dictionary={}
var _key:Array=[]
# _all_goods is the latest exact read-only owner projection. _goods is
# only the filtered dropdown list; all action IDs come from that exact row.
var _all_goods:Array=[]
var _goods:Array=[]
var _goods_signature:Array=[]
var _site_ready:=false
var _search:LineEdit
var _stocked:Button
var _filter_status:Label
var _info:Label
var _direction:OptionButton
var _resource:OptionButton
var _units:SpinBox
var max_button:Button
var _keep:SpinBox
var _winter_floor:Button
var _history:Label
var _quote_label:Label
var quote_button:Button
var confirm_button:Button
var _syncing:=false
var _action_revision:=0
var _press_sequence:=0
var _armed_actions:Dictionary={}
var _touch_size:=Vector2.ZERO

func _ready()->void:
	name="MaterialTradeDesk"
	theme=UITheme.create_city()
	_currency_box=VBoxContainer.new();_currency_box.add_theme_constant_override("separation",5);add_child(_currency_box)
	DeskStyle.band(_currency_box,"Trade · OriginCoin","Finance")
	_info=DeskStyle.details(_currency_box)
	_direction=OptionButton.new();_direction.name="MaterialTradeDirection";DeskStyle.picker(_direction);_direction.custom_minimum_size.y=48;_direction.add_item("Sell to merchant");_direction.add_item("Buy from merchant");_currency_box.add_child(_direction)
	var search_row:=HBoxContainer.new();_currency_box.add_child(search_row)
	_search=LineEdit.new();_search.name="MaterialTradeSearch";_search.placeholder_text="Find goods";_search.max_length=80;_search.clear_button_enabled=true;_search.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_search.custom_minimum_size.y=48;search_row.add_child(_search)
	_stocked=Button.new();_stocked.name="MaterialTradeStocked";_stocked.text="Stocked";_stocked.toggle_mode=true;_stocked.tooltip_text="Show goods with owned stock when selling, or merchant stock when buying. A quote may still be refused.";_stocked.custom_minimum_size=Vector2(72,48);search_row.add_child(_stocked)
	_filter_status=Label.new();_filter_status.name="MaterialTradeFilterStatus";_filter_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_filter_status.hide();_currency_box.add_child(_filter_status)
	_resource=OptionButton.new();_resource.name="MaterialTradeResource";DeskStyle.picker(_resource);_resource.custom_minimum_size.y=48;_currency_box.add_child(_resource)
	var units_row:=HBoxContainer.new();_currency_box.add_child(units_row)
	_units=SpinBox.new();_units.name="MaterialTradeUnits";_units.custom_minimum_size.y=48;_units.min_value=1;_units.max_value=24;_units.step=1;_units.rounded=true;_units.value=1;_units.size_flags_horizontal=Control.SIZE_EXPAND_FILL;units_row.add_child(_units)
	max_button=Button.new();max_button.name="MaterialTradeMax";max_button.text="Max";max_button.custom_minimum_size=Vector2(64,48);max_button.tooltip_text="Review the largest valid trade without spending or transferring anything.";units_row.add_child(max_button);max_button.pressed.connect(_read_max_quote)
	_history=DeskStyle.details(_currency_box)
	_keep=SpinBox.new();_keep.name="ProtectedStock";_keep.prefix="Keep at least";_keep.min_value=0;_keep.max_value=1000000000;_keep.rounded=true;_keep.custom_minimum_size.y=48;_currency_box.add_child(_keep)
	_keep.value_changed.connect(func(_v):_forget_quote())
	_winter_floor=Button.new();_winter_floor.name="UseWinterFuelFloor";_winter_floor.custom_minimum_size.y=48;_winter_floor.hide();_currency_box.add_child(_winter_floor)
	_winter_floor.pressed.connect(_use_winter_floor)
	quote_button=Button.new();quote_button.name="MaterialTradeQuote";quote_button.text="Review trade quote";quote_button.custom_minimum_size.y=48;_currency_box.add_child(quote_button);quote_button.pressed.connect(_read_quote)
	_quote_label=DeskStyle.details(_currency_box)
	confirm_button=Button.new();confirm_button.name="ConfirmMaterialTrade";confirm_button.text="Confirm exact trade";confirm_button.custom_minimum_size.y=48;confirm_button.disabled=true;DeskStyle.primary(confirm_button);_currency_box.add_child(confirm_button);confirm_button.pressed.connect(_confirm)
	_direction.item_selected.connect(func(_i):_filter_changed())
	_search.text_changed.connect(func(_text):_filter_changed())
	_stocked.toggled.connect(func(_on):_filter_changed())
	_resource.item_selected.connect(func(_i):_keep.value=0;_sync_good();_update_filter_status();_forget_quote();_sync_control_state())
	_units.value_changed.connect(func(_v):_forget_quote())
	for control in [max_button,quote_button,confirm_button]:
		var action_name:String=control.name
		control.button_down.connect(_arm_action.bind(action_name))
		control.button_up.connect(_defer_disarm.bind(action_name))
	_barter_desk=BarterDesk.new();add_child(_barter_desk);_barter_desk.configure(_barter_quote_provider,_dispatch)
	get_viewport().size_changed.connect(_sync_touch_height)
	_sync_touch_height()
	hide()

# The existing construction desk is physically compact (0.75 UI scale).
# Keep trade controls reachable in actual display pixels, without changing
# any shared panel layout or relying on a logical size of 48 alone.
func _sync_touch_height()->void:
	if not is_instance_valid(max_button) or not is_inside_tree():return
	var transform:=Geometry.window_from_local(self)
	var physical_scale:=Vector2(transform.x.length(),transform.y.length())
	if not physical_scale.is_finite() or physical_scale.x<=0 or physical_scale.y<=0:return
	var touch:=Vector2(maxf(64.0,ceilf(48.0/physical_scale.x)),maxf(48.0,ceilf(48.0/physical_scale.y)))
	if touch==_touch_size:return
	_touch_size=touch
	for control in [_direction,_resource,_search,_units,_keep,_winter_floor,quote_button,confirm_button]:
		control.custom_minimum_size.y=touch.y
	max_button.custom_minimum_size=touch
	_stocked.custom_minimum_size=Vector2(maxf(72.0,touch.x),touch.y)

# A physical press may span a day/stock/site/selection refresh or another
# action. Explicitly bind the press to the current review revision. Direct
# pressed.emit calls remain possible for the existing focused UI QA.
func _arm_action(action_name:String)->void:
	_press_sequence+=1
	_armed_actions[action_name]={"revision":_action_revision,"sequence":_press_sequence}

func _defer_disarm(action_name:String)->void:
	var ticket:Dictionary=_armed_actions.get(action_name,{})
	if not ticket.is_empty():call_deferred("_disarm_action",action_name,int(ticket.sequence))

func _disarm_action(action_name:String,sequence:int)->void:
	if int(_armed_actions.get(action_name,{}).get("sequence",-1))==sequence:_armed_actions.erase(action_name)

func _accept_action(action_name:String)->bool:
	var ticket:Dictionary=_armed_actions.get(action_name,{})
	_armed_actions.erase(action_name)
	if ticket.is_empty() or int(ticket.revision)==_action_revision:return true
	_forget_quote()
	_quote_label.text="Trade changed during touch. Review again."
	return false

func _sync_good()->void:
	_keep.visible=_direction.selected==0 and _has_selected_good()
	_winter_floor.hide()
	_history.text=""
	_history.get_parent().visible=_has_selected_good()
	if not _has_selected_good():return
	var row:Dictionary=_goods[_resource.selected]
	var totals:Dictionary=row.get("activity",{})
	_history.text="All sites · sold %d · bought %d · net %d OriginCoin"%[int(totals.get("sold",0)),int(totals.get("bought",0)),int(totals.get("earned",0))-int(totals.get("spent",0))]
	var external:Dictionary=row.get("finite_external_import",{})
	if not external.is_empty():
		_history.text+="\nFinite external import: %d opening units; no passive restock."%int(external.units)
		if external.get("terminal_only",false):_history.text+=" Terminal purchase only after a real regional delivery."
		else:_history.text+=" Shared by all trade sites."
	var food:Dictionary=row.get("food_reserve",{})
	if not food.is_empty():_history.text+="\nLiving rations: %d available · %d protected · %d surplus."%[food.available,food.required,food.surplus]
	var forecast:Dictionary=row.get("winter_reserve",{})
	if not forecast.is_empty():
		_history.text+="\n%d-day camp forecast: low %.1f°C · %d heating days. %d hearths need up to %d dry firewood; %d owned available. %d residents outside projected coverage."%[forecast.horizon,forecast.low,forecast.cold_days,forecast.hearths,forecast.required,forecast.available,forecast.uncovered]
		_winter_floor.text="Keep estimated %d heat fuel units"%int(forecast.required)
		_winter_floor.visible=_direction.selected==0 and int(forecast.required)>0

func _use_winter_floor()->void:
	if not _winter_floor.visible or _winter_floor.disabled or not _has_selected_good():return
	var forecast:Dictionary=_goods[_resource.selected].get("winter_reserve",{})
	if forecast.is_empty():return
	# The player explicitly selects this floor; no automatic block on trade,
	# and raising a manually selected larger reserve is unnecessary.
	_keep.value=maxf(_keep.value,float(forecast.required))
	_forget_quote()

func configure(view_provider:Callable,quote_provider:Callable,dispatch:Callable,barter_quote_provider:Callable=Callable())->void:
	_view_provider=view_provider;_quote_provider=quote_provider;_dispatch=dispatch;_barter_quote_provider=barter_quote_provider
	if is_instance_valid(_barter_desk):_barter_desk.configure(barter_quote_provider,dispatch)
	clear()

func clear()->void:
	if is_instance_valid(_barter_desk):_barter_desk.clear()
	if is_instance_valid(_currency_box):_currency_box.show()
	_clear_currency()
	hide()

func _clear_currency()->void:
	_syncing=true
	if is_instance_valid(_keep):_keep.value=0
	if is_instance_valid(_search):_search.text=""
	if is_instance_valid(_stocked):_stocked.set_pressed_no_signal(false)
	if is_instance_valid(_resource):
		if _resource.get_popup().visible:_resource.get_popup().hide()
		_resource.clear()
	if is_instance_valid(_filter_status):_filter_status.hide()
	_site="";_all_goods=[];_goods=[];_goods_signature=[];_key=[];_quote={};_site_ready=false
	_syncing=false
	_action_revision+=1
	if is_instance_valid(confirm_button):confirm_button.disabled=true;_quote_label.text=""
	if is_instance_valid(max_button):max_button.disabled=true
	if is_instance_valid(quote_button):quote_button.disabled=true

func _forget_quote()->void:
	if _syncing:return
	_action_revision+=1
	_quote={};confirm_button.disabled=true;_quote_label.text="Review the exact price before confirming."
	_quote_label.add_theme_color_override("font_color",UITheme.CITY_INK)

func _selected_id()->String:
	return str(_resource.get_item_metadata(_resource.selected)) if _resource.selected>=0 and _resource.selected<_resource.item_count and _resource.get_item_metadata(_resource.selected)!=null else ""

func _has_selected_good()->bool:
	return _resource.selected>=0 and _resource.selected<_goods.size() and _selected_id()==str(_goods[_resource.selected].id)

func _filter_changed()->void:
	if _syncing:return
	_rebuild_goods(_selected_id(),false)
	_sync_control_state()

func _rebuild_goods(selected:String,choose_first:bool)->void:
	_syncing=true
	_goods=[]
	var signature:Array=[]
	var query:=_search.text.strip_edges().to_lower()
	var tokens:=query.split(" ",false)
	var buying:=_direction.selected==1
	var at:=-1
	for r in _all_goods:
		if not buying and r.get("buy_only",false):continue
		if buying and r.get("sale_only",false):continue
		# Match actual resource name, exact ID, and authority category; support
		# natural spaces as well as the authored underscore-separated IDs.
		var words:=("%s %s %s"%[r.name,r.id,r.get("category","")]).to_lower()
		words+=" "+words.replace("_"," ")
		if not tokens.is_empty() and not Array(tokens).all(func(token):return words.contains(token)):continue
		if _stocked.button_pressed and int(r.merchant if buying else r.owned)<=0:continue
		var index:=_goods.size();_goods.append(r)
		var caption:="%s · you %d / merchant %d"%[r.name,r.owned,r.merchant]+(" · food" if r.get("food",false) else "")+(" · export only" if r.get("sale_only",false) else "")+(" · sale lots "+str(r.arrival_sale_units) if r.has("arrival_sale_units") else "")
		signature.append([str(r.id),caption])
		if str(r.id)==selected:at=index
	if signature!=_goods_signature:
		# An open popup must not receive the release of a touch aimed at
		# a row whose rendered identity/position changed during refresh.
		# Unchanged display rows retain their popup even if day, serial
		# or non-caption details changed; exact quote validity is separate.
		if _resource.get_popup().visible:_resource.get_popup().hide()
		_resource.clear()
		for i in signature.size():
			_resource.add_item(signature[i][1]);_resource.set_item_metadata(i,signature[i][0])
		_goods_signature=signature
	if at<0 and choose_first and not _goods.is_empty():at=0
	# Never silently switch to another resource when a search, stock
	# filter or live owner refresh removes the current selected ID.
	if _resource.selected!=at:_resource.select(at)
	if at<0 or selected!=str(_goods[at].id):_keep.value=0
	_update_filter_status()
	_syncing=false;_sync_good();_forget_quote()

func _update_filter_status()->void:
	var selected:=_has_selected_good()
	_filter_status.visible=not _search.text.strip_edges().is_empty() or _stocked.button_pressed or not selected
	_filter_status.text="%d / %d goods"%[_goods.size(),_all_goods.size()]+(" · Select a good" if not selected and not _goods.is_empty() else "")
	if _goods.is_empty():_filter_status.text="No matching trade goods. Change the search or stock filter."

func _sync_control_state()->void:
	var ready:=_site_ready and not _all_goods.is_empty()
	var selected:=ready and _has_selected_good()
	_search.editable=ready;_stocked.disabled=not ready
	_direction.disabled=not ready;_resource.disabled=not ready or _goods.is_empty()
	_units.editable=selected;_keep.editable=selected;_winter_floor.disabled=not selected
	quote_button.disabled=not selected;max_button.disabled=not selected
	if not selected:
		confirm_button.disabled=true
		if ready:_quote_label.text="Select an exact matching good before reviewing." if not _goods.is_empty() else "No matching goods to review."

func refresh(site:String)->void:
	_sync_touch_height()
	if not is_instance_valid(quote_button) or not _view_provider.is_valid() or not _quote_provider.is_valid() or not _dispatch.is_valid():clear();return
	var result:Variant=_view_provider.call(site)
	if not result is Dictionary:clear();return
	if bool(result.get("barter_mode",false)) and _barter_quote_provider.is_valid():
		if _currency_box.visible:_clear_currency();_currency_box.hide()
		_barter_desk.refresh(site,result);show();return
	if not _currency_box.visible:
		_barter_desk.clear();_currency_box.show();_clear_currency()
	var rows:Array=result.get("rows",[])
	var minimum:=clampi(int(result.get("minimum_trade_units",1)),1,24)
	if int(_units.min_value)!=minimum:
		_units.min_value=minimum
		_units.value=maxf(_units.value,minimum)
	var key:Array=[site,minimum,result.get("day",-1),result.get("serial",-1),result.get("ok",false),result.get("player_balance",0),result.get("merchant_balance",0),result.get("arrival_summary",{}),rows]
	_site_ready=result.get("ok",false) and not result.get("history_full",false)
	if key!=_key:
		var selected:=_selected_id()
		var choose_first:=_site.is_empty() and _search.text.is_empty() and not _stocked.button_pressed
		_site=site;_key=key.duplicate(true);_all_goods=rows.duplicate(true)
		_rebuild_goods(selected,choose_first)
	var ready:=_site_ready and not _all_goods.is_empty()
	if ready:
		_info.text="Player: %d OriginCoin · merchant reserve: %d\n%s"%[int(result.player_balance),int(result.merchant_balance),str(result.get("scope","No automatic sales or restock."))]
		var arrival:Dictionary=result.get("arrival_summary",{})
		if not arrival.is_empty():
			_info.text+="\nToday's actual regional arrivals: %d · %d delivered · %d lost. %d held; %d released; %d sold."%[arrival.count,arrival.units,arrival.lost,arrival.held,arrival.released,arrival.sold]
			if int(arrival.held)>0:_info.text+=" Retrieve held cargo from storage before selling."
			var ids:Array=[]
			for lot in arrival.lots.slice(0,3):ids.append(DeskStyle.named_reference("Delivery",str(lot.id))+" ("+str(lot.custody)+")")
			if not ids.is_empty():_info.text+="\n"+", ".join(ids)+(" +%d more"%maxi(0,int(arrival.count)-ids.size()) if int(arrival.count)>ids.size() else "")
		if result.has("standing"):
			var progress:="Top level" if result.standing==5 else "%d more selling days to advance"%(result.next_level_days-result.sales_days)
			_info.text+="\nMerchant level %d/5 · %s · save %d per 10 units bought."%[result.standing,progress,result.standing-1]
	else:_info.text=str(result.get("reason","Trade unavailable."))+("\nTrade history is full; previous records retained." if result.get("history_full",false) else "")
	_sync_control_state()
	show()

# The local row limits are only an upper bound. Ask the same authoritative
# read-only session quote used by normal review for a valid amount. Do not
# infer monotonic validity: regional terminal sales require whole arrival
# lots, not arbitrary fractions. Never mutate either ledger in this scan.
func _read_max_quote()->void:
	if not _accept_action("MaterialTradeMax"):return
	_forget_quote()
	if max_button.disabled or _site.is_empty() or not _has_selected_good():return
	var wanted_site:=_site
	var wanted_resource:=str(_goods[_resource.selected].id)
	var wanted_direction:=_direction.selected
	var wanted_keep:=int(_keep.value)
	# Re-read the real view once on demand: stock, ration reserves and prices
	# may have changed since the last periodic render refresh.
	refresh(wanted_site)
	if max_button.disabled or _site!=wanted_site or not _has_selected_good() or _selected_id()!=wanted_resource or _direction.selected!=wanted_direction or int(_keep.value)!=wanted_keep:
		_quote_label.text="Trade selection changed. Choose the resource again."
		return
	var row:Dictionary=_goods[_resource.selected]
	var sale:=wanted_direction==0
	var kind:="sale" if sale else "buy"
	var cap:=mini(int(_units.max_value),maxi(0,int(row.owned)-wanted_keep) if sale else int(row.merchant))
	if sale and row.has("food_reserve"):cap=mini(cap,maxi(0,int(row.food_reserve.get("surplus",0))))
	var has_lots:bool=sale and row.has("arrival_sale_units")
	var lot_sizes:Array=row.get("arrival_sale_units",[])
	for amount in range(cap,0,-1):
		if has_lots and amount not in lot_sizes:continue
		var answer:Variant=_quote_provider.call(_site,kind,wanted_resource,amount)
		if answer is Dictionary and answer.get("ok",false):
			_units.value=amount
			_show_quote(answer)
			return
	# Ask for the actual current denial rather than claiming which owner
	# blocked the transfer. A player-selected reserve may be the sole limit.
	var rejected:Variant=_quote_provider.call(_site,kind,wanted_resource,1)
	if rejected is Dictionary and not rejected.get("ok",false):
		_quote_label.text="No valid trade quantity. "+str(rejected.get("reason","Trade unavailable."))
	elif sale and int(row.owned)-wanted_keep<1:
		_quote_label.text="No valid trade quantity above your protected stock floor."
	else:_quote_label.text="No valid trade quantity at this site."

func _read_quote()->void:
	if not _accept_action("MaterialTradeQuote"):return
	_forget_quote()
	if quote_button.disabled or not _has_selected_good():return
	var wanted_site:=_site
	var wanted_resource:=_selected_id()
	var wanted_direction:=_direction.selected
	var wanted_keep:=int(_keep.value)
	var wanted_units:=int(_units.value)
	# Normal review also refreshes on explicit input. The owner quote can
	# validate a sale quantity without taking the optional UI reserve into
	# account; do not display an outdated "ready" against old owned stock.
	refresh(wanted_site)
	if quote_button.disabled or _site!=wanted_site or not _has_selected_good() or _selected_id()!=wanted_resource or _direction.selected!=wanted_direction or int(_keep.value)!=wanted_keep or int(_units.value)!=wanted_units:
		_quote_label.text="Trade selection changed. Choose the resource again."
		return
	var answer:Variant=_quote_provider.call(_site,"sale" if wanted_direction==0 else "buy",wanted_resource,wanted_units)
	if not answer is Dictionary:return
	if not answer.get("ok",false):_quote_label.text=str(answer.get("reason","Trade unavailable."));return
	_show_quote(answer)

func _show_quote(answer:Dictionary)->void:
	if not _has_selected_good() or str(answer.get("instance_id",""))!=_site or str(answer.get("resource",""))!=_selected_id() or str(answer.get("kind",""))!=("sale" if _direction.selected==0 else "buy") or int(answer.get("units",0))!=int(_units.value):return
	if answer.kind=="sale" and int(_goods[_resource.selected].owned)-int(answer.units)<int(_keep.value):
		_quote_label.text="Reduce the sale or lower the amount to keep."
		return
	_quote=answer.duplicate(true)
	if answer.kind=="sale":_quote["keep"]=int(_keep.value)
	_quote_label.text="%s %d × %s · %d each = %d OriginCoin. Confirm to transfer exact owned units."%["Sell" if answer.kind=="sale" else "Buy",answer.units,str(_goods[_resource.selected].name),answer.unit_price,answer.amount]
	if answer.has("saving"):
		_quote_label.text="Buy %d × %s · %d base − %d merchant discount = %d OriginCoin"%[answer.units,str(_goods[_resource.selected].name),answer.units*answer.unit_price,answer.saving,answer.amount]
	if answer.kind=="sale":_quote_label.text+="\nKeep at least %d units after this sale."%int(_keep.value)
	if answer.has("arrival"):
		_quote_label.text+=" · "+DeskStyle.named_reference("Regional delivery",str(answer.arrival))
		var lot:Dictionary=answer.get("arrival_custody",{})
		if not lot.is_empty():_quote_label.text+="\nActual cargo: %d delivered, %d lost (%s)."%[lot.units,lot.lost,lot.custody]
	if answer.has("warning"):_quote_label.text+="\n"+DeskStyle.readable_log(str(answer.warning))
	_quote_label.add_theme_color_override("font_color",UITheme.CITY_GOOD)
	confirm_button.disabled=false

func _confirm()->void:
	if not _accept_action("ConfirmMaterialTrade"):return
	if confirm_button.disabled or _quote.is_empty() or not _dispatch.is_valid():return
	if not _has_selected_good() or _quote.instance_id!=_site or _quote.resource!=_selected_id() or _quote.kind!=("sale" if _direction.selected==0 else "buy") or int(_quote.units)!=int(_units.value) or (_quote.kind=="sale" and int(_quote.get("keep",0))!=int(_keep.value)):
		_forget_quote();_quote_label.text="Trade selection changed. Review again."
		return
	var q:=_quote.duplicate(true);_forget_quote()
	var raw:Dictionary={"api":1,"action":"confirm_material_trade","instance_id":str(q.instance_id),"kind":str(q.kind),"resource":str(q.resource),"units":int(q.units),"amount":int(q.amount),"serial":int(q.serial),"day":int(q.day)}
	if q.get("keep",0)>0:raw["keep"]=q.keep
	if q.has("arrival"):raw["arrival"]=q.arrival
	_dispatch.call(raw)
