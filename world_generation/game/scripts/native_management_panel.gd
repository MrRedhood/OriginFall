extends Control
## Presentation-only native settlement drawer. The scene supplies existing
## controls and copied counts; this helper issues no simulation commands.
const UITheme=preload("res://game/ui/workbench_theme.gd")
const TOUCH:=48.0
const TAB_NAMES:=["Residents","Settlement","Terrain","Craft"]
var panel:PanelContainer
var open_button:Button
var close_button:Button
var tabs:Array[Button]=[]
var pages:Array[VBoxContainer]=[]
var scroll:ScrollContainer
var summary:Label
var active_page:=0
var _top_bar:Control
var _provider:Callable
var _pending:=false
var _last_refresh:=-1000

func configure(parent:Control,top_bar:Control,provider:Callable)->void:
	_top_bar=top_bar
	_provider=provider
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	resized.connect(_queue_layout)
	if is_instance_valid(_top_bar):
		_top_bar.resized.connect(_queue_layout)
		_top_bar.minimum_size_changed.connect(_queue_layout)
	panel.minimum_size_changed.connect(_queue_layout)
	_queue_layout()

func _touch_button(parent:Control,caption:String,action:Callable)->Button:
	var b:=Button.new();b.text=caption;b.custom_minimum_size.y=TOUCH
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.pressed.connect(action);parent.add_child(b)
	return b

func _build()->void:
	panel=PanelContainer.new()
	panel.name="NativeManagementDrawer"
	panel.add_theme_stylebox_override("panel",UITheme.panel_box(10,8))
	add_child(panel)
	var col:=VBoxContainer.new();col.add_theme_constant_override("separation",5);panel.add_child(col)
	var row:=HBoxContainer.new();col.add_child(row)
	var title:=Label.new();title.text="Management";title.add_theme_font_size_override("font_size",18)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(title)
	close_button=_touch_button(row,"Hide",close_drawer)
	close_button.name="HideNativeManagement";close_button.size_flags_horizontal=Control.SIZE_FILL
	close_button.custom_minimum_size.x=62
	summary=Label.new();summary.text="No active native world"
	summary.add_theme_color_override("font_color",UITheme.MUTED)
	summary.clip_text=true;summary.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;summary.max_lines_visible=2
	summary.add_theme_font_size_override("font_size",14)
	col.add_child(summary)
	var bar:=HBoxContainer.new();bar.add_theme_constant_override("separation",4);col.add_child(bar)
	for i in TAB_NAMES.size():
		var b:=_touch_button(bar,TAB_NAMES[i],show_page.bind(i))
		b.name="Native"+TAB_NAMES[i]+"Tab";b.toggle_mode=true
		b.add_theme_font_size_override("font_size",14)
		tabs.append(b)
	scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	var inner:=VBoxContainer.new();inner.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(inner)
	for i in TAB_NAMES.size():
		var p:=VBoxContainer.new();p.name="Native"+TAB_NAMES[i]+"Page"
		p.size_flags_horizontal=Control.SIZE_EXPAND_FILL;p.add_theme_constant_override("separation",8)
		inner.add_child(p);pages.append(p)
	open_button=_touch_button(self,"Manage",open_drawer)
	open_button.name="OpenNativeManagement";open_button.custom_minimum_size.x=112
	open_button.hide()
	show_page(0)
	_refresh_summary()

func show_page(index:int)->void:
	if index<0 or index>=pages.size():return
	active_page=index
	for i in pages.size():
		pages[i].visible=i==index;tabs[i].set_pressed_no_signal(i==index)
	scroll.scroll_vertical=0
	_refresh_summary();_queue_layout()

func close_drawer()->void:
	panel.hide();open_button.show();set_process(false);_queue_layout()

func open_drawer()->void:
	panel.show();open_button.hide();set_process(true);_refresh_summary();_queue_layout()

func _process(_delta:float)->void:
	var now:=Time.get_ticks_msec()
	if now-_last_refresh>=250:
		_last_refresh=now;_refresh_summary()

func _refresh_summary()->void:
	if not _provider.is_valid() or summary==null:return
	var view:Variant=_provider.call()
	if not view is Dictionary or int(view.get("day",-1))<0:
		summary.text="No active native world";return
	summary.text="Day %d  •  %d humans\n%d visible  •  %d sites"%[int(view.day),int(view.humans),int(view.visible),int(view.sites)]
	summary.tooltip_text="%d represented settlements in current native view"%int(view.sites)

func _queue_layout()->void:
	if _pending:return
	_pending=true;_layout.call_deferred()

func _layout()->void:
	_pending=false
	if panel==null or not is_inside_tree():return
	var left:=8.0;var right:=8.0;var top:=8.0;var bottom:=8.0
	if OS.get_name()=="Android":
		var safe:=DisplayServer.get_display_safe_area()
		if safe.size.x>0 and safe.size.y>0:
			var inv:=get_screen_transform().affine_inverse()
			var a:=inv*Vector2(safe.position);var b:=inv*Vector2(safe.end)
			if a.is_finite() and b.is_finite() and b.x>a.x and b.y>a.y:
				left=maxf(left,clampf(a.x,0,size.x*0.25));right=maxf(right,clampf(size.x-b.x,0,size.x*0.25))
				top=maxf(top,clampf(a.y,0,size.y*0.25));bottom=maxf(bottom,clampf(size.y-b.y,0,size.y*0.25))
	if is_instance_valid(_top_bar) and _top_bar.is_visible_in_tree():
		top=maxf(top,_top_bar.get_global_rect().end.y-get_global_rect().position.y+8)
	var available_width:=maxf(1,size.x-left-right)
	var w:=minf(available_width,clampf(size.x*0.38,300.0,360.0))
	w=maxf(w,minf(available_width,panel.get_combined_minimum_size().x))
	var height:=maxf(1,size.y-top-bottom)
	panel.position=Vector2(size.x-right-w,top);panel.size=Vector2(w,height)
	open_button.position=Vector2(size.x-right-112,top)
	open_button.size=Vector2(112,TOUCH)

func page(index:int)->VBoxContainer:
	return pages[index] if index>=0 and index<pages.size() else null

static func heading(parent:Container,caption:String)->void:
	var label:=Label.new();label.text=caption;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color",UITheme.ACCENT);label.add_theme_font_size_override("font_size",17)
	parent.add_child(label)

static func hint(parent:Container,caption:String)->Label:
	var label:=Label.new();label.text=caption;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color",UITheme.MUTED)
	parent.add_child(label);return label

static func option(parent:Container)->OptionButton:
	var b:=OptionButton.new();b.fit_to_longest_item=false
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.custom_minimum_size.y=TOUCH
	parent.add_child(b);return b

static func spin(parent:Container)->SpinBox:
	var box:=SpinBox.new();box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.custom_minimum_size=Vector2(95,TOUCH);box.get_line_edit().custom_minimum_size.y=TOUCH
	parent.add_child(box);return box

static func toggle(parent:Container,caption:String)->CheckButton:
	var b:=CheckButton.new();b.text=caption;b.custom_minimum_size.y=TOUCH
	parent.add_child(b);return b
