extends Control
const ScreenGeometry=preload("res://game/scripts/physical_screen_geometry.gd")
## Actual checked native terrain-class map, not OriginFall spherical geography.
## Bounded classification receipts only -- no resource stocks, no entity
## discovery, no simulation commands. The scene owns the existing chunk call.
signal focus_requested(cell:Vector2i)
signal closed
const Stream=preload("res://game/scripts/native_chunk_stream.gd")
const Gestures=preload("res://game/scripts/camera_gestures.gd")
const ThemeFactory=preload("res://game/ui/workbench_theme.gd")
const LIMIT=625000
const SIDE=32
const SIDES=[5,9,15]
const MAX_CACHE=320
const UNKNOWN=Color("#29343b")
const NAMES=["Plains","Forest","Hills","Mountains","Rivers","Lakes","Wetlands","Desert","Coast"]
var checked:Dictionary={}
var _source_limit:Dictionary={}
var _lru:Array[Vector2i]=[]
var _pending:Array[Vector2i]=[]
var _failed:Dictionary={}
var world_key:=""
var centre:=Vector2i.ZERO
var extent_index:=1
var _source_day:=-1
var _markers:Array=[]
var _resident_cells:Dictionary={}
var _site_cells:Dictionary={}
var _waiting:=false
var _status:Label
var _zoom_in:Button
var _zoom_out:Button
var _canvas:MapCanvas
var _panel:PanelContainer
var _gesture:=Gestures.new()
var _drag_remainder:=Vector2.ZERO
var _pinch_remainder:=1.0
var queries:=0
var failures:=0

class MapCanvas extends Control:
	var owner_map:Control
	func _draw()->void:
		if is_instance_valid(owner_map):owner_map.draw_map(self)

func configure(parent:Control)->void:
	name="NativeRegionalMap"
	parent.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	theme=ThemeFactory.create(false,1.0)
	_panel=PanelContainer.new();_panel.name="NativeRegionalMapPanel"
	_panel.add_theme_stylebox_override("panel",ThemeFactory.panel_box(12,10))
	add_child(_panel);_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col:=VBoxContainer.new();_panel.add_child(col)
	var header:=HBoxContainer.new();col.add_child(header)
	var title:=Label.new();title.text="NATIVE REGIONAL MAP";title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size",18);header.add_child(title)
	_button(header,"Close",close_map).name="CloseNativeRegionalMap"
	var body:=HBoxContainer.new();body.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(body)
	_canvas=MapCanvas.new();_canvas.name="NativeRegionalMapCanvas";_canvas.owner_map=self
	_canvas.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_canvas.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_canvas.mouse_filter=Control.MOUSE_FILTER_STOP;body.add_child(_canvas)
	_canvas.resized.connect(_canvas.queue_redraw)
	var legend_scroll:=ScrollContainer.new();legend_scroll.custom_minimum_size.x=238
	legend_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	legend_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_child(legend_scroll)
	var side:=VBoxContainer.new();side.custom_minimum_size.x=218;side.size_flags_horizontal=Control.SIZE_EXPAND_FILL;legend_scroll.add_child(side)
	var hint:=Label.new();hint.text="Native planar territory, not the spherical planet. Drag / pinch to explore. Tap a checked tile to focus its centre."
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;side.add_child(hint)
	var legend:=GridContainer.new();legend.columns=2;side.add_child(legend)
	for i in 10:
		var chip:=ColorRect.new();chip.color=UNKNOWN if i==9 else Stream.COLORS[i];chip.custom_minimum_size=Vector2(18,14);legend.add_child(chip)
		var label:=Label.new();label.text="Unchecked" if i==9 else NAMES[i];label.add_theme_font_size_override("font_size",14);legend.add_child(label)
	var marks:=Label.new();marks.text="White dots: visible citizens\nAmber squares: visible sites\nLocal records only; absence is not proof of emptiness. Native time continues at its selected speed."
	marks.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;marks.add_theme_font_size_override("font_size",14);side.add_child(marks)
	var bottom:=HBoxContainer.new();col.add_child(bottom)
	_zoom_in=_button(bottom,"Zoom in",_zoom.bind(-1))
	_zoom_out=_button(bottom,"Zoom out",_zoom.bind(1))
	_status=Label.new();_status.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;bottom.add_child(_status)
	resized.connect(_safe_layout);_safe_layout()
	hide();set_process_input(false)

func _button(parent:Control,text:String,action:Callable)->Button:
	var b:=Button.new();b.text=text;b.custom_minimum_size=Vector2(90,48);b.pressed.connect(action);parent.add_child(b);return b

func _safe_layout()->void:
	if _panel==null:return
	var safe:=ScreenGeometry.safe_edges(self,Vector4(8,8,8,8))
	var left:=safe.x;var top:=safe.y;var right:=safe.z;var bottom:=safe.w
	_panel.offset_left=left;_panel.offset_top=top;_panel.offset_right=-right;_panel.offset_bottom=-bottom

func reset_world()->void:
	if visible:close_map()
	checked.clear();_lru.clear();_pending.clear();_failed.clear();world_key=""
	queries=0;failures=0;_markers.clear();_resident_cells.clear();_site_cells.clear();_waiting=false;_source_day=-1
	centre=Vector2i.ZERO;extent_index=1

func open_map(key:String,cell:Vector2i,tiles:Dictionary)->bool:
	if key.is_empty():return false
	if key!=world_key:reset_world();world_key=key
	if not _source_limit.is_empty():extent_index=_source_extent()
	centre=Vector2i(floori(float(cell.x)/SIDE),floori(float(cell.y)/SIDE))
	# Reuse already checked native terrain nodes (not their stock), avoiding
	# duplicate native calls for the local known area.
	for c in tiles:
		var node:Node=tiles[c]
		if (_source_limit.is_empty() or _source_limit.has(c)) and Stream.valid_chunk(c) and is_instance_valid(node) and node.get_meta("native_chunk") == c and node.get_meta("native_world_key")==key:
			var terrain:=int(node.get_meta("native_terrain",0))
			if terrain>=1 and terrain<=9:_remember(c,terrain)
	_normalize_centre();_plan()
	_gesture.reset(true);_drag_remainder=Vector2.ZERO;_pinch_remainder=1.0
	show();set_process_input(true);_safe_layout();_update()
	return true

func cancel_gestures()->void:
	_gesture.reset(true);_drag_remainder=Vector2.ZERO;_pinch_remainder=1.0

func close_map()->void:
	if not visible:return
	hide();set_process_input(false);_gesture.reset(true);_pending.clear();_drag_remainder=Vector2.ZERO
	closed.emit()

func set_source_limit(mask:Dictionary)->void:
	if mask==_source_limit:return
	# An expanded or restored chart can reuse a world key. Never reuse
	# classification receipts from a previous approval mask.
	checked.clear();_lru.clear();_pending.clear();_failed.clear()
	_source_limit=mask.duplicate()
	if not _source_limit.is_empty():extent_index=_source_extent()
	if visible:
		_normalize_centre()
		_plan()

func _source_extent()->int:
	for c in _source_limit:
		if absi(c.x)>1 or absi(c.y)>1:return 1
	return 0

func side_count()->int:return SIDES[extent_index]
func first_chunk()->Vector2i:return centre-Vector2i.ONE*floori(float(side_count())/2.0)
func _normalize_centre()->void:
	if not _source_limit.is_empty():
		var radius:=extent_index+1
		centre=Vector2i(clampi(centre.x,-radius,radius),clampi(centre.y,-radius,radius));return
	var half:=floori(float(side_count())/2.0)
	centre=Vector2i(clampi(centre.x,-LIMIT+half,LIMIT-1-half),clampi(centre.y,-LIMIT+half,LIMIT-1-half))

func _tile_visible(c:Vector2i)->bool:
	var origin:=first_chunk();var s:=side_count()
	return c.x>=origin.x and c.y>=origin.y and c.x<origin.x+s and c.y<origin.y+s

func _remember(c:Vector2i,terrain:int)->void:
	_lru.erase(c);_lru.append(c)
	checked[c]=terrain
	while checked.size()>MAX_CACHE:
		var remove:=Vector2i.ZERO;var found:=false
		for older in _lru:
			if not _tile_visible(older):remove=older;found=true;break
		if not found:remove=_lru[0] # max visible 225 < 320
		_lru.erase(remove);checked.erase(remove)

func _plan()->void:
	_pending.clear();_failed.clear()
	var origin:=first_chunk();var s:=side_count()
	for y in s:
		for x in s:
			var c:=origin+Vector2i(x,y)
			if not _source_limit.is_empty() and not _source_limit.has(c):continue
			if checked.has(c):
				_lru.erase(c);_lru.append(c)
			else:_pending.append(c)
	_pending.sort_custom(func(a:Vector2i,b:Vector2i)->bool:
		var da:=a.distance_squared_to(centre);var db:=b.distance_squared_to(centre)
		return da<db if da!=db else (a.y<b.y if a.y!=b.y else a.x<b.x))
	_update()

func pan_chunks(delta:Vector2i)->bool:
	# Restrict even direct UI requests to valid native coordinate bounds.
	if absi(delta.x)>LIMIT*2 or absi(delta.y)>LIMIT*2:return false
	var old:=centre
	centre+=delta;_normalize_centre()
	if centre==old:return false
	_plan();return true

func _zoom(delta:int)->void:
	if not _source_limit.is_empty():return
	var next:=clampi(extent_index+delta,0,SIDES.size()-1)
	if next==extent_index:return
	extent_index=next;_normalize_centre();_drag_remainder=Vector2.ZERO;_plan()

func service(session)->int:
	if not visible or session==null or session.world_key!=world_key or session.last_state.is_empty():return 0
	if int(session.last_state.get("pending_days",1))>0:
		if not _waiting:_update(true,false)
		return 0
	if _pending.is_empty():
		if _waiting:_update(false,false)
		return 0
	var c:Vector2i=_pending.pop_front()
	if not Stream.valid_chunk(c) or not _tile_visible(c):return 0
	queries+=1
	var receipt:Dictionary=session.chunk(c.x,c.y)
	if receipt.get("ok",false) and receipt.get("world_key")==world_key and receipt.get("day")==session.last_state.day and receipt.get("x")==c.x and receipt.get("y")==c.y:
		var t:=int(receipt.get("terrain",0))
		if t>=1 and t<=9:
			_remember(c,t);_update();return 1
	failures+=1;_failed[c]=true;_update()
	return 1

# Compare only the public fields used to draw the map. Keep scalar copies
# so an in-place update in a same-day page cannot alias the previous view.
func _unchanged(source:Dictionary,previous:Dictionary)->bool:
	if source.size()!=previous.size():return false
	for id in source:
		if not previous.has(id) or previous[id]!=source[id].get("native_cell"):return false
	return true

func markers(residents:Dictionary,sites:Dictionary,day:int)->void:
	# Copy only actual current completed-day resident/site identities and
	# native cell positions; never extrapolate or search undiscovered sites.
	if residents.size()>100 or sites.size()>50 or day<0:return
	if day==_source_day and _unchanged(residents,_resident_cells) and _unchanged(sites,_site_cells):return
	_resident_cells.clear();_site_cells.clear()
	var grouped:Dictionary={}
	for i in 2:
		var source:Dictionary=residents if i==0 else sites
		var kind:="citizen" if i==0 else "site"
		for id in source:
			var row:Dictionary=source[id]
			if not row.get("native_cell") is Vector2i:continue
			var c:Vector2i=row.native_cell
			if i==0:_resident_cells[id]=c
			else:_site_cells[id]=c
			var key:="%s:%d:%d"%[kind,c.x,c.y]
			if not grouped.has(key):grouped[key]={"kind":kind,"cell":c,"ids":[]}
			grouped[key].ids.append(str(id))
	_markers=grouped.values();_source_day=day;_update(_waiting)

func _map_rect()->Rect2:
	var d:=maxf(1,minf(_canvas.size.x,_canvas.size.y)-10.0)
	return Rect2((_canvas.size-Vector2(d,d))*0.5,Vector2(d,d))

func tile_rect(c:Vector2i)->Rect2:
	var rect:=_map_rect();var d:=rect.size.x/float(side_count())
	return Rect2(rect.position+Vector2(c-first_chunk())*d,Vector2(d,d))

func _pixel_for_cell(c:Vector2i)->Vector2:
	var origin:=first_chunk()*SIDE
	var local:=Vector2(c-origin)+Vector2.ONE*.5
	return _map_rect().position+local*( _map_rect().size.x/float(side_count()*SIDE))

func draw_map(canvas:Control)->void:
	var rect:=_map_rect();canvas.draw_rect(rect,UNKNOWN,true)
	var origin:=first_chunk()
	for y in side_count():
		for x in side_count():
			var c:=origin+Vector2i(x,y);var r:=tile_rect(c)
			var color:Color=Stream.COLORS[checked[c]-1] if checked.has(c) else UNKNOWN
			canvas.draw_rect(r,color,true);canvas.draw_rect(r,Color(0.12,0.17,0.20,0.8),false,1.0)
	for mark in _markers:
		var c:Vector2i=mark.cell
		if not _tile_visible(Vector2i(floori(float(c.x)/SIDE),floori(float(c.y)/SIDE))):continue
		var point:=_pixel_for_cell(c)
		if mark.kind=="site":canvas.draw_rect(Rect2(point-Vector2(5,5),Vector2(10,10)),Color("#ffce73"),false,2.0)
		else:canvas.draw_circle(point,4,Color("#f5f8ff"))
	canvas.draw_rect(rect,Color("#8a9da5"),false,2.0)

func tap_tile(c:Vector2i)->bool:
	if not visible or not _tile_visible(c) or not checked.has(c):return false
	var native_cell:=c*SIDE+Vector2i(16,16)
	close_map();focus_requested.emit(native_cell)
	return true

func _tap(point:Vector2)->void:
	var rect:=_map_rect()
	if not rect.has_point(point):return
	var tile:=Vector2i(floori((point.x-rect.position.x)/rect.size.x*side_count()),floori((point.y-rect.position.y)/rect.size.y*side_count()))
	tap_tile(first_chunk()+tile)

func _input(e:InputEvent)->void:
	if not visible:return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE:
		close_map();get_viewport().set_input_as_handled();return
	_gesture.observe(e)
	if not e is InputEventMouse and not e is InputEventScreenTouch and not e is InputEventScreenDrag and not e is InputEventMagnifyGesture:return
	var global_rect:=_canvas.get_global_rect()
	var inside:=global_rect.has_point(e.position)
	var captured:=false
	if e is InputEventScreenTouch or e is InputEventScreenDrag:captured=_gesture.accepted.has(e.index)
	elif e is InputEventMouse:captured=_gesture.mouse_active
	if not inside and not captured:return
	# Only contacts starting on the actual map rectangle may drive gestures.
	if not captured and not _map_rect().has_point(e.position-global_rect.position):return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if _gesture.raw.is_empty():_zoom(-1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1);get_viewport().set_input_as_handled()
		return
	var action:=_gesture.accept(e)
	if action.is_empty():return
	get_viewport().set_input_as_handled()
	if action.has("tap"):
		_tap(action.tap-global_rect.position);return
	var factor:float=action.get("factor",1.0)
	_pinch_remainder*=factor
	if _pinch_remainder<0.8:_zoom(-1);_pinch_remainder=1.0
	elif _pinch_remainder>1.25:_zoom(1);_pinch_remainder=1.0
	var unit:=_map_rect().size.x/float(side_count())
	_drag_remainder-=Vector2(action.get("pan",Vector2.ZERO))/unit
	var delta:=Vector2i(int(_drag_remainder.x),int(_drag_remainder.y))
	if delta!=Vector2i.ZERO:
		_drag_remainder-=Vector2(delta);pan_chunks(delta)
	if _gesture.raw.is_empty() and not _gesture.mouse_active:_pinch_remainder=1.0;_drag_remainder=Vector2.ZERO

func _update(waiting:bool=false,redraw:bool=true)->void:
	if _canvas==null:return
	_waiting=waiting
	var n:=0
	for c in checked:
		if _tile_visible(c):n+=1
	var caption:="%.1f × %.1f km • 3.2 km/class tile (32 × 100 m) • %d/%d checked\nCentre chunk (%d, %d) • local markers day %s"%[side_count()*3.2,side_count()*3.2,n,side_count()*side_count(),centre.x,centre.y,"—" if _source_day<0 else str(_source_day)]
	if not _source_limit.is_empty():
		# The outer unchecked border is display space, never a query target.
		var span:=(2*(extent_index+1)+1)*Stream.CHUNK_M/1000.0
		caption="%.1f × %.1f km mapped • %d/%d checked • border unqueried\nCentre (%d, %d) • markers day %s"%[span,span,n,_source_limit.size(),centre.x,centre.y,"—" if _source_day<0 else str(_source_day)]
	if waiting:caption+=" • Pending native day: map queries paused"
	elif not _failed.is_empty():caption+=" • Unavailable tiles remain unchecked"
	if _status.text!=caption:_status.text=caption
	_zoom_in.disabled=extent_index==0 or not _source_limit.is_empty();_zoom_out.disabled=extent_index==SIDES.size()-1 or not _source_limit.is_empty()
	if redraw:_canvas.queue_redraw()

func view_snapshot()->Dictionary:
	var visible_classes:Dictionary={}
	for c in checked:
		if _tile_visible(c):visible_classes[c]=checked[c]
	var markers_view:Array=[]
	for r in _markers:
		if _tile_visible(Vector2i(floori(float(r.cell.x)/SIDE),floori(float(r.cell.y)/SIDE))):
			var row:Dictionary=r.duplicate(true);row.pixel=_pixel_for_cell(r.cell);markers_view.append(row)
	return {"visible":visible,"centre":centre,"side":side_count(),"checked":visible_classes,"cache":checked.size(),"pending":_pending.size(),"queries":queries,"failures":failures,"markers":markers_view,"marker_day":_source_day}
