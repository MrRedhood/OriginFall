extends TextureRect
## Bounded visual navigation of the existing equal-area atlas. A map point
## is a proposed camera viewpoint, not a discovered location/resource.
signal point_requested(latitude:float,longitude:float)
signal browser_visibility_requested(visible:bool)
signal close_requested
const VirtualCoordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
var is_virtual_world:=false
var virtual_side_m:int=VirtualCoordinates.SIDE_M
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const MIN_ZOOM:=1.0
const MAX_ZOOM:=8.0
const MAX_FINGERS:=2
const TAP_SLOP_PX:=9.0
var center_uv:=Vector2(.5,.5)
var overview_zoom:=1.0
var expanded:=false
var camera_uv:=Vector2(.5,.5)
var _shader:ShaderMaterial
var _marker:Control
var toolbar:HBoxContainer
var zoom_in:Button
var zoom_out:Button
var expand_button:Button
var here_button:Button
var scale_label:Label
var close_button:Button
var _backdrop:ColorRect
var _gated_viewport:WeakRef
var _prior_disable_3d:=false
var _physical_scale:=1.0
var _mouse_down:=false
var _mouse_dragged:=false
var _mouse_start:=Vector2.ZERO
var _mouse_last:=Vector2.ZERO
var _contacts:Dictionary={}
var _raw_contacts:Dictionary={}
var _tap_finger:=-1
var _tap_start:=Vector2.ZERO
var _touch_dragged:=false
var accepted_points:=0

func _ready()->void:
	name="PlanetOverviewMap"
	mouse_filter=Control.MOUSE_FILTER_STOP
	clip_contents=true
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_shader=ShaderMaterial.new();_shader.shader=preload("res://game/scripts/planet_overview_map.gdshader");material=_shader
	_marker=Control.new();_marker.mouse_filter=Control.MOUSE_FILTER_IGNORE;_marker.name="CurrentViewpoint";add_child(_marker)
	_marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_marker.draw.connect(_draw_current_view)
	resized.connect(func():_marker.queue_redraw())
	visibility_changed.connect(_visibility_changed)
	_apply_view()
	set_process(false)

func configure_toolbar(parent:Control)->void:
	_backdrop=ColorRect.new();_backdrop.name="PlanetMapBackdrop";_backdrop.color=Color("#122324");_backdrop.mouse_filter=Control.MOUSE_FILTER_STOP;parent.add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);_backdrop.hide()
	toolbar=HBoxContainer.new();toolbar.name="PlanetOverviewToolbar";toolbar.add_theme_constant_override("separation",4);parent.add_child(toolbar)
	toolbar.mouse_filter=Control.MOUSE_FILTER_STOP
	zoom_out=_button("−","Zoom out atlas",func():zoom_at(1.0/1.6,size*.5))
	zoom_in=_button("+","Zoom in atlas",func():zoom_at(1.6,size*.5))
	here_button=_button("Here","Center current map viewpoint",func():center_uv=camera_uv;_clamp_view();_apply_view())
	expand_button=_button("Expand","Expand map or return to named features",_toggle_expanded)
	close_button=_button("Close","Return to the world viewpoint",func():close_requested.emit());close_button.hide()
	scale_label=Label.new();scale_label.clip_text=true;scale_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	scale_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scale_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	scale_label.tooltip_text="Map magnification of existing source atlas, not higher-resolution terrain."
	toolbar.add_child(scale_label)
	_visibility_changed();_apply_view()

func _button(caption:String,tip:String,action:Callable)->Button:
	var b:=Button.new();b.text=caption;b.tooltip_text=tip;b.custom_minimum_size=Vector2(48,48)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;toolbar.add_child(b);b.pressed.connect(action);return b

# Layout takes only the available left-side / expanded whole-map rectangle,
# never pushes or overlaps the world toolbar or named feature drawer.
func set_virtual_world(enabled:bool,side_m:int=VirtualCoordinates.SIDE_M)->void:
	is_virtual_world=enabled
	virtual_side_m=side_m
	if is_instance_valid(_backdrop):_backdrop.color=Color("#a1c3d1") if enabled else Color("#122324")
	if _shader!=null:_shader.set_shader_parameter("wrap_x",not enabled)
	if is_instance_valid(expand_button):
		expand_button.tooltip_text="Expand virtual world overview" if enabled else "Expand map or return to named features"

func layout_overview(area:Rect2,touch:float,font:int)->void:
	var gap:=6.0
	_physical_scale=maxf(.15,Geometry.screen_from_local(self).y.length())
	var available_h:=maxf(1.0,area.size.y-touch-gap)
	var aspect:=1.0 if is_virtual_world else 2.0
	var w:=minf(area.size.x,available_h*aspect)
	w=maxf(1.0,w)
	var h:=w/aspect
	var x:=area.position.x+(area.size.x-w)*.5 if expanded else area.position.x
	position=Vector2(x,area.position.y);size=Vector2(w,h)
	if not is_instance_valid(toolbar):return
	for b in [zoom_out,zoom_in,here_button,expand_button,close_button]:
		b.custom_minimum_size=Vector2(touch,touch);b.add_theme_font_size_override("font_size",font)
	scale_label.add_theme_font_size_override("font_size",font)
	var available:=maxf(1.0,area.size.x)
	# On a very narrow split map retain one full-size Expand control;
	# the actual map still supports pinch and drag. Expanded mode provides
	# ordinary button zoom and center navigation.
	close_button.visible=expanded
	var zoom_width:=zoom_out.get_combined_minimum_size().x+zoom_in.get_combined_minimum_size().x+expand_button.get_combined_minimum_size().x+8.0
	if expanded:zoom_width+=close_button.get_combined_minimum_size().x+4.0
	var show_zoom:=available>=zoom_width
	zoom_out.visible=show_zoom;zoom_in.visible=show_zoom
	here_button.visible=show_zoom and available>=zoom_width+here_button.get_combined_minimum_size().x+4.0
	scale_label.visible=here_button.visible and available>=zoom_width+here_button.get_combined_minimum_size().x+100.0
	toolbar.position=Vector2(area.position.x,area.position.y+h+gap)
	toolbar.size=Vector2(available,touch)
	toolbar.visible=visible

func set_world_view(latitude:float,longitude:float)->void:
	if is_virtual_world:
		var xy:=VirtualCoordinates.from_geo(latitude,longitude,virtual_side_m)
		camera_uv=Vector2(xy[0]/virtual_side_m,xy[1]/virtual_side_m)
	else:camera_uv=uv_for(latitude,longitude)
	center_uv=Vector2(.5,.5);overview_zoom=1.0;expanded=false
	_restore_hidden_world()
	cancel_contacts();_apply_view()
	if is_instance_valid(expand_button):expand_button.text="Expand"

func _visibility_changed()->void:
	if not visible:
		_restore_hidden_world()
		cancel_contacts()
		if is_instance_valid(_backdrop):_backdrop.hide()
	if is_instance_valid(toolbar):toolbar.visible=visible

func _toggle_expanded()->void:
	expanded=not expanded
	cancel_contacts()
	expand_button.text=("Overview" if is_virtual_world else "Features") if expanded else "Expand"
	# Full-map mode is a modal presentation of the same texture. Block
	# underlying HUD input with one plain opaque canvas rectangle.
	if expanded:
		var root:=get_parent()
		root.move_child(_backdrop,-1);root.move_child(self,-1);root.move_child(toolbar,-1)
		_backdrop.show();_gate_hidden_world()
	else:
		_restore_hidden_world();_backdrop.hide()
	browser_visibility_requested.emit(not expanded)

func reset_browser()->void:
	_restore_hidden_world()
	expanded=false
	if is_instance_valid(_backdrop):_backdrop.hide()
	if is_instance_valid(expand_button):expand_button.text="Expand"

## Only the fully opaque expanded atlas covers the entire viewport.
## Disable invisible 3D draw preparation/rasterization, never the scene,
## terrain stream, animation state, clock, or owner simulation. The split
## atlas still shows actual 3D terrain and must not use this gate.
func _gate_hidden_world()->void:
	if _gated_viewport!=null or not expanded or not is_visible_in_tree() or not is_instance_valid(_backdrop) or not _backdrop.is_visible_in_tree():return
	var viewport:=get_viewport()
	if not is_instance_valid(viewport):return
	_prior_disable_3d=viewport.disable_3d
	_gated_viewport=weakref(viewport)
	viewport.disable_3d=true

func _restore_hidden_world()->void:
	if _gated_viewport==null:return
	var viewport:Viewport=_gated_viewport.get_ref()
	_gated_viewport=null
	if is_instance_valid(viewport):viewport.disable_3d=_prior_disable_3d

func _exit_tree()->void:
	_restore_hidden_world()

static func uv_for(latitude:float,longitude:float)->Vector2:
	# The actual atlas rows are sin(latitude)-equal-area, not linear latitude.
	return Vector2(fposmod(longitude+PI,TAU)/TAU,(1.0-sin(clampf(latitude,-PI*.5,PI*.5)))*.5)

static func point_for(uv:Vector2)->Array[float]:
	return [asin(clampf(1.0-2.0*uv.y,-1.0,1.0)),fposmod(uv.x,1.0)*TAU-PI]

func atlas_uv(local:Vector2)->Vector2:
	var p:=center_uv+(local/size-Vector2(.5,.5))/overview_zoom
	return Vector2(clampf(p.x,0,1) if is_virtual_world else fposmod(p.x,1.0),clampf(p.y,0,1))

func local_for_uv(uv:Vector2)->Vector2:
	var dx:=uv.x-center_uv.x if is_virtual_world else fposmod(uv.x-center_uv.x+.5,1.0)-.5
	return (Vector2(dx,uv.y-center_uv.y)*overview_zoom+Vector2(.5,.5))*size

func _clamp_view()->void:
	var half:=.5/overview_zoom
	center_uv=Vector2(clampf(center_uv.x,half,1.0-half) if is_virtual_world else fposmod(center_uv.x,1.0),clampf(center_uv.y,half,1.0-half))

func _apply_view()->void:
	if _shader!=null:
		_shader.set_shader_parameter("atlas_center",center_uv)
		_shader.set_shader_parameter("atlas_zoom",overview_zoom)
	if is_instance_valid(_marker):_marker.queue_redraw()
	if is_instance_valid(zoom_out):
		zoom_out.disabled=overview_zoom<=MIN_ZOOM+.00001
		zoom_in.disabled=overview_zoom>=MAX_ZOOM-.00001
		scale_label.text="%.1f× map"%overview_zoom

func pan_by(delta:Vector2)->void:
	if not delta.is_finite() or size.x<=0 or size.y<=0:return
	center_uv-=delta.clamp(-size*4.0,size*4.0)/size/overview_zoom
	_clamp_view();_apply_view()

func zoom_at(factor:float,local:Vector2,other_local:Vector2=Vector2.INF)->void:
	if not is_finite(factor) or factor<=0 or not local.is_finite() or size.x<=0 or size.y<=0:return
	var original:=atlas_uv(local)
	var target:=local if not other_local.is_finite() else other_local
	overview_zoom=clampf(overview_zoom*factor,MIN_ZOOM,MAX_ZOOM)
	center_uv=original-(target/size-Vector2(.5,.5))/overview_zoom
	_clamp_view();_apply_view()

func _draw_current_view()->void:
	var p:=local_for_uv(camera_uv)
	if not Rect2(Vector2.ZERO,size).has_point(p):return
	var r:=maxf(6.0,5.0/_physical_scale)
	var thickness:=maxf(1.5,1.5/_physical_scale)
	_marker.draw_circle(p,r+thickness,Color("#172322"),true)
	_marker.draw_arc(p,r,0,TAU,24,Color("#f8df84"),thickness,true)
	_marker.draw_circle(p,thickness,Color("#ffffff"),true)

func _emit_point(local:Vector2)->void:
	if not local.is_finite() or not Rect2(Vector2.ZERO,size).has_point(local):return
	var uv:=atlas_uv(local)
	var geo:Array[float]
	if is_virtual_world:
		var xy:=VirtualCoordinates.bound_meters(uv.x*virtual_side_m,uv.y*virtual_side_m,virtual_side_m)
		geo=VirtualCoordinates.to_geo(xy[0],xy[1],virtual_side_m)
	else:geo=point_for(uv)
	accepted_points+=1
	point_requested.emit(geo[0],geo[1])

func _slop()->float:return TAP_SLOP_PX/_physical_scale

# The world calls this before GUI dispatch, so a second finger on another
# control cancels map tap intent and a consumed release cannot strand a drag.
func observe_raw(e:InputEvent)->void:
	if not visible or e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventScreenTouch:
		if e.index<0 or e.index>=32:cancel_contacts();return
		if e.pressed and not e.canceled:
			_raw_contacts[e.index]=true
			if _raw_contacts.size()>1:_tap_finger=-1;_touch_dragged=true
		else:
			_raw_contacts.erase(e.index)
			if e.canceled:_tap_finger=-1
		if not _contacts.is_empty():set_process(true)

func _process(_delta:float)->void:
	for id in _contacts.keys():
		if not _raw_contacts.has(id):_contacts.erase(id);_tap_finger=-1
	if _contacts.is_empty():set_process(false)

func cancel_contacts()->void:
	_mouse_down=false;_mouse_dragged=false
	_contacts.clear();_raw_contacts.clear()
	_tap_finger=-1;_touch_dragged=false
	set_process(false)

func _gui_input(e:InputEvent)->void:
	if e.device==InputEvent.DEVICE_ID_EMULATION:return
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed:
			zoom_at(1.3 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.3,e.position);accept_event();return
		if e.button_index!=MOUSE_BUTTON_LEFT:return
		if e.pressed:
			_mouse_down=true;_mouse_dragged=false;_mouse_start=e.position;_mouse_last=e.position
		elif _mouse_down:
			var tap:=not _mouse_dragged and _mouse_start.distance_to(e.position)<_slop()
			_mouse_down=false
			if tap:_emit_point(e.position)
		accept_event()
	elif e is InputEventMouseMotion and _mouse_down:
		if not _mouse_dragged and _mouse_start.distance_to(e.position)>=_slop():
			_mouse_dragged=true;pan_by(e.position-_mouse_start)
		elif _mouse_dragged:pan_by(e.position-_mouse_last)
		_mouse_last=e.position;accept_event()
	elif e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			if _contacts.size()>=MAX_FINGERS or _contacts.has(e.index):_tap_finger=-1;_touch_dragged=true;accept_event();return
			_contacts[e.index]=e.position
			if _contacts.size()==1 and _raw_contacts.size()==1:
				_tap_finger=e.index;_tap_start=e.position;_touch_dragged=false
			else:_tap_finger=-1;_touch_dragged=true
			set_process(true)
		elif _contacts.has(e.index):
			var tap:bool=not e.canceled and _tap_finger==e.index and not _touch_dragged and _raw_contacts.is_empty() and _tap_start.distance_to(e.position)<_slop()
			_contacts.erase(e.index);_tap_finger=-1
			if tap:_emit_point(e.position)
		accept_event()
	elif e is InputEventScreenDrag and _contacts.has(e.index):
		var old:Vector2=_contacts[e.index]
		_contacts[e.index]=e.position
		if not e.position.is_finite() or _contacts.size()!=_raw_contacts.size():
			_tap_finger=-1;_touch_dragged=true;accept_event();return
		if _contacts.size()==1:
			if not _touch_dragged and _tap_start.distance_to(e.position)>=_slop():
				_touch_dragged=true;_tap_finger=-1;pan_by(e.position-_tap_start)
			elif _touch_dragged:pan_by(e.position-old)
		elif _contacts.size()==2:
			_tap_finger=-1;_touch_dragged=true
			var other:=Vector2.ZERO
			for id in _contacts:
				if id!=e.index:other=_contacts[id];break
			var before:=old.distance_to(other);var after:float=e.position.distance_to(other)
			if before>=4 and after>=4:zoom_at(clampf(after/before,.2,5.0),(old+other)*.5,(e.position+other)*.5)
		accept_event()
	elif e is InputEventMagnifyGesture:
		zoom_at(e.factor,e.position);accept_event()
	elif e is InputEventPanGesture:
		pan_by(e.delta*24.0);accept_event()
