extends Control
const Camp=preload("res://game/scripts/settler_camp.gd")
const ClimateScenarios=preload("res://game/scripts/virtual_world_environment.gd")
const StartPresets=preload("res://game/scripts/virtual_start_presets.gd")
# Geographic preview owns terrain/flora dependencies. Existing save
# browsing and Home must never eagerly compile the separate survey.
const SETUP_PANEL_PATH="res://game/ui/world_setup_panel.gd"
const SETUP_PREVIEW_PATH="res://game/scripts/world_setup_preview.gd"
const ScreenGeometry=preload("res://game/scripts/physical_screen_geometry.gd")
## Standalone main menu. Saved-world UI is metadata-only, not a simulation loader.
signal start_requested(seed: int, load_existing: bool)
signal preferences_saved(settings: Dictionary)
signal world_settings_closed
signal exit_requested
signal native_requested
signal native_mapped_requested
signal native_seeded_requested
const NativeSession=preload("res://game/scripts/originai_canonical_session.gd")
const Storage = preload("res://game/ui/menu_storage.gd")
const GraphicsPanel = preload("res://game/scripts/preview_quality_panel.gd")
const UI = preload("res://game/ui/workbench_theme.gd")
const SeasonalBackdrop=preload("res://game/ui/seasonal_menu_backdrop.gd")
const ScenicDisplay=preload("res://game/ui/scenic_settlement_display.gd")
const Emblem=preload("res://game/ui/originfall_emblem.gd")
const CITY_ART_PATH="res://game/ui/loading_city.webp"
const INK := UI.INK
const MUTED := UI.MUTED
const TEAL := UI.TEAL
const BG := UI.BG
enum Page { HOME, PLAY, SETTINGS, SETUP }
var storage := Storage.new()
var settings: Dictionary
var page := Page.HOME
var main_stack: VBoxContainer
var body: VBoxContainer
var scroll: ScrollContainer
var status: Label
var seed_editor: LineEdit
var start_button: Button
var difficulty_picker:OptionButton
var climate_picker:OptionButton
var opening_hint:Label
var pending_settings: Dictionary
var _world_settings:=false
var last_graphics_application: Dictionary = {}
var _built := false
var _margin:MarginContainer
var _nav:HBoxContainer
var _footer:BoxContainer
var _responsive_rows:Array[Dictionary]=[]
var _layout_pending:=false
var _home_flow:BoxContainer
var _home_hero:PanelContainer
var _home_actions:PanelContainer
var _saved_heading:Label
var _saved_section:VBoxContainer
var _play_jump:Button
var _setup_panel
var _setup_request:Dictionary={}
var _setup_pending:Dictionary={}
var _setup_script_loading:=false
var _setup_request_started:=false
var _city_art:TextureRect
var _city_art_scheduled:=false
var _seasonal_backdrop
var _city_scrim:TextureRect
var _home_wordmark:Label
var _home_emblem:Control
var _home_tagline:Label
var _scenic_display:Control
var _continue_seed:int=0
const GOLD:=Color("#d8bb85")
const BASE_TOUCH:=60.0

func _ready() -> void:
	settings = storage.read_settings()
	storage.apply_audio(settings)
	last_graphics_application = storage.apply_graphics(settings, get_viewport())
	_build()
	show_home()
	set_process(false)

func _apply_theme() -> void:
	theme = UI.create(true,float(settings.menu_scale))

func _build() -> void:
	_apply_theme()
	# The authored loading render is a fast first-paint fallback and the
	# static backdrop on subpages, with the 3D flyover deferred to Home.
	var base:=ColorRect.new()
	base.color=Color("#253e3c")
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(base)
	_city_art=TextureRect.new();_city_art.name="CityMenuArt"
	_city_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_city_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_city_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_city_art.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(_city_art)
	# Art is loaded on the main thread after the first menu frame. Bootstrap
	# already requests this exact file, so normal entry can reuse the cache.
	_request_city_art()
	_scenic_display=ScenicDisplay.new();_scenic_display.name="ScenicTownFlyover"
	_scenic_display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(_scenic_display)
	_seasonal_backdrop=SeasonalBackdrop.new();_seasonal_backdrop.name="MenuSeason"
	_seasonal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_seasonal_backdrop)
	_city_scrim=TextureRect.new();_city_scrim.name="ReadableMenuScrim"
	_city_scrim.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_city_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_city_scrim.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(_city_scrim)
	# Pause all ornaments whenever the menu is hidden behind an active world.
	visibility_changed.connect(_refresh_backdrop)
	_margin=MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)
	main_stack=VBoxContainer.new()
	main_stack.add_theme_constant_override("separation",10)
	_margin.add_child(main_stack)
	_nav=HBoxContainer.new()
	_nav.add_theme_constant_override("separation",12)
	main_stack.add_child(_nav);_nav.hide()
	# All content remains scrollable at accessibility scales. Navigation and
	# page feedback remain reachable even at the bottom of a long save list.
	scroll=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	main_stack.add_child(scroll)
	scroll.resized.connect(_queue_layout)
	body=VBoxContainer.new()
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	body.size_flags_vertical=Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",12)
	scroll.add_child(body)
	_footer=BoxContainer.new()
	_footer.add_theme_constant_override("separation",8)
	main_stack.add_child(_footer);_footer.hide()
	resized.connect(_queue_layout)
	_built=true
	_adapt_layout()

func _request_city_art()->void:
	if _city_art_scheduled or _city_art.texture!=null or not is_inside_tree():return
	_city_art_scheduled=true
	get_tree().process_frame.connect(_load_city_art,CONNECT_ONE_SHOT)

func _load_city_art()->void:
	_city_art_scheduled=false
	if not is_inside_tree() or not is_visible_in_tree() or _world_settings:return
	if ResourceLoader.exists(CITY_ART_PATH):
		_city_art.texture=ResourceLoader.load(CITY_ART_PATH,"Texture2D") as Texture2D

func _refresh_backdrop()->void:
	if not is_instance_valid(_seasonal_backdrop):return
	var is_home:=page==Page.HOME and is_visible_in_tree()
	_seasonal_backdrop.visible=is_home
	if is_instance_valid(_scenic_display):_scenic_display.set_active(is_home,_seasonal_backdrop.season_index)
	if not is_visible_in_tree() or _world_settings:
		# Release the decoded backdrop while the city is running on mobile.
		_city_art.texture=null;_city_scrim.texture=null
		return
	_request_city_art()
	if is_home:
		_city_art.modulate=_seasonal_backdrop.scene_tint()
	else:
		_city_art.modulate=Color.WHITE
	# Darken only upper title/lower edge on Home; other pages retain the
	# high-contrast original controls with a uniform scrim behind them.
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.0,0.32,0.60,1.0])
	gradient.colors=PackedColorArray([Color(0.03,0.075,0.06,0.67),Color(0.03,0.075,0.06,0.31),Color(0.03,0.075,0.06,0.10),Color(0.03,0.075,0.06,0.0)]) if is_home else PackedColorArray([Color(0.035,0.075,0.075,0.88),Color(0.035,0.075,0.075,0.83),Color(0.035,0.075,0.075,0.83),Color(0.035,0.075,0.075,0.88)])
	var texture:=GradientTexture2D.new();texture.gradient=gradient;texture.width=64;texture.height=8
	texture.fill_from=Vector2(0,0);texture.fill_to=Vector2(1,0)
	_city_scrim.texture=texture

func _queue_layout()->void:
	if _layout_pending:return
	_layout_pending=true
	_adapt_layout.call_deferred()

func _adapt_layout()->void:
	_layout_pending=false
	if not is_instance_valid(_margin):return
	var safe:=ScreenGeometry.safe_edges(self,Vector4(18,14,18,14))
	var cinematic_home:=page==Page.HOME and size.y*ScreenGeometry.screen_from_local(self).y.length()>=600.0
	if cinematic_home:safe.y=maxf(safe.y,size.y*.12)
	var edges:Dictionary={"left":ceili(safe.x),"top":ceili(safe.y),"right":ceili(safe.z),"bottom":ceili(safe.w)}
	for side in edges:_margin.add_theme_constant_override("margin_"+side,int(edges[side]))
	var usable:=maxf(0,size.x-float(edges.left)-float(edges.right))
	for entry in _responsive_rows:
		var row:BoxContainer=entry.row
		if is_instance_valid(row):
			row.vertical=usable<float(entry.threshold)*float(settings.menu_scale)
	_footer.vertical=usable<580.0*float(settings.menu_scale)
	# Keep three main actions over the left edge of the landscape, with
	# all of the right-hand scenic area available at landscape sizes.
	if is_instance_valid(_home_flow) and is_instance_valid(_home_hero) and is_instance_valid(_home_actions):
		_home_flow.move_child(_home_actions,0)
		_home_hero.visible=not _home_flow.vertical
		_home_actions.size_flags_horizontal=Control.SIZE_EXPAND_FILL if _home_flow.vertical else Control.SIZE_SHRINK_BEGIN
		_home_actions.custom_minimum_size.x=0.0 if _home_flow.vertical else clampf(usable*0.31,190.0,float(345.0)*float(settings.menu_scale))
		if is_instance_valid(_home_wordmark):
			_home_wordmark.add_theme_font_size_override("font_size",roundi(clampf(minf(usable*0.065,size.y*.12),26,86)*float(settings.menu_scale)))
		if is_instance_valid(_home_emblem):_home_emblem.custom_minimum_size=Vector2(126,71) if cinematic_home else Vector2(100,55)
		_home_actions.size_flags_vertical=Control.SIZE_SHRINK_BEGIN if cinematic_home else Control.SIZE_SHRINK_CENTER
		if is_instance_valid(_home_tagline):_home_tagline.visible=size.y>=400
	for control in find_children("*","BaseButton",true,false):
		if control is Button:
			control.custom_minimum_size.y=maxf(control.custom_minimum_size.y,_touch_height())
	# The cinematic home has just three actions and Exit. Its 48px hit
	# floor and 12px label floor remain physical at the compact UI scale.
	# Recompute on resize so wide screens do not inherit a larger compact
	# logical minimum; the rest of the menu keeps its prior layout.
	if page==Page.HOME:
		var physical_scale:=maxf(.01,ScreenGeometry.screen_from_local(self).y.length())
		var home_touch:=maxf(_touch_height(),48.0/physical_scale)
		var home_font:=maxi(roundi(20.0*float(settings.menu_scale)),ceili(12.0/physical_scale))
		for node_name in ["ContinueButton","SettingsButton","PlayButton","ExitButton"]:
			var home_button:=find_child(node_name,true,false) as Button
			if is_instance_valid(home_button):
				home_button.custom_minimum_size.y=home_touch
				home_button.add_theme_font_size_override("font_size",home_font)
				if node_name=="ExitButton":home_button.custom_minimum_size.x=home_touch
	for control in find_children("*","LineEdit",true,false):
		control.custom_minimum_size.y=maxf(control.custom_minimum_size.y,_touch_height())
	# Native dropdowns are shorter than the ordinary menu buttons unless the
	# rows carry their own separation. Preserve physical touch comfort.
	for picker in [difficulty_picker,climate_picker]:
		if is_instance_valid(picker):
			var popup:PopupMenu=picker.get_popup()
			popup.add_theme_font_size_override("font_size",roundi(18.0*float(settings.menu_scale)))
			popup.add_theme_constant_override("v_separation",ceili(_touch_height()))
	if is_instance_valid(_setup_panel):_setup_panel.refresh_touch_floor(_touch_height())
	# Small centered nav buttons must keep their physical width as well as
	# height at 75% scale; recompute rather than retaining a larger resize.
	var back:=_nav.get_node_or_null("BackButton") as Button
	if is_instance_valid(back):back.custom_minimum_size.x=maxf(100.0,_touch_height())
	if is_instance_valid(_play_jump):_play_jump.custom_minimum_size.x=maxf(125.0*float(settings.menu_scale),_touch_height())
	# A short saved-world list must still be able to align its heading at
	# the top of the scroll viewport when the player presses Saves.
	if is_instance_valid(_saved_section) and scroll.size.y>0:
		var wanted:=scroll.size.y
		if not is_equal_approx(_saved_section.custom_minimum_size.y,wanted):_saved_section.custom_minimum_size.y=wanted

func _touch_height()->float:
	var canvas_scale:=ScreenGeometry.screen_from_local(self).y.length()
	var required:=maxf(BASE_TOUCH,44.0/canvas_scale) if canvas_scale>0.01 else BASE_TOUCH
	if OS.get_name()=="Android":
		var dpi:=float(DisplayServer.screen_get_dpi())
		if dpi>=100 and dpi<=1000 and canvas_scale>0.01:
			# Approximate Android 48dp from display density and physical canvas
			# scale. The conservative logical floor still applies if unavailable.
			required=maxf(required,48.0*dpi/160.0/canvas_scale)
	return clampf(required,BASE_TOUCH,134.0)

func _clear_container(container:Container)->void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func _clear() -> void:
	_setup_panel=null;_setup_request.clear();_setup_pending.clear()
	_responsive_rows.clear()
	_home_flow=null;_home_hero=null;_home_actions=null;_home_wordmark=null;_home_emblem=null;_home_tagline=null
	_saved_heading=null;_saved_section=null;_play_jump=null
	_clear_container(body);_clear_container(_nav);_clear_container(_footer)
	_nav.hide();_footer.hide()
	scroll.scroll_vertical=0
	status=null;seed_editor=null;start_button=null;difficulty_picker=null;climate_picker=null;opening_hint=null
	_refresh_backdrop()

func _flow(parent:Container,threshold:float=780.0)->BoxContainer:
	var row:=BoxContainer.new()
	row.add_theme_constant_override("separation",12)
	row.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(row)
	_responsive_rows.append({"row":row,"threshold":threshold})
	return row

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
	b.add_theme_font_size_override("font_size",roundi(20.0*float(settings.menu_scale)))
	b.custom_minimum_size.y = maxf(_touch_height(),43.0*float(settings.menu_scale))
	b.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	b.clip_text=false
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if node_name in ["PlayButton", "MapSetupButton", "StartPreparedWorld", "SavePreferencesButton", "NativeSettlementButton"]:
		UI.apply_primary(b)
	b.pressed.connect(target)
	return b

func _card(parent:Container=null,accent:bool=false) -> VBoxContainer:
	var panel:=PanelContainer.new()
	panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel",UI.box(Color("#353b2c") if accent else Color("#37332a"),Color("#b7a17c") if accent else UI.BORDER,14,18,14))
	(body if parent==null else parent).add_child(panel)
	var col:=VBoxContainer.new()
	col.add_theme_constant_override("separation",10)
	panel.add_child(col)
	return col

func _tag(parent:Container,text_value:String,color:Color=GOLD)->void:
	var label:=_label(text_value,13,color)
	parent.add_child(label)

func _page_header(kicker:String,title:String,subtitle:String,to_worlds:bool=false)->void:
	_nav.show()
	var back:=_button("‹  Back to game" if _world_settings else "‹  Back",_request_world_settings_close if _world_settings else show_play if to_worlds else show_home,"BackButton")
	back.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	back.custom_minimum_size.x=100
	_nav.add_child(back)
	var heading:=VBoxContainer.new()
	heading.add_theme_constant_override("separation",2)
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_nav.add_child(heading)
	heading.add_child(_label(kicker,12,GOLD))
	heading.add_child(_label(title,28))
	body.add_child(_label(subtitle,15,MUTED))

func _page_feedback(text_value:String="")->void:
	_footer.show()
	status=_label(text_value,14,MUTED)
	status.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	status.custom_minimum_size.y=22
	_footer.add_child(status)

var exit_dialog:ConfirmationDialog
func _ask_exit()->void:
	if not is_instance_valid(exit_dialog):
		exit_dialog=ConfirmationDialog.new()
		exit_dialog.title="Exit OriginFall?"
		exit_dialog.dialog_text="Close the game and return to Android?"
		add_child(exit_dialog)
		exit_dialog.confirmed.connect(func():exit_requested.emit())
	exit_dialog.popup_centered()

func _continue_latest()->void:
	# Same bounded metadata-only list used by the world selection page.
	# The actual restore authority still validates every generation.
	if _continue_seed==0 or not storage.has_load_candidate(_continue_seed):
		if is_instance_valid(status):
			status.text="No saved settlement is available. Start a new game.";status.show()
		return
	_load_world(_continue_seed)

func _home_action(text_value:String,target:Callable,node_name:String,primary:bool=false)->Button:
	var b:=_button(text_value,target,node_name)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(state,Color("#3d5141"))
	b.add_theme_color_override("font_disabled_color",Color("#65746a"))
	var normal:=Color("#f6e6b9") if primary else Color("#f5efdc")
	var box:=UI.box(normal,Color("#d8c099"),9,16,7)
	box.shadow_color=Color(0.08,0.13,0.09,.35);box.shadow_size=4;box.shadow_offset=Vector2(0,3)
	b.add_theme_stylebox_override("normal",box)
	for state in ["hover","pressed","hover_pressed"]:
		b.add_theme_stylebox_override(state,UI.box(Color("#e9dab0"),Color("#b7a27a"),9,16,7))
	b.add_theme_stylebox_override("disabled",UI.box(Color("#d7d9c8"),Color("#bcc6b4"),9,16,7))
	return b

func show_home() -> void:
	if not _built:return
	page=Page.HOME
	_clear()
	_seasonal_backdrop.choose_season();_refresh_backdrop()
	_nav.show()
	var brand:=HBoxContainer.new()
	brand.add_theme_constant_override("separation",3)
	brand.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_nav.add_child(brand)
	_home_emblem=Emblem.new();_home_emblem.name="OriginFallSettlementCrest"
	_home_emblem.custom_minimum_size=Vector2(100,55)
	_home_emblem.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	brand.add_child(_home_emblem)
	var title_column:=VBoxContainer.new()
	title_column.add_theme_constant_override("separation",0)
	title_column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	brand.add_child(title_column)
	_home_wordmark=_label("OriginFall",54,Color("#fff0c9"))
	_home_wordmark.name="GameWordmark"
	var display_font:=FontVariation.new();display_font.base_font=_home_wordmark.get_theme_default_font();display_font.variation_embolden=.85
	_home_wordmark.add_theme_font_override("font",display_font)
	_home_wordmark.add_theme_color_override("font_outline_color",Color("#2a4234"))
	_home_wordmark.add_theme_constant_override("outline_size",5)
	_home_wordmark.add_theme_color_override("font_shadow_color",Color(0.08,0.18,0.12,0.95))
	_home_wordmark.add_theme_constant_override("shadow_offset_x",2)
	_home_wordmark.add_theme_constant_override("shadow_offset_y",3)
	title_column.add_child(_home_wordmark)
	_home_tagline=_label("Build a world, one settlement at a time.",15,Color("#efe7c1"))
	_home_tagline.add_theme_color_override("font_shadow_color",Color(0.08,0.18,0.12,0.9))
	_home_tagline.add_theme_constant_override("shadow_offset_y",2)
	title_column.add_child(_home_tagline)
	var exit_b:=_home_action("×",_ask_exit,"ExitButton")
	exit_b.tooltip_text="Exit OriginFall"
	exit_b.custom_minimum_size.x=_touch_height()
	exit_b.size_flags_horizontal=Control.SIZE_SHRINK_END;exit_b.size_flags_vertical=Control.SIZE_SHRINK_BEGIN
	_nav.add_child(exit_b)
	var row:=_flow(body,380.0);row.size_flags_vertical=Control.SIZE_EXPAND_FILL;_home_flow=row
	var actions:=VBoxContainer.new();actions.name="MainMenuActions";_home_actions=PanelContainer.new()
	_home_actions.name="MainMenuActionSurface"
	_home_actions.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	_home_actions.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	_home_actions.add_child(actions);actions.add_theme_constant_override("separation",10);row.add_child(_home_actions)
	var latest:Array=storage.list_worlds().get("worlds",[])
	_continue_seed=int(latest[0].seed) if not latest.is_empty() else 0
	var resume:=_home_action("Continue",_continue_latest,"ContinueButton")
	resume.disabled=_continue_seed==0
	resume.tooltip_text="Continue your most recent saved settlement" if not resume.disabled else "No saved settlement yet"
	actions.add_child(resume)
	actions.add_child(_home_action("Settings",show_settings,"SettingsButton"))
	# Keep the durable scene/UI contract for existing launch fixtures. The
	# visible wording is New Game; real world setup and older saves remain.
	actions.add_child(_home_action("New Game",show_play,"PlayButton",true))
	status=_label("",14,Color("#fff0c9"));status.hide();actions.add_child(status)
	_home_hero=PanelContainer.new();_home_hero.name="ScenicMenuSpace"
	_home_hero.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	_home_hero.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_home_hero.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(_home_hero)
	_adapt_layout()

func _jump_worlds_saves()->void:
	if not is_instance_valid(_saved_heading) or not is_instance_valid(_play_jump):return
	if _play_jump.button_pressed:
		scroll.scroll_vertical+=roundi(_saved_heading.global_position.y-scroll.global_position.y)
		_play_jump.text="Modes"
	else:
		scroll.scroll_vertical=0
		_play_jump.text="Saves (%d)"%_play_jump.get_meta("save_count",0)

func _v1_package()->bool:
	return ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1"

func show_play() -> void:
	var from_setup:=page==Page.SETUP and is_instance_valid(_setup_panel)
	var prior_seed:String=_setup_panel.seed_field.text if from_setup else str(_setup_pending.get("seed","")) if page==Page.SETUP else ""
	var prior_difficulty:String=_setup_panel.difficulty() if from_setup else str(_setup_pending.get("difficulty","normal")) if page==Page.SETUP else "normal"
	var prior_climate:String=_setup_panel.climate() if from_setup else str(_setup_pending.get("climate","temperate")) if page==Page.SETUP else "temperate"
	page=Page.PLAY
	_clear()
	_page_header("WORLD SELECT","Choose a world","Offline worlds • Separate saves • Independent simulation owners")
	# Two distinct play styles first; the bounded geographic prototypes are
	# separate choices, not features silently bundled into canonical play.
	var primary_modes:=_flow(body,880.0)
	var new_card:=_card(primary_modes,true)
	_tag(new_card,"01  /  SEAMLESS WORLD",TEAL)
	var title_row:=HBoxContainer.new()
	title_row.add_theme_constant_override("separation",8);new_card.add_child(title_row)
	var new_heading:=_label("New settlement",24)
	new_heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL;title_row.add_child(new_heading)
	var map_setup:=_button("Start New",show_map_setup,"MapSetupButton")
	map_setup.size_flags_horizontal=Control.SIZE_SHRINK_END;UI.apply_primary(map_setup)
	map_setup.tooltip_text="Create the map, preview real terrain and choose your starting area before placing the camp."
	title_row.add_child(map_setup)
	new_card.add_child(_label("Optional quick start · suggested camp",14,MUTED))
	seed_editor=LineEdit.new()
	seed_editor.name="WorldSeed"
	seed_editor.placeholder_text="World seed (blank = random)"
	seed_editor.max_length=20
	seed_editor.text=prior_seed
	seed_editor.add_theme_font_size_override("font_size",roundi(20.0*float(settings.menu_scale)))
	seed_editor.custom_minimum_size.y=BASE_TOUCH
	seed_editor.text_changed.connect(_validate_seed)
	new_card.add_child(seed_editor)
	var launch_row:=HBoxContainer.new()
	launch_row.add_theme_constant_override("separation",8)
	new_card.add_child(launch_row)
	difficulty_picker=OptionButton.new()
	difficulty_picker.name="OpeningDifficulty"
	difficulty_picker.custom_minimum_size.y=_touch_height()
	difficulty_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	difficulty_picker.add_theme_font_size_override("font_size",roundi(18.0*float(settings.menu_scale)))
	difficulty_picker.tooltip_text="Opening stock difficulty; seed and population unchanged."
	for id in Camp.DIFFICULTIES:
		difficulty_picker.add_item(Camp.difficulty_name(id))
		difficulty_picker.set_item_metadata(difficulty_picker.item_count-1,id)
	difficulty_picker.select(Camp.DIFFICULTIES.find(prior_difficulty))
	launch_row.add_child(difficulty_picker)
	# Legacy node ID remains for existing direct-start test probes; the
	# visible secondary action is explicit Quick start, not Start New.
	start_button=_button("Quick start",_start_new,"StartNewButton")
	launch_row.add_child(start_button)
	opening_hint=_label("",16,MUTED)
	opening_hint.tooltip_text="Opening construction stock also varies. No ongoing bonus; seed and population unchanged."
	new_card.add_child(opening_hint)
	difficulty_picker.item_selected.connect(func(_index:int):_refresh_opening_hint())
	climate_picker=OptionButton.new()
	climate_picker.name="WorldClimate"
	climate_picker.custom_minimum_size.y=_touch_height()
	climate_picker.add_theme_font_size_override("font_size",roundi(18.0*float(settings.menu_scale)))
	climate_picker.tooltip_text="Changes weather, seasonal temperatures and rainfall, not the terrain or initial supplies."
	for climate in ClimateScenarios.CLIMATE_IDS:
		climate_picker.add_item("Climate: "+ClimateScenarios.climate_name(climate))
		climate_picker.set_item_metadata(climate_picker.item_count-1,climate)
	climate_picker.select(ClimateScenarios.CLIMATE_IDS.find(prior_climate))
	var climate_row:=HBoxContainer.new()
	climate_row.add_theme_constant_override("separation",8)
	new_card.add_child(climate_row)
	climate_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	climate_row.add_child(climate_picker)
	var suggested:=_button("Suggested seed",_select_suggested_seed,"SuggestedStartSeed")
	suggested.tooltip_text="Choose a verified riverbank seed for this climate. You can move the proposed camp normally."
	climate_row.add_child(suggested)
	climate_picker.item_selected.connect(func(_index:int):_refresh_opening_hint())
	_refresh_opening_hint()
	# Keep the independent launch unchanged, but place the three distinct
	# local native mode cards together alongside it. On short landscape
	# screens this keeps their actual buttons reachable without a long,
	# inertial sweep beyond the new climate selector.
	var native_modes:=VBoxContainer.new()
	native_modes.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	native_modes.add_theme_constant_override("separation",8)
	primary_modes.add_child(native_modes)
	var native_card:=_card(native_modes,true)
	_tag(native_card,"02  /  AUTONOMOUS FOUNDERS",GOLD)
	native_card.add_child(_label("Native settlement",24))
	native_card.add_child(_label("Five founders with independent agency. OriginAI owns residents, camp resources and calendar.",18,MUTED))
	var native_button:=_button("Play native settlement",func():native_requested.emit(),"NativeSettlementButton")
	native_button.disabled=_v1_package() or not ClassDB.class_exists("OriginAICanonicalWorld")
	native_card.add_child(native_button)
	native_card.add_child(_label("Local native terrain and checkpoint, not the full sphere." if not native_button.disabled else ("Full native/recovery build required; saves retained." if _v1_package() else "Requires a native-enabled build."),16,MUTED))
	native_modes.add_child(_label("Legacy geographic settlement experiments",21,GOLD))
	# Nested mode cards share the right column only while both captions fit;
	# narrow or enlarged-text layouts retain an ordinary vertical scroll.
	var geographic_modes:=_flow(native_modes,1400.0)
	var mapped_card:=_card(geographic_modes)
	mapped_card.add_child(_label("Mapped local settlement",24))
	var mapped_button:=_button("Mapped local experiment",func():native_mapped_requested.emit(),"MappedNativeSettlementButton")
	mapped_button.disabled=_v1_package() or not NativeSession.local_terrain_available()
	mapped_card.add_child(mapped_button)
	mapped_card.add_child(_label("Verified local region, 9.6 km across, from sphere seed 42891. Class-only surface; separate checkpoint.",18,MUTED))
	if mapped_button.disabled:mapped_card.add_child(_label("Archived geographic build required." if _v1_package() else "Requires native local terrain schema 1.",13,MUTED))
	var seeded_card:=_card(geographic_modes)
	seeded_card.add_child(_label("Seeded geographic settlement",24))
	var seeded_button:=_button("Generate local settlement",func():native_seeded_requested.emit(),"SeededNativeSettlementButton")
	seeded_button.disabled=_v1_package() or not NativeSession.local_terrain_available()
	seeded_card.add_child(seeded_button)
	seeded_card.add_child(_label("Choose an OriginFall sphere seed and verify nine dry native chunks. Bounded class-only region; per-seed checkpoints.",18,MUTED))
	if seeded_button.disabled:seeded_card.add_child(_label("Archived geographic build required." if _v1_package() else "Requires native local terrain schema 1.",13,MUTED))
	var listing:Dictionary=storage.list_worlds()
	_saved_section=VBoxContainer.new();_saved_section.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_saved_section.add_theme_constant_override("separation",12);body.add_child(_saved_section)
	_saved_heading=_label("Saved independent worlds (%d)"%listing.worlds.size(),23)
	_saved_section.add_child(_saved_heading)
	_play_jump=_button("Saves (%d)"%listing.worlds.size(),_jump_worlds_saves,"WorldSavesJumpButton")
	_play_jump.toggle_mode=true
	_play_jump.set_meta("save_count",listing.worlds.size())
	_play_jump.size_flags_horizontal=Control.SIZE_SHRINK_END
	_play_jump.custom_minimum_size.x=125*float(settings.menu_scale)
	_nav.add_child(_play_jump)
	_saved_section.add_child(_label("Virtual saves load here. Old geography saves may require the full recovery build; none are removed." if _v1_package() else "Candidate save files only; compatibility and recovery are validated on load.",14,MUTED))
	if listing.truncated:_saved_section.add_child(_label("The saved-world list reached its safe display limit.",14,MUTED))
	if listing.worlds.is_empty():
		var empty:=_card(_saved_section)
		empty.add_child(_label("No saved worlds yet.",17))
		empty.add_child(_label("Start a new independent world and save it in-game to see it here.",14,MUTED))
	for record:Dictionary in listing.worlds:
		var card:=_card(_saved_section)
		var line:=_flow(card,620.0)
		var details:=VBoxContainer.new();details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.add_child(details)
		details.add_child(_label("World seed "+str(record.seed),20))
		if record.current_available:
			var current:="Last recorded day "+str(record.day) if record.metadata_valid else "Save found • metadata unavailable"
			details.add_child(_label(current+" • compatibility checked on load",14,MUTED))
		if record.previous_available:
			details.add_child(_label("Previous generation available — recovery checked on load",14,MUTED))
		var load_button:=_button("Load World",_load_world.bind(int(record.seed)),"LoadSeed_"+str(record.seed))
		load_button.custom_minimum_size.x=150;load_button.size_flags_horizontal=Control.SIZE_FILL
		line.add_child(load_button)
	_page_feedback("Choose a world mode, quick start, map setup or continue a save.")
	if not prior_seed.is_empty():_validate_seed(prior_seed)
	_adapt_layout()

func requested_difficulty()->String:
	if not _setup_request.is_empty():return str(_setup_request.difficulty)
	if difficulty_picker==null or difficulty_picker.selected<0:return "normal"
	var id:Variant=difficulty_picker.get_item_metadata(difficulty_picker.selected)
	return id if Camp.valid_difficulty(id) else "normal"

func requested_climate()->String:
	if not _setup_request.is_empty():return str(_setup_request.climate)
	if climate_picker==null or climate_picker.selected<0:return "temperate"
	var id:Variant=climate_picker.get_item_metadata(climate_picker.selected)
	return id if ClimateScenarios.valid_climate(id) else "temperate"

func show_map_setup()->void:
	# Keep Quick Start and existing save/native paths intact. The dedicated
	# map creator is the primary verified starting-area path.
	var seed_text:=seed_editor.text if is_instance_valid(seed_editor) else ""
	var difficulty:=requested_difficulty();var climate:=requested_climate()
	page=Page.SETUP;_clear()
	_page_header("NEW SETTLEMENT","Create your map","Choose a seed, weather and supplies, then preview actual terrain and select your starting region.",true)
	_page_feedback("Generate a preview to choose a real starting site.")
	var launch:=_button("Start settlement",_launch_prepared_setup,"StartPreparedWorld")
	launch.disabled=true;UI.apply_primary(launch);_footer.add_child(launch)
	_setup_pending={"seed":seed_text,"difficulty":difficulty,"climate":climate}
	status.text="Opening the map creator…"
	_adapt_layout()
	# Show the genuine navigation and disabled launch while the actual
	# setup module loads, independent of world creation and save ownership.
	if ResourceLoader.has_cached(SETUP_PANEL_PATH):
		_install_setup_panel(load(SETUP_PANEL_PATH))
	elif not _setup_script_loading:
		_setup_script_loading=true
		get_tree().process_frame.connect(_prepare_setup_script,CONNECT_ONE_SHOT)

func _prepare_setup_script()->void:
	if not is_inside_tree() or page!=Page.SETUP or _setup_pending.is_empty():
		_setup_script_loading=false;return
	var error:=ResourceLoader.load_threaded_request(SETUP_PANEL_PATH,"Script")
	if error!=OK:
		_setup_script_loading=false
		if page==Page.SETUP and is_instance_valid(status):status.text="Map creator unavailable. Return and try again."
		return
	_setup_request_started=true
	set_process(true)

func _process(_delta:float)->void:
	if not _setup_request_started:set_process(false);return
	var state:=ResourceLoader.load_threaded_get_status(SETUP_PANEL_PATH)
	if state==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	var script:Variant=ResourceLoader.load_threaded_get(SETUP_PANEL_PATH) if state in [ResourceLoader.THREAD_LOAD_LOADED,ResourceLoader.THREAD_LOAD_FAILED] else null
	_setup_request_started=false;_setup_script_loading=false;set_process(false)
	if page==Page.SETUP and not _setup_pending.is_empty():
		_install_setup_panel(script)

func _install_setup_panel(script:Variant)->void:
	if page!=Page.SETUP or _setup_pending.is_empty() or is_instance_valid(_setup_panel):return
	var launch:=find_child("StartPreparedWorld",true,false) as Button
	if script==null or launch==null:
		if is_instance_valid(status):status.text="Map creator unavailable. Return and try again."
		return
	_setup_panel=script.new()
	_setup_panel.name="WorldSetupPanel"
	_setup_panel.configure(str(_setup_pending.seed),str(_setup_pending.difficulty),str(_setup_pending.climate),float(settings.menu_scale),_touch_height())
	_setup_pending.clear()
	_setup_panel.feedback_changed.connect(func(text:String,ready:bool):
		if is_instance_valid(status):status.text=text
		if is_instance_valid(launch):launch.disabled=not ready)
	_setup_panel.launch_requested.connect(_prepared_setup_requested)
	body.add_child(_setup_panel)
	_adapt_layout()

func _setup_site_valid(site:Variant,seed:int,climate:String)->bool:
	# Only the actual survey panel can offer a candidate here. Its original
	# reference validator is loaded in that module before this call.
	var preview=load(SETUP_PREVIEW_PATH)
	return preview!=null and preview.valid_site_payload(site,seed,climate)

func _launch_prepared_setup()->void:
	if is_instance_valid(_setup_panel):_setup_panel.launch()

func _prepared_setup_requested(request:Dictionary)->void:
	var seed:Variant=request.get("seed")
	var climate:Variant=request.get("climate")
	var difficulty:Variant=request.get("difficulty")
	if not seed is int or not Camp.valid_difficulty(difficulty) or not ClimateScenarios.valid_climate(climate) or not _setup_site_valid(request.get("site"),seed,climate):return
	if storage.save_exists(seed):
		status.text="This seed already has a saved generation. Choose another seed or load the existing world."
		status.add_theme_color_override("font_color",UI.WARNING)
		return
	_setup_request=request.duplicate(true)
	start_requested.emit(seed,false)

func requested_start_site(seed:int)->Dictionary:
	if _setup_request.is_empty() or _setup_request.get("seed",0)!=seed or not _setup_site_valid(_setup_request.get("site"),seed,requested_climate()):return {}
	return _setup_request.site.duplicate(true)

func _select_suggested_seed()->void:
	if seed_editor==null:return
	var seed:=StartPresets.seed_for(requested_climate())
	if seed==0:return
	seed_editor.text=str(seed)
	_validate_seed(seed_editor.text)
	if status!=null:status.text="Suggested riverbank seed selected. Start at the suggested camp or choose any legal site."

func _refresh_opening_hint()->void:
	if opening_hint!=null:opening_hint.text="500 × 500 km · 30 settlers. "+Camp.difficulty_summary(requested_difficulty())+" "+ClimateScenarios.climate_summary(requested_climate())+"."

func _validate_seed(text_value: String) -> void:
	var valid := text_value.is_empty() or (storage.canonical_seed(text_value) and text_value != "0")
	start_button.disabled = not valid
	status.text = ("Random world seed will be generated." if text_value.is_empty() else "Exact seed is valid.") if valid else "Enter a nonzero signed integer seed (no spaces or leading zeros)."
	status.add_theme_color_override("font_color",MUTED if valid else UI.WARNING)

func _start_new() -> void:
	_setup_request.clear()
	if seed_editor == null:
		return
	var text_value := seed_editor.text
	if not text_value.is_empty() and (not storage.canonical_seed(text_value) or text_value == "0"):
		return
	var seed: int = text_value.to_int() if not text_value.is_empty() else int(Time.get_unix_time_from_system()) * 1000000 + int(randi() % 1000000)
	if storage.save_exists(seed):
		status.text = "This seed already has a saved generation. Use Load World, or choose another seed."
		status.add_theme_color_override("font_color",UI.WARNING)
		return
	start_requested.emit(seed, false)

func _load_world(seed: int) -> void:
	_setup_request.clear()
	if not storage.has_load_candidate(seed):
		status.text = "No nonempty saved generation is available. Return and refresh the list."
		status.add_theme_color_override("font_color",UI.WARNING)
		return
	start_requested.emit(seed, true)

# Reuse the same settings controls and persisted storage; no duplicate
# game menu, backdrop resources, music director or world scene.
func show_world_settings()->void:
	_world_settings=true
	show_settings()
	show()

func hide_world_settings()->void:
	if not _world_settings:return
	hide()
	_world_settings=false
	pending_settings={}
	_clear()

func _request_world_settings_close()->void:
	if _world_settings:world_settings_closed.emit()

func _unhandled_key_input(event:InputEvent)->void:
	if _world_settings and is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled();_request_world_settings_close()

func show_settings() -> void:
	page = Page.SETTINGS
	_clear()
	pending_settings = settings.duplicate(true)
	_page_header("SETTLEMENT PAUSED" if _world_settings else "DEVICE PREFERENCES","Settings" if _world_settings else "Make it yours","Your settlement stays open. Save to apply preferences; Back discards unsaved changes." if _world_settings else "Settings apply only when saved. Choose a graphics balance appropriate for your device.")
	var columns:=_flow(body,830.0)
	var basics:=VBoxContainer.new()
	basics.size_flags_horizontal=Control.SIZE_EXPAND_FILL;basics.add_theme_constant_override("separation",12);columns.add_child(basics)
	var audio_card:=_card(basics)
	_tag(audio_card,"AUDIO",TEAL)
	var volume_label := _label("Master volume: %d%%" % roundi(float(settings.master_volume) * 100.0), 20)
	audio_card.add_child(volume_label)
	var slider := HSlider.new()
	slider.name = "MasterVolume"
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.05
	slider.value = float(settings.master_volume)
	slider.custom_minimum_size.y = BASE_TOUCH
	slider.value_changed.connect(func(value: float): pending_settings.master_volume = value; volume_label.text = "Master volume: %d%%" % roundi(value * 100.0))
	audio_card.add_child(slider)
	var master_toggle:=CheckButton.new()
	master_toggle.name="MasterMute";master_toggle.text="Mute all sound";master_toggle.button_pressed=bool(settings.master_muted);master_toggle.custom_minimum_size.y=BASE_TOUCH
	master_toggle.toggled.connect(func(value:bool):pending_settings.master_muted=value)
	audio_card.add_child(master_toggle)
	audio_card.add_child(_label("Applies to the entire game.", 14, MUTED))
	_add_sound_preference(audio_card,"Music","music_volume","music_muted","MusicVolume","MusicMute")
	_add_sound_preference(audio_card,"Ambient / SFX","sfx_volume","sfx_muted","SfxVolume","SfxMute")
	audio_card.add_child(_label("Music and world ambience are independent, offline and optional.",14,MUTED))
	var access_card := _card(basics)
	_tag(access_card,"ACCESSIBILITY",TEAL)
	access_card.add_child(_label("Menu text size", 20))
	var scale := OptionButton.new()
	scale.name = "MenuScale"
	scale.custom_minimum_size.y = BASE_TOUCH
	for value in [1.0, 1.25, 1.5]:
		scale.add_item("%d%%" % roundi(value * 100.0))
	scale.selected = [1.0, 1.25, 1.5].find(float(settings.menu_scale))
	scale.item_selected.connect(func(index: int): pending_settings.menu_scale = [1.0, 1.25, 1.5][index])
	access_card.add_child(scale)
	access_card.add_child(_label("Larger text in these menus; does not change world rendering.", 14, MUTED))
	var graphics_card := _card(columns,true)
	_tag(graphics_card,"DISPLAY & PERFORMANCE",GOLD)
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
	for control in graphics_panel.find_children("*","OptionButton",true,false):
		control.custom_minimum_size.y=BASE_TOUCH
	_page_feedback("Preferences are not applied until saved.")
	var apply_button:=_button("Save Preferences",_commit_settings,"SavePreferencesButton")
	apply_button.custom_minimum_size.x=190;apply_button.size_flags_horizontal=Control.SIZE_FILL
	_footer.add_child(apply_button)
	_adapt_layout()

func _add_sound_preference(parent:VBoxContainer,title:String,volume_key:String,mute_key:String,slider_name:String,mute_name:String)->void:
	var caption:=_label("%s: %d%%"%[title,roundi(float(settings[volume_key])*100.0)],20)
	parent.add_child(caption)
	var slider:=HSlider.new()
	slider.name=slider_name;slider.min_value=0;slider.max_value=1;slider.step=.05
	slider.value=float(settings[volume_key]);slider.custom_minimum_size.y=BASE_TOUCH
	slider.value_changed.connect(func(value:float):pending_settings[volume_key]=value;caption.text="%s: %d%%"%[title,roundi(value*100.0)])
	parent.add_child(slider)
	var toggle:=CheckButton.new()
	toggle.name=mute_name;toggle.text="Mute "+title.to_lower();toggle.button_pressed=bool(settings[mute_key]);toggle.custom_minimum_size.y=BASE_TOUCH
	toggle.toggled.connect(func(value:bool):pending_settings[mute_key]=value)
	parent.add_child(toggle)

func _commit_settings() -> void:
	if not storage.write_settings(pending_settings):
		status.text = "Preferences could not be saved. Try again."
		status.add_theme_color_override("font_color",UI.WARNING)
		return
	settings = pending_settings.duplicate(true)
	storage.apply_audio(settings)
	last_graphics_application = storage.apply_graphics(settings, get_viewport())
	preferences_saved.emit(settings.duplicate(true))
	_apply_theme()
	show_settings()
	status.add_theme_color_override("font_color",TEAL)
	status.text = "Preferences saved." if last_graphics_application.get("viewport_applied",false) else "Preferences saved. The world will reapply graphics scaling when opened."

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _built and is_visible_in_tree():
		if _world_settings:_request_world_settings_close()
		elif page == Page.HOME:_ask_exit()
		elif page==Page.SETUP:show_play()
		else:show_home()


func _exit_tree()->void:
	var tree:=get_tree()
	if tree!=null and tree.process_frame.is_connected(_prepare_setup_script):
		tree.process_frame.disconnect(_prepare_setup_script)
	if _setup_request_started:
		var state:=ResourceLoader.load_threaded_get_status(SETUP_PANEL_PATH)
		if state in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:ResourceLoader.load_threaded_get(SETUP_PANEL_PATH)
		_setup_request_started=false
	_setup_script_loading=false
	set_process(false)
	if _city_art_scheduled and tree!=null and tree.process_frame.is_connected(_load_city_art):
		tree.process_frame.disconnect(_load_city_art)
	_city_art_scheduled=false
