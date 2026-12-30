extends VBoxContainer
## Presentation only. State comes from the actual raw-water authority;
## the trusted session command callback is the sole mutation path.
const ThemeUI=preload("res://game/ui/workbench_theme.gd")
var title:Label
var summary:Label
var explanation:Label
var source_picker:OptionButton
var amount:SpinBox
var transfer_button:Button
var lot_picker:OptionButton
var withdraw_button:Button
var cancel_button:Button
var _send:Callable
var _view:Dictionary={}
var _built:=false

func configure(submit:Callable)->void:
	_send=submit
	if _built:return
	_built=true
	add_theme_constant_override("separation",6)
	title=Label.new();title.text="Local raw rainwater tank";title.add_theme_color_override("font_color",ThemeUI.INK);add_child(title)
	summary=Label.new();summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;add_child(summary)
	explanation=Label.new();explanation.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;explanation.add_theme_color_override("font_color",ThemeUI.MUTED);add_child(explanation)
	source_picker=_picker("RawWaterSource")
	amount=SpinBox.new();amount.name="RawWaterUnits";amount.min_value=1;amount.max_value=10;amount.step=1;amount.value=4;amount.prefix="Units ";amount.custom_minimum_size.y=48;add_child(amount)
	transfer_button=_button("Transfer raw rainwater","RawWaterTransfer",_transfer)
	lot_picker=_picker("RawWaterLot")
	withdraw_button=_button("Withdraw exact held lot","RawWaterWithdraw",_withdraw)
	cancel_button=_button("Cancel pending transfer","RawWaterCancel",_cancel)
	source_picker.item_selected.connect(func(_i):_controls())
	lot_picker.item_selected.connect(func(_i):_controls())
	hide()

func _picker(node_name:String)->OptionButton:
	var p:=OptionButton.new();p.name=node_name;p.clip_text=true;p.fit_to_longest_item=false;p.custom_minimum_size.y=48;p.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(p);return p
func _button(label:String,node_name:String,callback:Callable)->Button:
	var b:=Button.new();b.name=node_name;b.text=label;b.clip_text=true;b.custom_minimum_size.y=48;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.pressed.connect(callback);add_child(b);return b
func set_mobile_touch_style(height:float,font:int)->void:
	for p in [source_picker,amount,transfer_button,lot_picker,withdraw_button,cancel_button]:
		if is_instance_valid(p):
			p.custom_minimum_size.y=maxf(48,height);p.add_theme_font_size_override("font_size",font)
			if p is OptionButton:p.get_popup().add_theme_font_size_override("font_size",font)
	for l in [title,summary,explanation]:
		if is_instance_valid(l):l.add_theme_font_size_override("font_size",font)
func _fill(picker:OptionButton,rows:Array,key:String,label:Callable,empty:String)->void:
	var selected:=str(picker.get_selected_metadata()) if picker.selected>=0 else ""
	picker.clear()
	var index:=0
	for row in rows:
		picker.add_item(str(label.call(row)));picker.set_item_metadata(picker.item_count-1,str(row[key]))
		if str(row[key])==selected:index=picker.item_count-1
	if rows.is_empty():
		picker.add_item(empty);picker.set_item_metadata(0,"");picker.disabled=true
	else:picker.disabled=false
	picker.select(index)

func update_selection(context:Dictionary,instance_id:String,view:Dictionary)->void:
	var next:=view.duplicate(true)
	if str(next.get("instance_id",""))!=instance_id:next={}
	elif not bool(context.get("raw_tank_boundary",true)):next.ready=false
	update_view(next)
func update_view(view:Dictionary)->void:
	if not _built:return
	visible=not view.is_empty()
	if not visible:_view={};return
	if view==_view:return
	_view=view.duplicate(true)
	var s:Dictionary=_view.summary
	summary.text="%d / %d raw-water units · %d stored, %d in transit."%[int(s.stored)+int(s.in_transit),int(s.capacity),int(s.stored),int(s.in_transit)]
	_fill(source_picker,_view.sources,"source",func(r):return "%s · %d available"%[r.name,r.available],"No nearby rainwater catchment")
	_fill(lot_picker,_view.lots,"id",func(r):return "%s · %d units · %s"%[r.id,r.units,str(r.status).replace("_"," ")],"No pending or held lots")
	_controls()
func _controls()->void:
	if _view.is_empty():return
	var source:Dictionary=_view.sources[source_picker.selected] if source_picker.selected>=0 and source_picker.selected<_view.sources.size() else {}
	var lot:Dictionary=_view.lots[lot_picker.selected] if lot_picker.selected>=0 and lot_picker.selected<_view.lots.size() else {}
	var allowed:=bool(_view.ready)
	var can_transfer:=allowed and bool(source.get("ready",false)) and int(source.get("available",0))>0
	amount.editable=can_transfer;amount.max_value=maxi(1,int(source.get("available",1)))
	if amount.value>amount.max_value:amount.value=amount.max_value
	transfer_button.disabled=not can_transfer
	withdraw_button.disabled=not allowed or not bool(lot.get("can_withdraw",false))
	cancel_button.disabled=not allowed or not bool(lot.get("can_cancel",false))
	var text:="Raw rainwater only. Already captured supply is held during transport; arrival no earlier than the next game day. No staffed haul or purification."
	if not allowed:text+="\nWait for the completed local day."
	elif not source.is_empty():
		text+="\n"+("Earliest arrival: day %d."%int(source.arrival_day) if can_transfer else str(source.reason))
	if int(_view.get("more_lots",0))>0:text+="\n%d additional held lots; oldest shown first."%int(_view.more_lots)
	explanation.text=text
func _transfer()->void:
	if transfer_button.disabled or not _send.is_valid():return
	_send.call({"api":1,"action":"raw_tank_transfer","source":str(source_picker.get_selected_metadata()),"destination":str(_view.instance_id),"units":int(amount.value),"serial":int(_view.next_serial)})
func _withdraw()->void:
	if withdraw_button.disabled or not _send.is_valid():return
	_send.call({"api":1,"action":"raw_tank_withdraw","destination":str(_view.instance_id),"transfer_id":str(lot_picker.get_selected_metadata())})
func _cancel()->void:
	if cancel_button.disabled or not _send.is_valid():return
	_send.call({"api":1,"action":"raw_tank_cancel","destination":str(_view.instance_id),"transfer_id":str(lot_picker.get_selected_metadata())})
