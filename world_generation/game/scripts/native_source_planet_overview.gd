extends Control
## Modal source-geography navigation. All input changes only this map view.
## No native query, command, discovery, time, inventory or camera movement.
signal closed
const Snapshot=preload("res://game/scripts/native_source_planet_snapshot.gd")
const OverviewMap=preload("res://game/scripts/planet_overview_map.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const ThemeFactory=preload("res://game/ui/workbench_theme.gd")
var snapshot:Snapshot
var map:OverviewMap
var close_button:Button
var view_toggle:Button
var compact_here:Button
var _title:Label
var _full_caption:=""
var _short_caption:=""
var _full_detail:=""
var _short_detail:=""
var _map_column:VBoxContainer
var _feature_column:VBoxContainer
var compact_mode:=false
var showing_features:=false
var category:OptionButton
var search:LineEdit
var locations:ItemList
var previous:Button
var next:Button
var status:Label
var detail:Label
var caption:Label
var _panel:PanelContainer
var _map_area:Control
var _viewport_ref:WeakRef
var _prior_disable_3d:=false
var _tokens:=PackedStringArray()
const NEAREST=-2
var _nearest:=false
var _distances:=PackedFloat64Array()
var _matches:=PackedInt32Array()
var _page_indices:=PackedInt32Array()
var _range:=Vector2i.ZERO
var _cursor:=0
var _page:=0
var _virtual:=true
var _searching:=false
var _resetting:=false
var _touch:=48.0
var _font:=16
var last_examined:=0

func configure(parent:Node)->void:
	name="NativeSourcePlanetOverview";parent.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	theme=ThemeFactory.create(false,1.0)
	var background:=ColorRect.new();background.color=Color("#122324");background.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(background);background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel=PanelContainer.new();_panel.mouse_filter=Control.MOUSE_FILTER_STOP;add_child(_panel)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",6);_panel.add_child(column)
	var top:=HBoxContainer.new();column.add_child(top)
	var title:=Label.new();_title=title;title.text="OriginFall • Source planet atlas";title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.clip_text=true;title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;top.add_child(title)
	view_toggle=_button(top,"Features",_toggle_view)
	compact_here=_button(top,"Here",func():map.center_uv=map.camera_uv;map.pan_by(Vector2.ZERO))
	close_button=_button(top,"Return to local chart",func():close_atlas())
	caption=Label.new();caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.max_lines_visible=3;caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;column.add_child(caption)
	var body:=HBoxContainer.new();body.add_theme_constant_override("separation",10)
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL;column.add_child(body)
	var left:=VBoxContainer.new();_map_column=left;left.size_flags_horizontal=Control.SIZE_EXPAND_FILL;left.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_child(left)
	_map_area=Control.new();_map_area.custom_minimum_size=Vector2(220,150);_map_area.size_flags_vertical=Control.SIZE_EXPAND_FILL
	left.add_child(_map_area)
	map=OverviewMap.new();map.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;map.stretch_mode=TextureRect.STRETCH_SCALE
	_map_area.add_child(map);map.configure_toolbar(_map_area)
	map.point_requested.connect(_point_selected);map.close_requested.connect(func():close_atlas())
	map.expand_button.hide();map.close_button.hide()
	_map_area.resized.connect(_layout_map)
	detail=Label.new();detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;detail.max_lines_visible=4
	detail.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;left.add_child(detail)
	var side:=VBoxContainer.new();_feature_column=side;side.custom_minimum_size.x=290;side.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(side)
	search=LineEdit.new();search.placeholder_text="Name, biome or feature";search.max_length=Snapshot.MAX_QUERY_CHARS
	side.add_child(search);search.text_changed.connect(func(_text:String):_begin_query())
	category=OptionButton.new();category.add_item("All geographic locations")
	category.set_item_metadata(0,-1)
	for i in Snapshot.GROUPS.size():
		category.add_item("%s (%d)"%[Snapshot.LABELS[i],Snapshot.COUNTS[i]])
		category.set_item_metadata(i+1,i)
	category.add_item("Nearest 20 to anchor")
	category.set_item_metadata(category.item_count-1,NEAREST)
	side.add_child(category);category.item_selected.connect(func(_index:int):_begin_query())
	locations=ItemList.new();locations.auto_height=false;locations.size_flags_vertical=Control.SIZE_EXPAND_FILL
	locations.allow_reselect=true;locations.item_selected.connect(_feature_selected);side.add_child(locations)
	var pager:=HBoxContainer.new();side.add_child(pager)
	previous=_button(pager,"Previous",func():_show_page(_page-1))
	next=_button(pager,"Next",func():_show_page(_page+1))
	status=Label.new();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.max_lines_visible=2;status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;side.add_child(status)
	resized.connect(_safe_layout);hide();set_process(false);set_process_input(false)
	_safe_layout()

func _button(parent:Control,label:String,action:Callable)->Button:
	var b:=Button.new();b.text=label;b.custom_minimum_size=Vector2(84,48)
	b.pressed.connect(action);parent.add_child(b);return b

func _safe_layout()->void:
	if _panel==null:return
	var safe:=Geometry.safe_edges(self,Vector4(8,8,8,8))
	_panel.offset_left=safe.x;_panel.offset_top=safe.y;_panel.offset_right=-safe.z;_panel.offset_bottom=-safe.w
	var scale:=maxf(.15,Geometry.screen_from_local(self).y.length())
	_touch=clampf(48.0/scale,48.0,160.0)
	_font=clampi(roundi(16.0/scale),16,40)
	for c in [view_toggle,compact_here,close_button,previous,next,search,category]:
		c.custom_minimum_size.y=_touch
		c.add_theme_font_size_override("font_size",_font)
	for b in [view_toggle,compact_here,close_button,previous,next]:b.custom_minimum_size.x=maxf(84.0,_touch)
	for l in [_title,caption,detail,status]:l.add_theme_font_size_override("font_size",_font)
	locations.add_theme_font_size_override("font_size",_font)
	locations.add_theme_constant_override("v_separation",maxi(12,roundi(_touch-float(_font))))
	var physical:=Vector2(size.x*Geometry.screen_from_local(self).x.length(),size.y*scale)
	var next_compact:=physical.x<800.0 or physical.y<420.0
	if next_compact!=compact_mode:compact_mode=next_compact;showing_features=false
	caption.max_lines_visible=2 if compact_mode else 3
	detail.max_lines_visible=1 if compact_mode else 4
	detail.autowrap_mode=TextServer.AUTOWRAP_OFF if compact_mode else TextServer.AUTOWRAP_WORD_SMART
	detail.clip_text=compact_mode
	caption.text=_short_caption if compact_mode else _full_caption
	detail.text=_short_detail if compact_mode else _full_detail
	# The full-screen source browser retains physical touch targets at tiny
	# landscape sizes by switching between map and list, as the independent
	# atlas does. On normal landscape both panes stay visible.
	_feature_column.size_flags_horizontal=Control.SIZE_EXPAND_FILL if compact_mode else Control.SIZE_FILL
	_apply_view_mode()
	_layout_map.call_deferred()

func _toggle_view()->void:
	if not compact_mode:return
	showing_features=not showing_features
	_apply_view_mode()

func _apply_view_mode()->void:
	if not is_instance_valid(view_toggle):return
	view_toggle.visible=compact_mode
	compact_here.visible=compact_mode and not showing_features
	view_toggle.text="Map" if showing_features else "Features"
	_map_column.visible=not compact_mode or not showing_features
	_feature_column.visible=not compact_mode or showing_features
	if _map_column.visible:_layout_map.call_deferred()
	else:map.cancel_contacts()

func _layout_map()->void:
	if not is_instance_valid(map) or not is_instance_valid(_map_area):return
	# On very small physical displays, reserve the full map area for the
	# actual image; Here/Features/Close live in the header and touch pinch
	# handles zoom. Normal landscape retains the existing full toolbar.
	var area:=_map_area.size
	if compact_mode:area.y+=_touch+6.0
	map.layout_overview(Rect2(Vector2.ZERO,area),_touch,_font)
	map.toolbar.visible=not compact_mode
	map.expand_button.hide();map.close_button.hide()

func open_atlas(source:Snapshot,digest:String,extent_km:String)->bool:
	if source==null or not source.is_bound_for(digest):return false
	snapshot=source;map.texture=source.texture
	var anchor:=source.anchor()
	map.set_world_view(anchor[0],anchor[1]);map.expanded=true
	showing_features=false
	_full_caption="10 trillion km² equal-area source • seed %s • active %s × %s km native chart (gold marker, not to scale). Read-only geography; native time paused. No native movement, stocks or discovery outside the chart."%[str(source.metadata.planet_seed),extent_km,extent_km]
	_short_caption="SOURCE ONLY • 10 trillion km² • seed %s • chart %s km (gold, not scale). Time paused; no global native travel/stock."%[str(source.metadata.planet_seed),extent_km]
	_resetting=true;search.text="";category.select(0);_resetting=false
	caption.tooltip_text=_full_caption
	_show_anchor_detail();show();set_process_input(true);_safe_layout()
	_begin_query();_gate_hidden_world()
	return true

func _show_anchor_detail()->void:
	if snapshot==null:return
	var a:=snapshot.anchor()
	var oceans:=PackedStringArray()
	for i in 3:oceans.append("%s — %s km²"%[snapshot.names[i],str(snapshot.ocean_areas[i])])
	_set_detail("Active chart anchor %.7f°, %.7f° • source atlas, not native cells.\nNamed source oceans: %s."%[rad_to_deg(a[0]),rad_to_deg(a[1]),"; ".join(oceans)],"Chart anchor %.5f°, %.5f° • pinch/drag; named geography in Features."%[rad_to_deg(a[0]),rad_to_deg(a[1])])
	detail.tooltip_text=_full_detail+" Source season names: "+", ".join(snapshot.season_names)+". Resource deposit locations omitted."

func _set_detail(full:String,short:String)->void:
	_full_detail=full;_short_detail=short
	detail.text=short if compact_mode else full
	detail.tooltip_text=full

func _gate_hidden_world()->void:
	if _viewport_ref!=null or not visible:return
	var viewport:=get_viewport()
	if not is_instance_valid(viewport):return
	_prior_disable_3d=viewport.disable_3d;_viewport_ref=weakref(viewport);viewport.disable_3d=true

func _restore_hidden_world()->void:
	if _viewport_ref==null:return
	var viewport:Viewport=_viewport_ref.get_ref();_viewport_ref=null
	if is_instance_valid(viewport):viewport.disable_3d=_prior_disable_3d

func close_atlas(emit_closed:bool=true)->void:
	if not visible:return
	if is_instance_valid(map):map.cancel_contacts()
	if is_instance_valid(search) and search.is_inside_tree():search.release_focus()
	if is_inside_tree():hide();set_process_input(false)
	_searching=false;set_process(false);_restore_hidden_world()
	if emit_closed and is_inside_tree():closed.emit()

func clear_snapshot()->void:
	if visible:close_atlas(false)
	map.texture=null;snapshot=null;_matches.clear();_page_indices.clear();locations.clear()

func cancel_gestures()->void:map.cancel_contacts()

func _input(event:InputEvent)->void:
	if visible:map.observe_raw(event)

func _exit_tree()->void:
	_restore_hidden_world()

func _point_selected(latitude:float,longitude:float)->void:
	if not visible or snapshot==null:return
	var p:=snapshot.cell_summary(latitude,longitude)
	if p.is_empty():return
	var locality:String=str(p.biome)+(" • "+str(p.ocean) if not str(p.ocean).is_empty() else "")
	var km:=snapshot.anchor_km(latitude,longitude)
	_set_detail("Source cell (%d, %d) • %.7f°, %.7f°\n%s. Geography preview only. %.1f km from anchor."%[p.cell.x,p.cell.y,rad_to_deg(latitude),rad_to_deg(longitude),locality,km],"Source %s • %.1f km from anchor"%[locality,km])

func _begin_query()->void:
	if _resetting or not visible or snapshot==null:return
	_tokens.clear()
	var text:=search.text.strip_edges().to_lower().replace("\t"," ").replace("\n"," ").replace("\r"," ")
	for token in text.split(" ",false):
		if not token.is_empty() and _tokens.size()<Snapshot.MAX_QUERY_TOKENS:_tokens.append(token)
	var group:=int(category.get_item_metadata(category.selected))
	_range=snapshot.range_for(group);_cursor=_range.x
	_matches.clear();_page_indices.clear();locations.clear();_page=0;last_examined=0
	_nearest=group==NEAREST
	_distances.clear()
	_virtual=_tokens.is_empty() and not _nearest
	_searching=not _virtual
	if _virtual:
		_cursor=_range.y;_show_page(0)
	else:
		previous.disabled=true;next.disabled=true;status.text="Searching actual source geography…"
	set_process(_searching)

# Keep only the closest page. Scan order breaks equal-distance ties by
# catalogue index. No sort or full list allocation at the end of the scan.
func _offer_nearby(index:int)->void:
	var km:=snapshot.anchor_km(snapshot.coords[index*2],snapshot.coords[index*2+1])
	if _matches.size()==Snapshot.PAGE_SIZE and km>=_distances[-1]:return
	var slot:=_distances.bsearch(km,false)
	_distances.insert(slot,km);_matches.insert(slot,index)
	if _matches.size()>Snapshot.PAGE_SIZE:
		_distances.resize(Snapshot.PAGE_SIZE);_matches.resize(Snapshot.PAGE_SIZE)

func _process(_delta:float)->void:
	if not visible or not _searching or snapshot==null:set_process(false);return
	var start:=Time.get_ticks_usec();var examined:=0
	while _cursor<_range.y and examined<Snapshot.MAX_SCAN_PER_FRAME and (examined==0 or Time.get_ticks_usec()-start<Snapshot.MAX_SCAN_USEC):
		if snapshot.matches(_cursor,_tokens):
			if _nearest:_offer_nearby(_cursor)
			else:_matches.append(_cursor)
		_cursor+=1;examined+=1
	last_examined=examined
	if _cursor>=_range.y:
		_searching=false;set_process(false);_show_page(0)
	else:status.text="Searching %d / %d actual locators…"%[_cursor-_range.x,_range.y-_range.x]

func _show_page(target:int)->void:
	if _searching or snapshot==null:return
	var count:int=_range.y-_range.x if _virtual else _matches.size()
	var pages:=maxi(1,ceili(float(count)/Snapshot.PAGE_SIZE))
	_page=clampi(target,0,pages-1);locations.clear();_page_indices.clear()
	for i in range(_page*Snapshot.PAGE_SIZE,mini((_page+1)*Snapshot.PAGE_SIZE,count)):
		var index:int=_range.x+i if _virtual else _matches[i]
		var entry:=snapshot.feature(index)
		if entry.is_empty():continue
		_page_indices.append(index)
		var prefix:="%.1f km • "%_distances[i] if _nearest else ""
		locations.add_item(prefix+"%s • %s"%[entry.name,entry.key])
		locations.set_item_tooltip(locations.item_count-1,str(entry.description))
	previous.disabled=_page==0;next.disabled=_page+1>=pages
	status.text="%d nearest points • from chart anchor"%count if _nearest else "%d locations • Page %d / %d"%[count,_page+1,pages]

func _feature_selected(index:int)->void:
	if snapshot==null or index<0 or index>=_page_indices.size():return
	var entry:=snapshot.feature(_page_indices[index])
	if entry.is_empty():return
	# View navigation only. Keep the gold active chart marker fixed.
	map.overview_zoom=maxf(2.0,map.overview_zoom)
	map.center_uv=OverviewMap.uv_for(float(entry.latitude),float(entry.longitude))
	map.pan_by(Vector2.ZERO)
	if compact_mode and showing_features:showing_features=false;_apply_view_mode()
	var km:=snapshot.anchor_km(entry.latitude,entry.longitude)
	_set_detail("%s • %s\n%s\n%.7f°, %.7f° • %.1f km from anchor"%[entry.name,entry.key,entry.description,rad_to_deg(float(entry.latitude)),rad_to_deg(float(entry.longitude)),km],"%s • %.1f km from anchor"%[entry.name,km])
