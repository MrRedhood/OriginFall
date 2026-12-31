extends VBoxContainer
## UI-only cache lots. No local stock state or authority.
const UITheme=preload("res://game/ui/workbench_theme.gd")
var caption:Label
var title:Label
var stock_picker:OptionButton
var amount:SpinBox
var deposit:Button
var lot_picker:OptionButton
var retrieve:Button
var filter_picker:OptionButton
var filter_toggle:Button
var filter_clear:Button
var _send:Callable
var _view:Dictionary={}
func configure(dispatch:Callable)->void:
	_send=dispatch
	add_theme_constant_override("separation",5)
	title=Label.new();title.text="Local storage";title.add_theme_color_override("font_color",UITheme.INK);add_child(title)
	caption=Label.new();caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.add_theme_color_override("font_color",UITheme.MUTED);add_child(caption)
	stock_picker=_picker("CacheDepositResource")
	amount=SpinBox.new();amount.name="CacheDepositAmount";amount.min_value=1;amount.max_value=10;amount.value=5;amount.step=1;amount.prefix="Units ";amount.custom_minimum_size.y=48;add_child(amount)
	deposit=_button("Store selected units","CacheDeposit",_deposit)
	lot_picker=_picker("CacheStoredLot")
	retrieve=_button("Retrieve selected lot","CacheRetrieve",_retrieve)
	filter_picker=_picker("CacheFilterResource")
	filter_toggle=_button("Allow selected resource only / add","CacheFilterToggle",_toggle_filter)
	filter_clear=_button("Clear incoming filter","CacheFilterClear",_clear_filter)
	filter_picker.item_selected.connect(func(_i):_controls())
	stock_picker.item_selected.connect(func(_i):_controls())
	lot_picker.item_selected.connect(func(_i):_controls())
	hide()
func set_mobile_touch_style(height:float,font:int)->void:
	for control in [stock_picker,amount,deposit,lot_picker,retrieve,filter_picker,filter_toggle,filter_clear]:
		if is_instance_valid(control):
			control.custom_minimum_size.y=maxf(48.0,height)
			control.add_theme_font_size_override("font_size",font)
	if is_instance_valid(caption):caption.add_theme_font_size_override("font_size",font)

func _picker(node_name:String)->OptionButton:
	var p:=OptionButton.new();p.name=node_name;p.fit_to_longest_item=false;p.custom_minimum_size.y=48;p.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(p);return p
func _button(label:String,node_name:String,action:Callable)->Button:
	var b:=Button.new();b.name=node_name;b.text=label;b.custom_minimum_size.y=48;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(b);b.pressed.connect(action);return b
func _fill(picker:OptionButton,rows:Array,formatter:Callable,empty:String)->void:
	var selected:=str(picker.get_selected_metadata()) if picker.selected>=0 else ""
	picker.clear()
	for row in rows:
		picker.add_item(str(formatter.call(row)));picker.set_item_metadata(picker.item_count-1,row.id)
		if str(row.id)==selected:picker.select(picker.item_count-1)
	if rows.is_empty():
		picker.add_item(empty);picker.select(0);picker.disabled=true
	else:
		if picker.selected<0:picker.select(0)
		picker.disabled=false
func update_view(view:Dictionary)->void:
	if view==_view:return
	_view=view.duplicate(true)
	visible=not view.is_empty()
	if not visible:return
	title.text=str(view.get("storage_name","Local storage"))
	caption.text="%d / %d abstract stock units · separate from available stock. Retrieve whole stored lots before crafting or building."%[view.used,view.capacity]
	if view.has("distribution"):
		var d:Dictionary=view.distribution
		caption.text+="\nCommunal ration distribution: %d food, %d water today."%[int(d.food),int(d.water)]
		if not str(d.worker).is_empty():caption.text+=" Named worker: "+str(d.get("worker_name",d.worker))
		if d.get("reserve_known",false):
			caption.text+="\nHeld provisions: %d food / %d water (%d / %d locked for cargo). Next ration shortage at current stock: %d food / %d water."%[int(d.held_food),int(d.held_water),int(d.locked_food),int(d.locked_water),int(d.deficit_food),int(d.deficit_water)]
		if not d.get("operational",false):caption.text+="\nComplete/repair a market within 160 m of camp for communal service."
		caption.text+="\nVoluntary whole-lot release; no added ration fee or merchant wage after OriginCoin. No passive living charge."
		if d.capacity_reached:caption.text+=" History limit reached; manual access remains."
	var allowed:Array=view.get("filter",[])
	var names:PackedStringArray=[]
	for row in view.get("filter_choices",[]):
		if row.id in allowed:names.append(str(row.name))
	caption.text+="\nIncoming filter: "+("all eligible goods" if allowed.is_empty() else ", ".join(names))+". Existing held and committed cargo remains valid."
	if not view.ready:caption.text+="\n"+str(view.reason)
	_fill(stock_picker,view.choices,func(row):return "%s · %d owned"%[row.name,row.available],"No eligible available stock")
	_fill(lot_picker,view.lots,func(row):return "%s · %d stored"%[row.name,row.units],"No stored lots")
	_fill(filter_picker,view.get("filter_choices",[]),func(row):return ("%s · Allowed" if row.id in allowed else "%s")%row.name,"No known eligible filter choices")
	_controls()
func _controls()->void:
	if _view.is_empty():return
	var choices:Array=_view.choices;var lots:Array=_view.lots
	var can_store:bool=_view.ready and stock_picker.selected>=0 and stock_picker.selected<choices.size()
	var can_retrieve:bool=_view.ready and lot_picker.selected>=0 and lot_picker.selected<lots.size() and lots[lot_picker.selected].can_retrieve
	deposit.disabled=not can_store;stock_picker.disabled=not can_store;amount.editable=can_store
	if can_store:amount.max_value=int(choices[stock_picker.selected].max_units)
	retrieve.disabled=not can_retrieve;lot_picker.disabled=lots.is_empty() or not _view.ready
	var allowed:Array=_view.get("filter",[])
	var options:Array=_view.get("filter_choices",[])
	var selecting:bool=_view.ready and filter_picker.selected>=0 and filter_picker.selected<options.size()
	var selected:=str(filter_picker.get_selected_metadata()) if selecting else ""
	filter_picker.disabled=not selecting
	filter_toggle.disabled=not selecting or (allowed.size()>=8 and selected not in allowed)
	filter_toggle.text="Clear filter (allow all)" if selected in allowed and allowed.size()==1 else "Remove selected from filter" if selected in allowed else "Allow selected resource only" if allowed.is_empty() else "Add selected to filter"
	filter_clear.disabled=not _view.ready or allowed.is_empty()
	retrieve.tooltip_text="Free space in available stock before retrieving this lot." if _view.ready and not lots.is_empty() and not can_retrieve else "Return this exact lot to available stock."
func _deposit()->void:
	if deposit.disabled or not _send.is_valid():return
	_send.call({"action":"cache_deposit","instance_id":_view.id,"resource_id":str(stock_picker.get_selected_metadata()),"units":int(amount.value),"serial":int(_view.next_serial)})
func _retrieve()->void:
	if retrieve.disabled or not _send.is_valid():return
	_send.call({"action":"cache_retrieve","instance_id":_view.id,"lot_id":str(lot_picker.get_selected_metadata())})

func _toggle_filter()->void:
	if filter_toggle.disabled or not _send.is_valid():return
	var selected:=str(filter_picker.get_selected_metadata())
	var allowed:Array=_view.get("filter",[]).duplicate()
	if selected in allowed:allowed.erase(selected)
	else:allowed.append(selected)
	_send.call({"action":"cache_filter","instance_id":_view.id,"allowlist":allowed})
func _clear_filter()->void:
	if filter_clear.disabled or not _send.is_valid():return
	_send.call({"action":"cache_filter","instance_id":_view.id,"allowlist":[]})
