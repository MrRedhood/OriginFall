extends RefCounted
## Presentation-only palette and per-surface density. No simulation dependencies.
const INK := Color("#e9f0ec")
const MUTED := Color("#9bada7")
const TEAL := Color("#79c7ad")
const BG := Color("#101c1e")
const PANEL := Color("#1b2c2e")
const BORDER := Color("#35504d")
const WORLD_PANEL := Color("#172b2e")
const WORLD_BORDER := Color("#82b5a1")
const SUCCESS := Color("#e6f4e2")
const WARNING := Color("#ffd6a6")
const OUTLINE := Color("#17282b")
const ACCENT := Color("#a4d8c9")
const DISABLED_INK := Color("#82918b")
const HOVER := Color("#29403e")
const PRESSED := Color("#36544e")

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
		t.set_stylebox("disabled",kind,button_box(Color("#192426"),Color("#243534"),menu))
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
	button.add_theme_stylebox_override("normal",button_box(Color("#2d594d"),Color("#75bca5"),true))
	button.add_theme_stylebox_override("hover",button_box(Color("#3a6b5d"),TEAL,true))
	button.add_theme_stylebox_override("pressed",button_box(Color("#25483d"),TEAL,true))
