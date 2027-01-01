extends PanelContainer
## Bind to a selected incident and the map cursor in the host. All decisions
## re-read the underlying owners and fail closed on a stale workday.
const Recovery=preload("res://game/astra/household_recovery.gd")
var _net
var _session
var _event:int
var _site:String
var _type:String
var _point:Array
var _report:Dictionary={}
var _quote:Dictionary={}
var _close:=Button.new()
var _header:=Label.new()
var _details:=Label.new()
var _request:=Button.new()
var _place:=Button.new()
var _scroll:=ScrollContainer.new()
var _note:=Label.new()

func _ready()->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=Color("#361d29")
	style.border_color=Color("#ca9a72")
	style.set_border_width_all(1)
	style.set_content_margin_all(10)
	style.set_corner_radius_all(12)
	add_theme_stylebox_override("panel",style)
	var stack:=VBoxContainer.new()
	add_child(stack)
	var top:=HBoxContainer.new()
	stack.add_child(top)
	_header.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	top.add_child(_header)
	_close.text="Close"
	_close.custom_minimum_size=Vector2(64,48)
	_close.pressed.connect(hide)
	top.add_child(_close)
	stack.add_child(_scroll)
	_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(_details)
	_details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_note)
	for label in [_header,_details,_note]:
		label.add_theme_font_size_override("font_size",14)
		label.add_theme_color_override("font_color",Color("#ffe9cb"))
	_header.clip_text=true
	_note.clip_text=true
	var buttons:=HBoxContainer.new()
	stack.add_child(buttons)
	for button in [_request,_place]:
		button.custom_minimum_size.y=48
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",14)
		buttons.add_child(button)
	_request.text="Request repair"
	_place.text="Plan shelter"
	_request.pressed.connect(_act.bind(false))
	_place.pressed.connect(_act.bind(true))
	visible=false

func bind(net,session,event_day:int,site:String,type:String,point:Array,area:Rect2)->void:
	_net=net
	_session=session
	_event=event_day
	_site=site
	_type=type
	_point=point.duplicate()
	size=Vector2(minf(416,area.size.x-16),minf(288,area.size.y-16))
	position=Vector2(area.position.x+8,area.end.y-size.y-8)
	_scroll.scroll_vertical=0
	_note.text=""
	refresh()

func _materials(bill:Dictionary)->String:
	var lines:Array[String]=[]
	var ids:Array=bill.keys()
	ids.sort()
	for item in ids:lines.append("%d %s"%[bill[item],str(item).replace("_"," ")])
	return ", ".join(lines)

func refresh()->void:
	var day:int=_session.construction.current_day()
	_report=Recovery.report(_net,_session,day,_event,_site)
	_quote={}
	_request.disabled=true
	_place.disabled=true
	visible=not _report.is_empty()
	if not visible:return
	_header.text="RECOVERY  ·  Day %d  ·  %s"%[day,_site]
	var rows:Array[String]=["Day %d incident  ·  %s  ·  %d without beds"%[_event,_report.state,_report.counts.unassigned]]
	for row in _report.rows:
		rows.append("%s  ·  %s  %s"%[row.name,row.status,row.bed])
	if not _report.repair.is_empty():
		var bill:Dictionary=_report.repair
		rows.append("Repair  ·  %d hours  ·  %s"%[bill.labor_hours,_materials(bill.materials)])
		if not bill.missing.is_empty():rows.append("Short by "+_materials(bill.missing))
		elif not bill.ok:rows.append(bill.reason)
		elif not _report.can_request:rows.append("Check crew and ledger space.")
	if _report.restored_day>=0:rows.append("Repair paid on day %d. Home %s."%[_report.restored_day,"open" if _report.operational else "closed"])
	_request.disabled=not _report.can_request
	if _report.counts.unassigned>0:
		_quote=Recovery.shelter(_net,_session,day,_event,_site,_type,_point)
		if _quote.is_empty():rows.append("Select a clear site and researched temporary shelter.")
		else:
			rows.append("Temporary shelter  ·  %d beds  ·  %d hours"%[_quote.capacity,_quote.hours])
			rows.append(_materials(_quote.materials))
			if not _quote.missing.is_empty():rows.append("Short by "+_materials(_quote.missing))
			rows.append("Beds enter the town pool after construction.")
			_place.disabled=not _quote.ready
	_details.text="\n".join(rows)

func _act(shelter:bool)->void:
	if not visible or (_place.disabled if shelter else _request.disabled):return
	var result:=Recovery.place(_net,_session,_quote) if shelter else Recovery.repair(_net,_session,_report)
	refresh()
	if not result.get("ok",false):_note.text="Conditions changed. Review again."
	else:_note.text="Shelter planned. Awaiting work." if shelter else "Repair requested. Awaiting work."
