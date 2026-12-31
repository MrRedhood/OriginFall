extends Node3D
## Real native canonical gameplay slice. Entire scene reads the single native
## world. The independently generated spherical preview is never started here.
## Ground colors are coarse native chunk terrain classes, NOT the spherical map.
signal exit_requested
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const Presenter=preload("res://game/scripts/citizen_visual_presenter.gd")
const NativeCitizenView=preload("res://game/scripts/native_citizen_view.gd")
const NativePlannedRoute=preload("res://game/scripts/native_planned_route_presenter.gd")
const UITheme=preload("res://game/ui/workbench_theme.gd")
const CameraGestures=preload("res://game/scripts/camera_gestures.gd")
const NativeRegionalMap=preload("res://game/scripts/native_regional_map.gd")
const NativeWeather=preload("res://game/scripts/native_weather_presentation.gd")
const NativeCover=preload("res://game/scripts/native_decorative_cover.gd")
const Graphics=preload("res://game/scripts/preview_quality_profiles.gd")
const AutoGraphics=preload("res://game/scripts/auto_graphics_quality.gd")
const NativeStructurePresenter=preload("res://game/scripts/native_structure_presenter.gd")
const NativeChunkStream=preload("res://game/scripts/native_chunk_stream.gd")
const NativeCampStockDesk=preload("res://game/scripts/native_camp_stock_desk.gd")
const NativeWorkPanel=preload("res://game/scripts/native_work_panel.gd")
const NativeFarmPanel=preload("res://game/scripts/native_farm_panel.gd")
const NativeTradePanel=preload("res://game/scripts/native_trade_panel.gd")
const NativeSocietyPanel=preload("res://game/scripts/native_society_panel.gd")
const NativeConstructionDesk=preload("res://game/scripts/native_construction_desk.gd")
const NativeWellbeingPanel=preload("res://game/scripts/native_wellbeing_panel.gd")
const NativeKnowledgePanel=preload("res://game/scripts/native_knowledge_panel.gd")
const NativeSupplyDesk=preload("res://game/scripts/native_supply_desk.gd")
const NativeRecipeGuide=preload("res://game/scripts/native_recipe_guide.gd")
const NativeResidentInspector=preload("res://game/scripts/native_resident_inspector.gd")
const NativeManagementPanel=preload("res://game/scripts/native_management_panel.gd")
const NativeOnboardingGuide=preload("res://game/scripts/native_onboarding_guide.gd")
const NativeTime=preload("res://game/scripts/native_time_controller.gd")
const NativeCityHUD=preload("res://game/scripts/native_city_hud.gd")
const TIME_VIEW_INTERVAL:=0.25
const CELL_M:=100.0
const CHUNK_M:=3200.0
const MAX_VISUALS:=NativeCitizenView.MAX_VISUALS
const TRAVEL_REPLIES:=["Unknown","Accepted","Refused: health","Refused: scarcity","Refused: weather","Refused: preference","Refused: no route"]
const APPEARANCE_NAMESPACE:="originai-native-canonical"
const TERRAIN_NAMES:=["Plains","Forest","Hills","Mountains","Rivers","Lakes","Wetlands","Desert","Coast"]
var session:=Session.new()
var time_controller:=NativeTime.new()
var _time_view_dirty:=false
var _time_view_elapsed:=0.0
var _leaving:=false
var resolver:=Resolver.new()
var presenter:=Presenter.new()
var citizen_view:=NativeCitizenView.new()
var planned_route_view:=NativePlannedRoute.new()
var planned_route_receipt:Dictionary={}
var _route_query_key:Array=[]
var _route_toggle:CheckButton
var _route_label:Label
var _route_focus:Button
var _movement_toggle:CheckButton
var _movement_label:Label
var _motion_watch_world:=""
var _motion_watch_id:=""
var _motion_unsupported_world:=""
var _motion_attempt:Array=[]
var rows:Dictionary={}
var raw_rows:Dictionary={}
var marker_nodes:Dictionary={}
var visual_nodes:Dictionary={}
var visual_jobs:Array[Dictionary]=[]
var terrain_stream:=NativeChunkStream.new()
var structure_presenter:=NativeStructurePresenter.new()
var decorative_cover:=NativeCover.new()
var native_weather:=NativeWeather.new()
var regional_map:=NativeRegionalMap.new()
var _regional_map_button:Button
var _site_receipt_day:=-1
var _site_receipt_world:=""
var graphics_requested:Dictionary=Graphics.default_preferences()
var graphics_preferences:Dictionary=graphics_requested.duplicate(true)
var auto_graphics:=AutoGraphics.new()
var _graphics_focused:=true
var terrain_nodes:Dictionary={}
var render_origin_cell:=Vector2i.ZERO
var _camera_view_dirty:=false
var _initial_focus_pending:=false
var chunk_detail:Dictionary={}
var _pending_chunk_detail:Variant=null
var _chunk_detail_label:Label
var management_panel:Control
var onboarding_guide:Control
var native_recipe_guide:VBoxContainer
var selected_id:=""
var inspect_close:=false
var pending_step:=false
var last_checkpoint_receipt:Dictionary={}
var last_status:=""
var current_page:Dictionary={}
var _terrain_root:Node3D
var _citizens:Node3D
var _camera:Camera3D
var _camera_focus:=Vector3.ZERO
var _follow_selected:=true
var _gestures:=CameraGestures.new()
var city_hud:PanelContainer
var _hud_map:Button
var _hud_stock_revision:=0
var _hud_stock_key:Array=[]
var _button_view_key:Array=[]
var _cover_schedule_key:Array=[]
var ui_updates_applied:=0
var cover_schedule_calls:=0
var _status:Label
var _resident_list:ItemList
var _detail:Label
var _notice:Label
var _seed:LineEdit
var _new_founders:Button
var _target_x:SpinBox
var _target_y:SpinBox
var _advance:Button
var _time_toggle:Button
var _time_speed:OptionButton
var _time_caption:Label
var _save_leave_button:Button
var _suggest:Button
var _save:Button
var _inspect:Button
var _leave_dialog:ConfirmationDialog
var settlements:Dictionary={}
var site_markers:Dictionary={}
var selected_site_id:=""
var _tracked_task:=""
var _autonomy_box:CheckButton
var _camp_box:CheckButton
var _site_list:OptionButton
var _site_summary:Label
var _site_detail:Label
var _site_view_button:Button
var native_work_panel:VBoxContainer
var native_camp_stock_desk:Control
var _camp_stock_button:Button
var native_farm_panel:VBoxContainer
var native_trade_panel:VBoxContainer
var native_society_panel:VBoxContainer
var native_construction_desk:VBoxContainer
var native_wellbeing_panel:VBoxContainer
var native_knowledge_panel:VBoxContainer
var native_supply_desk:VBoxContainer
var _resource_choice:OptionButton
var _supply_amount:SpinBox
var _supply_button:Button
var _build_button:Button

static func native_position(cell:Vector2i)->Vector3:
	# Exact cell-centre representation at 1m = 1 Godot unit. The ABI does not
	# expose subcell positions, so citizens sharing a cell stay co-located.
	return Vector3((float(cell.x)+0.5)*CELL_M,0,(float(cell.y)+0.5)*CELL_M)

func _ready()->void:
	auto_graphics.configure(graphics_requested)
	graphics_preferences=auto_graphics.effective_preferences()
	Graphics.apply_preferences(graphics_preferences,get_viewport())
	_terrain_root=Node3D.new();_terrain_root.name="NativeTerrain";add_child(_terrain_root)
	_citizens=Node3D.new();_citizens.name="NativeCitizens";add_child(_citizens)
	citizen_view.bind(_citizens,resolver,presenter)
	planned_route_view.bind(self,presentation_ground_height)
	# Preserve established scene/probe accessors as aliases to one owner.
	marker_nodes=citizen_view.markers;visual_nodes=citizen_view.actors;visual_jobs=citizen_view.jobs
	structure_presenter.name="NativeStructureSymbols";add_child(structure_presenter)
	decorative_cover.name="NativeDecorativeCover";add_child(decorative_cover)
	_camera=Camera3D.new();_camera.projection=Camera3D.PROJECTION_ORTHOGONAL;_camera.size=220.0;_camera.far=12000.0;add_child(_camera)
	_focus_camera(Vector3.ZERO)
	var environment:=WorldEnvironment.new();var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#23313a");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e3edf3");env.ambient_light_energy=0.8
	environment.environment=env;add_child(environment)
	var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-60,-30,0);light.light_energy=1.0;add_child(light)
	native_weather.bind(env,light,_camera)
	_build_ui()
	if not resolver.load_catalog():_message("Citizen registry unavailable: "+resolver.error)
	else:_message("Start a canonical native local world or load its checkpoint.")

func set_graphics_preferences(preferences:Dictionary)->void:
	if not Graphics.is_valid(preferences):return
	graphics_requested=Graphics.normalize(preferences)
	auto_graphics.configure(graphics_requested)
	_apply_auto_visual_profile()

func _apply_auto_visual_profile()->void:
	var old_profile:=str(graphics_preferences.profile)
	graphics_preferences=auto_graphics.effective_preferences()
	if is_inside_tree():
		# Native camera spans 3.2 km chunk classes; never use the independent
		# planet's local camera clipping distance here.
		Graphics.apply_preferences(graphics_preferences,get_viewport())
		terrain_stream.set_quality(str(graphics_preferences.profile))
		if _camera!=null:_schedule_cover()
		if old_profile!=graphics_preferences.profile and has_method("refresh_native_visual_quality"):
			call("refresh_native_visual_quality")
		_update_time_caption()

func _observe_auto_quality(now_us:int,eligible:bool)->void:
	if auto_graphics.sample(now_us,eligible):_apply_auto_visual_profile()

func _auto_quality_eligible()->bool:
	return _graphics_focused and not _leaving and not session.last_state.is_empty() and not terrain_nodes.is_empty() and not regional_map.visible and not (is_instance_valid(_leave_dialog) and _leave_dialog.visible)

func _button(parent:Control,label:String,callback:Callable)->Button:
	var b:=Button.new();b.text=label;b.custom_minimum_size.y=48;b.pressed.connect(callback);parent.add_child(b);return b

func _build_ui()->void:
	var layer:=CanvasLayer.new();add_child(layer)
	var root:=Control.new();layer.add_child(root);root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE;root.theme=UITheme.create(false,1.0)
	city_hud=NativeCityHUD.new();city_hud.configure(root)
	var panel:=city_hud
	var setup:HBoxContainer=city_hud.setup_group
	_seed=LineEdit.new();_seed.text="20261227";_seed.placeholder_text="World seed";_seed.custom_minimum_size.x=120;setup.add_child(_seed);city_hud.register_touch(_seed)
	_new_founders=city_hud.button(setup,"New founders",func():start_world(_seed.text,true));_new_founders.name="NativeNewFounders"
	_new_founders.tooltip_text="Start five founders with voluntary settlement and camp-reserve planning enabled. Disable either in Settlement policies."
	_new_founders.add_theme_stylebox_override("normal",UITheme.box(Color("#c5ddce"),UITheme.CITY_BORDER,9,8,5))
	var time_row:HBoxContainer=city_hud.time_group
	_time_toggle=city_hud.button(time_row,"Play",_toggle_native_time,"play");_time_toggle.name="NativeTimeToggle";_time_toggle.custom_minimum_size.x=82
	_advance=city_hud.button(time_row,"+1 day",func():advance_day(),"step");_advance.name="NativeAdvanceDay";_advance.custom_minimum_size.x=112
	_time_speed=OptionButton.new();_time_speed.name="NativeTimeSpeed";_time_speed.custom_minimum_size=Vector2(172,48)
	_time_speed.tooltip_text="Target game-day requests per real second; native work may take longer."
	for label in NativeTime.SPEED_LABELS:_time_speed.add_item(label)
	_time_speed.select(time_controller.speed_index());_time_speed.item_selected.connect(_select_native_speed);time_row.add_child(_time_speed);city_hud.register_touch(_time_speed)
	var view:HBoxContainer=city_hud.view_group
	city_hud.button(view,"Overview",_overview,"overview")
	_inspect=city_hud.button(view,"Inspect",func():inspect_close=true;_follow_selected=true;_camera.size=8.0;refresh_visuals(),"inspect")
	_hud_map=city_hud.button(view,"Map",open_regional_map,"map");_hud_map.name="NativeHUDMap";_hud_map.tooltip_text="Open the native regional terrain map"
	var files:HBoxContainer=city_hud.file_group
	_save=city_hud.button(files,"Save",func():save_world(),"save")
	city_hud.button(files,"Load",func():load_world(),"load")
	city_hud.button(files,"Menu",_request_exit,"menu")
	_time_caption=city_hud.time_label
	_status=city_hud.status_label
	_leave_dialog=ConfirmationDialog.new();_leave_dialog.title="Return to menu?";root.add_child(_leave_dialog)
	_leave_dialog.get_ok_button().text="Leave without saving";_leave_dialog.confirmed.connect(_confirm_leave)
	_save_leave_button=_leave_dialog.add_button("Save & leave",true,"save_leave")
	_leave_dialog.custom_action.connect(func(action:StringName):
		if action==&"save_leave":_save_and_leave())
	management_panel=NativeManagementPanel.new()
	management_panel.configure(root,panel,func():
		if session.last_state.is_empty():return {}
		return {"day":session.last_state.day,"humans":session.last_state.humans,"visible":rows.size(),"sites":settlements.size()})
	var stack:VBoxContainer=management_panel.page(0)
	NativeManagementPanel.heading(stack,"Visible native residents")
	NativeManagementPanel.hint(stack,"Choose a resident to inspect or suggest travel. The citizen may refuse.")
	_resident_list=ItemList.new();_resident_list.custom_minimum_size=Vector2(0,184)
	_resident_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_resident_list.add_theme_constant_override("v_separation",28)
	_resident_list.item_selected.connect(func(index:int):select_citizen(str(_resident_list.get_item_metadata(index))));stack.add_child(_resident_list)
	_detail=Label.new();_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stack.add_child(_detail)
	_detail.visibility_changed.connect(func():
		if _detail.is_visible_in_tree():_refresh_details(false))
	NativeManagementPanel.heading(stack,"Travel suggestion")
	var target:=GridContainer.new();target.columns=2;stack.add_child(target)
	for axis in ["X","Y"]:
		var l:=Label.new();l.text="Target "+axis;target.add_child(l)
		var box:=NativeManagementPanel.spin(target);box.min_value=-32;box.max_value=31;box.step=1
		if axis=="X":_target_x=box
		else:_target_y=box
	_suggest=_button(stack,"Suggest travel (may refuse)",func():suggest_selected(Vector2i(int(_target_x.value),int(_target_y.value))))
	_route_toggle=NativeManagementPanel.toggle(stack,"Show planned route")
	_route_toggle.tooltip_text="Show the selected resident’s planned route"
	_route_toggle.name="NativePlannedRouteToggle"
	_route_toggle.toggled.connect(func(_enabled:bool):_route_query_key.clear();_service_planned_route())
	_route_label=Label.new();_route_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stack.add_child(_route_label)
	_route_label.text="Dashed markers show the actual queued plan, never past occupied steps."
	_route_focus=_button(stack,"View planned destination",_view_planned_destination)
	_route_focus.disabled=true
	_movement_toggle=NativeManagementPanel.toggle(stack,"Replay actual movement")
	_movement_toggle.tooltip_text="Replay the selected resident’s actual committed movement"
	_movement_toggle.name="NativeCommittedMovementToggle"
	_movement_toggle.toggled.connect(func(_enabled:bool):_motion_attempt.clear();_sync_movement_watch())
	_movement_label=Label.new();_movement_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stack.add_child(_movement_label)
	_movement_label.text="Optional actual occupied cells only. Replay is time-compressed; the marker is the current native cell."
	native_society_panel=NativeSocietyPanel.new();stack.add_child(native_society_panel)
	native_society_panel.configure(func():
		var c:=_onboarding_state()
		c["session"]=session
		return c)
	stack=management_panel.page(1)
	NativeManagementPanel.heading(stack,"Settlement policies")
	NativeManagementPanel.hint(stack,"Founding, supply and construction proposals use actual native stocks and voluntary decisions.")
	_autonomy_box=NativeManagementPanel.toggle(stack,"Autonomous founding");_autonomy_box.toggled.connect(toggle_settlement_autonomy)
	_camp_box=NativeManagementPanel.toggle(stack,"Camp reserve planning");_camp_box.toggled.connect(toggle_camp_provisioning)
	NativeManagementPanel.heading(stack,"Visible settlements")
	_site_summary=Label.new();_site_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_site_summary.text="Native settlements unavailable";stack.add_child(_site_summary)
	_site_list=NativeManagementPanel.option(stack);_site_list.item_selected.connect(func(index:int):select_site(str(_site_list.get_item_metadata(index))))
	_site_detail=Label.new();_site_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stack.add_child(_site_detail)
	_site_view_button=_button(stack,"View selected site",func():
		if settlements.has(selected_site_id):focus_native_cell(settlements[selected_site_id].native_cell))
	_camp_stock_button=Button.new();_camp_stock_button.name="OpenNativeCampStocks";_camp_stock_button.text="Camp stock & uses";_camp_stock_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;stack.add_child(_camp_stock_button)
	native_supply_desk=NativeSupplyDesk.new();stack.add_child(native_supply_desk)
	native_supply_desk.configure(func():
		var c:=_onboarding_state()
		c["session"]=session
		c["busy"]=bool(c.get("busy",true)) or _site_receipt_day!=session.last_state.get("day",-2) or _site_receipt_world!=session.world_key
		return c,post_supply_selected,cancel_supply_selected)
	_resource_choice=native_supply_desk.resource_choice
	_supply_amount=native_supply_desk.amount
	_supply_button=native_supply_desk.post_button
	native_construction_desk=NativeConstructionDesk.new();stack.add_child(native_construction_desk)
	native_construction_desk.configure(func():
		var c:=_onboarding_state()
		c["session"]=session
		c["busy"]=bool(c.get("busy",true)) or _site_receipt_day!=session.last_state.get("day",-2) or _site_receipt_world!=session.world_key
		return c,propose_selected,cancel_construction_selected,focus_native_cell)
	_build_button=native_construction_desk.build_button
	native_wellbeing_panel=NativeWellbeingPanel.new();stack.add_child(native_wellbeing_panel)
	native_wellbeing_panel.configure(func():
		var c:=_onboarding_state()
		c["session"]=session
		c["busy"]=bool(c.get("busy",true)) or _site_receipt_day!=session.last_state.get("day",-2) or _site_receipt_world!=session.world_key
		return c,func(message):
		_refresh_site_state();_message(message))
	native_trade_panel=NativeTradePanel.new();stack.add_child(native_trade_panel)
	native_trade_panel.configure(func():
		var c:=_onboarding_state()
		c["session"]=session
		return c,func(message):
		_refresh_site_state();_message(message))
	native_farm_panel=NativeFarmPanel.new();stack.add_child(native_farm_panel)
	native_farm_panel.configure(func():
		var c:=_onboarding_state()
		c["session"]=session
		c["busy"]=bool(c.get("busy",true)) or _site_receipt_day!=session.last_state.get("day",-2) or _site_receipt_world!=session.world_key
		return c,func(message):
		_refresh_site_state();_message(message))
	stack=management_panel.page(2)
	NativeManagementPanel.heading(stack,"Native terrain")
	NativeManagementPanel.hint(stack,"Move the camera to a location and inspect its current native terrain and available raw stock.")
	_button(stack,"Inspect terrain here",inspect_chunk_here)
	_regional_map_button=_button(stack,"Regional map",open_regional_map);_regional_map_button.name="OpenNativeRegionalMap"
	_chunk_detail_label=Label.new();_chunk_detail_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_chunk_detail_label.text="Inspect a native chunk for known terrain and stock.";stack.add_child(_chunk_detail_label)
	_notice=NativeManagementPanel.hint(stack,"Native 100 m tile / 3.2 km chunk classes, streamed near camera. Flat visual surface, no native elevation data. Trees, reeds, grass and stones are decorative terrain cover only, not resources or species. Structure models are symbolic cell diagrams, not surveyed placements or exact building types. Spherical workshop inactive.")
	native_knowledge_panel=NativeKnowledgePanel.new();stack.add_child(native_knowledge_panel)
	native_knowledge_panel.configure(func():
		var c:=_onboarding_state()
		c["session"]=session;c["camera"]=camera_native_cell()
		c["busy"]=bool(c.get("busy",true)) or _site_receipt_day!=session.last_state.get("day",-2) or _site_receipt_world!=session.world_key
		return c,func(message):
		_refresh_site_state();_message(message))
	native_work_panel=NativeWorkPanel.new()
	management_panel.page(3).add_child(native_work_panel)
	native_work_panel.configure(func():
		var c:=_onboarding_state()
		c["session"]=session
		c["busy"]=bool(c.get("busy",true)) or _site_receipt_day!=session.last_state.get("day",-2) or _site_receipt_world!=session.world_key
		return c,func(id):
		var recipe_focus:Control=native_recipe_guide.review_recipe(id)
		if recipe_focus!=null:management_panel.scroll.ensure_control_visible(recipe_focus),func(id):
		var job_focus:Control=native_recipe_guide.review_job(id)
		if job_focus!=null:management_panel.scroll.ensure_control_visible(job_focus),func(message):
		_refresh_site_state();_message(message))
	native_recipe_guide=NativeRecipeGuide.new()
	management_panel.page(3).add_child(native_recipe_guide)
	native_recipe_guide.configure(func():
		return {"session":session,"actor":selected_id,"site":selected_site_id,"busy":pending_step or current_page.get("day",-1)!=session.last_state.get("day",-2) or time_controller.is_advancing() or _leaving},func(message):
		_refresh_site_state();_message(message))
	native_camp_stock_desk=NativeCampStockDesk.new()
	native_camp_stock_desk.configure(root,_camp_stock_button,func():
		var c:=_onboarding_state()
		c["session"]=session
		c["busy"]=bool(c.get("busy",true)) or _site_receipt_day!=session.last_state.get("day",-2) or _site_receipt_world!=session.world_key
		return c,func(id:int):
			if not is_instance_valid(native_recipe_guide):return false
			management_panel.show_page(3)
			var control:Control=native_recipe_guide.review_recipe(id)
			if control==null:return false
			management_panel.scroll.ensure_control_visible(control);return true,
		func(index:int):
			if not is_instance_valid(native_supply_desk) or index<0 or index>=6:return false
			management_panel.show_page(1);native_supply_desk.resource_choice.select(index)
			management_panel.scroll.ensure_control_visible(native_supply_desk.resource_choice);return true)
	native_camp_stock_desk.opened.connect(func():_gestures.reset(true))
	native_camp_stock_desk.closed.connect(func():_gestures.reset(true))
	onboarding_guide=NativeOnboardingGuide.new()
	onboarding_guide.configure(root,panel,management_panel,_onboarding_state,_onboarding_receipts,func(id:String):
		if settlements.has(id) and selected_site_id==id:focus_native_cell(settlements[id].native_cell))
	regional_map.configure(root)
	regional_map.focus_requested.connect(func(cell:Vector2i):focus_native_cell(cell))
	regional_map.closed.connect(func():
		_gestures.reset(true);_show_local_render(true))
	_update_buttons()

func _message(msg:String)->void:
	last_status=msg
	if is_instance_valid(city_hud):city_hud.update_status(msg)
	_update_time_caption()

func _update_time_caption()->void:
	if _time_caption==null:return
	var c:=time_controller.snapshot()
	var labels:={"inactive":"No world","paused":"Paused","running":"Playing","single_day":"Single day","blocked":"Blocked","ended":"Extinction"}
	var text:=str(labels.get(c.mode,"Paused"))
	if c.mode!="inactive":
		text+=" • Completed day %d"%int(c.completed_day)
		text+=" • pending day %d"%(int(c.completed_day)+1) if int(c.pending_days)>0 else " • no pending day"
		var rendered:Variant=current_page.get("day")
		if rendered==null:text+=" • view waiting"
		elif int(rendered)!=int(c.completed_day) or int(c.pending_days)>0:text+=" • view day %d"%int(rendered)
		text+=" • humans %d"%int(session.last_state.get("humans",0))
		if c.mode=="blocked":text+=" • tap Play to retry"
	if auto_graphics.enabled():text+=" • "+auto_graphics.label()
	if is_instance_valid(city_hud):
		city_hud.update_time(str(c.mode),int(c.completed_day),int(c.pending_days),int(session.last_state.get("humans",0)),current_page.get("day"),text,auto_graphics.label() if auto_graphics.enabled() else "")
		_update_hud_stocks()

func _update_hud_stocks()->void:
	if not is_instance_valid(city_hud):return
	var completed:=int(session.last_state.get("day",-1))
	var pending:=int(session.last_state.get("pending_days",0))>0
	var receipt_current:=_site_receipt_world==session.world_key and _site_receipt_day>=0 and not session.last_state.is_empty()
	var key:Array=[session.world_key,selected_site_id,_site_receipt_day,completed,pending,receipt_current,_hud_stock_revision]
	if key==_hud_stock_key:return
	_hud_stock_key=key
	city_hud.update_stock(settlements.get(selected_site_id,{}),_site_receipt_day,completed,pending,receipt_current)

func _select_native_speed(index:int)->void:
	if time_controller.set_speed(index):
		_message("Target: "+NativeTime.SPEED_LABELS[index]+". Native days advance only after their work completes.")

func _pause_native_time(refresh_view:bool=true)->void:
	time_controller.pause()
	if refresh_view and _time_view_dirty and not time_controller.pending():
		_time_view_dirty=false;_refresh_complete()
	_update_buttons()

func _toggle_native_time()->void:
	if time_controller.is_advancing():
		_pause_native_time()
		_message("Paused — pending native work is retained" if time_controller.pending() else "Native time paused")
	elif time_controller.resume():
		_message("Playing at target "+NativeTime.SPEED_LABELS[time_controller.speed_index()])
	else:
		_message("Time cannot play: "+str(time_controller.snapshot().error))
	_update_buttons()

func _update_buttons(force:bool=true)->void:
	if _advance==null:return
	var active:=not session.last_state.is_empty()
	pending_step=active and int(session.last_state.get("pending_days",0))>0
	var stale_view:bool=active and current_page.get("day",-1)!=session.last_state.get("day")
	var busy:bool=pending_step or stale_view
	var ended:bool=active and session.last_state.get("game_over",false) and not pending_step
	# Explicit UI/command paths still force a refresh. The frame path
	# only applies control properties/copies panel context when an actual
	# authoritative receipt or relevant presentation input changed.
	var advancing:=time_controller.is_advancing()
	var key:Array=[session.world_key,session.last_state.get("hash",""),active,pending_step,stale_view,ended,advancing,_leaving,session.last_state.get("day",-1),current_page.get("day",-1),
		selected_id,selected_site_id,settlements.has(selected_site_id),not terrain_nodes.is_empty(),
		_autonomy_box.button_pressed if is_instance_valid(_autonomy_box) else false,_hud_stock_revision,
		auto_graphics.label() if auto_graphics.enabled() else ""]
	if not force and key==_button_view_key:return
	_button_view_key=key;ui_updates_applied+=1
	city_hud.set_active(active)
	_seed.editable=not active and not _leaving
	_new_founders.disabled=active or _leaving
	_advance.disabled=not active or ended or advancing or _leaving
	var advance_caption:="Finish day" if pending_step and not advancing else "+1 day"
	if _advance.text!=advance_caption:_advance.text=advance_caption
	var toggle_caption:="Pause" if advancing else "Play"
	if _time_toggle.text!=toggle_caption:_time_toggle.text=toggle_caption
	city_hud.update_play_icon(_time_toggle,advancing)
	_time_toggle.disabled=not active or ended or _leaving
	_time_speed.disabled=not active or ended or _leaving
	_save.disabled=not active or _leaving
	_update_time_caption()
	_inspect.disabled=selected_id.is_empty()
	_regional_map_button.disabled=not active or terrain_nodes.is_empty()
	_hud_map.disabled=_regional_map_button.disabled
	_suggest.disabled=not active or busy or selected_id.is_empty()
	if _route_toggle!=null:_route_toggle.disabled=not active or selected_id.is_empty()
	if _autonomy_box!=null:
		_autonomy_box.disabled=not active or busy
		_camp_box.disabled=not active or busy or not _autonomy_box.button_pressed
		if is_instance_valid(native_construction_desk) and native_construction_desk.is_visible_in_tree():native_construction_desk.refresh()
		if is_instance_valid(native_supply_desk) and native_supply_desk.is_visible_in_tree():native_supply_desk.refresh()
		_site_view_button.disabled=not active or not settlements.has(selected_site_id)

func _update_marker_presentation()->void:
	if not is_instance_valid(_camera):return
	var scale:=clampf(_camera.size/maxf(1.0,get_viewport().get_visible_rect().size.y),0.001,4.0)
	citizen_view.set_marker_presentation(inspect_close,scale)
	decorative_cover.update_camera_culling(_camera,inspect_close and not regional_map.visible)
	for marker in site_markers.values():
		if is_instance_valid(marker):marker.visible=not inspect_close;marker.pixel_size=scale

func _focus_camera(target:Vector3)->void:
	if _camera==null:return
	_camera_focus=target
	var distance:=maxf(4.0,_camera.size*0.6)
	_camera.position=target+Vector3(0,distance,distance)
	_camera.look_at(target+Vector3(0,0.8,0))
	_update_marker_presentation()
	_camera_view_dirty=true
	if not session.last_state.is_empty():
		_plan_terrain();_reconcile_structures()

func start_world(seed:String,enable_autonomous_camp:bool=false)->Dictionary:
	last_checkpoint_receipt.clear()
	auto_graphics.reset_observation()
	var result:=session.start(seed,enable_autonomous_camp)
	if not result.ok:
		_message("Start failed: "+str(result));return result
	time_controller.bind(session);_time_view_dirty=false;_time_view_elapsed=0.0
	_reset_stream()
	_refresh_complete()
	if enable_autonomous_camp:_message("Five founders arrive without supplies • voluntary camp planning enabled")
	return result

# Native integer cells remain authoritative. Only Godot scene coordinates rebase.
func _presentation_relief()->RefCounted:return null

func presentation_ground_height(x:float,z:float)->float:
	return terrain_stream.ground_height(x,z)

func render_position(cell:Vector2i)->Vector3:
	var p:=native_position(cell-render_origin_cell)
	p.y=presentation_ground_height(p.x,p.z)
	return p

func camera_native_cell()->Vector2i:
	return render_origin_cell+Vector2i(floori(_camera_focus.x/CELL_M),floori(_camera_focus.z/CELL_M))

func _view_origin()->Vector2i:
	var c:=camera_native_cell()
	# Quantize camera queries on 16-cell centres; nearby camera motion does
	# not churn an entire visible citizen page every frame.
	var cx:=floori(float(c.x+8)/16.0)*16
	var cy:=floori(float(c.y+8)/16.0)*16
	return Vector2i(clampi(cx-32,-Session.CELL_LIMIT,Session.CELL_LIMIT-Session.VIEW_SIDE),clampi(cy-32,-Session.CELL_LIMIT,Session.CELL_LIMIT-Session.VIEW_SIDE))

func _cell_in_page(cell:Vector2i)->bool:
	var origin:Vector2i=current_page.get("origin",_view_origin())
	return cell.x>=origin.x and cell.x<origin.x+Session.VIEW_SIDE and cell.y>=origin.y and cell.y<origin.y+Session.VIEW_SIDE

func _rebase_for_cell(cell:Vector2i)->void:
	var relative:=cell-render_origin_cell
	if absi(relative.x)<64 and absi(relative.y)<64:return
	var next:=Vector2i(floori(float(cell.x)/32.0)*32,floori(float(cell.y)/32.0)*32)
	var delta:=next-render_origin_cell
	if not terrain_stream.rebase(next):return
	render_origin_cell=next
	structure_presenter.rebase(next);decorative_cover.rebase(next)
	_camera_focus-=Vector3(float(delta.x)*CELL_M,0,float(delta.y)*CELL_M)
	citizen_view.rebase(next)
	for id in site_markers:
		if settlements.has(id) and is_instance_valid(site_markers[id]):site_markers[id].position=render_position(settlements[id].native_cell)+Vector3(0,6,0)

func focus_native_cell(cell:Vector2i,follow:bool=false)->bool:
	if cell.x< -Session.CELL_LIMIT or cell.x>=Session.CELL_LIMIT or cell.y< -Session.CELL_LIMIT or cell.y>=Session.CELL_LIMIT:return false
	_follow_selected=follow
	_rebase_for_cell(cell)
	_focus_camera(render_position(cell))
	return true

func _plan_terrain()->bool:
	if session.last_state.is_empty():return false
	var rect:=get_viewport().get_visible_rect().size
	var aspect:=rect.x/maxf(1.0,rect.y)
	return terrain_stream.schedule(_camera_focus,_camera.size,aspect)

func _load_terrain()->bool:
	# Initial local view prepares four tiles synchronously as a bounded startup.
	# Every subsequent camera/day stream processes at most one chunk per frame.
	if not _plan_terrain():return false
	var result:=terrain_stream.pump(true)
	return result.ok and not terrain_nodes.is_empty()

func _schedule_cover()->void:
	if session.last_state.is_empty() or session.last_state.get("pending_days",1)>0:return
	# Local chunk nodes only change through the stream's bounded query,
	# removal, reset or rebase. Avoid its metadata sort/string allocation
	# each idle frame; the cover's own receipt validation remains final.
	var focus:=camera_native_cell()
	var profile:=str(graphics_preferences.profile)
	var band:=0;var aspect_bucket:=1
	if session.is_local_terrain() and is_instance_valid(_camera):
		var rect:=get_viewport().get_visible_rect().size
		var context:=NativeCover.view_context(focus,_camera.size,rect.x/maxf(1.0,rect.y))
		focus=context[0];band=context[1];aspect_bucket=context[2]
	var key:Array=[session.world_key,focus,render_origin_cell,profile,terrain_stream.queries,terrain_nodes.size(),band,aspect_bucket]
	if key==_cover_schedule_key:return
	if decorative_cover.schedule(terrain_nodes,session.world_key,focus,render_origin_cell,profile,band,aspect_bucket):
		_cover_schedule_key=key;cover_schedule_calls+=1

func open_regional_map()->bool:
	if session.last_state.is_empty() or terrain_nodes.is_empty():return false
	_gestures.reset(true)
	if not regional_map.open_map(session.world_key,camera_native_cell(),terrain_nodes):return false
	_show_local_render(false);_update_map_markers()
	return true

func _show_local_render(enabled:bool)->void:
	_terrain_root.visible=enabled;_citizens.visible=enabled
	citizen_view.set_local_visible(enabled)
	structure_presenter.visible=enabled;decorative_cover.visible=enabled

func _update_map_markers()->void:
	if not regional_map.visible or session.last_state.get("pending_days",1)>0 or current_page.get("day",-1)!=session.last_state.get("day",-2):return
	var known_sites:Dictionary=settlements if _site_receipt_day==int(current_page.day) and _site_receipt_world==session.world_key else {}
	regional_map.markers(rows,known_sites,int(current_page.day))

func _service_terrain()->void:
	# One shared per-frame native chunk query budget. The map is modal and
	# uses only completed-day native classes, not stock. Local requests wait.
	if regional_map.visible:
		_update_map_markers();regional_map.service(session);return
	if session.last_state.is_empty() or session.last_state.get("pending_days",1)>0:return
	# schedule() and the final successful pump already retire stale tiles.
	# No pending query or explicit detail request means no stream work.
	if terrain_stream.pending.is_empty() and not (_pending_chunk_detail is Vector2i):return
	var result:=terrain_stream.pump()
	if result.get("loaded",0)>0 and not selected_id.is_empty():_refresh_details(false)
	# An explicit terrain detail request shares the same single native chunk
	# query per frame budget; do not duplicate the streaming query.
	elif result.get("loaded",0)==0 and _pending_chunk_detail is Vector2i:
		var c:Vector2i=_pending_chunk_detail;_pending_chunk_detail=null
		chunk_detail=session.chunk(c.x,c.y)
		_show_chunk_detail()

func inspect_chunk_here()->void:
	var cell:=camera_native_cell()
	_pending_chunk_detail=Vector2i(floori(float(cell.x)/32.0),floori(float(cell.y)/32.0))
	if _chunk_detail_label!=null:_chunk_detail_label.text="Waiting for completed-day native chunk receipt…"

func _show_chunk_detail()->void:
	if _chunk_detail_label==null:return
	if not chunk_detail.get("ok",false):
		_chunk_detail_label.text="Native chunk details unavailable.";return
	var names:=["Food","Water","Wood","Stone","Fiber","Medicine"]
	var rows_text:Array[String]=[]
	for i in names.size():rows_text.append("%s %s/%s"%[names[i],chunk_detail.available[i],chunk_detail.capacity[i]])
	var terrain:=int(chunk_detail.get("terrain",0))
	if terrain<1 or terrain>TERRAIN_NAMES.size():
		_chunk_detail_label.text="Unknown native terrain";return
	var traversal:="impassable" if int(chunk_detail.travel_cost)==0 else str(int(chunk_detail.travel_cost))
	var storm:="Storm proxy unavailable" if chunk_detail.get("storm_inundation")==null else "Native storm inundation proxy %d/3"%int(chunk_detail.storm_inundation)
	_chunk_detail_label.text="%s chunk (%d,%d) • day %d
Base travel cost: %s (weather excluded)
%s
Native integer game units (stock/capacity; not kg):
%s"%[TERRAIN_NAMES[terrain-1],int(chunk_detail.x),int(chunk_detail.y),int(chunk_detail.day),traversal,storm,"
".join(rows_text)]

func _reset_stream()->void:
	native_weather.reset()
	_cover_schedule_key.clear();_button_view_key.clear()
	structure_presenter.clear_view();decorative_cover.clear_view();regional_map.reset_world()
	_site_receipt_day=-1;_site_receipt_world=""
	render_origin_cell=Vector2i.ZERO
	current_page={}
	citizen_view.reset_world(session.world_key,render_origin_cell)
	_camera_focus=Vector3.ZERO
	_follow_selected=true
	_camera_view_dirty=true
	chunk_detail.clear();_pending_chunk_detail=null
	if _chunk_detail_label!=null:_chunk_detail_label.text="Inspect a native chunk for known terrain and stock."
	terrain_stream.set_quality(str(graphics_preferences.profile))
	terrain_stream.bind(_terrain_root,session,render_origin_cell)
	var relief:=_presentation_relief()
	terrain_stream.set_relief(relief);citizen_view.set_relief(relief);structure_presenter.set_relief(relief);decorative_cover.set_relief(relief)
	terrain_nodes=terrain_stream.nodes
	_focus_camera(Vector3.ZERO)

func _refresh_complete()->bool:
	if session.last_state.get("pending_days",1)>0:
		pending_step=true;_update_buttons();return false
	pending_step=false
	if _initial_focus_pending:
		_initial_focus_pending=false
		# Check known canonical founder identities directly. A restored actor
		# may be many chunks away; never reset their actual position to origin.
		for id in ["1","2","3","4","5"]:
			var returning:=session.entity_stats(id)
			if returning.ok and int(returning.life)==1:
				selected_id=id
				focus_native_cell(Vector2i(int(returning.cell_x),int(returning.cell_y)),true)
				break
	if chunk_detail.get("ok",false) and chunk_detail.get("day")!=session.last_state.get("day"):
		_pending_chunk_detail=Vector2i(int(chunk_detail.x),int(chunk_detail.y))
	# Follow actual native movement before querying a new completed-day view.
	# The last rendered rectangle is not a limit on authoritative travel.
	if _follow_selected and not selected_id.is_empty():
		var tracked:=session.entity_stats(selected_id)
		if tracked.ok and int(tracked.life)==1:
			focus_native_cell(Vector2i(int(tracked.cell_x),int(tracked.cell_y)),true)
	var page:=session.citizen_page("0",_view_origin())
	if not page.ok:
		_message("Native citizen page unavailable: "+str(page));return false
	current_page=page.duplicate(true)
	rows.clear();raw_rows.clear()
	for raw in page.native_rows:raw_rows[raw.id]=raw
	for row in page.rows:rows[row.entity_id]=row
	var committed:=_capture_completed_movement(int(page.day))
	var observed_moves:=citizen_view.observe_completed_page(session.world_key,int(page.day),rows,committed)
	if not rows.has(selected_id):selected_id="" if rows.is_empty() else str(rows.keys()[0])
	if terrain_nodes.is_empty() and not _load_terrain():
		_message("Native terrain unavailable");return false
	_plan_terrain()
	_resident_list.clear()
	for id in rows:
		var r:Dictionary=rows[id];var raw:Dictionary=raw_rows[id]
		var i:=_resident_list.add_item("%s  ·  %dy  ·  (%d,%d)"%[r.display_name,int(raw.age),r.native_cell.x,r.native_cell.y]);_resident_list.set_item_metadata(i,id)
		if id==selected_id:_resident_list.select(i)
	refresh_visuals(observed_moves);_refresh_details();_refresh_site_state()
	_camera_view_dirty=current_page.get("origin")!=_view_origin()
	_time_view_dirty=false;_time_view_elapsed=0.0
	_message("Completed-day native view • %d represented, %d unsupported%s"%[rows.size(),page.unsupported.size()," • page limited" if page.next!="0" else ""])
	_update_buttons();return true

func _refresh_details(update_target:bool=true)->void:
	if _detail==null:return
	if time_controller.pending() or current_page.get("day",-1)!=session.last_state.get("day",-2):
		_detail.text="Resident profile waits for a completed native day."
		return
	if selected_id.is_empty() or not rows.has(selected_id):
		_detail.text="No supported living citizen visible.";return
	var r:Dictionary=rows[selected_id]
	if _detail.is_visible_in_tree():
		var profile:=session.resident_profile(selected_id)
		var cell:Vector2i=r.native_cell
		var native_chunk:=Vector2i(floori(float(cell.x)/32.0),floori(float(cell.y)/32.0))
		var terrain:="Unknown"
		if terrain_nodes.has(native_chunk):terrain=TERRAIN_NAMES[int(terrain_nodes[native_chunk].get_meta("native_terrain"))-1]
		_detail.text=NativeResidentInspector.describe(raw_rows.get(selected_id,{}),profile,terrain)
		var motion_note:=citizen_view.motion_caption(selected_id)
		if not motion_note.is_empty():_detail.text+="\n"+motion_note
	if update_target:
		_target_x.min_value=maxi(-Session.CELL_LIMIT,r.native_cell.x-64);_target_x.max_value=mini(Session.CELL_LIMIT-1,r.native_cell.x+64)
		_target_y.min_value=maxi(-Session.CELL_LIMIT,r.native_cell.y-64);_target_y.max_value=mini(Session.CELL_LIMIT-1,r.native_cell.y+64)
		_target_x.value=r.native_cell.x;_target_y.value=r.native_cell.y

func select_citizen(id:String)->bool:
	if not rows.has(id):return false
	if selected_id!=id:_discard_movement_watch()
	selected_id=id;_follow_selected=true;refresh_visuals();_refresh_details();_sync_movement_watch();_update_buttons();return true

func _free_visuals()->void:
	_discard_movement_watch()
	citizen_view.clear_world()
	planned_route_receipt.clear();_route_query_key.clear();planned_route_view.clear_view()

func refresh_visuals(observed_moves:Dictionary={},follow_camera:bool=true)->void:
	if _citizens==null or current_page.is_empty() or current_page.get("world_key")!=session.world_key:return
	var focus:Vector2i=rows[selected_id].native_cell if rows.has(selected_id) else camera_native_cell()
	citizen_view.reconcile(rows,session.world_key,int(current_page.day),selected_id,focus,inspect_close,str(graphics_preferences.profile),APPEARANCE_NAMESPACE,observed_moves)
	_update_marker_presentation()
	if follow_camera and _follow_selected and rows.has(selected_id):focus_native_cell(rows[selected_id].native_cell,true)

func refresh_native_visual_quality()->void:
	# Optional effective Auto quality hook; presentation-only. Pending/stale
	# pages retain their last checked appearance until the next completed page.
	if _leaving or session.last_state.is_empty() or time_controller.pending() or current_page.get("day",-1)!=session.last_state.get("day",-2):return
	refresh_visuals({},false)

func _service_visuals()->void:
	# Drain the single immutable pack request even while the map is modal.
	# Never instantiate a hidden or superseded completed-day view.
	if visual_jobs.is_empty() and presenter.pending.is_empty():return
	var allow_spawn:bool=not _leaving and not regional_map.visible and not current_page.is_empty() and current_page.get("world_key")==session.world_key and current_page.get("day",-1)==session.last_state.get("day",-2)
	citizen_view.service(allow_spawn)

func _handle_native_time_result(result:Dictionary)->void:
	if not result.get("performed",false):return
	pending_step=time_controller.pending()
	if not result.get("ok",false):
		_message("Time stopped: "+str(result.get("reason","Native step failed")))
	elif result.get("completed",false):
		# At high target rates, coalesce costly citizen-model rebuilds. The
		# displayed page is still an exact completed-day snapshot, labelled.
		_time_view_dirty=true
		if not time_controller.is_automatic():
			_time_view_dirty=false;_refresh_complete()
		else:_message("Completed native day; refreshing the view shortly")
	else:_message("Working on pending native day — bounded slice %d"%int(result.get("work",0)))
	_update_buttons()

func advance_day(budget:int=32)->Dictionary:
	# Legacy diagnostic callers may request up to the ABI limit (512);
	# this mobile presentation still caps every slice at 32 work items.
	if budget<1 or budget>Session.MAX_BUDGET or _leaving:return {"ok":false,"reason":"Invalid budget or leaving"}
	_sync_movement_watch()
	var result:=time_controller.single_day(mini(budget,NativeTime.MAX_BUDGET))
	if not result.get("ok",false) and not result.get("performed",false):_message("Advance blocked: "+str(result.get("reason","Unavailable")))
	_handle_native_time_result(result)
	return result

func _process(delta:float)->void:
	if auto_graphics.enabled():_observe_auto_quality(Time.get_ticks_usec(),_auto_quality_eligible())
	if _leaving:return
	_sync_movement_watch()
	if is_finite(delta) and delta>=0:_time_view_elapsed=minf(TIME_VIEW_INTERVAL,_time_view_elapsed+minf(delta,TIME_VIEW_INTERVAL))
	if time_controller.is_advancing():
		_handle_native_time_result(time_controller.tick(delta))
	if not session.last_state.is_empty() and session.last_state.get("pending_days",1)==0:
		if _camera_view_dirty:
			_camera_view_dirty=false
			if current_page.get("origin")!=_view_origin():_refresh_complete()
		if _time_view_dirty and (not time_controller.is_automatic() or _time_view_elapsed>=TIME_VIEW_INTERVAL):
			_time_view_dirty=false
			if not _refresh_complete():time_controller.pause()
	_service_terrain()
	_service_planned_route()
	_service_native_weather()
	_schedule_cover()
	# Mapped canopy construction is cosmetic. Pause its bounded work while
	# the actual native day is pending or the global map hides local scene.
	if not session.is_local_terrain() or (session.last_state.get("pending_days",0)==0 and not regional_map.visible):
		decorative_cover.service()
	decorative_cover.update_camera_culling(_camera,inspect_close and not regional_map.visible)
	_service_visuals()
	if session.last_state.get("pending_days",1)>0 or current_page.get("day",-1)!=session.last_state.get("day",-2) or not _graphics_focused:
		citizen_view._cancel_actual_replay()
	else:citizen_view.service_actual_replay(delta)
	structure_presenter.service()
	_update_buttons(false)

## Presentation subscription is one selected resident only. No simulation
## writes and no repeated polling while the same watch is already armed.
func _discard_movement_watch()->void:
	if session!=null and not _motion_watch_id.is_empty() and _motion_watch_world==session.world_key:
		session.observe_movement("0") # clearing is safe even mid-day
	_motion_watch_id="";_motion_watch_world="";_motion_attempt.clear()
	citizen_view.discard_actual_traces()

func _motion_note(text:String)->void:
	if is_instance_valid(_movement_label) and _movement_label.text!=text:_movement_label.text=text

func _sync_movement_watch()->void:
	if not is_instance_valid(_movement_toggle) or session==null:return
	if not _motion_watch_world.is_empty() and _motion_watch_world!=session.world_key:_discard_movement_watch()
	if not _movement_toggle.button_pressed or not _graphics_focused or _leaving or session.last_state.is_empty() or not rows.has(selected_id):
		if not _motion_watch_id.is_empty():_discard_movement_watch()
		if not _movement_toggle.button_pressed:_motion_note("Optional actual occupied cells only. Replay is time-compressed; the marker is the current native cell.")
		else:_motion_note("Actual movement replay waits for a selected living resident on the visible native view.")
		return
	if not _motion_watch_id.is_empty() and _motion_watch_id!=selected_id:_discard_movement_watch()
	if _motion_watch_id==selected_id and _motion_watch_world==session.world_key:return
	if _motion_unsupported_world==session.world_key:
		_motion_note("Exact actual movement observer unavailable in this native build. Normal observed animation remains.")
		return
	if regional_map.visible or session.last_state.get("pending_days",1)>0 or current_page.get("day",-1)!=session.last_state.get("day",-2):return
	var attempt:Array=[session.world_key,int(session.last_state.day),selected_id]
	if attempt==_motion_attempt:return
	_motion_attempt=attempt
	var r:=session.observe_movement(selected_id)
	if r.ok:
		_motion_watch_world=session.world_key;_motion_watch_id=selected_id
		_motion_note("Watching actual committed steps for this resident. Next adjacent completed day may replay the observed movement.")
	elif r.get("supported",true)==false:
		_motion_unsupported_world=session.world_key
		_motion_note("Exact actual movement observer unavailable in this native build. Normal observed animation remains.")
	else:_motion_note("Actual movement watch unavailable for this resident on the current native day.")

func _capture_completed_movement(day:int)->Dictionary:
	if not is_instance_valid(_movement_toggle) or not _movement_toggle.button_pressed or not _graphics_focused or regional_map.visible or _motion_watch_id!=selected_id or _motion_watch_world!=session.world_key or not rows.has(selected_id) or not citizen_view.can_observe_committed(session.world_key,day,selected_id):return {}
	var r:=session.committed_movement(selected_id)
	if not r.ok or r.cells.back()!=rows[selected_id].native_cell:
		_motion_note("No matching completed native movement receipt. No path is reconstructed.")
		return {}
	if r.cells.size()==1:_motion_note("Observed completed native day %d: no committed movement."%day)
	else:_motion_note("Observed completed native day %d: %d actual adjacent steps. Time-compressed replay on a retained rig only; the marker is current."%[day,r.cells.size()-1])
	return r

## One immutable native local-weather query per completed day/chunk/session.
## Map/pending work hides the effect; no climate is inferred if bridge lacks it.
func _service_native_weather(view_shown:bool=true)->void:
	if not is_instance_valid(_camera) or not is_instance_valid(city_hud):return
	var cell:=camera_native_cell()
	var chunk:=Vector2i(floori(float(cell.x)/32.0),floori(float(cell.y)/32.0))
	var day:=int(session.last_state.get("day",-1))
	var ready:bool=not session.last_state.is_empty() and session.last_state.get("pending_days",1)==0 and current_page.get("day",-2)==day
	if native_weather.service(session.weather_chunk,session.world_key,day,chunk,ready,view_shown and not regional_map.visible and _graphics_focused,graphics_preferences.profile,int(current_page.get("day",-1)),session.local_terrain_hash):
		city_hud.update_weather(native_weather.description)

## No polling at maximum detail: at most one read for changed selected
## id/day/state hash, and none while days are pending or the map is modal.
func _service_planned_route()->void:
	if not is_instance_valid(_route_toggle) or not is_instance_valid(_route_label):return
	if not _route_toggle.button_pressed:
		planned_route_receipt.clear();_route_query_key.clear()
		_route_label.text="Dashed markers show the actual queued plan, never past occupied steps."
		_route_focus.disabled=true;planned_route_view.present({},render_origin_cell,terrain_nodes,Vector2i.ZERO,false);return
	if session.last_state.is_empty() or session.last_state.get("pending_days",1)>0 or current_page.get("day",-1)!=session.last_state.get("day",-2) or not rows.has(selected_id) or _leaving:
		planned_route_receipt.clear();_route_query_key.clear()
		_route_label.text="Planned route waits for a selected resident on a completed native day."
		_route_focus.disabled=true;planned_route_view.present({},render_origin_cell,terrain_nodes,Vector2i.ZERO,false);return
	if regional_map.visible:
		planned_route_view.present({},render_origin_cell,terrain_nodes,Vector2i.ZERO,false);return
	var key:Array=[session.world_key,int(session.last_state.day),str(session.last_state.hash),selected_id]
	if key!=_route_query_key:
		_route_query_key=key
		var r:=session.planned_route(selected_id)
		planned_route_receipt=r if r.get("ok",false) and r.current==rows[selected_id].native_cell else {}
		if planned_route_receipt.is_empty():
			_route_label.text="Exact native queued-route receipt unavailable. Existing resident profile may still show the current destination."
		elif planned_route_receipt.cells.is_empty():
			_route_label.text="No queued local route on this completed native day. This does not say where the resident previously walked."
		else:
			var destination:Vector2i=planned_route_receipt.destination
			_route_label.text="Queued local plan: %d cells (%s m) to (%d, %d). May be replanned or abandoned. Dashed line is not traveled history."%[planned_route_receipt.cells.size(),str(planned_route_receipt.cells.size()*100),destination.x,destination.y]
		_route_focus.disabled=planned_route_receipt.is_empty() or planned_route_receipt.get("destination")==null
	planned_route_view.present(planned_route_receipt,render_origin_cell,terrain_nodes,camera_native_cell(),true)

func _view_planned_destination()->void:
	if planned_route_receipt.is_empty() or session.last_state.get("pending_days",1)>0 or planned_route_receipt.get("world_key")!=session.world_key or planned_route_receipt.get("state_hash")!=session.last_state.get("hash") or planned_route_receipt.get("id")!=selected_id:return
	if planned_route_receipt.get("destination") is Vector2i:
		focus_native_cell(planned_route_receipt.destination,false)

func suggest_selected(cell:Vector2i)->Dictionary:
	var result:=session.offer_travel(selected_id,cell)
	if result.ok:_refresh_details(false)
	var reply:int=int(result.get("reply",0))
	_message("Travel suggestion: "+TRAVEL_REPLIES[reply if reply>=0 and reply<TRAVEL_REPLIES.size() else 0]+" (not a forced move)" if result.ok else "Travel suggestion rejected: "+str(result))
	return result

func save_world(directory:String=ProjectSettings.globalize_path("user://native_canonical"))->Dictionary:
	last_checkpoint_receipt.clear()
	auto_graphics.reset_observation()
	_pause_native_time(false)
	if _leaving:return {"ok":false,"reason":"Already leaving"}
	var r:=session.save_checkpoint(directory)
	var state:=session.last_state
	if r.get("ok",false) and (r.get("hash")!=state.get("hash") or r.get("day")!=state.get("day") or r.get("pending_days")!=state.get("pending_days")):
		r={"ok":false,"reason":"Native checkpoint receipt mismatch"}
	if r.ok:last_checkpoint_receipt={"generation":str(r.generation),"day":int(r.day),"pending_days":int(r.pending_days),"hash":str(r.hash)}
	_message("Saved completed day %d%s; time paused"%[int(r.day)," with pending native work" if int(r.pending_days)>0 else ""] if r.ok else "Native checkpoint failed: "+str(r))
	return r

func load_world(directory:String=ProjectSettings.globalize_path("user://native_canonical"))->Dictionary:
	auto_graphics.reset_observation()
	_pause_native_time(false)
	if _leaving:return {"ok":false,"reason":"Already leaving"}
	var r:=session.load_checkpoint(directory)
	if not r.ok:
		_message("Native restore failed; previous world paused: "+str(r));return r
	time_controller.bind(session);_time_view_dirty=false;_time_view_elapsed=0.0
	_free_visuals()
	rows.clear();raw_rows.clear();selected_id=""
	_reset_stream()
	_initial_focus_pending=true
	for marker in site_markers.values():
		if is_instance_valid(marker):marker.get_parent().remove_child(marker);marker.queue_free()
	site_markers.clear();settlements.clear();selected_site_id="";_tracked_task=""
	_resident_list.clear();_detail.text="";_site_list.clear();_site_detail.text="";_site_summary.text="Awaiting completed native day"
	pending_step=int(session.last_state.pending_days)>0
	if not pending_step:_refresh_complete()
	else:_message("Restored pending native day, paused — Finish day or Play to resume")
	_update_buttons();return r


func _overview()->void:
	inspect_close=false;_follow_selected=true;_camera.size=220.0;refresh_visuals()
	if selected_id.is_empty():focus_native_cell(Vector2i.ZERO)
		
func _confirm_leave()->void:
	if _leaving:return
	_pause_native_time(false);_leaving=true
	exit_requested.emit()

func _save_and_leave(directory:String=ProjectSettings.globalize_path("user://native_canonical"))->void:
	var r:=save_world(directory)
	if r.get("ok",false):
		_leave_dialog.hide();_confirm_leave()
	else:
		_leave_dialog.dialog_text="Checkpoint failed. Your native world is still open and paused. Retry saving or cancel."
		_leave_dialog.popup_centered()

func _request_exit()->void:
	if regional_map.visible:regional_map.close_map();return
	if not is_instance_valid(_leave_dialog) or _leaving:return
	_pause_native_time(false)
	var c:=time_controller.snapshot()
	_save_leave_button.disabled=c.mode=="inactive"
	_leave_dialog.dialog_text="No native world is active." if c.mode=="inactive" else "Completed day %d%s. Save & leave preserves the exact native checkpoint. Leave without saving discards changes since the last checkpoint."%[int(c.completed_day)," (next day pending)" if int(c.pending_days)>0 else ""]
	_leave_dialog.popup_centered()

func _input(event:InputEvent)->void:
	if is_instance_valid(native_camp_stock_desk) and native_camp_stock_desk.visible:return
	if regional_map.visible:return
	_gestures.observe(event)

func _unhandled_input(event:InputEvent)->void:
	if is_instance_valid(native_camp_stock_desk) and native_camp_stock_desk.visible:return
	if regional_map.visible:return
	if _camera==null or (is_instance_valid(_leave_dialog) and _leave_dialog.visible):return
	var gesture:=_gestures.accept(event)
	if gesture.is_empty():return
	get_viewport().set_input_as_handled()
	if gesture.has("tap"):
		var nearest:=""
		var distance:=30.0
		for id in rows:
			var pos:=render_position(rows[id].native_cell)
			if _camera.is_position_behind(pos):continue
			var d:=_camera.unproject_position(pos).distance_to(gesture.tap)
			if d<distance or (is_equal_approx(d,distance) and (nearest.is_empty() or str(id)<nearest)):
				nearest=str(id);distance=d
		if not nearest.is_empty():select_citizen(nearest)
		return
	var pan:Vector2=gesture.get("pan",Vector2.ZERO)
	var factor:float=gesture.get("factor",1.0)
	if not pan.is_finite() or not is_finite(factor) or factor<=0.0:return
	var old:=_camera.size
	_camera.size=clampf(old*factor,8.0,1800.0)
	var metres_per_screen_pixel:float=(old+_camera.size)*0.5/maxf(1.0,get_viewport().get_visible_rect().size.y)
	_camera_focus.x=clampf(_camera_focus.x-clampf(pan.x,-4096,4096)*metres_per_screen_pixel,float(-Session.CELL_LIMIT-render_origin_cell.x)*CELL_M,float(Session.CELL_LIMIT-render_origin_cell.x)*CELL_M-1.0)
	_camera_focus.z=clampf(_camera_focus.z-clampf(pan.y,-4096,4096)*metres_per_screen_pixel,float(-Session.CELL_LIMIT-render_origin_cell.y)*CELL_M,float(Session.CELL_LIMIT-render_origin_cell.y)*CELL_M-1.0)
	if pan!=Vector2.ZERO:_follow_selected=false
	_rebase_for_cell(camera_native_cell())
	_focus_camera(_camera_focus)
	if inspect_close and (not _follow_selected or _camera.size>14.0):
		inspect_close=false;refresh_visuals()

func _notification(what:int)->void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		_graphics_focused=false;auto_graphics.reset_observation()
		_discard_movement_watch()
		_gestures.reset(true);regional_map.cancel_gestures()
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_IN,NOTIFICATION_APPLICATION_FOCUS_IN,NOTIFICATION_APPLICATION_RESUMED]:
		_graphics_focused=true;auto_graphics.reset_observation()
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and time_controller.is_active():
		_pause_native_time(false);_message("Native time paused for application background")
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_instance_valid(native_camp_stock_desk) and native_camp_stock_desk.visible:native_camp_stock_desk.close_desk()
		elif regional_map.visible:regional_map.close_map()
		elif is_instance_valid(city_hud) and city_hud.close_details():pass
		elif is_instance_valid(onboarding_guide) and onboarding_guide.is_open():onboarding_guide.close_guide()
		elif is_instance_valid(management_panel) and management_panel.panel.visible:management_panel.close_drawer()
		else:_request_exit()
# Onboarding projection only: copied state and bounded idle-day read receipts.
func _onboarding_state()->Dictionary:
	if session.last_state.is_empty():return {}
	var state:=session.last_state
	var site:Dictionary=settlements.get(selected_site_id,{}).duplicate(true)
	var actor:Dictionary=rows.get(selected_id,{})
	var raw:Dictionary=raw_rows.get(selected_id,{})
	var actor_here:bool=not actor.is_empty() and not site.is_empty() and int(raw.get("age",0))>=18 and actor.get("native_cell") == site.get("native_cell")
	var busy:bool=pending_step or int(state.get("pending_days",0))>0 or current_page.get("day",-1)!=state.get("day",-2) or time_controller.is_advancing() or _leaving
	return {"world":session.world_key,"hash":state.get("hash",""),"day":int(state.get("day",0)),"humans":int(state.get("humans",0)),"game_over":bool(state.get("game_over",false)),"busy":busy,"site":site,"actor_here":actor_here,"actor_id":selected_id,"tracked":_tracked_task}

func _onboarding_receipts()->Dictionary:
	var view:=_onboarding_state()
	if view.is_empty() or view.busy:return {}
	var data:Dictionary={"policy":session.autonomy_status()}
	if not _tracked_task.is_empty():data["supply"]=session.supply_status(_tracked_task)
	if view.site.get("shelter",false):
		var recipes:=session.recipes_native()
		if recipes.get("ok",false) and recipes.rows.size()==17:data["hand_tool"]=recipes.rows[0].duplicate(true)
		var jobs:=session.processing_page(0,20)
		if jobs.get("ok",false):
			for job in jobs.rows:
				if job.site==selected_site_id and int(job.recipe)==0 and int(job.state)==1:data["hand_tool_job"]=job.duplicate(true)
	return data


func _resource_text(items:Array)->String:
	var values:Array[String]=[]
	for item in items:
		if item.native_amount>0:values.append("%s %d"%[item.label,int(item.native_amount)])
	return ", ".join(values) if not values.is_empty() else "none"

func _reconcile_structures()->void:
	if session.last_state.is_empty() or session.last_state.get("pending_days",1)>0:return
	# Reconcile only the completed-day receipt, never a half-processed day.
	if current_page.get("day",-1)!=session.last_state.get("day"):return
	structure_presenter.reconcile(settlements,session.world_key,int(session.last_state.day),camera_native_cell(),render_origin_cell,_camera.size)

func _refresh_site_state()->void:
	if _site_list==null:return
	var policy:=session.autonomy_status();var page:=session.settlement_page()
	if not policy.ok or not page.ok:
		_site_receipt_day=-1;_site_receipt_world=""
		structure_presenter.clear_view()
		_site_detail.text="Native settlement data unavailable.";return
	_site_receipt_day=int(page.day);_site_receipt_world=str(page.world_key)
	_autonomy_box.set_pressed_no_signal(policy.autonomy)
	_camp_box.set_pressed_no_signal(policy.camp_reserves)
	settlements.clear()
	for row in page.rows:settlements[row.id]=row
	if not settlements.has(selected_site_id):selected_site_id="" if settlements.is_empty() else str(settlements.keys()[0])
	_site_list.clear()
	for id in settlements:
		var row:Dictionary=settlements[id]
		_site_list.add_item("%s (%d residents)"%[row.name,int(row.members)])
		var index:=_site_list.item_count-1;_site_list.set_item_metadata(index,id)
		if id==selected_site_id:_site_list.select(index)
	for node in site_markers.values():
		if is_instance_valid(node):
			node.get_parent().remove_child(node);node.queue_free()
	site_markers.clear()
	for id in settlements:
		var row:Dictionary=settlements[id];var cell:Vector2i=row.native_cell
		if not _cell_in_page(cell):continue
		var marker:=Label3D.new();marker.position=render_position(cell)+Vector3(0,6,0);marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;marker.pixel_size=0.08
		marker.modulate=Color("#f1d5a1");marker.outline_size=3;marker.font_size=24
		var labels:Array[String]=[]
		if row.shelter:labels.append("shelter")
		if row.storage:labels.append("storage")
		if row.project>0:labels.append("%s %d/%d"%["shelter work" if row.project==1 else "storage work",int(row.work),int(row.required)])
		marker.text="%s • %s"%[row.name," · ".join(labels) if not labels.is_empty() else "camp"]
		marker.set_meta("native_settlement_id",id);_citizens.add_child(marker);site_markers[id]=marker
	_update_marker_presentation()
	_site_summary.text="Sites: %d occupied, %d vacant, %d abandoned%s"%[int(policy.occupied),int(policy.vacant),int(policy.abandoned)," (first 50 shown)" if page.next!=0 else ""]
	_reconcile_structures()
	_refresh_site_detail();_update_buttons()

func _refresh_site_detail()->void:
	_hud_stock_revision+=1
	if _site_detail==null:return
	if not settlements.has(selected_site_id):
		_site_detail.text="No native camp yet. Founders may gather, survive and choose a site independently; founding is not guaranteed.";return
	var row:Dictionary=settlements[selected_site_id]
	var text:="Cell (%d,%d) • %s\nNative stocks: %s\nShelter: %s • Storage: %s"%[row.native_cell.x,row.native_cell.y,"autonomously founded" if row.autonomous else "native registered site",_resource_text(row.resources.rows),"built" if row.shelter else "not built","built" if row.storage else "not built"]
	if row.project>0:text+="\nNative %s project: %d/%d work"%["shelter" if row.project==1 else "storage",int(row.work),int(row.required)]
	if not _tracked_task.is_empty():
		var task:=session.supply_status(_tracked_task)
		if task.ok and task.site==selected_site_id:text+="\nLatest supply: %d/%d, workers %d, state %d"%[int(task.progress),int(task.required),int(task.workers),int(task.state)]
	_site_detail.text=text

func select_site(id:String)->bool:
	if not settlements.has(id):return false
	selected_site_id=id;_refresh_site_detail();_update_buttons();return true

func toggle_settlement_autonomy(enabled:bool)->Dictionary:
	var r:=session.set_settlement_autonomy(enabled)
	_refresh_site_state()
	_message("Native settlement autonomy "+("enabled" if enabled else "disabled")+"; founding still voluntary" if r.ok else "Native autonomy refused: "+str(r));return r

func toggle_camp_provisioning(enabled:bool)->Dictionary:
	var r:=session.set_camp_provisioning(enabled)
	_refresh_site_state()
	_message("Native personal reserve planning "+("enabled" if enabled else "disabled")+"; no resource grant" if r.ok else "Native provisioning refused: "+str(r));return r

func post_supply_selected(resource:int,amount:int,priority:int=60)->Dictionary:
	var r:=session.propose_supply(selected_id,selected_site_id,resource,amount,priority)
	if r.ok:
		_tracked_task=r.task
		if is_instance_valid(native_supply_desk):native_supply_desk.record_task(session.world_key,r.task,selected_site_id,resource)
		_refresh_site_state()
	_message("Native supply task posted; workers choose whether to help" if r.ok else "Supply proposal rejected: "+str(r));return r

func cancel_supply_selected(task:String)->Dictionary:
	var r:=session.cancel_supply(selected_id,task)
	if r.ok:_refresh_site_state()
	_message("Native supply request cancelled; delivered stock remains communal." if r.ok else "Native cancellation refused: "+str(r))
	return r

func propose_selected(kind:int)->Dictionary:
	var r:=session.propose_build(selected_id,selected_site_id,kind)
	if r.ok:_refresh_site_state()
	_message("Native construction proposed; material escrow and voluntary labor required" if r.ok else "Construction proposal rejected: "+str(r));return r
func cancel_construction_selected()->Dictionary:
	var r:=session.cancel_construction(selected_id,selected_site_id)
	if r.ok:_refresh_site_state()
	_message("Native construction cancelled; reserved materials returned." if r.ok else "Native construction cancellation refused: "+str(r));return r

func _exit_tree()->void:
	_discard_movement_watch()
	planned_route_view.release_tree()
	_gestures.reset(true)
	# ResourceLoader owns one asynchronous citizen pack request. Drain it on
	# scene teardown, just like the spherical preview, so a fast transition
	# cannot leak a completed but unclaimed RefCounted resource.
	if not presenter.pending.is_empty():
		var path:String=presenter.pending
		if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
		presenter.pending=""
	citizen_view.release_tree()
	presenter.clear_cache()
	terrain_stream.release_tree()
	time_controller.bind(null)
	session=null
