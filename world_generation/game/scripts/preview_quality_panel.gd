extends VBoxContainer
## UI only. It proposes preferences, caller persists validated copy; no world
## authority retained and no application state modified by selecting an option.
signal preferences_changed(preferences:Dictionary)
const Profiles=preload("res://game/scripts/preview_quality_profiles.gd")
var selected:=Profiles.default_preferences()
var profile_choice:OptionButton
var fps_choice:OptionButton
var auto_choice:CheckButton
var profile_title:Label
var description:Label
var _built:=false

func _ready()->void:
	if _built:return
	_built=true
	add_theme_constant_override("separation",8)
	var title:=Label.new()
	title.text="Graphics quality"
	profile_title=title
	title.add_theme_font_size_override("font_size",20)
	add_child(title)
	profile_choice=OptionButton.new()
	profile_choice.name="GraphicsProfile"
	profile_choice.custom_minimum_size.y=52
	for id in Profiles.PROFILE_ORDER:
		profile_choice.add_item(str(Profiles.describe(id).label))
	profile_choice.item_selected.connect(_profile_selected)
	add_child(profile_choice)
	description=Label.new()
	description.name="GraphicsDescription"
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	add_child(description)
	auto_choice=CheckButton.new();auto_choice.name="AutoGraphicsQuality";auto_choice.text="Auto quality"
	auto_choice.custom_minimum_size.y=60
	auto_choice.tooltip_text="Starts in Performance; the selected tier is the maximum. Only visuals adapt."
	auto_choice.toggled.connect(_auto_selected);add_child(auto_choice)
	var fps_title:=Label.new()
	fps_title.text="Frame rate cap"
	add_child(fps_title)
	fps_choice=OptionButton.new()
	fps_choice.name="FrameRateCap"
	fps_choice.custom_minimum_size.y=52
	for cap in Profiles.FPS_CAPS:
		fps_choice.add_item("%d FPS"%cap)
	fps_choice.item_selected.connect(_fps_selected)
	add_child(fps_choice)
	var caption:=Label.new()
	caption.text="The cap is a maximum, not a guaranteed frame rate. Lower settings may reduce heat and battery use. World time and simulation events are unchanged."
	caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_font_size_override("font_size",14)
	add_child(caption)
	_refresh()

func set_preferences(raw:Variant)->void:
	selected=Profiles.normalize(raw)
	if _built:_refresh()

func preferences()->Dictionary:
	return selected.duplicate(true)

func _refresh()->void:
	profile_choice.select(Profiles.PROFILE_ORDER.find(selected.profile))
	fps_choice.select(Profiles.FPS_CAPS.find(selected.fps_cap))
	auto_choice.set_pressed_no_signal(Profiles.automatic(selected))
	profile_title.text="Maximum graphics quality" if Profiles.automatic(selected) else "Graphics quality"
	description.text=Profiles.describe(selected.profile).description
	if Profiles.automatic(selected):
		description.text+=" Auto starts in Performance and may recover to this maximum only after sustained stable frames. Simulation detail and time never change."

func _auto_selected(enabled:bool)->void:
	selected=Profiles.with_auto(selected,enabled)
	_refresh()
	preferences_changed.emit(preferences())

func _profile_selected(index:int)->void:
	if index<0 or index>=Profiles.PROFILE_ORDER.size():return
	selected.profile=Profiles.PROFILE_ORDER[index]
	_refresh()
	preferences_changed.emit(preferences())

func _fps_selected(index:int)->void:
	if index<0 or index>=Profiles.FPS_CAPS.size():return
	selected.fps_cap=Profiles.FPS_CAPS[index]
	_refresh()
	preferences_changed.emit(preferences())
