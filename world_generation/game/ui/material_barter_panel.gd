extends VBoxContainer
## One actual paid local supply-yard barter desk. All quote and confirmation
## calls go through the existing session's single finite merchant owner.
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const UITheme=preload("res://game/ui/workbench_theme.gd")
const DeskStyle=preload("res://game/ui/compact_management_ui.gd")
var _quote_provider:Callable
var _dispatch:Callable
var _site:=""
var _ready_for_exchange:=false
var _key:Array=[]
var _rows:Array=[]
var _give_rows:Array=[]
var _take_rows:Array=[]
var _give_signature:Array=[]
var _take_signature:Array=[]
var _quote:Dictionary={}
var _syncing:=false
var _revision:=0
var _press_serial:=0
var _armed:Dictionary={}
var _touch_height:=0.0
var _info:Label
var _give:OptionButton
var _take:OptionButton
var _units:SpinBox
var _terms:Label
var review:Button
var confirm:Button

func _ready()->void:
	name="MaterialBarterDesk"
	theme=UITheme.create_city();add_theme_constant_override("separation",5)
	DeskStyle.band(self,"Barter · goods for goods","Stores")
	_info=DeskStyle.details(self)
	var give_label:=Label.new();give_label.text="Offer your goods";add_child(give_label)
	_give=OptionButton.new();_give.name="BarterGive";DeskStyle.picker(_give);add_child(_give)
	_units=SpinBox.new();_units.name="BarterGiveUnits";_units.min_value=1;_units.max_value=24;_units.step=1;_units.rounded=true;_units.value=1;add_child(_units)
	var take_label:=Label.new();take_label.text="Choose merchant goods";add_child(take_label)
	_take=OptionButton.new();_take.name="BarterTake";DeskStyle.picker(_take);add_child(_take)
	_terms=DeskStyle.details(self)
	review=Button.new();review.name="ReviewMaterialBarter";review.text="Review exact exchange";add_child(review)
	confirm=Button.new();confirm.name="ConfirmMaterialBarter";confirm.text="Confirm goods barter";confirm.disabled=true;DeskStyle.primary(confirm);add_child(confirm)
	_give.item_selected.connect(func(_i):_rebuild(false);_forget())
	_take.item_selected.connect(func(_i):_forget();_controls())
	_units.value_changed.connect(func(_n):_forget())
	review.pressed.connect(_review)
	confirm.pressed.connect(_confirm)
	for b in [review,confirm]:
		var tag:=str(b.name)
		b.button_down.connect(_arm.bind(tag));b.button_up.connect(_defer_disarm.bind(tag))
	get_viewport().size_changed.connect(_physical_touch)
	_physical_touch();hide()

func _physical_touch()->void:
	if not is_instance_valid(review) or not is_inside_tree():return
	var s:=Geometry.window_from_local(self).y.length()
	if not is_finite(s) or s<=0:return
	var h:=maxf(48.0,ceilf(48.0/s))
	if h==_touch_height:return
	_touch_height=h
	for control in [_give,_take,_units,review,confirm]:control.custom_minimum_size.y=h

func configure(quote_provider:Callable,dispatch:Callable)->void:
	_quote_provider=quote_provider;_dispatch=dispatch;clear()

func clear()->void:
	_site="";_key=[];_rows=[];_give_rows=[];_take_rows=[];_give_signature=[];_take_signature=[];_quote={};_ready_for_exchange=false
	_revision+=1
	_syncing=true
	for picker in [_give,_take]:
		if is_instance_valid(picker):
			if picker.get_popup().visible:picker.get_popup().hide()
			picker.clear()
	if is_instance_valid(_units):_units.value=1
	_syncing=false
	if is_instance_valid(confirm):confirm.disabled=true;review.disabled=true
	hide()

func _arm(name:String)->void:
	_press_serial+=1;_armed[name]={"revision":_revision,"serial":_press_serial}
func _defer_disarm(name:String)->void:
	var ticket:Dictionary=_armed.get(name,{})
	if not ticket.is_empty():call_deferred("_disarm",name,int(ticket.serial))
func _disarm(name:String,serial:int)->void:
	if int(_armed.get(name,{}).get("serial",-1))==serial:_armed.erase(name)
func _accept(name:String)->bool:
	var ticket:Dictionary=_armed.get(name,{});_armed.erase(name)
	if ticket.is_empty() or int(ticket.revision)==_revision:return true
	_forget();_terms.text="The selected exchange changed during touch. Review again.";return false

func _id(picker:OptionButton)->String:
	return str(picker.get_item_metadata(picker.selected)) if picker.selected>=0 and picker.selected<picker.item_count else ""

func _set_picker(picker:OptionButton,rows:Array,old_signature:Array,selected:String,initial:bool,giving:bool)->Array:
	var signature:Array=[];var at:=-1
	for i in rows.size():
		var r:Dictionary=rows[i]
		var n:int=int(r.owned if giving else r.merchant)
		var v:int=int(r.sell_price if giving else r.buy_price)
		var caption:="%s · %d available · value %d each"%[str(r.name),n,v]
		signature.append([str(r.id),caption])
		if str(r.id)==selected:at=i
	if signature!=old_signature:
		if picker.get_popup().visible:picker.get_popup().hide()
		picker.clear()
		for i in signature.size():picker.add_item(signature[i][1]);picker.set_item_metadata(i,signature[i][0])
	if initial and at<0 and not rows.is_empty():at=0
	if picker.selected!=at:picker.select(at)
	return signature

func _rebuild(initial:bool)->void:
	if _syncing:return
	_syncing=true
	var selected_give:=_id(_give);var selected_take:=_id(_take)
	_give_rows=[]
	for r in _rows:
		if not r.has("finite_external_import") and int(r.owned)>0:_give_rows.append(r)
	_give_signature=_set_picker(_give,_give_rows,_give_signature,selected_give,initial,true)
	var give:=_id(_give)
	_take_rows=[]
	for r in _rows:
		if not r.has("finite_external_import") and int(r.merchant)>0 and str(r.id)!=give:_take_rows.append(r)
	_take_signature=_set_picker(_take,_take_rows,_take_signature,selected_take,initial,false)
	_syncing=false;_controls()

func _controls()->void:
	var can_select:=_ready_for_exchange and _quote_provider.is_valid() and _dispatch.is_valid()
	_give.disabled=not can_select or _give_rows.is_empty()
	_take.disabled=not can_select or _take_rows.is_empty()
	_units.editable=can_select and not _id(_give).is_empty()
	review.disabled=not can_select or _id(_give).is_empty() or _id(_take).is_empty()
	if review.disabled:confirm.disabled=true
func _forget()->void:
	if _syncing:return
	_revision+=1;_quote={};confirm.disabled=true
	_terms.add_theme_color_override("font_color",UITheme.CITY_INK)
	_terms.text="Offer only owned units. The merchant receives your goods; exact whole incoming units are shown on review. No currency or leftover credit."
	if _id(_give).is_empty() or _id(_take).is_empty():_terms.text="Choose two different available goods to review an exchange."

func refresh(site:String,data:Dictionary)->void:
	_physical_touch()
	if not is_instance_valid(review) or not _quote_provider.is_valid() or not _dispatch.is_valid():clear();return
	_ready_for_exchange=bool(data.get("barter_ok",false)) and not bool(data.get("barter_history_full",false))
	var rows:Array=data.get("rows",[])
	var key:Array=[site,data.get("day",-1),data.get("barter_serial",-1),_ready_for_exchange,rows]
	if key!=_key:
		var initial:=_site!=site
		_site=site;_key=key.duplicate(true);_rows=rows.duplicate(true)
		_rebuild(initial);_forget()
	_info.text="Exchange actual goods at this researched yard. Finite merchant stock is shared with later currency trades. No automatic restock. %d completed barter exchanges."%int(data.get("barter_count",0)) if _ready_for_exchange else str(data.get("barter_reason","Barter unavailable."))+(" Previous exchange history retained; no more transactions." if bool(data.get("barter_history_full",false)) else "")
	_controls();show()

func _review()->void:
	if not _accept("ReviewMaterialBarter"):return
	_forget()
	if review.disabled or _site.is_empty():return
	var give:=_id(_give);var take:=_id(_take);var n:=int(_units.value)
	var result:Variant=_quote_provider.call(_site,give,n,take)
	if not result is Dictionary:return
	if not result.get("ok",false):_terms.text=str(result.get("reason","Exchange unavailable."));return
	if str(result.get("instance_id",""))!=_site or str(result.get("give_resource",""))!=give or int(result.get("give_units",0))!=n or str(result.get("take_resource",""))!=take:return
	_quote=result.duplicate(true)
	_terms.text="Give %d × %s; receive %d × %s. Exact exchange value %d. No OriginCoin."%[n,_name_for(give),int(result.take_units),_name_for(take),int(result.value)]
	_terms.add_theme_color_override("font_color",UITheme.CITY_GOOD)
	confirm.disabled=false

func _name_for(id:String)->String:
	for r in _rows:
		if str(r.id)==id:return str(r.name)
	return "Selected goods"

func _confirm()->void:
	if not _accept("ConfirmMaterialBarter"):return
	if confirm.disabled or _quote.is_empty() or not _dispatch.is_valid():return
	if _quote.instance_id!=_site or _quote.give_resource!=_id(_give) or _quote.take_resource!=_id(_take) or int(_quote.give_units)!=int(_units.value):
		_forget();_terms.text="Exchange selection changed. Review again.";return
	var q:=_quote.duplicate(true);_forget()
	_dispatch.call({"api":1,"action":"confirm_material_barter","instance_id":q.instance_id,"give_resource":q.give_resource,"give_units":q.give_units,"take_resource":q.take_resource,"take_units":q.take_units,"value":q.value,"serial":q.serial,"day":q.day})
