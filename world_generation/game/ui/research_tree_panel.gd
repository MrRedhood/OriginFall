extends HBoxContainer
## Read-only, bounded, scrollable forest of canonical technology families.
## A family has one exact predecessor (the owner's `prior` field). We keep
## the current query window, show explicit context nodes for predecessors
## outside that window, and never infer a dependency from names or era.
## IDs are metadata only. Tapping a node selects; the HUD retains purchase
## authorization and its release-safe action tickets.

signal item_selected(index:int)
signal context_selected(id:String)
signal category_selected(category:String)

const ThemeFactory=preload("res://game/ui/workbench_theme.gd")
const Art=preload("res://game/ui/colony_art.gd")
const INK:=Color("#254647")
const BORDER:=Color("#94b4a7")
const SEA:=Color("#285b57")
const PARCHMENT:=Color("#f8f7e8")
const MAX_ROWS:=200
const MAX_VISIBLE_ART:=12
const LEFT:=14.0
const TOP:=14.0
var _touch:=64.0
var _font:=18
var _small:=15
var _compact:=false
var _node_size:=Vector2(148,106)
var _gap:=Vector2(26,42)

class LinkCanvas extends Control:
	var links:Array=[]
	var node_bounds:Dictionary={}
	func _draw()->void:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#f8f7e8"))
		# Restrained cross-lines, not a decorative dependency graph.
		for edge in links:
			var a:Rect2=node_bounds[edge.parent]
			var b:Rect2=node_bounds[edge.child]
			var start:=Vector2(a.get_center().x,a.end.y)
			var finish:=Vector2(b.get_center().x,b.position.y)
			var middle:float=(start.y+finish.y)*.5
			var color:Color=edge.color
			var points:=PackedVector2Array([start,Vector2(start.x,middle),Vector2(finish.x,middle),finish])
			draw_polyline(points,color,2.5,true)
			draw_colored_polygon(PackedVector2Array([finish,finish+Vector2(-4,-8),finish+Vector2(4,-8)]),color)

var _sidebar:VBoxContainer
var _category_scroll:ScrollContainer
var _category_buttons:VBoxContainer
var _graph_scroll:ScrollContainer
var _canvas:LinkCanvas
var _category_picker:OptionButton
var _category_values:Array=[]
var _category_key:=""
var _selected_category:="All"
var _projection:Array=[]
var _projection_signature:=""
var _selected_index:=-1
var _buttons:Dictionary={}
var _entry:Dictionary={}
var _positions:Dictionary={}
var _edges:Array=[]
var _context_ids:Array=[]
var _art_slots:Dictionary={}
var _active_art:Dictionary={}
var _art_misses:Dictionary={}
var _art_pending:=false
var item_count:int:
	get:return _projection.size()

func _init()->void:
	add_theme_constant_override("separation",5)
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	custom_minimum_size=Vector2(200,90)
	_sidebar=VBoxContainer.new();_sidebar.name="TechnologyCategories"
	_sidebar.custom_minimum_size.x=112;_sidebar.add_theme_constant_override("separation",3)
	add_child(_sidebar)
	_category_scroll=ScrollContainer.new();_category_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_category_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	_category_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;_category_scroll.scroll_deadzone=10
	_category_scroll.add_theme_stylebox_override("panel",ThemeFactory.box(Color("#e6e9d8"),BORDER,8,4,4))
	_sidebar.add_child(_category_scroll)
	_category_buttons=VBoxContainer.new();_category_buttons.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_category_buttons.add_theme_constant_override("separation",3);_category_scroll.add_child(_category_buttons)
	_graph_scroll=ScrollContainer.new();_graph_scroll.name="TechnologyTreeScroll"
	_graph_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	_graph_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	_graph_scroll.scroll_deadzone=10
	_graph_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_graph_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_graph_scroll.custom_minimum_size=Vector2(92,84)
	_graph_scroll.add_theme_stylebox_override("panel",ThemeFactory.box(PARCHMENT,BORDER,8,4,4))
	add_child(_graph_scroll)
	_canvas=LinkCanvas.new();_canvas.name="TechnologyGraph";_canvas.mouse_filter=Control.MOUSE_FILTER_PASS
	_graph_scroll.add_child(_canvas)
	_graph_scroll.get_h_scroll_bar().value_changed.connect(func(_value):_queue_art_refresh())
	_graph_scroll.get_v_scroll_bar().value_changed.connect(func(_value):_queue_art_refresh())
	_graph_scroll.resized.connect(_queue_art_refresh)
	visibility_changed.connect(_queue_art_refresh)

func put_category_picker(picker:OptionButton)->void:
	_category_picker=picker
	if picker.get_parent()!=null:picker.reparent(_sidebar,false)
	else:_sidebar.add_child(picker)
	_sidebar.move_child(picker,0)

func set_density(touch:float,font:int,small:int,compact:bool=false)->void:
	if is_equal_approx(_touch,touch) and _font==font and _small==small and _compact==compact:return
	_touch=touch;_font=font;_small=small;_compact=compact
	_sidebar.custom_minimum_size.x=maxf(112.0,_touch*1.72)
	_node_size=Vector2(maxf(142.0,_touch*2.15),maxf(104.0,_touch*1.58))
	_gap=Vector2(maxf(26.0,_touch*.40),maxf(32.0,_touch*.56))
	if _compact:
		# A full graph viewport makes room for recognisable original art
		# without shrinking the real touch target or clipping two name lines.
		_node_size=Vector2(maxf(142.0,_touch*2.22),maxf(104.0,_touch*1.84))
		_gap=Vector2(maxf(20.0,_touch*.30),maxf(26.0,_touch*.40))
	_category_key=""
	set_categories(_category_values,_selected_category)
	_rebuild_graph()

func set_categories(categories:Array,selected:String)->void:
	var key:=JSON.stringify([categories,selected])
	if key==_category_key:return
	_category_key=key;_category_values=categories.duplicate();_selected_category=selected
	for child in _category_buttons.get_children():_category_buttons.remove_child(child);child.queue_free()
	for raw in categories:
		var name_text:=str(raw)
		var button:=Button.new();button.text=name_text;button.tooltip_text=name_text+" technologies"
		button.clip_text=true;button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;button.custom_minimum_size.y=_touch
		button.add_theme_font_size_override("font_size",_small)
		button.add_theme_color_override("font_color",INK)
		button.alignment=HORIZONTAL_ALIGNMENT_LEFT
		button.icon=Art.icon(name_text,SEA)
		button.add_theme_constant_override("icon_max_width",roundi(_touch*.35))
		var active:bool=name_text==selected
		button.add_theme_stylebox_override("normal",ThemeFactory.box(Color("#f5dfac") if active else Color("#f5f2df"),Color("#bba16d") if active else BORDER,6,5,3))
		button.add_theme_stylebox_override("hover",ThemeFactory.box(Color("#dbead9"),BORDER,6,5,3))
		button.pressed.connect(func():category_selected.emit(name_text))
		_category_buttons.add_child(button)

static func _status(row:Dictionary)->String:
	if bool(row.get("unlocked",false)):return "Researched"
	if row.get("playability")=="reference_only":return "Reference only"
	if bool(row.get("ready",false)):return "Ready · %d RP"%int(row.get("cost",0))
	return "Locked · %d RP"%int(row.get("cost",0))

static func _color(row:Dictionary)->Color:
	if bool(row.get("context",false)):return Color("#7f837a")
	if bool(row.get("unlocked",false)):return Color("#285b57")
	if row.get("playability")=="reference_only":return Color("#52665c")
	if bool(row.get("ready",false)):return Color("#2e6845")
	return Color("#85531f")

static func _icon(row:Dictionary)->Texture2D:
	# Exact category semantics, original cached glyphs rather than loading
	# many model/icon atlas pages for nodes outside the viewport.
	var values:Array=row.get("categories",[])
	var key:="Research"
	for category in values:
		if Art.ICONS.has(str(category)) and str(category)!="Buildings":
			key=str(category);break
	if bool(row.get("context",false)):key="Guide"
	return Art.icon(key,_color(row))

func set_rows(rows:Array)->void:
	var signature_rows:Array=[]
	for row in rows.slice(0,MAX_ROWS):
		signature_rows.append([row.id,row.name,row.get("prior",""),row.get("prerequisite",""),row.get("era",""),row.get("categories",[]),row.get("cost",0),row.get("ready",false),row.get("unlocked",false),row.get("playability","")])
	var signature:=JSON.stringify(signature_rows)
	if signature==_projection_signature:return
	_projection_signature=signature;_projection=rows.slice(0,MAX_ROWS)
	_rebuild_graph()

## Compatibility with retained selection/navigation controls and older
## acceptance probes. There is no hidden list or duplicate interactive UI.
func get_item_text(index:int)->String:
	return str(_projection[index].name)+" • "+_status(_projection[index]) if index>=0 and index<_projection.size() else ""
func get_item_icon(index:int)->Texture2D:
	return _icon(_projection[index]) if index>=0 and index<_projection.size() else null
func select(index:int,reveal:bool=true)->void:
	_selected_index=index if index>=0 and index<_projection.size() else -1
	_refresh_selection()
	if reveal and _selected_index>=0:
		_reveal_selected.call_deferred(str(_projection[_selected_index].id))

# A filter or exact target may replace nodes between input and the next
# layout frame. Resolve its stable selection again; never scroll a retired
# Control (which would cause an engine warning/error).
func _reveal_selected(id:String)->void:
	if _selected_index<0 or _selected_index>=_projection.size() or str(_projection[_selected_index].id)!=id:return
	var button:Button=_buttons.get(id,null)
	if is_instance_valid(button) and _graph_scroll.is_ancestor_of(button):_graph_scroll.ensure_control_visible(button)

func get_selected_items()->PackedInt32Array:
	return PackedInt32Array([_selected_index]) if _selected_index>=0 else PackedInt32Array()

func _refresh_selection()->void:
	var selected_id:String=str(_projection[_selected_index].id) if _selected_index>=0 and _selected_index<_projection.size() else ""
	for id in _buttons:
		var button:Button=_buttons[id]
		var row:Dictionary=_entry[id]
		var color:=_color(row)
		var background:=Color("#d7e9df") if row.get("unlocked",false) else Color("#e4eedb") if row.get("ready",false) else Color("#ecebdc") if row.get("context",false) or row.get("playability")=="reference_only" else Color("#f3e9d6")
		var style:=ThemeFactory.box(background,Color("#c79d52") if id==selected_id else color,12,3,3)
		style.set_border_width_all(3 if id==selected_id else 1)
		button.add_theme_stylebox_override("normal",style)
		button.add_theme_stylebox_override("pressed",style)

func _node_card(id:String,row:Dictionary,index:int)->Button:
	var btn:=Button.new();btn.name="TechnologyNode"+str(_buttons.size())
	btn.tooltip_text=str(row.name)+" • "+("Prerequisite outside current filter; review" if index<0 else _status(row)+" • "+str(row.get("era","")))
	btn.set_meta("family",id);btn.set_meta("projection_index",index)
	btn.add_theme_stylebox_override("hover",ThemeFactory.box(Color("#d0e7d5"),SEA,12,3,3))
	btn.custom_minimum_size=_node_size;btn.size=_node_size
	var group:=VBoxContainer.new();group.mouse_filter=Control.MOUSE_FILTER_IGNORE;group.add_theme_constant_override("separation",1)
	btn.add_child(group);group.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);group.offset_left=4;group.offset_right=-4;group.offset_top=3;group.offset_bottom=-3
	var seal:=PanelContainer.new();seal.mouse_filter=Control.MOUSE_FILTER_IGNORE
	seal.size_flags_horizontal=Control.SIZE_SHRINK_CENTER;seal.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	var icon_size:=clampf(_touch*.62,30,80) if _compact else clampf(_touch*.54,30,46)
	seal.custom_minimum_size=Vector2(icon_size+8,icon_size+8)
	seal.add_theme_stylebox_override("panel",ThemeFactory.box(Color("#f9f6e9"),_color(row),roundi((icon_size+8)*.5),4,4))
	group.add_child(seal)
	var art:=TextureRect.new();art.texture=_icon(row)
	art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size=Vector2(icon_size,icon_size);art.mouse_filter=Control.MOUSE_FILTER_IGNORE
	seal.add_child(art);_art_slots[id]=art
	var caption:=Label.new();caption.text=str(row.name);caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.max_lines_visible=2;caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.add_theme_font_size_override("font_size",_small);caption.add_theme_color_override("font_color",INK);caption.mouse_filter=Control.MOUSE_FILTER_IGNORE;caption.size_flags_vertical=Control.SIZE_EXPAND_FILL;caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	group.add_child(caption)
	var status:=Label.new();status.text="Review prior" if index<0 else _status(row)
	status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;status.add_theme_font_size_override("font_size",maxi(12,_small-1))
	status.add_theme_color_override("font_color",_color(row));status.mouse_filter=Control.MOUSE_FILTER_IGNORE;status.clip_text=true
	group.add_child(status)
	if index>=0:
		btn.pressed.connect(func():select(index,false);item_selected.emit(index))
	else:btn.pressed.connect(func():context_selected.emit(id))
	return btn

func _rebuild_graph()->void:
	if not is_instance_valid(_canvas):return
	for child in _canvas.get_children():_canvas.remove_child(child);child.queue_free()
	_art_slots.clear();_active_art.clear();_art_misses.clear()
	_buttons.clear();_entry.clear();_positions.clear();_edges.clear();_context_ids.clear()
	var order:Array[String]=[]
	var indices:Dictionary={}
	for i in _projection.size():
		var row:Dictionary=_projection[i]
		var id:=str(row.id)
		if _entry.has(id):continue
		_entry[id]=row;indices[id]=i;order.append(id)
	# Generate one known, explicitly labelled contextual predecessor per
	# absent exact ID. It is navigation-only, never a Ready/paid claim.
	for id in order.duplicate():
		var row:Dictionary=_entry[id]
		var prior:=str(row.get("prior",""))
		if prior.is_empty() or _entry.has(prior):continue
		var prior_name:=str(row.get("prerequisite","")).strip_edges()
		if prior_name.is_empty():continue
		_entry[prior]={"id":prior,"name":prior_name,"context":true};_context_ids.append(prior)
		order.append(prior)
	var children:Dictionary={}
	var roots:Array[String]=[]
	for id in order:children[id]=[]
	for id in order:
		var prior:=str(_entry[id].get("prior",""))
		if not prior.is_empty() and prior!=id and children.has(prior):children[prior].append(id)
		else:roots.append(id)
	# Iterative layout (no unbounded recursion). Branches get one column per
	# leaf, parents centered above their children, so actual links are clear.
	var depth:Dictionary={}
	var visited:Dictionary={}
	var cursor:=0
	var heights:=0
	for head in roots+order:
		if visited.has(head):continue
		var stack:Array=[[head,0,false]]
		while not stack.is_empty():
			var step:Array=stack.pop_back()
			var id:=str(step[0]);var d:=int(step[1])
			if step[2]:
				var positions:Array=[]
				for child in children[id]:
					if _positions.has(child) and int(depth[child])==d+1:positions.append(_positions[child].x)
				var x:float
				if positions.is_empty():x=float(cursor);cursor+=1
				else:x=(float(positions.min())+float(positions.max()))*.5
				_positions[id]=Vector2(x,d)
				continue
			if visited.has(id):continue
			visited[id]=true;depth[id]=d;heights=maxi(heights,d+1)
			stack.append([id,d,true])
			var kids:Array=children[id]
			for k in range(kids.size()-1,-1,-1):
				if not visited.has(kids[k]):stack.append([kids[k],d+1,false])
	_canvas.custom_minimum_size=Vector2(maxf(92.0,LEFT*2+maxi(1,cursor)*(_node_size.x+_gap.x)-_gap.x),maxf(90.0,TOP*2+maxi(1,heights)*(_node_size.y+_gap.y)-_gap.y))
	_canvas.node_bounds={}
	for id in order:
		if not _positions.has(id):continue
		var grid:Vector2=_positions[id]
		var rect:=Rect2(Vector2(LEFT,TOP)+grid*(_node_size+_gap),_node_size)
		var node:=_node_card(id,_entry[id],int(indices.get(id,-1)))
		node.position=rect.position
		_canvas.add_child(node);_buttons[id]=node;_canvas.node_bounds[id]=rect
		var prior:=str(_entry[id].get("prior",""))
		if _positions.has(prior) and prior!=id and int(depth[prior])+1==int(depth[id]):
			_edges.append({"parent":prior,"child":id,"color":Color("#5d9c85") if bool(_entry[prior].get("unlocked",false)) else Color("#c1a777")})
	_canvas.links=_edges.duplicate()
	if _projection.is_empty():
		var empty:=Label.new();empty.text="No matching technologies";empty.position=Vector2(LEFT,TOP);_canvas.add_child(empty)
	_canvas.queue_redraw()
	_refresh_selection()
	_queue_art_refresh()

# Art is exact player-owned catalog imagery, not a generated generic building
# for unrelated methods. Only the currently visible twelve node seals retain
# textures; all remaining cards retain lightweight category glyphs.
func _queue_art_refresh()->void:
	if _art_pending:return
	_art_pending=true
	_refresh_visible_art.call_deferred()

func _refresh_visible_art()->void:
	_art_pending=false
	var visible:Array[String]=[]
	if is_visible_in_tree():
		var viewport_rect:=_graph_scroll.get_global_rect()
		for id in _buttons:
			if not _art_misses.has(id) and viewport_rect.intersects(_buttons[id].get_global_rect()):visible.append(str(id))
	for id in _active_art.keys():
		if not visible.has(id):
			if _art_slots.has(id):_art_slots[id].texture=_icon(_entry[id])
			_active_art.erase(id)
	for id in visible:
		if _active_art.size()>=MAX_VISIBLE_ART:break
		if _active_art.has(id):continue
		var match_found:=false
		for raw in _entry[id].get("buildings",[]):
			if not raw is Dictionary or raw.get("playability")!="playable":continue
			var building:=str(raw.get("id",""))
			var texture:Texture2D=null
			if Art.v1_index().get("cards",{}).has(building):texture=Art.v1_picture(building)
			elif Art.Exteriors.has(building):texture=Art.exterior(Art.Exteriors.cell(building))
			elif Art.IDS.has(building):texture=Art.picture(building)
			if not texture is AtlasTexture:continue
			_art_slots[id].texture=texture;_active_art[id]=building;match_found=true;break
		if not match_found:_art_misses[id]=true
