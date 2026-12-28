extends VBoxContainer
## Modal presentation of actual independent inventory, receipt and quota views.
## No mutation or simulation math here; buttons only query pages or navigate.
const UITheme=preload("res://game/ui/workbench_theme.gd")
const PAGE_SIZE:=8
const MODES=["stock","flows","targets"]
var _provider:Callable
var _navigate:Callable
var _mode:="stock"
var _offset:=0
var _view:Dictionary={}
var _elapsed:=0.0
var _touch:=48.0
var _font:=16
var _tabs:Array[Button]=[]
var _buttons:Array[Button]=[]
var _labels:Array[Label]=[]
var _summary:Label
var _compact:=false
var _normal_body:VBoxContainer
var _compact_body:HBoxContainer
var _rail:VBoxContainer
var _content:VBoxContainer
var _tab_container:BoxContainer
var _nav:HBoxContainer
var _search:LineEdit
var _scroll:ScrollContainer
var _list:VBoxContainer
var _previous:Button
var _next:Button
var _page:Label
var _error:Label
func configure(provider:Callable,navigate:Callable)->void:
	_provider=provider;_navigate=navigate
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",5)
	_summary=Label.new();_summary.name="EconomySummary";_summary.clip_text=true;_summary.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;_summary.add_theme_color_override("font_color",UITheme.MUTED);add_child(_summary)
	_normal_body=VBoxContainer.new();_normal_body.size_flags_vertical=Control.SIZE_EXPAND_FILL;_normal_body.add_theme_constant_override("separation",5);add_child(_normal_body)
	_compact_body=HBoxContainer.new();_compact_body.size_flags_vertical=Control.SIZE_EXPAND_FILL;_compact_body.add_theme_constant_override("separation",8);add_child(_compact_body);_compact_body.hide()
	_rail=VBoxContainer.new();_rail.add_theme_constant_override("separation",5);_compact_body.add_child(_rail)
	_content=VBoxContainer.new();_content.add_theme_constant_override("separation",5);_content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_compact_body.add_child(_content)
	_tab_container=BoxContainer.new();_tab_container.vertical=false;_tab_container.add_theme_constant_override("separation",5);_normal_body.add_child(_tab_container)
	for i in MODES.size():
		var b:=_button(_tab_container,["Stocks","Receipts","Targets"][i],"EconomyTab"+str(i),_choose.bind(MODES[i]))
		b.toggle_mode=true;b.set_pressed_no_signal(i==0);_tabs.append(b)
	_search=LineEdit.new();_search.name="EconomySearch";_search.placeholder_text="Search owned resource";_search.max_length=160;_search.custom_minimum_size.y=_touch;_search.text_changed.connect(func(_v):_offset=0;refresh());_normal_body.add_child(_search)
	_scroll=ScrollContainer.new();_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;_scroll.custom_minimum_size.y=48;_normal_body.add_child(_scroll)
	_list=VBoxContainer.new();_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_list.add_theme_constant_override("separation",5);_scroll.add_child(_list)
	_nav=HBoxContainer.new();_nav.add_theme_constant_override("separation",5);_normal_body.add_child(_nav)
	_previous=_button(_nav,"Prev","EconomyPrevious",func():_offset=maxi(0,_offset-PAGE_SIZE);refresh())
	_page=Label.new();_page.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;_page.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_nav.add_child(_page)
	_next=_button(_nav,"Next","EconomyNext",func():_offset+=PAGE_SIZE;refresh())
	_error=Label.new();_error.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_error.add_theme_color_override("font_color",UITheme.WARNING);_error.hide();add_child(_error)
	visibility_changed.connect(_visibility_changed)
func _visibility_changed()->void:
	if is_visible_in_tree():refresh()
	elif _provider.is_valid():_provider.call("close","",0)
func _button(parent:Container,text_value:String,node_name:String,action:Callable)->Button:
	var b:=Button.new();b.name=node_name;b.text=text_value;b.tooltip_text=text_value;b.clip_text=true;b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;b.custom_minimum_size.y=_touch;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.add_theme_font_size_override("font_size",_font);b.pressed.connect(action);parent.add_child(b);return b
func set_compact(compact:bool)->void:
	if _normal_body==null or _compact==compact:return
	_compact=compact
	_tab_container.vertical=compact
	if compact:
		_tab_container.reparent(_rail,false);_search.reparent(_rail,false)
		_scroll.reparent(_content,false);_nav.reparent(_content,false)
	else:
		_tab_container.reparent(_normal_body,false);_search.reparent(_normal_body,false)
		_scroll.reparent(_normal_body,false);_nav.reparent(_normal_body,false)
	_normal_body.visible=not compact;_compact_body.visible=compact
	_rail.custom_minimum_size.x=_touch*2.55 if compact else 0.0
	_view={};refresh()

func set_touch_style(touch:float,font:int)->void:
	_touch=touch;_font=font
	if _summary==null:return
	for button in _tabs+[_previous,_next]+_buttons:
		if is_instance_valid(button):button.custom_minimum_size.y=_touch;button.add_theme_font_size_override("font_size",_font)
	for label in [_summary,_page,_error]+_labels:
		if is_instance_valid(label):label.add_theme_font_size_override("font_size",_font)
	_search.custom_minimum_size.y=_touch;_search.add_theme_font_size_override("font_size",_font)
	_rail.custom_minimum_size.x=_touch*2.55 if _compact else 0.0
func _choose(mode:String)->void:
	if mode not in MODES:return
	_mode=mode;_offset=0;_search.visible=mode=="stock";_error.hide()
	for i in _tabs.size():_tabs[i].set_pressed_no_signal(MODES[i]==mode)
	refresh()
func _process(delta:float)->void:
	if not is_visible_in_tree():return
	# Only incomplete projection receives one bounded work slice per frame.
	# Idle data refreshes every half-second, and owner page filtering is cached.
	_elapsed+=delta
	if not _view.get("building",false) and _elapsed<.5:return
	_elapsed=0.0;refresh()
func _card()->VBoxContainer:
	var panel:=PanelContainer.new();panel.add_theme_stylebox_override("panel",UITheme.box(Color("#203736"),Color("#41645b"),8,8,6));_list.add_child(panel)
	var body:=VBoxContainer.new();body.add_theme_constant_override("separation",3);panel.add_child(body);return body
func _label(parent:Container,text_value:String,color:Color=UITheme.MUTED)->Label:
	var label:=Label.new();label.text=text_value;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.add_theme_color_override("font_color",color);label.add_theme_font_size_override("font_size",_font);parent.add_child(label);_labels.append(label);return label
func _link(parent:Container,kind:String,id:String,text_value:String)->void:
	var b:=_button(parent,text_value,"EconomyLink_"+kind+"_"+id,_open.bind(kind,id))
	b.disabled=not _view.get("settled",false)
	_buttons.append(b)
func _open(kind:String,id:String)->void:
	if not _navigate.is_valid() or not _view.get("settled",false) or not _navigate.call(str(_view.get("identity","")),kind,id):
		_error.text="World or ledger changed. Refresh and select again.";_error.show()
func _clear_rows()->void:
	for child in _list.get_children():_list.remove_child(child);child.queue_free()
	_labels.clear();_buttons.clear()
func _show_stock(row:Dictionary)->void:
	var col:=_card()
	_label(col,str(row.name),UITheme.INK)
	_label(col,"Owned %d · Available %d\nInputs held %d · Local cache %d"%[row.owned,row.available,row.reserved,row.local])
	_link(col,"resource",str(row.id),"Sources & recipes")
func _line_text(rows:Array,more:int)->String:
	var labels:PackedStringArray=[]
	for line in rows:labels.append("%s %d"%[line.name,line.units])
	if more>0:labels.append("+%d types"%more)
	return ", ".join(labels)
func _show_flow(row:Dictionary)->void:
	var col:=_card()
	_label(col,str(row.title)+" · "+str(row.status),UITheme.INK)
	_label(col,"Day %d · %02d:00 game time · %s"%[int(row.hour)/24,int(row.hour)%24,row.time_basis])
	# Receipt time on old construction/cultivation/storage rows is original
	# reservation time, not a fabricated completion/retrieval timestamp.
	if not row.inputs.is_empty():_label(col,("Lot / held amount: " if row.kind=="reservation" else "Inputs: ")+_line_text(row.inputs,row.input_more))
	if not row.outputs.is_empty():_label(col,"Credited: "+_line_text(row.outputs,row.output_more))
	var receipt:=_label(col,str(row.id));receipt.tooltip_text=str(row.id)
	if not str(row.get("source_id","")).is_empty():_label(col,"Actual source: "+str(row.source_id))
	if not str(row.get("source_asset","")).is_empty():_link(col,"asset",str(row.source_asset),"Source profile: "+str(row.source_asset))
	if not str(row.recipe).is_empty():_link(col,"recipe",str(row.recipe),"Open exact recipe")
	var lead:Array=row.outputs if not row.outputs.is_empty() else row.inputs
	if not lead.is_empty():_link(col,"resource",str(lead[0].id),"Source & producer: "+str(lead[0].name))
func _show_target(row:Dictionary)->void:
	var col:=_card()
	_label(col,"%s · %d/%d available"%[row.resource,row.owned,row.target],UITheme.INK)
	_label(col,str(row.reason),UITheme.WARNING if not row.ready and row.owned<row.target else UITheme.MUTED)
	if int(row.incoming)>0:_label(col,"%d expected from active jobs; NOT owned yet"%int(row.incoming))
	_link(col,"quota",str(row.station),"Review stock target")
	_link(col,"recipe",str(row.recipe),"Open exact recipe")
func refresh()->void:
	if not _provider.is_valid() or _list==null or not is_visible_in_tree():return
	var result:Variant=_provider.call(_mode,_search.text,_offset)
	if not result is Dictionary:return
	var changed:bool=result!=_view
	if not changed:return
	var previous_rows:Variant=_view.get("rows",[])
	var old_mode:Variant=_view.get("mode")
	var old_ready:Variant=_view.get("settled")
	var old_offset:Variant=_view.get("offset")
	_view=result.duplicate(true)
	_offset=int(_view.get("offset",0))
	var ready:bool=_view.get("settled",false)
	var preparing:bool=_view.get("building",false)
	if not _view.get("ok",false):
		_summary.text=str(_view.get("reason","Workshop preparing"))
	elif ready:
		_summary.text="Completed day %d · %02d:00"%[_view.day,int(_view.hour)%24]
	elif preparing:
		_summary.text="Prior day %d • rebuilding receipt view (%d/%d)"%[_view.day,_view.processed,_view.build_total]
	else:_summary.text="Prior day %d • ledger changed, refreshing"%int(_view.day) if _view.get("retry",false) else "Prior day %d • current work pending"%int(_view.day)
	_summary.tooltip_text=_summary.text
	if _mode=="flows" and _view.get("ok",false):_summary.tooltip_text+=" · Latest %d of %d actual entries; same-hour order uses stable IDs."%[_view.flow_window,_view.flow_total]
	var matches:=int(_view.get("matches",0))
	_page.text="%d–%d / %d"%[_offset+1 if matches else 0,mini(matches,_offset+PAGE_SIZE),matches]
	_previous.disabled=_offset<=0 or not _view.get("ok",false)
	_next.disabled=_offset+PAGE_SIZE>=matches or not _view.get("ok",false)
	if previous_rows==_view.get("rows",[]) and old_mode==_mode and old_ready==ready and old_offset==_offset:return
	_error.hide();_clear_rows()
	if old_mode!=_mode or old_offset!=_offset:_scroll.scroll_vertical=0
	if not _view.get("ok",false):_label(_list,"No current completed ledger available. Wait or pause at a completed game-day boundary.");return
	if _mode=="stock" and not _compact:_label(_list,"Owned = available + held inputs + local cache. Only available stock can be used now. All are abstract game units.")
	elif _mode=="flows":_label(_list,("Latest %d of %d recorded entries." if _compact else "Latest %d of %d recorded entries. Job completion times are exact; ordinary receipt times are their original recorded hour.")%[_view.flow_window,_view.flow_total])
	elif _mode=="targets" and not _compact:_label(_list,"Repeat stock targets use available ownership; uncompleted output is not stock.")
	if _view.rows.is_empty():_label(_list,"No matching records." if ready else "Wait for the completed workshop day. No targets are guessed.")
	for row in _view.rows:
		match _mode:
			"stock":_show_stock(row)
			"flows":_show_flow(row)
			"targets":_show_target(row)
