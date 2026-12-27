extends Control
## Standalone main menu. Saved-world UI is metadata-only, not a simulation loader.
signal start_requested(seed: int, load_existing: bool)
signal exit_requested
const Storage = preload("res://game/ui/menu_storage.gd")
const GraphicsPanel = preload("res://game/scripts/preview_quality_panel.gd")
const INK := Color("#e9f0ec")
const MUTED := Color("#9bada7")
const TEAL := Color("#79c7ad")
const BG := Color("#101c1e")
const PANEL := Color("#1b2c2e")
const BORDER := Color("#35504d")
enum Page { HOME, PLAY, SETTINGS }
var storage := Storage.new()
var settings: Dictionary
var page := Page.HOME
var main_stack: VBoxContainer
var body: VBoxContainer
var scroll: ScrollContainer
var status: Label
var seed_editor: LineEdit
var start_button: Button
var pending_settings: Dictionary
var last_graphics_application: Dictionary = {}
var _built := false

func _ready() -> void:
	settings = storage.read_settings()
	storage.apply_audio(settings)
	last_graphics_application = storage.apply_graphics(settings, get_viewport())
	_build()
	show_home()

func _style(color: Color, border: Color, radius: int = 16) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.border_color = border
	b.set_border_width_all(1)
	b.set_corner_radius_all(radius)
	b.content_margin_left = 16
	b.content_margin_right = 16
	b.content_margin_top = 10
	b.content_margin_bottom = 10
	return b

func _apply_theme() -> void:
	var t := Theme.new()
	t.default_font_size = int(round(18.0 * float(settings.menu_scale)))
	t.set_color("font_color", "Label", INK)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK)
	t.set_color("font_focus_color", "Button", INK)
	t.set_stylebox("normal", "Button", _style(PANEL, BORDER))
	t.set_stylebox("hover", "Button", _style(Color("#29403e"), TEAL))
	t.set_stylebox("pressed", "Button", _style(Color("#36544e"), TEAL))
	var focus := _style(Color.TRANSPARENT, TEAL)
	focus.set_border_width_all(3)
	t.set_stylebox("focus", "Button", focus)
	t.set_stylebox("disabled", "Button", _style(Color("#192426"), Color("#243534")))
	t.set_color("font_disabled_color", "Button", Color("#657771"))
	t.set_stylebox("normal", "LineEdit", _style(PANEL, BORDER, 10))
	t.set_stylebox("focus", "LineEdit", _style(PANEL, TEAL, 10))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", MUTED)
	t.set_stylebox("panel", "PanelContainer", _style(PANEL, BORDER))
	theme = t

func _build() -> void:
	_apply_theme()
	var backdrop := ColorRect.new()
	backdrop.color = BG
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 26 if side in ["left", "right"] else 20)
	add_child(margin)
	main_stack = VBoxContainer.new()
	main_stack.add_theme_constant_override("separation", 12)
	margin.add_child(main_stack)
	# Scroll every page, including 1.5x accessibility text on small landscape screens.
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_stack.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	_built = true

func _clear() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	scroll.scroll_vertical = 0
	status = null
	seed_editor = null
	start_button = null

func _label(text_value: String, size: int = 18, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text_value
	l.add_theme_font_size_override("font_size", int(round(float(size) * float(settings.menu_scale))))
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _button(text_value: String, target: Callable, node_name: String = "") -> Button:
	var b := Button.new()
	if not node_name.is_empty():
		b.name = node_name
	b.text = text_value
	b.custom_minimum_size.y = maxf(60.0, 43.0 * float(settings.menu_scale))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if node_name in ["PlayButton", "StartNewButton", "SavePreferencesButton"]:
		b.add_theme_stylebox_override("normal", _style(Color("#2d594d"), Color("#75bca5")))
		b.add_theme_stylebox_override("hover", _style(Color("#3a6b5d"), TEAL))
		b.add_theme_stylebox_override("pressed", _style(Color("#25483d"), TEAL))
	b.pressed.connect(target)
	return b

func _card() -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(panel)
	var container := VBoxContainer.new()
	container.add_theme_constant_override("separation", 12)
	panel.add_child(container)
	return container

func _header(kicker: String, caption: String, subtitle: String) -> void:
	body.add_child(_label(kicker, 15, TEAL))
	body.add_child(_label(caption, 34))
	body.add_child(_label(subtitle, 17, MUTED))

func _back() -> void:
	body.add_child(_button("‹  Back", show_home, "BackButton"))

var exit_dialog:ConfirmationDialog
func _ask_exit()->void:
	if not is_instance_valid(exit_dialog):
		exit_dialog=ConfirmationDialog.new()
		exit_dialog.title="Exit OriginFall?"
		exit_dialog.dialog_text="Close the game and return to Android?"
		add_child(exit_dialog)
		exit_dialog.confirmed.connect(func():exit_requested.emit())
	exit_dialog.popup_centered()

func show_home() -> void:
	if not _built:
		return
	page = Page.HOME
	_clear()
	_header("O R I G I N F A L L", "Every world begins somewhere.", "A seed. A living world. A civilization shaped over time.")
	var card := _card()
	card.add_child(_button("Play", show_play, "PlayButton"))
	card.add_child(_button("Settings", show_settings, "SettingsButton"))
	card.add_child(_button("Exit", _ask_exit, "ExitButton"))
	body.add_child(_label("WORLD WORKBENCH   /   DEVELOPMENT BUILD", 12, MUTED))

func show_play() -> void:
	page = Page.PLAY
	_clear()
	_header("W O R L D S", "Choose a world", "Resume a saved world or generate a new one.")
	_back()
	var new_card := _card()
	new_card.add_child(_label("Start New", 23))
	new_card.add_child(_label("Leave the seed blank for a new world, or enter an exact nonzero signed integer seed.", 15, MUTED))
	seed_editor = LineEdit.new()
	seed_editor.name = "WorldSeed"
	seed_editor.placeholder_text = "Optional seed"
	seed_editor.max_length = 20
	seed_editor.custom_minimum_size.y = 54.0
	seed_editor.text_changed.connect(_validate_seed)
	new_card.add_child(seed_editor)
	start_button = _button("Start New", _start_new, "StartNewButton")
	new_card.add_child(start_button)
	status = _label("", 15, MUTED)
	new_card.add_child(status)
	body.add_child(_label("Saved worlds", 23))
	var listing: Dictionary = storage.list_worlds()
	if listing.truncated:
		body.add_child(_label("The saved-world list reached its safe display limit.", 14, MUTED))
	if listing.worlds.is_empty():
		body.add_child(_label("No saved worlds yet.", 16, MUTED))
	for record: Dictionary in listing.worlds:
		var c := _card()
		c.add_child(_label("World seed " + str(record.seed), 20))
		if record.current_available:
			var details := "Last recorded day " + str(record.day) if record.metadata_valid else "Save found • metadata unavailable"
			c.add_child(_label(details + " • compatibility checked on load", 14, MUTED))
		if record.previous_available:
			c.add_child(_label("Previous generation available — recovery checked on load", 14, MUTED))
		c.add_child(_button("Load World", _load_world.bind(int(record.seed)), "LoadSeed_" + str(record.seed)))

func _validate_seed(text_value: String) -> void:
	var valid := text_value.is_empty() or (storage.canonical_seed(text_value) and text_value != "0")
	start_button.disabled = not valid
	status.text = "" if valid else "Enter a nonzero signed integer seed (no spaces or leading zeros)."

func _start_new() -> void:
	if seed_editor == null:
		return
	var text_value := seed_editor.text
	if not text_value.is_empty() and (not storage.canonical_seed(text_value) or text_value == "0"):
		return
	var seed: int = text_value.to_int() if not text_value.is_empty() else int(Time.get_unix_time_from_system()) * 1000000 + int(randi() % 1000000)
	if storage.save_exists(seed):
		status.text = "This seed already has a saved generation. Use Load World, or choose another seed."
		return
	start_requested.emit(seed, false)

func _load_world(seed: int) -> void:
	if not storage.has_load_candidate(seed):
		status.text = "No nonempty saved generation is available. Return and refresh the list."
		return
	start_requested.emit(seed, true)

func show_settings() -> void:
	page = Page.SETTINGS
	_clear()
	pending_settings = settings.duplicate(true)
	_header("P R E F E R E N C E S", "Make it yours", "These preferences are saved on this device.")
	_back()
	var audio_card := _card()
	var volume_label := _label("Master volume: %d%%" % roundi(float(settings.master_volume) * 100.0), 20)
	audio_card.add_child(volume_label)
	var slider := HSlider.new()
	slider.name = "MasterVolume"
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.05
	slider.value = float(settings.master_volume)
	slider.custom_minimum_size.y = 42
	slider.value_changed.connect(func(value: float): pending_settings.master_volume = value; volume_label.text = "Master volume: %d%%" % roundi(value * 100.0))
	audio_card.add_child(slider)
	audio_card.add_child(_label("Applies to the game's master audio bus.", 14, MUTED))
	var access_card := _card()
	access_card.add_child(_label("Menu text size", 20))
	var scale := OptionButton.new()
	scale.name = "MenuScale"
	scale.custom_minimum_size.y = 52
	for value in [1.0, 1.25, 1.5]:
		scale.add_item("%d%%" % roundi(value * 100.0))
	scale.selected = [1.0, 1.25, 1.5].find(float(settings.menu_scale))
	scale.item_selected.connect(func(index: int): pending_settings.menu_scale = [1.0, 1.25, 1.5][index])
	access_card.add_child(scale)
	access_card.add_child(_label("Larger text in these menus; does not change world rendering.", 14, MUTED))
	var graphics_card := _card()
	var graphics_panel := GraphicsPanel.new()
	graphics_panel.name = "GraphicsPreferences"
	graphics_panel.set_preferences(storage.graphics_preferences(settings))
	graphics_panel.preferences_changed.connect(func(value: Dictionary): pending_settings.graphics = value.duplicate(true))
	graphics_card.add_child(graphics_panel)
	# The shared graphics panel's explicit title/caption sizes follow the menu
	# accessibility scale just like the rest of this page.
	for label in graphics_panel.find_children("*", "Label", true, false):
		if label.has_theme_font_size_override("font_size"):
			label.add_theme_font_size_override("font_size", roundi(float(label.get_theme_font_size("font_size"))*float(settings.menu_scale)))
	body.add_child(_button("Save Preferences", _commit_settings, "SavePreferencesButton"))
	status = _label("", 15, TEAL)
	body.add_child(status)

func _commit_settings() -> void:
	if not storage.write_settings(pending_settings):
		status.text = "Preferences could not be saved. Try again."
		return
	settings = pending_settings.duplicate(true)
	storage.apply_audio(settings)
	last_graphics_application = storage.apply_graphics(settings, get_viewport())
	_apply_theme()
	show_settings()
	status.text = "Preferences saved." if last_graphics_application.get("viewport_applied",false) else "Preferences saved. The world will reapply graphics scaling when opened."

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _built and is_visible_in_tree():
		if page == Page.HOME:_ask_exit()
		else:show_home()
