extends RefCounted
## Independent-world presentation only. Existing scene controls retain their
## real callbacks and the stock/clock providers expose only owner-derived values.
const ThemeFactory=preload("res://game/ui/workbench_theme.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const EconomyPanel=preload("res://game/scripts/economy_overview_panel.gd")
const NeedsPanel=preload("res://game/scripts/world_needs_panel.gd")
const FrameObservation=preload("res://game/scripts/frame_observation.gd")
const Art=preload("res://game/ui/colony_art.gd")
const SettlementCalendar=preload("res://game/scripts/settlement_calendar.gd")
const ResearchTreePanel=preload("res://game/ui/research_tree_panel.gd")
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const MAROON:=Color("#762c3d")
const StockGroups=preload("res://game/scripts/settlement_stock_categories.gd")
const CITY_SPEEDS:=SettlementCalendar.PLAYER_SPEEDS
const BUILD_GROUPS:=["Homes","Food","Stores","Craft","Water","Services","Roads","Research"]
const CITY_INK:=Color("#254647")
const CITY_PAPER:=Color("#f2f1df")
const CITY_LINE:=Color("#94b4a7")
const CITY_SEA:=Color("#285b57")
const CITY_CREAM:=Color("#f6f4e5")
const STOCK_TINTS:={"Food":"#974c31","Water":"#397a9b","Timber":"#557344","Stone":"#71756c","Plants":"#58804c","Animals":"#977449","Aquatic":"#457b85","Minerals":"#737f86","Goods":"#926b46","Energy":"#b58235","Medical":"#994d59","Advanced":"#506e8b"}
const GOLD:=Color("#e7c989")
const MARGIN:=10.0
const GAP:=6.0
const TOUCH_HEIGHT:=48.0
const STOCK_KEYS:={"maple_log":"Maple logs","oak_branch":"Oak branches","river_pebble":"Pebbles","common_reed_fiber":"Reed fibre","hazelnut":"Hazelnuts","rainwater":"Rainwater"}
const SPEEDS:=SettlementCalendar.PLAYER_SPEEDS
const ICONS:={
	"map":"<path d='M3 5l6-2 6 3 6-2v15l-6 2-6-3-6 2z M9 3v15 M15 6v15'/>",
	"needs":"<path d='M4 6h16 M4 12h16 M4 18h10 M17 17l2 2 3-4'/>",
	"info":"<circle cx='12' cy='12' r='9'/><path d='M12 11v6 M12 7v.1'/>",
	"menu":"<path d='M4 6h16 M4 12h16 M4 18h16'/>",
	"build":"<path d='M3 12l9-8 9 8 M6 10v10h12V10 M10 20v-6h4v6'/>",
	"gather":"<path d='M3 10h18l-2 10H5z M7 10l3-6 M17 10l-3-6 M9 13v4 M15 13v4'/>",
	"guide":"<path d='M12 5v15 M3 5c4-1 6 0 9 2 3-2 5-3 9-2v14c-4-1-6 0-9 2-3-2-5-3-9-2z'/>",
	"cultivate":"<path d='M12 21V9 M12 14C4 15 3 9 4 6c6 0 8 3 8 8 M12 9c1-5 5-6 8-6 0 6-3 9-8 10 M5 21h14'/>",
	"advance":"<path d='M4 5l8 7-8 7z M12 5l8 7-8 7z' fill='currentColor' stroke='none'/>",
	"world":"<path d='M3 7h7l2 2h9v10H3z M3 7V4h8l2 2h6v3'/>",
	"temperature":"<path d='M9 14V5a3 3 0 0 1 6 0v9a5 5 0 1 1-6 0z M12 8v8'/><circle cx='12' cy='18' r='1.8' fill='currentColor' stroke='none'/>",
	"calendar":"<rect x='3' y='5' width='18' height='16' rx='2'/><path d='M3 10h18 M7 3v4 M17 3v4 M8 14h2 M14 14h2 M8 18h2'/>",
	"pause":"<path d='M8 5v14 M16 5v14' stroke-width='4'/>",
	"play":"<path d='M7 4l12 8-12 8z' fill='currentColor' stroke='none'/>"
}
var _root:Control
var _headline:Label
var _life:Label
var _work:Label
var _commands:Array=[]
var _actions:Array=[]
var _menu:Button
var _clock:HBoxContainer
var _clock_text:Label
var _speed_picker:OptionButton
var _pause_button:Button
var _resume_speed_index:=1
var _map:TextureRect
var _cards:Dictionary={}
var _pending:=false
var _region_status_provider:Callable
var _details:Control
var _detail_text:RichTextLabel
var _status_button:Button
var _needs_button:Button
var _needs_dialog:Control
var _needs_panel:VBoxContainer
var _needs_provider:Callable
var _needs_navigation:Callable
var _needs_actions:HBoxContainer
var _economy_dialog:Control
var _economy_panel
var _economy_button:Button
var _economy_navigation:Callable
var _last_needs_update:=-1000
var _map_button:Button
var _advance_button:Button
var _world_button:Button
var _calendar:Control
var _world_dialog:Control
var _calendar_buttons:Array[Button]=[]
var _world_buttons:Array[Button]=[]
var _popup_labels:Array[Label]=[]
var _dialog_close_buttons:Array[Button]=[]
var _dialog_titles:Array[Label]=[]
var _modal_cards:Dictionary={}
var _modal_sizes:Dictionary={}
var _detail_actions:HBoxContainer
var _brand:Label
var _compact_clock:Label
var _context:Label
var _event:Label
var _header:Panel
var _dock:Panel
var _action_top:=0.0
var hud_bottom:=0.0
var _stock_provider:Callable
var _time_provider:Callable
var _stock_cells:Dictionary={}
var _stock_names:Dictionary={}
var _stock_row:BoxContainer
var _city_mode:=false
var _city_dock_scroll:ScrollContainer
var _city_dock_row:HBoxContainer
var _city_stock_scroll:ScrollContainer
var _city_categories:Array[Button]=[]
var _city_stats:Label
var _city_stat_chips:Array[Dictionary]=[]
var _city_stat_values:Array[String]=["Citizens —","—°C","Preparing settlement"]
var _city_date:Panel
var _city_date_text:Label
var _city_needs_icon:TextureRect
var _city_needs_badge:Panel
var _city_needs_value:Label
var _city_menu_toggle:Button
var _city_menu_panel:PanelContainer
var _city_menu_grid:GridContainer
var _city_menu_tiles:Dictionary={}
var _city_menu_exit:Button
var _settings_opener:Callable
var _residential_eligible:Callable
var _residential_dialog:Control
var _residential_panel
var _virtual_benchmark_button:Button
var _virtual_benchmark_opener:Callable
var _stat_skin_height:=-1.0
var _stock_badges:Dictionary={}
var _dock_prev:Button
var _dock_next:Button
var _research_provider:Callable
var _research_dispatch:Callable
var _research_button:Button
var _research_dialog:Control
var _research_title:Label
var _research_metric:Label
var _research_meter:ProgressBar
var _research_progress:=""
var _research_next_summary:=""
var _research_summary:=""
var _research_filter:OptionButton
var _research_category:="All"
var _research_branch:=""
var _research_branch_filter:OptionButton
var _research_status_filter:OptionButton
var _research_status:="all"
var _research_calendar_busy:=false
const RESEARCH_STATUS_LABELS:={"all":"All status","ready":"Ready","locked":"Locked","researched":"Done","reference":"Reference"}
var _research_search:LineEdit
var _research_prev:Button
var _research_next:Button
var _research_page:Label
var _research_offset:=0
var _research_next_offset:=-1
const RESEARCH_PAGE_SIZE:=200
var _research_list:ResearchTreePanel
var _research_exact_target:=""
var _research_info:RichTextLabel
var _research_details_button:Button
var _research_compact:=false
var _research_details_open:=false
var _research_unlock:Button
var _research_prerequisite:Button
var _research_rows:Array=[]
var _research_selection:=""
var _research_message:=""
var _research_signature:=""
var _research_owner_key:=""
var _research_allow_default:=true
var _research_action_ticket:Dictionary={}
var _research_action_serial:=0
var _workforce_provider:Callable
var _staffing_provider:Callable
var _arrival_dispatch:Callable
var _arrival_buttons:Array[Button]=[]
var _arrival_wave:=-1
var _workforce_report_button:Button
var _workforce_report_mode:=false
var _workforce_button:Button
var _planning_button:Button
var _workforce_dialog:Control
var _workforce_summary:Label
var _workforce_search:LineEdit
var _workforce_filter:OptionButton
var _workforce_detail:RichTextLabel
var _workforce_role:="All"
var _workforce_signature:=""
var _finance_provider:Callable
var _finance_reserve_dispatch:Callable
var _finance_button:Button
var _finance_dialog:Control
var _finance_detail:RichTextLabel
var _finance_reserve_days:SpinBox
var _finance_reserve_apply:Button
var _finance_feedback:Label
var _journal_provider:Callable
var _life_history_provider:Callable
var _life_history_mode:=false
var _life_history_button:Button
var _life_history_controls:HBoxContainer
var _life_history_search:LineEdit
var _life_history_filter:OptionButton
var _life_history_previous:Button
var _life_history_next:Button
var _life_history_cursor:Dictionary={}
var _life_history_direction:="first"
var _life_history_page:Dictionary={}
var _life_history_signature:=""
var _life_history_owner:=""
var _journal_dispatch:Callable
var _journal_style_urgent:=-1
var _journal_button:Button
var _journal_dialog:Control
var _journal_detail:RichTextLabel
var _journal_options:HBoxContainer
var _journal_choices:Array[Button]=[]
var _journal_alert_actions:HBoxContainer
var _journal_alert_buttons:Dictionary={}
var _city_category_handler:Callable
var _city_status_provider:Callable
var _city_inventory_provider:Callable
# A projection cache, never authoritative. The owner-instance/revision
# key invalidates both stock totals and the opened category on mutation,
# save restoration or owner replacement. Legacy fixtures without a key
# retain the original live polling behavior.
var _city_inventory_revision_provider:Callable
var _city_reserved_provider:Callable
var _city_accessible_ration_provider:Callable
var _city_storage_stock_provider:Callable
var _city_storage_stock_cache:Dictionary={}
var _city_accessible_ration_cache:Dictionary={}
var _city_held_revision:=""
var _city_held_cache:Dictionary={}
var _city_inventory_key:=""
var _city_inventory_cache:Dictionary={}
var _city_stock_totals:Dictionary={}
var _city_stock_detail_key:Array=[]
var _stock_groups:=StockGroups.new()
var _stock_group_buttons:Dictionary={}
var _stock_wide_column:VBoxContainer
var _compact_stock_summary:VBoxContainer
var _compact_stock_grid:GridContainer
var _compact_stock_labels:Dictionary={}
var _compact_stock_icons:Dictionary={}
var _compact_stock_cells:Dictionary={}
var _inventory_button:Button
var _stock_categories_dialog:Control
var _stock_categories_grid:GridContainer
var _compact_stock_mode:=false
var _stock_dialog:Control
var _stock_detail:RichTextLabel
var _stock_title:Label
var _stock_metric:Label
var _stock_meter:ProgressBar
var _stock_empty:CheckButton
var _stock_search:LineEdit
const STOCK_GUIDE_LIMIT:=64
var _stock_guide_provider:Callable
var _stock_guide_picker:OptionButton
var _stock_guide_button:Button
var _stock_guide_ids:Array=[]
var _stock_guide_selection:=""
var _stores_provider:Callable
var _stores_mode:=false
var _stores_toggle:Button
var _stores_prev:Button
var _stores_next:Button
var _stores_cursor:=""
var _stores_direction:="after"
var _stores_page:Dictionary={}
var _stores_last_update:=-100000
var _open_stock_group:=""
var _speed_values:Array=SPEEDS.duplicate()
var _last_stock_update:=-1000
var _icons:Dictionary={}
var _last_style_key:Vector3=Vector3.ZERO
var _touch:=TOUCH_HEIGHT
var _font:=16
var _small_font:=14
var _benchmark_provider:Callable
var frame_observation=FrameObservation.new()
var _start_observation_button:Button
var _copy_observation_button:Button

func configure(root:Control,headline:Label,life:Label,work:Label,commands:Array,actions:Array,menu:Button,clock:HBoxContainer,map:TextureRect,clock_text:Label)->void:
	_root=root;_headline=headline;_life=life;_work=work;_commands=commands;_menu=menu;_clock=clock;_map=map;_clock_text=clock_text
	# Full authoritative/debug-shaped strings remain in Status, not the HUD.
	for label in [headline,life,work,clock_text]:
		label.hide();label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_clock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_clock.minimum_size_changed.connect(_queue_layout)
	for child in clock.get_children():
		if child is OptionButton:_speed_picker=child;break
	if is_instance_valid(_speed_picker):
		_speed_picker.name="WorldHUDSpeed";_speed_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_speed_picker.tooltip_text="In-game clock speed; Paused stops automatic advancement."
		_pause_button=Button.new();_pause_button.name="WorldHUDPause";_pause_button.icon=_icon("pause")
		_pause_button.tooltip_text="Pause automatic clock";_pause_button.pressed.connect(_toggle_pause)
		_clock.add_child(_pause_button);_clock.move_child(_pause_button,0)
	_header=_band("WorldHUDHeader")
	_dock=_band("WorldHUDDock")
	_brand=_short_label("OriginFall",GOLD,24);_brand.name="WorldHUDBrand"
	_compact_clock=_short_label("Preparing world",ThemeFactory.INK,16)
	_context=_short_label("Generating planet",ThemeFactory.INK,16)
	_event=_short_label("",ThemeFactory.MUTED,14)
	_map_button=commands[0];_decorate(_map_button,"Planet map","Map","map","WorldHUDMap")
	_status_button=_new_button("Status","Status","info","WorldHUDStatus",_open_details)
	if is_instance_valid(_menu):_decorate(_menu,"Menu","Menu","menu","WorldHUDMenu")
	# Existing real actions are moved, not recreated or replaced by stubs.
	_decorate(actions[0],"Build & craft","Build","build","WorldHUDBuild")
	_decorate(actions[1],"World guide","Guide","guide","WorldHUDGuide")
	_decorate(actions[2],"Gather nearby","Gather","gather","WorldHUDGather")
	_decorate(actions[3],"Cultivate","Cultivate","cultivate","WorldHUDCultivate")
	var art=preload("res://game/ui/colony_art.gd")
	var symbols:=["Craft","Guide","Gather","Food"]
	for i in actions.size():
		var action:Button=actions[i]
		action.icon=art.icon(symbols[i])
		var surface:=ThemeFactory.box(art.GOLD if i==0 else art.PAPER,Color("#9c8357"),24,6,2)
		surface.shadow_size=3;surface.shadow_color=Color("#221c1266")
		action.add_theme_stylebox_override("normal",surface)
		for state in ["hover","pressed","focus","hover_pressed"]:
			action.add_theme_stylebox_override(state,ThemeFactory.box(Color("#dbc79c"),art.SEA,24,6,2))
		for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
			action.add_theme_color_override(state,art.INK)
	_advance_button=_new_button("Advance","Advance","advance","WorldHUDAdvance",_open_calendar)
	_world_button=_new_button("World","World","world","WorldHUDWorldActions",_open_world)
	_actions=[actions[0],actions[2],actions[1],actions[3],_clock,_advance_button,_world_button]
	# Save/Load, new planet (if allowed) and quick tree harvest are explicit
	# secondary actions. Calendar advances remain the original button signals.
	_calendar_buttons.assign([commands[6],commands[1],commands[7]])
	_world_buttons.assign([commands[4],commands[5],commands[3],commands[2]])
	_calendar=_make_actions_dialog("Advance calendar","Advance by in-game days. Existing simulation work budgets remain in effect; this does not skip or invent completed days.",_calendar_buttons)
	_world_dialog=_make_actions_dialog("World actions","Save or restore your world, or use the existing nearby tree harvest action.",_world_buttons)
	var details_view:=_new_modal("World status","WorldHUDStatusDialog")
	_details=details_view.overlay
	var details_column:VBoxContainer=details_view.column
	_detail_text=RichTextLabel.new();_detail_text.bbcode_enabled=false;_detail_text.scroll_active=true;_detail_text.selection_enabled=true;_detail_text.custom_minimum_size=Vector2(300,185);_detail_text.size_flags_vertical=Control.SIZE_EXPAND_FILL;details_column.add_child(_detail_text)
	_detail_actions=HBoxContainer.new();_detail_actions.add_theme_constant_override("separation",8);details_column.add_child(_detail_actions)
	_close_control(_details,_detail_actions)
	root.resized.connect(_queue_layout)
	_queue_layout()

# Leave the atlas and menu available while the opening camp is unconfirmed.
var _choosing_camp:=false

## Original settlement-management layout inspired by the user's reference.
## Only the current V2 city world opts in; legacy scenarios retain their UI.
func enable_city_layout(category_handler:Callable,status_provider:Callable,inventory_provider:Callable,catalog,inventory_revision_provider:Callable=Callable(),reserved_provider:Callable=Callable())->void:
	if _city_mode:return
	_city_mode=true;_city_category_handler=category_handler;_city_status_provider=status_provider;_city_inventory_provider=inventory_provider
	_city_inventory_revision_provider=inventory_revision_provider
	_city_reserved_provider=reserved_provider
	_city_inventory_key="";_city_inventory_cache.clear();_city_stock_totals.clear();_city_stock_detail_key.clear();_city_held_revision="";_city_held_cache.clear()

	_stock_groups.bind(catalog)
	_speed_values=CITY_SPEEDS.duplicate()
	_speed_picker.clear()
	for rate in _speed_values:
		_speed_picker.add_item("Paused" if rate==0.0 else "%d×"%int(rate))
		_speed_picker.set_item_metadata(_speed_picker.item_count-1,rate)
	_resume_speed_index=1
	_city_stats=_short_label("Preparing settlement",Color.TRANSPARENT,16)
	_city_stats.name="SettlementPopulationWeather"
	_city_stats.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	_city_stats.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	_make_stat_chips()
	for label in [_brand,_compact_clock,_context,_event]:
		label.add_theme_color_override("font_color",CITY_INK)
	# A clear header and slight dark wash underneath the separate category
	# circles leave more actual terrain visible than a single cream strip.
	_header.add_theme_stylebox_override("panel",ThemeFactory.box(Color.TRANSPARENT,Color.TRANSPARENT,0,0,0))
	_header.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_dock.add_theme_stylebox_override("panel",ThemeFactory.box(Color("#24433d18"),Color.TRANSPARENT,22,0,0))
	_dock.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_make_city_date()
	_make_city_menu()
	_city_dock_scroll=ScrollContainer.new();_city_dock_scroll.name="SettlementCategoryDock"
	_city_dock_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_city_dock_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	_city_dock_scroll.scroll_deadzone=10
	_root.add_child(_city_dock_scroll)
	_city_dock_row=HBoxContainer.new();_city_dock_row.add_theme_constant_override("separation",GAP);_city_dock_scroll.add_child(_city_dock_row)
	# A visible, original pair of page arrows makes every category discoverable
	# on narrow screens while preserving the ordinary touch-drag scroll path.
	_dock_prev=Button.new();_dock_prev.name="SettlementDockPrevious";_dock_prev.text="‹";_dock_prev.tooltip_text="Previous building categories"
	_dock_next=Button.new();_dock_next.name="SettlementDockNext";_dock_next.text="›";_dock_next.tooltip_text="More building categories"
	for arrow in [_dock_prev,_dock_next]:_city_button(arrow,null,false);_root.add_child(arrow);arrow.alignment=HORIZONTAL_ALIGNMENT_CENTER
	_dock_prev.pressed.connect(func():_scroll_city_dock(-1))
	_dock_next.pressed.connect(func():_scroll_city_dock(1))
	_city_dock_scroll.get_h_scroll_bar().value_changed.connect(func(_value):_update_dock_arrows())
	_city_dock_row.minimum_size_changed.connect(_queue_layout)
	var build:Button=_actions[0]
	build.reparent(_city_dock_row,false);_city_button(build,Art.icon("All"))
	for group in BUILD_GROUPS+["Assets"]:
		var button:=Button.new();button.name="BuildCategory"+group;button.tooltip_text="World asset guide" if group=="Assets" else "Build: "+group
		button.set_meta("build_category",group)
		button.pressed.connect(func():
			_hide_city_menu()
			if _city_category_handler.is_valid():_city_category_handler.call(group))
		_city_dock_row.add_child(button);_city_button(button,Art.icon("Guide" if group=="Assets" else group));_city_categories.append(button)
	for control in _actions:
		if control==build or control==_clock:continue
		control.reparent(_city_dock_row,false)
		if control is Button:_city_button(control,control.icon)
	for button in [_map_button,_status_button,_needs_button,_menu,_pause_button]:
		if is_instance_valid(button):_city_button(button,_icon("play") if button==_pause_button else button.icon)
	_make_city_needs_badge()
	_city_button(_speed_picker,null,false)
	_speed_picker.theme=ThemeFactory.create_city()
	var status_card:PanelContainer=_modal_cards[_details]
	status_card.theme=ThemeFactory.create_city();status_card.add_theme_stylebox_override("panel",ThemeFactory.city_panel(14,12))
	var status_title:Label=status_card.get_child(0).get_child(0)
	status_title.add_theme_color_override("font_color",CITY_INK)
	# Legacy individual counters remain read-only for the status report.
	# The city rail shows whole catalog families backed by actual stock.
	_stock_row.hide()
	_city_stock_scroll=ScrollContainer.new();_city_stock_scroll.name="SettlementStockRail"
	_city_stock_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_city_stock_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	_root.add_child(_city_stock_scroll)
	var vertical:=VBoxContainer.new();vertical.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	vertical.add_theme_constant_override("separation",1);_city_stock_scroll.add_child(vertical);_stock_wide_column=vertical
	for group in StockGroups.GROUPS:
		var button:=Button.new();button.name="StockCategory"+group;button.tooltip_text=group+" inventory"
		button.set_meta("stock_group",group);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_city_button(button,Art.icon(StockGroups.ICONS[group]),false);button.clip_text=true
		button.alignment=HORIZONTAL_ALIGNMENT_LEFT;button.text=group+"\n0"
		button.pressed.connect(_open_stock_inventory.bind(group));vertical.add_child(button);_stock_group_buttons[group]=button
		_make_stock_badge(button,group)
	_make_compact_inventory()
	var stock_view:=_new_modal("Category inventory","SettlementCategoryInventory")
	_stock_dialog=stock_view.overlay
	var stock_column:VBoxContainer=stock_view.column
	var stock_card:PanelContainer=_modal_cards[_stock_dialog]
	stock_card.theme=ThemeFactory.create_city();stock_card.add_theme_stylebox_override("panel",ThemeFactory.city_panel(10,8))
	_stock_title=stock_column.get_child(0);_stock_title.add_theme_color_override("font_color",CITY_INK)
	var stock_header:=_catalog_panel_header(stock_column,_stock_title,"Stores")
	_stock_metric=stock_header.metric;_stock_meter=stock_header.meter
	_stock_meter.hide()
	stock_column.add_theme_constant_override("separation",5)
	var stock_filters:=HBoxContainer.new();stock_column.add_child(stock_filters)
	_stock_search=LineEdit.new();_stock_search.placeholder_text="Find resource";_stock_search.max_length=128;_stock_search.clear_button_enabled=true;_stock_search.size_flags_horizontal=Control.SIZE_EXPAND_FILL;stock_filters.add_child(_stock_search)
	_stock_search.text_changed.connect(func(_value):_refresh_city_stock_detail())
	_stock_empty=CheckButton.new();_stock_empty.text="Show empty";_stock_empty.tooltip_text="Include known catalog resources with zero available or held stock";_stock_empty.custom_minimum_size.y=48;_stock_empty.toggled.connect(func(_on):_refresh_city_stock_detail());stock_filters.add_child(_stock_empty)
	_stores_toggle=Button.new();_stores_toggle.name="StockStorageOverview";_stores_toggle.text="Stores & cargo";_stores_toggle.visible=false;_stores_toggle.pressed.connect(_toggle_storage_overview);stock_filters.add_child(_stores_toggle)
	_stores_prev=Button.new();_stores_prev.name="StoragePrevious";_stores_prev.text="Previous";_stores_prev.visible=false;_stores_prev.pressed.connect(_storage_page.bind("before"));stock_filters.add_child(_stores_prev)
	_stores_next=Button.new();_stores_next.name="StorageNext";_stores_next.text="Next";_stores_next.visible=false;_stores_next.pressed.connect(_storage_page.bind("after"));stock_filters.add_child(_stores_next)
	_stock_detail=RichTextLabel.new();_stock_detail.scroll_active=true;_stock_detail.size_flags_vertical=Control.SIZE_EXPAND_FILL;_stock_detail.custom_minimum_size=Vector2(270,120);stock_column.add_child(_stock_detail)
	_style_catalog_detail(_stock_detail)
	var stock_footer:=HBoxContainer.new();stock_column.add_child(stock_footer)
	_stock_guide_picker=OptionButton.new();_stock_guide_picker.name="StockGuideResource";_stock_guide_picker.fit_to_longest_item=false;_stock_guide_picker.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;_stock_guide_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_stock_guide_picker.custom_minimum_size.y=48;stock_footer.add_child(_stock_guide_picker)
	_stock_guide_picker.item_selected.connect(func(i):_stock_guide_selection=str(_stock_guide_picker.get_item_metadata(i)))
	_stock_guide_button=Button.new();_stock_guide_button.name="OpenCategoryStockGuide";_stock_guide_button.text="Guide";_stock_guide_button.tooltip_text="Open selected exact resource in the world guide";_stock_guide_button.custom_minimum_size.y=48;stock_footer.add_child(_stock_guide_button)
	_stock_guide_button.pressed.connect(_open_category_stock_guide)
	_stock_guide_picker.hide();_stock_guide_button.hide()
	_close_control(_stock_dialog,stock_footer)
	_last_style_key=Vector3.ZERO;choosing_camp(_choosing_camp);_refresh_summary()

# Shared presentation only for exact resource and research owners. Use
# existing local icon artwork; small fixed header and scrollable detail
# surface, not an extra row competing with physically sized actions.
func _catalog_panel_header(column:VBoxContainer,title:Label,icon_key:String)->Dictionary:
	var panel:=PanelContainer.new();panel.name="ManagementHeader"
	panel.add_theme_stylebox_override("panel",ThemeFactory.box(CITY_SEA,CITY_LINE,6,7,2))
	column.add_child(panel);column.move_child(panel,0)
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",6);panel.add_child(row)
	var icon:=TextureRect.new();icon.texture=Art.icon(icon_key,CITY_CREAM);icon.custom_minimum_size=Vector2(20,20)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical=Control.SIZE_SHRINK_CENTER;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(icon)
	title.reparent(row,false);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color",CITY_CREAM)
	title.clip_text=true;title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var metrics:=VBoxContainer.new();metrics.custom_minimum_size.x=88;metrics.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	metrics.add_theme_constant_override("separation",0);row.add_child(metrics)
	var metric:=Label.new();metric.name="OwnerMetric";metric.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	metric.text="—";metric.add_theme_font_size_override("font_size",_small_font)
	metric.add_theme_color_override("font_color",CITY_CREAM);metrics.add_child(metric)
	var meter:=ProgressBar.new();meter.name="OwnerProgress";meter.show_percentage=false;meter.min_value=0.0;meter.max_value=1.0
	meter.value=0.0;meter.custom_minimum_size.y=8.0;meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
	meter.add_theme_stylebox_override("background",ThemeFactory.box(Color("#173c39"),Color("#9abcae"),4,0,0))
	meter.add_theme_stylebox_override("fill",ThemeFactory.box(Color("#bbddc5"),Color("#bbddc5"),3,0,0))
	metrics.add_child(meter)
	return {"metric":metric,"meter":meter}

static func _style_catalog_detail(detail:RichTextLabel)->void:
	detail.bbcode_enabled=true
	detail.add_theme_stylebox_override("normal",ThemeFactory.box(Color("#faf8ec"),CITY_LINE,6,8,5))
	detail.add_theme_color_override("default_color",CITY_INK)
	detail.add_theme_constant_override("line_separation",3)

# Text values from exact catalog and route labels must stay text even
# when the resource contains a literal opening bracket.
static func _catalog_escape(value:String)->String:
	return value.replace("[","[lb]")
static func _catalog_heading(value:String)->String:
	return "[color=#285b57][b]"+_catalog_escape(value)+"[/b][/color]"
static func _catalog_hint(value:String)->String:
	return "[color=#52665c]"+_catalog_escape(value)+"[/color]"
static func _catalog_row(value:String,odd:bool,muted:bool=false)->String:
	var content:=_catalog_hint(value) if muted else _catalog_escape(value)
	return "[bgcolor=#e7eee2]"+content+"[/bgcolor]" if odd else content

static func _show_catalog_metric(label:Label,meter:ProgressBar,amount:int,capacity:int,caption:String)->void:
	if is_instance_valid(label):
		label.text="%s/%s"%[amount,capacity] if capacity>0 else str(amount)
		label.tooltip_text=caption
	if is_instance_valid(meter):
		meter.visible=capacity>0;meter.max_value=maxi(1,capacity);meter.value=clampi(amount,0,maxi(0,capacity))
		meter.tooltip_text=caption

func configure_city_stock_guide(provider:Callable)->void:
	_stock_guide_provider=provider
	_city_stock_detail_key.clear()
	_refresh_city_stock_detail()

## A bounded picker for the exact displayed rows. Large categories still
## show every stock line; narrow the existing search before opening guidance.
func _refresh_stock_guide(rows:Array)->void:
	if not is_instance_valid(_stock_guide_picker):return
	var enabled:=_stock_guide_provider.is_valid() and not _stores_mode
	_stock_guide_picker.visible=enabled;_stock_guide_button.visible=enabled
	if not enabled:return
	var ids:Array=rows.map(func(row):return str(row.id)) if rows.size()<=STOCK_GUIDE_LIMIT else []
	var previous:=_stock_guide_selection
	if ids!=_stock_guide_ids or _stock_guide_picker.item_count==0 or ids.is_empty():
		_stock_guide_ids=ids;_stock_guide_picker.clear()
		if ids.is_empty():
			_stock_guide_picker.add_item("Search to narrow guide choices" if rows.size()>STOCK_GUIDE_LIMIT else "No matching resource")
			_stock_guide_picker.set_item_metadata(0,"");_stock_guide_selection=""
		else:
			for row in rows:
				_stock_guide_picker.add_item(str(row.name)+" · "+str(row.category))
				_stock_guide_picker.set_item_metadata(_stock_guide_picker.item_count-1,str(row.id))
			var exact:=_stock_search.text.strip_edges().to_lower()
			var preferred:=exact if exact in ids else previous
			_stock_guide_picker.select(maxi(0,ids.find(preferred)))
			_stock_guide_selection=str(_stock_guide_picker.get_selected_metadata())
	_stock_guide_picker.disabled=ids.is_empty();_stock_guide_button.disabled=ids.is_empty()

func _open_category_stock_guide()->void:
	if not is_instance_valid(_stock_dialog) or not _stock_dialog.visible or _stores_mode or not _stock_guide_provider.is_valid() or not is_instance_valid(_stock_guide_button) or _stock_guide_button.disabled:return
	var requested:=_stock_guide_selection
	_refresh_city_stock_detail()
	if requested.is_empty() or requested!=_stock_guide_selection or requested not in _stock_guide_ids or _stock_guide_button.disabled:return
	if bool(_stock_guide_provider.call(requested)):_stock_dialog.hide()

func configure_city_storage(provider:Callable)->void:
	_stores_provider=provider
	if is_instance_valid(_stores_toggle):_stores_toggle.visible=provider.is_valid();_last_style_key=Vector3.ZERO;_queue_layout()
func _set_storage_overview(enabled:bool)->void:
	_stores_mode=enabled and _stores_provider.is_valid()
	if not is_instance_valid(_stores_toggle):return
	_stores_toggle.text="Resources" if _stores_mode else "Stores & cargo"
	_stock_search.visible=not _stores_mode;_stock_empty.visible=not _stores_mode
	_stock_guide_selection="";_stock_guide_ids.clear()
	_refresh_stock_guide([])
	_stores_prev.visible=_stores_mode;_stores_next.visible=_stores_mode
	_stores_prev.disabled=true;_stores_next.disabled=true
	_stock_title.text="Storage sites & cargo" if _stores_mode else _open_stock_group+" inventory"
	_stock_metric.text="—";_stock_meter.hide()
	_stock_meter.value=0.0
	_city_stock_detail_key.clear()
	_stores_cursor="";_stores_direction="after";_stores_page={};_stores_last_update=-100000
func _toggle_storage_overview()->void:
	_set_storage_overview(not _stores_mode)
	_refresh_city_stock_detail();_queue_layout()
func _storage_page(direction:String)->void:
	if not _stores_mode or _stores_page.is_empty():return
	if direction=="before" and bool(_stores_page.get("has_previous",false)):_stores_cursor=str(_stores_page.first)
	elif direction=="after" and bool(_stores_page.get("has_next",false)):_stores_cursor=str(_stores_page.last)
	else:return
	_stores_direction=direction;_stores_last_update=-100000;_refresh_storage_overview()
func _refresh_storage_overview()->void:
	if not _stores_mode or not _stores_provider.is_valid() or not _stock_dialog.visible:return
	# This read-only local report does not copy the global stock or job
	# history. At most one refresh per second while visible, immediately on paging.
	var now:=Time.get_ticks_msec()
	if now-_stores_last_update<1000:return
	_stores_last_update=now
	var state:Variant=_stores_provider.call(_stores_cursor,_stores_direction)
	if not state is Dictionary or state.is_empty():
		_stores_page={};_stores_prev.disabled=true;_stores_next.disabled=true
		_stock_metric.text="—";_stock_metric.tooltip_text="Awaiting completed day";_stock_meter.hide();_stock_meter.value=0.0
		_stock_detail.text=_catalog_hint("Wait for the completed city day. No new stock or cargo is granted.")
		return
	# If the camera moved or a site is removed between pages, recover to
	# the first currently valid page instead of keeping stale rows.
	if state.get("rows",[]).is_empty() and not _stores_cursor.is_empty():
		_stores_cursor="";_stores_direction="after";state=_stores_provider.call("","after")
		if not state is Dictionary or state.is_empty():_stores_page={};_stores_prev.disabled=true;_stores_next.disabled=true;_stock_metric.text="—";_stock_metric.tooltip_text="Storage report unavailable";_stock_meter.hide();_stock_meter.value=0.0;_stock_detail.text=_catalog_hint("Storage report unavailable.");return
	_stores_page=state
	_stores_prev.disabled=not bool(state.has_previous);_stores_next.disabled=not bool(state.has_next)
	var total:Dictionary=state.totals
	_show_catalog_metric(_stock_metric,_stock_meter,int(total.held),int(total.capacity),"Occupied stock capacity. Incoming reserved slots are shown separately.")
	var lines:PackedStringArray=[_catalog_heading("Day %d · completed local stores within %d m of camera"%[int(state.day),int(state.radius_m)]),_catalog_escape("%d sites · %d operational · %d held / %d capacity · %d reserved slots · %d free · %d lots"%[total.sites,total.operational,total.held,total.capacity,total.incoming_slots,total.free,total.lots]),_catalog_hint("Held stock is not globally available. Reserved slots are capacity claims, not additional goods. Free capacity also requires available lots and access.")]
	var route_labels:Dictionary={}
	for site in state.rows:
		var access:="Needs completion of repair" if not site.operational else "Nearby access" if site.in_reach else "Move closer to access"
		var site_label:="%s · %d m"%[site.name,site.distance_m]
		route_labels[str(site.id)]=site_label
		lines.append(_catalog_heading(site_label))
		# No asset/instance IDs on the player-facing summary. Actual stable
		# IDs stay in the page cursor and route metadata.
		var available:="%d free · %d lots · %d reserved slots · %s"%[site.free,site.lots,site.incoming_slots,access]
		lines.append(_catalog_row("Held %d / %d · "%[site.held,site.capacity]+available,route_labels.size()%2==0,not bool(site.operational)))
	if state.rows.is_empty():lines.append(_catalog_hint("No completed storage sites in this local area."))
	var cargo:Dictionary=state.get("cargo",{})
	lines.append("")
	lines.append(_catalog_heading("Cargo — all authorized city routes"))
	if cargo.is_empty():lines.append(_catalog_hint("Cargo report unavailable."));_stock_detail.text="\n".join(lines);return
	lines.append(_catalog_heading("Queued: %d jobs, %d units already held at source."%[cargo.queued.size(),cargo.queued_units]))
	lines.append(_catalog_hint("Not additional stock."))
	for item in cargo.queued:lines.append(_catalog_escape("%d %s · %s → %s"%[item.units,item.name,_storage_route_caption(str(item.source),route_labels),_storage_route_caption(str(item.destination),route_labels)]))
	lines.append(_catalog_heading("In transit: %d jobs, %d units in cargo custody."%[cargo.transit.size(),cargo.transit_units]))
	lines.append(_catalog_hint("Not held locally or available."))
	for item in cargo.transit:
		var returning:bool=item.status=="returning"
		lines.append(_catalog_escape("%d %s · %s → %s · %s"%[item.units,item.name,_storage_route_caption(str(item.destination if returning else item.source),route_labels),_storage_route_caption(str(item.source if returning else item.destination),route_labels),item.status.capitalize()]))
	var output:="\n".join(lines)
	if _stock_detail.text!=output:_stock_detail.text=output

static func _storage_route_caption(id:String,labels:Dictionary)->String:
	if labels.has(id):return str(labels[id])
	# Routes outside the visible page may have no observed name. Preserve
	# an ordinal when it actually exists, rather than invent a store name.
	var serial:=id.get_slice("-",id.get_slice_count("-")-1)
	return "Store "+str(int(serial)) if serial.is_valid_int() else "Other store"

func configure_city_research(provider:Callable,dispatch:Callable)->void:
	_research_provider=provider;_research_dispatch=dispatch
	_research_button=Button.new();_research_button.name="SettlementResearch";_research_button.tooltip_text="Technology families and research points"
	_city_button(_research_button,Art.icon("Research"),false);_research_button.text="0 RP"
	_city_dock_row.add_child(_research_button);_city_dock_row.move_child(_research_button,mini(1,_city_dock_row.get_child_count()-1))
	_research_button.pressed.connect(_open_research)
	var view:=_new_modal("Technology research","SettlementResearchDialog")
	_research_dialog=view.overlay
	var card:PanelContainer=_modal_cards[_research_dialog]
	card.theme=ThemeFactory.create_city();card.add_theme_stylebox_override("panel",ThemeFactory.city_panel(10,8))
	var column:VBoxContainer=view.column
	_research_title=column.get_child(0);_research_title.add_theme_color_override("font_color",CITY_INK)
	var research_header:=_catalog_panel_header(column,_research_title,"Research")
	_research_metric=research_header.metric;_research_meter=research_header.meter
	column.add_theme_constant_override("separation",5)
	var filters:=HBoxContainer.new();column.add_child(filters)
	_research_filter=OptionButton.new();_research_filter.fit_to_longest_item=false;_research_filter.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;_research_filter.custom_minimum_size.y=36;_research_filter.size_flags_horizontal=Control.SIZE_EXPAND_FILL;filters.add_child(_research_filter)
	_research_filter.item_selected.connect(func(i):
		_research_exact_target="";_research_category=_research_filter.get_item_text(i);_research_offset=0;_permit_research_default();_refresh_research())
	_research_branch_filter=OptionButton.new();_research_branch_filter.fit_to_longest_item=false;_research_branch_filter.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;_research_branch_filter.custom_minimum_size.y=36;_research_branch_filter.size_flags_horizontal=Control.SIZE_EXPAND_FILL;filters.add_child(_research_branch_filter)
	_research_branch_filter.item_selected.connect(func(i):
		_research_exact_target="";_research_branch=str(_research_branch_filter.get_item_metadata(i));_research_offset=0;_permit_research_default();_refresh_research())
	_research_status_filter=OptionButton.new();_research_status_filter.fit_to_longest_item=false;_research_status_filter.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;_research_status_filter.custom_minimum_size.y=36;_research_status_filter.size_flags_horizontal=Control.SIZE_EXPAND_FILL;filters.add_child(_research_status_filter)
	_research_status_filter.item_selected.connect(func(i):
		_research_exact_target="";_research_status=str(_research_status_filter.get_item_metadata(i));_research_offset=0;_permit_research_default();_refresh_research())
	var search_row:=filters
	_research_search=LineEdit.new();_research_search.placeholder_text="Find technology or building";_research_search.max_length=128;_research_search.custom_minimum_size=Vector2(100,34);_research_search.size_flags_horizontal=Control.SIZE_EXPAND_FILL;search_row.add_child(_research_search)
	_research_search.text_changed.connect(func(_value):_research_exact_target="";_research_offset=0;_permit_research_default())
	_research_search.text_submitted.connect(func(_value):_research_exact_target="";_research_offset=0;_permit_research_default();_refresh_research())
	_research_prev=Button.new();_research_prev.text="‹";_research_prev.custom_minimum_size=Vector2(36,34);search_row.add_child(_research_prev)
	_research_prev.pressed.connect(func():_research_offset=maxi(0,_research_offset-RESEARCH_PAGE_SIZE);_permit_research_default();_refresh_research())
	_research_page=Label.new();_research_page.text="0/0";search_row.add_child(_research_page)
	_research_next=Button.new();_research_next.text="›";_research_next.custom_minimum_size=Vector2(36,34);search_row.add_child(_research_next)
	_research_next.pressed.connect(func():
		if _research_next_offset>=0:_research_offset=_research_next_offset;_permit_research_default();_refresh_research())
	var body:=HBoxContainer.new();body.size_flags_vertical=Control.SIZE_EXPAND_FILL;column.add_child(body)
	_research_list=ResearchTreePanel.new();body.add_child(_research_list)
	_research_list.put_category_picker(_research_filter)
	_research_list.item_selected.connect(func(i):
		if i>=0 and i<_research_rows.size():_research_action_ticket.clear();_research_selection=_research_rows[i].id;_describe_research())
	_research_list.context_selected.connect(func(id):open_research_family(id))
	_research_list.category_selected.connect(func(category):
		_research_exact_target="";_research_search.text="";_research_category=category;_research_branch="";_research_offset=0;_permit_research_default();_refresh_research())
	_research_info=RichTextLabel.new();_research_info.scroll_active=true;_research_info.custom_minimum_size=Vector2(190,90);_research_info.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_research_info.size_flags_stretch_ratio=.58;body.add_child(_research_info)
	_style_catalog_detail(_research_info)
	var buttons:=HBoxContainer.new();column.add_child(buttons)
	_research_unlock=Button.new();_research_unlock.text="Spend points";_research_unlock.custom_minimum_size.y=48;_research_unlock.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_research_unlock.button_down.connect(_capture_research_action.bind("unlock"))
	_research_unlock.button_up.connect(_finish_research_hold.bind("unlock"))
	_research_unlock.pressed.connect(_commit_research_unlock)
	buttons.add_child(_research_unlock)
	_research_prerequisite=Button.new();_research_prerequisite.name="ReviewResearchPrerequisite";_research_prerequisite.text="Prerequisite";_research_prerequisite.custom_minimum_size.y=48;_research_prerequisite.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_research_prerequisite.button_down.connect(_capture_research_action.bind("prerequisite"))
	_research_prerequisite.button_up.connect(_finish_research_hold.bind("prerequisite"))
	_research_prerequisite.pressed.connect(_review_research_prerequisite)
	buttons.add_child(_research_prerequisite);_research_prerequisite.hide()
	_research_details_button=Button.new();_research_details_button.name="TechnologyDetailsToggle"
	_research_details_button.text="Details";_research_details_button.tooltip_text="Read the selected technology requirements and unlocks"
	_research_details_button.custom_minimum_size.y=48;_research_details_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_research_details_button.pressed.connect(func():
		_research_details_open=not _research_details_open;_research_action_ticket.clear();_layout_research_workspace();_queue_layout())
	buttons.add_child(_research_details_button);_research_details_button.hide()
	_close_control(_research_dialog,buttons)
	_research_dialog.visibility_changed.connect(func():
		if not _research_dialog.visible:
			_research_action_ticket.clear();_research_details_open=false)
	_research_button.visible=not _choosing_camp;_last_style_key=Vector3.ZERO;_queue_layout()

# Only explicit navigation may intentionally choose another default row.
# While editing a search, immediately disarm the old displayed actions.
func _permit_research_default()->void:
	_research_allow_default=true
	_research_action_ticket.clear()
	_research_signature=""
	if is_instance_valid(_research_unlock):_research_unlock.disabled=true
	if is_instance_valid(_research_prerequisite):_research_prerequisite.disabled=true

func _layout_research_workspace()->void:
	if not is_instance_valid(_research_details_button):return
	var physical:=Geometry.screen_from_local(_root)
	_research_compact=_root.size.y*physical.y.length()<400.0 or _root.size.x*physical.x.length()<850.0
	if not _research_compact:_research_details_open=false
	_research_details_button.visible=_research_compact
	_research_details_button.text="Tree" if _research_details_open else "Details"
	_research_details_button.tooltip_text="Return to connected research tree" if _research_details_open else "Read selected technology details"
	_research_list.visible=not _research_compact or not _research_details_open
	_research_info.visible=not _research_compact or _research_details_open
	_research_list.set_density(_touch,_font,_small_font,_research_compact)
	_research_info.add_theme_font_size_override("normal_font_size",maxi(_small_font,ceili(12.0/maxf(.15,physical.y.length()))) if _research_compact else _font)
	_research_search.placeholder_text="Find technology" if _research_compact else "Find technology or building"

func _open_research()->void:
	if not is_instance_valid(_research_dialog):return
	_research_details_open=false
	if not _research_exact_target.is_empty():
		_research_exact_target="";_research_offset=0;_research_search.text=""
	_permit_research_default()
	_popup(_research_dialog,Vector2(1120,650));_refresh_research()

## External read-only deep link into an exact actual family. Preflight
## the authority before opening; never send the purchase dispatcher.
func open_research_family(id:String)->bool:
	if not is_instance_valid(_research_dialog) or not _research_provider.is_valid() or id.is_empty() or id.length()>125:return false
	var checked:Dictionary=_research_provider.call("All",0,1,"id:"+id,"","all")
	var candidates:Array=checked.get("nodes",[])
	if candidates.size()!=1 or str(candidates[0].get("id",""))!=id:return false
	_research_details_open=false
	_research_category="All";_research_branch="";_research_status="all";_research_offset=0
	_research_search.text="";_research_exact_target=id;_research_search.release_focus()
	_research_action_ticket.clear()
	_research_allow_default=false
	_research_owner_key=str(checked.get("owner_key",""))
	_research_selection=id;_research_message="";_research_signature=""
	_popup(_research_dialog,Vector2(1120,650));_refresh_research()
	if _research_selection!=id:_research_dialog.hide();return false
	return true

# Capture the family and owner the player actually touched, not whatever
# a periodic refresh happens to select when the finger is released.
func _capture_research_action(kind:String)->void:
	_research_action_ticket.clear()
	if not is_instance_valid(_research_dialog) or not _research_dialog.visible or _research_selection.is_empty() or _research_owner_key.is_empty():return
	var button:Button=_research_unlock if kind=="unlock" else _research_prerequisite
	if not is_instance_valid(button) or not button.visible or button.disabled:return
	for row in _research_rows:
		if row.id!=_research_selection:continue
		var target:String=str(row.id) if kind=="unlock" else str(row.get("missing_prerequisite_id",""))
		if target.is_empty() or (kind=="unlock" and (not bool(row.ready) or _research_calendar_busy)):return
		_research_action_serial+=1
		_research_action_ticket={"kind":kind,"owner":_research_owner_key,"family":str(row.id),"target":target,"serial":_research_action_serial}
		return

# A cancelled drag/release must not leave a usable gesture ticket. Defer
# cleanup so a normal BaseButton pressed signal can consume it first.
func _finish_research_hold(kind:String)->void:
	if _research_action_ticket.get("kind")==kind:
		_expire_research_hold.call_deferred(int(_research_action_ticket.serial))

func _expire_research_hold(serial:int)->void:
	if int(_research_action_ticket.get("serial",-1))==serial:_research_action_ticket.clear()

func _take_research_action(kind:String)->Dictionary:
	var ticket:=_research_action_ticket.duplicate()
	_research_action_ticket.clear()
	if ticket.get("kind")!=kind or not is_instance_valid(_research_dialog) or not _research_dialog.visible:return {}
	var button:Button=_research_unlock if kind=="unlock" else _research_prerequisite
	if not is_instance_valid(button) or not button.visible or button.disabled:return {}
	# Requery even if the normal periodic refresh has not fired yet.
	_refresh_research()
	if ticket.owner!=_research_owner_key or ticket.family!=_research_selection or button.disabled or not button.visible:return {}
	for row in _research_rows:
		if row.id!=ticket.family:continue
		if kind=="unlock":
			if bool(row.ready) and not _research_calendar_busy and str(row.id)==ticket.target:return ticket
		elif str(row.get("missing_prerequisite_id",""))==ticket.target:return ticket
		return {}
	return {}

func _commit_research_unlock()->void:
	var ticket:=_take_research_action("unlock")
	if ticket.is_empty() or not _research_dispatch.is_valid():return
	var result:Dictionary=_research_dispatch.call(str(ticket.family))
	_research_message=str(result.get("reason","Research unavailable"));_research_signature="";_refresh_research()

func _review_research_prerequisite()->void:
	var ticket:=_take_research_action("prerequisite")
	if ticket.is_empty():return
	var target:=str(ticket.target)
	_research_category="All";_research_branch="";_research_status="all";_research_offset=0
	_research_search.text="";_research_exact_target=target;_research_search.release_focus()
	_research_allow_default=false
	_research_selection=target;_research_message="";_research_signature=""
	_refresh_research()

func _catalog_summary(state:Dictionary)->String:
	if not state.has("grant_count"):return ""
	return "Research progress • %d/%d playable families completed"%[int(state.get("purchased_playable_count",state.purchased_count)),int(state.get("playable_node_count",state.node_count))]

static func _research_horizon_text(horizon:Dictionary)->String:
	if horizon.is_empty():return ""
	var slots:=int(horizon.get("receipt_remaining",0))
	if not bool(horizon.get("active",false)):return "No active point clock. Production receipts remaining: %d."%slots
	var minutes:=ceili(float(horizon.get("real_seconds_1x",0))/60.0)
	var hours:=floori(float(minutes)/60.0)
	var names:Array=horizon.get("tier_names",[])
	var name:String=str(names[0]) if not names.is_empty() else "Education"
	if names.size()>1:name+=" and "+str(names.size()-1)+" tied clock(s)"
	var first:="Next earned point: %s, %d days. Nominal 1× time ~%dh %02dm if active clocks stay unchanged and uninterrupted; device speed may be slower."%[name,int(horizon.remaining_days),hours,minutes%60]
	var spare:=int(horizon.get("other_receipts_if_daily_survival",0))
	var second:="Production receipt slots remaining: %d."%slots
	if spare<0:second+=" At least %d short if one survival receipt/day continues."%absi(spare)
	else:second+=" If one survival receipt/day continues, at most %d slots remain for other work."%spare
	return first+"\n"+second+" Other owner limits may bind sooner; not a forecast."

# A player-facing estimate excludes the developer receipt ledger. The
# separate _research_horizon_text formatter retains diagnostic evidence.
static func _research_player_horizon_text(horizon:Dictionary)->String:
	if horizon.is_empty():return ""
	if not bool(horizon.get("active",false)):return "No active point clock."
	var names:Array=horizon.get("tier_names",[])
	var name:String=", ".join(names) if not names.is_empty() else "Education"
	var days:=int(horizon.get("remaining_days",0))
	return "Next earned point: %s · %dy %dd at current rates. Actual clock availability and device speed may be slower; not a forecast."%[name,floori(float(days)/365.0),days%365]

# A short estimate remains near the selected family name on small screens.
static func _research_next_line(horizon:Dictionary)->String:
	if horizon.is_empty():return ""
	if not bool(horizon.get("active",false)):return "No active point clock."
	var names:Array=horizon.get("tier_names",[])
	var name:String=str(names[0]) if not names.is_empty() else "Education"
	if names.size()>1:name+=" +%d tied"%(names.size()-1)
	var days:=int(horizon.get("remaining_days",0))
	return "Next point estimate: %s · %dy %dd"%[name,floori(float(days)/365.0),days%365]

# Read-only projection of the completed research owner's exact clock rows.
# Work-days are base-equivalent progress, not elapsed days when boosted.
static func _research_clock_text(state:Dictionary)->String:
	if not state.has("tiers"):return ""
	var bonus:=int(state.get("institute_bonus",0))
	var rows:PackedStringArray=["Education clocks • one point pool; same-tier schools do not stack"]
	if bool(state.get("calendar_busy",false)):rows.append("Calendar settling; clock status may update after the next completed day.")
	var horizon:=_research_player_horizon_text(state.get("horizon",{}))
	if not horizon.is_empty():rows.append(horizon)
	rows.append("School boost +%d%% from strongest operating institute (3/10/20%%; no stacking). Unaided discovery is never boosted."%bonus)
	rows.append("Ordinary operating schools qualify; practical schools also need a recorded teacher. Unaided clock runs only without an active school.")
	rows.append("Work-days measure base-rate equivalent progress; left = estimated game time at shown rate.")
	for tier in state.get("tiers",[]):
		var years:=int(tier.years)
		var remaining:=int(tier.remaining_days)
		var left_years:=floori(float(remaining)/365.0)
		var left_days:=remaining%365
		var rate:=100 if str(tier.id)=="fallback" else 100+bonus
		var active:=bool(tier.active)
		var progress:=float(tier.get("progress_days",0.0))
		var progress_text:=str(int(progress)) if progress==floorf(progress) else String.num(progress,2)
		rows.append("%s · %s · 1 RP/%dy base\n%s/%d work-days • %d%% rate • %dy %dd %s"%[
			str(tier.name),"active" if active else "paused",years,
			progress_text,years*365,rate,left_years,left_days,
			"left" if active else "left if resumed"])
	return "\n".join(rows)

# Stable exact deep links are kept outside visible player search text.
func _research_query_text()->String:
	return "id:"+_research_exact_target if _research_search.text.is_empty() and not _research_exact_target.is_empty() else _research_search.text

func _refresh_research()->void:
	if not is_instance_valid(_research_dialog) or not _research_dialog.visible or not _research_provider.is_valid():return
	var state:Dictionary=_research_provider.call(_research_category,_research_offset,RESEARCH_PAGE_SIZE,_research_query_text(),_research_branch,_research_status)
	# A researched row can leave the Ready page immediately. Return to the
	# last actual page instead of showing a stale empty page after purchase.
	var available_total:=int(state.get("total",0))
	if _research_offset>0 and _research_offset>=available_total:
		_research_offset=maxi(0,floori(float(available_total-1)/float(RESEARCH_PAGE_SIZE))*RESEARCH_PAGE_SIZE)
		state=_research_provider.call(_research_category,_research_offset,RESEARCH_PAGE_SIZE,_research_query_text(),_research_branch,_research_status)
	var owner_key:=str(state.get("owner_key",""))
	if owner_key!=_research_owner_key:
		_research_action_ticket.clear()
		if not _research_owner_key.is_empty():_research_selection=""
		_research_owner_key=owner_key
	var signature:=JSON.stringify(state)
	if signature==_research_signature:return
	_research_signature=signature
	_research_summary=_catalog_summary(state)
	_research_title.text="Research • %d points • schools +%d%%"%[int(state.get("points",0)),int(state.get("institute_bonus",0))]
	_research_title.tooltip_text="Only the strongest operating institute accelerates school work; no duplicate boost and no unaided boost."
	var completed:=int(state.get("purchased_playable_count",state.get("purchased_count",0)))
	var playable_total:=int(state.get("playable_node_count",state.get("node_count",0)))
	_show_catalog_metric(_research_metric,_research_meter,completed,playable_total,"Completed playable research families (reference-only entries do not count).")
	_research_progress=_research_clock_text(state)
	_research_next_summary=_research_next_line(state.get("horizon",{}))
	var categories:Array=state.get("categories",["All"])
	if _research_category not in categories:_research_category="All"
	_research_filter.clear()
	for category in categories:
		_research_filter.add_item(str(category))
		if category==_research_category:_research_filter.select(_research_filter.item_count-1)
	_research_list.set_categories(categories,_research_category)
	_research_branch_filter.clear();_research_branch_filter.add_item("All branches");_research_branch_filter.set_item_metadata(0,"")
	_research_branch_filter.tooltip_text="Branch counts show purchased / playable families; reference-only designs are not progression requirements"
	var branch_found:bool=_research_branch.is_empty()
	for branch in state.get("branches",[]):
		var playable:=int(branch.get("playable_count",branch.count))
		var owned:=int(branch.get("purchased_playable_count",0))
		_research_branch_filter.add_item(str(branch.name)+" (%d/%d)"%[owned,playable])
		var index:=_research_branch_filter.item_count-1
		_research_branch_filter.set_item_metadata(index,str(branch.id))
		if str(branch.id)==_research_branch:_research_branch_filter.select(index);branch_found=true
	if not branch_found:_research_branch="";_research_branch_filter.select(0)
	_research_calendar_busy=bool(state.get("calendar_busy",false))
	var counts:Dictionary=state.get("status_counts",{})
	_research_status_filter.clear()
	for id in RESEARCH_STATUS_LABELS:
		_research_status_filter.add_item(str(RESEARCH_STATUS_LABELS[id])+" ("+str(counts.get(id,0))+")")
		var option:=_research_status_filter.item_count-1
		_research_status_filter.set_item_metadata(option,id)
		if id==_research_status:_research_status_filter.select(option)
	_research_status_filter.tooltip_text="Filter the actual catalog by current points, prerequisites and era"
	_research_rows=state.get("nodes",[])
	_research_next_offset=int(state.get("next_offset",-1));var total:=int(state.get("total",0))
	_research_page.text="%d–%d/%d"%[mini(_research_offset+1,total),mini(_research_offset+_research_rows.size(),total),total]
	_research_prev.disabled=_research_offset==0;_research_next.disabled=_research_next_offset<0
	_research_filter.tooltip_text="%d catalog research families · %d purpose branches"%[int(state.get("node_count",0)),int(state.get("branch_count",0))]
	_research_list.set_rows(_research_rows)
	var index:=-1
	for i in _research_rows.size():
		if _research_rows[i].id==_research_selection:index=i
	if index<0 and _research_allow_default and not _research_rows.is_empty():index=0
	_research_allow_default=false
	var selected:=str(_research_rows[index].id) if index>=0 else ""
	var changed_selection:=selected!=_research_selection
	if changed_selection:_research_action_ticket.clear()
	_research_selection=selected
	_research_list.select(index,index>=0 and (changed_selection or not _research_exact_target.is_empty()))
	_describe_research()

## Whole path cost is a budget estimate, not a purchase command. The
## existing button still opens only one exact missing predecessor.
static func _research_path_text(path:Dictionary)->String:
	if int(path.get("remaining_steps",0))<=1:return ""
	var rows:PackedStringArray=["Remaining research path: %d RP across %d families (one at a time)"%[int(path.total_cost),int(path.remaining_steps)]]
	if int(path.shortfall)>0:rows.append("Earn %d more RP for the whole path."%int(path.shortfall))
	if not str(path.era).is_empty():rows.append("Later steps need "+str(path.era)+".")
	for step in path.next_steps:rows.append("%s · %s · %d RP"%[str(step.name),str(step.era),int(step.cost)])
	if int(path.omitted_steps)>0:rows.append("+%d further steps"%int(path.omitted_steps))
	return "\n".join(rows)

# Render the owner-provided details in clear groups; no change to the
# underlying point clocks, prerequisite path or exact purchase identity.
static func _research_detail_markup(sections:PackedStringArray)->String:
	var result:PackedStringArray=[]
	var first:=true
	for section in sections:
		for line in section.split("\n",true):
			if first or line.begins_with("Next point estimate:") or line.begins_with("Research progress") or line.begins_with("Education clocks") or line.begins_with("Remaining research path:") or line.begins_with("Unlocks ") or line in ["Related recipes:","Knowledge:"]:
				result.append(_catalog_heading(line))
			elif line.begins_with("Still needed") or line.begins_with("Cost:"):
				result.append("[color=#85531f][b]"+_catalog_escape(line)+"[/b][/color]")
			elif line.begins_with("Ready to research") or line.begins_with("Paid "):
				result.append("[color=#2e6845][b]"+_catalog_escape(line)+"[/b][/color]")
			else:result.append(_catalog_escape(line))
			first=false
	return "\n".join(result)

func _describe_research()->void:
	if is_instance_valid(_research_prerequisite):
		_research_prerequisite.hide();_research_prerequisite.disabled=true
	for row in _research_rows:
		if row.id!=_research_selection:continue
		var lines:PackedStringArray=[str(row.name)+" • "+str(row.era)]
		if not _research_next_summary.is_empty():lines.append(_research_next_summary)
		lines.append(str(row.get("description","")))
		if not row.get("requirements_left",[]).is_empty():
			lines.append("Still needed • "+", ".join(row.requirements_left))
		elif row.ready:lines.append("Ready to research")
		elif row.get("status")=="ready" and _research_calendar_busy:lines.append("Eligible • wait for completed simulation work")
		elif not str(row.prerequisite).is_empty():lines.append("Prerequisite • "+str(row.prerequisite))
		if row.unlocked:lines.append("Paid %d RP%s"%[int(row.get("paid_cost",row.cost))," (legacy cost retained)" if row.get("legacy_cost_preserved",false) else ""])
		else:lines.append("Cost: %d RP"%int(row.cost))
		var path_text:=_research_path_text(row.get("remaining_path",{}))
		if not path_text.is_empty():lines.append(path_text)
		if not _research_summary.is_empty():lines.append(_research_summary)
		lines.append("Unlocks %d buildings and %d recipes."%[int(row.get("playable_building_count",0)),int(row.get("playable_recipe_count",0))])
		if row.get("playability")=="reference_only":lines.append("Reference only: there is no operational unlock yet.")
		var references:int=row.buildings.size()-int(row.get("playable_building_count",row.buildings.size()))
		if references>0:lines.append("Related reference designs are not unlocked as working buildings.")
		# Keep point-clock evidence ahead of potentially hundreds of linked
		# plans/recipes in the same scrollable details pane.
		for method in row.get("methods",[]):lines.append("Method: "+str(method))
		if not _research_progress.is_empty():lines.append("\n"+_research_progress+"\n")
		lines.append("Categories: "+", ".join(row.categories))
		for building in row.buildings:lines.append("• "+str(building.name)+" ("+str(building.era)+")"+(" · Reference only" if building.get("playability")=="reference_only" else ""))
		if not row.get("unlock_technologies",[]).is_empty():
			lines.append("Knowledge:")
			for technology in row.unlock_technologies:lines.append("• "+str(technology.name))
		elif not row.grants.is_empty():lines.append("Knowledge: %d linked advances"%row.grants.size())
		if not row.recipes.is_empty():
			lines.append("Related recipes:")
			for recipe in row.recipes:lines.append("• "+str(recipe.name)+(" · Reference only" if recipe.get("playability")=="reference_only" else ""))
		if not _research_message.is_empty():lines.append(_research_message)
		_research_info.text=_research_detail_markup(lines)
		_research_unlock.disabled=not bool(row.ready)
		if is_instance_valid(_research_prerequisite) and not str(row.get("missing_prerequisite_id","")).is_empty():
			_research_prerequisite.show();_research_prerequisite.disabled=false
			_research_prerequisite.tooltip_text="Review "+str(row.prerequisite)+" (no points spent)"
		_research_unlock.text="Researched" if row.unlocked else ("Reference only" if row.get("playability")=="reference_only" else "Spend %d %s"%[int(row.cost),"point" if int(row.cost)==1 else "points"])
		return
	var prompt:="No research families match this filter" if _research_rows.is_empty() else "Select a technology family to continue."
	_research_info.text=_research_detail_markup(PackedStringArray([prompt,_research_summary,_research_progress]))
	_research_unlock.text="Spend points";_research_unlock.disabled=true

func configure_city_workforce(provider:Callable,staffing_provider:Callable=Callable(),arrival_dispatch:Callable=Callable())->void:
	_arrival_dispatch=arrival_dispatch
	_workforce_provider=provider;_staffing_provider=staffing_provider
	_workforce_button=Button.new();_workforce_button.name="SettlementWorkforce";_workforce_button.text="Workers";_workforce_button.tooltip_text="Citizen jobs and workforce statistics"
	_city_button(_workforce_button,Art.icon("People"),false);_city_dock_row.add_child(_workforce_button)
	_workforce_button.pressed.connect(_open_workforce)
	var view:=_new_modal("Citizen professions","SettlementWorkforceDialog")
	_workforce_dialog=view.overlay
	var card:PanelContainer=_modal_cards[_workforce_dialog]
	card.theme=ThemeFactory.create_city();card.add_theme_stylebox_override("panel",ThemeFactory.city_panel(14,12))
	var column:VBoxContainer=view.column
	var header:=HBoxContainer.new();column.add_child(header);column.move_child(header,0)
	var title:Label=column.get_child(1);title.reparent(header,false);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;title.add_theme_color_override("font_color",CITY_INK)
	_close_control(_workforce_dialog,header)
	_workforce_summary=Label.new();_workforce_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;column.add_child(_workforce_summary)
	var filters:=HBoxContainer.new();column.add_child(filters)
	_workforce_report_button=Button.new();_workforce_report_button.name="WorkforceReport";_workforce_report_button.text="Staffing";_workforce_report_button.tooltip_text="View actual work requests and school capacity"
	_workforce_report_button.custom_minimum_size=Vector2(_touch,_touch);_workforce_report_button.add_theme_font_size_override("font_size",_font);filters.add_child(_workforce_report_button)
	_workforce_report_button.visible=_staffing_provider.is_valid();_workforce_report_button.pressed.connect(_toggle_staffing_report)
	for accept in [true,false]:
		var choice:=Button.new()
		choice.text="Welcome 8" if accept else "Decline"
		choice.custom_minimum_size=Vector2(_touch,_touch)
		choice.add_theme_font_size_override("font_size",_font)
		choice.visible=false
		choice.pressed.connect(_answer_arrival.bind(accept))
		filters.add_child(choice)
		_arrival_buttons.append(choice)
	_workforce_search=LineEdit.new();_workforce_search.placeholder_text="Citizen name or profession";_workforce_search.max_length=96;_workforce_search.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_workforce_search.custom_minimum_size.y=38;filters.add_child(_workforce_search)
	_workforce_search.text_changed.connect(func(_value):_workforce_signature="";_refresh_workforce())
	_workforce_filter=OptionButton.new();_workforce_filter.custom_minimum_size=Vector2(100,38);filters.add_child(_workforce_filter)
	_workforce_filter.item_selected.connect(func(i):_workforce_role=_workforce_filter.get_item_text(i);_workforce_signature="";_refresh_workforce())
	_workforce_detail=RichTextLabel.new();_workforce_detail.scroll_active=true;_workforce_detail.custom_minimum_size=Vector2(240,94);_workforce_detail.size_flags_vertical=Control.SIZE_EXPAND_FILL;column.add_child(_workforce_detail)
	_workforce_button.visible=not _choosing_camp;_queue_layout()

func _answer_arrival(accept:bool)->void:
	if _arrival_wave<0 or not _arrival_dispatch.is_valid():return
	var result:Dictionary=_arrival_dispatch.call(_arrival_wave,accept)
	_workforce_signature=""
	_refresh_workforce()
	if not result.get("ok",false):_workforce_summary.text=str(result.get("reason","Offer unavailable"))

func _open_workforce()->void:
	if not is_instance_valid(_workforce_dialog):return
	_popup(_workforce_dialog,Vector2(660,425));_workforce_signature="";_refresh_workforce()

func _toggle_staffing_report()->void:
	if not _staffing_provider.is_valid():return
	_workforce_report_mode=not _workforce_report_mode
	_workforce_report_button.text="Residents" if _workforce_report_mode else "Staffing"
	_workforce_search.visible=not _workforce_report_mode
	_workforce_filter.visible=not _workforce_report_mode
	_workforce_signature="";_refresh_workforce();_queue_layout()

func _refresh_workforce()->void:
	if not is_instance_valid(_workforce_dialog) or not _workforce_dialog.visible or not _workforce_provider.is_valid():return
	# The aggregate report is separately requested only when visible; do
	# not materialize the resident/profile roster to display these totals.
	var state:Dictionary=_staffing_provider.call() if _workforce_report_mode and _staffing_provider.is_valid() else _workforce_provider.call()
	var offer:Dictionary=state.get("immigration",{})
	_arrival_wave=int(offer.wave) if _workforce_report_mode and _arrival_dispatch.is_valid() and offer.get("open",false) else -1
	for choice in _arrival_buttons:choice.visible=_arrival_wave>=0
	_arrival_buttons[0].disabled=not str(offer.get("reason","")).is_empty()
	if state.is_empty():
		_workforce_signature=""
		_workforce_summary.text="Awaiting completed simulation day"
		_workforce_detail.text="Citizen job data will refresh at the next completed simulation boundary."
		return
	var signature:=str(state.hash())+"|"+str(_workforce_report_mode)+"|"+_workforce_role+"|"+_workforce_search.text
	if signature==_workforce_signature:return
	_workforce_signature=signature
	_workforce_summary.text="Day %d · %d residents · %d available adults · %d recorded shifts"%[int(state.get("day",0)),int(state.get("population",0)),int(state.get("available",0)),int(state.get("worked",0))]
	var crisis:Dictionary=state.get("crisis",{})
	if int(crisis.get("ill",0))>0 or int(crisis.get("tax_strikers",0))>0:
		_workforce_summary.text+=" · %d ill · %d tax strikes"%[int(crisis.get("ill",0)),int(crisis.get("tax_strikers",0))]
	if _workforce_report_mode:
		_refresh_staffing_report(state)
		return
	var counts:Dictionary=state.get("counts",{})
	var options:Array=counts.keys();options.sort();options.push_front("All")
	if _workforce_role not in options:_workforce_role="All"
	_workforce_filter.clear()
	for option in options:
		_workforce_filter.add_item(str(option))
		if option==_workforce_role:_workforce_filter.select(_workforce_filter.item_count-1)
	var lines:PackedStringArray=["Actual completed-day jobs only. Unrecorded work is not assumed unemployment; citizens select work voluntarily."]
	for role in options:
		if role!="All":lines.append("%s: %d"%[str(role),int(counts[role])])
	lines.append("")
	var query:=_workforce_search.text.strip_edges().to_lower()
	var found:=0
	for row in state.get("residents",[]):
		if _workforce_role!="All" and str(row.role)!=_workforce_role:continue
		if not query.is_empty() and not ("%s %s %s"%[row.name,row.role,row.preference]).to_lower().contains(query):continue
		var detail:="%s · age %d · %s"%[row.name,int(row.age),row.role]
		if not str(row.station).is_empty():detail+=" · "+str(row.station)
		if row.has("paid"):detail+=" · %d OC paid"%int(row.paid)
		if row.has("health_note"):detail+=" · "+str(row.health_note)
		if row.has("labor_note"):detail+=" · "+str(row.labor_note)
		if not str(row.preference).is_empty() and str(row.role)=="No recorded shift":detail+=" · prefers "+str(row.preference)
		lines.append(detail);found+=1
	if found==0:lines.append("No residents matching this filter.")
	_workforce_detail.text="\n".join(lines)

func _refresh_staffing_report(state:Dictionary)->void:
	var lines:PackedStringArray=[]
	var offer:Dictionary=state.get("immigration",{})
	if offer.get("open",false):
		lines.append("ARRIVALS · %d adults waiting through day %d"%[offer.size,offer.deadline])
		lines.append("Beds %d/%d · 14-day reserves · food %d/%d · water %d/%d"%[offer.beds,offer.need,offer.food,offer.required,offer.water,offer.required])
		if offer.get("interim",0)>0:lines.append("%d of %d arrivals would use interim shelter"%[offer.interim,offer.size])
		var heat:Dictionary=offer.get("heating",{})
		if heat.has("low"):
			lines.append("Camp low %.1f°C · %d heating days · %d hearths · dry firewood %d/%d"%[heat.low,heat.days,heat.hearths,heat.available,heat.required])
			if not heat.warning.is_empty() and heat.reason.is_empty():lines.append("Advisory · "+heat.warning)
		lines.append("Ready to welcome. Work and meals begin tomorrow." if offer.reason.is_empty() else offer.reason)
	elif not offer.is_empty():
		lines.append("Immigration · %d welcomed · next offer day %d%s"%[offer.total,offer.next," · declined this wave" if offer.declined else ""])
	var demographics:Dictionary=state.get("demographics",{})
	if not demographics.is_empty():
		var housing:Dictionary=demographics.housing
		var month:Dictionary=demographics.month
		var ages:Dictionary=demographics.ages
		lines.append("POPULATION & HOUSING")
		lines.append("%d minors · %d adults (%d available) · %d male / %d female"%[int(demographics.minors),int(demographics.adults),int(demographics.available_adults),int(demographics.male),int(demographics.female)])
		lines.append("Age 0–1: %d · 2–5: %d · 6–11: %d · 12–17: %d · 18–59: %d · 60+: %d"%[int(ages.infant),int(ages["young-child"]),int(ages.child),int(ages.adolescent),int(ages.adult),int(ages.elder)])
		var cohorts:Dictionary=demographics.get("cohorts",{})
		if not cohorts.is_empty():
			lines.append("AGE COHORTS · living residents")
			var group:PackedStringArray=[]
			for row in cohorts.rows:
				group.append("%s: %d"%[row.label,row.count])
				if group.size()>=3:
					lines.append(" · ".join(group));group.clear()
			if not group.is_empty():lines.append(" · ".join(group))
			var peak:Dictionary=cohorts.adult_peak
			if not peak.is_empty():
				lines.append("Largest adult age cohort: %d–%d · %d residents"%[peak.lower,peak.upper,peak.count])
			var older:Dictionary=cohorts.older_peak
			if not older.is_empty():
				lines.append("Largest older age cohort: %d–%d · %d residents"%[older.lower,older.upper,older.count])
			lines.append("Same-age groups can concentrate future service and workforce changes. These are current age counts, not predicted deaths.")
			var transitions:Dictionary=cohorts.totals
			lines.append("Next game year · if still living: %d reach age 6, %d age 18, %d age 60."%[transitions.to_school,transitions.to_adult,transitions.to_older])
			lines.append("Birthdays only; school seats and labor eligibility are reported separately.")
		lines.append("Housing: %d usable places · %d shortfall · %d spare"%[int(housing.capacity),int(housing.shortage),int(housing.spare)])
		lines.append("%d living residents sheltered last day · %d without recorded shelter"%[int(housing.sheltered),int(housing.not_sheltered)])
		lines.append("Completed operational housing within %d km of camp; capacity counted up to %d residents."%[int(float(housing.radius_m)/1000.0),int(housing.capacity_limit)])
		lines.append("%s, Year %d: %d births · %d deaths"%[str(month.name),int(month.year),int(month.births),int(month.deaths)])
		if demographics.has("households"):
			var rooms:Dictionary=demographics.households
			if rooms.get("interim_beds",0)>0:
				lines.append("Interim beds · %d occupied · %d reserved · %d total"%[rooms.interim,rooms.interim_reserved,rooms.interim_beds])
				lines.append("Permanent family spaces · %d of %d used"%[rooms.permanent_used,rooms.permanent_slots])
				lines.append("Residents move out of temporary shelters as permanent space opens. New pregnancies need a permanent home.")
			if demographics.ages.elder>0:lines.append("Courtyard homes · %d of %d elders · spare beds welcome volunteers"%[int(rooms.get("courtyard_elders",0)),demographics.ages.elder])
			lines.append("Registered residents · %d of %d · home assignments update at day end"%[int(rooms.get("registered",0)),int(demographics.population)])
			lines.append("Family spaces · %d of %d used · %d of %d expected children have a bed reserved"%[rooms.together,rooms.slots,rooms.reserved,rooms.expected])
			if rooms.split>0 or rooms.expected>rooms.reserved:
				lines.append("Housing pressure · %d households cannot stay together. Build or repair larger homes near camp."%rooms.split)
			elif rooms.slots==rooms.together or int(housing.spare)<=int(rooms.reserved):
				lines.append("New households need an open family space and enough beds in one home.")
			lines.append("Each dependent household needs one space. Other residents can share spare beds.")
		if demographics.has("family_stress"):
			lines.append("Family stress %d/100 · %d%% chance of delay at the next monthly review if conditions hold."%[demographics.family_stress,demographics.family_stress])
			lines.append("More housing, better wellbeing and fewer illnesses ease stress as the town grows.")
		lines.append("Lifetime recorded: %d births · %d deaths"%[int(demographics.lifetime_births),int(demographics.lifetime_deaths)])
		lines.append("")
	lines.append_array(["CURRENT WORK REQUESTS",
		"%d adults available · %d requested positions · %d unallocated request capacity"%[int(state.available),int(state.requested),int(state.unallocated_requests)],
		"Willing adults may qualify for several professions; pools overlap. Recorded shifts are from the completed day, not a promise of future availability.",""])
	var roles:Dictionary=state.get("roles",{})
	for id in ["builder","craftsman"]:
		var row:Dictionary=roles.get(id,{})
		if row.is_empty():continue
		lines.append("%s: %d requested · %d willing · %d recorded"%[str(row.label),int(row.requested),int(row.willing),int(row.recorded)])
		if int(row.minimum_shortfall)>0:lines.append("  At least %d requested positions lack a willing adult."%int(row.minimum_shortfall))
		if id=="craftsman" and row.has("educated_willing"):
			lines.append("  Elementary graduates: %d willing · %d worked; other adults can fill remaining positions."%[int(row.educated_willing),int(row.educated_recorded)])
	lines.append("");lines.append("OTHER VOLUNTARY PROFESSIONS · willing / recorded")
	for role in roles:
		if role in ["builder","craftsman"]:continue
		var row:Dictionary=roles[role]
		lines.append("%s: %d / %d"%[str(row.label),int(row.willing),int(row.recorded)])
	var schools:Dictionary=state.get("schools",{})
	lines.append("");lines.append("EDUCATION · next eligible day %d"%int(schools.get("eligible_day",0)))
	lines.append("Current researched operational capacity, before staffing. Attending and teachers are actual completed-day receipts. Adult students and specialist mentors still need available labor.")
	for tier in ["starter","elementary","high","university"]:
		var row:Dictionary=schools.get("tiers",{}).get(tier,{})
		if row.is_empty():continue
		lines.append("%s: %d campuses · %d seats · %d eligible learners"%[str(row.label),int(row.campuses),int(row.seats),int(row.eligible_next_day)])
		if int(row.get("qualified_seats",row.seats))>int(row.seats):lines.append("  Up to %d seats with qualified teachers."%int(row.qualified_seats))
		lines.append("  %d teaching shifts · %d attended · %d lifetime graduates"%[int(row.staffed),int(row.attending),int(row.graduates)])
		if int(row.minimum_seat_shortfall)>0:lines.append("  At least %d more seats to seat every eligible learner."%int(row.minimum_seat_shortfall))
		elif int(row.eligible_next_day)>0 and int(row.staffed)==0:lines.append("  No teaching shift recorded last day.")
	if not demographics.is_empty():
		lines.append("");lines.append("POPULATION CHANGES · recent recorded months")
		var history:Array=demographics.history
		for index in range(history.size()-1,-1,-1):
			var row:Dictionary=history[index]
			lines.append("%s, Year %d: %d births · %d deaths"%[str(row.name),int(row.year),int(row.births),int(row.deaths)])
	_workforce_detail.text="\n".join(lines)

func configure_city_finance(provider:Callable,reserve_dispatch:Callable=Callable())->void:
	_finance_provider=provider;_finance_reserve_dispatch=reserve_dispatch
	_finance_button=Button.new();_finance_button.name="OriginCoinFinance";_finance_button.text="OriginCoin";_finance_button.tooltip_text="OriginCoin trade balance and offers"
	_city_button(_finance_button,Art.icon("Finance"),false);_city_dock_row.add_child(_finance_button)
	_finance_button.pressed.connect(_open_finance)
	var view:=_new_modal("OriginCoin trading","OriginCoinFinanceDialog")
	_finance_dialog=view.overlay
	var card:PanelContainer=_modal_cards[_finance_dialog]
	card.theme=ThemeFactory.create_city();card.add_theme_stylebox_override("panel",ThemeFactory.city_panel(14,12))
	var column:VBoxContainer=view.column
	var title:Label=column.get_child(0);title.add_theme_color_override("font_color",CITY_INK)
	_finance_detail=RichTextLabel.new();_finance_detail.scroll_active=true;_finance_detail.custom_minimum_size=Vector2(220,80);_finance_detail.size_flags_vertical=Control.SIZE_EXPAND_FILL;column.add_child(_finance_detail)
	var controls:=HBoxContainer.new();column.add_child(controls)
	_close_control(_finance_dialog,controls)
	if reserve_dispatch.is_valid():
		var reserve_row:=HBoxContainer.new();column.add_child(reserve_row)
		var reserve_label:=Label.new();reserve_label.text="Retail reserve days";reserve_row.add_child(reserve_label)
		_finance_reserve_days=SpinBox.new();_finance_reserve_days.name="FinanceRetailReserveDays";_finance_reserve_days.min_value=1;_finance_reserve_days.max_value=30;_finance_reserve_days.step=1;_finance_reserve_days.value=1;_finance_reserve_days.custom_minimum_size=Vector2(100,48);reserve_row.add_child(_finance_reserve_days)
		_finance_reserve_apply=Button.new();_finance_reserve_apply.name="FinanceRetailReserveApply";_finance_reserve_apply.text="Apply reserve";_finance_reserve_apply.custom_minimum_size=Vector2(96,48);reserve_row.add_child(_finance_reserve_apply)
		_finance_reserve_apply.pressed.connect(func():
			if not _finance_reserve_dispatch.is_valid() or _finance_reserve_apply.disabled:return
			var r:Dictionary=_finance_reserve_dispatch.call(int(_finance_reserve_days.value))
			_finance_feedback.text=str(r.get("reason","Retail policy unavailable"));_refresh_finance())
	_finance_feedback=Label.new();_finance_feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;column.add_child(_finance_feedback)
	_finance_button.visible=not _choosing_camp;_queue_layout()

func _open_finance()->void:
	if not is_instance_valid(_finance_dialog):return
	var state:Dictionary=_finance_provider.call() if _finance_provider.is_valid() else {}
	_finance_feedback.text=""
	if is_instance_valid(_finance_reserve_days):_finance_reserve_days.value=int(state.get("retail_reserve",{}).get("days",1))
	_popup(_finance_dialog,Vector2(560,330));_refresh_finance()

func _refresh_finance()->void:
	if not is_instance_valid(_finance_dialog) or not _finance_dialog.visible or not _finance_provider.is_valid():return
	var state:Dictionary=_finance_provider.call()
	var active:bool=state.get("active",false)
	var retail:Dictionary=state.get("retail_reserve",{})
	if is_instance_valid(_finance_reserve_days):
		_finance_reserve_days.editable=active and bool(state.get("ready",false)) and not retail.is_empty()
		_finance_reserve_apply.disabled=not _finance_reserve_days.editable
	if not active:
		_finance_detail.text="Resource economy · currency not invented.\nBuildings and survival require actual materials. Research Cloth currency first, then metal coins, paper notes and digital OriginCoin in order."
		return
	_finance_detail.text="OriginCoin · %s\nPlayer trade balance: %d\nFinite merchant reserve: %d\nGoods sold: %d OC · Goods purchased: %d OC\nOriginCoin is earned through actual goods sales. No income taxes, construction fees or passive living charges. Building and internal cargo use owned goods and citizen labor."%[str(state.get("stage","")),int(state.get("public_balance",0)),int(state.get("treasury",0)),int(state.get("trade_sales_coin",0)),int(state.get("trade_purchases_coin",0))]
	_finance_detail.text+="\nTrade: use a completed Materials Supply Yard or Classical Early Trade Warehouse in Stores, or a Footpath Transfer Terminal on a genuine regional delivery day. Select the site and review a buy or sell offer."
	if int(state.get("private_total",0))>0:_finance_detail.text+="\nLegacy personal wallets retained: %d OC."%int(state.private_total)
	if not retail.is_empty():
		_finance_detail.text+="\nOptional retail protects %d game days of food (%d ration units); %d available, %d surplus. Only optional retail waits; survival rations can still be used."%[int(retail.days),int(retail.target),int(retail.available),int(retail.surplus)]

# Optional city planning controls use the existing scrollable dock and
# physical touch budget. Only the actual planning owner binds this action.
func configure_city_planning(open_panel:Callable)->void:
	if not _city_mode or not open_panel.is_valid() or is_instance_valid(_planning_button):return
	_planning_button=Button.new()
	_planning_button.name="CityPlanning"
	_planning_button.text="District plan"
	_planning_button.tooltip_text="Copy and rotate existing district blueprints; review construction costs and local service coverage."
	_city_button(_planning_button,Art.icon("District"),false)
	_city_dock_row.add_child(_planning_button)
	_city_dock_row.move_child(_planning_button,mini(4,_city_dock_row.get_child_count()-1))
	_planning_button.pressed.connect(open_panel)
	_planning_button.visible=not _choosing_camp
	_queue_layout()

func configure_city_journal(provider:Callable,dispatch:Callable,history_provider:Callable=Callable())->void:
	_journal_provider=provider;_journal_dispatch=dispatch;_life_history_provider=history_provider
	_journal_button=Button.new();_journal_button.name="SettlementEventJournal";_journal_button.clip_text=true;_journal_button.alignment=HORIZONTAL_ALIGNMENT_LEFT
	_city_button(_journal_button,null,false);_root.add_child(_journal_button)
	_journal_button.pressed.connect(_open_journal)
	var view:=_new_modal("Settlement events and decisions","SettlementJournalDialog")
	_journal_dialog=view.overlay
	var card:PanelContainer=_modal_cards[_journal_dialog]
	card.theme=ThemeFactory.create_city();card.add_theme_stylebox_override("panel",ThemeFactory.city_panel(14,12))
	var column:VBoxContainer=view.column
	var title:Label=column.get_child(0);title.add_theme_color_override("font_color",CITY_INK)
	_life_history_controls=HBoxContainer.new();column.add_child(_life_history_controls);_life_history_controls.hide()
	_life_history_filter=OptionButton.new();_life_history_filter.name="LifeRecordFilter";_life_history_filter.fit_to_longest_item=false
	for name in ["All","Births","Deaths","Months"]:_life_history_filter.add_item(name)
	_life_history_controls.add_child(_life_history_filter);_life_history_filter.item_selected.connect(_life_history_filter_changed)
	_life_history_search=LineEdit.new();_life_history_search.name="LifeRecordSearch";_life_history_search.placeholder_text="Name / role / cause / date";_life_history_search.max_length=96;_life_history_search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_life_history_controls.add_child(_life_history_search);_life_history_search.text_changed.connect(func(_text):_reset_life_history_page())
	_life_history_previous=Button.new();_life_history_previous.name="LifeRecordsPrevious";_life_history_previous.text="Prev";_life_history_controls.add_child(_life_history_previous);_life_history_previous.pressed.connect(_turn_life_history_page.bind("newer"))
	_life_history_next=Button.new();_life_history_next.name="LifeRecordsNext";_life_history_next.text="Next";_life_history_controls.add_child(_life_history_next);_life_history_next.pressed.connect(_turn_life_history_page.bind("older"))
	_journal_detail=RichTextLabel.new();_journal_detail.scroll_active=true;_journal_detail.size_flags_vertical=Control.SIZE_EXPAND_FILL;_journal_detail.custom_minimum_size=Vector2(260,100);column.add_child(_journal_detail)
	_journal_alert_actions=HBoxContainer.new();column.add_child(_journal_alert_actions);_journal_alert_actions.hide()
	for group in ["Food","Water","Energy"]:
		var b:=Button.new();b.text=group+" stock";b.custom_minimum_size.y=48;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.icon=Art.icon(group);b.pressed.connect(_open_stock_inventory.bind(group));_journal_alert_actions.add_child(b);_journal_alert_buttons[group]=b
	_journal_options=HBoxContainer.new();column.add_child(_journal_options)
	for row in [["one","Assign 1"],["two","Assign 2"],["defer","Postpone"]]:
		var button:=Button.new();button.text=row[1];button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button.custom_minimum_size.y=48
		button.pressed.connect(_choose_journal.bind(row[0]));_journal_options.add_child(button);_journal_choices.append(button)
	var footer:=HBoxContainer.new();column.add_child(footer)
	_life_history_button=Button.new();_life_history_button.name="CitizenLifeRecords";_life_history_button.text="Life records";_life_history_button.tooltip_text="Search persistent citizen births and deaths";_life_history_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	footer.add_child(_life_history_button);_life_history_button.visible=_life_history_provider.is_valid();_life_history_button.pressed.connect(_toggle_life_history)
	_close_control(_journal_dialog,footer)
	_style_life_history_controls()
	_journal_button.visible=not _choosing_camp
	_refresh_journal();_queue_layout()

func _open_journal()->void:
	if not is_instance_valid(_journal_dialog):return
	# Events and urgent decisions are always the initial journal view.
	_life_history_mode=false
	_life_history_controls.hide();_life_history_button.text="Life records"
	_popup(_journal_dialog,Vector2(650,450));_refresh_journal()

func _style_life_history_controls()->void:
	for control in [_life_history_button,_life_history_search,_life_history_filter,_life_history_previous,_life_history_next]:
		if not is_instance_valid(control):continue
		control.custom_minimum_size=Vector2(_touch,_touch)
		control.add_theme_font_size_override("font_size",_font)
	if is_instance_valid(_life_history_filter):
		_life_history_filter.custom_minimum_size.x=_touch*1.7
		var popup:=_life_history_filter.get_popup()
		popup.add_theme_font_size_override("font_size",_font)
		popup.add_theme_constant_override("v_separation",maxi(8,roundi(_touch-float(_font)*1.3)))

func _toggle_life_history()->void:
	if not _life_history_provider.is_valid():return
	_life_history_mode=not _life_history_mode
	_life_history_controls.visible=_life_history_mode
	_life_history_button.text="Events" if _life_history_mode else "Life records"
	_life_history_cursor={};_life_history_direction="first";_life_history_signature=""
	_refresh_journal();_queue_layout()

func _life_history_filter_changed(index:int)->void:
	var month_mode:=index==3
	var was_month_mode:=_life_history_search.placeholder_text=="Year / YYYY-MM"
	_life_history_search.placeholder_text="Year / YYYY-MM" if month_mode else "Name / role / cause / date"
	if month_mode!=was_month_mode:_life_history_search.text=""
	_reset_life_history_page()

func _reset_life_history_page()->void:
	_life_history_cursor={};_life_history_direction="first";_life_history_signature=""
	if _life_history_mode:_refresh_journal()

func _turn_life_history_page(direction:String)->void:
	if not _life_history_mode or _life_history_page.is_empty():return
	if direction=="older" and bool(_life_history_page.get("has_next",false)):_life_history_cursor=_life_history_page.last
	elif direction=="newer" and bool(_life_history_page.get("has_previous",false)):_life_history_cursor=_life_history_page.first
	else:return
	_life_history_direction=direction;_life_history_signature="";_refresh_journal()

func _refresh_life_history(state:Dictionary)->void:
	# Persistent records can change only when a completed owner day changes,
	# or when the owner is replaced by a load. Repeated visible UI ticks
	# do not rescan the lifetime registry.
	var owner_id:=str(state.get("history_owner",""))
	if owner_id!=_life_history_owner:
		_life_history_owner=owner_id;_life_history_cursor={};_life_history_direction="first";_life_history_signature=""
	var filter:String=["all","birth","death","months"][clampi(_life_history_filter.selected,0,3)]
	var query:=_life_history_search.text
	var signature:=owner_id+":"+str(state.get("history_day",-1))+"|"+filter+"|"+query+"|"+_life_history_direction+"|"+JSON.stringify(_life_history_cursor)
	if signature==_life_history_signature:return
	var page:Dictionary=_life_history_provider.call(filter,query,_life_history_cursor,_life_history_direction)
	if not page.get("ok",false):
		_life_history_page={};_life_history_previous.disabled=true;_life_history_next.disabled=true
		if bool(page.get("pending",false)):
			_journal_detail.text="Waiting for completed citizen history."
			return # provider rejected before any registry scan
		_journal_detail.text="Citizen history selection changed. Review the current records."
		if not _life_history_cursor.is_empty():
			_life_history_cursor={};_life_history_direction="first";_life_history_signature=""
		else:_life_history_signature=signature
		return
	_life_history_signature=signature;_life_history_page=page
	_life_history_previous.disabled=not bool(page.has_previous);_life_history_next.disabled=not bool(page.has_next)
	var rows:Array=page.rows
	var lines:PackedStringArray=[]
	var total:=int(page.total)
	if rows.is_empty():lines.append("No recorded months match this year/month." if filter=="months" else "No citizen birth/death records matching this search.")
	else:lines.append(("%s %d–%d of %d • completed day %d")%["Months" if filter=="months" else "Records",int(page.offset)+1,int(page.offset)+rows.size(),total,int(page.day)])
	for row in rows:
		if row.kind=="month":
			var coverage:="Complete month" if row.complete else "Recorded days %d–%d of %d (partial)"%[int(row.month_day),int(row.through_month_day),int(row.month_days)]
			if bool(row.current):coverage+=" • Current"
			lines.append("%s, Year %d • %s\n%d children born · %d citizens died"%[str(row.month_name),int(row.year),coverage,int(row.births),int(row.deaths)])
			continue
		var date:="%s %d, Year %d · game day %d"%[str(row.month_name),int(row.month_day),int(row.year),int(row.day)]
		if row.kind=="birth":lines.append("%s • Birth\n%s (%s)"%[date,str(row.name),str(row.entity_id)])
		else:
			var profession:="No recorded profession"
			if row.profession_origin=="recorded":profession="Recorded profession: "+str(row.profession)
			elif row.profession_origin=="last_duty":profession="Last recorded duty: %s (game day %d)"%[str(row.profession),int(row.profession_day)]
			lines.append("%s • Death\n%s (%s)\n%s · Cause: %s"%[date,str(row.name),str(row.entity_id),profession,str(row.cause)])
	_journal_detail.text="\n\n".join(lines)


func _choose_journal(choice:String)->void:
	if _journal_dispatch.is_valid() and _journal_provider.is_valid():
		var state:Dictionary=_journal_provider.call()
		if str(state.get("pending",{}).get("id",""))=="policy:tax":
			choice="relief" if choice=="one" else "retain" if choice=="two" else choice
		_journal_dispatch.call(choice)
	_refresh_journal()

func _refresh_journal()->void:
	if not is_instance_valid(_journal_button) or not _journal_provider.is_valid():return
	var state:Dictionary=_journal_provider.call()
	var pending:Dictionary=state.get("pending",{})
	var rows:Array=state.get("entries",[])
	var alerts:Array=state.get("reserve_alerts",[])
	var today:Dictionary=SettlementCalendar.date(int(state.get("day",0)))
	var prefix:="%s %d · Year %d"%[today.name,today.day,today.year]
	var text:String=prefix+" • Events"
	if not pending.is_empty():text=prefix+" • Decision: "+str(pending.name)
	elif not alerts.is_empty():text=prefix+" • "+str(alerts[0].severity)+": "+str(alerts[0].group)+" ("+str(alerts.size())+" alert"+("s" if alerts.size()!=1 else "")+")"
	elif not rows.is_empty():text=prefix+" • "+str(rows.back().text)
	text=PlayerText.clean(text)
	var display_text:=text.replace(prefix+" • ",prefix+"\n")
	_journal_button.text=display_text;_journal_button.tooltip_text=text
	var decision:=not pending.is_empty()
	var urgent:=decision or not alerts.is_empty()
	if _journal_style_urgent!=int(urgent):
		_journal_style_urgent=int(urgent)
		for style in ["normal","hover","pressed","focus","hover_pressed"]:
			var base:=MAROON if urgent else CITY_SEA
			var surface:=ThemeFactory.box(base if style=="normal" else base.lightened(.11),Color("#cfdbce"),7,8,4)
			surface.shadow_size=2;surface.shadow_color=Color("#26352d77")
			_journal_button.add_theme_stylebox_override(style,surface)
		for style in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
			_journal_button.add_theme_color_override(style,CITY_CREAM)
	if not _journal_dialog.visible:return
	if _life_history_mode and _life_history_provider.is_valid():
		_journal_options.hide();_journal_alert_actions.hide()
		_refresh_life_history(state);return
	_journal_options.visible=decision
	_journal_alert_actions.visible=not alerts.is_empty()
	for group in _journal_alert_buttons:
		_journal_alert_buttons[group].visible=alerts.any(func(a):return a.group==group)
	var available:int=int(state.get("available_workers",0))
	var tax_policy:bool=str(pending.get("id",""))=="policy:tax"
	_journal_choices[0].text="Assign 1"
	_journal_choices[1].text="Assign 2"
	var ready:bool=bool(state.get("ready",false))
	if tax_policy:_journal_options.hide()
	_journal_choices[0].disabled=not ready or tax_policy or available<1
	_journal_choices[1].disabled=not ready or tax_policy or available<2
	_journal_choices[2].disabled=not ready or tax_policy
	var lines:PackedStringArray=[]
	if decision and tax_policy:
		lines.append("Historical tax decision: taxation is retired.")
	elif decision:lines.append("DECISION: "+str(pending.name)+" needs workers. Available: "+str(available)+". Assigning crew schedules real work; resources and labor time are still required.")
	for alert in alerts:
		lines.append(str(alert.severity).to_upper()+": "+str(alert.text))
	if not alerts.is_empty():lines.append("Review available stock; assigned gatherers and production must actually deliver replenishment.")
	var diet:Dictionary=state.get("diet",{})
	if not diet.is_empty():
		var eaten:Dictionary=diet.consumed;var stocked:Dictionary=diet.available
		lines.append("DIET OBSERVATION · last %d completed days (%d with food)\n%d game ration units consumed; %d/4 identifiable food groups.\nConsumed / available now: fruit %d / %d · vegetables %d / %d · grain %d / %d · protein %d / %d · mixed/unclassified %d / %d.\nSettlement totals only; not a per-citizen diet or medical assessment."%[diet.days,diet.food_days,diet.total,diet.identified_groups,eaten.fruit,stocked.fruit,eaten.vegetables,stocked.vegetables,eaten.grain,stocked.grain,eaten.protein,stocked.protein,eaten.other,stocked.other])
	for i in range(rows.size()-1,-1,-1):
		var row:Dictionary=rows[i]
		var stamp:=SettlementCalendar.date(int(row.day))
		lines.append("%s %d, Year %d  •  %s"%[stamp.name,stamp.day,stamp.year,row.text])
	var output:=PlayerText.clean("\n\n".join(lines))
	if _journal_detail.text!=output:_journal_detail.text=output

## Separate date/readout skin; it is not an additional input target.
func _make_city_date()->void:
	_city_date=Panel.new();_city_date.name="SettlementDate"
	_city_date.mouse_filter=Control.MOUSE_FILTER_IGNORE;_root.add_child(_city_date)
	_city_date_text=Label.new();_city_date_text.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_city_date_text.text="Year 1";_city_date_text.clip_text=true;_city_date_text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	_city_date_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;_city_date_text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	_city_date_text.add_theme_color_override("font_color",CITY_INK);_city_date.add_child(_city_date_text)

func configure_city_residential(eligible:Callable,provider:Callable,reviewer:Callable,dispatch:Callable,name_provider:Callable)->void:
	_residential_eligible=eligible
	var view:=_new_modal("Residential parcels","ResidentialAllocationDialog")
	_residential_dialog=view.overlay
	var card:PanelContainer=_modal_cards[_residential_dialog]
	card.theme=ThemeFactory.create_city();card.add_theme_stylebox_override("panel",ThemeFactory.city_panel(14,12))
	var title:Label=view.column.get_child(0);title.add_theme_color_override("font_color",CITY_INK)
	_residential_panel=preload("res://game/scripts/city_residential_allocation_panel.gd").new();view.column.add_child(_residential_panel)
	_residential_panel.size_flags_vertical=Control.SIZE_EXPAND_FILL;_residential_panel.configure(provider,reviewer,dispatch,name_provider)
	_close_control(_residential_dialog,view.column)

func _open_residential()->void:
	if not is_instance_valid(_residential_dialog) or not _residential_eligible.is_valid() or not bool(_residential_eligible.call()):return
	_residential_panel.refresh();_popup(_residential_dialog,Vector2(620,430))

func configure_city_settings(opener:Callable)->void:
	_settings_opener=opener

func _open_city_settings()->void:
	if _settings_opener.is_valid():_settings_opener.call()

func _make_city_menu()->void:
	_city_menu_toggle=_new_button("Settlement menu","Menu","menu","SettlementMenu",_toggle_city_menu)
	_city_button(_city_menu_toggle,_icon("menu"))
	if is_instance_valid(_menu):_menu.hide() # Actual existing Leave callback is still connected.
	_city_menu_panel=PanelContainer.new();_city_menu_panel.name="SettlementMenuGrid";_city_menu_panel.mouse_filter=Control.MOUSE_FILTER_STOP
	_city_menu_panel.theme=ThemeFactory.create_city()
	_city_menu_panel.add_theme_stylebox_override("panel",ThemeFactory.city_panel(8,8));_root.add_child(_city_menu_panel)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",5);_city_menu_panel.add_child(column)
	var heading:=Label.new();heading.text="Settlement";heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color",CITY_INK);column.add_child(heading)
	_city_menu_grid=GridContainer.new();_city_menu_grid.columns=3
	_city_menu_grid.add_theme_constant_override("h_separation",5);_city_menu_grid.add_theme_constant_override("v_separation",5);column.add_child(_city_menu_grid)
	for row in [["City details","People",_open_details],["Needs","Services",_open_needs],["Technology","Research",_open_research],["Workers","People",_open_workforce],["Residential parcels","Homes",_open_residential],["Trade","Finance",_open_finance],["Guide","Guide",func():_actions[2].pressed.emit()],["Map","Landscape",func():_map_button.pressed.emit()],["Calendar","Research",_open_calendar],["Save / restore","Stores",_open_world],["Settings","Craft",_open_city_settings],["Main menu","Homes",func():_menu.pressed.emit()]]:
		var b:=Button.new();b.text=row[0];b.name="SettlementAction"+str(row[0]).replace(" ","").replace("/","")
		b.tooltip_text=row[0];b.icon=Art.icon(row[1]);b.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text=true;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.pressed.connect(_activate_city_menu.bind(row[2]));_city_menu_grid.add_child(b);_city_menu_tiles[row[0]]=b
		if row[0]=="Residential parcels":b.hide()
	_city_menu_exit=Button.new();_city_menu_exit.text="Close";_city_menu_exit.pressed.connect(_hide_city_menu);column.add_child(_city_menu_exit)
	_city_menu_panel.hide()
	# Direct header map and category taps don't leave an obsolete floating card.
	_map_button.pressed.connect(_hide_city_menu)
	for i in range(4):
		if _actions[i] is Button:_actions[i].pressed.connect(_hide_city_menu)

func _activate_city_menu(action:Callable)->void:
	_hide_city_menu()
	if action.is_valid():action.call()

func _hide_city_menu()->void:
	if is_instance_valid(_city_menu_panel):_city_menu_panel.hide()

func _toggle_city_menu()->void:
	if not is_instance_valid(_city_menu_panel):return
	if _city_menu_panel.visible:_hide_city_menu();return
	close_details_if_open()
	for name in _city_menu_tiles:
		var visible_now:bool=not _choosing_camp or name in ["Map","Main menu","Settings"]
		if name=="Technology":visible_now=visible_now and is_instance_valid(_research_dialog)
		elif name=="Residential parcels":visible_now=visible_now and _residential_eligible.is_valid() and bool(_residential_eligible.call())
		elif name=="Trade":visible_now=visible_now and is_instance_valid(_finance_dialog)
		elif name=="Workers":visible_now=visible_now and is_instance_valid(_workforce_dialog)
		elif name=="Needs":visible_now=visible_now and is_instance_valid(_needs_dialog)
		elif name=="Settings":visible_now=visible_now and _settings_opener.is_valid()
		elif name=="Main menu":visible_now=visible_now and is_instance_valid(_menu)
		_city_menu_tiles[name].visible=visible_now
	_root.move_child(_city_menu_panel,-1);_city_menu_panel.show();_queue_layout()

func _layout_city_menu(right:float,top:float,bottom:float,width:float)->void:
	if not is_instance_valid(_city_menu_panel) or not _city_menu_panel.visible:return
	# A small top-right grid, not a second full-screen interaction layer.
	# Touch minima, measured text/icon margins and safe geometry decide width.
	_city_menu_grid.columns=4 if width>=_touch*8.0 else 3
	var tile_width:=maxf(_touch*1.8,128.0)
	tile_width=minf(tile_width,(width-28.0)/float(_city_menu_grid.columns))
	for b in _city_menu_tiles.values():
		b.custom_minimum_size=Vector2(tile_width,_touch)
		b.add_theme_font_size_override("font_size",_small_font)
		b.add_theme_constant_override("icon_max_width",roundi(_touch*.42))
	_city_menu_exit.custom_minimum_size.y=_touch
	_city_menu_exit.add_theme_font_size_override("font_size",_font)
	var preferred:=_city_menu_panel.get_combined_minimum_size()
	_city_menu_panel.size=Vector2(minf(width,preferred.x),preferred.y)
	# Place it below the right menu where possible. At very short screens,
	# align to the safe bottom while retaining every real action.
	var y:=maxf(top,minf(top+_touch+5.0,bottom-_city_menu_panel.size.y))
	_city_menu_panel.position=Vector2(right-_city_menu_panel.size.x,y)

## Optional advanced performance controls are reachable intentionally, never
## as a floating diagnostic over the default playable settlement.
func configure_virtual_benchmark(opener:Callable)->void:
	_virtual_benchmark_opener=opener
	if not is_instance_valid(_virtual_benchmark_button):
		_virtual_benchmark_button=Button.new();_virtual_benchmark_button.name="WorldHUDVirtualBenchmark";_virtual_benchmark_button.text="Performance"
		_virtual_benchmark_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_virtual_benchmark_button.pressed.connect(func():
			_details.hide()
			if _virtual_benchmark_opener.is_valid():_virtual_benchmark_opener.call())
		_detail_actions.add_child(_virtual_benchmark_button)
	_virtual_benchmark_button.visible=opener.is_valid()
	_last_style_key=Vector3.ZERO;_queue_layout()

func _city_button(button:Button,texture:Texture2D,icon_only:bool=true)->void:
	if texture!=null:button.icon=texture
	button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if icon_only else HORIZONTAL_ALIGNMENT_LEFT
	button.set_meta("city_icon_only",icon_only)
	_paint_city_button(button,_touch)
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color"]:
		button.add_theme_color_override(state,CITY_INK)
	if icon_only:button.text=""

func _paint_city_button(button:Button,height:float)->void:
	var circle:bool=bool(button.get_meta("city_icon_only",false))
	var paint_key:=Vector2(height,1.0 if circle else 0.0)
	if button.get_meta("city_paint_key",Vector2.ZERO)==paint_key:return
	button.set_meta("city_paint_key",paint_key)
	var radius:=roundi(height*.50 if circle else height*.28)
	for state in ["normal","hover","pressed","hover_pressed","focus"]:
		var color:=CITY_CREAM if state=="normal" else Color("#d8eadb") if state=="hover" else Color("#c2ddcf")
		var surface:=ThemeFactory.box(color,CITY_LINE,radius,5,3)
		if state=="focus":surface.bg_color=Color.TRANSPARENT;surface.border_color=Color("#458b7d");surface.set_border_width_all(2)
		else:surface.shadow_size=2;surface.shadow_color=Color("#23443966")
		# Render a snug category circle inside its full measured hit rectangle.
		if circle:
			var inset:=height*.07
			surface.expand_margin_left=-inset;surface.expand_margin_right=-inset
			surface.expand_margin_top=-inset;surface.expand_margin_bottom=-inset
		button.add_theme_stylebox_override(state,surface)
	button.add_theme_stylebox_override("disabled",ThemeFactory.box(Color("#e5e7d9"),Color("#9bb3a9"),radius,5,3))

func _make_stat_chips()->void:
	var icons:Array=[Art.icon("People",CITY_INK),_icon("temperature"),_icon("calendar")]
	for i in icons.size():
		var panel:=Panel.new();panel.name=["SettlementPopulationChip","SettlementTemperatureChip","SettlementCalendarChip"][i]
		panel.mouse_filter=Control.MOUSE_FILTER_IGNORE;_city_stats.add_child(panel)
		var icon:=TextureRect.new();icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture=icons[i]
		if i>0:icon.modulate=CITY_INK
		panel.add_child(icon)
		var label:=Label.new();label.mouse_filter=Control.MOUSE_FILTER_IGNORE;label.clip_text=true;label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;label.add_theme_color_override("font_color",CITY_INK);panel.add_child(label)
		_city_stat_chips.append({"panel":panel,"icon":icon,"label":label})

func _chip_widths(height:float)->Array[float]:
	var out:Array[float]=[]
	var font:Font=_city_stats.get_theme_font("font")
	for text in _city_stat_values:
		out.append(ceilf(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,_small_font).x+height*.74+12.0))
	return out

func _layout_stat_chips(height:float,widths:Array[float])->void:
	var x:=0.0
	var available:=_city_stats.size.x
	for i in _city_stat_chips.size():
		var row:Dictionary=_city_stat_chips[i];var panel:Panel=row.panel;var icon:TextureRect=row.icon;var label:Label=row.label
		var remaining:=maxf(1.0,available-x)
		var w:=minf(widths[i],remaining)
		panel.position=Vector2(x,(_city_stats.size.y-height)*.5);panel.size=Vector2(w,height)
		if _stat_skin_height!=height:
			var skin:=ThemeFactory.box(CITY_CREAM,CITY_LINE,roundi(height*.25),0,0)
			skin.shadow_size=2;skin.shadow_color=Color("#2c423866")
			panel.add_theme_stylebox_override("panel",skin)
		var glyph:=height*.53
		icon.position=Vector2(height*.15,(height-glyph)*.5);icon.size=Vector2(glyph,glyph)
		label.text=_city_stat_values[i];label.add_theme_font_size_override("font_size",_small_font)
		label.position=Vector2(height*.74,0);label.size=Vector2(maxf(1.0,w-height*.74-5),height)
		panel.visible=w>height*.8
		x+=w+GAP
	_stat_skin_height=height

func _make_compact_inventory()->void:
	# Read-only summary uses the same owner-derived numbers as the full
	# 48px category buttons; it never impersonates a smaller tap target.
	_compact_stock_summary=VBoxContainer.new();_compact_stock_summary.name="SettlementCompactStockSummary"
	_compact_stock_summary.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_compact_stock_summary.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_compact_stock_summary.add_theme_constant_override("separation",3);_city_stock_scroll.add_child(_compact_stock_summary)
	_compact_stock_grid=GridContainer.new();_compact_stock_grid.columns=2;_compact_stock_grid.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_compact_stock_grid.add_theme_constant_override("h_separation",3);_compact_stock_grid.add_theme_constant_override("v_separation",2)
	_compact_stock_summary.add_child(_compact_stock_grid)
	for group in StockGroups.GROUPS:
		var cell:=PanelContainer.new();cell.name="StockSummary"+group;cell.mouse_filter=Control.MOUSE_FILTER_IGNORE
		cell.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		cell.add_theme_stylebox_override("panel",ThemeFactory.box(CITY_CREAM,CITY_LINE,6,3,1))
		var line:=HBoxContainer.new();line.mouse_filter=Control.MOUSE_FILTER_IGNORE
		line.add_theme_constant_override("separation",2);cell.add_child(line)
		var symbol:=TextureRect.new();symbol.texture=Art.icon(StockGroups.ICONS[group],Color(STOCK_TINTS[group]))
		symbol.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;symbol.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		symbol.mouse_filter=Control.MOUSE_FILTER_IGNORE;line.add_child(symbol)
		var caption:=Label.new();caption.text=group+" 0";caption.clip_text=true;caption.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.mouse_filter=Control.MOUSE_FILTER_IGNORE;caption.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		caption.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;caption.add_theme_color_override("font_color",CITY_INK);line.add_child(caption)
		_compact_stock_grid.add_child(cell);_compact_stock_cells[group]=cell;_compact_stock_icons[group]=symbol;_compact_stock_labels[group]=caption
	_inventory_button=Button.new();_inventory_button.name="SettlementInventory";_inventory_button.text="Inventory"
	_inventory_button.tooltip_text="Open all resource categories and exact current quantities"
	_city_button(_inventory_button,Art.icon("Stores"),false);_inventory_button.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT
	_inventory_button.pressed.connect(_open_stock_categories);_compact_stock_summary.add_child(_inventory_button)
	_compact_stock_summary.hide()
	var chooser:=_new_modal("Inventory categories","SettlementStockCategories")
	_stock_categories_dialog=chooser.overlay
	var column:VBoxContainer=chooser.column
	var card:PanelContainer=_modal_cards[_stock_categories_dialog]
	card.theme=ThemeFactory.create_city();card.add_theme_stylebox_override("panel",ThemeFactory.city_panel(10,8))
	var title:Label=column.get_child(0);title.add_theme_color_override("font_color",CITY_INK)
	_stock_categories_grid=GridContainer.new();_stock_categories_grid.name="InventoryCategoryGrid";_stock_categories_grid.columns=3
	_stock_categories_grid.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_stock_categories_grid.add_theme_constant_override("h_separation",5);_stock_categories_grid.add_theme_constant_override("v_separation",4);column.add_child(_stock_categories_grid)
	_close_control(_stock_categories_dialog,column)

func _open_stock_categories()->void:
	if not _stock_groups.valid or not _compact_stock_mode:return
	_refresh_city_stock_detail()
	_popup(_stock_categories_dialog,Vector2(610,430))

func _layout_compact_stock(enabled:bool,scale:float,rail_height:float)->void:
	if not is_instance_valid(_compact_stock_summary):return
	if enabled!=_compact_stock_mode:
		_compact_stock_mode=enabled
		_compact_stock_summary.visible=enabled;_stock_wide_column.visible=not enabled
		_city_stock_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED if enabled else ScrollContainer.SCROLL_MODE_AUTO
		_city_stock_scroll.mouse_filter=Control.MOUSE_FILTER_IGNORE if enabled else Control.MOUSE_FILTER_STOP
		_city_stock_scroll.scroll_vertical=0
		for group in StockGroups.GROUPS:
			var button:Button=_stock_group_buttons[group]
			button.reparent(_stock_categories_grid if enabled else _stock_wide_column,false)
		if not enabled and _stock_categories_dialog.visible:_stock_categories_dialog.hide()
	if not enabled:return
	var line_h:=maxf(15.0/scale,minf(22.0/scale,(rail_height-_touch-16.0)/6.0))
	for group in StockGroups.GROUPS:
		_compact_stock_cells[group].custom_minimum_size.y=line_h
		_compact_stock_icons[group].custom_minimum_size=Vector2.ONE*(12.0/scale)
		_compact_stock_labels[group].add_theme_font_size_override("font_size",maxi(12,roundi(10.0/scale)))
	_inventory_button.custom_minimum_size=Vector2(_touch,_touch)
	_inventory_button.add_theme_font_size_override("font_size",_small_font)
	_inventory_button.add_theme_constant_override("icon_max_width",roundi(16.0/scale))
	_paint_city_button(_inventory_button,_touch)

func _make_stock_badge(button:Button,group:String)->void:
	# Keep the genuine >=48px Button and its exact existing text/handler.
	# Only its child drawing is a slimmer segmented ivory/celadon badge.
	for style in ["normal","hover","pressed","hover_pressed","disabled"]:
		button.add_theme_stylebox_override(style,ThemeFactory.box(Color.TRANSPARENT,Color.TRANSPARENT,0,0,0))
	for style in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","font_disabled_color","icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color","icon_disabled_color"]:
		button.add_theme_color_override(style,Color.TRANSPARENT)
	var body:=Panel.new();body.name="StockCounterBadge";body.mouse_filter=Control.MOUSE_FILTER_IGNORE;button.add_child(body)
	var facet:=Panel.new();facet.name="StockCounterIconSegment";facet.mouse_filter=Control.MOUSE_FILTER_IGNORE;body.add_child(facet)
	var icon:=TextureRect.new();icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;icon.texture=Art.icon(StockGroups.ICONS[group],Color(STOCK_TINTS[group]))
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;facet.add_child(icon)
	var name_label:=Label.new();name_label.text=group;name_label.mouse_filter=Control.MOUSE_FILTER_IGNORE;name_label.clip_text=true;name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;name_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;name_label.add_theme_color_override("font_color",CITY_INK);body.add_child(name_label)
	var count:=Label.new();count.text="0";count.mouse_filter=Control.MOUSE_FILTER_IGNORE;count.clip_text=true;count.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	count.vertical_alignment=VERTICAL_ALIGNMENT_CENTER;count.add_theme_color_override("font_color",Color("#173c3a"));body.add_child(count)
	_stock_badges[group]={"button":button,"body":body,"facet":facet,"icon":icon,"name":name_label,"count":count}
	button.resized.connect(_layout_stock_badge.bind(group))
	button.mouse_entered.connect(_stock_badge_highlight.bind(group,true))
	button.mouse_exited.connect(_stock_badge_highlight.bind(group,false))
	_layout_stock_badge(group)

func _stock_badge_highlight(group:String,highlight:bool)->void:
	if not _stock_badges.has(group):return
	var row:Dictionary=_stock_badges[group];var body:Panel=row.body
	var skin:=ThemeFactory.box(Color("#d3e6d9") if highlight else CITY_CREAM,CITY_LINE,roundi(body.size.y*.28),0,0)
	skin.set_border_width_all(1);body.add_theme_stylebox_override("panel",skin)

func _layout_stock_badge(group:String)->void:
	if not _stock_badges.has(group):return
	var row:Dictionary=_stock_badges[group];var button:Button=row.button;var body:Panel=row.body;var facet:Panel=row.facet
	var height:=maxf(12.0,button.size.y*.74);var width:=maxf(1.0,button.size.x-3.0)
	body.position=Vector2(1.5,maxf(0.0,(button.size.y-height)*.5));body.size=Vector2(width,height)
	_stock_badge_highlight(group,false)
	var segment:=minf(height*.72,width*.38)
	facet.position=Vector2(1,1);facet.size=Vector2(maxf(1.0,segment-1),maxf(1.0,height-2))
	var skin:=ThemeFactory.box(Color("#d6e6d8"),Color.TRANSPARENT,roundi(height*.25),0,0)
	skin.set_border_width_all(0);skin.corner_radius_top_right=0;skin.corner_radius_bottom_right=0;facet.add_theme_stylebox_override("panel",skin)
	var icon:TextureRect=row.icon;var glyph:=minf(height*.60,segment*.72)
	icon.position=(facet.size-Vector2(glyph,glyph))*.5;icon.size=Vector2(glyph,glyph)
	var label:Label=row.name;var count:Label=row.count
	label.add_theme_font_size_override("font_size",maxi(10,_small_font-1));count.add_theme_font_size_override("font_size",_font)
	var text_width:=maxf(1.0,width-segment-3.0)
	label.position=Vector2(segment+1,0);label.size=Vector2(text_width,height*.42)
	count.position=Vector2(segment+1,height*.40);count.size=Vector2(text_width,height*.60)

func choosing_camp(active:bool)->void:
	_choosing_camp=active
	for control in _actions+[_dock,_stock_row,_status_button,_needs_button]:
		if is_instance_valid(control):control.visible=not active
	if _city_mode:
		_hide_city_menu()
		_stock_row.hide();_city_dock_scroll.visible=not active;_city_stock_scroll.visible=not active
		_dock_prev.visible=not active;_dock_next.visible=not active
		if is_instance_valid(_journal_button):_journal_button.visible=not active
		if is_instance_valid(_research_button):_research_button.visible=not active
		if is_instance_valid(_finance_button):_finance_button.visible=not active
		if is_instance_valid(_workforce_button):_workforce_button.visible=not active
		if is_instance_valid(_planning_button):_planning_button.visible=not active
	_queue_layout()

func _short_label(caption:String,color:Color,points:int)->Label:
	var l:=Label.new();l.text=caption;l.clip_text=true;l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size",points);l.add_theme_color_override("font_color",color);_root.add_child(l);return l

func _icon(key:String)->Texture2D:
	if not ICONS.has(key):return null
	if not _icons.has(key):
		var svg:String="<svg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 24 24' color='#efe4cc' fill='none' stroke='currentColor' stroke-width='1.8' stroke-linecap='round' stroke-linejoin='round'>"+ICONS[key]+"</svg>"
		var image:=Image.new()
		if image.load_svg_from_string(svg)==OK:_icons[key]=ImageTexture.create_from_image(image)
	return _icons.get(key)

func _decorate(button:Button,full:String,short:String,icon_key:String,node_name:String)->void:
	button.name=node_name;button.set_meta("world_action",full);button.set_meta("full_caption",full);button.set_meta("short_caption",short)
	button.tooltip_text=full;button.icon=_icon(icon_key);button.add_theme_constant_override("icon_max_width",20);button.custom_minimum_size=Vector2(TOUCH_HEIGHT,TOUCH_HEIGHT)

func _new_button(full:String,short:String,icon_key:String,node_name:String,listener:Callable)->Button:
	var b:=Button.new();_decorate(b,full,short,icon_key,node_name);b.text=full;b.pressed.connect(listener);_root.add_child(b);return b

func _band(node_name:String)->Panel:
	var band:=Panel.new();band.name=node_name
	# Empty band space is UI chrome, not an accidental terrain pan target.
	band.mouse_filter=Control.MOUSE_FILTER_STOP
	var style:=ThemeFactory.box(Color("#383327ec") if node_name=="WorldHUDDock" else Color("#312d23ed"),Color("#ab9571"),18,0,0)
	style.shadow_color=Color("#16120caa");style.shadow_size=5
	band.add_theme_stylebox_override("panel",style);_root.add_child(band);_root.move_child(band,0);return band

# Root-canvas modal cards share the same exact screen transform as the HUD.
# This avoids platform-specific embedded Window title/close-button scaling
# and preserves real GUI hit-testing at the stretched Android viewport.
func _new_modal(caption:String,node_name:String)->Dictionary:
	var overlay:=Control.new();overlay.name=node_name;overlay.mouse_filter=Control.MOUSE_FILTER_STOP;_root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=ColorRect.new();shade.color=Color("#15120da8");shade.mouse_filter=Control.MOUSE_FILTER_STOP;overlay.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card:=PanelContainer.new();card.name="ModalCard";card.mouse_filter=Control.MOUSE_FILTER_STOP
	var style:=ThemeFactory.box(Color("#39352b"),Color("#b7a17c"),12,14,12)
	style.shadow_color=Color("#1b160dcf");style.shadow_size=8;card.add_theme_stylebox_override("panel",style);overlay.add_child(card);card.minimum_size_changed.connect(_queue_layout)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",8);card.add_child(column)
	var title:=Label.new();title.text=caption;title.add_theme_color_override("font_color",GOLD);title.add_theme_font_size_override("font_size",22);column.add_child(title);_dialog_titles.append(title)
	_modal_cards[overlay]=card
	overlay.hide()
	return {"overlay":overlay,"column":column}

func _close_control(dialog:Control,parent:Control)->void:
	var close:=Button.new();close.text="Close";close.custom_minimum_size=Vector2(TOUCH_HEIGHT,TOUCH_HEIGHT);close.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	close.pressed.connect(func():dialog.hide());parent.add_child(close);_dialog_close_buttons.append(close)

func _make_actions_dialog(caption:String,description:String,buttons:Array[Button])->Control:
	var view:=_new_modal(caption,"WorldHUDCalendarDialog" if caption=="Advance calendar" else "WorldHUDActionsDialog")
	var dialog:Control=view.overlay
	var box:VBoxContainer=view.column
	var note:=Label.new();note.text=description;note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;note.custom_minimum_size.x=300;note.add_theme_color_override("font_color",ThemeFactory.MUTED);box.add_child(note);_popup_labels.append(note)
	var row:HBoxContainer
	for i in buttons.size():
		var button:=buttons[i]
		if i%2==0:
			row=HBoxContainer.new();row.add_theme_constant_override("separation",8);box.add_child(row)
		button.set_meta("world_action",button.text);button.tooltip_text=button.text
		button.reparent(row,false);button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;button.custom_minimum_size=Vector2(TOUCH_HEIGHT,TOUCH_HEIGHT)
		button.pressed.connect(func():dialog.hide())
	_close_control(dialog,box)
	return dialog

func configure_needs(provider:Callable,navigate:Callable,clothing_dispatch:Callable=Callable(),wash_dispatch:Callable=Callable(),ration_dispatch:Callable=Callable())->void:
	_needs_provider=provider;_needs_navigation=navigate
	_needs_button=_new_button("Needs","Needs","needs","WorldHUDNeeds",_open_needs)
	if _city_mode:
		_city_button(_needs_button,_needs_button.icon)
		_make_city_needs_badge()
	var view:=_new_modal("Settlement needs","WorldHUDNeedsDialog")
	_needs_dialog=view.overlay
	_needs_panel=NeedsPanel.new();view.column.add_child(_needs_panel)
	_needs_panel.configure(_navigate_needs,clothing_dispatch,wash_dispatch,ration_dispatch)
	_needs_actions=HBoxContainer.new();_needs_actions.add_theme_constant_override("separation",6);view.column.add_child(_needs_actions)
	_close_control(_needs_dialog,_needs_actions)
	_refresh_needs();_last_style_key=Vector3.ZERO;_queue_layout()

func configure_economy(provider:Callable,navigate:Callable)->void:
	if not is_instance_valid(_needs_actions):return
	_economy_navigation=navigate
	_economy_button=Button.new();_economy_button.name="WorldHUDEconomy";_economy_button.text="Economy"
	_economy_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_economy_button.pressed.connect(_open_economy)
	_needs_actions.add_child(_economy_button);_needs_actions.move_child(_economy_button,0)
	var view:=_new_modal("Economy ledger","WorldHUDEconomyDialog")
	_economy_dialog=view.overlay
	# Place the visible Close beside the title, not in a second fixed
	# vertical footer; this preserves a meaningful stock viewport on phones.
	var title:Label=view.column.get_child(0)
	var header:=HBoxContainer.new();header.add_theme_constant_override("separation",6);view.column.add_child(header);view.column.move_child(header,0)
	title.reparent(header,false);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_close_control(_economy_dialog,header)
	var close:Button=header.get_child(header.get_child_count()-1)
	close.size_flags_horizontal=Control.SIZE_SHRINK_END
	_economy_panel=EconomyPanel.new();view.column.add_child(_economy_panel)
	_economy_panel.configure(provider,_navigate_economy)
	_last_style_key=Vector3.ZERO;_queue_layout()

func _open_economy()->void:
	if is_instance_valid(_economy_dialog):_popup(_economy_dialog,Vector2(720,550))

func _navigate_economy(identity:String,kind:String,id:String)->bool:
	if not _economy_navigation.is_valid() or not _economy_navigation.call(identity,kind,id):return false
	_economy_dialog.hide();return true

func _make_city_needs_badge()->void:
	if not is_instance_valid(_needs_button) or is_instance_valid(_city_needs_badge):return
	# The existing button retains its full native accessible caption and tap
	# action. These ignored children only draw an unclipped symbol and count.
	_city_needs_icon=TextureRect.new();_city_needs_icon.name="SettlementNeedsIcon"
	_city_needs_icon.texture=_needs_button.icon;_city_needs_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_city_needs_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;_city_needs_icon.modulate=CITY_INK
	_city_needs_icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;_needs_button.add_child(_city_needs_icon)
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color","font_disabled_color","icon_normal_color","icon_hover_color","icon_pressed_color","icon_focus_color","icon_disabled_color"]:
		_needs_button.add_theme_color_override(state,Color.TRANSPARENT)
	_city_needs_badge=Panel.new();_city_needs_badge.name="SettlementNeedsAttention"
	_city_needs_badge.mouse_filter=Control.MOUSE_FILTER_IGNORE;_needs_button.add_child(_city_needs_badge)
	_city_needs_value=Label.new();_city_needs_value.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_city_needs_value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;_city_needs_value.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	_city_needs_value.add_theme_color_override("font_color",CITY_CREAM);_city_needs_badge.add_child(_city_needs_value)
	_city_needs_badge.hide()

func _layout_city_needs_badge(height:float)->void:
	if not is_instance_valid(_city_needs_icon) or not is_instance_valid(_city_needs_badge) or not is_instance_valid(_city_needs_value):return
	var icon_size:=height*.36
	_city_needs_icon.position=Vector2.ONE*(height-icon_size)*.5
	_city_needs_icon.size=Vector2.ONE*icon_size
	var badge_h:=maxf(15.0,height*.37);var badge_w:=badge_h*1.5
	_city_needs_badge.position=Vector2(height-badge_w-1,height*.04)
	_city_needs_badge.size=Vector2(badge_w,badge_h)
	_city_needs_value.position=Vector2.ZERO;_city_needs_value.size=_city_needs_badge.size
	_city_needs_value.add_theme_font_size_override("font_size",maxi(10,roundi(badge_h*.65)))
	if _city_needs_badge.get_meta("skin_height",0.0)!=height:
		_city_needs_badge.set_meta("skin_height",height)
		_city_needs_badge.add_theme_stylebox_override("panel",ThemeFactory.box(MAROON,CITY_CREAM,roundi(badge_h*.5),0,0))

func _refresh_needs()->void:
	if not _needs_provider.is_valid() or not is_instance_valid(_needs_panel):return
	var view:Variant=_needs_provider.call()
	if not view is Dictionary:return
	_needs_panel.update_view(view)
	var caption:="Needs"
	if view.get("ok",false) and int(view.attention)>0:caption+=" "+str(view.attention)
	if _needs_button.text!=caption:
		_needs_button.text=caption;_queue_layout()
	if is_instance_valid(_city_needs_badge):
		var total:=int(view.get("attention",0)) if view.get("ok",false) else 0
		_city_needs_badge.visible=total>0
		_city_needs_value.text=("99+" if total>99 else str(total)) if total>0 else ""
	_needs_button.tooltip_text="%d tasks need attention · %d queue entries"%[view.attention,view.matches] if view.get("ok",false) else str(view.get("reason","Workshop preparing"))

func _open_needs()->void:
	_refresh_needs();_popup(_needs_dialog,Vector2(650,455))

func _navigate_needs(owner_key:String,kind:String,id:String)->bool:
	if not _needs_navigation.is_valid():return false
	if not _needs_navigation.call(owner_key,kind,id):return false
	_needs_dialog.hide();return true

func configure_time(provider:Callable)->void:
	_time_provider=provider
	_refresh_summary()

# Exact owner-provided stock only. These presentation chips have distinct
# readable names and balances; not aggregate/fabricated food or material totals.
func configure_stocks(provider:Callable)->void:
	_stock_provider=provider
	_stock_row=HBoxContainer.new();_stock_row.name="WorldHUDStockRow";_stock_row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_stock_row.add_theme_constant_override("separation",GAP);_root.add_child(_stock_row);_stock_row.minimum_size_changed.connect(_queue_layout)
	for id in STOCK_KEYS:
		var card:=PanelContainer.new();card.mouse_filter=Control.MOUSE_FILTER_IGNORE;card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel",ThemeFactory.box(Color("#423c30"),Color("#79664a"),8,6,3));_stock_row.add_child(card)
		var column:=VBoxContainer.new();column.mouse_filter=Control.MOUSE_FILTER_IGNORE;column.add_theme_constant_override("separation",0);card.add_child(column)
		var name_label:=Label.new();name_label.text=STOCK_KEYS[id];name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;name_label.clip_text=true
		name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;name_label.mouse_filter=Control.MOUSE_FILTER_IGNORE;name_label.add_theme_color_override("font_color",ThemeFactory.MUTED);column.add_child(name_label);_stock_names[id]=name_label
		var value:=Label.new();value.text="—";value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;value.clip_text=true;value.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;value.mouse_filter=Control.MOUSE_FILTER_IGNORE
		value.add_theme_color_override("font_color",GOLD);column.add_child(value);_stock_cells[id]=value
		var symbol:=_stock_symbol(id)
		value.draw.connect(func():
			if value.size.x>value.get_theme_font("font").get_string_size(value.text,HORIZONTAL_ALIGNMENT_LEFT,-1,value.get_theme_font_size("font_size")).x+48:
				value.draw_texture_rect(symbol,Rect2(1,(value.size.y-22)*.5,22,22),false))
	_refresh_stocks();_last_style_key=Vector3.ZERO;_queue_layout()

func _stock_symbol(id:String)->Texture2D:
	var motifs:={
		"maple_log":"<path fill='#ae653b' d='M3 14L14 3Q22 2 22 10L11 21Z'/><circle cx='7' cy='17' r='5' fill='#ffcd85'/><circle cx='7' cy='17' r='2' fill='#a26139'/>",
		"oak_branch":"<path stroke='#efb268' stroke-width='3' d='M3 21L19 3M10 13L8 5M13 10L22 9'/><path fill='#aeca77' d='M8 7Q2 9 2 2Q8 1 8 7'/>",
		"river_pebble":"<path fill='#8cadbc' d='M1 17L5 9L13 3L22 10V17L10 21Z'/><path fill='#e2eaed' d='M5 9L13 3L18 8L10 13Z'/>",
		"common_reed_fiber":"<path stroke='#ffdb7d' stroke-width='3' d='M10 21L4 5M12 21V2M14 21L20 5'/><path stroke='#aa6839' stroke-width='3' d='M6 15H18'/>",
		"hazelnut":"<path fill='#e49049' d='M4 8Q0 19 12 22Q23 18 20 8Z'/><path fill='#8ec577' d='M3 10L2 4L10 6L13 1L15 6L22 3L20 10Z'/>",
		"rainwater":"<path fill='#67c5f6' d='M12 1Q-5 21 12 23Q29 21 12 1'/><path stroke='#eaffff' stroke-width='2' fill='none' d='M7 14Q7 18 11 19'/>"
	}
	var image:=Image.new()
	image.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='48' height='48' viewBox='0 0 24 24'>"+motifs[id]+"</svg>")
	return ImageTexture.create_from_image(image)

func _refresh_stocks()->void:
	if not _stock_provider.is_valid() or not is_instance_valid(_stock_row):return
	var view:Variant=_stock_provider.call()
	for id in STOCK_KEYS:
		var amount:Variant=view.get(id) if view is Dictionary else null
		var value:=str(amount) if amount is int and amount>=0 else "—"
		if _stock_cells[id].text!=value:_stock_cells[id].text=value
		_stock_cells[id].tooltip_text=STOCK_KEYS[id]+": "+value+" available game units"+(" (not potable)" if id=="rainwater" else "")

func configure_city_accessible_rations(provider:Callable)->void:
	_city_accessible_ration_provider=provider
	_city_inventory_key=""

func configure_city_storage_stock(provider:Callable)->void:
	_city_storage_stock_provider=provider;_city_inventory_key=""
	if is_instance_valid(_inventory_button):
		_inventory_button.text="Town stock" if provider.is_valid() else "Inventory"
		_inventory_button.tooltip_text="Town stock includes free communal inventory and actual stored goods; other work and cargo reservations are separate."
	if is_instance_valid(_stock_categories_grid):
		var column:Control=_stock_categories_grid.get_parent()
		var title:Label=column.get_child(0)
		title.text="Town stock" if provider.is_valid() else "Inventory categories"

func _city_inventory()->Dictionary:
	var actual:Variant=_city_inventory_provider.call() if _city_inventory_provider.is_valid() else {}
	return actual if actual is Dictionary else {}

func _refresh_city_stock_detail()->void:
	if not _city_mode or not is_instance_valid(_stock_dialog) or not _stock_groups.valid:return
	# Cache only when the owner supplies an authoritative revision token.
	# An empty/missing token always polls, never reuses potentially stale stock.
	var revision:Variant=_city_inventory_revision_provider.call() if _city_inventory_revision_provider.is_valid() else null
	var cacheable:bool=revision is String and not revision.is_empty()
	var changed:bool=not cacheable or revision!=_city_inventory_key
	if changed:
		_city_inventory_key=str(revision) if cacheable else ""
		_city_inventory_cache=_city_inventory()
		_city_accessible_ration_cache={}
		if _city_accessible_ration_provider.is_valid():
			var accessible:Variant=_city_accessible_ration_provider.call()
			if accessible is Dictionary:_city_accessible_ration_cache=accessible
		_city_storage_stock_cache={}
		if _city_storage_stock_provider.is_valid():
			var storage:Variant=_city_storage_stock_provider.call()
			if storage is Dictionary:_city_storage_stock_cache=storage
		# Town stock counts distinct free inventory plus verified physical
		# storage lots. Directly accessible ration crates are a subset of
		# stored goods; never add that subset again or include other escrow.
		# Older fixtures without the custody provider retain usable totals.
		var visible_stock:=_city_inventory_cache.duplicate()
		var additional:Dictionary=_city_storage_stock_cache if _city_storage_stock_provider.is_valid() else _city_accessible_ration_cache
		for id in additional:visible_stock[id]=int(visible_stock.get(id,0))+int(additional[id])
		_city_stock_totals=_stock_groups.totals(visible_stock)
		var free_groups:=_stock_groups.totals(_city_inventory_cache)
		var storage_groups:=_stock_groups.totals(_city_storage_stock_cache)
		var ration_groups:=_stock_groups.totals(_city_accessible_ration_cache)
		_city_stock_detail_key.clear();_city_held_revision=""
		for group in _stock_group_buttons:
			var button:Button=_stock_group_buttons[group]
			var amount:=int(_city_stock_totals.get(group,0))
			var caption:="%s\n%d"%[group,amount]
			if button.text!=caption:button.text=caption;_queue_layout()
			if _stock_badges.has(group):_stock_badges[group].count.text=str(amount)
			if _compact_stock_labels.has(group):_compact_stock_labels[group].text=group+" "+str(amount)
			var accessible_count:int=ration_groups.get(group,0)
			var tip:="%s: %d available abstract stock units. Open inventory."%[group,amount]
			if _city_storage_stock_provider.is_valid():
				tip="%s: %d town stock (%d free, %d physically stored). Other work or cargo escrow is excluded."%[group,amount,int(free_groups.get(group,0)),int(storage_groups.get(group,0))]
				if accessible_count>0:tip+=" %d of stored units are directly accessible opening rations."%accessible_count
			elif accessible_count>0:tip="%s: %d units, including %d in directly accessible starter ration crates."%[group,amount,accessible_count]
			if button.tooltip_text!=tip:button.tooltip_text=tip
			if _compact_stock_cells.has(group):_compact_stock_cells[group].tooltip_text=tip
	if not _stock_dialog.visible:return
	if _stores_mode:_refresh_storage_overview();return
	var query:=_stock_search.text.strip_edges().to_lower().left(128)
	var detail_key:Array=[_city_inventory_key,_open_stock_group,_stock_empty.button_pressed,query]
	if cacheable and detail_key==_city_stock_detail_key:return
	_city_stock_detail_key=detail_key if cacheable else []
	if _city_reserved_provider.is_valid() and (not cacheable or _city_held_revision!=_city_inventory_key):
		var actual:Variant=_city_reserved_provider.call()
		_city_held_cache=actual if actual is Dictionary else {}
		_city_held_revision=_city_inventory_key if cacheable else ""
	var held:Dictionary=_city_held_cache if _city_reserved_provider.is_valid() else {}
	var rows:=_stock_groups.rows(_open_stock_group,_city_inventory_cache,_stock_empty.button_pressed,held,query)
	_refresh_stock_guide(rows)
	var held_count:=int(_stock_groups.totals(held).get(_open_stock_group,0))
	var available_count:=int(_stock_groups.totals(_city_inventory_cache).get(_open_stock_group,0))
	var direct_rations:=int(_stock_groups.totals(_city_accessible_ration_cache).get(_open_stock_group,0))
	var stored_count:=int(_stock_groups.totals(_city_storage_stock_cache).get(_open_stock_group,0))
	var custody:=_city_storage_stock_provider.is_valid()
	var lines:PackedStringArray=[_catalog_heading("%d available abstract stock units • %d resource types displayed"%[available_count,rows.size()])]
	if custody:
		_show_catalog_metric(_stock_metric,_stock_meter,available_count+stored_count,0,"Town stock includes free inventory plus physically stored goods. Other escrow excluded.")
		lines.insert(0,_catalog_heading("%d town stock • %d physically stored"%[available_count+stored_count,stored_count]))
		if _city_reserved_provider.is_valid():lines.append(_catalog_hint("%d other reserved units · work or cargo, excluded from Town stock."%maxi(0,held_count-stored_count)))
	else:
		_show_catalog_metric(_stock_metric,_stock_meter,available_count+direct_rations,0,"Usable stock units for this category, including directly accessible opening rations. Not interchangeable or weight.")
		if _city_reserved_provider.is_valid():lines.append(_catalog_hint("%d reserved / held units · not free to spend (work, storage or cargo)."%held_count))
	if direct_rations>0:lines.append(_catalog_hint("%d of those held units are directly accessible opening rations, supplied to citizens before normal daily consumption."%direct_rations))
	lines.append(_catalog_hint("Stocks are separate resources, not interchangeable."))
	# Organize the same exact available/held rows by their human-readable
	# catalog categories. Do not instantiate a node for each resource.
	var sections:Dictionary={}
	for row in rows:
		var category:String=str(row.category)
		if not sections.has(category):sections[category]=[]
		sections[category].append(row)
	var categories:=sections.keys();categories.sort()
	var odd:=false
	for category in categories:
		lines.append(_catalog_heading(str(category)))
		for row in sections[category]:
			var suffix:=" · %d reserved / held"%int(row.reserved) if int(row.reserved)>0 else ""
			if custody:
				var local:=int(_city_storage_stock_cache.get(row.id,0))
				var other:=maxi(0,int(row.reserved)-local)
				suffix=(" · %d stored"%local if local>0 else "")+(" · %d other reserved"%other if other>0 else "")
			lines.append(_catalog_row("%s  •  %d"%[row.name,int(row.available)]+suffix,odd,int(row.available)==0))
			odd=not odd
	if rows.is_empty():lines.append(_catalog_hint("No resources match this search. Enable Show empty for catalog-only entries." if not query.is_empty() else "No available or held stock in this category."))
	var output:="\n".join(lines)
	if _stock_detail.text!=output:_stock_detail.text=output

func _open_stock_inventory(group:String)->void:
	if not _stock_groups.valid or group not in StockGroups.GROUPS:return
	_open_stock_group=group;_set_storage_overview(false);_stock_title.text=group+" inventory";_stock_empty.set_pressed_no_signal(false);_stock_search.text=""
	_popup(_stock_dialog,Vector2(610,430));_refresh_city_stock_detail()

func _toggle_pause()->void:
	if not is_instance_valid(_speed_picker):return
	_refresh_summary()
	var current:int=_speed_picker.selected
	if current>0:_resume_speed_index=current
	var next:=clampi(_resume_speed_index,1,_speed_values.size()-1) if current==0 else 0
	_speed_picker.select(next)
	# The pre-existing scene listener owns the real clock command.
	_speed_picker.item_selected.emit(next)
	_refresh_summary()

func _refresh_summary()->void:
	if not is_instance_valid(_brand):return
	var clock_text:String=_clock_text.text
	var view:Variant=_time_provider.call() if _time_provider.is_valid() else {}
	var pending:bool=view is Dictionary and bool(view.get("calendar_pending",false))
	var current_day:int=int(view.get("day",0)) if view is Dictionary else 0
	var speed:float=SettlementCalendar.player_speed(float(view.get("speed",1.0))) if view is Dictionary else 1.0
	if is_instance_valid(_speed_picker):
		var chosen:int=_speed_values.find(speed)
		if chosen>=0 and _speed_picker.selected!=chosen:_speed_picker.select(chosen) # no command signal
		if chosen>0:_resume_speed_index=chosen
	if is_instance_valid(_pause_button):
		var tex:=_icon("play" if speed==0.0 else "pause")
		if _pause_button.icon!=tex:_pause_button.icon=tex
		_pause_button.tooltip_text=("Resume automatic clock" if speed==0.0 else "Pause automatic clock")+(" (queued calendar advance continues)" if pending else "")
	var summary:="Preparing world" if clock_text.is_empty() else clock_text.replace(" local • game day ","  ·  Day ")
	if pending:summary="Day %d  ·  advancing"%current_day
	elif speed==0.0 and not clock_text.is_empty():summary+="  ·  Paused"
	_compact_clock.text=summary
	_compact_clock.tooltip_text=clock_text+("  •  Calendar target day %s"%str(view.get("calendar_target",current_day)) if pending else "")
	var headline:String=_headline.text
	var context:=headline.get_slice("\n",1) if headline.contains("\n") else headline
	# The full seed/area/technical weather/chunk report remains in Status.
	# Camera sample is already computed by the scene; this introduces no query.
	var pieces:=context.split("|")
	var compact:=context if pieces.size()<3 else pieces[1].strip_edges()+"  ·  "+pieces[2].strip_edges()
	_context.text=compact
	_context.tooltip_text=headline
	if _city_mode and is_instance_valid(_city_stats):
		var actual:Dictionary=_city_status_provider.call() if _city_status_provider.is_valid() else {}
		var date:=SettlementCalendar.date(current_day)
		var stats_text:="Population %s  •  %s°C  •  %s %d, Year %d  •  %s"%[str(actual.get("population","—")),str(actual.get("temperature","—")),date.name,date.day,date.year,date.season]
		if bool(actual.get("calendar_catching_up",false)):stats_text+=" • Calendar catching up"
		var values:Array[String]=["%s Citizens"%str(actual.get("population","—")),"%s°C"%str(actual.get("temperature","—")),str(date.season)]
		var date_caption:="%s %d · Year %d"%[str(date.name).left(3),date.day,date.year]
		if is_instance_valid(_city_date_text) and _city_date_text.text!=date_caption:
			_city_date_text.text=date_caption;_queue_layout()
		if _city_stats.text!=stats_text or values!=_city_stat_values:_city_stats.text=stats_text;_city_stat_values=values;_queue_layout()
		_city_stats.tooltip_text=_city_stats.text
		if is_instance_valid(_research_button):_research_button.text="%d RP"%int(actual.get("research_points",0))
		if is_instance_valid(_finance_button):
			var wallet:Dictionary=actual.get("origincoin",{})
			_finance_button.text="%d OC"%int(wallet.get("public_balance",0)) if wallet.get("active",false) else "Barter"
			_finance_button.tooltip_text="OriginCoin trade balance" if wallet.get("active",false) else "Resources only; currency research required"
	var message:String=str(view.get("message","")) if view is Dictionary else ""
	if message.is_empty():message=_life.text.get_slice("|",0).strip_edges()
	_event.text="Advancing to day %s"%str(view.get("calendar_target",current_day)) if pending else message
	_event.tooltip_text=_life.text+"\n"+_work.text

func configure_observation(provider:Callable)->void:
	_benchmark_provider=provider
	_start_observation_button=Button.new();_start_observation_button.text="Start 15s test";_start_observation_button.pressed.connect(func():_observation_action("frame_start"))
	_copy_observation_button=Button.new();_copy_observation_button.text="Copy report";_copy_observation_button.pressed.connect(func():_observation_action("frame_copy"))
	for button in [_start_observation_button,_copy_observation_button]:
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_detail_actions.add_child(button)
	_detail_actions.move_child(_start_observation_button,0);_detail_actions.move_child(_copy_observation_button,1)
	_last_style_key=Vector3.ZERO;_queue_layout()

func _observation_action(action:String)->void:
	if not _benchmark_provider.is_valid():return
	if action=="frame_start":
		var view:Variant=_benchmark_provider.call()
		if view is Dictionary and frame_observation.begin(Time.get_ticks_usec(),view):_details.hide()
		else:_detail_text.text+="\n\nWorld is still preparing or a test is already running."
	elif action=="frame_copy" and not frame_observation.report.is_empty():
		DisplayServer.clipboard_set(JSON.stringify(frame_observation.report,"  "))
		_detail_text.text+="\nReport copied locally. Paste it into your message when ready."

func observe_frame()->void:
	var ms:=Time.get_ticks_msec()
	if ms-_last_stock_update>=250:
		_last_stock_update=ms;_refresh_stocks();_refresh_city_stock_detail();_refresh_summary();_refresh_journal();_refresh_research();_refresh_finance();_refresh_workforce()
	if ms-_last_needs_update>=750:
		_last_needs_update=ms;_refresh_needs()
	if not frame_observation.running:return
	var now:=Time.get_ticks_usec()
	if frame_observation.sample(now):
		var view:Variant=_benchmark_provider.call() if _benchmark_provider.is_valid() else {}
		frame_observation.finish(now,view if view is Dictionary else {},FrameObservation.platform_observation())
		if _details.visible:_set_detail_text()

func interrupt_observation()->void:frame_observation.interrupt()

func register_card(card:Control,width:float)->void:
	if card==null:return
	_cards[card]=width
	_root.move_child(card,-1)
	card.visibility_changed.connect(_queue_layout);card.minimum_size_changed.connect(_queue_layout);_queue_layout()
	if card.has_signal("layout_requested"):card.layout_requested.connect(_queue_layout)

func configure_region_status(provider:Callable)->void:
	_region_status_provider=provider

func _set_detail_text()->void:
	if _city_mode:
		var stats:Dictionary=_city_status_provider.call() if _city_status_provider.is_valid() else {}
		var current:=_city_stats.text if is_instance_valid(_city_stats) else "Settlement preparing"
		var date_line:=_city_date_text.text if is_instance_valid(_city_date_text) else ""
		var wallet:Dictionary=stats.get("origincoin",{})
		var trade:="Barter" if not wallet.get("active",false) else "%d OriginCoin"%int(wallet.get("public_balance",0))
		_detail_text.text="%s\n%s\n%d research points · %s\n\nChoose a resource badge, building category or menu action to manage the settlement."%[date_line,current,int(stats.get("research_points",0)),trade]
		if _benchmark_provider.is_valid():
			_detail_text.text+="\n\nFrame observation (optional local measurement)."
			if not frame_observation.report.is_empty():_detail_text.text+="\n"+frame_observation.readable()
			_start_observation_button.disabled=frame_observation.running
			_copy_observation_button.disabled=frame_observation.report.is_empty()
		return
	_detail_text.text=_headline.text+"\n\n"+_life.text+"\n\n"+_work.text+"\n\n"+_clock_text.text
	if _region_status_provider.is_valid():
		var regional:String=str(_region_status_provider.call())
		if not regional.is_empty():_detail_text.text+="\n\n"+regional
	if not _stock_cells.is_empty():
		_detail_text.text+="\n\nAvailable stock (game units)"
		for id in STOCK_KEYS:
			_detail_text.text+="\n"+STOCK_KEYS[id]+": "+_stock_cells[id].text+(" (not potable)" if id=="rainwater" else "")
	if _benchmark_provider.is_valid():
		_detail_text.text+="\n\nFrame observation (local only)\n"+frame_observation.readable()
		_start_observation_button.disabled=frame_observation.running
		_copy_observation_button.disabled=frame_observation.report.is_empty()

func _fit_modal(dialog:Control)->void:
	if not is_instance_valid(dialog) or not dialog.visible:return
	var card:PanelContainer=_modal_cards[dialog]
	var preferred:Vector2=_modal_sizes.get(dialog,Vector2(570,310))
	var safe:=Geometry.safe_edges(_root,Vector4(12,8,12,8))
	var available:=Vector2(_root.size.x-safe.x-safe.z,_root.size.y-safe.y-safe.w)
	if dialog==_finance_dialog and is_instance_valid(_finance_reserve_days):
		_finance_reserve_days.custom_minimum_size.y=_touch
		_finance_reserve_apply.custom_minimum_size.y=_touch
	if dialog==_journal_dialog and _life_history_mode:
		# Four searchable paging controls and the scrollable content need
		# physical room even when the canvas is reduced to 75%.
		var scale:=maxf(.15,Geometry.window_from_local(_root).y.length())
		preferred.x=maxf(preferred.x,440.0/scale)
		preferred.y=maxf(preferred.y,290.0/scale)
	if dialog==_stock_categories_dialog:
		preferred=available-Vector2(12,12)
	if dialog==_stock_dialog:
		var stock_scale:=maxf(.15,Geometry.window_from_local(_root).y.length())
		preferred.x=maxf(preferred.x,440.0/stock_scale)
		preferred.y=maxf(preferred.y,250.0/stock_scale)
	if dialog==_research_dialog:
		# Research graph should occupy the landscape workspace; keep side
		# categories, a real graph viewport, and details physically distinct.
		_layout_research_workspace()
		preferred=available-Vector2(12,12)
	if dialog==_economy_dialog and is_instance_valid(_economy_panel):
		var physical_height:=available.y*Geometry.screen_from_local(_root).y.length()
		var compact:=physical_height<400.0
		_economy_panel.set_compact(compact)
		if compact:preferred=available-Vector2(12,12)
	# Assign width first so wrapped text computes its actual minimum height.
	var target_width:=minf(preferred.x,available.x-12.0)
	card.size=Vector2(target_width,minf(preferred.y,available.y-12.0))
	var minimum:=card.get_combined_minimum_size()
	var target_height:=minf(maxf(preferred.y,minimum.y),available.y-12.0)
	card.size=Vector2(target_width,target_height)
	card.position=Vector2(safe.x,safe.y)+(available-card.size)*.5

func _popup(dialog:Control,preferred:Vector2)->void:
	if not is_instance_valid(_root):return
	_hide_city_menu()
	for other in [_details,_calendar,_world_dialog,_needs_dialog,_economy_dialog,_stock_dialog,_stock_categories_dialog,_journal_dialog,_research_dialog,_finance_dialog,_workforce_dialog,_residential_dialog]:
		if is_instance_valid(other) and other!=dialog:other.hide()
	_modal_sizes[dialog]=preferred
	_root.move_child(dialog,-1);dialog.show();_fit_modal(dialog);_queue_layout()

func _open_details()->void:_set_detail_text();_popup(_details,Vector2(680,430))
func _open_calendar()->void:_popup(_calendar,Vector2(570,maxf(250.0,_touch*3+_font*3+50)))
func _open_world()->void:_popup(_world_dialog,Vector2(570,maxf(250.0,_touch*3+_font*3+50)))

func close_details_if_open()->bool:
	if is_instance_valid(_city_menu_panel) and _city_menu_panel.visible:_hide_city_menu();return true
	for dialog in [_details,_calendar,_world_dialog,_needs_dialog,_economy_dialog,_stock_dialog,_stock_categories_dialog,_journal_dialog,_research_dialog,_finance_dialog,_workforce_dialog,_residential_dialog]:
		if is_instance_valid(dialog) and dialog.visible:dialog.hide();return true
	return false

func _queue_layout()->void:
	if _pending:return
	_pending=true;_layout.call_deferred()

func _fit_label(label:Label,x:float,y:float,width:float,height:float)->void:
	label.position=Vector2(x,y);label.size=Vector2(maxf(1.0,width),maxf(1.0,height))

func _physical_style()->void:
	var scale:=maxf(.15,Geometry.screen_from_local(_root).y.length())
	var physical_touch:=48.0
	if OS.get_name()=="Android":
		var dpi:=float(DisplayServer.screen_get_dpi())
		if dpi>=100 and dpi<=1000:physical_touch=clampf(48.0*dpi/160.0,48.0,76.0)
	# Keep the previous physical tap floor after the 25% canvas shrink.
	_touch=clampf(physical_touch/scale,36.0 if _city_mode else TOUCH_HEIGHT,128.0)
	_font=clampi(roundi(13.0/scale),12 if _city_mode else 16,34)
	_small_font=clampi(roundi(11.0/scale),10 if _city_mode else 14,30)
	var style_key:=Vector3(_touch,_font,_small_font)
	if _last_style_key.is_equal_approx(style_key):return
	_last_style_key=style_key
	_style_life_history_controls()
	if is_instance_valid(_workforce_report_button):
		_workforce_report_button.custom_minimum_size=Vector2(_touch,_touch)
		_workforce_report_button.add_theme_font_size_override("font_size",_font)
	var all:Array=[_map_button,_status_button,_menu,_city_menu_toggle,_advance_button,_world_button,_speed_picker,_pause_button,_needs_button,_economy_button]
	all.append_array(_city_categories);all.append_array(_journal_choices);all.append_array(_journal_alert_buttons.values());all.append_array(_stock_group_buttons.values());all.append_array(_actions);all.append_array(_calendar_buttons);all.append_array(_world_buttons);all.append_array(_dialog_close_buttons)
	for control in all:
		if not is_instance_valid(control):continue
		control.custom_minimum_size=Vector2(_touch,_touch)
		if control is BaseButton:
			control.add_theme_font_size_override("font_size",_font)
			if control is Button:control.add_theme_constant_override("icon_max_width",clampi(roundi(18.0/scale),18,30))
	if is_instance_valid(_stock_search):
		_stock_detail.add_theme_font_size_override("normal_font_size",_font)
		_stock_metric.add_theme_font_size_override("font_size",_small_font)
		for control in [_stock_search,_stock_empty,_stores_toggle,_stores_prev,_stores_next,_stock_guide_picker,_stock_guide_button]:
			if not is_instance_valid(control):continue
			control.custom_minimum_size=Vector2(_touch,_touch)
			control.add_theme_font_size_override("font_size",_font)
		if is_instance_valid(_stock_guide_picker):
			_stock_guide_picker.get_popup().add_theme_font_size_override("font_size",_font)
			_stock_guide_picker.get_popup().add_theme_constant_override("v_separation",maxi(8,roundi(_touch-float(_font)*1.3)))
	if is_instance_valid(_research_list):
		for control in [_research_filter,_research_branch_filter,_research_status_filter,_research_search,_research_prev,_research_next,_research_unlock,_research_prerequisite,_research_details_button]:
			control.custom_minimum_size=Vector2(maxf(100.0 if control==_research_search else 0.0,_touch),_touch)
			control.add_theme_font_size_override("font_size",_font)
		for filter in [_research_filter,_research_branch_filter,_research_status_filter]:
			filter.get_popup().add_theme_font_size_override("font_size",_font)
			filter.get_popup().add_theme_constant_override("v_separation",maxi(8,roundi(_touch-float(_font)*1.3)))
		_layout_research_workspace()
		_research_metric.add_theme_font_size_override("font_size",_small_font)
		_research_page.add_theme_font_size_override("font_size",_small_font)
	if is_instance_valid(_speed_picker):
		var popup:=_speed_picker.get_popup()
		popup.add_theme_font_size_override("font_size",_font)
		popup.add_theme_constant_override("v_separation",maxi(8,roundi(_touch-float(_font)*1.3)))
	_brand.add_theme_font_size_override("font_size",clampi(roundi(18.0/scale),22,34))
	_compact_clock.add_theme_font_size_override("font_size",_font)
	_context.add_theme_font_size_override("font_size",_font)
	_event.add_theme_font_size_override("font_size",_small_font)
	for name_label in _stock_names.values():name_label.add_theme_font_size_override("font_size",_small_font)
	for value in _stock_cells.values():value.add_theme_font_size_override("font_size",clampi(roundi(18.0/scale),20,32))
	if is_instance_valid(_needs_panel):_needs_panel.set_touch_style(_touch,_font)
	if is_instance_valid(_economy_panel):_economy_panel.set_touch_style(_touch,_font)
	if is_instance_valid(_residential_panel):_residential_panel.set_touch_style(_touch,_small_font)
	for label in _popup_labels:label.add_theme_font_size_override("font_size",_font)
	for title in _dialog_titles:title.add_theme_font_size_override("font_size",_font+4)
	_detail_text.add_theme_font_size_override("normal_font_size",_font)
	for button in [_start_observation_button,_copy_observation_button,_virtual_benchmark_button]:
		if is_instance_valid(button):
			button.custom_minimum_size.y=_touch;button.add_theme_font_size_override("font_size",_font)

func _caption(button:Button,compact:bool)->void:
	if not is_instance_valid(button):return
	var desired:=str(button.get_meta("short_caption" if compact else "full_caption",button.text))
	if button.text!=desired:button.text=desired

func _width(control:Control,width:float)->float:
	return minf(width,maxf(_touch,control.get_combined_minimum_size().x))

func _rows(values:Array,width:float)->Array:
	var result:Array=[];var row:Array=[];var used:=0.0
	for control in values:
		if not is_instance_valid(control) or not control.visible:continue
		var w:=_width(control,width)
		if not row.is_empty() and used+GAP+w>width:
			result.append({"items":row,"used":used});row=[];used=0.0
		if not row.is_empty():used+=GAP
		row.append({"control":control,"width":w});used+=w
	if not row.is_empty():result.append({"items":row,"used":used})
	return result

func _layout()->void:
	_pending=false
	if not is_instance_valid(_root) or not _root.is_inside_tree():return
	_physical_style()
	var size:=_root.size
	var safe:=Geometry.safe_edges(_root,Vector4(MARGIN,6,MARGIN,6))
	var left:=safe.x;var right:=size.x-safe.z;var width:=maxf(1.0,right-left)
	var top:=safe.y;var bottom:=size.y-safe.w
	var compact:=width<960 or width*Geometry.screen_from_local(_root).x.length()<900
	if _city_mode:
		_layout_city_header(left,right,top,bottom,width,compact)
		_layout_city_cards(size,safe,left,right,top,bottom,width)
		_refresh_summary()
		for modal in [_details,_calendar,_world_dialog,_needs_dialog,_economy_dialog,_stock_dialog,_stock_categories_dialog,_journal_dialog,_research_dialog,_finance_dialog,_workforce_dialog,_residential_dialog]:_fit_modal(modal)
		return
	for control in [_map_button,_status_button,_menu,_advance_button,_world_button]:
		_caption(control,compact)
	for control in _actions:
		if control is Button:_caption(control,compact)
	# One contextual header row. Technical seed/weather/shop strings are
	# available via Status rather than crowding taps or being truncated.
	var inline_stock:=not _choosing_camp and is_instance_valid(_stock_row) and width>=1180 and width*Geometry.screen_from_local(_root).x.length()>=1400
	# Fit full resource names in the ultrawide single row without using
	# ellipses for ordinary inventory names. Logical 12px there is ~14px
	# physical on the target 1600×720 display.
	var stock_font:=maxi(12,_small_font-2) if inline_stock else _small_font
	var context_font:=maxi(14,_font-2) if inline_stock else _font
	for name_label in _stock_names.values():
		if name_label.get_theme_font_size("font_size")!=stock_font:name_label.add_theme_font_size_override("font_size",stock_font)
	for label in [_context,_compact_clock]:
		if label.get_theme_font_size("font_size")!=context_font:label.add_theme_font_size_override("font_size",context_font)
	var brand_height:=_brand.get_combined_minimum_size().y
	var context_height:=_context.get_combined_minimum_size().y
	var header_height:=maxf(_touch,maxf(brand_height+_compact_clock.get_combined_minimum_size().y,context_height+_event.get_combined_minimum_size().y))
	var stock_height:=maxf(48.0,_stock_row.get_combined_minimum_size().y) if is_instance_valid(_stock_row) else 0.0
	if inline_stock:header_height=maxf(header_height,stock_height)
	var x:=right
	for button in [_menu,_status_button,_needs_button,_map_button]:
		if not is_instance_valid(button) or not button.visible:continue
		var w:=_width(button,width);x-=w
		button.position=Vector2(x,top);button.size=Vector2(w,header_height);x-=GAP
	var free:=maxf(1.0,x-left)
	# Keep every exact resource name readable after the Needs control
	# claims an additional touch target. Equal-width chips require six
	# copies of the widest label's measured font width plus style padding.
	var stock_width:=0.0
	if inline_stock:
		var widest:=0.0
		for name_label in _stock_names.values():
			var font:Font=name_label.get_theme_font("font")
			var name_width:=font.get_string_size(name_label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,name_label.get_theme_font_size("font_size")).x
			var chip:PanelContainer=name_label.get_parent().get_parent()
			widest=maxf(widest,name_width+chip.get_theme_stylebox("panel").get_minimum_size().x+2.0)
		var required:=ceilf(widest)*_stock_names.size()+GAP*float(maxi(0,_stock_names.size()-1))
		stock_width=maxf(required,clampf(free*.62,570.0,700.0))
		# Context remains available through Status if this row needs room.
		if free-stock_width-GAP<245.0:inline_stock=false;stock_width=0.0
	var label_free:=free-stock_width-GAP if inline_stock else free
	var brand_width:=minf(label_free,maxf(180.0,minf(label_free*.48,300.0)))
	_fit_label(_brand,left,top,brand_width,brand_height)
	_fit_label(_compact_clock,left,top+brand_height,brand_width,header_height-brand_height)
	var context_width:=label_free-brand_width-GAP
	_context.visible=context_width>=120;_event.visible=_context.visible
	if _context.visible:
		_fit_label(_context,left+brand_width+GAP,top,context_width,context_height)
		_fit_label(_event,left+brand_width+GAP,top+context_height,context_width,header_height-context_height)
	hud_bottom=top+header_height
	if is_instance_valid(_stock_row) and not _choosing_camp:
		if inline_stock:
			# On ultrawide physical screens the inventory fits alongside the
			# title/clock instead of wasting an entire extra terrain row.
			_stock_row.position=Vector2(left+label_free+GAP,top);_stock_row.size=Vector2(stock_width,header_height)
			hud_bottom=top+maxf(header_height,_stock_row.size.y)
		else:
			_stock_row.position=Vector2(left,hud_bottom+GAP);_stock_row.size=Vector2(width,stock_height);hud_bottom+=GAP+_stock_row.size.y
	_header.position=Vector2(left-4,top-3);_header.size=Vector2(width+8,hud_bottom-top+7)
	# One adaptive thumb row. Narrow logical windows may wrap while keeping
	# all direct actions reachable. Each row distributes surplus width.
	var rows:=[] if _choosing_camp else _rows(_actions,width)
	var dock_height:=float(rows.size())*_touch+float(maxi(0,rows.size()-1))*GAP
	_action_top=bottom-dock_height
	var y:=_action_top
	for row in rows:
		x=left
		var extra:=maxf(0.0,(width-float(row.used))/maxi(1,row.items.size()))
		for item in row.items:
			var control:Control=item.control;var w:float=float(item.width)+extra
			control.position=Vector2(x,y);control.size=Vector2(w,_touch);x+=w+GAP
		y+=_touch+GAP
	_dock.position=Vector2(left-4,_action_top-4);_dock.size=Vector2(width+8,dock_height+8)
	_layout_city_cards(size,safe,left,right,top,bottom,width)
	_refresh_summary()
	for modal in [_details,_calendar,_world_dialog,_needs_dialog,_economy_dialog,_stock_dialog,_stock_categories_dialog,_journal_dialog,_research_dialog,_finance_dialog,_workforce_dialog,_residential_dialog]:_fit_modal(modal)


func _scroll_city_dock(direction:int)->void:
	var bar:=_city_dock_scroll.get_h_scroll_bar()
	# Advance by complete button strides, retaining one nearby category.
	var stride:=_touch+GAP
	var count:=maxi(1,int(_city_dock_scroll.size.x/stride)-1)
	_city_dock_scroll.scroll_horizontal=roundi(clampf(float(_city_dock_scroll.scroll_horizontal)+direction*count*stride,0.0,maxf(0.0,bar.max_value-bar.page)))
	_update_dock_arrows()

func _update_dock_arrows()->void:
	if not is_instance_valid(_dock_next):return
	var bar:=_city_dock_scroll.get_h_scroll_bar()
	_dock_prev.disabled=bar.value<=1.0
	_dock_next.disabled=bar.value>=bar.max_value-bar.page-1.0

func _layout_city_header(left:float,right:float,top:float,bottom:float,width:float,compact:bool)->void:
	# Three spatial anchors: date/clock at left, true settlement values in the
	# center, and actual action controls on the right. Wrap only the readouts
	# when a 48px physical touch floor makes one line impossible.
	var h:=_touch
	var cursor:=right
	for button in [_city_menu_toggle,_status_button,_needs_button,_map_button]:
		if not is_instance_valid(button) or not button.visible:continue
		if button!=_needs_button:button.text=""
		else:
			button.clip_text=true
			# Keep the actual tooltip/caption for the real queue; draw just
			# the symbol in the narrow circle, not two overlapping labels.
			button.add_theme_color_override("font_color",Color.TRANSPARENT)
			button.add_theme_color_override("font_hover_color",Color.TRANSPARENT)
			button.add_theme_color_override("font_pressed_color",Color.TRANSPARENT)
			button.add_theme_color_override("font_hover_pressed_color",Color.TRANSPARENT)
		cursor-=h;button.position=Vector2(cursor,top);button.size=Vector2(h,h);_paint_city_button(button,h);cursor-=GAP
	_layout_city_needs_badge(h)
	var clock_w:=maxf(h*2.3,112.0)
	_clock.position=Vector2(left,top);_clock.size=Vector2(clock_w,h)
	_speed_picker.fit_to_longest_item=false
	_speed_picker.custom_minimum_size.x=_touch;_pause_button.custom_minimum_size.x=_touch
	_paint_city_button(_pause_button,h);_paint_city_button(_speed_picker,h)
	_brand.visible=false;_context.visible=false;_compact_clock.visible=false;_event.visible=false
	_city_stats.add_theme_font_size_override("font_size",_small_font)
	var chip_height:=h*.75
	var widths:=_chip_widths(chip_height)
	var stat_min:=widths[0]+widths[1]+widths[2]+2.0*GAP+10.0
	_city_date_text.add_theme_font_size_override("font_size",_small_font)
	var date_font:Font=_city_date_text.get_theme_font("font")
	var date_w:=ceilf(date_font.get_string_size(_city_date_text.text,HORIZONTAL_ALIGNMENT_LEFT,-1,_small_font).x+14.0)
	var inline_left:=left+clock_w+GAP+date_w+GAP
	var inline_width:=cursor-inline_left
	var stat_x:=inline_left
	var stat_y:=top
	var stat_h:=h
	var date_x:=left+clock_w+GAP
	var date_y:=top+(h-chip_height)*.5
	var stat_w:=minf(stat_min,inline_width)
	if inline_width>=stat_min:
		stat_x=clampf(left+(width-stat_min)*.5,inline_left,cursor-stat_min)
	else:
		stat_y=top+h+3.0
		stat_h=maxf(24.0,float(_small_font)*1.65+7.0)
		chip_height=stat_h-2.0;widths=_chip_widths(chip_height)
		stat_min=widths[0]+widths[1]+widths[2]+2.0*GAP+10.0
		date_x=left;date_y=stat_y+1.0
		var lower_left:=date_x+date_w+GAP
		stat_w=minf(stat_min,maxf(1.0,right-lower_left))
		stat_x=clampf(left+(width-stat_w)*.5,lower_left,maxf(lower_left,right-stat_w))
	_city_date.position=Vector2(date_x,date_y);_city_date.size=Vector2(date_w,chip_height)
	if _city_date.get_meta("skin_height",-1.0)!=chip_height:
		_city_date.set_meta("skin_height",chip_height)
		var date_skin:=ThemeFactory.box(Color("#dbe9dc"),CITY_LINE,roundi(chip_height*.23),0,0)
		date_skin.shadow_size=1;date_skin.shadow_color=Color("#2c423855")
		_city_date.add_theme_stylebox_override("panel",date_skin)
	_city_date_text.position=Vector2(4,0);_city_date_text.size=Vector2(maxf(1.0,date_w-8.0),chip_height)
	_fit_label(_city_stats,stat_x+5.0,stat_y,stat_w-10.0,stat_h)
	_layout_stat_chips(chip_height,widths)
	hud_bottom=stat_y+stat_h
	_header.position=Vector2(stat_x,stat_y);_header.size=Vector2(stat_w,stat_h)
	_layout_city_menu(right,top,bottom,width)
	var dock_h:=h+10.0
	_action_top=bottom-dock_h if not _choosing_camp else bottom
	for child in _city_dock_row.get_children():
		if child is Button:
			var extended:=child in [_research_button,_finance_button,_workforce_button,_planning_button]
			child.custom_minimum_size=Vector2(h*1.25 if extended else h,h)
			child.add_theme_constant_override("icon_max_width",roundi(h*.50))
			_paint_city_button(child,h)
			if extended:child.add_theme_font_size_override("font_size",_small_font)
	var required:=_city_dock_row.get_combined_minimum_size().x
	var arrows:=required>width and not _choosing_camp
	_dock_prev.visible=arrows;_dock_next.visible=arrows
	var dock_width:=minf(width,required+2.0) if not arrows else width
	var dock_x:=right-dock_width
	var arrow_space:=h+GAP if arrows else 0.0
	_dock.position=Vector2(dock_x-3,_action_top-3);_dock.size=Vector2(dock_width+6,dock_h+6)
	_city_dock_scroll.position=Vector2(dock_x+arrow_space,_action_top);_city_dock_scroll.size=Vector2(maxf(1.0,dock_width-arrow_space*2.0),dock_h)
	for pair in [[_dock_prev,dock_x],[_dock_next,dock_x+dock_width-h]]:
		var arrow:Button=pair[0];arrow.custom_minimum_size=Vector2(h,h);arrow.position=Vector2(pair[1],_action_top);arrow.size=Vector2(h,h);_paint_city_button(arrow,h)
	_update_dock_arrows.call_deferred()
	_city_stock_scroll.position=Vector2(left,hud_bottom+4.0)
	var journal_h:=h+2.0 if is_instance_valid(_journal_button) and not _choosing_camp else 0.0
	var rail_width:=maxf(h*1.5,72.0)
	for button in _stock_group_buttons.values():
		button.add_theme_font_size_override("font_size",_small_font);button.custom_minimum_size=Vector2(0,h)
		button.add_theme_constant_override("icon_max_width",roundi(h*.35))
		# Account for the actual widest category and current stock amount.
		var stock_font:Font=button.get_theme_font("font")
		for line in button.text.split("\n"):
			rail_width=maxf(rail_width,stock_font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,_small_font).x+h*.65+6.0)
	var rail_h:=maxf(1.0,_action_top-hud_bottom-10.0-journal_h)
	var ui_scale:=maxf(.15,Geometry.screen_from_local(_root).x.length())
	var compact_stock:=compact and _root.size.y*ui_scale<400.0 and width*ui_scale>=600.0 and rail_h*ui_scale>=144.0
	if compact_stock:rail_width=maxf(rail_width,166.0/ui_scale)
	_city_stock_scroll.size=Vector2(minf(rail_width,width*.26),rail_h)
	_layout_compact_stock(compact_stock,ui_scale,rail_h)
	for group in _stock_badges:_layout_stock_badge(group)
	if is_instance_valid(_journal_button):
		_journal_button.position=Vector2(left,_action_top-journal_h-4.0)
		_journal_button.size=Vector2(clampf(width*.32,180.0/ui_scale,280.0/ui_scale),maxf(h,journal_h))
		_journal_button.add_theme_font_size_override("font_size",_small_font)
	for label in _stock_names.values():label.add_theme_font_size_override("font_size",maxi(12,_small_font-2))
	for value in _stock_cells.values():value.add_theme_font_size_override("font_size",_font)

func _layout_city_cards(size:Vector2,safe:Vector4,left:float,right:float,top:float,bottom:float,width:float)->void:
	var leftmost:=right
	for card in _cards:
		if not is_instance_valid(card):continue
		if card.has_method("set_mobile_touch_style"):card.set_mobile_touch_style(_touch,_font)
		var available_body_px:=maxf(1.0,_action_top-hud_bottom-16.0)*Geometry.screen_from_local(_root).y.length()
		if card.visible and card.has_method("wants_fullscreen_guide") and card.wants_fullscreen_guide(available_body_px):
			# Compact dependency drill-down is modal; keep its own Back/Close
			# within the real safe area rather than obscuring clipped controls.
			card.set_anchors_preset(Control.PRESET_FULL_RECT)
			card.offset_left=left;card.offset_right=-safe.z
			card.offset_top=top;card.offset_bottom=-safe.w
			leftmost=left
			continue
		var card_width:=minf(float(_cards[card]),width)
		var minimum:Vector2=card.get_combined_minimum_size()
		card_width=maxf(card_width,minimum.x)
		var card_bottom:=_action_top-8.0
		var min_height:=maxf(200.0,minimum.y)
		var card_top:=maxf(top,minf(hud_bottom+8.0,card_bottom-min_height))
		card.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		card.offset_left=-card_width-safe.z;card.offset_right=-safe.z
		card.offset_top=card_top;card.offset_bottom=card_bottom-size.y
		if card.visible:leftmost=minf(leftmost,right-card_width)
	if _map.has_method("layout_overview"):
		var map_left:=left+_city_stock_scroll.size.x+GAP if _city_mode and not _choosing_camp else left
		var available:=Rect2(Vector2(map_left,hud_bottom+8.0),Vector2(maxf(1.0,leftmost-map_left-GAP),maxf(1.0,_action_top-hud_bottom-16.0)))
		if _map.expanded:available=Rect2(Vector2(left,top),Vector2(width,maxf(1.0,bottom-top)))
		_map.layout_overview(available,_touch,_font)
	else:
		var map_width:=minf(490.0,maxf(1.0,leftmost-left-GAP))
		var map_height:=minf(map_width*.5,maxf(1.0,_action_top-hud_bottom-14.0))
		map_width=minf(map_width,map_height*2.0)
		_map.position=Vector2(left,hud_bottom+8.0);_map.size=Vector2(map_width,map_height)
