class_name OriginFallPlanetAtlasPanel
extends PanelContainer
const UITheme=preload("res://game/ui/workbench_theme.gd")
## Developer geography view only. Emits a request; the owning world UI may reject it.
const Atlas=preload("res://planet_atlas_catalog.gd")
signal locate_requested(feature_key:String,latitude_radians:float,longitude_radians:float,world_seed:int)
signal atlas_closed
const ACCENT:=UITheme.ACCENT
const INK:=UITheme.INK
const MUTED:=UITheme.MUTED
var catalog:=Atlas.new()
var title_label:Label
var close_button:Button
var search_edit:LineEdit
var category_picker:OptionButton
var result_label:Label
var rows:ItemList
var page_label:Label
var prev_button:Button
var next_button:Button
var browse_view:VBoxContainer
var detail_view:VBoxContainer
var detail_title:Label
var detail_body:RichTextLabel
var back_button:Button
var locate_button:Button
var search_delay:Timer
var body_scroll:ScrollContainer
var disclaimer:Label
var _touch_style:=Vector2.ZERO
var _query:Dictionary={}
var _page:=0
var _active_detail:Dictionary={}
var _bound:=false
var _needs_refresh:=true
var _is_resetting:=false

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	offset_left=-444;offset_top=140;offset_right=-12;offset_bottom=-12
	_fit_viewport()
	get_viewport().size_changed.connect(_fit_viewport)
	mouse_filter=Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel",UITheme.panel_box(13,11,13))
	var wrapper:=VBoxContainer.new()
	wrapper.add_theme_constant_override("separation",8)
	add_child(wrapper)
	var heading:=HBoxContainer.new()
	wrapper.add_child(heading)
	title_label=Label.new()
	title_label.text="Developer atlas"
	title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	title_label.add_theme_font_size_override("font_size",20)
	title_label.add_theme_color_override("font_color",ACCENT)
	heading.add_child(title_label)
	close_button=_button("Close")
	close_button.custom_minimum_size.x=66
	heading.add_child(close_button)
	close_button.pressed.connect(close_atlas)
	disclaimer=Label.new()
	disclaimer.text="Named geography • not discovered stock."
	disclaimer.tooltip_text="Generated map geography, not a player discovery, owned stock, or permission to extract."
	disclaimer.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	disclaimer.add_theme_font_size_override("font_size",13)
	disclaimer.add_theme_color_override("font_color",MUTED)
	wrapper.add_child(disclaimer)

	# Keep heading/Close fixed while the actual browse/detail controls
	# scroll on short physical screens; no atlas minimum-size intrusion
	# into the world stock bar or underlying scene.
	body_scroll=ScrollContainer.new()
	body_scroll.name="AtlasBodyScroll"
	body_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	body_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body_scroll.custom_minimum_size.y=56
	wrapper.add_child(body_scroll)
	var body:=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body_scroll.add_child(body)
	browse_view=VBoxContainer.new()
	browse_view.add_theme_constant_override("separation",6)
	browse_view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_child(browse_view)
	var filters:=HBoxContainer.new();filters.add_theme_constant_override("separation",5);browse_view.add_child(filters)
	category_picker=OptionButton.new()
	category_picker.fit_to_longest_item=false
	category_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	category_picker.custom_minimum_size=Vector2(0,44)
	category_picker.add_theme_font_size_override("font_size",16)
	category_picker.add_item("All features")
	category_picker.set_item_metadata(0,"all")
	for i in range(Atlas.GROUPS.size()):
		var group:=Atlas.GROUPS[i]
		category_picker.add_item(str(Atlas.DISPLAY[group])+"s")
		category_picker.set_item_metadata(i+1,group)
	category_picker.select(0)
	category_picker.item_selected.connect(_category_changed)
	filters.add_child(category_picker)
	search_edit=LineEdit.new()
	search_edit.placeholder_text="Find feature"
	search_edit.tooltip_text="Search name, ID, type or geology"
	search_edit.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	search_edit.max_length=Atlas.MAX_QUERY_CHARS
	search_edit.clear_button_enabled=true
	search_edit.custom_minimum_size=Vector2(0,44)
	search_edit.add_theme_font_size_override("font_size",16)
	search_edit.text_changed.connect(_search_changed)
	search_edit.text_submitted.connect(_search_submitted)
	filters.add_child(search_edit)
	result_label=Label.new()
	result_label.add_theme_color_override("font_color",MUTED)
	result_label.add_theme_font_size_override("font_size",14)
	result_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	browse_view.add_child(result_label)
	rows=ItemList.new()
	rows.size_flags_vertical=Control.SIZE_EXPAND_FILL
	rows.custom_minimum_size=Vector2(0,112)
	rows.max_columns=1
	rows.allow_reselect=true
	rows.add_theme_font_size_override("font_size",16)
	rows.add_theme_constant_override("v_separation",12)
	rows.item_selected.connect(_row_selected)
	browse_view.add_child(rows)
	var pager:=HBoxContainer.new()
	browse_view.add_child(pager)
	prev_button=_button("Previous")
	prev_button.custom_minimum_size.x=84
	prev_button.pressed.connect(func():_turn_page(-1))
	pager.add_child(prev_button)
	page_label=Label.new()
	page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	page_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	page_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	page_label.add_theme_font_size_override("font_size",14)
	pager.add_child(page_label)
	next_button=_button("Next")
	next_button.custom_minimum_size.x=68
	next_button.pressed.connect(func():_turn_page(1))
	pager.add_child(next_button)

	detail_view=VBoxContainer.new()
	detail_view.size_flags_vertical=Control.SIZE_EXPAND_FILL
	detail_view.add_theme_constant_override("separation",8)
	body.add_child(detail_view)
	detail_title=Label.new()
	detail_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	detail_title.add_theme_font_size_override("font_size",19)
	detail_title.add_theme_color_override("font_color",INK)
	detail_view.add_child(detail_title)
	detail_body=RichTextLabel.new()
	detail_body.bbcode_enabled=false
	detail_body.scroll_active=true
	detail_body.selection_enabled=true
	detail_body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	detail_body.custom_minimum_size=Vector2(0,180)
	detail_body.add_theme_font_size_override("normal_font_size",16)
	detail_body.add_theme_color_override("default_color",INK)
	detail_view.add_child(detail_body)
	var actions:=HBoxContainer.new()
	detail_view.add_child(actions)
	back_button=_button("Back to list")
	back_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	back_button.pressed.connect(_back_to_list)
	actions.add_child(back_button)
	locate_button=_button("View location")
	locate_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	locate_button.pressed.connect(_request_locate)
	actions.add_child(locate_button)
	detail_view.hide()
	search_delay=Timer.new()
	search_delay.one_shot=true
	search_delay.wait_time=.20
	search_delay.timeout.connect(_apply_filters)
	add_child(search_delay)
	set_process(false)
	hide()
	# Preserve the caller's bind even if bind_world() ran before _ready.
	_bound=catalog.is_bound()
	_needs_refresh=true

func _fit_viewport()->void:
	# Default right-hand, mobile landscape-friendly panel; on narrower viewports fit width.
	# World preview keeps its 960×600 logical viewport, so buttons retain full touch targets.
	var view_size:=get_viewport_rect().size
	offset_right=-12.0
	offset_left=-minf(444.0,maxf(120.0,view_size.x-12.0))
	offset_top=140.0 if view_size.y>=540.0 else 8.0
	offset_bottom=-12.0

# Called by the full-screen HUD after applying the actual physical scale.
# Scroll rather than clip/reduce a touch target on a 640×320 viewport.
func set_mobile_touch_style(touch:float,font:int)->void:
	if close_button==null or _touch_style==Vector2(touch,font):return
	_touch_style=Vector2(touch,font)
	for b in [close_button,prev_button,next_button,back_button,locate_button,category_picker,search_edit]:
		b.custom_minimum_size=Vector2(touch,touch)
		b.add_theme_font_size_override("font_size",font)
	title_label.add_theme_font_size_override("font_size",font+2)
	disclaimer.add_theme_font_size_override("font_size",maxi(12,font-4))
	for label in [result_label,page_label]:label.add_theme_font_size_override("font_size",maxi(12,font-2))
	detail_title.add_theme_font_size_override("font_size",font+1)
	detail_body.add_theme_font_size_override("normal_font_size",font)
	rows.add_theme_font_size_override("font_size",font)
	var actual_line:=rows.get_theme_font("font").get_height(font)
	rows.add_theme_constant_override("v_separation",maxi(12,ceili(touch-actual_line)))
	rows.custom_minimum_size.y=maxf(112,touch*2)
	category_picker.get_popup().add_theme_font_size_override("font_size",font)
	category_picker.get_popup().add_theme_constant_override("v_separation",maxi(8,ceili(touch-actual_line)))
	# The disclaimer is concise but accessible from the header tooltip at
	# narrow sizes. Preserve the full source-vs-discovery warning in detail.
	title_label.tooltip_text=disclaimer.tooltip_text

func _button(text:String)->Button:
	var b:=Button.new()
	b.text=text
	b.custom_minimum_size=Vector2(0,44)
	b.add_theme_font_size_override("font_size",16)
	return b

func bind_world(world)->bool:
	_bound=catalog.bind_world(world)
	_query={}
	_active_detail={}
	_page=0
	_needs_refresh=true
	set_process(false)
	if search_delay!=null:search_delay.stop()
	if rows!=null:
		_is_resetting=true
		search_edit.text=""
		category_picker.select(0)
		_is_resetting=false
		rows.clear()
		detail_view.hide()
		browse_view.show()
		locate_button.disabled=true
		if visible:_apply_filters()
	return _bound

func open_atlas()->bool:
	if rows==null:return false
	show()
	_active_detail={}
	detail_view.hide()
	browse_view.show()
	body_scroll.scroll_vertical=0
	if _needs_refresh or not bool(_query.get("done",false)):_apply_filters()
	else:_show_page(_page)
	return _bound and catalog.is_bound()

func close_atlas()->void:
	if search_delay!=null:search_delay.stop()
	if not bool(_query.get("done",false)):_needs_refresh=true
	set_process(false)
	_active_detail={}
	hide()
	atlas_closed.emit()

func _category_changed(_index:int)->void:
	if _is_resetting:return
	if search_delay!=null:search_delay.stop()
	_apply_filters()

func _search_changed(_text:String)->void:
	if _is_resetting:return
	_query={}
	_needs_refresh=true
	set_process(false)
	rows.clear()
	prev_button.disabled=true
	next_button.disabled=true
	result_label.text="Preparing search…"
	page_label.text=""
	search_delay.start()

func _search_submitted(_text:String)->void:
	search_delay.stop()
	search_edit.release_focus()
	_apply_filters()

func _selected_group()->String:
	var i:=category_picker.selected
	return str(category_picker.get_item_metadata(i)) if i>=0 else "all"

func _apply_filters()->void:
	_active_detail={}
	detail_view.hide()
	browse_view.show()
	_page=0
	_query=catalog.begin_query(search_edit.text,_selected_group())
	_needs_refresh=false
	rows.clear()
	prev_button.disabled=true
	next_button.disabled=true
	page_label.text=""
	if not bool(_query.get("valid",false)):
		result_label.text=str(_query.get("error","Developer atlas unavailable."))
		set_process(false)
		return
	if bool(_query.done):
		_show_page(0)
		set_process(false)
	else:
		result_label.text="Searching generated geography…"
		set_process(visible)

func _process(_delta:float)->void:
	if not visible:
		set_process(false)
		return
	var state:=catalog.scan_step(_query,Atlas.UI_CHUNK_LIMIT,Atlas.UI_TIME_LIMIT_USEC)
	if not state.get("ok",false):
		result_label.text=str(state.get("error","Developer atlas expired."))
		_query={}
		rows.clear()
		_needs_refresh=true
		set_process(false)
		return
	if bool(state.done):
		_show_page(0)
		set_process(false)
	else:
		result_label.text="Searching %d / %d records…"%[int(state.scanned),int(state.span)]

func _show_page(page_no:int)->void:
	var result:=catalog.page(_query,page_no)
	rows.clear()
	if not result.get("ok",false):
		result_label.text=str(result.get("error","Developer atlas unavailable."))
		prev_button.disabled=true
		next_button.disabled=true
		page_label.text=""
		return
	_page=int(result.page)
	var total:=int(result.total)
	result_label.text="%d matching • %d total atlas features"%[total,catalog.count()]
	page_label.text="%d / %d"%[_page+1,int(result.page_count)]
	prev_button.disabled=_page<=0
	next_button.disabled=_page>=int(result.page_count)-1
	for r in result.rows:
		var idx:=rows.add_item(str(r.name)+"  •  "+str(r.key))
		rows.set_item_metadata(idx,r.key)
		rows.set_item_tooltip(idx,str(r.kind)+" • "+str(r.key)+("\n"+str(r.qualifier) if not str(r.qualifier).is_empty() else ""))
	if total==0:result_label.text="No matching feature. Try another name, ID or category."
	rows.deselect_all()
	rows.ensure_current_is_visible()

func _turn_page(delta:int)->void:
	if not bool(_query.get("done",false)):return
	_show_page(_page+delta)

func _format_point(point:Dictionary)->String:
	return "Latitude %.7f°, longitude %.7f°\n(%.12f, %.12f radians)"%[rad_to_deg(float(point.latitude_radians)),rad_to_deg(float(point.longitude_radians)),float(point.latitude_radians),float(point.longitude_radians)]

func _plain_number(n:float)->String:
	# Values are exact within catalog source precision; do not infer or promise stock.
	return "%.3f"%n

func _detail_lines(d:Dictionary)->Array[String]:
	var lines:Array[String]=[]
	lines.append(str(d.kind)+" • Source ID "+str(d.source_id))
	lines.append("World seed: "+str(d.seed))
	lines.append(str(d.coordinate_kind)+"\n"+_format_point(d.location))
	lines.append("Atlas cell: "+str(d.location.cell))
	lines.append("Regional atlas biome: "+str(d.atlas_biome)+"\nBase elevation: %d m • base temperature: %d °C\nBase moisture: %.1f%%"%[int(d.atlas_elevation_m),int(d.atlas_temperature_c),float(d.atlas_moisture_fraction)*100.0])
	if not str(d.environment_province_name).is_empty():
		lines.append("Environment province at locate point: "+str(d.environment_province_name)+("
Regional soil: "+str(d.regional_soil) if not str(d.regional_soil).is_empty() else ""))
	var k:Dictionary=d.known
	match str(d.group):
		"ocean":
			lines.append("Registered basin area: %d km²"%int(k.area_km2))
		"mountain":
			lines.append("Registered summit height: %d m\nNominal radius: %s m"%[int(k.height_m),_plain_number(float(k.radius_m))])
		"river":
			lines.append("Headwater width: %d m\nRegistered route: %d atlas cells\nMouth cell: %d\nDestination: %s"%[int(k.headwater_width_m),int(k.path_cell_count),int(k.mouth_cell),str(k.destination_ocean_name)])
			lines.append("Mouth coordinates\n"+_format_point({"latitude_radians":k.mouth_latitude_radians,"longitude_radians":k.mouth_longitude_radians}))
		"lake":
			lines.append(("Freshwater lake" if k.freshwater else "Saline lake")+"\nNominal radius: %s m\nSurface elevation: %s m\nShape eccentricity: %s"%[_plain_number(float(k.radius_m)),_plain_number(float(k.surface_m)),_plain_number(float(k.eccentricity))])
		"forest":
			lines.append("Registered habitat: %s\nArea: %d km² • %d atlas cells"%[str(k.forest_type),int(k.area_km2),int(k.cell_count)])
		"deposit":
			lines.append("Deposit type: %s\nGeological province: %s\nRecorded grade: %.3f%%\nDepth: %s m\nVisual asset: %s"%[str(k.deposit_type),str(k.geology),float(k.grade_fraction)*100.0,_plain_number(float(k.depth_m)),str(k.asset_id)])
			lines.append("Grade and depth describe the generated deposit. They do not imply available stock, extraction permission, or known quantity.")
		"cave":
			lines.append("Entrance width: %s m\nBearing: %.3f°\nVisual asset: %s\nExterior-only cave representation."%[_plain_number(float(k.entrance_width_m)),rad_to_deg(float(k.bearing_radians)),str(k.asset_id)])
		"rock":
			lines.append("Registered rock height: %s m\nNominal radius: %s m\nVisual asset: %s"%[_plain_number(float(k.height_m)),_plain_number(float(k.radius_m)),str(k.asset_id)])
	lines.append("The location is a developer atlas record, not a player-discovered or reachable resource. Jump only requests a map viewpoint.")
	return lines

func _row_selected(index:int)->void:
	if index<0 or index>=rows.item_count:return
	var key:=str(rows.get_item_metadata(index))
	var d:=catalog.detail(key)
	if d.is_empty():return
	_active_detail=d
	detail_title.text=str(d.name)
	detail_body.text="\n\n".join(_detail_lines(d))
	detail_body.scroll_to_line(0)
	locate_button.disabled=false
	search_edit.release_focus()
	browse_view.hide()
	detail_view.show();body_scroll.scroll_vertical=0

func _back_to_list()->void:
	_active_detail={}
	locate_button.disabled=true
	detail_view.hide()
	browse_view.show();body_scroll.scroll_vertical=0
	rows.deselect_all()

func _request_locate()->void:
	if _active_detail.is_empty() or not detail_view.visible:return
	var target:=catalog.locate(str(_active_detail.key),int(_active_detail.revision))
	if target.is_empty():
		locate_button.disabled=true
		detail_body.text+="\n\nLocation unavailable: the atlas changed."
		return
	locate_requested.emit(str(target.key),float(target.latitude_radians),float(target.longitude_radians),int(target.seed))
