extends VBoxContainer
## A bounded presentation copy. Actual commands, reviewed-site ticket,
## costs, ownership and the camera remain in the existing workshop.
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const UI=preload("res://game/ui/workbench_theme.gd")
var thumb:TextureRect
var heading:HBoxContainer
var cost_label:Label
var full_detail:RichTextLabel
var rotate_button:Button
var plan_button:Button
var cancel_button:Button
var current:Dictionary={}
var _touch:=54.0
var _font:=16
var _style_applied:=false
var actions:HBoxContainer
var _floating_bounds:Callable
var _floating_enabled:=false
var _floating_last:=Rect2()
var _floating_visuals:Dictionary={}
var _resume_icon:Texture2D
# All numeric values originate with the construction authority. Keep
# unknowns visible and human readable instead of manufacturing a zero.
static func _number(value:Variant)->bool:
	return (value is int or value is float) and is_finite(float(value))
static func _distance(value:Variant)->String:
	if not _number(value) or float(value)<0.0:return "unknown"
	return "%.1f km"%(float(value)/1000.0) if float(value)>=1000.0 else "%.1f m"%float(value)
static func survey_brief(survey:Dictionary)->String:
	if survey.is_empty() or not _number(survey.get("width_m")) or not _number(survey.get("depth_m")):return ""
	var dimensions:="%d×%d tiles"%[int(survey.width_m),int(survey.depth_m)] if _number(survey.get("tile_count")) else "%.1f×%.1f m"%[float(survey.width_m),float(survey.depth_m)]
	var slope:="%.1f°"%float(survey.slope_deg) if _number(survey.get("slope_deg")) else "?°"
	var limit:="%.1f°"%float(survey.slope_limit_deg) if _number(survey.get("slope_limit_deg")) else "?°"
	return dimensions+" · "+slope+"/"+limit+" slope"
static func survey_compact(survey:Dictionary)->String:
	if survey_brief(survey).is_empty():return ""
	var width:=str(snappedf(float(survey.width_m),0.1));var depth:=str(snappedf(float(survey.depth_m),0.1))
	var slope:=str(snappedf(float(survey.slope_deg),0.1)) if _number(survey.get("slope_deg")) else "?"
	var limit:=str(snappedf(float(survey.slope_limit_deg),0.1)) if _number(survey.get("slope_limit_deg")) else "?"
	return width+"×"+depth+("t" if _number(survey.get("tile_count")) else "m")+" · "+slope+"/"+limit+"°"
static func survey_water_note(survey:Dictionary)->String:
	if survey.is_empty():return ""
	return "Freshwater estimate: "+_distance(survey.get("freshwater_distance_m"))+" (site center)"
static func survey_detail(survey:Dictionary)->String:
	if survey.is_empty():return ""
	var area:="%.1f m²"%float(survey.area_m2) if _number(survey.get("area_m2")) else "unknown"
	var moisture:="%.0f%%"% (float(survey.ground_moisture_index)*100.0) if _number(survey.get("ground_moisture_index")) else "unknown"
	var elevation:="%.1f m"%float(survey.elevation_m) if _number(survey.get("elevation_m")) else "unknown"
	var crossing:="unknown"
	if survey.get("surface_water_crossing") is bool:crossing="footprint crosses water" if survey.surface_water_crossing else "no surveyed surface-water crossing"
	var rules:={"drained":"drained ground","dry":"dry ground","reed_edge":"reed habitat proximity; distant sites may need caution","wetland_edge":"wetland or freshwater margin","freshwater_margin":"freshwater margin (distance check)","forest_edge":"woodland margin","river_pebble_margin":"finite reachable river-pebble margin"}
	return "Site survey: %s (measured/limit) · %s\nElevation: %s · Ground moisture index: %s\nFreshwater estimate: %s (site center; not access or potable supply)\nSurface water: %s\nSite rule: %s"%[survey_brief(survey),area,elevation,moisture,_distance(survey.get("freshwater_distance_m")),crossing,str(rules.get(str(survey.get("site_rule","")),"unknown"))]

func configure(rotate:Callable,place:Callable,cancel:Callable)->void:
	add_theme_constant_override("separation",5)
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	heading=HBoxContainer.new();add_child(heading)
	heading.size_flags_vertical=Control.SIZE_EXPAND_FILL
	thumb=TextureRect.new();thumb.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;thumb.custom_minimum_size.x=68
	heading.add_child(thumb)
	cost_label=Label.new();cost_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;cost_label.max_lines_visible=3;cost_label.clip_text=true;cost_label.add_theme_color_override("font_color",UI.MUTED);cost_label.size_flags_vertical=Control.SIZE_EXPAND_FILL;cost_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;heading.add_child(cost_label)
	full_detail=RichTextLabel.new();full_detail.fit_content=false;full_detail.scroll_active=true;full_detail.bbcode_enabled=false;full_detail.size_flags_vertical=Control.SIZE_EXPAND_FILL;add_child(full_detail);full_detail.hide()
	resized.connect(_adapt_detail)
	actions=HBoxContainer.new();actions.add_theme_constant_override("separation",4);add_child(actions)
	rotate_button=_action(actions,"Rotate",rotate)
	plan_button=_action(actions,"Build",place);UI.apply_primary(plan_button)
	cancel_button=_action(actions,"Cancel",cancel)
	for spec in [[rotate_button,"#eeba60"],[plan_button,"#94d7bb"],[cancel_button,"#f6ac8c"]]:
		var button:Button=spec[0]
		button.add_theme_stylebox_override("normal",UI.box(Color(spec[1]),Color("#32524b"),22,5,2))
		button.add_theme_color_override("font_color",Color("#153536"))
	set_mobile_touch_style(_touch,_font)
	show_receipt({})
func configure_floating_actions(parent:Control,bounds:Callable)->void:
	_floating_bounds=bounds
	if actions.get_parent()==parent:return
	actions.reparent(parent,false)
	actions.name="SettlementPlacementActions"
	actions.mouse_filter=Control.MOUSE_FILTER_IGNORE
	# Original commands remain connected to the reviewed-site authority.
	for spec in [[cancel_button,"#e98e72","×"],[rotate_button,"#dfb45c","↻"],[plan_button,"#68be8b","✓"]]:
		var button:Button=spec[0]
		button.icon=_action_icon(str(spec[2]))
		button.expand_icon=false
		button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		# Preserve the native accessible button caption, icon and focus
		# semantics. Draw noninteractive children above/below one another:
		# native centered icon + text otherwise overlaps on narrow buttons.
		for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","font_disabled_color","icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color","icon_disabled_color"]:
			button.add_theme_color_override(key,Color.TRANSPARENT)
		var symbol:=TextureRect.new();symbol.name="PlacementSymbol";symbol.texture=button.icon
		symbol.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;symbol.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		symbol.mouse_filter=Control.MOUSE_FILTER_IGNORE;button.add_child(symbol)
		var caption:=Label.new();caption.name="PlacementCaption";caption.text=button.text
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		caption.mouse_filter=Control.MOUSE_FILTER_IGNORE;caption.add_theme_color_override("font_color",Color("#fff8e7"));button.add_child(caption)
		_floating_visuals[button]={"symbol":symbol,"caption":caption}
		button.resized.connect(_layout_action_content.bind(button))
		for state in ["normal","hover","pressed","focus","hover_pressed"]:
			var tint:=Color(spec[1])
			button.add_theme_stylebox_override(state,UI.box(tint if state=="normal" else tint.lightened(.12),Color("#fff4dc"),48,4,2))
		button.add_theme_stylebox_override("disabled",UI.box(Color("#535e55"),Color("#9aa59a"),48,4,2))
		_layout_action_content(button)
	_resume_icon=_action_icon("▶")
	actions.move_child(cancel_button,0)
	actions.hide()
	set_process(true)

static func _action_icon(glyph:String)->Texture2D:
	var path:="M17 17L47 47M47 17L17 47" if glyph=="×" else "M13 32C13 19 22 12 34 12C46 12 53 22 53 34C53 46 43 53 32 53M34 4L45 13L34 23" if glyph=="↻" else "M16 13L51 32L16 51Z" if glyph=="▶" else "M12 32L27 47L51 17"
	var image:=Image.new()
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><path d="'+path+'" fill="none" stroke="white" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/></svg>')
	return ImageTexture.create_from_image(image)

func _layout_action_content(button:Button)->void:
	if not _floating_visuals.has(button):return
	var pair:Dictionary=_floating_visuals[button]
	var symbol:TextureRect=pair.symbol;var caption:Label=pair.caption
	var height:=maxf(1.0,button.size.y)
	var diameter:=minf(button.size.x*.43,height*.42)
	symbol.position=Vector2((button.size.x-diameter)*.5,height*.08)
	symbol.size=Vector2.ONE*diameter
	caption.position=Vector2(2,height*.55);caption.size=Vector2(maxf(1.0,button.size.x-4),height*.38)
	var scale:=maxf(.15,Geometry.screen_from_local(button).y.length())
	caption.add_theme_font_size_override("font_size",maxi(12,ceili(12.0/scale)))
	caption.text=button.text
	var tint:=Color("#ccd0c6") if button.disabled else Color("#fff8e7")
	caption.add_theme_color_override("font_color",tint);symbol.modulate=tint

func set_floating_visible(enabled:bool)->void:
	if not _floating_bounds.is_valid():return
	_floating_enabled=enabled
	actions.visible=enabled
	if enabled:_position_actions()

func _process(_delta:float)->void:
	if _floating_enabled:_position_actions()

func _position_actions()->void:
	if not _floating_bounds.is_valid():return
	var r:Rect2=_floating_bounds.call()
	if r==_floating_last:return
	_floating_last=r
	var w:=maxf(_touch,r.size.x)
	var target_w:=minf(w,_touch*3.6+8)
	for b in [rotate_button,plan_button,cancel_button]:
		b.custom_minimum_size=Vector2(_touch,_touch)
		b.add_theme_constant_override("icon_max_width",roundi(_touch*.42))
		_layout_action_content(b)
	actions.position=Vector2(r.position.x+(w-target_w)*.5,r.end.y-_touch-7)
	actions.size=Vector2(target_w,_touch)

func _action(row:HBoxContainer,caption:String,callback:Callable)->Button:
	var b:=Button.new();b.text=caption;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.pressed.connect(callback);row.add_child(b);return b
func set_mobile_touch_style(height:float,font:int)->void:
	if not is_instance_valid(cost_label) or (_style_applied and _touch==height and _font==font):return
	_style_applied=true;_touch=height;_font=font;_floating_last=Rect2()
	cost_label.add_theme_font_size_override("font_size",maxi(12,font-1))
	for b in [rotate_button,plan_button,cancel_button]:
		b.custom_minimum_size=Vector2(0,height);b.add_theme_font_size_override("font_size",font)
		if _floating_visuals.has(b):_layout_action_content(b)
	# Keep content readable in a shallow landscape panel. The full original
	# assessment (including every material and condition) remains one tap away.
	cost_label.custom_minimum_size.y=maxf(54.0,float(font+8)*2.0)
	full_detail.add_theme_font_size_override("normal_font_size",maxi(14,font-1))
	_adapt_detail()
func show_receipt(receipt:Dictionary)->void:
	if current==receipt and not receipt.is_empty():return
	var changed:bool=receipt.get("definition_id","")!=current.get("definition_id","")
	if changed:
		thumb.texture=preload("res://game/ui/colony_art.gd").picture(str(receipt.get("definition_id","")))
	current=receipt.duplicate(true)
	cost_label.text=str(receipt.get("summary","Select a building and review the site."))
	cost_label.tooltip_text=str(receipt.get("full_detail",cost_label.text))
	var bill:=str(receipt.get("bill",""))
	var overview:=""
	if not str(receipt.get("survey_brief","")).is_empty():
		overview=str(receipt.get("name",""))+" · "+str(receipt.get("status",""))
		var issue:String=str(receipt.get("survey_issue",""))
		if not issue.is_empty():overview+="\n"+issue
		var water_note:String=str(receipt.get("survey_water_note",""))
		if not water_note.is_empty():overview+="\n"+water_note
		overview+="\n\n"
	var detail:=overview+(bill+"\n\n" if not bill.is_empty() else "")+str(receipt.get("full_detail",""))
	if full_detail.text!=detail:full_detail.text=detail
	if changed:full_detail.scroll_to_line(0)
	_adapt_detail()
	rotate_button.disabled=not bool(receipt.get("rotate",false))
	plan_button.disabled=not bool(receipt.get("plan",false))
	cancel_button.disabled=not bool(receipt.get("preview",false))
	cancel_button.text="Resume" if bool(receipt.get("cancelled",false)) else "Cancel"
	if _floating_visuals.has(cancel_button):
		_floating_visuals[cancel_button].symbol.texture=_resume_icon if bool(receipt.get("cancelled",false)) else cancel_button.icon
		for button in [rotate_button,plan_button,cancel_button]:_layout_action_content(button)
	rotate_button.tooltip_text="Rotate the current footprint one cardinal step"
	plan_button.tooltip_text="Start this reviewed construction project; materials and citizen labor are still required"
	cancel_button.tooltip_text="Resume site preview" if bool(receipt.get("cancelled",false)) else "Cancel preview only; no placed project is removed"

func _adapt_detail()->void:
	if not is_instance_valid(full_detail):return
	var physical_scale:=maxf(.15,Geometry.screen_from_local(self).y.length())
	var wide:=size.y*physical_scale>=235.0
	var detail_font:=maxi(14,_font-1) if wide else maxi(12,ceili(12.0/physical_scale))
	if full_detail.get_theme_font_size("normal_font_size")!=detail_font:full_detail.add_theme_font_size_override("normal_font_size",detail_font)
	if cost_label.get_theme_font_size("font_size")!=detail_font:cost_label.add_theme_font_size_override("font_size",detail_font)
	thumb.visible=wide and thumb.texture!=null
	var show_costs:=wide or not str(current.get("bill","")).is_empty() or not str(current.get("survey_brief","")).is_empty()
	if full_detail.is_visible()!=show_costs:
		full_detail.visible=show_costs
		heading.size_flags_vertical=Control.SIZE_FILL if show_costs else Control.SIZE_EXPAND_FILL
	var line_height:=maxf(float(detail_font+6),float(cost_label.get_line_height()+2))
	var height:=line_height*(3.0 if wide else (1.0 if show_costs else 2.0))
	if cost_label.custom_minimum_size.y!=height:cost_label.custom_minimum_size.y=height
	var caption:=str(current.get("summary" if wide else "compact_summary","Choose a building and review its site."))
	if show_costs and not wide:
		var survey_caption:String=str(current.get("survey_compact",""))
		caption=survey_caption if not survey_caption.is_empty() else str(current.get("status",""))+" · "+caption.get_slice("\n",0)
	if cost_label.text!=caption:cost_label.text=caption

func _exit_tree()->void:
	if is_instance_valid(actions) and actions.get_parent()!=self:actions.queue_free()
