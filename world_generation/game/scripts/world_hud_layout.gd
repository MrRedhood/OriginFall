extends RefCounted
## Scene layout only. No world, input gestures, clock or gameplay command ownership.
const MARGIN:=12.0
const GAP:=6.0
const TOUCH_HEIGHT:=42.0
var _root:Control
var _headline:Label
var _life:Label
var _work:Label
var _commands:Array=[]
var _actions:Array=[]
var _menu:Button
var _clock:HBoxContainer
var _clock_text:Label
var _map:TextureRect
var _cards:Dictionary={}
var _pending:=false
var _details:AcceptDialog
var _detail_text:RichTextLabel
var _status_button:Button
var hud_bottom:=0.0
const FrameObservation=preload("res://game/scripts/frame_observation.gd")
var frame_observation=FrameObservation.new()
var _benchmark_provider:Callable
var _start_observation_button:Button
var _copy_observation_button:Button

func configure(root:Control,headline:Label,life:Label,work:Label,commands:Array,actions:Array,menu:Button,clock:HBoxContainer,map:TextureRect,clock_text:Label)->void:
	_root=root;_headline=headline;_life=life;_work=work;_commands=commands;_actions=actions.duplicate();_menu=menu;_clock=clock;_map=map;_clock_text=clock_text
	for label in [headline,life,work]:
		# Fixed line budget prevents text changes moving live touch targets.
		label.clip_text=true
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label.max_lines_visible=2
		label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_clock_text.clip_text=true
	_clock_text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	_clock_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_clock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_status_button=Button.new();_status_button.text="Status";_status_button.custom_minimum_size=Vector2(70,TOUCH_HEIGHT);root.add_child(_status_button);_actions.append(_status_button)
	_status_button.pressed.connect(_open_details)
	_details=AcceptDialog.new();_details.title="World status";_details.get_ok_button().text="Close";root.add_child(_details)
	_detail_text=RichTextLabel.new();_detail_text.bbcode_enabled=false;_detail_text.scroll_active=true;_detail_text.selection_enabled=true;_detail_text.custom_minimum_size=Vector2(300,200);_details.add_child(_detail_text)
	root.resized.connect(_queue_layout)
	_queue_layout()

func configure_observation(provider:Callable)->void:
	_benchmark_provider=provider
	_start_observation_button=_details.add_button("Start 15s test",true,"frame_start")
	_copy_observation_button=_details.add_button("Copy report",true,"frame_copy")
	_details.custom_action.connect(_observation_action)

func _observation_action(action:String)->void:
	if not _benchmark_provider.is_valid():return
	if action=="frame_start":
		var view:Variant=_benchmark_provider.call()
		if view is Dictionary and frame_observation.begin(Time.get_ticks_usec(),view):
			_details.hide()
		else:
			_detail_text.text+="\n\nWorld is still preparing or a test is already running."
	elif action=="frame_copy" and not frame_observation.report.is_empty():
		DisplayServer.clipboard_set(JSON.stringify(frame_observation.report,"  "))
		_detail_text.text+="\nReport copied locally. Paste it into your message when ready."

func observe_frame()->void:
	if not frame_observation.running:return
	var now:=Time.get_ticks_usec()
	if frame_observation.sample(now):
		var view:Variant=_benchmark_provider.call() if _benchmark_provider.is_valid() else {}
		frame_observation.finish(now,view if view is Dictionary else {},FrameObservation.platform_observation())
		if _details.visible:_set_detail_text()

func interrupt_observation()->void:
	frame_observation.interrupt()

func register_card(card:Control,width:float)->void:
	if card==null:return
	_cards[card]=width
	# Existing early-added panel could be covered by subsequent sibling HUD.
	# Draw and input order now agree; cards use opaque existing theme.
	_root.move_child(card,-1)
	card.visibility_changed.connect(_queue_layout)
	card.minimum_size_changed.connect(_queue_layout)
	_queue_layout()

func _set_detail_text()->void:
	_detail_text.text=_headline.text+"\n\n"+_life.text+"\n\n"+_work.text+"\n\n"+_clock_text.text
	if _benchmark_provider.is_valid():
		_detail_text.text+="\n\nFrame observation (local only)\n"+frame_observation.readable()
		_start_observation_button.disabled=frame_observation.running
		_copy_observation_button.disabled=frame_observation.report.is_empty()

func _open_details()->void:
	if not is_instance_valid(_root):return
	_set_detail_text()
	_details.popup_centered(Vector2i(int(minf(650.0,_root.size.x-36.0)),int(minf(420.0,_root.size.y-36.0))))

func close_details_if_open()->bool:
	if is_instance_valid(_details) and _details.visible:
		_details.hide()
		return true
	return false

func _queue_layout()->void:
	if _pending:return
	_pending=true
	_layout.call_deferred()

func _fit_label(label:Label,x:float,y:float,width:float,height:float)->void:
	label.position=Vector2(x,y)
	label.size=Vector2(maxf(1.0,width),height)

func _buttons(values:Array,y:float,width:float)->Vector2:
	var x:=MARGIN
	var bottom:=y+TOUCH_HEIGHT
	for button in values:
		if button==null or not button.visible:continue
		var wanted:Vector2=button.get_combined_minimum_size()
		var w:=minf(width,maxf(70.0,wanted.x))
		var h:=maxf(TOUCH_HEIGHT,wanted.y)
		if x>MARGIN and x+w>MARGIN+width:
			y=bottom+GAP;x=MARGIN
		button.position=Vector2(x,y)
		button.size=Vector2(w,h)
		bottom=maxf(bottom,y+h)
		x+=w+GAP
	return Vector2(x,bottom)

func _layout()->void:
	_pending=false
	if not is_instance_valid(_root) or not _root.is_inside_tree():return
	var size:=_root.size
	var width:=maxf(1.0,size.x-MARGIN*2.0)
	var headline_width:=width
	if is_instance_valid(_menu) and _menu.visible:
		var w:=maxf(62.0,_menu.get_combined_minimum_size().x)
		_menu.position=Vector2(size.x-MARGIN-w,8.0)
		_menu.size=Vector2(w,TOUCH_HEIGHT)
		headline_width-=w+GAP
	_fit_label(_headline,MARGIN,8.0,headline_width,46.0)
	var main:=_buttons(_commands,60.0,width)
	_fit_label(_life,MARGIN,main.y+4.0,width,44.0)
	var action_y:=main.y+50.0
	var action:=_buttons(_actions,action_y,width)
	# A status text gets a reasonable two-line region beside the last row, or
	# moves to its own row when width cannot fit useful words.
	var room:=size.x-MARGIN-action.x
	if room>=170.0:
		_fit_label(_work,action.x,action.y-TOUCH_HEIGHT,room,TOUCH_HEIGHT)
		hud_bottom=action.y
	else:
		_fit_label(_work,MARGIN,action.y+4.0,width,42.0)
		hud_bottom=action.y+46.0
	var clock_height:=maxf(TOUCH_HEIGHT,_clock.get_combined_minimum_size().y)
	_clock.position=Vector2(MARGIN,size.y-clock_height-10.0)
	var clock_width:=minf(455.0,width)
	var leftmost:=size.x
	for card in _cards:
		if not is_instance_valid(card):continue
		var card_width:=minf(float(_cards[card]),size.x-MARGIN*2.0)
		var minimum:Vector2=card.get_combined_minimum_size()
		card_width=maxf(card_width,minimum.x)
		# Prefer dedicated space below HUD. For shallow landscape, move the
		# opaque card in front of HUD only as much as needed to fit its controls.
		# Keep the left Build & craft toggle uncovered at supported widths.
		var min_height:=maxf(242.0,minimum.y)
		var top:=maxf(8.0,minf(hud_bottom+8.0,size.y-MARGIN-min_height))
		card.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		card.offset_left=-card_width-MARGIN;card.offset_right=-MARGIN
		card.offset_top=top;card.offset_bottom=-MARGIN
		if card.visible:leftmost=minf(leftmost,size.x-MARGIN-card_width)
	_clock.size=Vector2(maxf(_clock.get_combined_minimum_size().x,minf(clock_width,leftmost-MARGIN-GAP)),clock_height)
	var map_width:=minf(490.0,maxf(1.0,leftmost-MARGIN*2.0))
	var map_height:=minf(map_width*0.5,maxf(1.0,_clock.position.y-hud_bottom-14.0))
	map_width=minf(map_width,map_height*2.0)
	_map.position=Vector2(MARGIN,hud_bottom+8.0);_map.size=Vector2(map_width,map_height)
