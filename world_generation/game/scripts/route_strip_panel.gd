extends VBoxContainer
## Presentation-only two-point cardinal route planning. Camera gestures remain
## owned by the original world; neither tap start/review nor polling mutate it.
const Routes=preload("res://game/scripts/pedestrian_path_catalog.gd")
const UITheme=preload("res://game/ui/workbench_theme.gd")
signal mode_changed
signal quote_changed(quote:Dictionary)
var start:Button
var review:Button
var confirm:Button
var reset:Button
var accept:CheckBox
var caption:Label
var _definition:=""
var _orientation:=0
var _quoting:Callable
var _start_context:Callable
var _end_context:Callable
var _send:Callable
var active:=false
var request:Dictionary={}
var quote:Dictionary={}
var _poll_elapsed:=0.0

func configure(start_context:Callable,end_context:Callable,send:Callable)->void:
	_start_context=start_context;_end_context=end_context;_send=send
	var heading:=Label.new();heading.text="Connected route planning";heading.add_theme_color_override("font_color",UITheme.INK);add_child(heading)
	caption=Label.new();caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.add_theme_color_override("font_color",UITheme.MUTED);add_child(caption)
	start=_button("Set first segment here","RouteStart",_capture_start)
	review=_button("Review to camera center","RouteReview",_capture_end)
	accept=CheckBox.new();accept.text="Accept all shown cautions";accept.custom_minimum_size.y=48;accept.toggled.connect(func(_v):_update());add_child(accept)
	confirm=_button("Plan connected segments","RouteConfirm",_confirm)
	reset=_button("Cancel route preview","RouteReset",clear)
	hide()
func _button(text_value:String,node_name:String,action:Callable)->Button:
	var b:=Button.new();b.text=text_value;b.name=node_name;b.custom_minimum_size.y=48;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(b);b.pressed.connect(action);return b
func set_mobile_touch_style(touch:float,font:int)->void:
	for control in [start,review,confirm,reset,accept]:
		if is_instance_valid(control):
			control.custom_minimum_size.y=maxf(48.0,touch)
			control.add_theme_font_size_override("font_size",font)
	if is_instance_valid(caption):caption.add_theme_font_size_override("font_size",font)
func bind_provider(provider:Callable)->void:
	if provider!=_quoting:clear()
	_quoting=provider
func select_definition(id:String,ori:int,shown:bool)->void:
	var allowed:=shown and Routes.is_route(id) and _quoting.is_valid()
	if not allowed or id!=_definition or ori!=_orientation:
		_definition=id;_orientation=ori
		if active:clear(false)
	visible=allowed
	_update()
func clear(notify:bool=true)->void:
	var was_active:=active
	active=false;request={};quote={};_poll_elapsed=0.0
	if is_instance_valid(accept):accept.set_pressed_no_signal(false)
	if is_instance_valid(start):_update()
	if was_active:
		quote_changed.emit({})
		if notify:mode_changed.emit()
func _capture_start()->void:
	if not _quoting.is_valid() or not _start_context.is_valid():return
	var context:Dictionary=_start_context.call()
	if not context.has("lat") or not context.has("lon"):return
	active=true
	request={"definition_id":_definition,"orientation_deg":_orientation,"start":[float(context.lat),float(context.lon)]}
	quote={};accept.set_pressed_no_signal(false)
	mode_changed.emit()
	var dims:=Routes.dimensions(_definition)
	quote_changed.emit({"strip":[{"definition_id":_definition,"orientation_deg":_orientation,"lat":float(context.lat),"lon":float(context.lon),"width_m":float(dims.y if _orientation in [90,270] else dims.x),"depth_m":float(dims.x if _orientation in [90,270] else dims.y),"status":"pending"}]})
	_update()
func _capture_end()->void:
	if not active or not _end_context.is_valid():return
	var context:Dictionary=_end_context.call()
	if not context.has("lat") or not context.has("lon"):return
	request["end"]=[float(context.lat),float(context.lon)]
	accept.set_pressed_no_signal(false)
	_poll_elapsed=0.0;_re_quote()
func _re_quote_pending()->void:
	if active and request.has("end") and quote.get("pending",false):_re_quote()
func _re_quote()->void:
	quote=_quoting.call(request.duplicate(true)) if _quoting.is_valid() else {}
	quote_changed.emit({"strip":quote.get("rows",[])} if not quote.get("rows",[]).is_empty() else {})
	_update()
func _process(delta:float)->void:
	if not is_visible_in_tree() or not active or not quote.get("pending",false):return
	_poll_elapsed+=delta
	if _poll_elapsed>=.5:
		_poll_elapsed=0.0;_re_quote()
func _update()->void:
	if not is_instance_valid(start):return
	start.visible=not active
	review.visible=active
	confirm.visible=active and request.has("end")
	accept.visible=active and quote.get("conditional",false)
	reset.visible=active
	confirm.disabled=not quote.get("ok",false) or (quote.get("conditional",false) and not accept.button_pressed)
	if not active:
		caption.text="Set the current (snapped if enabled) first segment, then move the world and review the end. Straight cardinal runs only. Single blueprint remains available."
		return
	if not request.has("end"):
		caption.text="First center selected. Pan the world along this cardinal direction and review the camera center. No construction or stock is changed."
		return
	var text_value:=str(quote.get("reason","Preparing exact route surveys."))
	if quote.has("count"):
		text_value+="\n%d segments · %.1f m total · end snap %.1f m\n%d crew-hours. No material reserved at planning."%[quote.count,quote.length_m,quote.end_snap_m,quote.labor_hours]
		if quote.has("origincoin_price"):text_value+="\nOriginCoin: %d required / %d available."%[int(quote.origincoin_price),int(quote.origincoin_available)]
		var keys:Array=quote.materials.keys();keys.sort()
		for id in keys:
			text_value+="\n%s: %d required / %d available"%[str(id).replace("_"," ").capitalize(),quote.materials[id],quote.available[id]]
		for i in quote.get("rows",[]).size():
			var row:Dictionary=quote.rows[i]
			var verdict:=str(row.get("status","pending")).capitalize()
			text_value+="\n%d. %s"%[i+1,verdict]
			if row.has("slope"):text_value+=" · %.1f°"%float(row.slope)
			var reasons:PackedStringArray=[]
			for reason in row.get("blockers",[]):reasons.append(str(reason))
			for reason in row.get("cautions",[]):reasons.append(str(reason))
			if not reasons.is_empty():text_value+=" — "+"; ".join(reasons)
	caption.text=text_value
func _confirm()->void:
	if confirm.disabled or not _send.is_valid() or not quote.get("token") is String:return
	# Existing construction-panel dispatcher handles visible result and refresh.
	_send.call({"action":"plan_route_strip","request":request.duplicate(true),"token":quote.token,"accept_conditional":accept.button_pressed})
	clear()
