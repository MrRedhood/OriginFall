extends RefCounted
## Small presentation helpers shared by the existing farming and trade
## desks. No owner, clock, stock, search or command logic.
const UI=preload("res://game/ui/workbench_theme.gd")
const Art=preload("res://game/ui/colony_art.gd")
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
static var _citizen_reference:RegEx
static var _delivery_reference:RegEx
static var _carrier_reference:RegEx

static func band(parent:Container,caption:String,icon_key:String="")->Label:
	var panel:=PanelContainer.new()
	panel.add_theme_stylebox_override("panel",UI.box(Color("#285b57"),UI.CITY_BORDER,6,7,4))
	parent.add_child(panel)
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",5);panel.add_child(row)
	if not icon_key.is_empty():
		var icon:=TextureRect.new();icon.texture=Art.icon(icon_key,UI.CITY_PAPER);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.custom_minimum_size=Vector2(20,20)
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(icon)
	var label:=Label.new();label.text=caption;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color",UI.CITY_PAPER);label.add_theme_font_size_override("font_size",18)
	row.add_child(label);return label

static func details(parent:Container,caption:String="")->Label:
	var panel:=PanelContainer.new();panel.add_theme_stylebox_override("panel",UI.box(Color("#faf8ec"),UI.CITY_BORDER,6,7,5))
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL;parent.add_child(panel)
	var label:=Label.new();label.text=caption;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color",UI.CITY_INK);label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_child(label)
	# The caller explicitly controls this card's visibility alongside its
	# existing detail label when no owner data is available.
	return label

static func primary(button:Button)->void:
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:button.add_theme_color_override(key,UI.CITY_INK)
	button.add_theme_stylebox_override("normal",UI.box(Color("#c2ddcb"),Color("#80a99b"),8,7,5))
	for key in ["hover","pressed","hover_pressed"]:button.add_theme_stylebox_override(key,UI.box(Color("#b0d2c1"),Color("#6e9f90"),8,7,5))
	button.add_theme_stylebox_override("disabled",UI.box(Color("#e1e2d3"),UI.CITY_BORDER,8,7,5))

static func style_meter(bar:ProgressBar)->void:
	bar.add_theme_stylebox_override("background",UI.box(Color("#dce5d7"),UI.CITY_BORDER,4,0,0))
	bar.add_theme_stylebox_override("fill",UI.box(Color("#408477"),Color("#408477"),3,0,0))
	bar.show_percentage=false

static func meter(parent:Container,caption:String)->Dictionary:
	var box:=VBoxContainer.new();box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;box.add_theme_constant_override("separation",1);parent.add_child(box)
	var label:=Label.new();label.text=caption;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.add_theme_color_override("font_color",UI.CITY_INK);box.add_child(label)
	var bar:=ProgressBar.new();bar.max_value=1.0;bar.step=0.0;bar.custom_minimum_size.y=10;bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	style_meter(bar);box.add_child(bar)
	return {"box":box,"label":label,"bar":bar}

static func set_fraction(view:Dictionary,caption:String,numerator:float,denominator:float,show:bool=true)->void:
	if view.is_empty():return
	view.box.visible=show
	view.label.text=caption
	view.bar.value=clampf(numerator/denominator,0.0,1.0) if denominator>0 and is_finite(numerator) and is_finite(denominator) else 0.0

static func picker(picker_node:OptionButton)->void:
	picker_node.clip_text=true;picker_node.fit_to_longest_item=false
	picker_node.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS

# Human-readable serials preserve disambiguation while leaving exact stable
# IDs in metadata. Never invent a named entity or a new serial.
static func ordinal(id:String)->String:
	var normalized:=id.replace(":","-")
	var tail:=normalized.get_slice("-",normalized.get_slice_count("-")-1)
	return str(int(tail)) if tail.is_valid_int() and int(tail)>0 else ""

static func named_reference(name:String,id:String)->String:
	var suffix:=ordinal(id)
	return name if suffix.is_empty() else name+" #"+suffix

static func readable_log(value:String)->String:
	if _citizen_reference==null:
		_citizen_reference=RegEx.create_from_string("(?<![A-Za-z0-9-])(?:camp|born|immigrant)-([0-9]+)(?![A-Za-z0-9-])")
		_delivery_reference=RegEx.create_from_string("(?<![A-Za-z0-9-])HAUL-([0-9]+)(?![A-Za-z0-9-])")
		_carrier_reference=RegEx.create_from_string("(?<![A-Za-z0-9-])CARRIER-([0-9]+)(?![A-Za-z0-9-])")
	var out:=value
	# Preserve only known actual numeric identities, not the raw prefix.
	# Exact unresolved IDs remain in owner metadata; requirements stay text.
	for pair in [[_citizen_reference,"Citizen"],[_delivery_reference,"Delivery"],[_carrier_reference,"Carrier"]]:
		var matches:Array=pair[0].search_all(out)
		for i in range(matches.size()-1,-1,-1):
			var hit:RegExMatch=matches[i]
			out=out.substr(0,hit.get_start())+str(pair[1])+" #"+str(int(hit.get_string(1)))+out.substr(hit.get_end())
	return PlayerText.clean(out)
