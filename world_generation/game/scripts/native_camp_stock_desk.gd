extends Control
## Read-only native camp inventory and fixed-recipe dependencies. No separate
## stock owner, grant, work assignment, inferred market or independent recipes.
signal opened
signal closed
const UI=preload("res://game/ui/workbench_theme.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Guide=preload("res://game/scripts/native_recipe_guide.gd")
const Supply=preload("res://game/scripts/native_supply_desk.gd")
var _parent:Control
var _launcher:Button
var _context:Callable
var _recipe_action:Callable
var _supply_action:Callable
var card:PanelContainer
var close_button:Button
var summary:Label
var scope_label:Label
var raw_button:Button
var goods_button:Button
var _left:VBoxContainer
var bank_scroll:ScrollContainer
var bank_list:VBoxContainer
var detail_scroll:ScrollContainer
var detail:VBoxContainer
var stock_buttons:Array[Button]=[]
var recipe_buttons:Array[Button]=[]
var supply_button:Button
var _labels:Array[Label]=[]
var _dynamic_labels:Array[Label]=[]
var _selected_bank:=0
var _selected_index:=2
var _world:=""
var _signature:=""
var receipt:Dictionary={}
var recipes:Array=[]
var recent:Dictionary={}
var held_raw:Array=[]
var held_goods:Array=[]
var rows:Array[Dictionary]=[]
var _touch:=48.0
var _font:=16
var _last_ms:=-1000
var _layout_pending:=false
var read_batches:=0
var _display_ready:=false

func configure(parent:Control,launcher:Button,context:Callable,recipe_action:Callable,supply_action:Callable)->void:
	_parent=parent;_launcher=launcher;_context=context;_recipe_action=recipe_action;_supply_action=supply_action
	launcher.pressed.connect(open_desk);launcher.clip_text=true;launcher.tooltip_text="Inspect all real communal raw/crafted stocks and recipe uses"
	parent.add_child(self);name="NativeCampStockDesk"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	var shade:=ColorRect.new();shade.color=Color("#081112b8");shade.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card=PanelContainer.new();card.name="NativeCampStockCard";card.mouse_filter=Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel",UI.box(Color("#192c2e"),Color("#729b88"),10,10,8));add_child(card)
	var col:=VBoxContainer.new();col.add_theme_constant_override("separation",5);card.add_child(col)
	var header:=HBoxContainer.new();header.add_theme_constant_override("separation",6);col.add_child(header)
	var title:=Label.new();title.text="Camp stocks & uses";title.add_theme_color_override("font_color",Color("#e4c38d"));title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(title);_labels.append(title)
	close_button=_button(header,"Close","CloseNativeCampStocks",close_desk);close_button.size_flags_horizontal=Control.SIZE_SHRINK_END;close_button.clip_text=false;close_button.custom_minimum_size.x=70.0
	summary=Label.new();summary.name="NativeCampStockSummary";summary.clip_text=true;summary.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;summary.add_theme_color_override("font_color",UI.MUTED);col.add_child(summary);_labels.append(summary)
	var body:=HBoxContainer.new();body.add_theme_constant_override("separation",8);body.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(body)
	_left=VBoxContainer.new();_left.add_theme_constant_override("separation",4);body.add_child(_left)
	var banks:=HBoxContainer.new();banks.add_theme_constant_override("separation",4);_left.add_child(banks)
	raw_button=_button(banks,"Raw","NativeRawBank",_choose_bank.bind(0));raw_button.toggle_mode=true;raw_button.set_pressed_no_signal(true)
	goods_button=_button(banks,"Crafted","NativeCraftedBank",_choose_bank.bind(1));goods_button.toggle_mode=true
	bank_scroll=ScrollContainer.new();bank_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;bank_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;bank_scroll.custom_minimum_size.y=48;_left.add_child(bank_scroll)
	bank_list=VBoxContainer.new();bank_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;bank_list.add_theme_constant_override("separation",4);bank_scroll.add_child(bank_list)
	detail_scroll=ScrollContainer.new();detail_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;detail_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;detail_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;detail_scroll.custom_minimum_size.y=48;body.add_child(detail_scroll)
	detail=VBoxContainer.new();detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL;detail.add_theme_constant_override("separation",5);detail_scroll.add_child(detail)
	scope_label=Label.new();scope_label.clip_text=true;scope_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;scope_label.add_theme_color_override("font_color",UI.MUTED);col.add_child(scope_label);_labels.append(scope_label)
	parent.resized.connect(_queue_layout)
	resized.connect(_queue_layout)
	card.minimum_size_changed.connect(_queue_layout)
	hide();set_process(false);_queue_layout()

func _button(parent:Container,caption:String,id:String,action:Callable)->Button:
	var b:=Button.new();b.name=id;b.text=caption;b.tooltip_text=caption;b.clip_text=true;b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size.y=_touch;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.add_theme_font_size_override("font_size",_font);b.pressed.connect(action);parent.add_child(b);return b

func _label(parent:Container,caption:String,color:Color=UI.MUTED)->Label:
	var l:=Label.new();l.text=caption;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_color_override("font_color",color);l.add_theme_font_size_override("font_size",_font);parent.add_child(l);_dynamic_labels.append(l);return l

func _queue_layout()->void:
	if _layout_pending:return
	_layout_pending=true;_layout.call_deferred()

func _layout()->void:
	_layout_pending=false
	if _parent==null or not is_inside_tree():return
	var scale:=maxf(.15,Geometry.screen_from_local(self).y.length())
	var touch_px:=48.0
	if OS.get_name()=="Android":
		var dpi:=float(DisplayServer.screen_get_dpi())
		if dpi>=100 and dpi<=1000:touch_px=clampf(48.0*dpi/160.0,48.0,76.0)
	_touch=clampf(touch_px/scale,48.0,128.0);_font=clampi(roundi(13.0/scale),16,34)
	if is_instance_valid(_launcher):
		_launcher.custom_minimum_size.y=_touch;_launcher.add_theme_font_size_override("font_size",_font)
	if card==null:return
	for b in [close_button,raw_button,goods_button,supply_button]+stock_buttons+recipe_buttons:
		if is_instance_valid(b):
			b.custom_minimum_size.y=_touch;b.add_theme_font_size_override("font_size",_font)
	if is_instance_valid(close_button):close_button.custom_minimum_size.x=maxf(70.0,_touch)
	for l in _labels:
		if is_instance_valid(l):l.add_theme_font_size_override("font_size",_font)
	if not _labels.is_empty():_labels[0].add_theme_font_size_override("font_size",_font+3)
	for l in _dynamic_labels:
		if is_instance_valid(l):l.add_theme_font_size_override("font_size",_font)
	var safe:=Geometry.safe_edges(self,Vector4(8,8,8,8))
	var available:=Vector2(size.x-safe.x-safe.z,size.y-safe.y-safe.w)
	var compact:=available.y*scale<400.0
	var desired:=available-Vector2(8,8) if compact else Vector2(minf(880.0,available.x-8),minf(530.0,available.y-8))
	card.size=desired;card.position=Vector2(safe.x,safe.y)+(available-card.size)*.5
	_left.custom_minimum_size.x=minf(card.size.x*.38,maxf(235.0,_touch*3.55))
	card.size=desired;card.position=Vector2(safe.x,safe.y)+(available-card.size)*.5

func _current()->Dictionary:
	var value:Variant=_context.call() if _context.is_valid() else {}
	return value if value is Dictionary else {}

func open_desk()->void:
	if visible:return
	_parent.move_child(self,-1);show();set_process(true);_signature=""
	refresh(true);_queue_layout();opened.emit()

func close_desk()->void:
	if not visible:return
	hide();set_process(false);closed.emit()

func _process(_delta:float)->void:
	if not visible:return
	var now:=Time.get_ticks_msec()
	if now-_last_ms<500:return
	_last_ms=now;refresh()

func _clear(parent:Container)->void:
	for i in range(_dynamic_labels.size()-1,-1,-1):
		if not is_instance_valid(_dynamic_labels[i]) or parent.is_ancestor_of(_dynamic_labels[i]):_dynamic_labels.remove_at(i)
	for child in parent.get_children():parent.remove_child(child);child.queue_free()

func _reset_data()->void:
	receipt={};recent={};held_raw=[];held_goods=[];rows=[]
	_display_ready=false

func refresh(force:bool=false)->void:
	if not is_visible_in_tree():return
	var c:=_current();var world:=str(c.get("world",""));var site_id:=str(c.get("site",{}).get("id",""));var busy:bool=c.get("busy",true)
	if world!=_world:
		_world=world;recipes=[];_signature="";_selected_bank=0;_selected_index=2
		_reset_data()
	var key:="%s|%s|%s|%s|%s"%[world,str(c.get("hash","")),str(c.get("day",-1)),site_id,str(busy)]
	if not force and key==_signature:return
	_signature=key;_reset_data()
	if world.is_empty() or busy or site_id.is_empty():
		summary.text="Wait for a completed native day." if busy and not world.is_empty() else "No native camp selected."
		scope_label.text="Select a real camp in Settlement; no stock is invented."
		_fill_bank();_show_detail();return
	var session=c.get("session")
	if session==null:
		summary.text="Native world unavailable.";scope_label.text="No verified site receipt.";_fill_bank();_show_detail();return
	read_batches+=1
	var actual:Dictionary=session.production_site(site_id)
	if not actual.get("ok",false):
		summary.text="Native camp stock receipt unavailable.";scope_label.text="No current stock assumed.";_fill_bank();_show_detail();return
	receipt=actual
	if recipes.is_empty():
		var recipe_response:Dictionary=session.recipes_native()
		if recipe_response.get("ok",false):recipes=recipe_response.rows
	recent=session.processing_page(0,20)
	held_raw.resize(6);held_raw.fill(0);held_goods.resize(15);held_goods.fill(0)
	if recent.get("ok",false):
		for job in recent.rows:
			if job.site!=site_id or int(job.state)!=1:continue
			for i in 6:held_raw[i]+=int(job.raw[i])
			for i in 15:held_goods[i]+=int(job.goods[i])
	_display_ready=true
	summary.text="Camp #%s · Day %d · available communal stock"%[site_id,int(receipt.day)]
	summary.tooltip_text="Actual native communal capacity %d units · shelter %s · storage %s · hand tool uses %d"%[int(receipt.capacity),"built" if receipt.shelter_present else "absent","built" if receipt.storage_present else "absent",int(receipt.tool_uses)]
	scope_label.text="Native integer units · capacity %d · storage %s"%[int(receipt.capacity),"built" if receipt.storage_present else "absent"]
	scope_label.tooltip_text="Native capacity is reported by the engine, not inferred from summed unlike stock types."
	_fill_bank();_show_detail()

func _choose_bank(bank:int)->void:
	if bank not in [0,1]:return
	if _selected_bank!=bank:_selected_bank=bank;_selected_index=0;bank_scroll.scroll_vertical=0
	_fill_bank();_show_detail()

func _field()->Array:return Guide.RAW_NAMES if _selected_bank==0 else Guide.GOODS_NAMES

func _fill_bank()->void:
	_clear(bank_list);stock_buttons.clear();rows.clear()
	raw_button.set_pressed_no_signal(_selected_bank==0);goods_button.set_pressed_no_signal(_selected_bank==1)
	if not _display_ready:
		_label(bank_list,"No completed-day stock.",UI.MUTED);return
	var names:=_field();var values:Array=receipt.raw if _selected_bank==0 else receipt.goods
	for i in names.size():
		rows.append({"bank":_selected_bank,"index":i,"name":names[i],"available":int(values[i])})
		var b:=_button(bank_list,"%s  %d"%[names[i],int(values[i])],"NativeStock_%d_%d"%[_selected_bank,i],_select.bind(i))
		b.toggle_mode=true;b.set_pressed_no_signal(i==_selected_index);stock_buttons.append(b)

func _select(index:int)->void:
	if not _display_ready or index<0 or index>=_field().size():return
	_selected_index=index
	for i in stock_buttons.size():stock_buttons[i].set_pressed_no_signal(i==index)
	detail_scroll.scroll_vertical=0;_show_detail()

func _section(caption:String)->VBoxContainer:
	var box:=PanelContainer.new();box.add_theme_stylebox_override("panel",UI.box(Color("#203736"),Color("#41645b"),8,8,6));detail.add_child(box)
	var col:=VBoxContainer.new();col.add_theme_constant_override("separation",4);box.add_child(col)
	_label(col,caption,UI.INK);return col

func _show_detail()->void:
	_clear(detail);recipe_buttons.clear();supply_button=null
	if not _display_ready:
		_label(detail,"Select a completed native camp to inspect actual stock, shortages and recipe uses. No world mutation occurs.");return
	var names:=_field();var index:=_selected_index
	if index<0 or index>=names.size():return
	var available:int=int(receipt.raw[index] if _selected_bank==0 else receipt.goods[index])
	var col:=_section(str(names[index])+" · "+str(available)+" available")
	if recent.get("ok",false):
		var held:int=int(held_raw[index] if _selected_bank==0 else held_goods[index])
		_label(col,"%d held in this camp's open craft jobs · latest %d/%d worldwide."%[held,recent.rows.size(),int(recent.total)])
		_label(col,"Partial recent window; not total reserved stock or future output.")
	else:_label(col,"Recent craft reservations unavailable; no total held is guessed.")
	if _selected_bank==1 and index==0:_label(col,"Remaining native hand-tool uses: "+str(int(receipt.tool_uses)))
	if _selected_bank==0:
		if index in [2,3,4]:
			if not receipt.shelter_present:_label(col,"Basic shelter: %d required; %d short now."%[Supply.SHELTER[index],maxi(0,int(Supply.SHELTER[index])-available)])
			if not receipt.storage_present:_label(col,"Basic storage: %d required; %d short now."%[Supply.STORAGE[index],maxi(0,int(Supply.STORAGE[index])-available)])
		supply_button=_button(col,"Review raw supply request","NativeStockSupply",_open_supply)
		supply_button.disabled=not _display_ready
	var related:=0
	if recipes.size()==17:
		for recipe in recipes:
			var id:=int(recipe.id)
			var input:int=int(recipe.raw[index] if _selected_bank==0 else recipe.input[index])
			var output:int=int(recipe.output[index]) if _selected_bank==1 else 0
			var tool:bool=_selected_bank==1 and index==0 and bool(recipe.needs_tool)
			if input==0 and output==0 and not tool:continue
			related+=1
			var section:=_section(Guide.RECIPE_NAMES[id])
			if input>0:_label(section,"Consumes %d fixed %s · %d short now."%[input,"unit" if input==1 else "units",maxi(0,input-available)])
			if output>0:_label(section,"Produces %d fixed %s on completion; not current stock."%[output,"unit" if output==1 else "units"])
			if tool:_label(section,"Required working hand tool; not a fixed material input.")
			var blockers:Array[String]=Guide._site_blockers(recipe,receipt)
			if blockers.is_empty():_label(section,"Known site checks met; native acceptance and worker eligibility still apply.")
			else:
				var shown:Array=blockers.slice(0,3)
				_label(section,"Blocked: "+"; ".join(shown)+(" (+%d more)"%(blockers.size()-shown.size()) if blockers.size()>shown.size() else ""),UI.WARNING)
			var b:=_button(section,"Review in Craft","NativeStockRecipe_"+str(id),_open_recipe.bind(id));recipe_buttons.append(b)
	if related==0:_label(detail,"No fixed native recipe input/output for this stock. Some special operations have variable outcomes; use the existing Craft or farm controls.")
	if recipes.size()!=17:_label(detail,"Native recipe catalog unavailable.")
	_queue_layout()

func _fresh()->bool:
	var c:=_current()
	return _display_ready and not c.get("busy",true) and str(c.get("world",""))==_world and str(c.get("site",{}).get("id",""))==str(receipt.get("id","")) and int(c.get("day",-1))==int(receipt.get("day",-2)) and ("%s|%s|%s|%s|false"%[_world,str(c.get("hash","")),str(c.get("day",-1)),str(receipt.id)])==_signature
func _open_supply()->void:
	if _selected_bank!=0 or not _fresh():refresh(true);return
	if _supply_action.is_valid() and _supply_action.call(_selected_index):close_desk()
func _open_recipe(id:int)->void:
	if not _fresh() or id<0 or id>=17:refresh(true);return
	if _recipe_action.is_valid() and _recipe_action.call(id):close_desk()
