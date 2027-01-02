class_name OriginFallConstructionPanel
extends PanelContainer
const ResearchSupport=preload("res://game/scripts/city_research_support_catalog.gd")
const PracticalSchool=preload("res://game/scripts/city_practical_school_catalog.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const UITheme=preload("res://game/ui/workbench_theme.gd")
const PlacementGeometry=preload("res://game/scripts/physical_screen_geometry.gd")
var _city_style:=false
var _city_title_shell:PanelContainer
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")
const Forage=preload("res://game/scripts/city_forage_worksite_aliases.gd")
const OrchardModules=preload("res://game/scripts/city_orchard_module_aliases.gd")
const FieldAliases=preload("res://game/scripts/city_crop_field_aliases.gd")
const ManualWorkshops=preload("res://game/scripts/city_manual_workshop_variants.gd")
const HaulCatalog=preload("res://game/scripts/city_haul_catalog.gd")
const LocalStorage=preload("res://game/scripts/local_basket_storage.gd")
const StorageCatalog=preload("res://game/scripts/city_storage_catalog.gd")
const ExtraHousing=preload("res://game/scripts/city_housing_expansion.gd")
const BasketPanel=preload("res://game/scripts/local_basket_panel.gd")
const RawWaterPanel=preload("res://game/scripts/city_raw_water_panel.gd")
const QuotaPanel=preload("res://game/scripts/production_quota_panel.gd")
const RoutePanel=preload("res://game/scripts/route_strip_panel.gd")
const PlacementReview=preload("res://game/scripts/placement_review_card.gd")
const Footpath=preload("res://game/scripts/pedestrian_path_catalog.gd")
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const MaterialPlans=preload("res://game/scripts/construction_material_plans.gd")
## Scene-independent player interface. Reads copied snapshots, sends commands to
## injected authority/dispatcher; does not own inventory, clock or simulation.
const Bill=preload("res://game/scripts/construction_bill.gd")
const Coin=preload("res://game/scripts/city_citizen_money.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const Managed=preload("res://game/scripts/managed_livestock.gd")
var _plot_anchor:Array=[]
var _plot_geo:Array=[]
var _plot_width:=10
var _plot_depth:=10
var _plot_dragging:=false
# Unconfirmed presentation draft only. A phone can interrupt a gesture
# with a second finger, focus loss or an invalid release; cancellation
# restores the previous reviewed shape, never a placement authorization.
var _plot_pre_drag:Dictionary={}
const Art=preload("res://game/ui/colony_art.gd")
const WeatherRefuge=preload("res://game/scripts/city_weather_refuge.gd")
const Thermal=preload("res://game/scripts/city_thermal_service.gd")
const ManualWater=preload("res://game/scripts/city_raw_water_tanks.gd")
const TimberTank=preload("res://game/scripts/city_raw_water_catalog.gd")
var catalog:Control:
	set(value):
		catalog=value
		if is_instance_valid(_browse):_browse.visible=is_instance_valid(value)
var _browse:Button
var _range_caption:=""
var _plot_reset:Button
var survey:Dictionary={}
var _survey_box:VBoxContainer
var _survey_info:Label
var _survey_angle:=0
var _survey_timer:=0.0
var _content:VBoxContainer
var _catalog_covered:=false
var _catalog_saved_content:=false
var _catalog_saved_survey:=false
var _station_overview
var _station_workers:Callable
var _authority
var _production
var _production_view
var _binding_revision:=-1
const ProductionViewSource=preload("res://game/scripts/production_view_source.gd")
var _context:Callable
var _dispatch:Callable
var _ready_ui:=false
var _defs:Array=[]
var _all_defs:Array=[]
var _definitions_scope:=-1
var _playability_cache:Dictionary={}
var _playable_count:=0
var _building_search:LineEdit
var _role_picker:OptionButton
var _results_label:Label
var _tab_buttons:Array[Button]=[]
var _tab_pages:Array[VBoxContainer]=[]
var _active_tab:=0
var _tab_scroll:ScrollContainer
const ROLE_NAMES:={"":"All roles","shelter":"Shelter","storage":"Storage","processing":"Workshops","water":"Water","sanitation":"Sanitation","civic":"Civic","path":"Paths","road":"Roads","livestock":"Pastures & barns","farm":"Crop farms","safety":"Public safety","lighting":"Outdoor lighting"}
var _instances:Array=[]
var _jobs:Array=[]
var _recipes:Array=[]
var _def_picker:OptionButton
var _material_row:HBoxContainer
var _material_picker:OptionButton
var _material_rows:Array=[]
var _material_definition:=""
var _current_material_plan:=MaterialPlans.STANDARD
var _orientation_picker:OptionButton
var _orientation_deg:=0
var _path_snap:CheckBox
var _route_strip_panel
var _route_quote_provider:Callable
var _snap_cache_key:Array=[]
var _snap_cache:Dictionary={}
var _instance_picker:OptionButton
var _recipe_picker:OptionButton
var _job_picker:OptionButton
var _site_label:RichTextLabel
var _work_label:RichTextLabel
var _recipe_label:RichTextLabel
var _stock_label:RichTextLabel
var _stock_search:LineEdit
var _stock_picker:OptionButton
var _stock_reference:Button
var _stock_rows:Array=[]
var _selected_stock_id:=""
var _supply_box:VBoxContainer
var _supply_summary:RichTextLabel
var _supply_picker:OptionButton
var _supply_detail:RichTextLabel
var _supply_guide:Button
var _supply_rows:Array=[]
var _supply_id:=""
signal supply_reference_requested(resource_id:String)
signal stock_reference_requested(resource_id:String)
signal haul_requested(instance_id:String)
var _job_detail:RichTextLabel
var _message:Label
var _condition:CheckBox
var _crew:SpinBox
var _recipe_workers:SpinBox
var _place:Button
var _clearance_picker:OptionButton
var _clearance_detail:RichTextLabel
var _clearance_button:Button
var _worker_clearance_button:Button
var _clearance_rows:Array=[]
var _selected_clearance:=""
var _site_boundary_wait:=false
# Presentation-only reviewed-site ticket. Never authorizes or reserves an owner record.
# Bounded polling makes camera movement live without requiring the scene to mark workshop dirty.
const SITE_POLL_SECONDS:=0.18
var _site_poll_elapsed:=0.0
var _review_context:Dictionary={}
var _review_assessment:Dictionary={}
var _review_materials:Dictionary={}
var _preview_cancelled:=false
var _preview_action:Button
var _project_progress:ProgressBar
var _review_card
var _review_toggle:Button
var _review_title:Label
var _review_close:Button
var _review_tabs:HBoxContainer
var _review_mode:=false
var _review_total:Dictionary={}
var _review_hours:=0
var _review_plan_name:=""
var _review_touch:=54.0
var _review_font:=16
signal site_preview_changed(quote:Dictionary)

var _set_crew:Button
var _transfer_box:VBoxContainer
var _transfer_info:Label
var _transfer_picker:OptionButton
var _transfer_action:Button
var _transfer_ticket:Dictionary={}
var _transfer_source:=""
var _automatic_work_button:Button
var _automatic_work_ticket:Dictionary={}
var _project_priority_button:Button
var _project_priority_ticket:Dictionary={}
var _material_queue_button:Button
var _material_queue_info:Label
var _material_queue_review:Dictionary={}
var _recipe_priority_button:Button
var _recipe_priority_ticket:Dictionary={}
var _cancel:Button
var _repair:Button
var _repair_info:Label
var _repair_ticket:Dictionary={}
var _maintenance_open:Button
var _maintenance_box:VBoxContainer
var _maintenance_filter:OptionButton
var _maintenance_refresh:Button
var _maintenance_picker:OptionButton
var _maintenance_select:Button
var _maintenance_info:Label
var _maintenance_report:Dictionary={}
var _demolish:Button
var _demolition_ticket:Dictionary={}
var _demolish_info:Label
var _density_quote_provider:Callable
var _density_ticket:Dictionary={}
var _density_box:VBoxContainer
var _density_review:Button
var _density_info:Label
var _appearance_box:VBoxContainer
var _appearance_picker:OptionButton
var _appearance_preview:TextureRect
var _appearance_button:Button
var _appearance_rows:Array=[]
var _appearance_selected:=""
var _appearance_preview_id:=""
var _basket_panel
var _haul_button:Button
var _livestock_breeding_box:VBoxContainer
var _livestock_target:SpinBox
var _livestock_apply:Button
var _livestock_draft_instance:=""
var _livestock_current_target:=-1
var _livestock_priority:OptionButton
var _livestock_apply_priority:Button
var _livestock_current_priority:=-1
var _livestock_triage:Button
var _livestock_triage_enabled:=false
var _livestock_staples:Button
var _livestock_staples_enabled:=false
var _livestock_collection_box:VBoxContainer
var _livestock_collection_picker:OptionButton
var _livestock_collection_spin:SpinBox
var _livestock_collection_apply:Button
var _livestock_collection_reset:Button
var _livestock_collection_info:Label
var _livestock_collection_pen:=""
var _livestock_collection_rows:Array=[]
var _livestock_collection_limits:Dictionary={}
var _livestock_collection_resource:=""
var _livestock_collection_last:=-1
var _livestock_keeper_box:VBoxContainer
var _livestock_keeper_picker:OptionButton
var _livestock_keeper_apply:Button
const CommissionedPower=preload("res://game/scripts/city_commissioned_power.gd")
const MaterialTrade=preload("res://game/scripts/city_player_material_trade.gd")
const TradeDesk=preload("res://game/ui/material_trade_panel.gd")
const NoticeBoard=preload("res://game/scripts/city_public_notice_board.gd")
var _trade_desk
var _power_box:VBoxContainer
var _power_info:Label
var _power_review:Button
var _power_review_press:Button
var _power_confirm:Button
var _power_retire:Button
var _power_ticket:Dictionary={}
var _power_site:=""
var _sewer_box:VBoxContainer
var _sewer_info:Label
var _sewer_review:Button
var _sewer_confirm:Button
var _sewer_close_review:Button
var _sewer_close_confirm:Button
var _sewer_site:=""
var _sewer_ticket:Dictionary={}
var _sewer_close_day:=-1

var _trade_view_provider:Callable
var _trade_quote_provider:Callable
var _notice_provider:Callable
var _notice_button:Button
var _notice_info:RichTextLabel
var _notice_identity:Array=[]
var _livestock_supply_provider:Callable
var _livestock_supply_button:Button
var _livestock_supply_info:Label
var _livestock_supply_check:Dictionary={}
var _livestock_supply_policy:=""
var _livestock_keeper_provider:Callable
var _livestock_keeper_rows:Array=[]
var _livestock_keeper_pen:=""
var _livestock_keeper_current:=""
var _basket_poll_elapsed:=0.0
var _basket_poll_key:Array=[]
var _raw_water_panel
var _portable_panel:VBoxContainer
var _portable_label:Label
var _portable_review:Button
var _portable_confirm:Button
var _portable_cancel:Button
var _portable_quote_key:Array=[]
var _portable_quote:Dictionary={}
var _surface_panel:VBoxContainer
var _surface_label:Label
var _surface_picker:OptionButton
var _surface_bind:Button
var _surface_clear:Button
var _surface_rows:Array=[]
var _surface_choice:=""
var _surface_signature:=""
var _light_label:Label
var _light_toggle:Button
var _light_enabled:=true
var _light_solar:=false
var _light_oil_extra:=false
var _light_commissioned:=false
var _light_retire:Button
var _water_label:RichTextLabel
var _collect_water:Button
var _start:Button
var _quota_panel
var _cancel_recipe:Button
var _job_crew_row:HBoxContainer
var _job_crew_less:Button
var _job_crew_more:Button
var _job_crew_ticket:Dictionary={}
var _last_message:=""
var _last_ok:=true
var _current_def:=""
var _explicit_preview_id:=""
var _current_instance:=""
var _current_recipe:=""
var _current_job:=""

func bind(authority,production,context_provider:Callable,command_dispatch:Callable=Callable(),production_view=null)->bool:
	if not is_instance_valid(authority) or not is_instance_valid(production) or not context_provider.is_valid():return _reject_binding()
	if authority.has_method("matches_view_production") and not authority.matches_view_production(production):return _reject_binding()
	if production_view==null:
		production_view=ProductionViewSource.new()
		if not production_view.configure(production):return _reject_binding()
	if not is_instance_valid(production_view) or not production_view.has_method("stock_snapshot") or not production_view.has_method("jobs_snapshot") or not production_view.has_method("job_snapshot"):return _reject_binding()
	if production_view.has_method("matches_local_production_owner") and not production_view.matches_local_production_owner(production):return _reject_binding()
	if _authority==null and not _last_ok:_last_ok=true;_last_message=""
	var next_revision:=int(authority.view_binding_revision()) if authority.has_method("view_binding_revision") else -1
	if authority!=_authority or production!=_production or next_revision!=_binding_revision or context_provider!=_context:
		_stop_survey()
		_reset_plot();_forget_review();_preview_cancelled=false;_explicit_preview_id="";_snap_cache_key=[];_snap_cache={}
		if _route_strip_panel!=null:_route_strip_panel.clear(false)
		_clear_sewer()
		_material_definition="";_current_material_plan=MaterialPlans.STANDARD
		_supply_id=""
		_density_quote_provider=Callable();_clear_density_review();_livestock_keeper_provider=Callable();_clear_maintenance_ui();_notice_provider=Callable();_clear_notice();_clear_material_trade()
		_livestock_draft_instance="";_livestock_current_target=-1;_livestock_current_priority=-1;_livestock_keeper_pen="";_livestock_keeper_current="";_livestock_collection_pen=""
		_playability_cache.clear();_playable_count=0
		_all_defs=[];_definitions_scope=-1
	_authority=authority;_production=production;_context=context_provider;_production_view=production_view
	_binding_revision=next_revision
	_dispatch=command_dispatch if command_dispatch.is_valid() else Callable(authority,"execute_command")
	if not _ready_ui:_build_ui()
	refresh()
	return true

## A stale local owner must not retain another world's stock labels or dispatch
## commands after the construction instance has been reconfigured. Optional
## identity predicates apply only to local adapters; external copy-only view
## providers retain the original duck-typed presentation contract.
func _binding_current()->bool:
	if not is_instance_valid(_authority) or not is_instance_valid(_production) or not is_instance_valid(_production_view):return false
	if _authority.has_method("matches_view_production") and not _authority.matches_view_production(_production):return false
	if _binding_revision>=0 and int(_authority.view_binding_revision())!=_binding_revision:return false
	if _production_view.has_method("matches_local_production_owner") and not _production_view.matches_local_production_owner(_production):return false
	return true

func _guard_binding()->bool:
	if _binding_current():return true
	if _authority!=null or _production_view!=null:_reject_binding()
	return false

func _reject_binding()->bool:
	_clear_sewer()
	_stop_survey()
	_supply_id="";_supply_rows=[]
	if is_instance_valid(_supply_box):
		_supply_box.hide();_supply_picker.clear();_supply_detail.text="";_supply_summary.text="";_supply_guide.disabled=true
	_authority=null;_production=null;_production_view=null;_context=Callable();_dispatch=Callable();_binding_revision=-1;_livestock_keeper_provider=Callable();_notice_provider=Callable();_clear_notice();_clear_material_trade()
	_defs=[];_all_defs=[];_definitions_scope=-1;_playability_cache.clear();_playable_count=0;_instances=[];_recipes=[];_jobs=[];_stock_rows=[];_clearance_rows=[]
	_current_def="";_current_instance="";_current_recipe="";_current_job="";_material_definition="";_current_material_plan=MaterialPlans.STANDARD;_material_rows=[];_selected_stock_id="";_selected_clearance="";_site_boundary_wait=false
	_forget_review();_preview_cancelled=false
	if _route_strip_panel!=null:_route_strip_panel.clear(false);_route_strip_panel.hide()
	_last_ok=false;_last_message="Workshop owner changed; reconnect the current world."
	if not _ready_ui:return false
	_set_review_mode(false)
	_review_toggle.disabled=true
	_condition.disabled=true
	_material_row.hide();_material_picker.clear();_material_picker.disabled=true
	for picker in [_def_picker,_instance_picker,_recipe_picker,_job_picker,_stock_picker,_clearance_picker]:
		_fill(picker,[],"",func(_r):return "","Workshop unavailable")
	_job_crew_ticket={}
	_job_crew_row.hide()
	_transfer_box.hide();_transfer_ticket={};_transfer_source=""
	_automatic_work_button.hide();_automatic_work_ticket={};_project_priority_button.hide();_recipe_priority_button.hide();_project_priority_ticket={};_recipe_priority_ticket={}
	_clear_material_queue_review();_material_queue_button.hide()
	for button in [_place,_preview_action,_set_crew,_cancel,_repair,_start,_cancel_recipe,_job_crew_less,_job_crew_more,_stock_reference,_collect_water,_clearance_button,_worker_clearance_button]:
		button.disabled=true
	for control in [_clearance_picker,_clearance_detail,_clearance_button,_worker_clearance_button,_water_label,_collect_water,_project_progress,_path_snap]:control.hide()
	for label in [_site_label,_work_label,_recipe_label,_job_detail,_stock_label]:label.text="Workshop unavailable"
	_clear_housing_appearance()
	_clear_density_review()
	_clear_maintenance_ui()
	if _quota_panel!=null:_quota_panel.hide()
	if _basket_panel!=null:_basket_panel.update_view({})
	if _livestock_breeding_box!=null:_livestock_breeding_box.hide()
	if not _livestock_supply_check.is_empty() and _livestock_supply_check.pen!=_current_instance:
		_livestock_supply_check={};_livestock_supply_info.hide()
	_livestock_draft_instance="";_livestock_current_target=-1;_livestock_current_priority=-1;_livestock_keeper_pen="";_livestock_keeper_current="";_livestock_collection_pen=""
	_message.text=_last_message;_message.add_theme_color_override("font_color",(UITheme.CITY_WARN if _city_style else UITheme.WARNING))
	site_preview_changed.emit({})
	return false

func _ready()->void:
	if not _ready_ui:_build_ui()
	if _authority==null and not _last_ok:_reject_binding()

func _heading(parent:Container,text_value:String)->void:
	var l:=Label.new();l.text=text_value;l.add_theme_font_size_override("font_size",18);parent.add_child(l)

func _button(parent:Container,text_value:String,callback:Callable)->Button:
	var b:=Button.new();b.text=text_value;b.custom_minimum_size=Vector2(0,42);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;parent.add_child(b);b.pressed.connect(callback);return b

func _info(parent:Container,min_height:float)->RichTextLabel:
	var l:=RichTextLabel.new();l.fit_content=true;l.scroll_active=false;l.bbcode_enabled=false;l.custom_minimum_size=Vector2(0,min_height);l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;parent.add_child(l);return l

func _option(parent:Container,callback:Callable)->OptionButton:
	var picker:=OptionButton.new();picker.fit_to_longest_item=false;picker.custom_minimum_size=Vector2(0,42);picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL;parent.add_child(picker);picker.item_selected.connect(callback);return picker

func _switch_tab(index:int)->void:
	_stop_survey()
	if index<0 or index>=_tab_pages.size():return
	_set_review_mode(false)
	if index!=_active_tab:
		_clear_material_queue_review()
		_forget_review()
		if _route_strip_panel!=null:_route_strip_panel.clear(false)
	_active_tab=index
	if index==1 and _binding_current():_refresh_supplies();_refresh_project_transfer()
	if is_instance_valid(_review_toggle):_review_toggle.visible=index==0
	for i in _tab_pages.size():
		_tab_pages[i].visible=i==index
		_tab_buttons[i].set_pressed_no_signal(i==index)
	_tab_scroll.scroll_vertical=0
	if index!=1:_clear_housing_appearance();_clear_density_review();_clear_maintenance_ui()
	elif _binding_current():
		_refresh_housing_appearance()
		_refresh_density_review(_authority.get_instance(_current_instance))
	if index==0 and _binding_current():
		_refresh_site()
	else:site_preview_changed.emit({})
	if index==2 and _binding_current():_refresh_recipe()
	elif is_instance_valid(_station_overview):_station_overview.clear()
	_refresh_city_header_title()

func _page() -> VBoxContainer:
	var p:=VBoxContainer.new()
	p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	p.add_theme_constant_override("separation",8)
	_tab_pages.append(p)
	return p

func _build_ui()->void:
	_ready_ui=true
	custom_minimum_size=Vector2(300,0)
	add_theme_stylebox_override("panel",UITheme.panel_box(12,10))
	var content:=VBoxContainer.new();content.add_theme_constant_override("separation",6);add_child(content)
	_content=content
	_survey_box=VBoxContainer.new();add_child(_survey_box);_survey_box.hide()
	_survey_info=Label.new();_survey_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_survey_info.size_flags_vertical=Control.SIZE_EXPAND_FILL
	_survey_info.clip_text=true;_survey_box.add_child(_survey_info)
	var commands:=HBoxContainer.new();_survey_box.add_child(commands)
	_button(commands,"Rotate",func():
		_survey_angle=(_survey_angle+90)%360;_update_survey())
	_button(commands,"Browse",func():
		_stop_survey();catalog.open())
	_button(commands,"Close",hide)
	var title_row:=HBoxContainer.new();content.add_child(title_row)
	_review_title=Label.new();_review_title.text="Workshop";_review_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_review_title.add_theme_font_size_override("font_size",18);title_row.add_child(_review_title)
	_review_toggle=Button.new();_review_toggle.name="ReviewPlacement";_review_toggle.text="Review";_review_toggle.tooltip_text="Compact placement controls and current site quote";_review_toggle.pressed.connect(_toggle_review_mode);title_row.add_child(_review_toggle)
	_review_close=Button.new();_review_close.text="Close";_review_close.custom_minimum_size=Vector2(56,42);_review_close.pressed.connect(hide);title_row.add_child(_review_close)
	_message=Label.new();_message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_message.max_lines_visible=2;_message.clip_text=true;content.add_child(_message)
	var tabs:=HBoxContainer.new();content.add_child(tabs);_review_tabs=tabs
	var tab_names:=["Build","Projects","Craft","Stock"]
	for i in tab_names.size():
		var b:=Button.new();b.text=tab_names[i];b.toggle_mode=true;b.custom_minimum_size=Vector2(0,42);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.pressed.connect(_switch_tab.bind(i));tabs.add_child(b);_tab_buttons.append(b)
	_tab_scroll=ScrollContainer.new();_tab_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;_tab_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;content.add_child(_tab_scroll)
	var body:=VBoxContainer.new();body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_tab_scroll.add_child(body)
	for i in 4:body.add_child(_page())
	var col:=_tab_pages[0]
	var browse:=_button(col,"Browse buildings",func():
		if is_instance_valid(catalog):catalog.open())
	browse.icon=Art.icon("All",Art.PAPER);browse.add_theme_constant_override("icon_max_width",24)
	_browse=browse;_browse.visible=is_instance_valid(catalog)
	_heading(col,"Choose a building")
	_building_search=LineEdit.new();_building_search.placeholder_text="Search name or era";_building_search.custom_minimum_size.y=42;col.add_child(_building_search)
	_role_picker=OptionButton.new();_role_picker.custom_minimum_size.y=42;col.add_child(_role_picker)
	for role in ROLE_NAMES:
		_role_picker.add_item(ROLE_NAMES[role])
		_role_picker.set_item_metadata(_role_picker.item_count-1,role)
	_role_picker.select(0)
	_building_search.text_changed.connect(func(_text):_refresh_definitions(true))
	_role_picker.item_selected.connect(func(_index):_refresh_definitions(true))
	_results_label=Label.new();_results_label.add_theme_color_override("font_color",UITheme.MUTED);col.add_child(_results_label)
	_def_picker=_option(col,_select_def)
	_material_row=HBoxContainer.new();col.add_child(_material_row)
	var material_label:=Label.new();material_label.text="Materials";_material_row.add_child(material_label)
	_material_picker=_option(_material_row,_select_material_plan);_material_row.hide()
	var tip:=Label.new();tip.name="ConstructionSiteHint";tip.text="Move the map under the camera. The live footprint and arrow show the assessed site and cardinal orientation. Green = suitable; amber = caution; red = blocked; gray = waiting.";tip.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;tip.add_theme_color_override("font_color",UITheme.MUTED);col.add_child(tip)
	var orientation_row:=HBoxContainer.new();col.add_child(orientation_row)
	var orientation_label:=Label.new();orientation_label.text="Orientation";orientation_row.add_child(orientation_label)
	_orientation_picker=_option(orientation_row,_select_orientation)
	for degree in [0,90,180,270]:_orientation_picker.add_item("%d°"%degree,degree)
	_orientation_picker.select(0)
	_button(orientation_row,"Rotate",func():
		var next:=(_orientation_picker.selected+1)%4
		_orientation_picker.select(next);_select_orientation(next))
	_plot_reset=_button(col,"Reset field to minimum size",func():_reset_plot();_forget_review();_refresh_site());_plot_reset.hide()
	_path_snap=CheckBox.new();_path_snap.text="Snap to nearby path edge";_path_snap.custom_minimum_size.y=42;_path_snap.button_pressed=true;_path_snap.hide();col.add_child(_path_snap)
	_path_snap.toggled.connect(func(_enabled):_forget_review();_refresh_site())
	_route_strip_panel=RoutePanel.new();col.add_child(_route_strip_panel)
	_route_strip_panel.configure(_site_context,_ctx,_send)
	_route_strip_panel.mode_changed.connect(_refresh_site)
	_route_strip_panel.quote_changed.connect(func(quote):site_preview_changed.emit(quote))
	_site_label=_info(col,70)
	_clearance_picker=_option(col,_select_clearance)
	_clearance_detail=_info(col,42)
	_clearance_button=_button(col,"Clear selected mapped tree",_clear_selected)
	_worker_clearance_button=_button(col,"Send idle citizens to clear site",_queue_worker_clearance)
	_clearance_picker.hide()
	_clearance_detail.hide()
	_clearance_button.hide();_worker_clearance_button.hide()
	_condition=CheckBox.new();_condition.text="Accept these site cautions";_condition.custom_minimum_size.y=42;col.add_child(_condition)
	var placement_actions:=HBoxContainer.new();col.add_child(placement_actions)
	_place=_button(placement_actions,"Build",_place_selected)
	UITheme.apply_primary(_place)
	_preview_action=_button(placement_actions,"Cancel preview",_toggle_site_preview)
	_review_card=PlacementReview.new();content.add_child(_review_card)
	_review_card.configure(_rotate_review,_plan_review,_toggle_site_preview)
	_review_card.hide()
	_condition.toggled.connect(func(_pressed):_sync_review_card())
	visibility_changed.connect(_preview_visibility_changed)
	col=_tab_pages[1]
	_heading(col,"Construction & maintenance")
	_instance_picker=_option(col,_select_instance)
	_maintenance_open=_button(col,"Maintenance backlog",_toggle_maintenance_backlog);_maintenance_open.name="MaintenanceBacklog"
	_maintenance_box=VBoxContainer.new();col.add_child(_maintenance_box);_maintenance_box.hide()
	_maintenance_filter=_option(_maintenance_box,func(_i):_inspect_maintenance_backlog());_maintenance_filter.name="MaintenanceConditionFilter"
	for spec in [["All worn",10000],["90% or below",9000],["75% or below",7500],["50% or below",5000],["Ready for review",10001]]:_maintenance_filter.add_item(spec[0],spec[1])
	_maintenance_filter.select(0)
	_maintenance_refresh=_button(_maintenance_box,"Refresh list",_inspect_maintenance_backlog);_maintenance_refresh.name="MaintenanceRefresh"
	_maintenance_info=Label.new();_maintenance_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_maintenance_box.add_child(_maintenance_info)
	_maintenance_picker=_option(_maintenance_box,func(_i):_maintenance_pick());_maintenance_picker.name="MaintenanceWorstSites"
	_maintenance_select=_button(_maintenance_box,"Select building",_select_maintenance_site);_maintenance_select.name="MaintenanceSelect";_maintenance_select.disabled=true
	for control in [_maintenance_open,_maintenance_filter,_maintenance_refresh,_maintenance_picker,_maintenance_select]:control.custom_minimum_size.y=48
	_work_label=_info(col,70)
	_trade_desk=TradeDesk.new();col.add_child(_trade_desk);_trade_desk.hide()
	_power_box=VBoxContainer.new();col.add_child(_power_box);_power_box.hide()
	_heading(_power_box,"Commissioned electricity")
	_power_info=Label.new();_power_info.name="PowerCommissioningInfo";_power_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_power_box.add_child(_power_info)
	_power_review=_button(_power_box,"Review sawmill feeder",_review_power);_power_review.name="ReviewPowerFeeder";_power_review.custom_minimum_size.y=48
	_power_review_press=_button(_power_box,"Review plywood feeder",_review_power_press);_power_review_press.name="ReviewPlywoodFeeder";_power_review_press.custom_minimum_size.y=48
	_power_confirm=_button(_power_box,"Confirm paid feeder",_confirm_power);_power_confirm.name="ConfirmPowerFeeder";_power_confirm.custom_minimum_size.y=48;_power_confirm.hide()
	_power_retire=_button(_power_box,"Retire permanently (no refund)",_retire_power);_power_retire.name="RetirePowerFeeder";_power_retire.custom_minimum_size.y=48;_power_retire.hide()
	_sewer_box=VBoxContainer.new();col.add_child(_sewer_box);_sewer_box.hide()
	_heading(_sewer_box,"Wastewater service")
	_sewer_info=Label.new();_sewer_info.name="WastewaterServiceInfo";_sewer_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_sewer_box.add_child(_sewer_info)
	_sewer_review=_button(_sewer_box,"Review local pipe route",_review_sewer);_sewer_review.name="ReviewSewerRoute"
	_sewer_confirm=_button(_sewer_box,"Install paid pipe route",_confirm_sewer);_sewer_confirm.name="ConfirmSewerRoute";_sewer_confirm.hide()
	_sewer_close_review=_button(_sewer_box,"Review permanent closure",_review_sewer_close);_sewer_close_review.name="ReviewSewerClosure";_sewer_close_review.hide()
	_sewer_close_confirm=_button(_sewer_box,"Close intake permanently",_confirm_sewer_close);_sewer_close_confirm.name="ConfirmSewerClosure";_sewer_close_confirm.hide()
	for control in [_sewer_review,_sewer_confirm,_sewer_close_review,_sewer_close_confirm]:control.custom_minimum_size.y=48

	_notice_button=_button(col,"Read public notice board",_read_notice_board);_notice_button.name="ReadPublicNoticeBoard";_notice_button.custom_minimum_size.y=48;_notice_button.hide()
	_notice_info=_info(col,24);_notice_info.name="PublicNoticeReport";_notice_info.hide()
	_livestock_breeding_box=VBoxContainer.new();col.add_child(_livestock_breeding_box);_livestock_breeding_box.hide()
	_livestock_supply_button=_button(_livestock_breeding_box,"Check upcoming animal supplies",_inspect_livestock_supplies)
	_livestock_supply_button.name="LivestockSupplyCheck";_livestock_supply_button.custom_minimum_size.y=48
	_livestock_supply_info=Label.new();_livestock_supply_info.name="LivestockSupplyReport";_livestock_supply_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_livestock_breeding_box.add_child(_livestock_supply_info);_livestock_supply_info.hide()
	_heading(_livestock_breeding_box,"Herd breeding")
	var breed_help:=Label.new();breed_help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;breed_help.text="New conception target (0 = pause). Existing pregnancies continue if healthy and space is available. The target does not cull animals, forbid capture, or change physical capacity.";_livestock_breeding_box.add_child(breed_help)
	_livestock_target=SpinBox.new();_livestock_target.name="LivestockBreedingTarget";_livestock_target.min_value=0;_livestock_target.max_value=0;_livestock_target.step=1;_livestock_target.custom_minimum_size.y=48;_livestock_target.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_livestock_breeding_box.add_child(_livestock_target)
	_livestock_apply=_button(_livestock_breeding_box,"Apply breeding target",func():
		if not _guard_binding() or _livestock_apply.disabled or _livestock_draft_instance!=_current_instance:return
		_send({"action":"set_livestock_breeding_target","instance_id":_current_instance,"target":int(_livestock_target.value)}))
	_livestock_apply.name="LivestockApplyBreedingTarget";_livestock_apply.custom_minimum_size.y=48
	_heading(_livestock_breeding_box,"Keeper & supply priority")
	var priority_help:=Label.new();priority_help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;priority_help.text="High pens get first access to the next day's available workers, feed and water. Equal priorities rotate; high priority may leave other pens short. Does not change already paid supplies.";_livestock_breeding_box.add_child(priority_help)
	_livestock_priority=OptionButton.new();_livestock_priority.name="LivestockSupplyPriority";_livestock_priority.custom_minimum_size.y=48;_livestock_breeding_box.add_child(_livestock_priority)
	for label in ["Low","Normal","High"]:_livestock_priority.add_item(label)
	_livestock_apply_priority=_button(_livestock_breeding_box,"Apply supply priority",func():
		if not _guard_binding() or _livestock_apply_priority.disabled or _livestock_draft_instance!=_current_instance:return
		_send({"action":"set_livestock_supply_priority","instance_id":_current_instance,"priority":_livestock_priority.selected}))
	_livestock_apply_priority.name="LivestockApplySupplyPriority";_livestock_apply_priority.custom_minimum_size.y=48
	_heading(_livestock_breeding_box,"Welfare-first rations")
	var triage_help:=Label.new();triage_help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;triage_help.text="Prioritize weaker, thirsty, hungry, young and expectant animals within this pen. This reallocates scarce existing rations; it is not medicine or guaranteed recovery.";_livestock_breeding_box.add_child(triage_help)
	_livestock_triage=_button(_livestock_breeding_box,"Enable welfare-first",func():
		if not _guard_binding() or _livestock_triage.disabled or _livestock_draft_instance!=_current_instance:return
		_send({"action":"set_livestock_welfare_triage","instance_id":_current_instance,"enabled":not _livestock_triage_enabled}))
	_livestock_triage.name="LivestockWelfareTriage";_livestock_triage.custom_minimum_size.y=48
	_heading(_livestock_breeding_box,"Preserve staple crops")
	var staples_help:=Label.new();staples_help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;staples_help.text="Plant-eating animals use local grazing, duckweed and azolla feed only. Save grains and carrots for the settlement. No change for meat-dependent diets. Poor fodder supply can leave animals hungry.";_livestock_breeding_box.add_child(staples_help)
	_livestock_staples=_button(_livestock_breeding_box,"Protect staple crops",func():
		if not _guard_binding() or _livestock_staples.disabled or _livestock_draft_instance!=_current_instance:return
		_send({"action":"set_livestock_protect_staples","instance_id":_current_instance,"enabled":not _livestock_staples_enabled}))
	_livestock_staples.name="LivestockProtectStaples";_livestock_staples.custom_minimum_size.y=48
	_livestock_collection_box=VBoxContainer.new();_livestock_breeding_box.add_child(_livestock_collection_box);_livestock_collection_box.hide()
	_heading(_livestock_collection_box,"Product collection limits")
	var collection_help:=Label.new();collection_help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;collection_help.text="Set a free settlement-stock limit per product. 0 pauses this pen's collection. Keepers still feed and care for animals; no existing goods, breeding, or animals are removed. Other sources may raise stock above a pen's limit.";_livestock_collection_box.add_child(collection_help)
	_livestock_collection_picker=OptionButton.new();_livestock_collection_picker.name="LivestockCollectionProduct";_livestock_collection_picker.fit_to_longest_item=false;_livestock_collection_picker.custom_minimum_size.y=48;_livestock_collection_box.add_child(_livestock_collection_picker)
	_livestock_collection_picker.item_selected.connect(func(_i):_update_livestock_collection_draft())
	_livestock_collection_info=Label.new();_livestock_collection_info.name="LivestockCollectionStatus";_livestock_collection_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_livestock_collection_box.add_child(_livestock_collection_info)
	_livestock_collection_spin=SpinBox.new();_livestock_collection_spin.name="LivestockCollectionLimit";_livestock_collection_spin.min_value=0;_livestock_collection_spin.max_value=Managed.COLLECTION_UNLIMITED-1;_livestock_collection_spin.step=1;_livestock_collection_spin.custom_minimum_size.y=48;_livestock_collection_box.add_child(_livestock_collection_spin)
	_livestock_collection_apply=_button(_livestock_collection_box,"Apply stock limit",func():_apply_livestock_collection_limit(false));_livestock_collection_apply.name="LivestockApplyCollectionLimit";_livestock_collection_apply.custom_minimum_size.y=48
	_livestock_collection_reset=_button(_livestock_collection_box,"Remove stock limit",func():_apply_livestock_collection_limit(true));_livestock_collection_reset.name="LivestockResetCollectionLimit";_livestock_collection_reset.custom_minimum_size.y=48
	_livestock_keeper_box=VBoxContainer.new();_livestock_breeding_box.add_child(_livestock_keeper_box);_livestock_keeper_box.hide()
	_heading(_livestock_keeper_box,"Preferred keeper")
	var keeper_help:=Label.new();keeper_help.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;keeper_help.text="Request a named willing idle adult for this pen. Their other jobs, availability and refusal come first. If unavailable, automatic staffing resumes. A willing preferred keeper is reserved for their pen before filling other pens.";_livestock_keeper_box.add_child(keeper_help)
	_livestock_keeper_picker=OptionButton.new();_livestock_keeper_picker.name="LivestockKeeperPicker";_livestock_keeper_picker.custom_minimum_size.y=48;_livestock_keeper_box.add_child(_livestock_keeper_picker)
	_livestock_keeper_apply=_button(_livestock_keeper_box,"Apply keeper preference",func():
		if not _guard_binding() or _livestock_keeper_apply.disabled or _livestock_keeper_pen!=_current_instance:return
		var chosen:int=_livestock_keeper_picker.selected
		if chosen<0 or chosen>=_livestock_keeper_rows.size():return
		_send({"action":"set_livestock_preferred_keeper","instance_id":_current_instance,"keeper_id":str(_livestock_keeper_rows[chosen].id)}))
	_livestock_keeper_apply.name="LivestockKeeperApply";_livestock_keeper_apply.custom_minimum_size.y=48
	_basket_panel=BasketPanel.new();col.add_child(_basket_panel);_basket_panel.configure(_send)
	_haul_button=_button(col,"Open local logistics",func():
		if _guard_binding() and not _current_instance.is_empty() and LocalStorage.haul_endpoint_supported(str(_authority.get_instance(_current_instance).get("definition_id",""))):haul_requested.emit(_current_instance))
	_haul_button.hide()
	_project_progress=ProgressBar.new();_project_progress.min_value=0;_project_progress.max_value=100;_project_progress.show_percentage=true;_project_progress.custom_minimum_size.y=18;col.add_child(_project_progress);_project_progress.hide()
	var workers_row:=HBoxContainer.new();col.add_child(workers_row)
	var wl:=Label.new();wl.text="Work crew";workers_row.add_child(wl)
	_crew=SpinBox.new();_crew.min_value=0;_crew.max_value=16;_crew.step=1;_crew.size_flags_horizontal=Control.SIZE_EXPAND_FILL;workers_row.add_child(_crew)
	_set_crew=_button(workers_row,"Apply",_apply_crew)
	_automatic_work_button=_button(col,"Pause construction",_toggle_automatic_work);_automatic_work_button.name="ToggleAutomaticConstruction";_automatic_work_button.custom_minimum_size.y=48;_automatic_work_button.hide()
	_project_priority_button=_button(col,"Work priority: Normal",func():_cycle_work_priority(_project_priority_ticket));_project_priority_button.name="ProjectWorkPriority";_project_priority_button.hide()
	_material_queue_button=_button(col,"Review material queue",_review_material_queue);_material_queue_button.name="ReviewMaterialQueue";_material_queue_button.custom_minimum_size.y=48;_material_queue_button.hide()
	_material_queue_info=Label.new();_material_queue_info.name="MaterialQueueForecast";_material_queue_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_material_queue_info.size_flags_horizontal=Control.SIZE_EXPAND_FILL;col.add_child(_material_queue_info);_material_queue_info.hide()
	_transfer_box=VBoxContainer.new();col.add_child(_transfer_box);_transfer_box.hide()
	_transfer_info=Label.new();_transfer_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_transfer_box.add_child(_transfer_info)
	_transfer_picker=_option(_transfer_box,_select_transfer_source);_transfer_picker.name="ProjectCrewDonor"
	_transfer_action=_button(_transfer_box,"Move 1 requested worker",_transfer_project_worker);_transfer_action.name="TransferProjectWorker"
	var actions:=HBoxContainer.new();col.add_child(actions)
	_cancel=_button(actions,"Cancel project",_cancel_selected)
	_repair=_button(actions,"Review repair",_repair_selected);_repair.name="MaintenanceRepairReview";_repair.custom_minimum_size.y=48
	_repair_info=Label.new();_repair_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;col.add_child(_repair_info);_repair_info.hide()
	_demolish=_button(col,"Review demolition",_review_demolition);_demolish.hide()
	_demolish_info=Label.new();_demolish_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;col.add_child(_demolish_info);_demolish_info.hide()
	_density_box=VBoxContainer.new();col.add_child(_density_box);_density_box.hide()
	_heading(_density_box,"Housing density")
	_density_review=_button(_density_box,"Review density upgrade",_review_density_redevelopment);_density_review.custom_minimum_size.y=48
	_density_info=Label.new();_density_info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_density_info.text="Pause once the old home is fully repaired. It is removed only after an exact paid review. New beds become available only after construction.";_density_box.add_child(_density_info)
	_appearance_box=VBoxContainer.new();col.add_child(_appearance_box);_appearance_box.hide()
	_heading(_appearance_box,"Housing appearance")
	_appearance_picker=_option(_appearance_box,_choose_housing_appearance)
	var appearance_row:=HBoxContainer.new();_appearance_box.add_child(appearance_row)
	_appearance_preview=TextureRect.new();_appearance_preview.custom_minimum_size=Vector2(76,76);_appearance_preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_appearance_preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;appearance_row.add_child(_appearance_preview)
	var explanation:=Label.new();explanation.text="Same reserved plot and capacity. Appearance only. Condition and spent materials stay unchanged; no refund.";explanation.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;explanation.size_flags_horizontal=Control.SIZE_EXPAND_FILL;appearance_row.add_child(explanation)
	_appearance_button=_button(_appearance_box,"Apply housing appearance",_apply_housing_appearance)
	_water_label=_info(col,52)
	_collect_water=_button(col,"Collect raw rainwater",_collect_selected_water)
	_raw_water_panel=RawWaterPanel.new();col.add_child(_raw_water_panel);_raw_water_panel.configure(_send);_raw_water_panel.hide()
	_portable_panel=VBoxContainer.new();col.add_child(_portable_panel);_portable_panel.hide()
	_portable_label=Label.new();_portable_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_portable_panel.add_child(_portable_label)
	_portable_review=_button(_portable_panel,"Review relocation to camera target",_review_portable_target)
	_portable_confirm=_button(_portable_panel,"Confirm timed relocation",_confirm_portable_target)
	_portable_cancel=_button(_portable_panel,"Cancel before packing",func():
		if _guard_binding() and not _portable_cancel.disabled:_send({"action":"portable_cancel","instance_id":_current_instance}))
	_surface_panel=VBoxContainer.new();col.add_child(_surface_panel);_surface_panel.hide()
	_surface_label=Label.new();_surface_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_surface_panel.add_child(_surface_label)
	_surface_picker=OptionButton.new();_surface_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_surface_panel.add_child(_surface_picker)
	_surface_bind=_button(_surface_panel,"Assign selected finite source",func():
		if not _guard_binding() or _surface_bind.disabled or _surface_choice.is_empty():return
		_send({"action":"surface_bind","instance_id":_current_instance,"source_id":_surface_choice}))
	_surface_clear=_button(_surface_panel,"Stop collection",func():
		if _guard_binding() and not _surface_clear.disabled:_send({"action":"surface_clear","instance_id":_current_instance}))
	_surface_picker.item_selected.connect(func(i):
		if i<0 or i>=_surface_rows.size():return
		_surface_choice=str(_surface_rows[i].id)
		_surface_bind.disabled=not bool(_surface_rows[i].bind_ready))
	_light_label=Label.new();_light_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;col.add_child(_light_label);_light_label.hide()
	_light_toggle=_button(col,"Toggle outdoor light",func():
		if _guard_binding() and not _light_toggle.disabled:
			if _light_solar and not _light_commissioned:_send({"action":"commission_solar_light","instance_id":_current_instance})
			elif _light_oil_extra and not _light_commissioned:_send({"action":"commission_oil_fixture","instance_id":_current_instance})
			else:_send({"action":"set_outdoor_light","instance_id":_current_instance,"enabled":not _light_enabled}))
	_light_toggle.hide()
	_light_retire=_button(col,"Retire solar light (no refund)",func():
		if _guard_binding() and not _light_retire.disabled:_send({"action":"retire_solar_light","instance_id":_current_instance}))
	_light_retire.hide()
	_water_label.hide();_collect_water.hide();_collect_water.disabled=true
	_supply_box=VBoxContainer.new();col.add_child(_supply_box);_supply_box.hide()
	_heading(_supply_box,"Project supplies")
	_supply_summary=_info(_supply_box,24)
	_supply_picker=_option(_supply_box,_choose_supply)
	_supply_detail=_info(_supply_box,48)
	_supply_guide=_button(_supply_box,"Find in World guide",_open_supply)
	col=_tab_pages[2]
	_heading(col,"Production")
	_recipe_picker=_option(col,_select_recipe)
	var rw:=HBoxContainer.new();col.add_child(rw)
	var rwl:=Label.new();rwl.text="Workshop crew";rw.add_child(rwl)
	_recipe_workers=SpinBox.new();_recipe_workers.min_value=1;_recipe_workers.max_value=4;_recipe_workers.step=1;_recipe_workers.value=1;_recipe_workers.size_flags_horizontal=Control.SIZE_EXPAND_FILL;rw.add_child(_recipe_workers)
	_recipe_workers.value_changed.connect(func(_value):_refresh_recipe())
	_recipe_label=_info(col,70)
	_start=_button(col,"Start production",_start_selected)
	_quota_panel=QuotaPanel.new();col.add_child(_quota_panel);_quota_panel.configure(_send)
	_job_picker=_option(col,_select_job)
	_job_detail=_info(col,45)
	_job_crew_row=HBoxContainer.new();col.add_child(_job_crew_row)
	_job_crew_less=_button(_job_crew_row,"− Crew",func():_change_job_crew(-1));_job_crew_less.name="DecreaseActiveRecipeCrew"
	_job_crew_more=_button(_job_crew_row,"+ Crew",func():_change_job_crew(1));_job_crew_more.name="IncreaseActiveRecipeCrew"
	_job_crew_row.hide()
	_recipe_priority_button=_button(col,"Work priority: Normal",func():_cycle_work_priority(_recipe_priority_ticket));_recipe_priority_button.name="RecipeWorkPriority";_recipe_priority_button.hide()
	_cancel_recipe=_button(col,"Cancel selected production",_cancel_job)
	col=_tab_pages[3]
	_heading(col,"Available stocks")
	_stock_search=LineEdit.new();_stock_search.placeholder_text="Search stocked resource";_stock_search.custom_minimum_size=Vector2(0,42);col.add_child(_stock_search);_stock_search.text_changed.connect(func(_text):_refresh_stock())
	_stock_label=_info(col,50)
	_stock_picker=_option(col,_select_stock)
	_stock_reference=_button(col,"View selected stock in guide",_open_stock_reference)
	_stock_reference.disabled=true
	_button(col,"Refresh",refresh)
	_switch_tab(0)

func set_mobile_touch_style(height:float,font:int)->void:
	_review_touch=height;_review_font=font
	# Craft controls use the same physical touch target as other mobile
	# workbench actions, even when the UI canvas is scaled down.
	for control in [_start,_cancel_recipe,_recipe_picker,_recipe_workers,_job_picker]:
		if is_instance_valid(control):
			control.custom_minimum_size.y=maxf(48.0,height)
			control.add_theme_font_size_override("font_size",font)
	if is_instance_valid(_recipe_workers):_recipe_workers.get_line_edit().add_theme_font_size_override("font_size",font)
	for button in [_power_review,_power_review_press,_power_confirm,_power_retire]:
		if is_instance_valid(button):
			button.custom_minimum_size.y=maxf(48.0,height);button.add_theme_font_size_override("font_size",font)
	if is_instance_valid(_power_info):_power_info.add_theme_font_size_override("font_size",font)
	for button in [_project_priority_button,_recipe_priority_button,_material_queue_button,_automatic_work_button]:
		if is_instance_valid(button):
			if button.custom_minimum_size.y!=height:button.custom_minimum_size.y=height
			if button.get_theme_font_size("font_size")!=font:button.add_theme_font_size_override("font_size",font)
	if is_instance_valid(_material_queue_info):_material_queue_info.add_theme_font_size_override("font_size",font)
	if is_instance_valid(_material_queue_button):_material_queue_button.custom_minimum_size.y=maxf(48.0,height)
	if is_instance_valid(_transfer_box):
		for control in [_transfer_picker,_transfer_action]:
			if control.custom_minimum_size.y!=height:control.custom_minimum_size.y=height
			if control.get_theme_font_size("font_size")!=font:control.add_theme_font_size_override("font_size",font)
	if is_instance_valid(_job_crew_row):
		for button in [_job_crew_less,_job_crew_more]:
			if button.custom_minimum_size!=Vector2(height,height):button.custom_minimum_size=Vector2(height,height)
			if button.get_theme_font_size("font_size")!=font:button.add_theme_font_size_override("font_size",font)
	if is_instance_valid(_survey_box):
		_survey_info.add_theme_font_size_override("font_size",font)
		for button in _survey_box.get_child(1).get_children():button.custom_minimum_size.y=height
	if is_instance_valid(_review_card):_review_card.set_mobile_touch_style(height,font)
	if is_instance_valid(_station_overview):_station_overview.set_mobile_style(height,font)
	if is_instance_valid(_review_toggle):
		for button in [_review_toggle,_review_close]:
			if button.custom_minimum_size!=Vector2(height,height):button.custom_minimum_size=Vector2(height,height)
			if button.get_theme_font_size("font_size")!=font:button.add_theme_font_size_override("font_size",font)
	if is_instance_valid(_appearance_picker):
		for control in [_appearance_picker,_appearance_button]:
			control.custom_minimum_size.y=maxf(height,48.0)
			control.add_theme_font_size_override("font_size",font)
	if is_instance_valid(_density_review):
		_density_review.custom_minimum_size.y=maxf(height,48.0)
		_density_review.add_theme_font_size_override("font_size",font)
	for control in [_maintenance_open,_maintenance_filter,_maintenance_refresh,_maintenance_picker,_maintenance_select,_repair]:
		if is_instance_valid(control):
			control.custom_minimum_size.y=maxf(height,48.0);control.add_theme_font_size_override("font_size",font)
	if _livestock_target!=null:
		_livestock_target.custom_minimum_size.y=maxf(height,48.0)
		_livestock_target.get_line_edit().add_theme_font_size_override("font_size",font)
		_livestock_apply.custom_minimum_size.y=maxf(height,48.0)
		_livestock_apply.add_theme_font_size_override("font_size",font)
	if _livestock_priority!=null:
		for control in [_livestock_priority,_livestock_apply_priority,_livestock_triage,_livestock_staples,_livestock_keeper_picker,_livestock_keeper_apply,_livestock_supply_button]:
			control.custom_minimum_size.y=maxf(height,48.0)
			control.add_theme_font_size_override("font_size",font)
	if _livestock_collection_picker!=null:
		for control in [_livestock_collection_picker,_livestock_collection_apply,_livestock_collection_reset]:
			control.custom_minimum_size.y=maxf(height,48.0)
			control.add_theme_font_size_override("font_size",font)
		_livestock_collection_spin.custom_minimum_size.y=maxf(height,48.0)
		_livestock_collection_spin.get_line_edit().add_theme_font_size_override("font_size",font)
	if _basket_panel!=null:_basket_panel.set_mobile_touch_style(height,font)
	if _raw_water_panel!=null:_raw_water_panel.set_mobile_touch_style(height,font)
	if _portable_panel!=null:
		for control in [_portable_review,_portable_confirm,_portable_cancel]:control.custom_minimum_size.y=height;control.add_theme_font_size_override("font_size",font)
	if _surface_panel!=null:
		for control in [_surface_picker,_surface_bind,_surface_clear]:control.custom_minimum_size.y=height;control.add_theme_font_size_override("font_size",font)
	if _light_toggle!=null:_light_toggle.custom_minimum_size.y=height;_light_toggle.add_theme_font_size_override("font_size",font)
	if _light_retire!=null:_light_retire.custom_minimum_size.y=height;_light_retire.add_theme_font_size_override("font_size",font)
	if _haul_button!=null:_haul_button.custom_minimum_size.y=height;_haul_button.add_theme_font_size_override("font_size",font)
	if _power_review!=null:
		for control in [_power_review,_power_review_press,_power_confirm,_power_retire]:
			control.custom_minimum_size.y=maxf(height,48.0);control.add_theme_font_size_override("font_size",font)
	if _sewer_review!=null:
		for control in [_sewer_review,_sewer_confirm,_sewer_close_review,_sewer_close_confirm]:
			control.custom_minimum_size.y=maxf(height,48.0);control.add_theme_font_size_override("font_size",font)

	if _route_strip_panel!=null:_route_strip_panel.set_mobile_touch_style(height,font)

func bind_density_redevelopment(provider:Callable)->void:
	_density_quote_provider=provider;_clear_density_review()
	if _binding_current() and not _current_instance.is_empty():_refresh_density_review(_authority.get_instance(_current_instance))

func _clear_power()->void:
	_power_site="";_power_ticket={}
	if is_instance_valid(_power_box):_power_box.hide()
func _refresh_power(row:Dictionary)->void:
	if not is_instance_valid(_power_box):return
	if row.get("definition_id")!=CommissionedPower.HUB or not _authority.has_method("power_status") or not _authority.tile_placement_enabled():
		_clear_power();return
	var id:=str(row.id)
	if id!=_power_site:
		_power_ticket={};_power_site=id
	var status:Dictionary=_authority.power_status(id)
	if status.is_empty():_clear_power();return
	_power_box.show()
	_power_review.visible=not bool(status.get("installed",false))
	_power_review.disabled=_authority.pending_work() or not _authority.is_operational(id)
	_power_review_press.visible=_power_review.visible;_power_review_press.disabled=_power_review.disabled
	_power_confirm.visible=not _power_ticket.is_empty() and _power_review.visible
	_power_confirm.disabled=not bool(_power_ticket.get("ok",false)) or int(_power_ticket.get("day",-1))!=_authority.current_day()
	_power_retire.visible=bool(status.get("active",false))
	_power_retire.disabled=bool(status.get("job_pending",false)) or bool(status.get("repair_pending",false)) or _authority.pending_work()
	if bool(status.get("installed",false)):
		_power_ticket={}
		var last:Dictionary=status.get("record",{})
		_power_info.text="%s · Reserve %d/%d · %d dispatch records remaining.
%s"%["Retired" if status.retired else "Commissioned; history full" if status.exhausted else "Commissioned; maintenance in progress" if bool(status.get("repair_pending",false)) else "Commissioned",status.reserve,CommissionedPower.RESERVE_CAP,status.remaining_history_days,status.scope]
		var target:Dictionary=_authority.get_instance(str(status.route.load))
		_power_info.text+="\nConnected load: "+str(_authority.definition(str(target.get("definition_id",""))).get("name","Powered facility"))
		if not last.is_empty():_power_info.text+="
Day %d · generated %d · delivered %d · loss %d · curtailed %d"%[last.day,last.generation,last.delivered,int(last.feeder_loss)+int(last.wire_loss),last.curtailed]
		if status.active:_power_info.text+="
Endpoint repairs keep the feeder and interrupt its actual service. Permanent retirement discards charge and retains paid history. Finish paid repairs and cancel any running powered job first."
	elif not _power_ticket.is_empty():
		_power_info.text=_power_quote_text(_power_ticket)
	else:
		_power_info.text="Complete the researched solar house and choose a nearby electric sawmill or plywood press. Only one lifetime feeder can be installed. Review its owned equipment bill first."
func _power_quote_text(q:Dictionary)->String:
	var message:=str(q.get("reason","Feeder unavailable."))
	if q.has("requirements"):
		var target:Dictionary=_authority.get_instance(str(q.load))
		var name:String=str(_authority.definition(str(target.get("definition_id",""))).get("name","Powered facility"))
		message+="
Solar generation house → Transformer → "+name+"
Required: "+_resources(q.requirements,true)+"
Missing: "+_resources(q.missing)
	return message
func _review_power()->void:_review_power_type(CommissionedPower.LOAD)
func _review_power_press()->void:_review_power_type(CommissionedPower.PANEL_PRESS)
func _review_power_type(type:String)->void:
	var button:=_power_review_press if type==CommissionedPower.PANEL_PRESS else _power_review
	if not _guard_binding() or not button.visible or button.disabled or _power_site!=_current_instance:return
	var c:=_ctx()
	_power_ticket=_authority.power_quote(_power_site,_authority.current_day(),c.get("techs",[]),str(c.get("era","Stone Age")),type)
	_power_info.text=_power_quote_text(_power_ticket)
	_power_confirm.visible=_power_ticket.has("requirements")
	_power_confirm.disabled=not bool(_power_ticket.get("ok",false))
func _confirm_power()->void:
	if not _guard_binding() or _power_confirm.disabled or _power_site!=_current_instance or not bool(_power_ticket.get("ok",false)):return
	var q:=_power_ticket.duplicate(true);_power_ticket={}
	_send({"action":"commission_power","source":q.source,"hub":q.hub,"load":q.load,"day":q.day,"token":q.token})
func _retire_power()->void:
	if not _guard_binding() or _power_retire.disabled or _power_site!=_current_instance:return
	_send({"action":"retire_power","hub":_power_site,"day":_authority.current_day()})
# This service remains on the actual building inspector, independent of
# district planning and Direct Build. Status is cheap; route terrain is
# surveyed only after the explicit Review action.
func _clear_sewer()->void:
	_sewer_site="";_sewer_ticket={};_sewer_close_day=-1
	if is_instance_valid(_sewer_box):_sewer_box.hide()
func _sewer_quote_text(q:Dictionary)->String:
	var msg:=str(q.get("reason","Route unavailable."))
	if q.has("pipe_units"):
		msg+="\nBathhouse → Sewer lift → Wastewater yard · %.0f m\nCeramic pipes: %d required · %d available · %d missing."%[q.distance_m,q.pipe_units,q.available,q.missing]
	return msg
func _refresh_sewer(row:Dictionary)->void:
	if not is_instance_valid(_sewer_box):return
	if not _authority.has_method("wastewater_status"):_clear_sewer();return
	var id:=str(row.get("id",""))
	var status:Dictionary=_authority.wastewater_status(id)
	if status.is_empty():_clear_sewer();return
	if id!=_sewer_site:_clear_sewer();_sewer_site=id
	_sewer_box.show()
	var current:int=_authority.current_day()
	if int(_sewer_ticket.get("day",-1))!=current:_sewer_ticket={}
	if _sewer_close_day!=current:_sewer_close_day=-1
	_sewer_review.visible=not status.installed and status.is_lift
	_sewer_review.disabled=_authority.pending_work() or not _authority.structurally_ready(id)
	_sewer_confirm.visible=_sewer_review.visible and not _sewer_ticket.is_empty()
	_sewer_confirm.disabled=not bool(_sewer_ticket.get("ok",false))
	_sewer_close_review.visible=bool(status.can_close)
	_sewer_close_confirm.visible=_sewer_close_review.visible and _sewer_close_day==current
	_sewer_close_confirm.disabled=not bool(status.can_close)
	if not status.installed:
		_sewer_info.text=_sewer_quote_text(_sewer_ticket) if not _sewer_ticket.is_empty() else "Complete the three researched sanitation sites. Review and install one paid local route at the sewer lift."
		return
	_sewer_ticket={}
	if not status.linked:
		_sewer_info.text="The settlement's one lifetime pipe route belongs to other facilities."
		return
	var b:Dictionary=status.buffers;var capacity:Dictionary=status.capacities
	_sewer_info.text="%s · Lift %d/%d · Raw %d/%d · Treated %d/%d"%[status.state,b.lift,capacity.lift,b.yard,capacity.yard,b.finished,capacity.finished]
	var last:Dictionary=status.last
	if not last.is_empty():
		_sewer_info.text+="\nDay %d · Captured %d · Uncaptured %d · Treated %d · Outflow %d"%[last.day,last.captured,last.uncaptured,last.treated,last.outflow]
	_sewer_info.text+="\nWastewater accounting only; no drinking water or health bonus."
	if status.state=="Draining":_sewer_info.text+="\nIntake closed; remaining wastewater drains when the route is available."
	elif status.state=="Retired":_sewer_info.text+="\nFully drained. Installed pipes are not refunded."
	elif _sewer_close_day==current:_sewer_info.text+="\nClose intake permanently? New inflow stops; retained wastewater must drain first. No pipe refund."
func _review_sewer()->void:
	if not _guard_binding() or not _sewer_review.visible or _sewer_review.disabled or _sewer_site!=_current_instance:return
	var ctx:=_ctx()
	_sewer_ticket=_authority.wastewater_quote(_sewer_site,_authority.current_day(),ctx.get("techs",[]))
	_sewer_info.text=_sewer_quote_text(_sewer_ticket)
	_sewer_confirm.visible=_sewer_ticket.has("token")
	_sewer_confirm.disabled=not bool(_sewer_ticket.get("ok",false))
func _confirm_sewer()->void:
	if not _guard_binding() or not _sewer_confirm.visible or _sewer_confirm.disabled or _sewer_site!=_current_instance or not bool(_sewer_ticket.get("ok",false)):return
	var q:=_sewer_ticket.duplicate(true);_sewer_ticket={}
	_send({"action":"install_sewer_reviewed","source":q.source,"lift":q.lift,"yard":q.yard,"day":q.day,"token":q.token})
func _review_sewer_close()->void:
	if not _guard_binding() or not _sewer_close_review.visible or _sewer_site!=_current_instance:return
	_sewer_close_day=_authority.current_day()
	_refresh_sewer(_authority.get_instance(_sewer_site))
func _confirm_sewer_close()->void:
	if not _guard_binding() or not _sewer_close_confirm.visible or _sewer_close_confirm.disabled or _sewer_site!=_current_instance or _sewer_close_day!=_authority.current_day():return
	var day:=_sewer_close_day;_sewer_close_day=-1
	_send({"action":"close_sewer_intake","lift":_sewer_site,"day":day})

func bind_material_trade(view_provider:Callable,quote_provider:Callable,barter_quote_provider:Callable=Callable())->void:
	_trade_view_provider=view_provider;_trade_quote_provider=quote_provider
	if is_instance_valid(_trade_desk):_trade_desk.configure(view_provider,quote_provider,_send,barter_quote_provider)
	if _binding_current() and not _current_instance.is_empty():_refresh_material_trade(_authority.get_instance(_current_instance))

func _clear_material_trade()->void:
	_trade_view_provider=Callable();_trade_quote_provider=Callable()
	if is_instance_valid(_trade_desk):_trade_desk.configure(Callable(),Callable(),Callable())

func _refresh_material_trade(row:Dictionary)->void:
	if not is_instance_valid(_trade_desk):return
	if not _trade_view_provider.is_valid() or not _trade_quote_provider.is_valid() or not MaterialTrade.supports(str(row.get("definition_id",""))) or not _authority.tile_placement_enabled() or not MaterialTrade.matches(_authority.definition(str(row.definition_id))):
		_trade_desk.clear();return
	_trade_desk.refresh(str(row.id))

var _refuge_provider:Callable
func bind_weather_refuge(provider:Callable)->void:_refuge_provider=provider
func bind_notice_board(provider:Callable)->void:
	_notice_provider=provider
	if _binding_current() and not _current_instance.is_empty():_refresh_notice_controls(_authority.get_instance(_current_instance))

func _clear_notice()->void:
	_notice_identity=[]
	if is_instance_valid(_notice_button):_notice_button.hide();_notice_button.disabled=true
	if is_instance_valid(_notice_info):_notice_info.hide();_notice_info.text=""

func _refresh_notice_controls(row:Dictionary)->void:
	if not is_instance_valid(_notice_button) or not _notice_provider.is_valid() or not _authority.tile_placement_enabled() or not NoticeBoard.matches(_authority.definition(str(row.get("definition_id","")))):
		_clear_notice();return
	var identity:Array=[str(row.id),int(_ctx().get("day",-1))]
	if identity!=_notice_identity or not _authority.is_operational(str(row.id)):
		_notice_identity=identity;_notice_info.hide();_notice_info.text=""
	_notice_button.text="Read public notice board" if str(row.get("definition_id",""))==NoticeBoard.ID else ("Read census" if NoticeBoard.Census.has(str(row.get("definition_id",""))) else ("Read health surveillance" if NoticeBoard.health_has(str(row.get("definition_id",""))) else "Read civic information"))
	_notice_button.show();_notice_button.disabled=not _authority.is_operational(str(row.id)) or _authority.pending_work()

func _read_notice_board()->void:
	if not _guard_binding() or not _notice_provider.is_valid() or _notice_button.disabled or not _notice_button.visible:return
	var result:Variant=_notice_provider.call(_current_instance)
	if not result is Dictionary:result={"ok":false,"reason":"Unavailable notice board."}
	_notice_info.text=NoticeBoard.text(result);_notice_info.show()

func bind_livestock_supply_check(provider:Callable)->void:
	_livestock_supply_provider=provider;_livestock_supply_check={}
	if is_instance_valid(_livestock_supply_info):_livestock_supply_info.hide()
	if _binding_current() and not _current_instance.is_empty():_refresh_instance()

func _supply_policy_key(pen:Dictionary)->String:
	return JSON.stringify([pen.get("animals"),pen.get("protect_staples"),pen.get("welfare_triage"),pen.get("care_target"),pen.get("preferred_keeper")])

func _inspect_livestock_supplies()->void:
	if not _guard_binding() or not _livestock_supply_provider.is_valid() or _livestock_supply_button.disabled:return
	var q:Variant=_livestock_supply_provider.call(_current_instance)
	if not q is Dictionary or not q.get("ok",false):
		_livestock_supply_check={}
		_livestock_supply_info.text=str(q.get("reason","Unavailable supply check.") if q is Dictionary else "Unavailable supply check.");_livestock_supply_info.show();return
	_livestock_supply_check=q
	_livestock_supply_policy=_supply_policy_key(_authority.progress(_current_instance).get("livestock",{}))
	_livestock_supply_info.text="Day %d stock check • %d owned animals. Day %d rations were already prepared. Next preparation uses currently unreserved stock; this check is not a reservation.\nEligible idle keeper candidates (shared): %d / %d needed. If allocated here: %d animals served.\nFood (game units): %d needed • %d current forage + %d stored • %d short\nWater (game units): %d needed • %d stored • %d short\nStock contribution: %s\nOther pens, human rations, new growth, births and jobs may change the next preparation. Check again after changes."%[int(q.day),int(q.animals),int(q.day)+1,int(q.eligible_keepers),int(q.keeper_need),int(q.animals_served),int(q.food_need),int(q.food_from_forage),int(q.food_from_stock),int(q.food_short),int(q.water_need),int(q.water_from_stock),int(q.water_short),_resources(q.inputs)]
	_livestock_supply_info.show()

func _refresh_livestock_supply_check(pen:Dictionary)->void:
	if not is_instance_valid(_livestock_supply_button):return
	_livestock_supply_button.visible=_livestock_supply_provider.is_valid()
	_livestock_supply_button.disabled=not bool(pen.get("policy_editable",false)) or _livestock_apply.disabled
	if _livestock_supply_check.is_empty() or _livestock_supply_check.pen!=_current_instance or int(_livestock_supply_check.day)!=_authority.current_day() or not _production.has_method("economy_revision") or int(_livestock_supply_check.stock_revision)!=_production.economy_revision() or _livestock_supply_policy!=_supply_policy_key(pen) or _livestock_supply_button.disabled:
		_livestock_supply_info.hide();_livestock_supply_check={}

func bind_livestock_keeper_options(provider:Callable)->void:
	_livestock_keeper_provider=provider;_livestock_keeper_pen="";_livestock_keeper_current="";_livestock_collection_pen=""
	if _binding_current() and not _current_instance.is_empty():_refresh_instance()

func bind_route_planner(provider:Callable)->void:
	_route_quote_provider=provider
	if _route_strip_panel!=null:
		_route_strip_panel.bind_provider(provider)
		_refresh_site()

func _ctx()->Dictionary:
	if not _guard_binding() or not _context.is_valid():return {}
	var c=_context.call()
	return c if c is Dictionary else {}

func _fill(picker:OptionButton,rows:Array,selected:String,labeler:Callable,empty_text:String)->int:
	picker.clear()
	var index:=-1
	for i in rows.size():
		picker.add_item(str(labeler.call(rows[i])))
		if str(rows[i].id)==selected:index=i
	if rows.is_empty():
		picker.add_item(empty_text);picker.disabled=true;picker.select(0);return -1
	picker.disabled=false
	if index<0:index=0
	picker.select(index)
	return index

func _update_livestock_collection_draft()->void:
	var index:=_livestock_collection_picker.selected
	if index<0 or index>=_livestock_collection_rows.size():return
	var resource:String=_livestock_collection_rows[index]
	var limit:=int(_livestock_collection_limits.get(resource,Managed.COLLECTION_UNLIMITED))
	if resource!=_livestock_collection_resource or limit!=_livestock_collection_last:
		_livestock_collection_spin.set_value_no_signal(0 if limit==Managed.COLLECTION_UNLIMITED else limit)
		_livestock_collection_resource=resource;_livestock_collection_last=limit
	_livestock_collection_info.text="Free settlement stock: %d · %s"%[int(_production.available(resource)),"No limit" if limit==Managed.COLLECTION_UNLIMITED else "Collection paused" if limit==0 else "Collect up to %d"%limit]
	_livestock_collection_reset.disabled=_livestock_collection_apply.disabled or limit==Managed.COLLECTION_UNLIMITED

func _apply_livestock_collection_limit(reset:bool)->void:
	if not _guard_binding() or _livestock_collection_apply.disabled or _livestock_collection_pen!=_current_instance or _livestock_collection_resource.is_empty():return
	_send({"action":"set_livestock_collection_limit","instance_id":_current_instance,"resource_id":_livestock_collection_resource,"limit":Managed.COLLECTION_UNLIMITED if reset else int(_livestock_collection_spin.value)})

func _refresh_livestock_collection(pen:Dictionary)->void:
	var rows:Array=[]
	for resource in pen.get("collection_resources",[]):
		if not _production.resource(resource).is_empty():rows.append(resource)
	_livestock_collection_box.visible=not rows.is_empty()
	if rows.is_empty():_livestock_collection_pen="";return
	_livestock_collection_limits=pen.get("collection_limits",{})
	if _livestock_collection_pen!=_current_instance or _livestock_collection_rows!=rows:
		var desired:=_livestock_collection_resource if _livestock_collection_pen==_current_instance else ""
		_livestock_collection_pen=_current_instance;_livestock_collection_rows=rows;_livestock_collection_resource="";_livestock_collection_last=-1
		_livestock_collection_picker.clear()
		for resource in rows:_livestock_collection_picker.add_item(str(_production.resource(resource).get("name",resource)))
		_livestock_collection_picker.select(maxi(0,rows.find(desired)))
	_livestock_collection_apply.disabled=_livestock_apply.disabled
	_livestock_collection_picker.disabled=_livestock_apply.disabled
	_livestock_collection_spin.editable=not _livestock_apply.disabled
	_update_livestock_collection_draft()

func _resources(req:Dictionary,include_available:bool=false)->String:
	var labels:PackedStringArray=[]
	var keys:Array=req.keys();keys.sort()
	for k in keys:
		var meta:Dictionary=_production.resource(str(k))
		var label:=PlayerText.clean(str(meta.get("name","Resource")))+" "+str(int(req[k]))
		if include_available:label+=" / "+str(_production.available(k))+" avail."
		labels.append(label)
	return ", ".join(labels) if not labels.is_empty() else "none"

func refresh()->void:
	if not _ready_ui or not _guard_binding():return
	var current:=_ctx()
	var scope:=int(bool(current.get("camp",false)))
	# The verified local owner's catalog is immutable for its binding epoch.
	# Keep one private copy, rebuilt on binding/camp transition. External
	# duck-typed owners retain their historical fresh-snapshot behavior.
	var local_catalog:bool=_binding_revision>=0 and _authority.has_method("matches_view_production")
	if _definitions_scope!=scope or not local_catalog:
		if not local_catalog:_playability_cache.clear();_playable_count=0
		_all_defs=_authority.definitions();_definitions_scope=scope
		if scope==1:
			for def in _all_defs:
				def.era=preload("res://game/scripts/settler_camp.gd").required(def,_authority.ERA_ORDER)
	_refresh_definitions(false)
	_instances=_authority.building_choice_rows() if _authority.has_method("building_choice_rows") else _authority.list_instances()
	var instance_counts:Dictionary={}
	var ii:=_fill(_instance_picker,_instances,_current_instance,func(b):
		var building_name:=str(b.name if b.has("name") else _authority.definition(str(b.definition_id)).name)
		instance_counts[building_name]=int(instance_counts.get(building_name,0))+1
		return "%s · %d"%[building_name,instance_counts[building_name]],"No placed buildings")
	_current_instance=str(_instances[ii].id) if ii>=0 else ""
	_refresh_site()
	_refresh_instance()
	if _active_tab==1:_refresh_supplies()
	_refresh_recipe_list()
	_refresh_jobs()
	_refresh_stock()
	var workforce:Dictionary=_authority.workforce_snapshot()
	_message.text="Day %s • Crew %s/%s\n%s"%[_authority.current_day(),workforce.used,workforce.capacity,_last_message]
	_message.add_theme_color_override("font_color",(UITheme.CITY_GOOD if _last_ok else UITheme.CITY_WARN) if _city_style else (UITheme.SUCCESS if _last_ok else UITheme.WARNING))
	_place.disabled=_place.disabled or _current_def.is_empty() or _authority.pending_work() or not current.has("lat") or not current.has("lon")
	_sync_review_card()

# The construction catalog cannot change within a bound owner revision.
# Cache presentation-only evidence; rebuilding it on every HUD refresh or
# every search keystroke would add unnecessary allocations on Android.
func _plan_evidence(d:Dictionary)->Dictionary:
	var id:=str(d.id)
	if not _playability_cache.has(id):
		_playability_cache[id]=Playability.building(d,_production.catalog,_authority)
		if _playability_cache[id].status==Playability.PLAYABLE:_playable_count+=1
	return _playability_cache[id]

func _refresh_definitions(changed:bool)->void:
	if not _guard_binding():return
	var query:=_building_search.text.strip_edges().to_lower()
	var role:=str(_role_picker.get_selected_metadata())
	var access:=_ctx()
	_defs=[]
	for d in _all_defs:
		if bool(access.get("research_enabled",false)) and _plan_evidence(d).status==Playability.REFERENCE:continue
		if bool(access.get("research_enabled",false)) and str(d.id)!=_explicit_preview_id:
			var age:String=preload("res://game/scripts/settler_camp.gd").required(d,_authority.ERA_ORDER,true)
			if _authority.ERA_ORDER.find(str(access.get("era","Stone Age")))<_authority.ERA_ORDER.find(age) or access.get("research_gates",{}).has(d.id):continue
			var entitled:=true
			for tech in d.techs:
				if tech not in access.get("techs",[]):entitled=false;break
			if not entitled:continue
		var keywords:=(str(d.name)+" "+str(d.era)+" "+str(d.id)).to_lower()
		if (role.is_empty() or str(d.get("role",""))==role or (role=="storage" and StorageCatalog.aux_has(str(d.id))) or (role=="civic" and (PracticalSchool.alias_matches(d,_authority) or ResearchSupport.matches(d,_authority))) or (role=="farm" and (FieldAliases.supported(d,_authority) or OrchardModules.supported(d,_authority))) or (role=="livestock" and Plots.PenAliases.supported(d,_authority)) or (role=="processing" and (Tailor.matches(d) or ManualWorkshops.matches(d)) and _authority.tile_placement_enabled()) or (role=="water" and TimberTank.timber_supported(_authority,d)) or (role=="shelter" and _authority.has_method("tile_placement_enabled") and _authority.tile_placement_enabled() and ExtraHousing.aux_matches(d))) and (query.is_empty() or keywords.contains(query)):_defs.append(d)
	_results_label.text="%d of %d blueprints"%[_defs.size(),_all_defs.size()]
	if bool(access.get("research_enabled",false)):
		_results_label.text="%d of %d playable plans"%[_defs.size(),_playable_count]
	var old:=_current_def
	var di:=_fill(_def_picker,_defs,_current_def,func(d):return str(d.name)+" • "+str(d.era),"No matching blueprints")
	_current_def=str(_defs[di].id) if di>=0 else ""
	_refresh_material_choices()
	if changed:
		if old!=_current_def:_reset_plot();_preview_cancelled=false;_forget_review()
		_refresh_site()

func _refresh_supplies()->void:
	_supply_box.visible=_authority.has_method("project_supply_report")
	if not _supply_box.visible:return
	var report:Dictionary=_authority.project_supply_report()
	_supply_rows=report.rows
	var show_rows:=not _supply_rows.is_empty()
	_supply_picker.visible=show_rows;_supply_detail.visible=show_rows;_supply_guide.visible=show_rows
	_supply_guide.disabled=true
	if not report.ready:
		_supply_summary.text="Updating after the current work cycle…"
		return
	if report.projects==0:
		_supply_box.hide();_supply_id=""
		return
	var urgent:=0
	for row in _supply_rows:
		if row.missing_now>0:urgent+=1
	_supply_summary.text="%d active projects • %d materials short now • %d short overall" % [report.projects,urgent,_supply_rows.size()]
	if not show_rows:
		_supply_summary.text="All remaining stages and repairs covered at current stock levels."
		_supply_id=""
		return
	var selected:=_fill(_supply_picker,_supply_rows,_supply_id,func(row):
		var title:=str(_production.resource(row.id).get("name",row.id))
		return title+" • "+("%d short now"%row.missing_now if row.missing_now>0 else "%d needed later"%row.missing_total),"")
	_choose_supply(selected)

func _choose_supply(index:int)->void:
	if not _guard_binding() or index<0 or index>=_supply_rows.size():return
	var row:Dictionary=_supply_rows[index]
	_supply_id=row.id
	var meta:Dictionary=_production.resource(row.id)
	_supply_detail.text="%d available • %d needed now • %d to finish\nGather or make %d more in total."%[row.available,row.current,row.total,row.missing_total]
	for key in ["source","acquisition"]:
		if not str(meta.get(key,"")).is_empty():_supply_detail.text+="\n"+str(meta[key])
	_supply_guide.disabled=meta.is_empty()

func _open_supply()->void:
	if not _guard_binding() or _active_tab!=1 or _supply_id.is_empty():return
	var wanted:=_supply_id
	_refresh_supplies()
	if wanted==_supply_id and not _supply_guide.disabled:supply_reference_requested.emit(wanted)

func _refresh_stock()->void:
	if not _guard_binding():return
	var stock:Variant=_production_view.stock_snapshot(_stock_search.text,ProductionViewSource.MAX_STOCK)
	_stock_rows=[]
	if not ProductionViewSource.valid_stock(stock):
		_stock_label.text="Stock view unavailable";_fill(_stock_picker,[],"",func(_r):return "","No available stock");_selected_stock_id="";_stock_reference.disabled=true;return
	_stock_rows=stock.rows
	var shown:PackedStringArray=[]
	for row in _stock_rows:
		shown.append(str(row.name)+" "+str(int(row.units)))
	var extra:="\n+"+str(int(stock.matches)-shown.size())+" additional matching types" if int(stock.matches)>shown.size() else ""
	_stock_label.text=(", ".join(shown) if not shown.is_empty() else "none")+extra
	var i:=_fill(_stock_picker,_stock_rows,_selected_stock_id,func(row):return str(row.name)+" • "+str(int(row.units)),"No available stock")
	_select_stock(i)

func _select_stock(i:int)->void:
	if not _guard_binding():return
	_selected_stock_id=str(_stock_rows[i].id) if i>=0 and i<_stock_rows.size() else ""
	_stock_reference.disabled=_selected_stock_id.is_empty() or _production.resource(_selected_stock_id).is_empty()

func select_stock(id:String)->bool:
	if not _guard_binding():return false
	for i in _stock_rows.size():
		if _stock_rows[i].id==id:_stock_picker.select(i);_select_stock(i);return true
	return false

func _open_stock_reference()->void:
	if not _guard_binding():return
	if not _stock_reference.disabled and not _selected_stock_id.is_empty():stock_reference_requested.emit(_selected_stock_id)

## A review is valid only for the exact source context and material/site result
## shown to the player. Cache diagnostics are deliberately excluded; the owner
## still repeats authoritative validation for every command.
func _reset_plot()->void:
	_plot_anchor=[];_plot_geo=[];_plot_width=Plots.minimum(_current_def);_plot_depth=Plots.minimum(_current_def);_plot_dragging=false;_plot_pre_drag.clear()
func _restore_plot_draft()->void:
	if _plot_pre_drag.is_empty() or str(_plot_pre_drag.definition_id)!=_current_def:
		_reset_plot();return
	_plot_anchor=_plot_pre_drag.anchor.duplicate();_plot_geo=_plot_pre_drag.geo.duplicate()
	_plot_width=int(_plot_pre_drag.width);_plot_depth=int(_plot_pre_drag.depth)
	_orientation_deg=int(_plot_pre_drag.orientation)
	for i in _orientation_picker.item_count:
		if _orientation_picker.get_item_id(i)==_orientation_deg:_orientation_picker.select(i);break
	_plot_pre_drag.clear()

func _plot_drag_brief()->String:
	var min_side:=Plots.minimum(_current_def);var max_side:=Plots.maximum(_current_def)
	var suffix:=" max edge" if _plot_width==max_side or _plot_depth==max_side else " min edge" if _plot_width==min_side or _plot_depth==min_side else " tiles"
	return "%d×%d%s"%[_plot_width,_plot_depth,suffix]
func plot_drag_enabled()->bool:
	return _binding_current() and is_visible_in_tree() and _active_tab==0 and not _preview_cancelled and survey.is_empty() and Plots.is_plot(_current_def) and _authority.tile_placement_enabled()
func begin_plot_drag(point:Array)->bool:
	if _plot_dragging or not plot_drag_enabled() or point.size()!=2:return false
	_plot_pre_drag={"definition_id":_current_def,"anchor":_plot_anchor.duplicate(),"geo":_plot_geo.duplicate(),"width":_plot_width,"depth":_plot_depth,"orientation":_orientation_deg}
	_plot_anchor=point.duplicate();_plot_dragging=true;_forget_review()
	_place.disabled=true;_sync_review_card()
	if update_plot_drag(point):return true
	_restore_plot_draft();_plot_dragging=false;_forget_review();_refresh_site()
	return false
func update_plot_drag(point:Array)->bool:
	if not _plot_dragging or not plot_drag_enabled():return false
	var row:Dictionary=_authority.tile_drag(_plot_anchor,point,_current_def)
	if row.is_empty():
		_plot_geo=[];site_preview_changed.emit({});return false
	_plot_geo=[row.lat,row.lon];_plot_width=row.width;_plot_depth=row.depth
	_orientation_deg=0;_orientation_picker.select(0)
	_site_label.text="Drag size: %s · %d–%d per side. Release to assess; no materials spent."%[_plot_drag_brief(),Plots.minimum(_current_def),Plots.maximum(_current_def)]
	if _review_mode:
		var ctx:=_ctx()
		var priced:Dictionary=_authority.placement_definition(_current_def,row.width,row.depth)
		var upgraded:Dictionary=_authority.upgraded_placement_definition(_current_def,row.width,row.depth,ctx.get("techs",[]))
		var total:Dictionary={}
		for stage in upgraded.get("stages",[]):
			for id in stage.materials:total[id]=int(total.get(id,0))+int(stage.materials[id])
		var bill:=Bill.lines(total,_production,ctx.get("origincoin",{}),priced)
		_review_card.show_receipt({"bill":"\n".join(bill),"total_materials":total,"name":priced.get("name","Livestock plot"),"definition_id":_current_def,"status":"Waiting","summary":_site_label.text,"compact_summary":_plot_drag_brief(),"full_detail":PlayerText.clean(_site_label.text),"plan":false,"rotate":false,"preview":false})
	site_preview_changed.emit({"definition_id":_current_def,"lat":row.lat,"lon":row.lon,"width_m":float(row.width),"depth_m":float(row.depth),"orientation_deg":0,"status":"pending","dragging":true,"tile_grid":true,"plot_width":row.width,"plot_depth":row.depth})
	return true
func finish_plot_drag(point:Array,cancelled:bool=false)->void:
	if not _plot_dragging:return
	if cancelled or not update_plot_drag(point):_restore_plot_draft()
	else:_plot_pre_drag.clear()
	# Never reinstate a prior conditional consent or stale quote. Re-assess
	# the restored draft against the current owner and calendar.
	_plot_dragging=false;_forget_review();_refresh_site()
func _site_context()->Dictionary:
	var c:=_ctx()
	if _authority.has_method("tile_placement_enabled") and _authority.tile_placement_enabled() and c.has("lat") and c.has("lon") and not _current_def.is_empty():
		var raw_lat:float=c.lat;var raw_lon:float=c.lon
		if Plots.is_plot(_current_def) and _plot_geo.size()==2:c.lat=_plot_geo[0];c.lon=_plot_geo[1]
		c["actor_lat"]=raw_lat;c["actor_lon"]=raw_lon
		var tile:Dictionary=_authority.snap_tile_site(_current_def,float(c.lat),float(c.lon),_orientation_deg,_plot_width if Plots.is_plot(_current_def) else 0,_plot_depth if Plots.is_plot(_current_def) else 0)
		if not tile.is_empty():c.lat=tile.lat;c.lon=tile.lon
		if Plots.is_plot(_current_def):c["plot_width"]=_plot_width;c["plot_depth"]=_plot_depth
	if not Footpath.is_route(_current_def) or not c.has("lat") or not c.has("lon") or not _authority.has_method("snap_path_site"):return c
	# The camera remains the trusted actor location for natural gathering.
	# A snap changes only the proposed path site, never the actor's coordinates.
	var result:=c.duplicate(true)
	result["actor_lat"]=c.get("actor_lat",c.lat);result["actor_lon"]=c.get("actor_lon",c.lon);result["path_snapped"]=false
	if _path_snap.button_pressed and (c.lat is int or c.lat is float) and (c.lon is int or c.lon is float):
		var cache_key:=[float(c.lat),float(c.lon),_orientation_deg,_current_def,int(_authority.path_layout_revision())]
		if cache_key!=_snap_cache_key:
			_snap_cache=_authority.snap_path_site(float(c.lat),float(c.lon),_orientation_deg,_current_def);_snap_cache_key=cache_key
		var snap:Dictionary=_snap_cache
		if snap.get("snapped",false):
			result.lat=snap.lat;result.lon=snap.lon
			if _authority.has_method("tile_placement_enabled") and _authority.tile_placement_enabled():
				var snapped:Dictionary=_authority.snap_tile_site(_current_def,float(result.lat),float(result.lon),_orientation_deg)
				if not snapped.is_empty():result.lat=snapped.lat;result.lon=snapped.lon
			result["path_snapped"]=true;result["snap_source_id"]=str(snap.source_id);result["snap_distance_m"]=float(snap.distance_m)
	return result

## Only supported existing blueprint definitions expose an alternative.
## Choosing it is presentation state; the authoritative owner validates it
## again and stores the immutable material plan when placing.
func _refresh_material_choices()->void:
	if _material_definition==_current_def:return
	_material_definition=_current_def
	_current_material_plan=MaterialPlans.STANDARD;_material_rows=[]
	_material_picker.clear()
	if not _current_def.is_empty() and _authority.has_method("construction_material_options"):
		_material_rows=_authority.construction_material_options(_current_def)
	for row in _material_rows:
		_material_picker.add_item(str(row.name))
		_material_picker.set_item_metadata(_material_picker.item_count-1,str(row.id))
	if not _material_rows.is_empty():_material_picker.select(0)
	_material_picker.disabled=_material_rows.size()<2
	_material_row.visible=_material_rows.size()>1

func _select_material_plan(index:int)->void:
	if not _guard_binding() or index<0 or index>=_material_rows.size():return
	var next:String=str(_material_rows[index].id)
	if next==_current_material_plan:return
	_current_material_plan=next;_preview_cancelled=false;_forget_review();_refresh_site()

func _assess_material_choice(key:Dictionary)->Dictionary:
	if Plots.is_plot(_current_def):return _authority.assess(_current_def,key.lat,key.lon,key.day,key.techs,key.era,_orientation_deg,MaterialPlans.STANDARD,_plot_width,_plot_depth)
	if _current_material_plan!=MaterialPlans.STANDARD:
		if not _authority.has_method("construction_material_options"):return {"ok":false,"result":"prohibited","reason":"unsupported material choice","blockers":["unavailable material plan"]}
		return _authority.assess(_current_def,key.lat,key.lon,key.day,key.techs,key.era,_orientation_deg,_current_material_plan)
	return _authority.assess(_current_def,key.lat,key.lon,key.day,key.techs,key.era,_orientation_deg)

func _review_key(c:Dictionary)->Dictionary:
	if not c.has("lat") or not c.has("lon") or not (c.lat is float or c.lat is int) or not (c.lon is float or c.lon is int):return {}
	var lat:=float(c.lat);var lon:=float(c.lon)
	if not is_finite(lat) or not is_finite(lon):return {}
	var technology:Variant=c.get("techs",[])
	if not technology is Array or technology.size()>256:return {}
	for t in technology:
		if not t is String:return {}
	var day:Variant=c.get("day",_authority.current_day())
	if not (day is int or day is float) or not is_finite(float(day)) or float(int(day))!=float(day) or int(day)<0:return {}
	if not c.get("era","Stone Age") is String:return {}
	var techs:Array=technology.duplicate();techs.sort()
	return {"definition_id":_current_def,"lat":lat,"lon":lon,"day":int(day),"techs":techs,"era":str(c.get("era","Stone Age")),"orientation_deg":_orientation_deg,"material_plan":_current_material_plan,"clock_busy":bool(_authority.pending_work()),"actor_lat":c.get("actor_lat",lat),"actor_lon":c.get("actor_lon",lon),"path_snapped":bool(c.get("path_snapped",false)),"snap_source_id":str(c.get("snap_source_id","")),"plot_width":int(c.get("plot_width",0)),"plot_depth":int(c.get("plot_depth",0)),"origincoin":c.get("origincoin",{}).duplicate(true),"clearance_pending":int(c.get("clearance_pending",0)),"clearance_notice":str(c.get("clearance_notice",""))}

func _assessment_key(a:Dictionary)->Dictionary:
	var v:Dictionary=a.get("vegetation",{})
	var sources:Array=[]
	for row in v.get("obstructions",[]):
		if row is Dictionary:
			sources.append({"id":str(row.get("id","")),"can_attempt":bool(row.get("can_attempt_fell",false)),"reason":str(row.get("reason",""))})
	return {"ok":bool(a.get("ok",false)),"reason":str(a.get("reason","")),"result":str(a.get("result","")),"blockers":a.get("blockers",[]).duplicate(),"cautions":a.get("cautions",[]).duplicate(),"slope":a.get("slope_degrees"),"height":a.get("height_m"),"soil":a.get("soil"),"landform":a.get("landform"),"submerged":a.get("submerged"),"site_survey":a.get("site_survey",{}).duplicate(true),"width":a.get("site_width_m"),"depth":a.get("site_depth_m"),"shortage":a.get("material_shortage",{}).duplicate(),"material_plan":str(a.get("material_plan",MaterialPlans.STANDARD)),"stage_materials":a.get("stage_materials",{}).duplicate(),"construction_efficiency":a.get("construction_efficiency",{}).duplicate(),"vegetation_status":str(v.get("status","")),"vegetation_reason":str(v.get("reason","")),"vegetation_count":int(v.get("obstruction_count",0)),"sources":sources,"crew_available":int(_authority.workforce_snapshot().available),"path_adjacency":a.get("path_adjacency",[]).duplicate(),"path_maintained_adjacency":a.get("path_maintained_adjacency",[]).duplicate()}

func _forget_review()->void:
	_review_context={};_review_assessment={};_review_materials={};_selected_clearance="";_site_poll_elapsed=0.0
	if is_instance_valid(_condition):_condition.set_pressed_no_signal(false)

func _preview_visibility_changed()->void:
	_stop_survey()
	if not visible and is_instance_valid(_station_overview):_station_overview.clear()
	if not _ready_ui:return
	_forget_review()
	if not is_visible_in_tree():
		_clear_housing_appearance()
		_clear_density_review()
		_clear_maintenance_ui()
		_set_review_mode(false)
		if _route_strip_panel!=null:_route_strip_panel.clear(false);_route_strip_panel.hide()
		_site_boundary_wait=false;_place.disabled=true;_clearance_button.disabled=true;site_preview_changed.emit({})
	else:
		_preview_cancelled=false
		if _active_tab==0 and _binding_current():_refresh_site()
		elif _active_tab==1 and _binding_current():
			_refresh_housing_appearance()
			_refresh_density_review(_authority.get_instance(_current_instance))

func _toggle_site_preview()->void:
	if not _guard_binding():return
	_preview_cancelled=not _preview_cancelled
	_forget_review()
	_refresh_site()

func start_survey(row:Dictionary)->void:
	if not _guard_binding() or not Art.SURVEY_MESH.has(row.id):return
	_switch_tab(0)
	_forget_review();_place.disabled=true
	survey=row;_survey_angle=0;_content.hide();_survey_box.show()
	_update_survey()

func _stop_survey()->void:
	if survey.is_empty():return
	survey={};_survey_box.hide();_content.show()
	site_preview_changed.emit({})

func _update_survey()->void:
	if survey.is_empty() or not _guard_binding():return
	var c:=_ctx()
	if not c.has("lat") or not c.has("lon"):
		site_preview_changed.emit({});_survey_info.text="Waiting for site";return
	var radius:=int(Art.RANGES[survey.id])
	var homes:int=_authority.homes_in_radius(c.lat,c.lon,radius)
	_survey_info.text="%s · Survey only\n%d m radius · %d operational homes\nTap or drag to compare sites. No service or construction."%[survey.name,radius,homes]
	var swap:=_survey_angle in [90,270]
	site_preview_changed.emit({"definition_id":survey.id,"lat":float(c.lat),"lon":float(c.lon),
		"width_m":survey.site_depth_m if swap else survey.site_width_m,
		"depth_m":survey.site_width_m if swap else survey.site_depth_m,
		"orientation_deg":_survey_angle,"status":"pending"})

func _process(delta:float)->void:
	if _plot_dragging:return
	if not survey.is_empty():
		_survey_timer+=delta
		if _survey_timer>=.18:
			_survey_timer=0.0;_update_survey()
		return
	if is_visible_in_tree() and _active_tab==1 and _binding_current() and (_basket_panel.visible or (_raw_water_panel!=null and _raw_water_panel.visible)):
		_basket_poll_elapsed+=delta
		if _basket_poll_elapsed>=0.5:
			_basket_poll_elapsed=0.0
			var c:=_ctx()
			var key:Array=[c.get("lat"),c.get("lon"),c.get("day"),c.get("quota_boundary")]
			if key!=_basket_poll_key:
				if _raw_water_panel!=null and _raw_water_panel.visible:_refresh_instance()
				else:_refresh_cache()
	if _route_strip_panel!=null and _route_strip_panel.active:return
	if not is_visible_in_tree() or _active_tab!=0 or _preview_cancelled or _current_def.is_empty() or not _ready_ui or not _guard_binding():return
	_site_poll_elapsed+=delta
	if _site_poll_elapsed<SITE_POLL_SECONDS:return
	_site_poll_elapsed=0.0
	# Context is read only; no geometry calculation or asynchronous site enquiry
	# is launched when the camera/site and clock state have not changed.
	var changed:=_review_key(_site_context())!=_review_context
	if not changed:
		# Bounded to the selected definition's material IDs, not all inventory.
		for id in _review_materials:
			if int(_production.available(id))!=int(_review_materials[id]):changed=true;break
	if changed:_refresh_site()

func _review_changed()->void:
	_forget_review()
	_last_ok=false
	_last_message="Site or conditions changed. Review the current outline and cautions before confirming."
	refresh()

func _review_matches(c:Dictionary)->bool:
	if _preview_cancelled or _active_tab!=0 or not is_visible_in_tree() or _current_def.is_empty() or _review_context.is_empty():return false
	var k:=_review_key(c)
	if k!=_review_context or k.is_empty() or bool(k.clock_busy):return false
	var a:Dictionary=_assess_material_choice(k)
	return _assessment_key(a)==_review_assessment

func waiting_for_site_boundary()->bool:
	return visible and _site_boundary_wait

func refresh_pending_site()->void:
	if waiting_for_site_boundary():_refresh_site()

func _refresh_site()->void:
	if not survey.is_empty():
		_update_survey();return
	_review_total={};_review_hours=0;_review_plan_name=""
	_refresh_site_impl()
	_sync_review_card()

func _refresh_site_impl()->void:
	if not _guard_binding():return
	_site_boundary_wait=false
	if is_instance_valid(_plot_reset):_plot_reset.visible=Plots.is_plot(_current_def) and not _preview_cancelled
	if _plot_dragging:return
	_preview_action.disabled=false
	_preview_action.text="Resume preview" if _preview_cancelled else "Cancel preview"
	_clearance_rows=[]
	_path_snap.visible=Footpath.is_route(_current_def) and not _preview_cancelled and _active_tab==0 and is_visible_in_tree()
	if _route_strip_panel!=null:
		_route_strip_panel.select_definition(_current_def,_orientation_deg,not _preview_cancelled and _active_tab==0 and is_visible_in_tree())
		if _route_strip_panel.active:
			_forget_review();_place.disabled=true;_condition.disabled=true
			_clearance_rows=[];_clearance_picker.hide();_clearance_detail.hide();_clearance_button.hide();_worker_clearance_button.hide();_clearance_button.disabled=true
			_site_label.text="Connected route preview active. Endpoints are fixed after review; cancel to resume a single blueprint."
			_preview_action.disabled=true
			return
	_clearance_picker.hide()
	_clearance_detail.hide()
	_clearance_button.hide();_worker_clearance_button.hide()
	_clearance_button.disabled=true
	_refresh_material_choices()
	_material_row.visible=_material_rows.size()>1 and not _preview_cancelled and _active_tab==0 and is_visible_in_tree()
	if _active_tab!=0 or not is_visible_in_tree() or _preview_cancelled:
		_forget_review();_place.disabled=true;_condition.disabled=true
		if _preview_cancelled:_site_label.text="Preview cancelled. No project or stock was changed. Resume to assess the current site."
		site_preview_changed.emit({});return
	if _current_def.is_empty():
		_forget_review();_site_label.text="No building selected.";_place.disabled=true;_condition.disabled=true;site_preview_changed.emit({});return
	var d:Dictionary=_authority.placement_definition(_current_def,_plot_width,_plot_depth) if Plots.is_plot(_current_def) else _authority.definition(_current_def);var ctx:=_site_context()
	var plan:Dictionary={}
	var stages:Array=d.stages
	if _current_material_plan!=MaterialPlans.STANDARD:
		plan=_authority.construction_material_plan(_current_def,_current_material_plan) if _authority.has_method("construction_material_plan") else {}
		if plan.is_empty():
			_forget_review();_site_label.text="Selected material plan is unavailable. Choose another explicit design.";_place.disabled=true;_condition.disabled=true;site_preview_changed.emit({});return
		stages=plan.stages
	var upgrades:Dictionary={}
	if _authority.has_method("upgraded_placement_definition") and _authority.has_method("tile_placement_enabled") and _authority.tile_placement_enabled():
		var upgraded:Dictionary=_authority.upgraded_placement_definition(_current_def,_plot_width if Plots.is_plot(_current_def) else 0,_plot_depth if Plots.is_plot(_current_def) else 0,ctx.get("techs",[]),_current_material_plan)
		if not upgraded.is_empty():stages=upgraded.stages;upgrades=upgraded.get("construction_efficiency",{})
	var total:Dictionary={};var hours:=0
	for st in stages:
		hours+=int(st.labor_hours)
		for k in st.materials:total[k]=int(total.get(k,0))+int(st.materials[k])
	_review_total=total.duplicate();_review_hours=hours;_review_plan_name=str(plan.get("name",""))
	var key:=_review_key(ctx)
	if key.is_empty():
		_forget_review();_site_label.text="Select a valid world location.\nTotal: "+str(hours)+" crew-hours\nMaterials: "+_resources(total,true);_place.disabled=true;_condition.disabled=true;site_preview_changed.emit({});return
	var a:Dictionary=_assess_material_choice(key)
	var assessment:=_assessment_key(a)
	if key!=_review_context or assessment!=_review_assessment:
		_condition.set_pressed_no_signal(false);_selected_clearance=""
	_review_context=key;_review_assessment=assessment;_review_materials={}
	for id in total:_review_materials[id]=int(_production.available(id))
	_condition.disabled=not bool(a.ok) or bool(key.clock_busy) or str(a.get("result",""))!="conditional"
	if _condition.disabled:_condition.set_pressed_no_signal(false)
	# Copy only the current assessed dimensions/location/status. No mutation
	# or authorization enters the render outline.
	var result:=str(a.get("result",""))
	var visual_status:="pending" if a.get("reason")=="site_clearance_unavailable" or bool(key.clock_busy) else result
	if _active_tab!=0 or not visual_status in ["suitable","conditional","prohibited","pending"] or not a.has("site_width_m") or not a.has("site_depth_m"):
		site_preview_changed.emit({})
	else:
		site_preview_changed.emit({"definition_id":_current_def,"lat":float(a.get("lat",ctx.lat)),"lon":float(a.get("lon",ctx.lon)),"width_m":float(a.site_width_m),"depth_m":float(a.site_depth_m),"orientation_deg":_orientation_deg,"status":visual_status,"tile_grid":a.has("tiles"),"plot_width":int(ctx.get("plot_width",0)),"plot_depth":int(ctx.get("plot_depth",0))})
	_range_caption=""
	var thermal:Dictionary=Thermal.spec(_current_def)
	var water_reach:=ManualWater.manual_reach(_current_def)
	var market_range:=Art.market_preview_spec(_current_def)
	var radius:=int(Art.RANGES.get(_current_def,0))
	if str(thermal.get("mode",""))=="dual":
		_range_caption="64 m heat / dry-air cooling · planned only"
	elif not thermal.is_empty():
		_range_caption="%s m %s · planned only"%[str(thermal.radius_m),"heating" if str(thermal.mode)=="heat" else "cooling / shade"]
	elif water_reach>0:
		_range_caption="%.0f m manual raw-water reach · planned only"%water_reach
	elif not market_range.is_empty():
		_range_caption="%.0f m manual market stock access · planned only"%market_range.manual_reach
	elif radius>0 and _authority.has_method("homes_in_radius"):
		var homes:int=_authority.homes_in_radius(key.lat,key.lon,radius)
		_range_caption="%d m planning radius · %d homes"%[radius,homes]
	var blockers:PackedStringArray=[]
	for b in a.get("blockers",[]):blockers.append(str(b))
	var cautions:PackedStringArray=[]
	for b in a.get("cautions",[]):cautions.append(str(b))
	var verdict:="Waiting for world assessment" if visual_status=="pending" else result.capitalize()
	_site_label.text="%s • %s\nSoil: %s • %d° facing\nDay %d"%[verdict,a.get("landform",""),a.get("soil","unknown"),_orientation_deg,key.day]
	var survey_details:String=PlacementReview.survey_detail(a.get("site_survey",{}))
	if not survey_details.is_empty():_site_label.text+="\n"+survey_details
	if PracticalSchool.alias_matches(d,_authority):_site_label.text+="\n"+PracticalSchool.alias_description(str(d.id))
	if ResearchSupport.matches(d,_authority):_site_label.text+="\n"+ResearchSupport.description(str(d.id))
	_site_label.text+="\nTotal work: %s crew-hours\nMaterials (needed / available now): %s\nFirst stage missing: %s"%[hours,_resources(total,true),_resources(a.get("material_shortage",{}))]
	if _authority.has_method("enable_automatic_construction") and bool(_authority.get("automatic_construction")):_site_label.text+="\nAvailable counts above show free stock. First-stage shortages also account for exact goods workers can retrieve from reachable storage."
	if not upgrades.is_empty() and (int(upgrades.get("speed_pct",0))>0 or int(upgrades.get("material_pct",0))>0):
		_site_label.text+="\nResearch: +%d%% build speed, %d%% material saving (actual per-material quantities rounded up)."%[int(upgrades.speed_pct),int(upgrades.material_pct)]
	if a.has("tiles"):
		_site_label.text+="\nFootprint: %d × %d tiles (1 tile = 1 m)."%[int(a.tiles.width),int(a.tiles.depth)]
	if _authority.has_method("tile_placement_enabled") and _authority.tile_placement_enabled():
		if TimberTank.ManualReceivers.supported(_authority,d):_site_label.text+="\nRaw rainwater receiver: %d abstract units. Only paid local transfer and whole-lot withdrawal."%TimberTank.ManualReceivers.capacity(str(d.id))
		if TimberTank.timber_supported(_authority,d):_site_label.text+="\nRaw rainwater receiver: %d abstract units. Only paid local transfer and whole-lot withdrawal."%TimberTank.TIMBER_CAPACITY
		if ExtraHousing.aux_matches(d):_site_label.text+="\nShelter: %d actual resident beds after completed construction. No farm output."%ExtraHousing.AUX_HOUSE_BEDS
		if _current_def=="BLD-000028" and StorageCatalog.aux_matches(d):_site_label.text+="\nPreserved-food custody: %d abstract stock units. No salting or preservation service."%StorageCatalog.aux_capacity(_current_def)
		elif StorageCatalog.aux_has(_current_def) and StorageCatalog.aux_matches(d):_site_label.text+="\nManual owned-stock custody: %d abstract units, %d per lot. "%[StorageCatalog.aux_capacity(_current_def),StorageCatalog.aux_lot(_current_def)]+StorageCatalog.aux_notes(_current_def)
		if Forage.supported(d,_authority):_site_label.text+="\n"+Forage.notes(_current_def)
		if OrchardModules.supported(d,_authority):_site_label.text+="\n"+OrchardModules.notes(_current_def)
		if FieldAliases.supported(d,_authority):_site_label.text+="\n"+FieldAliases.notes(_current_def)
		if Plots.PenAliases.supported(d,_authority):_site_label.text+="\n"+Plots.PenAliases.notes(_current_def)
		if ManualWorkshops.matches(d):_site_label.text+="\n"+ManualWorkshops.notes(_current_def)
		if Tailor.matches(d):_site_label.text+="\n"+Tailor.NOTES
	if Plots.is_plot(_current_def):_site_label.text+="\nHold and drag terrain (%d–%d tiles per side). Size capacity: %d."%[Plots.minimum(_current_def),Plots.maximum(_current_def),int(d.capacity)]
	if not thermal.is_empty():
		_site_label.text+="\n"+_range_caption+" · up to %d people, %s°C relief when eligible and active. Construction does not grant service; daily eligibility and operating requirements apply."%[int(thermal.capacity),str(absf(float(thermal.delta_c)))]
		if not str(thermal.resource).is_empty():_site_label.text+="\nFuel: %d %s per active service day."%[int(thermal.units),str(_production.resource(str(thermal.resource)).get("name",thermal.resource))]
		else:_site_label.text+="\nPassive shade; no fuel or electrical utility."
	elif water_reach>0:
		_site_label.text+="\n"+_range_caption+". A completed operational site, liquid finite stock and communal capacity are required. Not potable water, pipe coverage or automatic delivery."
	elif not market_range.is_empty():
		_site_label.text+="\n"+_range_caption+". Completed operational market and owned lots required. Local cargo up to %.0f m needs a paid carrier; communal ration release requires market within %.0f m of the camp, actual need and an idle worker. Not household service coverage or guaranteed delivery."%[market_range.cargo_reach,market_range.camp_reach]
		var camp:Variant=_authority.get("camp_center")
		var market_world:Variant=_authority.get("_world")
		if camp is Array and camp.size()==2 and market_world!=null:
			var dist:float=market_world.distance_m(float(camp[0]),float(camp[1]),float(a.get("lat",key.lat)),float(a.get("lon",key.lon)))
			if is_finite(dist):
				_site_label.text+="\nCamp distance: %.1f m · %s communal ration reach."%[dist,"Inside" if dist<=float(market_range.camp_reach) else "Outside"]
	elif not _range_caption.is_empty():_site_label.text+="\n"+_range_caption+" within straight-line range. Does not guarantee service."
	if _material_rows.size()>1:
		var chosen_name:String=str(plan.get("name","Original materials"))
		_site_label.text+="\nMaterial plan: "+chosen_name+" (fixed when placed). First stage: "+_resources(stages[0].materials,true)
		if not plan.is_empty():_site_label.text+="\n"+str(plan.detail)
	if Footpath.is_route(_current_def):
		var adjacent:Array=a.get("path_adjacency",[])
		var maintained:Array=a.get("path_maintained_adjacency",[])
		_site_label.text+="\nMaintained road walking speed %.2f×. Touching road/path segments: %d (%d maintained). No cart/traffic simulation."%[Footpath.speed_for(_current_def),adjacent.size(),maintained.size()] if Footpath.Paved.has(_current_def) else "\nNeolithic dirt road. Touching road/path segments: %d (%d maintained). No cart/traffic simulation."%[adjacent.size(),maintained.size()] if _current_def==Footpath.ROAD_ID else "\nPedestrian path only. Touching segments: %d (%d maintained). No cart/traffic simulation."%[adjacent.size(),maintained.size()]
		if bool(ctx.get("path_snapped",false)):_site_label.text+="\nSnapped %.1f m to %s edge."%[float(ctx.get("snap_distance_m",0)),str(ctx.get("snap_source_id",""))]
		elif _path_snap.button_pressed:_site_label.text+="\nMove within %.1f m of a neighboring path edge to snap."%Footpath.SNAP_RADIUS_M
	if bool(key.clock_busy):_site_label.text+="\nWaiting for the current calendar work to finish."
	if bool(a.get("ok",false)):
		_site_label.text+="\nBuild queues the project; materials and labor are required. Initial crew: %d (available now: %d)."%[mini(1,int(assessment.crew_available)),int(assessment.crew_available)]
		if not a.get("material_shortage",{}).is_empty():_site_label.text+=" First-stage work waits for missing stock."
	if not blockers.is_empty():_site_label.text+="\nBlocked: "+PlayerText.clean("; ".join(blockers))
	if not cautions.is_empty():_site_label.text+="\nCaution: "+PlayerText.clean("; ".join(cautions))
	var vegetation:Dictionary=a.get("vegetation",{})
	_site_boundary_wait=a.get("reason")=="site_clearance_unavailable" and vegetation.get("reason")=="Wait for authoritative plant state and game calendar"
	if vegetation.get("status")=="clearance_required":
		_clearance_rows=vegetation.get("obstructions",[])
		if not _clearance_rows.is_empty():
			_site_label.text+="\nUncleared vegetation: %d actual standing sources. Selecting/removing one does not place construction."%int(vegetation.obstruction_count)
			if bool(vegetation.get("truncated",false)):_site_label.text+="\nMore sources remain; reassess after clearing."
			var i:=_fill(_clearance_picker,_clearance_rows,_selected_clearance,func(r):return str(r.name)+" • "+str(roundi(float(r.distance_m)))+" m","No obstruction")
			_clearance_picker.show()
			_clearance_detail.show()
			_clearance_button.show()
			if i>=0:_select_clearance(i)
			if bool(ctx.get("city_v2",false)) and bool(ctx.get("camp",false)) and int(ctx.get("clearance_pending",0))==0:
				_worker_clearance_button.text="Send idle citizens to clear site"
				_worker_clearance_button.disabled=bool(key.clock_busy) or not _clearance_rows.any(func(row):return bool(row.can_attempt_fell))
				_worker_clearance_button.show()
	elif vegetation.get("status")=="clear":
		_site_label.text+="\nVegetation clearance: verified clear."
	if bool(ctx.get("city_v2",false)) and int(ctx.get("clearance_pending",0))>0:
		_worker_clearance_button.text="Cancel pending worker clearance"
		_worker_clearance_button.disabled=bool(key.clock_busy)
		_worker_clearance_button.show()
	if not str(ctx.get("clearance_notice","")).is_empty():_site_label.text+="\n"+str(ctx.clearance_notice)
	_place.text="Build with caution" if str(a.get("result",""))=="conditional" and bool(a.ok) else "Build"
	_place.disabled=not bool(a.ok) or _authority.pending_work()


func _refresh_cache()->void:
	if _basket_panel==null:return
	if _haul_button!=null:_haul_button.hide()
	var c:=_ctx()
	_basket_poll_key=[c.get("lat"),c.get("lon"),c.get("day"),c.get("quota_boundary")]
	if _current_instance.is_empty() or not _authority.has_method("local_cache_view") or not c.has("lat") or not c.has("lon") or not _authority.has_method("get_instance") or not LocalStorage.supports(str(_authority.get_instance(_current_instance).get("definition_id",""))):
		_basket_panel.update_view({});return
	var view:Dictionary=_authority.local_cache_view(_current_instance,float(c.lat),float(c.lon),int(c.get("day",_authority.current_day())))
	if not view.is_empty() and not c.get("quota_boundary",true):
		view["ready"]=false;view["reason"]="Wait for the current workshop day to finish."
	_basket_panel.update_view(view)
	if _haul_button!=null:
		_haul_button.visible=LocalStorage.haul_endpoint_supported(str(view.get("definition_id","")))
		_haul_button.disabled=not bool(view.get("ready",false))

func _clear_housing_appearance()->void:
	_appearance_rows=[];_appearance_selected="";_appearance_preview_id=""
	if is_instance_valid(_appearance_box):
		_appearance_box.hide();_appearance_picker.clear();_appearance_preview.texture=null;_appearance_button.disabled=true

func _refresh_housing_appearance()->void:
	if not is_instance_valid(_appearance_box):return
	if not is_visible_in_tree() or _active_tab!=1 or _current_instance.is_empty() or not _binding_current() or not _authority.has_method("housing_appearance_options"):
		_clear_housing_appearance();return
	var options:Variant=_authority.housing_appearance_options(_current_instance)
	if not options is Array or options.is_empty():
		_clear_housing_appearance();return
	# The owner has already checked exact archetype and plot equivalence; this
	# picker only selects a proposed ID, and never changes the owner itself.
	_appearance_box.show()
	if options!=_appearance_rows:
		_appearance_rows=options
		var i:=_fill(_appearance_picker,_appearance_rows,_appearance_selected,func(r):return r.name,"No eligible appearances")
		if i>=0:_choose_housing_appearance(i)
	else:
		_appearance_button.disabled=_appearance_selected.is_empty() or _authority.pending_work() or _appearance_preview.texture==null
	if _appearance_preview_id!=_appearance_selected and not _appearance_selected.is_empty():_choose_housing_appearance(_appearance_picker.selected)

func _choose_housing_appearance(i:int)->void:
	if i<0 or i>=_appearance_rows.size() or not _binding_current():return
	_appearance_selected=str(_appearance_rows[i].id)
	if _appearance_preview_id!=_appearance_selected:
		_appearance_preview.texture=Art.v1_picture(_appearance_selected)
		_appearance_preview_id=_appearance_selected
	_appearance_button.disabled=_authority.pending_work() or _appearance_preview.texture==null

func _apply_housing_appearance()->void:
	if not _guard_binding() or _active_tab!=1 or not is_visible_in_tree() or _appearance_button.disabled or _appearance_selected.is_empty():return
	var c:=_ctx()
	_send({"action":"redevelop_housing_appearance","instance_id":_current_instance,"target_definition_id":_appearance_selected,"day":int(c.get("day",_authority.current_day())),"techs":c.get("techs",[]),"era":str(c.get("era","Stone Age"))})

func _clear_density_review()->void:
	_density_ticket={}
	if is_instance_valid(_density_box):
		_density_box.hide();_density_review.text="Review density upgrade"
		_density_info.text="Pause once the old home is fully repaired. It is removed only after an exact paid review. New beds become available only after construction."

func _refresh_density_review(b:Dictionary)->void:
	if not is_instance_valid(_density_box):return
	if not _density_quote_provider.is_valid() or _active_tab!=1 or not is_visible_in_tree() or str(_authority.density_redevelopment_target(str(b.get("definition_id","")))).is_empty() or b.get("status")!="complete":
		_clear_density_review();return
	_density_box.show()
	var c:=_ctx()
	_density_review.disabled=_authority.pending_work() or not bool(c.get("quota_boundary",true))
	if not _density_ticket.is_empty() and (str(_density_ticket.source.id)!=_current_instance or int(_density_ticket.day)!=int(c.get("day",-1))):
		_density_ticket={}
		_density_review.text="Review density upgrade"
		_density_info.text="The city day or selected home changed. Review again before confirming."

func _review_density_redevelopment()->void:
	if not _guard_binding() or _active_tab!=1 or not is_visible_in_tree() or _density_review.disabled or not _density_quote_provider.is_valid():return
	if _density_ticket.is_empty():
		var q:Dictionary=_density_quote_provider.call(_current_instance)
		if not q.get("ok",false):
			_density_info.text="Cannot redevelop: "+str(q.get("reason","Review unavailable")).replace("_"," ")
			if q.has("missing"):_density_info.text+="
Missing: "+_resources(q.missing)
			return
		_density_ticket=q
		_density_review.text="Confirm replacement"
		_density_info.text="Permanent removal of %s (%d beds). At least %d other operational beds for %d residents. Recover %d%% of actual original paid materials (rounded down): %s. New %s (%d beds): %s materials, %d crew-hours. No new beds until completed. Full materials currently available after salvage; not reserved until ordinary stages."%[str(_authority.definition(str(q.source.definition_id)).name),int(q.source_capacity),int(q.other_operational_beds),int(q.living),int(q.demolition_quote.refund_pct),_resources(q.demolition_quote.resources),str(_authority.definition(str(q.candidate.definition_id)).name),int(q.target_capacity),_resources(q.materials),int(q.hours)]
		return
	var token:=str(_density_ticket.token);_density_ticket={}
	_density_review.text="Review density upgrade"
	_density_info.text="The review has been submitted. No new beds until ordinary construction finishes."
	_send({"action":"redevelop_housing_density","instance_id":_current_instance,"token":token})
	if not _last_ok and _density_box.visible:_density_info.text="Replacement not accepted. Review again. "+_last_message

func _refresh_livestock_keeper()->void:
	_livestock_keeper_box.hide()
	if not _livestock_keeper_provider.is_valid():return
	var data:Variant=_livestock_keeper_provider.call(_current_instance)
	if not data is Dictionary or data.is_empty():return
	var rows:Array=data.options
	var current:=str(data.preferred)
	var selected:=current
	if _livestock_keeper_pen==_current_instance and _livestock_keeper_current==current and _livestock_keeper_picker.selected>=0 and _livestock_keeper_picker.selected<_livestock_keeper_rows.size():
		selected=str(_livestock_keeper_rows[_livestock_keeper_picker.selected].id)
	if _livestock_keeper_pen!=_current_instance or _livestock_keeper_current!=current or rows!=_livestock_keeper_rows:
		_livestock_keeper_picker.clear();_livestock_keeper_rows=rows
		var index:=0
		for i in rows.size():
			_livestock_keeper_picker.add_item(str(rows[i].name))
			if str(rows[i].id)==selected:index=i
		_livestock_keeper_picker.select(index)
		_livestock_keeper_pen=_current_instance;_livestock_keeper_current=current
	_livestock_keeper_box.show()
	_livestock_keeper_picker.disabled=_livestock_apply.disabled
	_livestock_keeper_apply.disabled=_livestock_apply.disabled
	_work_label.text+="\nPreferred keeper: "+(str(data.preferred_name) if not current.is_empty() else "Automatic")+"\nLast actual workers: "+(", ".join(data.actual) if not data.actual.is_empty() else "None")

func _refresh_instance()->void:
	if not _guard_binding():return
	_project_priority_ticket=_refresh_work_priority_button(_project_priority_button,_current_instance)
	_automatic_work_button.hide();_automatic_work_ticket={}
	if _authority.has_method("automatic_work_quote") and not _current_instance.is_empty():
		var q:Dictionary=_authority.automatic_work_quote(_current_instance)
		if q.get("ok",false):
			_automatic_work_ticket=q
			_automatic_work_button.text="Pause construction" if q.enabled else "Resume construction"
			_automatic_work_button.tooltip_text="Preserve delivered stock and progress; free requested crew positions." if q.enabled else "Rejoin automatic offers to available willing citizens, even if requested slots are full."
			_automatic_work_button.disabled=false;_automatic_work_button.show()
	_refresh_maintenance_backlog_state()
	_refresh_project_transfer()
	_refresh_cache()
	_refresh_housing_appearance()
	_project_progress.hide()
	_water_label.hide();_collect_water.hide();_collect_water.disabled=true
	if _raw_water_panel!=null:_raw_water_panel.hide()
	if _portable_panel!=null:_portable_panel.hide()
	if _surface_panel!=null:_surface_panel.hide()
	if _light_label!=null:_light_label.hide();_light_toggle.hide();_light_retire.hide()
	if _livestock_breeding_box!=null:_livestock_breeding_box.hide()
	if _current_instance.is_empty():
		_refresh_material_queue_review({})
		_clear_notice()
		if is_instance_valid(_trade_desk):_trade_desk.clear()
		_clear_power()
		_clear_sewer()
		_livestock_draft_instance="";_livestock_current_target=-1;_livestock_current_priority=-1;_livestock_keeper_pen="";_livestock_keeper_current="";_livestock_collection_pen=""
		_clear_density_review()
		_clear_repair_review()
		_demolish.hide();_demolish_info.hide();_demolition_ticket={}
		_work_label.text="Select a building to begin.";_set_crew.disabled=true;_cancel.disabled=true;_cancel.hide();_repair.disabled=true;_repair.hide();return
	var b:Dictionary=_authority.get_instance(_current_instance)
	_refresh_material_queue_review(b)
	_refresh_material_trade(b)
	_refresh_power(b)
	_refresh_sewer(b)
	_refresh_notice_controls(b)
	var p:Dictionary=_authority.progress(_current_instance)
	_crew.max_value=_authority.crew_capacity()
	_crew.value=int(b.crew)
	_work_label.text="%s • %s\n%s/%s crew-hours • condition %.1f%%\nCrew: %s | Missing: %s"%[str(b.status).capitalize(),p.stage_name,p.labor_done,p.labor_total,p.condition_percent,b.crew,_resources(p.material_shortage)]
	_work_label.text+="\nOrientation: %d°"%int(b.get("orientation_deg",0))
	if b.get("definition_id")==WeatherRefuge.ID and _refuge_provider.is_valid():
		var refuge:Dictionary=_refuge_provider.call(str(b.id))
		if not refuge.is_empty():_work_label.text+="\nWeather refuge: %d / %d admitted today. Not permanent housing."%[refuge.served,refuge.capacity]
	if not _project_priority_ticket.is_empty():_work_label.text+="\nPriority applies to willing crew and new material requests; reserved materials stay with their project."
	if p.has("construction_upgrade"):
		var upgrade:Dictionary=p.construction_upgrade
		_work_label.text+="\nPlacement upgrades: +%d%% construction speed · %d%% material saving"%[int(upgrade.get("speed_pct",0)),int(upgrade.get("material_pct",0))]
	_refresh_demolition(b)
	_refresh_density_review(b)
	if p.has("material_plan"):
		_work_label.text+="\nMaterial plan: "+str(p.material_plan_name)+" (fixed)"
		if p.has("stage_materials"):_work_label.text+="\nCurrent stage: "+_resources(p.stage_materials)
	if str(b.status) in ["planned","building","complete"] and int(p.labor_total)>0:
		_project_progress.value=clampf(float(p.labor_done)*100.0/float(p.labor_total),0,100)
		_project_progress.show()
		if str(b.status) in ["planned","building"]:
			_work_label.text+="\nRemaining construction: %d crew-hours"%maxi(0,int(p.labor_total)-int(p.labor_done))
			if bool(p.get("automatic_waiting",false)):_work_label.text+=" • waiting for idle citizens (automatic)."
			elif int(b.crew)==0:_work_label.text+=" • paused; resume or assign crew."
	if p.has("livestock") and not p.livestock.is_empty():
		var pen:Dictionary=p.livestock
		_work_label.text+="\nLivestock: %d / %d • keepers %d\nFinite grass: %d / %d • food %d/%d • water %d/%d"%[pen.animals,pen.capacity,pen.keepers,pen.forage,pen.forage_capacity,pen.food,pen.food_need,pen.water,pen.water_need]
		if pen.animals==0:_work_label.text+="\nEmpty pen. Search the wilderness for compatible animals."
		else:
			_work_label.text+="\nAnimals: "+_resources(pen.species)+"\nLast collected goods: "+_resources(pen.outputs)
			_work_label.text+="\nAdults/elders %d • young %d • pregnant/incubating %d\nWelfare: hungry %d • thirsty %d • low health %d"%[int(pen.get("adults",0)),int(pen.get("juveniles",0)),int(pen.get("pregnancies",0)),int(pen.get("hungry",0)),int(pen.get("thirsty",0)),int(pen.get("weak",0))]
			var mix:Dictionary=pen.get("adult_sex_mix",{})
			if not mix.is_empty():
				var census:=PackedStringArray()
				var kinds:Array=mix.keys()
				kinds.sort()
				for kind in kinds:
					var pair:Dictionary=mix[kind]
					census.append("%s %d/%d%s"%[str(kind).capitalize(),pair.male,pair.female," (missing adult)" if pair.male==0 or pair.female==0 else ""])
				_work_label.text+="\nAdult males/females: "+" • ".join(census)
			_work_label.text+="\nLast prepared day %d • remaining food %d • remaining water %d"%[int(pen.day),int(pen.get("food_left",0)),int(pen.get("water_left",0))]
		if bool(pen.get("policy_editable",false)):
			var target:=int(pen.breeding_target)
			var priority:=int(pen.get("supply_priority",1))
			if _livestock_draft_instance!=_current_instance or _livestock_current_priority!=priority:
				_livestock_priority.select(priority);_livestock_current_priority=priority
			_work_label.text+="\nKeeper & supplies: "+["Low","Normal","High"][priority]
			_work_label.text+="\nNew breeding: "+("paused" if target==0 else "target %d%s"%[target," (reached)" if bool(pen.breeding_target_reached) else ""])
			_livestock_breeding_box.show()
			_livestock_target.max_value=int(pen.capacity)
			# Preserve the draft while live stock refreshes; replace only on
			# owner/selection change or authoritative policy change.
			if _livestock_draft_instance!=_current_instance or _livestock_current_target!=target:
				_livestock_target.set_value_no_signal(target)
				_livestock_draft_instance=_current_instance;_livestock_current_target=target
			_livestock_apply.disabled=_authority.pending_work() or not bool(_ctx().get("quota_boundary",true))
			_livestock_target.editable=not _livestock_apply.disabled
			_livestock_priority.disabled=_livestock_apply.disabled
			_livestock_apply_priority.disabled=_livestock_apply.disabled
			_livestock_triage_enabled=bool(pen.get("welfare_triage",false))
			_livestock_triage.text="Disable welfare-first" if _livestock_triage_enabled else "Enable welfare-first"
			_livestock_triage.disabled=_livestock_apply.disabled
			_work_label.text+="\nWelfare-first: "+("enabled" if _livestock_triage_enabled else "disabled")
			_livestock_staples_enabled=bool(pen.get("protect_staples",false))
			_livestock_staples.text="Allow staple feed" if _livestock_staples_enabled else "Protect staple crops"
			_livestock_staples.disabled=_livestock_apply.disabled
			_work_label.text+="\nStaple protection: "+("enabled" if _livestock_staples_enabled else "disabled")+"\nLast paid supplies: "+_resources(pen.get("last_supply",{}))
			_refresh_livestock_collection(pen)
			_refresh_livestock_keeper()
			_refresh_livestock_supply_check(pen)
		else:_livestock_draft_instance="";_livestock_current_target=-1;_livestock_current_priority=-1;_livestock_keeper_pen="";_livestock_keeper_current="";_livestock_collection_pen=""
		if not str(pen.get("blocked","")).is_empty():_work_label.text+="\n"+str(pen.blocked)
	else:_livestock_draft_instance="";_livestock_current_target=-1;_livestock_current_priority=-1;_livestock_keeper_pen="";_livestock_keeper_current="";_livestock_collection_pen=""
	if p.has("path_connectivity"):
		var connection:Dictionary=p.path_connectivity
		if not connection.is_empty():
			_work_label.text+="\nTouching path segments: %d • maintained neighbors: %d\nMaintained connected component: %d segments"%[connection.adjacent.size(),connection.maintained_neighbors.size(),int(connection.operational_component_size)]
	if not str(p.blocker).is_empty():_work_label.text+="\nBlocked: "+PlayerText.clean(str(p.blocker))
	_set_crew.disabled=b.status not in ["planned","building","repairing"] or _authority.pending_work()
	_cancel.visible=b.status in ["planned","building"];_cancel.disabled=not _cancel.visible or _authority.pending_work()
	_repair.visible=b.status=="complete";_refresh_repair_control(b)
	if _portable_panel!=null and _authority.has_method("portable_view"):
		var portable:Dictionary=_authority.portable_view(_current_instance)
		if not portable.is_empty():_refresh_portable_panel(portable,b)
	if _authority.has_method("local_snack_market_view"):
		var retail_context:=_ctx()
		var retail:Dictionary=_authority.local_snack_market_view(_current_instance,int(retail_context.get("day",_authority.current_day())))
		if not retail.is_empty():
			_work_label.text+="\n\nOptional prepared-food retail · %d paid purchases today, %d OriginCoin returned to treasury."%[int(retail.sales),int(retail.coin)]
			if not bool(retail_context.get("origincoin",{}).get("active",false)):_work_label.text+="\nRequires researched OriginCoin."
			if not bool(retail.operational) or not bool(retail.settled):_work_label.text+="\nComplete the site and local day."
			_work_label.text+="\nOwned stock (essential rations protected):"
			for product in retail.products:_work_label.text+="\n%s · %d owned · %d OriginCoin each"%[str(product.resource),int(product.owned),int(product.price)]
	if _surface_panel!=null and _authority.has_method("local_surface_view"):
		var ctx:=_ctx()
		if ctx.has("lat") and ctx.has("lon"):
			var surface:Dictionary=_authority.local_surface_view(_current_instance,float(ctx.lat),float(ctx.lon),int(ctx.get("day",_authority.current_day())),str(ctx.get("era","Stone Age")))
			if not surface.is_empty():_refresh_surface_panel(surface)
	if _authority.has_method("local_light_view"):
		var c:=_ctx()
		if c.has("lat") and c.has("lon"):
			var lamp:Dictionary=_authority.local_light_view(_current_instance,float(c.lat),float(c.lon),int(c.get("day",_authority.current_day())))
			if not lamp.is_empty():
				_light_enabled=bool(lamp.enabled);_light_solar=bool(lamp.get("solar",false));_light_oil_extra=bool(lamp.get("oil_extra",false));_light_commissioned=bool(lamp.get("commissioned",false))
				if _light_solar:
					var retired:bool=lamp.get("retired",false)
					_light_label.text="Off-grid solar · "+("Retired (no hardware refund)" if retired else ("Charge reserve %d / 1 · Generation %d · %s"%[lamp.charge,lamp.generation,"Funded night" if lamp.funded else "Dark tonight"] if _light_commissioned else "Commission with one solar cell, battery cell, LED emitter and insulated cable. Missing: "+str(lamp.missing)))
					_light_toggle.text=("Disable lamp" if _light_enabled else "Enable lamp") if _light_commissioned else "Commission solar light"
					_light_toggle.disabled=not bool(lamp.ready) or retired or (not _light_commissioned and (not lamp.missing.is_empty() or not lamp.operational));_light_toggle.show()
					_light_retire.visible=_light_commissioned and not retired;_light_retire.disabled=not bool(lamp.ready)
					_light_label.show()
				elif _light_oil_extra and not _light_commissioned:
					_light_label.text=("Install stationary fat-burning fixture · requires Neolithic outdoor fire lighting research." if lamp.get("fat_fixture",false) else "Install stationary oil fixture · requires Bronze outdoor oil lighting research.")+" Parts: "+str(lamp.install_bill)+" · Missing: "+str(lamp.missing)
					_light_label.show();_light_toggle.text="Install fat fixture" if lamp.get("fat_fixture",false) else "Install oil fixture";_light_toggle.disabled=not bool(lamp.ready) or not lamp.operational or not lamp.missing.is_empty() or "research."+str(lamp.install_method) not in c.get("techs",[]);_light_toggle.show()
				else:
					_light_enabled=bool(lamp.enabled);_light_label.text="Night lighting · "+("Enabled" if lamp.enabled else "Disabled")+" · "+("Fuel paid" if lamp.funded else "Not funded today")+"\nOne owned "+str(lamp.fuel).replace("_"," ")+" per funded night."
					_light_label.show();_light_toggle.text="Disable lamp" if _light_enabled else "Enable lamp";_light_toggle.disabled=not bool(lamp.ready);_light_toggle.show()
	if _authority.has_method("local_water_view"):
		var c:=_ctx()
		if c.has("lat") and c.has("lon"):
			var utility:Dictionary=_authority.local_water_view(_current_instance,float(c.lat),float(c.lon),int(c.get("day",_authority.current_day())))
			if utility.get("kind")=="rain_basin":
				_water_label.show();_collect_water.show()
				_water_label.text="Rainwater catchment • %d / %d raw stock units\nCaptured %d • Accessible now %d\nRaw rainwater is not potable."%[utility.remaining,utility.capacity,utility.captured,utility.available]
				if not utility.ready:_water_label.text+="\n"+str(utility.reason)
				_collect_water.text="Collect %d raw rainwater units"%int(utility.collect_units) if utility.ready else "Collect raw rainwater"
				_collect_water.disabled=not bool(utility.ready)
			elif utility.get("kind")=="raw_water_tank" or utility.get("summary",{}).get("kind")=="raw_water_tank":
				if _raw_water_panel!=null:_raw_water_panel.update_selection(c,_current_instance,utility);_raw_water_panel.show()
			elif utility.get("kind")=="felt_station":
				_water_label.show()
				_water_label.text="Local raw-water buffer %d / %d • In transit %d\nSpent %d • %d units per accepted felt job"%[utility.remaining,utility.capacity,utility.in_transit,utility.spent,utility.required_per_felt]


func _portable_key()->Array:
	var c:=_ctx()
	if not c.has("lat") or not c.has("lon") or _authority==null:return []
	return [_current_instance,float(c.lat),float(c.lon),int(c.get("day",_authority.current_day())),int(_authority.view_binding_revision())]

func _review_portable_target()->void:
	if not _guard_binding() or _current_instance.is_empty() or not _authority.has_method("portable_quote"):return
	var c:=_ctx();var key:=_portable_key()
	if key.is_empty():return
	var building:Dictionary=_authority.get_instance(_current_instance)
	_portable_quote=_authority.portable_quote(_current_instance,float(c.lat),float(c.lon),int(c.get("day",_authority.current_day())),c.get("techs",[]),str(c.get("era","Stone Age")),int(building.get("orientation_deg",0)))
	_portable_quote_key=key
	_refresh_instance()

func _confirm_portable_target()->void:
	if not _guard_binding() or _portable_confirm.disabled or _portable_key()!=_portable_quote_key or not _portable_quote.get("ok",false):return
	var conditional:bool=_portable_quote.get("assessment",{}).get("result","")=="conditional"
	_portable_quote={};_portable_quote_key=[]
	_send({"action":"portable_relocate","instance_id":_current_instance,"accept_conditional":conditional})

func _refresh_portable_panel(view:Dictionary,building:Dictionary)->void:
	_portable_panel.show()
	var active:bool=bool(view.active)
	_portable_review.visible=not active;_portable_confirm.visible=not active;_portable_cancel.visible=active
	if active:
		_portable_quote={};_portable_quote_key=[]
		var phases=["Packing","Travel","Erection","Complete"]
		_portable_label.text="%s • progress %s / %s • %.1f m local move. Shelter capacity is unavailable during relocation. No new materials or inhabitants are created."%[phases[clampi(int(view.phase),0,3)],str(view.done),str(view.required),float(view.distance_m)]
		_portable_cancel.disabled=not bool(view.can_cancel) or _authority.pending_work()
		_set_crew.disabled=_authority.pending_work();_crew.max_value=1
		_repair.disabled=true
		return
	_crew.max_value=_authority.crew_capacity()
	_portable_review.disabled=building.status!="complete" or _authority.pending_work()
	_portable_confirm.disabled=true
	_portable_label.text="Move the camera to a nearby safe destination (within 96 m) and review. Packing, travel and erection take actual builder shifts. Once packing begins, pause or resume instead of cancel."
	if _portable_quote_key==_portable_key() and not _portable_quote.is_empty():
		if not bool(_portable_quote.get("ok",false)):_portable_label.text+="\nDestination blocked: "+str(_portable_quote.get("reason","Unverified site"))
		else:
			var a:Dictionary=_portable_quote.get("assessment",{})
			var req:Array=_portable_quote.get("work_requirements",[])
			if req.size()!=3:return
			_portable_label.text+="\nVerified target: %d packing crew-hours, %.1f m local transport, %d erection crew-hours. Original paid materials and identity remain."%[int(req[0]),float(req[1])/1000.0,int(req[2])]
			if a.get("result","")=="conditional":_portable_label.text+="\nConditional: "+"; ".join(a.get("cautions",[]));_portable_confirm.text="Accept cautions and relocate"
			else:_portable_confirm.text="Confirm timed relocation"
			_portable_confirm.disabled=_authority.pending_work()

func _refresh_surface_panel(view:Dictionary)->void:
	_surface_panel.show()
	var selected:Dictionary=view.get("selected",{})
	var details:="Finite surface collection • up to %d willing workers, %d units per shift. No ore excavation."%[int(view.worker_limit),int(view.units_per_worker)]
	if view.get("kind")=="wilderness_collection":details="Finite wilderness collection • up to %d willing workers, %d units per shift. Seed caches are collected whole once; no guaranteed discovery."%[int(view.worker_limit),int(view.units_per_worker)]
	if not selected.is_empty():details+="\nAssigned: %s · %d units remain · %d currently available"%[str(selected.resource),int(selected.stock),int(selected.available)]
	if not view.get("reason","").is_empty():details+="\n"+str(view.reason)
	_surface_label.text=details
	# Only the bounded authoritative local search results. Rebuild the menu
	# when its data changes, not during every render refresh.
	var signature:=JSON.stringify([view.id,view.candidates], "", true, true)
	if signature!=_surface_signature:
		_surface_signature=signature
		_surface_rows=view.candidates.duplicate(true)
		var index:=_fill(_surface_picker,_surface_rows,_surface_choice,func(r):return "%s · %d stock · %dm%s"%[str(r.resource),int(r.stock),roundi(float(r.distance_m)),"" if bool(r.bind_ready) else " (Unavailable)"],"No nearby eligible sources")
		_surface_choice=str(_surface_rows[index].id) if index>=0 else ""
	var chosen:Dictionary={}
	for row in _surface_rows:
		if row.id==_surface_choice:chosen=row;break
	_surface_bind.disabled=not bool(view.ready) or not bool(chosen.get("bind_ready",false))
	_surface_clear.disabled=not bool(view.ready) or view.binding.is_empty()

func _refresh_recipe_list()->void:
	if not _guard_binding():return
	_recipes=[]
	if not _current_instance.is_empty():
		var b:Dictionary=_authority.get_instance(_current_instance)
		_recipes=Industry.recipes(str(b.definition_id),_production)
	var i:=_fill(_recipe_picker,_recipes,_current_recipe,func(r):return str(r.name)+" • "+str(r.era),"No recipes for this building")
	_current_recipe=str(_recipes[i].id) if i>=0 else ""
	_refresh_recipe()

func _refresh_recipe()->void:
	if not _guard_binding():return
	_start.disabled=true
	if _current_recipe.is_empty():
		_recipe_label.text="Select a building with a matching recipe. Construction must finish first."
		_quota_panel.hide();_refresh_station_overview({});return
	var r:Dictionary=_production.recipe(_current_recipe)
	_recipe_workers.max_value=int(r.max_workers)
	var c:=_ctx()
	var q:Dictionary=_authority.recipe_quote(_current_instance,_current_recipe,c.get("techs",[]),str(c.get("era","Stone Age")),int(_recipe_workers.value))
	var reasons:PackedStringArray=[]
	for reason in q.get("reasons",[]):reasons.append(str(reason))
	_recipe_label.text="Inputs: "+_resources(r.inputs,true)+"\nOutputs: "+_resources(r.outputs)+"\nMinimum "+str(r.min_hours)+" h • "+str(r.labor_hours)+" crew-hours"
	if q.has("process_storage"):
		_recipe_label.text+="\nProcess inputs • "+_resources(q.process_supplies,true)
		_recipe_label.text+="\nSealed waste • %d vessels used, %d reserved, %d free"%[q.process_storage.sealed,q.process_storage.held,q.process_storage.free]
	if q.has("power_service"):_recipe_label.text+="\n"+str(q.power_service)
	if q.get("water_service",{}).get("ok",false):_recipe_label.text+="\nLocal non-potable service: %d / %d units before operation"%[q.water_service.available_water,q.water_service.required_water]
	if not bool(q.ready):_recipe_label.text+="\nBlocked: "+"; ".join(reasons)+"\nMissing: "+_resources(q.get("missing",{}))
	_start.disabled=not bool(q.ready)
	_quota_panel.update_selection(c,_current_instance,r,_production,_authority.is_operational(_current_instance),int(_recipe_workers.value))
	_refresh_station_overview(r)

func _refresh_jobs()->void:
	if not _guard_binding():return
	_jobs=[]
	var jobs:Variant=_production_view.jobs_snapshot(ProductionViewSource.MAX_JOBS)
	if ProductionViewSource.valid_jobs(jobs):_jobs=jobs.rows
	# A queue link can identify an older active job beyond the recent-history
	# page. Keep that validated exact selection without increasing the cap.
	if not _current_job.is_empty() and not _jobs.any(func(j):return j.id==_current_job):
		var exact:Variant=_production_view.job_snapshot(_current_job)
		if ProductionViewSource.valid_job(exact,_current_job) and exact.row.status in ["running","blocked_output"]:
			if _jobs.size()>=ProductionViewSource.MAX_JOBS:_jobs.pop_back()
			_jobs.push_front(exact.row)
	var i:=_fill(_job_picker,_jobs,_current_job,func(j):return str(_production.recipe(str(j.recipe_id)).get("name","Production job"))+" • "+str(j.status)+" "+str(j.elapsed_hours)+" h","No production history")
	_current_job=str(_jobs[i].id) if i>=0 else ""
	_refresh_job_detail()

func _refresh_job_detail()->void:
	if not _guard_binding():return
	_recipe_priority_ticket=_refresh_work_priority_button(_recipe_priority_button,_current_job)
	_cancel_recipe.disabled=true
	_job_crew_ticket={};_job_crew_row.hide();_job_crew_less.disabled=true;_job_crew_more.disabled=true
	if _current_job.is_empty():_job_detail.text="No selected production job.";return
	var view:Variant=_production_view.job_snapshot(_current_job)
	if not ProductionViewSource.valid_job(view,_current_job):
		_job_detail.text="No selected production job.";return
	var job:Dictionary=view.row
	var recipe_row:Dictionary=_production.recipe(str(job.recipe_id))
	_job_detail.text="%s • %s\nElapsed %s/%s h • Labor %s/%s h • Crew %s\nOutput: %s"%[str(recipe_row.get("name",job.recipe_id)),job.status,job.elapsed_hours,recipe_row.get("min_hours",0),job.labor_done,recipe_row.get("labor_hours",0),job.workers,_resources(recipe_row.get("outputs",{}))]
	_cancel_recipe.disabled=job.status not in ["running","blocked_output"] or _authority.pending_work()
	if job.status in ["running","blocked_output"] and _authority.has_method("recipe_crew_quote"):
		var ticket:Dictionary=_authority.recipe_crew_quote(_current_job)
		if ticket.get("ok",false) and int(ticket.workers)==int(job.workers):
			_job_crew_ticket=ticket;_job_crew_row.show()
			_job_crew_less.disabled=int(ticket.workers)<=0
			_job_crew_more.disabled=int(ticket.workers)>=int(ticket.max_workers)
			_job_detail.text+="\nRequested this job: %d / %d max (recipe maximum %d; %d unallocated). Citizens select shifts voluntarily."%[ticket.workers,ticket.max_workers,ticket.recipe_max_workers,ticket.available]
			if int(ticket.workers)==0:_job_detail.text+="\nLabor paused; existing reservations remain held. Completed work may still deliver output."

func _clear_material_queue_review()->void:
	_material_queue_review={}
	if is_instance_valid(_material_queue_info):_material_queue_info.hide();_material_queue_info.text=""

func _material_queue_stamp(row:Dictionary={})->Array:
	# This is a cheap staleness guard, not a recomputation of the queue.
	# Any workshop command clears the review. Same-day external edits can
	# change other requests: the displayed text is explicitly a snapshot.
	if row.is_empty():row=_authority.get_instance(_current_instance)
	var rev:int=int(_production.economy_revision()) if _production.has_method("economy_revision") else -1
	return [_current_instance,_authority.current_day(),_authority.construction_serial(),rev,row.get("status"),row.get("stage_index"),row.get("receipt"),row.get("crew"),row.get("automatic_waiting",false),_authority.work_priority(_current_instance)]

func _refresh_material_queue_review(row:Dictionary)->void:
	if not is_instance_valid(_material_queue_button):return
	var active:bool=not _current_instance.is_empty() and _authority.has_method("material_queue_forecast") and row.get("status") in ["planned","building","repairing"]
	_material_queue_button.visible=active
	_material_queue_button.disabled=not active or _project_priority_ticket.is_empty() or not bool(_ctx().get("quota_boundary",true))
	if not active or _material_queue_button.disabled or not _material_queue_review.is_empty() and _material_queue_review.stamp!=_material_queue_stamp(row):_clear_material_queue_review()

func _review_material_queue()->void:
	if not _guard_binding() or _active_tab!=1 or not is_visible_in_tree() or _material_queue_button.disabled:return
	var q:Dictionary=_authority.material_queue_forecast(_current_instance,int(_ctx().get("day",_authority.current_day())))
	_material_queue_review={"stamp":_material_queue_stamp()}
	if not q.get("ok",false):
		_material_queue_info.text=str(q.get("reason","Review unavailable."));_material_queue_info.show();return
	var text:="Stock snapshot • day %d • %s\nStage needs: %s"%[int(q.day),str(q.stage),_resources(q.requirements)]
	if q.status!="held" and not q.held.is_empty():text+="\nAlready delivered to this stage: "+_resources(q.held)+". Not charged again."
	if q.status=="held":
		text+="\nAlready reserved for this project: "+_resources(q.held)+". Not taken from current stock again."
		if int(q.crew_requested)==0 and not q.get("automatic_waiting",false):text+=" Crew request paused; reservation stays held."
	elif q.status=="paused":
		text+="\nCrew request paused; no new material request until crew is requested. Available now: "+_resources(q.available_now)+"."
	else:
		text+="\nAvailable now: "+_resources(q.available_now)
		text+="\nEarlier fresh requests: %d affordable / %d short"%[int(q.earlier_affordable),int(q.earlier_blocked)]
		text+="\nIf earlier requested crews work on today's stock: "+_resources(q.available_after_earlier)
		text+="\nSelected shortage in that scenario: "+_resources(q.missing_after_earlier)
		text+="\nEarlier held: %d • paused: %d (excluded from new requests)."%[int(q.earlier_held),int(q.earlier_paused)]
		if int(q.receipt_capacity)==0:text+="\nReceipt ledger full; no new material reservation can currently be made."
	text+="\nSnapshot only. Does not predict future deliveries, willing workers or guarantee a reservation. Recheck after changes."
	_material_queue_info.text=text;_material_queue_info.show()

func _refresh_work_priority_button(button:Button,id:String)->Dictionary:
	button.hide();button.disabled=true
	if id.is_empty() or not _authority.has_method("work_priority_quote"):return {}
	var q:Dictionary=_authority.work_priority_quote(id)
	if not q.get("ok",false):return {}
	button.text="Work priority: %s • tap to change"%["Low","Normal","High"][int(q.priority)]
	button.tooltip_text="High projects get earlier offers to willing idle workers and first new construction-stage material requests. Equal priority keeps stable order. No existing material reservation is taken away." if button==_project_priority_button else "High production jobs get earlier offers to willing idle workers. Equal priority keeps stable order. Crew requests, already paid inputs and citizen choices are unchanged."
	button.disabled=false;button.show()
	return q

func _toggle_automatic_work()->void:
	if not _guard_binding() or _automatic_work_ticket.is_empty() or _automatic_work_ticket.id!=_current_instance:return
	var ticket:=_automatic_work_ticket
	_send({"action":"set_automatic_work","instance_id":_current_instance,"enabled":not bool(ticket.enabled),"day":int(ticket.day),"expected_crew":int(ticket.crew),"expected_waiting":bool(ticket.waiting)})

func _cycle_work_priority(ticket:Dictionary)->void:
	if not _guard_binding() or ticket.is_empty():return
	var id:String=str(ticket.id)
	if id!=_current_job and id!=_current_instance:return
	_send({"action":"set_work_priority","work_id":id,"day":int(ticket.day),"expected_priority":int(ticket.priority),"priority":(int(ticket.priority)+1)%3})

func _change_job_crew(delta:int)->void:
	if not _guard_binding() or _job_crew_ticket.is_empty() or _job_crew_ticket.get("job_id","")!=_current_job or delta not in [-1,1]:return
	var ticket:=_job_crew_ticket
	var target:=int(ticket.workers)+delta
	if target<0 or target>int(ticket.max_workers):return
	_send({"action":"set_recipe_workers","job_id":_current_job,"day":int(ticket.day),"expected_workers":int(ticket.workers),"workers":target})

func _select_clearance(i:int)->void:
	if not _guard_binding():return
	_clearance_button.disabled=true
	if i<0 or i>=_clearance_rows.size():return
	var row:Dictionary=_clearance_rows[i]
	_selected_clearance=str(row.id)
	_clearance_detail.text="%s • %.1f m from site\n%s • %.1f m tall\n%s"%[str(row.name),float(row.distance_m),str(row.stage),float(row.height_m),str(row.reason)]
	var c:=_site_context()
	var snapped_away:=bool(c.get("path_snapped",false)) and float(c.get("snap_distance_m",0))>Footpath.INTERSECTION_EPS_M
	_clearance_button.disabled=not bool(row.can_attempt_fell) or _authority.pending_work() or snapped_away
	if snapped_away:_clearance_detail.text+="\nMove to the actual proposed site or turn snapping off before clearing."

func _queue_worker_clearance()->void:
	if _worker_clearance_button.disabled or not _guard_binding():return
	var c:=_site_context()
	if int(c.get("clearance_pending",0))>0:
		_send({"action":"cancel_site_clearance"});return
	if not _review_matches(c):_review_changed();return
	_send({"action":"queue_site_clearance","definition_id":_current_def,"orientation_deg":_orientation_deg})

func _clear_selected()->void:
	if _clearance_button.disabled or _selected_clearance.is_empty():return
	var c:=_site_context()
	if bool(c.get("path_snapped",false)) and float(c.get("snap_distance_m",0))>Footpath.INTERSECTION_EPS_M:_review_changed();return
	if not _review_matches(c):_review_changed();return
	# Original dispatcher resolves natural source and actor at raw current camera location.
	c=_ctx()
	_send({"action":"clear_site_obstruction","definition_id":_current_def,"source_id":_selected_clearance,"orientation_deg":_orientation_deg,"lat":float(c.lat),"lon":float(c.lon),"day":int(c.get("day",_authority.current_day()))})

func _select_orientation(i:int)->void:
	if i<0 or i>=_orientation_picker.item_count:return
	_orientation_deg=_orientation_picker.get_item_id(i)
	_preview_cancelled=false;_forget_review();_refresh_site()

func _select_def(i:int)->void:
	if i>=0 and i<_defs.size():_current_def=str(_defs[i].id);_explicit_preview_id="" if _explicit_preview_id!=_current_def else _explicit_preview_id;_reset_plot();_preview_cancelled=false;_forget_review();_refresh_material_choices();_refresh_site()
func _select_instance(i:int)->void:
	if i>=0 and i<_instances.size():_demolition_ticket={};_clear_density_review();_clear_repair_review();_current_instance=str(_instances[i].id);_current_recipe="";_refresh_instance();_refresh_recipe_list()
func _select_recipe(i:int)->void:
	if i>=0 and i<_recipes.size():_current_recipe=str(_recipes[i].id);_refresh_recipe()
func _select_job(i:int)->void:
	if i>=0 and i<_jobs.size():_current_job=str(_jobs[i].id);_refresh_job_detail()

func _send(action:Dictionary)->void:
	if not _guard_binding():return
	action["api"]=1
	if not _dispatch.is_valid():return
	_clear_material_queue_review()
	var r=_dispatch.call(action)
	if not r is Dictionary:_last_ok=false;_last_message="Command returned no result";refresh();return
	_last_ok=bool(r.get("ok",false))
	_last_message="Accepted" if _last_ok else str(r.get("reason",r.get("error","Command rejected")))
	if _last_ok and str(action.action) in ["set_livestock_breeding_target","set_livestock_supply_priority","set_livestock_welfare_triage","set_livestock_protect_staples","set_livestock_preferred_keeper","set_livestock_collection_limit"]:_last_message=str(r.get("reason","Livestock policy updated."))
	if _last_ok and str(action.action) in ["set_recipe_workers","transfer_project_worker","set_work_priority","set_automatic_work"]:_last_message=str(r.get("reason","Requested crew updated."))
	if _last_ok and str(action.action) in ["commission_power","retire_power"]:_last_message=str(r.get("reason","Feeder updated."))
	if _last_ok and str(action.action)=="install_sewer_reviewed":_last_message="Paid route installed. Used %d ceramic pipes."%int(r.get("pipe_units",0))
	if _last_ok and str(action.action)=="close_sewer_intake":_last_message=str(r.get("reason","Intake closed."))

	if _last_ok and str(action.action) in ["confirm_material_trade","confirm_material_barter"]:_last_message=str(r.get("reason","Actual material trade accepted."))
	if _last_ok and str(action.action) in ["cache_deposit","cache_retrieve","cache_filter"]:_last_message=str(r.get("reason","Storage transfer accepted."))
	if str(action.action)=="plan_route_strip":_last_message=str(r.get("reason","Route placement rejected"))
	if _last_ok and str(action.action)=="redevelop_housing_appearance":_last_message=str(r.get("reason","Housing appearance changed; no stock change."))
	if not _last_ok and str(action.action)=="redevelop_housing_appearance":
		var assessment:Dictionary=r.get("assessment",{})
		var reasons:Array=assessment.get("blockers",[])+assessment.get("cautions",[])
		_last_message="Appearance unchanged. "+("; ".join(reasons) if not reasons.is_empty() else str(r.get("reason","Current conditions are not eligible.")).replace("_"," ").capitalize())
	if _last_ok and str(action.action)=="redevelop_housing_density":_last_message=str(r.get("reason","Replacement planned."))
	if _last_ok and str(action.action)=="repair":_last_message="Repair requested. Operation suspended until paid work completes."
	if _last_ok and str(action.action)=="demolish":_last_message="Building removed. Recovered: "+_resources(r.get("demolition",{}).get("resources",{}))
	if _last_ok and str(action.action)=="collect_rainwater":_last_message="Collected %d raw rainwater units (not potable)."%int(r.get("units",0))
	if _last_ok and str(action.action)=="clear_site_obstruction":_last_message="Cleared exact tree source; recovered "+str(int(r.get("units",0)))+" mapped stock units."
	if _last_ok and str(action.action) in ["queue_site_clearance","cancel_site_clearance"]:_last_message=str(r.get("reason","Worker clearance updated."))
	if r.has("instance"):_current_instance=str(r.instance.id)
	if _last_ok and str(action.action)=="place":
		_forget_review();_last_message="Construction queued • %d crew assigned. Manage work in Projects."%int(r.get("instance",{}).get("crew",0))
	if r.has("job_id"):_current_job=str(r.job_id)
	refresh()

func _place_selected()->void:
	if not survey.is_empty():return
	if not _guard_binding() or _place.disabled:return
	var c:=_site_context()
	if not _review_matches(c):_review_changed();return
	if not bool(_review_assessment.get("ok",false)):return
	if _review_assessment.get("result")=="conditional" and not _condition.button_pressed:
		_last_ok=false;_last_message="Accept the displayed cautions for this site before building.";refresh();return
	var action:Dictionary={"action":"place","definition_id":_current_def,"lat":float(c.lat),"lon":float(c.lon),"day":int(c.get("day",_authority.current_day())),"techs":c.get("techs",[]),"era":str(c.get("era","Stone Age")),"accept_conditional":_review_assessment.get("result")=="conditional" and _condition.button_pressed,"orientation_deg":_orientation_deg}
	if _current_material_plan!=MaterialPlans.STANDARD:action["material_plan"]=_current_material_plan
	if Plots.is_plot(_current_def):action["plot_width"]=_plot_width;action["plot_depth"]=_plot_depth
	_send(action)
func _apply_crew()->void:_send({"action":"set_crew","instance_id":_current_instance,"workers":int(_crew.value)})
## Compact project priority controls: actual donor and receiving workload,
## not an instruction to move or force a particular citizen.
func _refresh_project_transfer()->void:
	if not is_instance_valid(_transfer_box):return
	if _active_tab!=1 or _current_instance.is_empty() or not _authority.has_method("project_transfer_options"):
		_transfer_box.hide();_transfer_ticket={};return
	var option:Dictionary=_authority.project_transfer_options(_current_instance)
	if not option.get("ok",false):_transfer_box.hide();_transfer_ticket={};return
	_transfer_box.show()
	if option==_transfer_ticket:return
	_transfer_ticket=option
	var donors:Array=option.donors
	_transfer_info.text="Move one requested worker here from another active project. Citizens select willing shifts."
	if donors.is_empty():_transfer_info.text="No other active project has a requested worker to transfer."
	elif int(option.donor_count)>donors.size():_transfer_info.text+=" Showing the first %d of %d eligible projects."%[donors.size(),option.donor_count]
	var selected:=_fill(_transfer_picker,donors,_transfer_source,func(row):return "%s · %s (%d)"%[row.id,row.name,row.workers],"No donor project")
	_transfer_source=str(donors[selected].id) if selected>=0 else ""
	_transfer_action.disabled=selected<0

func _select_transfer_source(index:int)->void:
	var donors:Array=_transfer_ticket.get("donors",[])
	if index>=0 and index<donors.size():_transfer_source=str(donors[index].id);_transfer_action.disabled=false

func _transfer_project_worker()->void:
	if not _guard_binding() or _active_tab!=1 or _transfer_ticket.get("target_id","")!=_current_instance or _transfer_action.disabled:return
	for donor in _transfer_ticket.get("donors",[]):
		if str(donor.id)!=_transfer_source:continue
		_send({"action":"transfer_project_worker","source_id":_transfer_source,"target_id":_current_instance,"day":int(_transfer_ticket.day),"expected_source":int(donor.workers),"expected_target":int(_transfer_ticket.workers)})
		return

func _cancel_selected()->void:_send({"action":"cancel","instance_id":_current_instance})
func _clear_repair_review()->void:
	_repair_ticket={}
	if is_instance_valid(_repair):_repair.text="Review repair"
	if is_instance_valid(_repair_info):_repair_info.text="";_repair_info.hide()

func _clear_maintenance_ui()->void:
	_clear_repair_review()
	_maintenance_report={}
	if is_instance_valid(_maintenance_box):_maintenance_box.hide()
	if is_instance_valid(_maintenance_open):_maintenance_open.text="Maintenance backlog"
	if is_instance_valid(_maintenance_picker):_maintenance_picker.clear()
	if is_instance_valid(_maintenance_select):_maintenance_select.disabled=true

func _refresh_maintenance_backlog_state()->void:
	if not is_instance_valid(_maintenance_open):return
	_maintenance_open.disabled=not _authority.has_method("maintenance_backlog")
	if not _maintenance_box.visible or _maintenance_report.is_empty():return
	var stock_changed:bool=bool(_maintenance_report.get("ready_only",false)) and _production.has_method("economy_revision") and int(_maintenance_report.get("stock_revision",-1))!=int(_production.economy_revision())
	if stock_changed or _authority.pending_work() or not bool(_ctx().get("quota_boundary",true)) or int(_maintenance_report.get("day",-1))!=_authority.current_day():
		_maintenance_select.disabled=true
		_maintenance_info.text="Condition report changed or calendar busy. Refresh before selecting a building."

func _toggle_maintenance_backlog()->void:
	if not _guard_binding() or _active_tab!=1 or _maintenance_open.disabled:return
	if _maintenance_box.visible:
		_maintenance_box.hide();_maintenance_report={};_maintenance_open.text="Maintenance backlog";return
	_maintenance_box.show();_maintenance_open.text="Close backlog";_inspect_maintenance_backlog()

func _inspect_maintenance_backlog()->void:
	if not _guard_binding() or _active_tab!=1 or not _maintenance_box.visible or not _authority.has_method("maintenance_backlog"):return
	_maintenance_report={}
	_maintenance_select.disabled=true
	if not bool(_ctx().get("quota_boundary",true)):
		_maintenance_info.text="Wait for the completed local workday.";_maintenance_picker.clear();return
	var selected:int=_maintenance_filter.get_selected_id()
	var q:Dictionary=_authority.maintenance_backlog(10000,true) if selected==10001 else _authority.maintenance_backlog(selected)
	if not q.get("ok",false):
		_maintenance_info.text=str(q.get("reason","Condition report unavailable."));_maintenance_picker.clear();return
	_maintenance_report=q
	_fill(_maintenance_picker,q.rows,_current_instance,func(row):return "%.1f%% · %s"%[float(row.condition)/100.0,str(row.name)],"No matching worn sites")
	_maintenance_pick()

func _maintenance_pick()->void:
	if not _guard_binding() or _maintenance_report.is_empty():return
	_refresh_maintenance_backlog_state()
	if _authority.pending_work() or not bool(_ctx().get("quota_boundary",true)) or int(_maintenance_report.day)!=_authority.current_day():return
	if bool(_maintenance_report.get("ready_only",false)) and _production.has_method("economy_revision") and int(_maintenance_report.get("stock_revision",-1))!=int(_production.economy_revision()):return
	var rows:Array=_maintenance_report.rows;var index:int=_maintenance_picker.selected
	_maintenance_select.disabled=index<0 or index>=rows.size()
	_maintenance_info.text="Day %d · %d worn sites · %d below the operating condition threshold. Showing %d worst, lowest condition first."%[int(_maintenance_report.day),int(_maintenance_report.total),int(_maintenance_report.below_operation_condition),rows.size()]
	if bool(_maintenance_report.get("ready_only",false)):
		var blocks:Dictionary=_maintenance_report.blocked
		_maintenance_info.text="Day %d · %d of %d worn sites individually match current material and requested crew-slot checks. Showing %d worst, lowest condition first.\nBlocked (first reason): %d busy/unavailable · %d missing materials · %d no requested slot · %d receipt limit.\nShared stock is not promised; actual willing crew not guaranteed."%[int(_maintenance_report.day),int(_maintenance_report.total),int(_maintenance_report.worn_total),rows.size(),int(blocks.request),int(blocks.materials),int(blocks.crew_slots),int(blocks.receipts)]
	if not _maintenance_select.disabled:
		var row:Dictionary=rows[index]
		_maintenance_info.text+="\nSelected: %s · %.1f%% condition."%[str(row.name),float(row.condition)/100.0]
		if not str(row.request_blocker).is_empty():_maintenance_info.text+=" Request unavailable: "+str(row.request_blocker).replace("_"," ")
	_maintenance_info.text+="\nInspection never starts repairs."

func _select_maintenance_site()->void:
	if not _guard_binding() or _active_tab!=1 or _maintenance_select.disabled:return
	_refresh_maintenance_backlog_state()
	if _maintenance_select.disabled:return
	var rows:Array=_maintenance_report.get("rows",[]);var index:int=_maintenance_picker.selected
	if index<0 or index>=rows.size():return
	if bool(_maintenance_report.get("ready_only",false)):
		# Same-day crew/operation changes may not touch the stock revision.
		# Recheck the exact existing quote on selection before opening review.
		var q:Dictionary=_authority.maintenance_repair_quote(str(rows[index].id))
		if not q.get("ok",false) or not q.get("missing",{}).is_empty() or int(q.get("available_requested_slots",0))<=0 or (q.get("receipt_capacity")!=null and int(q.receipt_capacity)<=0):
			_inspect_maintenance_backlog();_maintenance_info.text+="\nConditions changed. Select a currently ready building.";return
	if not select_building_instance(str(rows[index].id)):_inspect_maintenance_backlog()

func _refresh_repair_control(b:Dictionary)->void:
	_repair.disabled=not _authority.has_method("maintenance_repair_quote") or b.status!="complete" or int(b.condition)>=10000 or _authority.pending_work()
	if not _repair_ticket.is_empty() and (_repair.disabled or not bool(_ctx().get("quota_boundary",true)) or str(_repair_ticket.id)!=_current_instance or int(_repair_ticket.day)!=_authority.current_day() or int(_repair_ticket.condition)!=int(b.condition)):_clear_repair_review()

func _repair_review_text(q:Dictionary)->String:
	var lines:=PackedStringArray()
	lines.append("%s · %.1f%% condition · %d repair crew-hours."%[str(q.name),float(q.condition)/100.0,int(q.labor_hours)])
	var ids:Array=q.materials.keys();ids.sort()
	for id in ids:lines.append("%s: %d needed / %d currently owned."%[str(_production.resource(str(id)).get("name",id)),int(q.materials[id]),int(q.available[id])])
	var feeder:bool=bool(q.get("feeder_maintenance",false))
	if not q.missing.is_empty():lines.append("Missing: "+_resources(q.missing)+(". Feeder repair cannot be requested without all materials." if feeder else ". Repair work waits for actual stock."))
	if q.receipt_capacity!=null and int(q.receipt_capacity)<=0:lines.append("Receipt history full; ordinary repair work cannot reserve supplies.")
	lines.append("%d requested position initially, %d unassigned requested slots. Actual willing crew is not guaranteed."%[int(q.initial_requested_workers),int(q.available_requested_slots)])
	lines.append("Request suspends operation, services and any housing until paid repair work is completed. Materials are not reserved by review.")
	if feeder:lines.append("This endpoint belongs to the commissioned feeder. Confirm reserves the exact owned maintenance materials immediately; no power hardware refund, and no need to retire the feeder. Requests wait for real willing builders.")
	if not q.ok:lines.append("Request unavailable: "+str(q.reason).replace("_"," "))
	else:lines.append("Confirm only if you can tolerate downtime. "+("Work may wait for willing builders." if feeder else "Work may wait for materials or willing builders."))
	return "\n".join(lines)

func _repair_selected()->void:
	if not _guard_binding() or _active_tab!=1 or not is_visible_in_tree() or _repair.disabled:return
	if not bool(_ctx().get("quota_boundary",true)):
		_clear_repair_review();_repair_info.text="Wait for the completed local workday.";_repair_info.show();return
	var q:Dictionary=_authority.maintenance_repair_quote(_current_instance)
	if not q.has("materials"):
		_clear_repair_review();_repair_info.text=str(q.get("reason","Repair review unavailable.")).replace("_"," ");_repair_info.show();return
	if not _repair_ticket.is_empty():
		if q!=_repair_ticket or not bool(q.ok) or not bool(_ctx().get("quota_boundary",true)):
			_clear_repair_review();_repair_info.text="Repair conditions changed. Review again before suspending operation.\n"+_repair_review_text(q);_repair_info.show();return
		_clear_repair_review();_send({"action":"repair","instance_id":_current_instance});return
	_repair_info.text=_repair_review_text(q);_repair_info.show()
	if q.ok:
		_repair_ticket=q;_repair.text="Confirm repair"

func _refresh_demolition(b:Dictionary)->void:
	if not _authority.has_method("demolition_quote") or not _authority.has_method("tile_placement_enabled") or not _authority.tile_placement_enabled() or b.get("status")!="complete":
		_demolish.hide();_demolish_info.hide();_demolition_ticket={};return
	_demolish.show()
	var c:=_ctx()
	var quote:Dictionary=_authority.demolition_quote(_current_instance,c.get("techs",[]))
	_demolish.disabled=not quote.ok or not bool(c.get("quota_boundary",true))
	var ticket:={"id":_current_instance,"day":int(c.get("day",0)),"quote":quote}
	if _demolition_ticket!=ticket:_demolition_ticket={}
	_demolish.text="Confirm demolition" if not _demolition_ticket.is_empty() else "Review demolition"
	_demolish_info.visible=not _demolition_ticket.is_empty() or not quote.ok
	_demolish_info.text=("Permanent removal. Recover %d%% of ACTUAL original paid material (rounded down): %s. Press Confirm to remove."%[int(quote.get("refund_pct",0)),_resources(quote.get("resources",{}))]) if quote.ok else "Demolition unavailable: "+str(quote.get("reason","")).replace("_"," ")
func _review_demolition()->void:
	if not _guard_binding() or _current_instance.is_empty() or _demolish.disabled:return
	var ctx:=_ctx()
	var quote:Dictionary=_authority.demolition_quote(_current_instance,ctx.get("techs",[]))
	if not quote.ok:_demolition_ticket={};refresh();return
	var ticket:={"id":_current_instance,"day":int(ctx.get("day",0)),"quote":quote}
	if _demolition_ticket!=ticket:_demolition_ticket=ticket;_refresh_demolition(_authority.get_instance(_current_instance));return
	_demolition_ticket={};_send({"action":"demolish","instance_id":_current_instance,"techs":ctx.get("techs",[])})
func _collect_selected_water()->void:
	if _collect_water.disabled or _current_instance.is_empty():return
	_send({"action":"collect_rainwater","instance_id":_current_instance})
func _start_selected()->void:
	var c:=_ctx()
	_send({"action":"start_recipe","instance_id":_current_instance,"recipe_id":_current_recipe,"workers":int(_recipe_workers.value),"techs":c.get("techs",[]),"era":str(c.get("era","Stone Age"))})
func _cancel_job()->void:_send({"action":"cancel_recipe","job_id":_current_job})

func select_building_definition(id:String)->bool:
	if not _guard_binding():return false
	if is_instance_valid(catalog):catalog.hide()
	_explicit_preview_id=id # explicit World Guide/site review, never unlocked by this
	# Programmatic selection by stable ID must not be hidden by a player's
	# previously active filter (e.g. a link from the world guide).
	_building_search.text=""
	_role_picker.select(0)
	_refresh_definitions(false)
	_switch_tab(0)
	for i in _defs.size():
		if str(_defs[i].id)==id:_def_picker.select(i);_select_def(i);return true
	return false
func select_building_instance(id:String)->bool:
	for i in _instances.size():
		if str(_instances[i].id)==id:_instance_picker.select(i);_select_instance(i);return true
	return false
func select_recipe(id:String)->bool:
	for i in _recipes.size():
		if str(_recipes[i].id)==id:_recipe_picker.select(i);_select_recipe(i);return true
	return false
func select_active_job(id:String)->bool:
	for i in _jobs.size():
		if str(_jobs[i].id)==id:_job_picker.select(i);_select_job(i);return true
	return false
# Read-only navigation from a current world's live needs queue.
# No project/recipe start, crew assignment or dispatch happens here.
func focus_queue_item(kind:String,id:String)->bool:
	if not _guard_binding():return false
	if kind in ["project","cache"]:
		var b:Dictionary=_authority.get_instance(id)
		if b.is_empty() or b.status=="cancelled" or (kind=="cache" and not LocalStorage.supports(str(b.definition_id))):return false
		refresh()
		if not select_building_instance(id):return false
		_switch_tab(1);return true
	if kind=="quota":
		var rule:Dictionary=_ctx().get("quota_rules",{}).get(id,{})
		if rule.is_empty():return false
		refresh()
		if not select_building_instance(id) or not select_recipe(str(rule.recipe)):return false
		_switch_tab(2);return true
	if kind!="job":return false
	var exact:Variant=_production_view.job_snapshot(id)
	if not ProductionViewSource.valid_job(exact,id):return false
	if exact.row.status not in ["running","blocked_output"]:return false
	_current_job=id;refresh()
	if not select_active_job(id):return false
	_switch_tab(2);return true

func shown_state()->Dictionary:
	return {"definition":_current_def,"instance":_current_instance,"recipe":_current_recipe,"job":_current_job,"message":_last_message,"ok":_last_ok}

func _toggle_review_mode()->void:
	if not _guard_binding() or _active_tab!=0:return
	if _review_mode:
		_set_review_mode(false)
		# Existing full details, including exact quantities, vegetation, and
		# conditional acceptance, never disappear from the original page.
		_reveal_site_details.call_deferred()
	elif _route_strip_panel==null or not _route_strip_panel.active:
		_set_review_mode(true)
		_refresh_site()

func _reveal_site_details()->void:
	if not _review_mode and is_visible_in_tree() and _active_tab==0 and is_instance_valid(_site_label):
		_tab_scroll.scroll_vertical+=roundi(_site_label.global_position.y-_tab_scroll.global_position.y)

func _set_review_mode(enabled:bool)->void:
	if not is_instance_valid(_review_card):return
	_review_mode=enabled
	_review_card.visible=enabled
	_review_tabs.visible=not enabled
	_tab_scroll.visible=not enabled
	_message.visible=not enabled
	_review_title.text="Placement" if enabled else "Workshop"
	if _city_style:_review_title.add_theme_color_override("font_color",Color("#f6f4e5"))
	else:_review_title.remove_theme_color_override("font_color")
	_review_title.add_theme_font_size_override("font_size",_review_font if enabled else 18)
	_review_toggle.text="Details" if enabled else "Review"
	_review_toggle.tooltip_text="Return to the complete site assessment and blueprint browser" if enabled else "Compact placement controls and current site quote"
	if not enabled:_review_card.show_receipt({})
	_sync_floating_placement()

func _rotate_review()->void:
	if not _review_mode or not is_instance_valid(_review_card) or _review_card.rotate_button.disabled:return
	var next:=(_orientation_picker.selected+1)%4
	_orientation_picker.select(next);_select_orientation(next)

func _plan_review()->void:
	if not _review_mode or not is_instance_valid(_review_card) or _review_card.plan_button.disabled:return
	var previous:=_current_instance
	_place_selected()
	# Only navigate after the original owner returned a real new instance.
	# No additional placement, labor assignment or stock transaction.
	if _last_ok and _last_message.begins_with("Construction queued") and not _current_instance.is_empty() and _current_instance!=previous:
		_switch_tab(1)

func _sync_review_card()->void:
	if not is_instance_valid(_review_card):return
	var route_active:bool=_route_strip_panel!=null and _route_strip_panel.active
	_review_toggle.disabled=not _binding_current() or _current_def.is_empty() or route_active
	if route_active and _review_mode:_set_review_mode(false)
	if not _review_mode:
		_refresh_city_header_title()
		return
	var a:=_review_assessment
	var selected:Dictionary={}
	if _def_picker.selected>=0 and _def_picker.selected<_defs.size():
		var definition:Dictionary=_defs[_def_picker.selected]
		if str(definition.id)==_current_def:selected=definition
	var status:="Waiting"
	if _preview_cancelled:status="Paused"
	elif not a.is_empty() and not bool(_review_context.get("clock_busy",false)) and a.get("reason")!="site_clearance_unavailable":
		status={"suitable":"Suitable","conditional":"Caution","prohibited":"Blocked"}.get(str(a.get("result","")),"Waiting")
	_review_title.text=status;_review_title.tooltip_text=status
	if _city_style:
		var scale:=maxf(.15,PlacementGeometry.screen_from_local(self).y.length())
		_review_title.add_theme_font_size_override("font_size",maxi(12,ceili(11.0/scale)) if size.x*scale<210 else _review_font)
	_review_title.add_theme_color_override("font_color",(Color("#e2f6d9") if status=="Suitable" else Color("#ffe1a7") if status in ["Caution","Blocked"] else Color("#f6f4e5")) if _city_style else (UITheme.TEAL if status=="Suitable" else UITheme.WARNING if status in ["Caution","Blocked"] else UITheme.INK))
	var site_brief:String=PlacementReview.survey_brief(a.get("site_survey",{})) if status in ["Suitable","Caution","Blocked"] else ""
	var issues:Array=a.get("blockers",[]) if status=="Blocked" else a.get("cautions",[]) if status=="Caution" else []
	var site_issue:String=PlayerText.clean(str(issues[0])) if not issues.is_empty() else ""
	var summary:=str(selected.get("name","Choose building"))+"\n"+(site_brief+"\n" if not site_brief.is_empty() else "")+"%d° · %d material types · %d crew-hours"%[_orientation_deg,_review_total.size(),_review_hours]
	if not _review_plan_name.is_empty():summary=_review_plan_name+" · "+summary
	var shortage:Dictionary=a.get("shortage",{})
	var cautious:=status=="Caution" and not _condition.button_pressed
	var compact_summary:=str(selected.get("name","Choose building"))+" · %d°\n"%_orientation_deg
	if Plots.is_plot(_current_def):
		summary+="\n%d × %d tiles • hold and drag terrain (%d–%d per side)"%[_plot_width,_plot_depth,Plots.minimum(_current_def),Plots.maximum(_current_def)]
		compact_summary+="%d × %d tiles · drag (%d–%d)\n"%[_plot_width,_plot_depth,Plots.minimum(_current_def),Plots.maximum(_current_def)]
	elif _review_context.has("definition_id") and _authority.has_method("tile_placement_enabled") and _authority.tile_placement_enabled():
		var foot:Vector2i=_authority.tile_footprint(_current_def,_orientation_deg)
		compact_summary+="%d × %d tiles\n"%[foot.x,foot.y]
	if not _review_plan_name.is_empty():compact_summary+=_review_plan_name+" · "
	if _preview_cancelled:
		summary="No project or stock changed. Resume to assess."
		compact_summary+="Cancelled preview only. Resume."
	elif status=="Waiting":
		summary="Await current site/calendar assessment."
		compact_summary+="Await site assessment."
	elif status=="Blocked":
		var blocked:Array=a.get("blockers",[])
		summary+= "\n"+PlayerText.clean(str(blocked[0] if not blocked.is_empty() else "See Details for the blocked site."))
		compact_summary+="See Details for site blockers."
	elif cautious:
		summary+="\nReview caution in Details before building."
		compact_summary+="Accept cautions in Details."
	elif shortage.is_empty():
		summary+="\nFirst-stage stock available; planning does not reserve it."
		compact_summary+="First-stage stock available."
	else:
		var ids:Array=shortage.keys();ids.sort()
		var resource:Dictionary=_production.resource(str(ids[0]))
		summary+="\nFirst stage: %s %d missing%s"%[str(resource.get("name",ids[0])),int(shortage[ids[0]])," +%d more"%(ids.size()-1) if ids.size()>1 else ""]
		compact_summary+="%s %d short%s"%[str(resource.get("name",ids[0])),int(shortage[ids[0]])," +%d more"%(ids.size()-1) if ids.size()>1 else ""]
	# Command outcomes belong to the existing dispatcher. Preserve explicit
	# failure/success feedback in this compact copy instead of obscuring it.
	if not _last_message.is_empty() and not _last_ok:
		summary=_last_message+"\n"+summary
		compact_summary=str(selected.get("name","Choose building"))+"\nReview current site in Details."
	if not _range_caption.is_empty() and not _preview_cancelled:
		summary=_range_caption+"\n"+summary
		compact_summary=_range_caption+"\n"+compact_summary.get_slice("\n",1)
	var bill:=PackedStringArray()
	if not _preview_cancelled and not selected.is_empty() and not _review_total.is_empty() and _review_context.get("definition_id")==_current_def:
		var priced:Dictionary=_authority.placement_definition(_current_def,_plot_width if Plots.is_plot(_current_def) else 0,_plot_depth if Plots.is_plot(_current_def) else 0)
		bill=Bill.lines(_review_total,_production,{},priced)
		bill.append("%d crew-hours · materials consumed by stage"%_review_hours)
	_review_card.show_receipt({"survey_brief":site_brief,"survey_compact":PlacementReview.survey_compact(a.get("site_survey",{})) if not site_brief.is_empty() else "","survey_issue":site_issue,"survey_water_note":PlacementReview.survey_water_note(a.get("site_survey",{})) if not site_brief.is_empty() else "","bill":"\n".join(bill),"name":str(selected.get("name","Choose building")),"status":status,"summary":summary,"compact_summary":compact_summary,"full_detail":PlayerText.clean(_site_label.text),"plan":not _place.disabled and not cautious and not _preview_cancelled,"rotate":not _preview_cancelled and not _current_def.is_empty(),"preview":not _preview_action.disabled,"cancelled":_preview_cancelled,"shortage":shortage.duplicate(),"orientation":_orientation_deg,"definition_id":_current_def,"material_plan":str(a.get("material_plan","standard")),"total_materials":_review_total.duplicate()})


func _refresh_city_header_title()->void:
	if not _city_style or not is_instance_valid(_review_title) or _review_mode:return
	var caption:String=["Construction","Projects","Production","Storage"][_active_tab]
	if _binding_current():
		if _active_tab==0 and not _current_def.is_empty():caption=str(_authority.definition(_current_def).get("name",caption))
		elif _active_tab in [1,2] and not _current_instance.is_empty():
			var row:Dictionary=_authority.get_instance(_current_instance)
			caption=str(_authority.definition(str(row.get("definition_id",""))).get("name",caption))
	_review_title.text=caption;_review_title.tooltip_text=caption
	_review_title.add_theme_color_override("font_color",Color("#f6f4e5"))

# The browser shares this authority; hide only presentation, not ownership.
func set_catalog_cover(cover:bool)->void:
	if cover==_catalog_covered:return
	_catalog_covered=cover
	if cover:
		_catalog_saved_content=_content.visible
		_catalog_saved_survey=is_instance_valid(_survey_box) and _survey_box.visible
		_content.hide()
		if is_instance_valid(_survey_box):_survey_box.hide()
		self_modulate.a=0.0
		mouse_filter=Control.MOUSE_FILTER_IGNORE
	else:
		_content.visible=_catalog_saved_content
		if is_instance_valid(_survey_box):_survey_box.visible=_catalog_saved_survey
		self_modulate.a=1.0
		mouse_filter=Control.MOUSE_FILTER_STOP
	_sync_floating_placement()

func configure_floating_placement(parent:Control,bounds:Callable)->void:
	_review_card.configure_floating_actions(parent,bounds)
	if is_instance_valid(_station_overview):return
	_station_overview=preload("res://game/scripts/city_station_inspector.gd").new()
	_tab_pages[2].add_child(_station_overview);_tab_pages[2].move_child(_station_overview,0)
	_station_overview.configure(parent,bounds,func(id):select_recipe(id))
	# Exact product choice is now the separate drawer. Long translated or
	# canonical labels in legacy OptionButtons must not force a compact
	# right inspector to grow off-screen.
	_recipe_picker.hide()
	for button in [_job_picker,_start,_cancel_recipe,_quota_panel.output,_quota_panel.retain_input,_quota_panel.set_button,_quota_panel.pause_button,_quota_panel.stop_button]:
		button.clip_text=true
		button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		if button.tooltip_text.is_empty():button.tooltip_text=button.text
	_sync_floating_placement()

func bind_station_workers(provider:Callable)->void:
	_station_workers=provider

func _refresh_station_overview(recipe:Dictionary)->void:
	if not is_instance_valid(_station_overview):return
	if _active_tab!=2 or not visible or _catalog_covered or recipe.is_empty():
		_station_overview.clear()
		return
	var building:Dictionary=_authority.get_instance(_current_instance)
	var definition:Dictionary=_authority.definition(str(building.get("definition_id","")))
	var job:Dictionary=_production.active_job_at_station(_current_instance) if _production.has_method("active_job_at_station") else {}
	var recent:Array=[]
	var page:Variant=_production_view.jobs_snapshot(ProductionViewSource.MAX_JOBS)
	if ProductionViewSource.valid_jobs(page) and _production.has_method("job"):
		for row in page.rows:
			if row.status!="completed":continue
			var exact:Dictionary=_production.job(str(row.id))
			if exact.get("station_instance","")==_current_instance:recent.append(str(row.id))
	var last_job:String=str(job.get("id",recent[0] if not recent.is_empty() else ""))
	var names:Array=_station_workers.call(last_job) if not last_job.is_empty() and _station_workers.is_valid() else []
	_station_overview.update_view(_current_instance,definition,recipe,_recipes,_production,job,names,int(_recipe_workers.value),recent)

func _sync_floating_placement()->void:
	if is_instance_valid(_review_card):
		_review_card.set_floating_visible(_review_mode and visible and not _catalog_covered)

func enable_city_style()->void:
	_city_style=true;theme=UITheme.create_city()
	if not is_instance_valid(_city_title_shell):
		var title_row:HBoxContainer=_review_title.get_parent()
		var index:=title_row.get_index()
		_city_title_shell=PanelContainer.new();_city_title_shell.name="SettlementInspectorHeader"
		_content.add_child(_city_title_shell);_content.move_child(_city_title_shell,index)
		_city_title_shell.add_theme_stylebox_override("panel",UITheme.box(Color("#285d59"),Color("#86b2a3"),7,2,1))
		title_row.reparent(_city_title_shell,false)
		_review_title.clip_text=true;_review_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		_review_close.text="×";_review_close.tooltip_text="Close building inspector"
		for button in [_review_toggle,_review_close]:
			for state in ["normal","hover","pressed","hover_pressed","focus"]:
				button.add_theme_stylebox_override(state,UITheme.box(Color("#eaf0e1") if state=="normal" else Color("#b9d7cd"),Color("#8eb9aa"),6,5,2))
			for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:button.add_theme_color_override(state,UITheme.CITY_INK)
		for button in _tab_buttons:
			button.add_theme_stylebox_override("normal",UITheme.box(Color("#e0ede1"),UITheme.CITY_BORDER,6,4,3))
			button.add_theme_stylebox_override("pressed",UITheme.box(Color("#38756a"),Color("#75aa98"),6,4,3))
			button.add_theme_stylebox_override("hover_pressed",UITheme.box(Color("#46897a"),Color("#75aa98"),6,4,3))
			button.add_theme_color_override("font_pressed_color",Color("#f6f4e5"))
			button.add_theme_color_override("font_hover_pressed_color",Color("#f6f4e5"))
	_refresh_city_header_title()
	add_theme_stylebox_override("panel",UITheme.city_panel())
	_results_label.add_theme_color_override("font_color",UITheme.CITY_MUTED)
	var hint:=find_child("ConstructionSiteHint",true,false) as Label
	if hint!=null:hint.add_theme_color_override("font_color",UITheme.CITY_MUTED)
	for style in ["normal","hover","pressed"]:
		_place.add_theme_stylebox_override(style,UITheme.box(Color("#c5ddce"),UITheme.CITY_BORDER,9,10,5))
