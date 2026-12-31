extends VBoxContainer
## Selected, physically placed materials-yard desk. Quotes are read-only;
## only the explicit confirmation button submits the exact quote token.
const UITheme=preload("res://game/ui/workbench_theme.gd")
var _view_provider:Callable
var _quote_provider:Callable
var _dispatch:Callable
var _site:=""
var _quote:Dictionary={}
var _key:Array=[]
var _goods:Array=[]
var _info:Label
var _direction:OptionButton
var _resource:OptionButton
var _units:SpinBox
var _keep:SpinBox
var _winter_floor:Button
var _history:Label
var _quote_label:Label
var quote_button:Button
var confirm_button:Button
var _syncing:=false

func _ready()->void:
	name="MaterialTradeDesk"
	var heading:=Label.new();heading.text="Goods trade · OriginCoin";add_child(heading)
	_info=Label.new();_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(_info)
	_direction=OptionButton.new();_direction.name="MaterialTradeDirection";_direction.fit_to_longest_item=false;_direction.custom_minimum_size.y=48;_direction.add_item("Sell to merchant");_direction.add_item("Buy from merchant");add_child(_direction)
	_resource=OptionButton.new();_resource.name="MaterialTradeResource";_resource.fit_to_longest_item=false;_resource.custom_minimum_size.y=48;add_child(_resource)
	_units=SpinBox.new();_units.name="MaterialTradeUnits";_units.custom_minimum_size.y=48;_units.min_value=1;_units.max_value=24;_units.step=1;_units.rounded=true;_units.value=1;add_child(_units)
	_history=Label.new();_history.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(_history)
	_keep=SpinBox.new();_keep.name="ProtectedStock";_keep.prefix="Keep at least";_keep.min_value=0;_keep.max_value=1000000000;_keep.rounded=true;_keep.custom_minimum_size.y=48;add_child(_keep)
	_keep.value_changed.connect(func(_v):_forget_quote())
	_winter_floor=Button.new();_winter_floor.name="UseWinterFuelFloor";_winter_floor.custom_minimum_size.y=48;_winter_floor.hide();add_child(_winter_floor)
	_winter_floor.pressed.connect(_use_winter_floor)
	quote_button=Button.new();quote_button.name="MaterialTradeQuote";quote_button.text="Review trade quote";quote_button.custom_minimum_size.y=48;add_child(quote_button);quote_button.pressed.connect(_read_quote)
	_quote_label=Label.new();_quote_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(_quote_label)
	confirm_button=Button.new();confirm_button.name="ConfirmMaterialTrade";confirm_button.text="Confirm exact trade";confirm_button.custom_minimum_size.y=48;confirm_button.disabled=true;UITheme.apply_primary(confirm_button);add_child(confirm_button);confirm_button.pressed.connect(_confirm)
	_direction.item_selected.connect(func(_i):_sync_good();_forget_quote())
	_resource.item_selected.connect(func(_i):_keep.value=0;_sync_good();_forget_quote())
	_units.value_changed.connect(func(_v):_forget_quote())
	hide()

func _sync_good()->void:
	_keep.visible=_direction.selected==0
	_winter_floor.hide()
	_history.text=""
	if _resource.selected<0 or _resource.selected>=_goods.size():return
	var row:Dictionary=_goods[_resource.selected]
	var totals:Dictionary=row.get("activity",{})
	_history.text="All sites · sold %d · bought %d · net %d OriginCoin"%[int(totals.get("sold",0)),int(totals.get("bought",0)),int(totals.get("earned",0))-int(totals.get("spent",0))]
	var external:Dictionary=row.get("finite_external_import",{})
	if not external.is_empty():_history.text+="\nFinite external import: %d opening units shared by all sites; no passive restock."%int(external.units)
	var food:Dictionary=row.get("food_reserve",{})
	if not food.is_empty():_history.text+="\nLiving rations: %d available · %d protected · %d surplus."%[food.available,food.required,food.surplus]
	var forecast:Dictionary=row.get("winter_reserve",{})
	if not forecast.is_empty():
		_history.text+="\n%d-day camp forecast: low %.1f°C · %d heating days. %d hearths need up to %d dry firewood; %d owned available. %d residents outside projected coverage."%[forecast.horizon,forecast.low,forecast.cold_days,forecast.hearths,forecast.required,forecast.available,forecast.uncovered]
		_winter_floor.text="Keep estimated %d heat fuel units"%int(forecast.required)
		_winter_floor.visible=_direction.selected==0 and int(forecast.required)>0

func _use_winter_floor()->void:
	if not _winter_floor.visible or _winter_floor.disabled or _resource.selected<0 or _resource.selected>=_goods.size():return
	var forecast:Dictionary=_goods[_resource.selected].get("winter_reserve",{})
	if forecast.is_empty():return
	# The player explicitly selects this floor; no automatic block on trade,
	# and raising a manually selected larger reserve is unnecessary.
	_keep.value=maxf(_keep.value,float(forecast.required))
	_forget_quote()

func configure(view_provider:Callable,quote_provider:Callable,dispatch:Callable)->void:
	_view_provider=view_provider;_quote_provider=quote_provider;_dispatch=dispatch
	clear()

func clear()->void:
	if is_instance_valid(_keep):_keep.value=0
	_site="";_goods=[];_key=[];_quote={}
	if is_instance_valid(confirm_button):confirm_button.disabled=true;_quote_label.text=""
	hide()

func _forget_quote()->void:
	if _syncing:return
	_quote={};confirm_button.disabled=true;_quote_label.text="Review the exact price before confirming."

func refresh(site:String)->void:
	if not is_instance_valid(quote_button) or not _view_provider.is_valid() or not _quote_provider.is_valid() or not _dispatch.is_valid():clear();return
	var result:Variant=_view_provider.call(site)
	if not result is Dictionary:clear();return
	var rows:Array=result.get("rows",[])
	var key:Array=[site,result.get("day",-1),result.get("serial",-1),result.get("ok",false),result.get("player_balance",0),result.get("merchant_balance",0),rows]
	if key!=_key:
		var selected:=str(_resource.get_item_metadata(_resource.selected)) if _resource.selected>=0 and _resource.selected<_resource.item_count and _resource.get_item_metadata(_resource.selected)!=null else ""
		_site=site;_key=key.duplicate(true);_goods=rows.duplicate(true);_syncing=true
		_resource.clear();var at:=0
		for i in _goods.size():
			var r:Dictionary=_goods[i]
			_resource.add_item("%s · you %d / merchant %d"%[r.name,r.owned,r.merchant]+(" · food" if r.get("food",false) else "")+(" · sale lots "+str(r.arrival_sale_units) if r.has("arrival_sale_units") else ""));_resource.set_item_metadata(i,str(r.id))
			if str(r.id)==selected:at=i
		if not _goods.is_empty():_resource.select(at)
		if _goods.is_empty() or selected!=str(_goods[at].id):_keep.value=0
		_syncing=false;_sync_good();_forget_quote()
	var ready:bool=result.get("ok",false) and not result.get("history_full",false) and not _goods.is_empty()
	if ready:
		_info.text="Player: %d OriginCoin · merchant reserve: %d\n%s"%[int(result.player_balance),int(result.merchant_balance),str(result.get("scope","No automatic sales or restock."))]
		if result.has("standing"):
			var progress:="Top level" if result.standing==5 else "%d more selling days to advance"%(result.next_level_days-result.sales_days)
			_info.text+="\nMerchant level %d/5 · %s · save %d per 10 units bought."%[result.standing,progress,result.standing-1]
	else:_info.text=str(result.get("reason","Trade unavailable."))+("\nTrade history is full; previous records retained." if result.get("history_full",false) else "")
	quote_button.disabled=not ready;_direction.disabled=not ready;_resource.disabled=not ready;_units.editable=ready;_winter_floor.disabled=not ready
	if not ready:confirm_button.disabled=true
	show()

func _read_quote()->void:
	_forget_quote()
	if quote_button.disabled or _resource.selected<0 or _resource.selected>=_goods.size():return
	var answer:Variant=_quote_provider.call(_site,"sale" if _direction.selected==0 else "buy",str(_goods[_resource.selected].id),int(_units.value))
	if not answer is Dictionary:return
	if not answer.get("ok",false):_quote_label.text=str(answer.get("reason","Trade unavailable."));return
	if answer.kind=="sale" and int(_goods[_resource.selected].owned)-int(answer.units)<int(_keep.value):
		_quote_label.text="Reduce the sale or lower the amount to keep."
		return
	_quote=answer.duplicate(true)
	if answer.kind=="sale":_quote["keep"]=int(_keep.value)
	_quote_label.text="%s %d × %s · %d each = %d OriginCoin. Confirm to transfer exact owned units."%["Sell" if answer.kind=="sale" else "Buy",answer.units,str(_goods[_resource.selected].name),answer.unit_price,answer.amount]
	if answer.has("saving"):
		_quote_label.text="Buy %d × %s · %d base − %d merchant discount = %d OriginCoin"%[answer.units,str(_goods[_resource.selected].name),answer.units*answer.unit_price,answer.saving,answer.amount]
	if answer.kind=="sale":_quote_label.text+="\nKeep at least %d units after this sale."%int(_keep.value)
	if answer.has("arrival"):_quote_label.text+=" · Regional delivery "+str(answer.arrival)
	if answer.has("warning"):_quote_label.text+="\n"+str(answer.warning)
	confirm_button.disabled=false

func _confirm()->void:
	if confirm_button.disabled or _quote.is_empty() or not _dispatch.is_valid():return
	var q:=_quote.duplicate(true);_forget_quote()
	var raw:Dictionary={"api":1,"action":"confirm_material_trade","instance_id":str(q.instance_id),"kind":str(q.kind),"resource":str(q.resource),"units":int(q.units),"amount":int(q.amount),"serial":int(q.serial),"day":int(q.day)}
	if q.get("keep",0)>0:raw["keep"]=q.keep
	if q.has("arrival"):raw["arrival"]=q.arrival
	_dispatch.call(raw)
