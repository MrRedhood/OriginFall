extends PanelContainer
## A temporary dock while choosing the first independent settlement.
const Palette=preload("res://game/ui/workbench_theme.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var confirm:=Button.new()
var reset_site:=Button.new()
var hint:=Label.new()
var heading:=Label.new()

func configure(parent:Control,accept:Callable,reset:Callable)->void:
	name="CampPlacement"
	parent.add_child(self)
	var surface:=Palette.box(Art.PAPER,Color("#72ac96"),14,12,8)
	surface.set_border_width_all(2)
	surface.shadow_size=6
	surface.shadow_color=Color("#142d3166")
	add_theme_stylebox_override("panel",surface)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",10)
	add_child(row)
	var words:=VBoxContainer.new()
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	words.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	for label in [heading,hint]:
		label.clip_text=true
		label.add_theme_color_override("font_color",Art.INK)
		words.add_child(label)
	heading.text="Choose a site for 30 settlers"
	reset_site.text="Reset site"
	reset_site.pressed.connect(reset)
	confirm.name="PlaceCampfire"
	confirm.text="Place marker"
	confirm.tooltip_text="Founding settlement marker only. Build actual shelter, heating and storage separately."
	confirm.pressed.connect(accept)
	for button in [reset_site,confirm]:
		row.add_child(button)
		var normal:=Art.GOLD if button==confirm else Color("#d5e6d5")
		button.add_theme_stylebox_override("normal",Palette.box(normal,Art.SEA,10,12,4))
		for state in ["hover","focus","pressed"]:
			button.add_theme_stylebox_override(state,Palette.box(Color("#a9d8c4"),Art.SEA,10,12,4))
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			button.add_theme_color_override(state,Art.INK)
	display("Preparing terrain…")
	parent.resized.connect(_layout)
	_layout()

func display(reason:String)->void:
	confirm.disabled=not reason.is_empty()
	hint.text=reason if confirm.disabled else "Drag or tap to move the marker"
	hint.add_theme_color_override("font_color",Color("#973f31") if confirm.disabled else Art.SEA)

func _layout()->void:
	var root:=get_parent() as Control
	var safe:=Geometry.safe_edges(root,Vector4(10,8,10,10))
	var scale:=maxf(.4,Geometry.screen_from_local(root).y.length())
	var width:=minf(880,root.size.x-safe.x-safe.z)
	var font:=clampi(roundi(14/scale),15,32)
	heading.add_theme_font_size_override("font_size",font+2)
	hint.add_theme_font_size_override("font_size",font)
	for button in [confirm,reset_site]:
		button.custom_minimum_size.y=clampf(48/scale,48,128)
		button.add_theme_font_size_override("font_size",font)
	reset_site.text="Reset" if width<font*42 else "Reset site"
	size=Vector2(width,get_combined_minimum_size().y)
	position=Vector2(safe.x+(root.size.x-safe.x-safe.z-width)*.5,root.size.y-safe.w-size.y)
