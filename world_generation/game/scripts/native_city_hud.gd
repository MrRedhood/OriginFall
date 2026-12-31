extends PanelContainer
## Original native city-builder HUD. All values are copied presentation
## receipts; this Control cannot step, gather, build or change native state.
const UI=preload("res://game/ui/workbench_theme.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const HEADER_INK:=UI.CITY_INK
const TOUCH:=48.0
const ICON_PATHS:={
	"play":"<path d='M7 4l12 8-12 8z' fill='currentColor' stroke='none'/>",
	"pause":"<path d='M8 5v14 M16 5v14' stroke-width='4'/>",
	"step":"<path d='M5 5l10 7-10 7z' fill='currentColor' stroke='none'/><path d='M19 5v14'/>",
	"save":"<path d='M5 3h12l4 4v14H3V3z M8 3v6h8V3 M7 21v-8h10v8'/>",
	"load":"<path d='M3 9h18v11H3z M12 2v12 M8 10l4 4 4-4'/>",
	"overview":"<path d='M9 3H3v6 M15 3h6v6 M3 15v6h6 M21 15v6h-6 M10 12h4 M12 10v4'/>",
	"inspect":"<circle cx='10' cy='10' r='6'/><path d='M14 14l7 7'/>",
	"map":"<path d='M3 5l6-2 6 3 6-2v15l-6 2-6-3-6 2z M9 3v15 M15 6v15'/>",
	"menu":"<path d='M4 6h16 M4 12h16 M4 18h16'/>",
	"info":"<circle cx='12' cy='12' r='9'/><path d='M12 11v6 M12 7v.1'/>",
}
const SHORT_STOCK_NAMES:=["Food","Water","Wood","Stone","Fiber","Medicine"]
var setup_group:HBoxContainer
var time_group:HBoxContainer
var view_group:HBoxContainer
var file_group:HBoxContainer
var status_label:Label
var time_label:Label
var stock_label:Label
var event_label:Label
var day_label:Label
var title_label:Label
var details_button:Button
var details_close_button:Button
var details_dialog:AcceptDialog
var _stock_detail:Label
var _weather_detail:Label
var _flow:HFlowContainer
var _header:HBoxContainer
var _icons:Dictionary={}
var _queued:=false
var _last_active:=false
var _root:Control
var _touch_controls:Array[Control]=[]
var _base_widths:Dictionary={}

func configure(parent:Control)->void:
	_root=parent;name="NativeCityHUD"
	parent.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	theme=UI.create_city()
	add_theme_stylebox_override("panel",UI.city_panel(8,5))
	var col:=VBoxContainer.new();col.add_theme_constant_override("separation",4);add_child(col)
	_header=HBoxContainer.new();_header.add_theme_constant_override("separation",8);col.add_child(_header)
	title_label=Label.new();title_label.text="ORIGINFALL";title_label.add_theme_font_size_override("font_size",20);title_label.add_theme_color_override("font_color",HEADER_INK);_header.add_child(title_label)
	day_label=_compact_label(_header,UI.CITY_INK);day_label.name="NativeDaySummary";day_label.text="Local settlement  ·  No world"
	_flow=HFlowContainer.new();_flow.name="NativeHUDControlGroups";_flow.add_theme_constant_override("h_separation",10);_flow.add_theme_constant_override("v_separation",4);col.add_child(_flow)
	setup_group=_group("NativeWorldSetup")
	time_group=_group("NativeTimeControls")
	view_group=_group("NativeViewControls")
	file_group=_group("NativeCheckpointControls")
	# Share the existing controls row, not a second full-height tap band.
	details_button=button(_flow,"Details",_open_details,"info");details_button.name="NativeHUDDetails"
	view_group.hide()
	var summary:=HBoxContainer.new();summary.add_theme_constant_override("separation",8);col.add_child(summary)
	stock_label=_compact_label(summary,HEADER_INK);stock_label.name="NativeSelectedCampStocks";stock_label.size_flags_stretch_ratio=1.4;stock_label.text="No selected camp"
	event_label=_compact_label(summary,UI.CITY_MUTED);event_label.name="NativeLatestStatus";event_label.text="Ready"
	details_dialog=AcceptDialog.new();details_dialog.title="Settlement status";details_dialog.ok_button_text="Close"
	parent.add_child(details_dialog)
	details_dialog.theme=UI.create_city()
	details_dialog.get_ok_button().hide() # explicit world-theme touch target below
	var dialog_column:=VBoxContainer.new();dialog_column.add_theme_constant_override("separation",8);details_dialog.add_child(dialog_column)
	var info:=ScrollContainer.new();info.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;info.custom_minimum_size=Vector2(350,200);info.size_flags_vertical=Control.SIZE_EXPAND_FILL;dialog_column.add_child(info)
	var content:=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_theme_constant_override("separation",10);info.add_child(content)
	_section(content,"Clock and simulation")
	time_label=_long_label(content);time_label.name="NativeTimeCaption"
	_section(content,"Selected camp inventory")
	_stock_detail=_long_label(content)
	_section(content,"Local weather")
	_weather_detail=_long_label(content);_weather_detail.name="NativeWeatherDetail";_weather_detail.text="Native weather unavailable."
	_section(content,"Latest status")
	status_label=_long_label(content)
	_section(content,"World scope")
	var scope:=_long_label(content);scope.text="Native local settlement. Counts are native integer game units, not physical kilograms. The independently generated spherical workshop does not run in this world."
	details_close_button=button(dialog_column,"Close details",func():close_details());details_close_button.name="NativeHUDCloseDetails"
	details_close_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_root.resized.connect(_queue_layout)
	minimum_size_changed.connect(_queue_layout)
	_flow.minimum_size_changed.connect(_queue_layout)
	_queue_layout()

func _group(group_name:String)->HBoxContainer:
	var g:=HBoxContainer.new();g.name=group_name;g.add_theme_constant_override("separation",4);_flow.add_child(g);return g

func _compact_label(parent:Control,color:Color)->Label:
	var l:=Label.new();l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;l.clip_text=true
	l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;l.add_theme_font_size_override("font_size",14)
	l.add_theme_color_override("font_color",color);parent.add_child(l);return l

func _section(parent:Control,caption:String)->void:
	var heading:=Label.new();heading.text=caption;heading.add_theme_font_size_override("font_size",18)
	heading.add_theme_color_override("font_color",UI.CITY_INK);parent.add_child(heading)

func _long_label(parent:Control)->Label:
	var l:=Label.new();l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(l);return l

func icon(key:String)->Texture2D:
	if not ICON_PATHS.has(key):return null
	if not _icons.has(key):
		var svg:String="<svg xmlns='http://www.w3.org/2000/svg' width='20' height='20' viewBox='0 0 24 24' color='#254647' fill='none' stroke='currentColor' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'>"+ICON_PATHS[key]+"</svg>"
		var image:=Image.new()
		if image.load_svg_from_string(svg)==OK:_icons[key]=ImageTexture.create_from_image(image)
	return _icons.get(key)

func button(parent:Control,caption:String,action:Callable,icon_key:String="")->Button:
	var b:=Button.new();b.text=caption;b.custom_minimum_size.y=TOUCH;b.pressed.connect(action)
	if not icon_key.is_empty():b.icon=icon(icon_key);b.add_theme_constant_override("icon_max_width",18)
	parent.add_child(b);register_touch(b)
	return b

func register_touch(control:Control)->void:
	_touch_controls.append(control);control.custom_minimum_size.y=maxf(TOUCH,control.custom_minimum_size.y)
	_queue_layout()

func _touch_height()->float:
	var scale:=maxf(.15,Geometry.screen_from_local(self).y.length())
	var physical_touch:=48.0
	if OS.get_name()=="Android":
		var dpi:=float(DisplayServer.screen_get_dpi())
		if dpi>=100 and dpi<=1000:physical_touch=clampf(48.0*dpi/160.0,48.0,76.0)
	return clampf(physical_touch/scale,TOUCH,128.0)

func _queue_layout()->void:
	if _queued:return
	_queued=true;_layout.call_deferred()

func _layout()->void:
	_queued=false
	if not is_instance_valid(_root) or not is_inside_tree():return
	var safe:=Geometry.safe_edges(_root,Vector4(6,4,6,4))
	offset_left=safe.x;offset_right=-safe.z;offset_top=safe.y
	var height:=_touch_height()
	var scale:=maxf(.15,Geometry.window_from_local(self).y.length())
	# Keep buttons physically tappable and small labels legible after the
	# density change. Preserve requested widths (seed, speed, etc.) across
	# viewport resizes instead of retaining the largest previous width.
	for control in _touch_controls:
		if not is_instance_valid(control):continue
		if not _base_widths.has(control):_base_widths[control]=control.custom_minimum_size.x
		var wanted:=Vector2(maxf(float(_base_widths[control]),height),height)
		if control.custom_minimum_size!=wanted:control.custom_minimum_size=wanted
		if control is BaseButton or control is LineEdit:
			var font:=clampi(roundi(11.0/scale),16,28)
			if control.get_theme_font_size("font_size")!=font:control.add_theme_font_size_override("font_size",font)
		if control is Button:
			var icon_width:=clampi(roundi(12.0/scale),18,30)
			if control.get_theme_constant("icon_max_width")!=icon_width:control.add_theme_constant_override("icon_max_width",icon_width)
	for label in [day_label,stock_label,event_label]:
		var font:=clampi(roundi(10.0/scale),14,25)
		if label.get_theme_font_size("font_size")!=font:label.add_theme_font_size_override("font_size",font)
	var title_font:=clampi(roundi(13.0/scale),20,33)
	if title_label.get_theme_font_size("font_size")!=title_font:title_label.add_theme_font_size_override("font_size",title_font)
	# HFlow's combined minimum height follows its actual packed rows.
	# Always allow the header to contract after the startup seed field hides.
	offset_bottom=offset_top+get_combined_minimum_size().y

func set_active(active:bool)->void:
	if _last_active==active:return
	_last_active=active;setup_group.visible=not active;view_group.visible=active;_queue_layout()

func update_play_icon(button:Button,playing:bool)->void:
	var tex:=icon("pause" if playing else "play")
	if button.icon!=tex:button.icon=tex

func update_weather(message:String)->void:
	if _weather_detail.text!=message:_weather_detail.text=message

func update_status(message:String)->void:
	if status_label.text!=message:status_label.text=message
	var compact:=message.replace("\n"," ")
	if event_label.text!=compact:
		event_label.text=compact;event_label.tooltip_text=message

func update_time(mode:String,completed:int,pending:int,humans:int,visible_day:Variant,full:String,quality:String="")->void:
	if time_label.text!=full:time_label.text=full
	var names:={"inactive":"No world","paused":"Paused","running":"Playing","single_day":"Stepping","blocked":"Blocked","ended":"Extinction"}
	var compact:="Local settlement  ·  "+str(names.get(mode,"Paused"))
	if mode!="inactive":
		compact="Day %d  ·  %d humans  ·  %s"%[completed,humans,str(names.get(mode,"Paused"))]
		if pending>0:compact+="  ·  Day %d pending"%(completed+1)
		if visible_day==null:compact+="  ·  View waiting"
		elif int(visible_day)!=completed:compact+="  ·  View day %d"%int(visible_day)
	if not quality.is_empty():compact+="  ·  "+quality
	if day_label.text!=compact:day_label.text=compact
	if day_label.tooltip_text!=full:day_label.tooltip_text=full

func update_stock(site:Dictionary,receipt_day:int,completed_day:int,pending:bool,receipt_current:bool)->void:
	var summary:="No selected camp";var detail:="No selected native camp. No settlement stock is being represented."
	if not site.is_empty() and receipt_current:
		var resources:Dictionary=site.get("resources",{})
		if resources.get("ok",false) and int(resources.get("completed_day",-1))==receipt_day and str(resources.get("owner_id",""))==str(site.get("id","")):
			var raw:Dictionary={};var goods:Array[String]=[]
			for item in resources.get("rows",[]):
				if item.get("bank","")=="raw":raw[int(item.get("index",-1))]=int(item.get("native_amount",0))
				elif item.get("bank","")=="good" and int(item.get("native_amount",0))>0:goods.append("%s %d"%[str(item.get("label","")),int(item.native_amount)])
			if raw.size()==6 and range(6).all(func(i):return raw.has(i)):
				var name:=str(site.get("name","Selected camp"))
				var values:Array[String]=[]
				for i in 6:values.append("%s %d"%[SHORT_STOCK_NAMES[i],raw[i]])
				detail="%s — completed day %d\n%s\nGoods: %s"%[name,receipt_day,"  ·  ".join(values),"  ·  ".join(goods) if not goods.is_empty() else "None"]
				if pending or receipt_day!=completed_day:
					summary="%s · Stocks: day %d (older view)"%[name,receipt_day]
					detail+="\nOlder completed-day receipt. Current inventory is unavailable until refreshed."
				else:summary=name+"  ·  "+"  ·  ".join(values)
	if stock_label.text!=summary:stock_label.text=summary
	if _stock_detail.text!=detail:_stock_detail.text=detail;stock_label.tooltip_text=detail

func _open_details()->void:
	var bounds:=_root.get_viewport_rect().size
	details_dialog.popup_centered(Vector2i(minf(560,bounds.x-32),minf(410,bounds.y-32)))
	details_dialog.get_ok_button().hide()

func close_details()->bool:
	if not is_instance_valid(details_dialog) or not details_dialog.visible:return false
	details_dialog.hide();return true
