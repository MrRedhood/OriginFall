extends RefCounted
## Original warm charcoal, timber and parchment city-builder palette. Presentation-only. No simulation dependencies.
const INK := Color("#f1e9d7")
const MUTED := Color("#bcb19c")
const TEAL := Color("#d5bd83")
const BG := Color("#252720")
const PANEL := Color("#37362c")
const BORDER := Color("#685b45")
const WORLD_PANEL := Color("#302e25")
const WORLD_BORDER := Color("#b7a17c")
const SUCCESS := Color("#daf0cf")
const WARNING := Color("#ffd6a6")
const OUTLINE := Color("#29271f")
const ACCENT := Color("#ecd6a5")
const DISABLED_INK := Color("#a19685")
const HOVER := Color("#4c4436")
const PRESSED := Color("#67553d")

static func box(color:Color, border:Color, radius:int, horizontal:float, vertical:float)->StyleBoxFlat:
	var b:=StyleBoxFlat.new()
	b.bg_color=color;b.border_color=border
	b.set_border_width_all(1);b.set_corner_radius_all(radius)
	b.content_margin_left=horizontal;b.content_margin_right=horizontal
	b.content_margin_top=vertical;b.content_margin_bottom=vertical
	return b

static func panel_box(horizontal:float=12.0,vertical:float=10.0,radius:int=12)->StyleBoxFlat:
	return box(WORLD_PANEL,WORLD_BORDER,radius,horizontal,vertical)

static func button_box(color:Color,border:Color,menu:bool)->StyleBoxFlat:
	return box(color,border,16 if menu else 8,16.0 if menu else 7.0,10.0 if menu else 5.0)

static func create(menu:bool,menu_scale:float=1.0)->Theme:
	var t:=Theme.new()
	# Menu accessibility already scales explicit labels and scrolls each page.
	# Fixed-coordinate developer world controls retain compact 16px typography.
	t.default_font_size=roundi(18.0*menu_scale) if menu else 16
	t.set_color("font_color","Label",INK)
	t.set_color("default_color","RichTextLabel",INK)
	t.set_color("font_selected_color","RichTextLabel",BG)
	t.set_color("selection_color","RichTextLabel",TEAL)
	for kind in ["Button","OptionButton","CheckButton","CheckBox"]:
		for name in ["font_color","font_pressed_color","font_hover_color","font_focus_color","font_hover_pressed_color"]:
			t.set_color(name,kind,INK)
		t.set_color("font_disabled_color",kind,DISABLED_INK)
		t.set_stylebox("normal",kind,button_box(PANEL,BORDER,menu))
		t.set_stylebox("hover",kind,button_box(HOVER,TEAL,menu))
		t.set_stylebox("pressed",kind,button_box(PRESSED,TEAL,menu))
		t.set_stylebox("hover_pressed",kind,button_box(PRESSED,TEAL,menu))
		t.set_stylebox("disabled",kind,button_box(Color("#302e28"),Color("#4b4439"),menu))
		var focus:=button_box(Color.TRANSPARENT,TEAL,menu)
		focus.set_border_width_all(2 if not menu else 3)
		t.set_stylebox("focus",kind,focus)
	for name in ["normal","focus","read_only"]:
		t.set_stylebox(name,"LineEdit",box(PANEL,TEAL if name=="focus" else BORDER,10,16.0 if menu else 7.0,10.0 if menu else 5.0))
	t.set_color("font_color","LineEdit",INK)
	t.set_color("font_uneditable_color","LineEdit",DISABLED_INK)
	t.set_color("font_placeholder_color","LineEdit",MUTED)
	t.set_color("caret_color","LineEdit",TEAL)
	t.set_color("font_selected_color","LineEdit",BG)
	t.set_color("selection_color","LineEdit",TEAL)
	t.set_stylebox("panel","PanelContainer",box(PANEL,BORDER,16,16,10) if menu else panel_box())
	# PopupMenu is a Window, not a Control. Explicit theme entries also work
	# when a popup is embedded by the owning viewport.
	t.set_stylebox("panel","PopupMenu",box(WORLD_PANEL,WORLD_BORDER,8,6,6))
	t.set_stylebox("hover","PopupMenu",box(HOVER,TEAL,6,5,4))
	t.set_color("font_color","PopupMenu",INK)
	t.set_color("font_hover_color","PopupMenu",INK)
	t.set_color("font_disabled_color","PopupMenu",DISABLED_INK)
	t.set_color("font_accelerator_color","PopupMenu",MUTED)
	t.set_stylebox("panel","ItemList",box(PANEL,BORDER,8,6,5))
	for name in ["selected","selected_focus"]:
		t.set_stylebox(name,"ItemList",box(HOVER,TEAL,6,4,3))
	t.set_color("font_color","ItemList",INK)
	t.set_color("font_selected_color","ItemList",INK)
	return t

static func apply_primary(button:Button)->void:
	button.add_theme_stylebox_override("normal",button_box(Color("#4c5940"),Color("#c7b889"),true))
	button.add_theme_stylebox_override("hover",button_box(Color("#61734c"),TEAL,true))
	button.add_theme_stylebox_override("pressed",button_box(Color("#3b4a32"),TEAL,true))

# Current city-builder style: original cream/sea-glass panels with a
# dark readable ink. Separate from historical native and recovery themes.
const CITY_INK:=Color("#254647")
const CITY_MUTED:=Color("#52665c")
const CITY_PAPER:=Color("#f2f1df")
const CITY_BORDER:=Color("#94b4a7")
const CITY_GOOD:=Color("#2e6845")
const CITY_WARN:=Color("#884318")
static func city_panel(horizontal:float=12,vertical:float=10)->StyleBoxFlat:
	return box(CITY_PAPER,CITY_BORDER,11,horizontal,vertical)

static func create_city()->Theme:
	var t:=create(false)
	for kind in ["Label","Button","OptionButton","CheckButton","CheckBox","LineEdit","ItemList","PopupMenu"]:
		for key in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","font_selected_color"]:
			t.set_color(key,kind,CITY_INK)
		t.set_color("font_disabled_color",kind,CITY_MUTED)
	t.set_color("default_color","RichTextLabel",CITY_INK)
	t.set_color("font_selected_color","RichTextLabel",CITY_INK)
	t.set_color("selection_color","RichTextLabel",Color("#c5ddce"))
	t.set_color("font_placeholder_color","LineEdit",CITY_MUTED)
	t.set_color("font_uneditable_color","LineEdit",CITY_MUTED)
	t.set_color("selection_color","LineEdit",Color("#c5ddce"))
	t.set_color("caret_color","LineEdit",CITY_INK)
	for kind in ["Button","OptionButton","CheckButton","CheckBox"]:
		t.set_stylebox("normal",kind,box(Color("#e0eddf"),CITY_BORDER,8,7,5))
		t.set_stylebox("disabled",kind,box(Color("#e1e2d3"),CITY_BORDER,8,7,5))
		for key in ["hover","pressed","hover_pressed","focus"]:
			t.set_stylebox(key,kind,box(Color("#c5ddce"),CITY_BORDER,8,7,5))
	for key in ["normal","focus","read_only"]:
		t.set_stylebox(key,"LineEdit",box(Color("#faf8ec"),CITY_BORDER,8,7,5))
	t.set_stylebox("panel","PanelContainer",city_panel())
	t.set_stylebox("panel","AcceptDialog",city_panel(8,8))
	t.set_stylebox("panel","PopupMenu",city_panel(6,6))
	t.set_stylebox("hover","PopupMenu",box(Color("#c5ddce"),CITY_BORDER,6,5,4))
	t.set_stylebox("panel","ItemList",box(Color("#faf8ec"),CITY_BORDER,8,6,5))
	for key in ["selected","selected_focus"]:t.set_stylebox(key,"ItemList",box(Color("#c5ddce"),CITY_BORDER,5,4,3))
	return t
