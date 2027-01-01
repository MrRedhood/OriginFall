extends PanelContainer
## Proposed host binds one incident day. Never advance time from UI frames.
signal recovery_requested(event_day:int,home:String)
var _net
var _safety
var _careers
var _day:int
var _selected:=""
var _closed:=false
var _choices:=OptionButton.new()
var _description:=Label.new()
var _send:=Button.new()
var _observe:=Button.new()
var _result:=Label.new()

func _ready()->void:
	grow_vertical=Control.GROW_DIRECTION_BEGIN
	var box:=StyleBoxFlat.new()
	box.bg_color=Color("#421f2a")
	box.border_color=Color("#ce9875")
	box.set_border_width_all(1)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(10)
	add_theme_stylebox_override("panel",box)
	var stack:=VBoxContainer.new()
	add_child(stack)
	stack.add_theme_constant_override("separation",6)
	for node in [_description,_choices,_result]:
		stack.add_child(node)
		node.add_theme_font_size_override("font_size",14)
	for label in [_description,_result]:
		label.size.x=352
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_color_override("font_color",Color("#fff3d1"))
	var actions:=HBoxContainer.new()
	stack.add_child(actions)
	for button in [_send,_observe]:
		actions.add_child(button)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size",14)
	for control in [_send,_observe,_choices]:
		control.custom_minimum_size.y=48
	_choices.fit_to_longest_item=false
	_choices.item_selected.connect(_choose)
	_send.pressed.connect(_act)
	_observe.pressed.connect(_stand_down)
	visible=false

func bind(net,day:int,safety,careers)->void:
	_net=net
	_day=day
	_safety=safety
	_careers=careers
	_selected=""
	_closed=false
	_result.text=""
	_choices.show()
	_send.show()
	_observe.text="Observe"
	_refresh()

func _choose(index:int)->void:
	if _closed or index<0 or index>=_choices.item_count or not _net.travel().is_empty():return
	_selected=str(_choices.get_item_metadata(index))
	_result.text=""
	_refresh()

func _refresh()->void:
	if _closed:return
	var queue:Array=_net.fire_queue(_day)
	visible=not queue.is_empty()
	if not visible:return
	var trip:Dictionary=_net.travel()
	if not trip.is_empty():_selected=trip.target
	_choices.clear()
	var chosen:=0
	for row in queue:
		var i:=_choices.item_count
		_choices.add_item("%s · %d residents at risk"%[row.id,row.at_risk])
		_choices.set_item_metadata(i,row.id)
		if row.id==_selected:chosen=i
	_choices.select(chosen)
	_selected=_choices.get_item_metadata(chosen)
	_choices.disabled=not trip.is_empty()
	_description.text="FIRES  ·  Day %d  ·  %d sites  ·  One watch team"%[_day,queue.size()]
	if queue[0].deferred>0:_description.text+=" · %d deferred"%queue[0].deferred
	_observe.text="Observe" if trip.is_empty() else "Stand down"
	_send.text="Send watch"
	_send.disabled=false
	if trip.is_empty():
		if _result.text.is_empty():_result.text="Response costs 3 rainwater on arrival. Other fires still cause damage."
	else:
		var who:String=_net._people.career_identity(trip.worker).get("display_name",trip.worker)
		_result.text="%s · %d/%d seconds · %d road segments"%[who,trip.elapsed,trip.eta,trip.roads.size()]
		_send.disabled=trip.elapsed<trip.eta
		_send.text="On the way" if _send.disabled else "Use 3 water"

func _act()->void:
	if _send.disabled:return
	if _closed:
		if _choices.visible and _choices.selected>=0:
			recovery_requested.emit(_day,str(_choices.get_item_metadata(_choices.selected)))
		return
	if _net.travel().is_empty():
		if _net.dispatch(_day,_selected,_safety,_careers).is_empty():
			_result.text="Unavailable. Check the road, watch staff and water reserve."
		_refresh()
	else:
		_finish("bucket_watch",_selected)

func _stand_down()->void:
	if _closed:hide();return
	_finish("observe","")

func _finish(choice:String,target:String)->void:
	var record:Dictionary=_net.settle(_day,choice,target,_safety,_careers)
	if record.is_empty():
		_refresh()
		_result.text="Response blocked. Check road access, staff and drinking water."
		return
	_closed=true
	_choices.hide()
	_send.hide()
	_observe.text="Close"
	if not record.displaced.is_empty() and not recovery_requested.get_connections().is_empty():
		var groups:Dictionary={}
		for id in record.displaced.values():groups[id]=int(groups.get(id,0))+1
		var homes:Array=groups.keys()
		homes.sort()
		_choices.clear()
		for id in homes:
			_choices.add_item("%s · %d displaced"%[id,groups[id]])
			_choices.set_item_metadata(_choices.item_count-1,id)
		_choices.disabled=false
		_choices.show()
		_send.text="Review housing"
		_send.disabled=false
		_send.show()
	_description.text="Day %d · %d sites damaged · %d residents displaced"%[_day,record.sites.size(),record.displaced.size()]
	_result.text="%d rainwater used · %d without a replacement bed"%[0 if record.receipt.is_empty() else 3,record.bed_plan.values().count("")]

func advance(seconds:int)->void:
	if _closed or seconds<=0:return
	var trip:Dictionary=_net.travel()
	if trip.is_empty() or trip.elapsed>=trip.eta:return
	if _net.advance_response(_day,mini(seconds,trip.eta-trip.elapsed),_safety,_careers).is_empty():
		_result.text="Trip interrupted. Review the route."
	_refresh()

func layout(area:Rect2)->void:
	for label in [_description,_result]:label.size.x=minf(372,area.size.x-16)-20
	size=Vector2(minf(372,area.size.x-16),maxf(202,get_combined_minimum_size().y))
	position=Vector2(area.position.x+8,area.end.y-size.y-8)
