class_name OriginFallRecipeBookPanel
extends PanelContainer
const ThermalClothing=preload("res://game/scripts/city_thermal_clothing.gd")
const DependencyPanel=preload("res://game/scripts/recipe_dependency_panel.gd")
const Workflow=preload("res://game/scripts/recipe_workflow.gd")
const SupplyCoverage=preload("res://game/scripts/city_resource_supply_coverage.gd")
const RecipeReferenceStatus=preload("res://game/scripts/recipe_reference_status.gd")
const UITheme=preload("res://game/ui/workbench_theme.gd")
## Browsable reference for the entire independent catalog including locked
## content. Read-only; never grants tech, stock, station or production rights.
const AssetGroups=preload("res://game/scripts/settlement_asset_categories.gd")
const AssetArt=preload("res://game/ui/colony_art.gd")
const OptionalProfiles=preload("res://game/scripts/optional_content_profiles.gd")
const PAGE_SIZE:=50
var catalog
var construction_catalog
var asset_catalog
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const Connections=preload("res://game/scripts/asset_connections.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
var mode:OptionButton
var search:LineEdit
var list:ItemList
var page_label:Label
var detail:RichTextLabel
var prev:Button
var next:Button
var _all_resources:Array[Dictionary]=[]
var _workflow=Workflow.new()
var _supply
var _production
var _context:Callable
var _wildlife_rows:Callable
var era_filter:OptionButton
var station_filter:OptionButton
var category_filter:OptionButton
var connection_filter:OptionButton
var optional_pack_filter:OptionButton
var _optional_members:Dictionary={}
var _connection_row:HBoxContainer
var _asset_link_row:HBoxContainer
var _asset_resource_picker:OptionButton
var _asset_resource_button:Button
var _resource_reselect:=false
var _asset_build_button:Button
signal asset_build_requested(asset_id:String)
signal asset_transport_requested(asset_id:String)

var _asset_group:=""
var _asset_group_scroll:ScrollContainer
var _asset_group_buttons:Array[Button]=[]
var _asset_group_icons_enabled:=false
var workflow_row:HBoxContainer
var gather_choices:OptionButton
var gather_button:Button
var station_choices:OptionButton
var station_button:Button
var _gather_reselect:=false
var _station_reselect:=false
signal gathering_requested(resource_id:String)
signal recipe_workshop_requested(instance_id:String,recipe_id:String)
signal layout_requested
var _all_assets:Array[Dictionary]=[]
var _asset_kinds:Dictionary={}
var _asset_rows_loaded:=false
var _resource_rows_loaded:=false
var _recipe_rows_loaded:=false
var _needs_filter:=true
var _filtered:Array[Dictionary]=[]
var _page:=0
var timer:Timer
var selected_id:=""
var ready_ui:=false
const ResourceVisuals=preload("res://game/scripts/resource_visuals.gd")
var visuals
var icon:TextureRect
var _icon_asset_id:=""
var _icon_group:=""
var _icon_resources:Array[String]=[]
var dependency:VBoxContainer
var dependency_button:Button
var browser_scroll:ScrollContainer
var _browser:VBoxContainer
var _header_title:Label
var _close_button:Button
var _touch_style:=Vector2.ZERO

func _init(icon_source=null)->void:
	visuals=icon_source if icon_source!=null else ResourceVisuals.new()

func _release_icon()->void:
	if not is_instance_valid(icon):return
	icon.texture=null;icon.tooltip_text="";icon.hide()

func _reset_icon_selection()->void:
	_icon_asset_id="";_icon_group="";_icon_resources.clear();_release_icon()

func _refresh_selected_icon()->void:
	_release_icon()
	if not is_instance_valid(icon) or selected_id.is_empty():return
	if not _icon_asset_id.is_empty():
		icon.texture=visuals.asset_icon(_icon_asset_id)
		if icon.texture==null and mode.selected==2:
			# Reuse the exact same preview policy as the actual building
			# catalog, loading at most the selected exterior card.
			icon.texture=AssetArt.picture(_icon_asset_id)
			if icon.texture!=null:icon.tooltip_text="Building design preview"
	if icon.texture==null:
		for resource in _icon_resources:
			var tex:Texture2D=visuals.resource_icon(resource)
			if tex!=null:icon.texture=tex;break
	if icon.texture==null and not _icon_group.is_empty():
		icon.texture=AssetArt.icon(_icon_group)
		icon.tooltip_text="Category symbol; individual appearance not loaded"
	icon.visible=icon.texture!=null

func _icon_visibility_changed()->void:
	# Persist selected IDs only. Reopening restores the icon without rebuilding
	# rich text, re-filtering, changing page/selection or resetting scroll.
	if not is_visible_in_tree():_release_icon()
	elif is_instance_valid(icon) and icon.texture==null:_refresh_selected_icon()

func bind(data)->void:
	# The guide is optional. Do not eagerly traverse all 2,368 resource
	# records and 461 recipe definitions on every world-launch request.
	catalog=data
	_supply=SupplyCoverage.new(data)
	if is_instance_valid(dependency):dependency.model.bind(catalog,asset_catalog,visuals);_leave_dependency(false)
	_workflow.bind(data);_all_resources.clear();_all_assets.clear();_filtered.clear();_asset_kinds.clear()
	_resource_rows_loaded=false;_recipe_rows_loaded=false;_asset_rows_loaded=false;_asset_group=""
	_optional_members.clear()
	if is_instance_valid(optional_pack_filter):optional_pack_filter.clear();optional_pack_filter.hide()
	_needs_filter=true;selected_id="";_reset_icon_selection()
	if timer!=null:timer.stop()
	if ready_ui and visible:_filter()

func _ensure_rows(selected_mode:int)->void:
	if selected_mode==0 and not _resource_rows_loaded and catalog!=null and catalog.valid:
		_resource_rows_loaded=true
		for id in catalog.resource_ids():
			var v:Dictionary=catalog.resource(id)
			_all_resources.append({"id":id,"name":v.name,"search":("%s %s %s %s"%[id,v.name,v.get("category",""),v.get("era","")]).to_lower()})
		_all_resources.sort_custom(func(a,b):return a.name.to_lower()<b.name.to_lower() if a.name!=b.name else a.id<b.id)
	elif selected_mode==1 and not _recipe_rows_loaded and catalog!=null and catalog.valid:
		_recipe_rows_loaded=true
		era_filter.clear();era_filter.add_item("All eras");era_filter.set_item_metadata(0,"")
		for era in _workflow.eras():era_filter.add_item(str(era));era_filter.set_item_metadata(era_filter.item_count-1,era)
		station_filter.clear();station_filter.add_item("All workplaces");station_filter.set_item_metadata(0,"")
		for station in _workflow.stations():station_filter.add_item(station.name);station_filter.set_item_metadata(station_filter.item_count-1,station.id)
	elif selected_mode==2 and not _asset_rows_loaded and asset_catalog!=null:
		_asset_rows_loaded=true
		var categories:Dictionary={}
		var known:Dictionary={}
		for row in asset_catalog.reference_rows():
			known[row[0]]=true
			categories[row[2]]=true
			_all_assets.append({"id":row[0],"name":row[1],"category":row[2],"group":AssetGroups.group(row[2]),"search":("%s %s %s %s"%[row[0],row[1],row[2],row[3]]).to_lower()})
		category_filter.clear();category_filter.add_item("All asset categories");category_filter.set_item_metadata(0,"")
		var names:Array=categories.keys();names.sort()
		for category in names:
			category_filter.add_item(category);category_filter.set_item_metadata(category_filter.item_count-1,category)
		_load_optional_packs(known)

func _load_optional_packs(known:Dictionary)->void:
	_optional_members.clear();optional_pack_filter.clear()
	var result:=OptionalProfiles.load_checked(known)
	optional_pack_filter.add_item("All reference packs");optional_pack_filter.set_item_metadata(0,"")
	for group in result.get("groups",[]):
		_optional_members[group.id]=group.members
		optional_pack_filter.add_item("%s · %s (%d)"%[group.title,group.kind,group.members.size()])
		var index:=optional_pack_filter.item_count-1
		optional_pack_filter.set_item_metadata(index,group.id)
		optional_pack_filter.get_popup().set_item_tooltip(index,group.description+" · Reference collection only; no gameplay unlock or new stock.")
	optional_pack_filter.select(0)

func bind_wildlife_observations(provider:Callable)->void:
	_wildlife_rows=provider
	if ready_ui and mode.item_count==3 and provider.is_valid():mode.add_item("Observed wildlife")
	if ready_ui and mode.selected==3:_filter()

func enable_asset_group_icons()->void:
	_asset_group_icons_enabled=true
	theme=UITheme.create_city()
	add_theme_stylebox_override("panel",UITheme.city_panel())
	# Existing nested dependency cards contain dark local fills; keep their
	# established contrasting theme rather than recoloring text blindly.
	if is_instance_valid(dependency):dependency.theme=UITheme.create(false)
	if ready_ui:_filter()

func open_asset_browser()->void:
	if not ready_ui:return
	mode.select(2);search.text="";_ensure_rows(2)
	if is_instance_valid(connection_filter):connection_filter.select(0)
	if optional_pack_filter.item_count>0:optional_pack_filter.select(0)
	_select_asset_group("All");show()

func _select_asset_group(group:String)->void:
	if group not in AssetGroups.GROUPS:return
	_asset_group="" if group=="All" else group
	if category_filter.item_count>0:category_filter.select(0)
	_filter()

func open_guide()->void:
	if _needs_filter or (ready_ui and mode.selected==3):_filter()
	show()
	refresh_live_readiness()

func _ready()->void:
	ready_ui=true
	add_theme_stylebox_override("panel",UITheme.panel_box(12,10))
	var wrapper:=VBoxContainer.new();wrapper.add_theme_constant_override("separation",6);add_child(wrapper)
	var header:=HBoxContainer.new();header.add_theme_constant_override("separation",4);wrapper.add_child(header)
	_header_title=Label.new();_header_title.text="World guide";_header_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_header_title.add_theme_font_size_override("font_size",21);_header_title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(_header_title)
	dependency_button=Button.new();dependency_button.name="WorldGuideChain";dependency_button.text="Chain";dependency_button.tooltip_text="Explore exact recipe ingredients, sources and production routes";dependency_button.custom_minimum_size=Vector2(48,48);dependency_button.disabled=true;header.add_child(dependency_button);dependency_button.pressed.connect(_toggle_dependency)
	_close_button=Button.new();_close_button.text="Close";_close_button.custom_minimum_size=Vector2(60,48);header.add_child(_close_button);_close_button.pressed.connect(hide)
	browser_scroll=ScrollContainer.new();browser_scroll.name="WorldGuideBrowseScroll";browser_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;browser_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;browser_scroll.custom_minimum_size.y=56;wrapper.add_child(browser_scroll)
	var col:=VBoxContainer.new();col.add_theme_constant_override("separation",6);col.size_flags_horizontal=Control.SIZE_EXPAND_FILL;col.size_flags_vertical=Control.SIZE_EXPAND_FILL;browser_scroll.add_child(col);_browser=col
	mode=OptionButton.new();mode.add_item("Resources");mode.add_item("Recipes");mode.add_item("Assets");mode.custom_minimum_size=Vector2(0,42);col.add_child(mode);mode.item_selected.connect(func(_i):_filter())
	search=LineEdit.new();search.placeholder_text="Search name";search.tooltip_text="Search resources, recipes and stations";search.max_length=160;search.custom_minimum_size=Vector2(0,40);col.add_child(search)
	timer=Timer.new();timer.one_shot=true;timer.wait_time=.16;add_child(timer);timer.timeout.connect(_filter)
	search.text_changed.connect(func(_value):timer.start())
	workflow_row=HBoxContainer.new();col.add_child(workflow_row)
	era_filter=OptionButton.new();era_filter.fit_to_longest_item=false;era_filter.custom_minimum_size=Vector2(0,40);era_filter.size_flags_horizontal=Control.SIZE_EXPAND_FILL;era_filter.clip_text=true;workflow_row.add_child(era_filter);era_filter.item_selected.connect(func(_i):_filter())
	station_filter=OptionButton.new();station_filter.fit_to_longest_item=false;station_filter.custom_minimum_size=Vector2(0,40);station_filter.size_flags_horizontal=Control.SIZE_EXPAND_FILL;station_filter.clip_text=true;workflow_row.add_child(station_filter);station_filter.item_selected.connect(func(_i):_filter())
	_connection_row=HBoxContainer.new();col.add_child(_connection_row)
	category_filter=OptionButton.new();category_filter.name="AssetCategory";category_filter.fit_to_longest_item=false;category_filter.clip_text=true;category_filter.custom_minimum_size=Vector2(0,44);category_filter.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_connection_row.add_child(category_filter);category_filter.item_selected.connect(func(_i):_asset_group="";_filter())
	connection_filter=OptionButton.new();connection_filter.name="AssetGameplayFilter";connection_filter.fit_to_longest_item=false;connection_filter.clip_text=true;connection_filter.custom_minimum_size=Vector2(0,44);connection_filter.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_connection_row.add_child(connection_filter)
	for key in ["","build","living","stock","reference","transport"]:connection_filter.add_item("All connections" if key.is_empty() else preload("res://game/scripts/asset_connections.gd").KINDS[key]);connection_filter.set_item_metadata(connection_filter.item_count-1,key)
	connection_filter.item_selected.connect(func(_i):_filter())
	_connection_row.hide()
	optional_pack_filter=OptionButton.new();optional_pack_filter.name="OptionalReferencePack";optional_pack_filter.fit_to_longest_item=false;optional_pack_filter.clip_text=true;optional_pack_filter.custom_minimum_size=Vector2(0,44);col.add_child(optional_pack_filter);optional_pack_filter.hide()
	optional_pack_filter.item_selected.connect(func(_i):_filter())
	_asset_group_scroll=ScrollContainer.new();_asset_group_scroll.name="AssetGroupIcons";_asset_group_scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;_asset_group_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO;_asset_group_scroll.custom_minimum_size.y=58;col.add_child(_asset_group_scroll)
	var groups:=HBoxContainer.new();_asset_group_scroll.add_child(groups)
	for group in AssetGroups.GROUPS:
		var button:=Button.new();button.icon=AssetArt.icon(group);button.tooltip_text=group;button.text=group;button.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;button.custom_minimum_size=Vector2(72,44);button.toggle_mode=true;button.pressed.connect(_select_asset_group.bind(group));groups.add_child(button);_asset_group_buttons.append(button)
	_asset_group_scroll.hide()
	list=ItemList.new();list.custom_minimum_size=Vector2(0,120);list.size_flags_vertical=Control.SIZE_EXPAND_FILL;list.item_selected.connect(_selected);col.add_child(list)
	var pages:=HBoxContainer.new();col.add_child(pages)
	prev=Button.new();prev.text="Previous";prev.custom_minimum_size=Vector2(74,36);pages.add_child(prev);prev.pressed.connect(func():_page=maxi(0,_page-1);_render_page())
	page_label=Label.new();page_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;pages.add_child(page_label)
	next=Button.new();next.text="Next";next.custom_minimum_size=Vector2(74,36);pages.add_child(next);next.pressed.connect(func():_page+=1;_render_page())
	icon=TextureRect.new();icon.custom_minimum_size=Vector2(82,82);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;col.add_child(icon);icon.hide()
	detail=RichTextLabel.new();detail.bbcode_enabled=false;detail.scroll_active=true;detail.custom_minimum_size=Vector2(0,110);detail.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(detail)
	_asset_link_row=HBoxContainer.new();col.add_child(_asset_link_row)
	_asset_build_button=Button.new();_asset_build_button.name="AssetReviewBlueprint";_asset_build_button.text="Review blueprint";_asset_build_button.custom_minimum_size.y=44;_asset_build_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_asset_link_row.add_child(_asset_build_button)
	_asset_build_button.pressed.connect(_review_asset_blueprint)
	_asset_resource_picker=OptionButton.new();_asset_resource_picker.name="AssetStockLinks";_asset_resource_picker.fit_to_longest_item=false;_asset_resource_picker.clip_text=true;_asset_resource_picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_asset_link_row.add_child(_asset_resource_picker)
	_asset_resource_button=Button.new();_asset_resource_button.name="AssetOpenStock";_asset_resource_button.text="Open stock";_asset_resource_button.custom_minimum_size.y=44;_asset_link_row.add_child(_asset_resource_button)
	_asset_resource_button.pressed.connect(_request_resource_link)
	_asset_resource_picker.item_selected.connect(func(_i):
		_resource_reselect=false;_asset_resource_button.disabled=_asset_resource_picker.selected<0)
	_asset_link_row.hide()
	var actions:=HBoxContainer.new();col.add_child(actions)
	gather_choices=OptionButton.new();gather_choices.fit_to_longest_item=false;gather_choices.clip_text=true;gather_choices.size_flags_horizontal=Control.SIZE_EXPAND_FILL;actions.add_child(gather_choices)
	gather_button=Button.new();gather_button.text="Find nearby";gather_button.custom_minimum_size=Vector2(0,44);actions.add_child(gather_button);gather_button.pressed.connect(_request_gathering)
	gather_choices.item_selected.connect(func(_i):
		_gather_reselect=false;gather_button.disabled=_picker_id(gather_choices).is_empty())
	var stations:=HBoxContainer.new();col.add_child(stations)
	station_choices=OptionButton.new();station_choices.fit_to_longest_item=false;station_choices.clip_text=true;station_choices.size_flags_horizontal=Control.SIZE_EXPAND_FILL;stations.add_child(station_choices)
	station_button=Button.new();station_button.text="Open workplace";station_button.custom_minimum_size=Vector2(0,44);stations.add_child(station_button);station_button.pressed.connect(_request_workplace)
	station_choices.item_selected.connect(func(_i):
		_station_reselect=false;station_button.disabled=_picker_id(station_choices).is_empty())
	dependency=DependencyPanel.new();wrapper.add_child(dependency)
	dependency.configure(_dependency_context,_open_dependency_reference,func(id:String):gathering_requested.emit(id))
	dependency.model.bind(catalog,asset_catalog,visuals);dependency.model.bind_workshop(construction_catalog,_production)
	visibility_changed.connect(_guide_visibility_changed)
	_filter();hide()

func _guide_visibility_changed()->void:
	_icon_visibility_changed()
	if not visible and dependency!=null and dependency.visible:_leave_dependency(false)

func _dependency_context()->Dictionary:
	return _context.call() if _context.is_valid() else {}

func _toggle_dependency()->void:
	if dependency.visible:
		if not dependency.back():_leave_dependency(true)
		return
	if selected_id.is_empty() or mode.selected not in [0,1]:return
	timer.stop()
	dependency.model.bind(catalog,asset_catalog,visuals)
	dependency.model.bind_workshop(construction_catalog,_production)
	if not dependency.start("recipe" if mode.selected==1 else "resource",selected_id):return
	browser_scroll.hide();_header_title.text="Supply chain";dependency_button.text="Back";dependency_button.disabled=false
	dependency_button.tooltip_text="Back one dependency step, or return to the guide"
	_release_icon();layout_requested.emit()

func _leave_dependency(refresh:bool=true)->void:
	if dependency==null or not dependency.visible:return
	dependency.clear_view();browser_scroll.show();_header_title.text="World guide"
	dependency_button.text="Chain";dependency_button.tooltip_text="Explore exact recipe ingredients, sources and production routes"
	dependency_button.disabled=selected_id.is_empty() or mode.selected==2
	if refresh and visible:
		_refresh_selected_icon();refresh_live_readiness()
	layout_requested.emit()

func handle_back()->bool:
	if dependency==null or not dependency.visible:return false
	if not dependency.back():_leave_dependency(true)
	return true

# On phones with little vertical space, a dependency drill-down uses a
# full-window guide card instead of collapsing the central touch area.
func wants_fullscreen_guide(available_physical_height:float)->bool:
	return available_physical_height<360.0 and ((is_instance_valid(dependency) and dependency.visible) or (ready_ui and mode.selected==2))

func set_mobile_touch_style(touch:float,font:int)->void:
	if not ready_ui or _touch_style==Vector2(touch,font):return
	_touch_style=Vector2(touch,font)
	var controls:Array=[_close_button,dependency_button,mode,search,era_filter,station_filter,category_filter,optional_pack_filter,prev,next,gather_choices,gather_button,station_choices,station_button]
	controls.append_array(_asset_group_buttons)
	controls.append_array([connection_filter,_asset_build_button,_asset_resource_picker,_asset_resource_button])
	_asset_group_scroll.custom_minimum_size.y=touch+14.0
	for b in controls:
		b.custom_minimum_size=Vector2(touch,touch);b.add_theme_font_size_override("font_size",font)
	for picker in [mode,era_filter,station_filter,category_filter,optional_pack_filter,gather_choices,station_choices]:
		picker.fit_to_longest_item=false;picker.clip_text=true
		picker.get_popup().add_theme_font_size_override("font_size",font)
		picker.get_popup().add_theme_constant_override("v_separation",maxi(8,ceili(touch-picker.get_theme_font("font").get_height(font))))
	_header_title.add_theme_font_size_override("font_size",font+2)
	list.add_theme_font_size_override("font_size",font)
	list.add_theme_constant_override("v_separation",maxi(12,ceili(touch-list.get_theme_font("font").get_height(font))))
	list.custom_minimum_size.y=maxf(120,touch*2)
	page_label.add_theme_font_size_override("font_size",maxi(12,font-2))
	detail.add_theme_font_size_override("normal_font_size",font)
	dependency.set_touch_style(touch,font)

func _open_dependency_reference(kind:String,id:String)->bool:
	match kind:
		"resource":return open_resource_reference(id)
		"asset":return open_asset_reference(id)
		"recipe":return open_recipe_reference(id)
	return false

func open_recipe_reference(id:String)->bool:
	if not ready_ui or catalog==null or catalog.recipe(id).is_empty():return false
	_leave_dependency(false)
	mode.select(1);search.clear();timer.stop()
	_ensure_rows(1)
	if era_filter.item_count>0:era_filter.select(0);station_filter.select(0)
	_filter()
	if not select_reference(id):return false
	show();return true

func _filter()->void:
	if not ready_ui:return
	_leave_dependency(false)
	var needle:=search.text.left(160).strip_edges().to_lower();_filtered.clear()
	_ensure_rows(mode.selected);_needs_filter=false
	workflow_row.visible=mode.selected==1
	_connection_row.visible=mode.selected==2
	optional_pack_filter.visible=mode.selected==2 and optional_pack_filter.item_count>1
	if mode.selected==2 and asset_catalog!=null and asset_catalog.has_method("connection_counts"):
		var counts:Dictionary=asset_catalog.connection_counts()
		for i in range(1,connection_filter.item_count):
			var key:String=str(connection_filter.get_item_metadata(i));connection_filter.set_item_text(i,preload("res://game/scripts/asset_connections.gd").KINDS[key]+" (%d)"%int(counts.get(key,0)))
	_asset_group_scroll.visible=mode.selected==2 and _asset_group_icons_enabled
	for b in _asset_group_buttons:b.set_pressed_no_signal(b.tooltip_text==("All" if _asset_group.is_empty() else _asset_group))
	if mode.selected==1:
		_filtered=_workflow.search(needle,str(era_filter.get_selected_metadata()) if era_filter.selected>=0 else "",str(station_filter.get_selected_metadata()) if station_filter.selected>=0 else "")
		_page=0;_render_page();return
	if mode.selected==2 and asset_catalog!=null and asset_catalog.has_method("reference_connection_kinds"):
		_asset_kinds=asset_catalog.reference_connection_kinds()
	var rows:Array[Dictionary]=_wildlife_rows.call() if mode.selected==3 and _wildlife_rows.is_valid() else (_all_assets if mode.selected==2 else _all_resources)
	var category:String=str(category_filter.get_selected_metadata()) if mode.selected==2 and category_filter.selected>=0 else ""
	var pack:String=str(optional_pack_filter.get_selected_metadata()) if mode.selected==2 and optional_pack_filter.selected>0 else ""
	var members:Dictionary=_optional_members.get(pack,{})
	for r in rows:
		if not pack.is_empty() and not members.has(r.id):continue
		if not category.is_empty() and r.get("category","")!=category:continue
		if mode.selected==2 and not _asset_group.is_empty() and r.get("group","")!=_asset_group:continue
		if mode.selected==2 and connection_filter.selected>0 and asset_catalog!=null and asset_catalog.has_method("connection_kind") and str(_asset_kinds.get(r.id,"reference"))!=str(connection_filter.get_selected_metadata()):continue
		if needle.is_empty() or r.search.contains(needle):_filtered.append(r)
	if mode.selected==2:
		# Owner-connected entries precede archival designs. Keep an exact,
		# stable ordering even when duplicate names appear within a category.
		_filtered.sort_custom(func(a,b):
			var a_ref:bool=_asset_kinds.get(a.id,"reference")=="reference"
			var b_ref:bool=_asset_kinds.get(b.id,"reference")=="reference"
			if a_ref!=b_ref:return not a_ref
			var an:String=str(a.name).to_lower()
			var bn:String=str(b.name).to_lower()
			return an<bn if an!=bn else a.id<b.id)
	_page=0;_render_page()

func _render_page()->void:
	list.clear();selected_id="";dependency_button.disabled=true;_reset_icon_selection();_clear_actions();detail.text="Only wildlife you explicitly recorded locally appears here. Select a sighting for historical details; no live remote tracking or stock." if mode.selected==3 else "Choose a resource, recipe or asset. Reference entries do not grant access, unlock technology, or create stock."
	var pages:=maxi(1,ceili(float(_filtered.size())/PAGE_SIZE))
	_page=clampi(_page,0,pages-1)
	for i in range(_page*PAGE_SIZE,mini(_filtered.size(),(_page+1)*PAGE_SIZE)):
		var r:Dictionary=_filtered[i]
		var label:=PlayerText.clean(str(r.name)+" • "+str(r.station_name) if mode.selected==1 else str(r.name))
		if mode.selected==2:
			# A reusable category glyph is not a unique model preview. The
			# selected card still loads its verified material/model artwork.
			var kind:String=str(_asset_kinds.get(r.id,"reference"))
			var badge:String=str(Connections.KINDS.get(kind,"Reference only"))
			label+=" • "+badge
			list.add_item(label,AssetArt.icon(str(r.get("group","All"))))
			list.set_item_tooltip(list.item_count-1,PlayerText.clean(str(r.name))+" • "+badge+" • "+str(r.category))
		else:list.add_item(label)
		list.set_item_metadata(list.item_count-1,r.id)
	page_label.text="%d / %d • %d results"%[_page+1,pages,_filtered.size()]
	prev.disabled=_page==0;next.disabled=_page>=pages-1

func _input_names(ids:Array)->String:
	var names:PackedStringArray=[]
	for id in ids:names.append(catalog.resource_name(str(id)) if catalog.has_resource(str(id)) else "Unknown ingredient")
	return ", ".join(names)

func _recipe_details(r:Dictionary)->String:
	if r.is_empty():return "No supported recipe"
	var lines:Array[String]=[str(r.name),"Era: "+str(r.era),"Station: "+str(catalog.workstation(r.workstation).get("name",r.workstation)),"Technology: "+str(catalog.technology(r.tech).get("name",r.tech)),"Minimum %d game hours; %d person-hours; up to %d workers."%[int(r.min_hours),int(r.labor_hours),int(r.max_workers)],"Inputs (abstract game stock units):"]
	var status:=RecipeReferenceStatus.describe(r,construction_catalog)
	if not status.is_empty():lines.append(status)
	var context:Dictionary=_context.call() if _context.is_valid() else {}
	var chain:Dictionary=_supply.recipe_source_chain(str(r.id),construction_catalog,context) if _supply!=null else {}
	if chain.get("executable")==true:
		if chain.get("input_chain_witness")==true:lines.append("Executable recipe; abstract input acquisition chain witnessed.")
		else:lines.append("Executable recipe, upstream acquisition route incomplete. Unresolved ingredients: "+_input_names(chain.unresolved_input_ids)+".")
	elif chain.get("executable")==false:
		lines.append("Reference only: no executable construction route verified for this exact recipe.")
		if chain.get("input_chain_witness")==false:lines.append("Unresolved ingredients: "+_input_names(chain.unresolved_input_ids)+".")
	elif not chain.is_empty():
		lines.append("Source-chain witness unknown; no compatible construction owner/world revision verified.")
	if not chain.is_empty():lines.append(str(chain.source_chain_scope))
	for id in r.inputs:lines.append("• %s × %d"%[catalog.resource(id).get("name",id),int(r.inputs[id])])
	lines.append("Outputs:")
	for id in r.outputs:lines.append("• %s × %d"%[catalog.resource(id).get("name",id),int(r.outputs[id])])
	if int(r.loss_units)>0:lines.append("Accounted loss: %d unit(s)"%int(r.loss_units))
	lines.append("Actual production requires valid inventory, unlocked knowledge, completed compatible building, voluntary/assigned available labor and elapsed game time.")
	return PlayerText.clean("\n".join(lines))

func _selected(i:int)->void:
	if i<0 or i>=list.item_count:return
	selected_id=str(list.get_item_metadata(i));dependency_button.disabled=mode.selected in [2,3];_reset_icon_selection();_clear_actions()
	if mode.selected==3:
		var row:Dictionary=_filtered[_page*PAGE_SIZE+i]
		var profile:Dictionary=asset_catalog.inspect(row.asset,"",row.observed) if asset_catalog!=null else {}
		if profile.is_empty():detail.text="Observed wildlife reference unavailable";return
		detail.text=ProfilePanel.profile_text(profile)
		_icon_asset_id=row.asset
	elif mode.selected==2:
		var profile:Dictionary=asset_catalog.inspect(selected_id) if asset_catalog!=null else {}
		if profile.is_empty():detail.text="Asset reference unavailable";return
		var connection:Dictionary=profile.get("gameplay_connection",{})
		var related:=_asset_related_blueprint() if connection.get("kind","")=="reference" else ""
		if related.is_empty():profile.erase("related_blueprint_id")
		detail.text=ProfilePanel.profile_text(profile)
		_asset_build_button.visible=connection.get("kind","") in ["build","transport"] or not related.is_empty()
		_asset_build_button.text="Review related blueprint" if not related.is_empty() else ("Open logistics" if connection.get("kind","")=="transport" else "Review blueprint")
		_asset_resource_button.text="Open stock"
		_asset_resource_picker.clear()
		for resource in connection.get("resource_ids",[]):
			if catalog!=null and catalog.has_resource(resource):
				_asset_resource_picker.add_item(catalog.resource_name(resource));_asset_resource_picker.set_item_metadata(_asset_resource_picker.item_count-1,resource)
		if _asset_resource_picker.item_count>0:_asset_resource_picker.select(0)
		_asset_resource_picker.tooltip_text="";_asset_resource_button.disabled=_asset_resource_picker.selected<0
		_asset_resource_picker.visible=_asset_resource_picker.item_count>0;_asset_resource_button.visible=_asset_resource_picker.visible
		_asset_link_row.visible=_asset_build_button.visible or _asset_resource_picker.visible
		_icon_asset_id=selected_id
		_icon_group=str(_filtered[_page*PAGE_SIZE+i].get("group","All"))
		_icon_resources.append(str(profile.get("resource_id","")))
	elif mode.selected==1:
		var recipe:Dictionary=catalog.recipe(selected_id)
		detail.text=_recipe_details(recipe)+"\n\n"+_live_recipe(recipe)
		for resource in recipe.get("outputs",{}):_icon_resources.append(str(resource))
	else:
		_icon_resources.append(selected_id)
		detail.text=_resource_details(selected_id)

	_refresh_selected_icon()
	detail.scroll_to_line(0)

func _asset_related_blueprint()->String:
	if mode.selected!=2 or asset_catalog==null or not asset_catalog.has_method("related_blueprint_id"):return ""
	return asset_catalog.related_blueprint_id(selected_id,construction_catalog)

func _review_asset_blueprint()->void:
	if mode.selected!=2 or selected_id.is_empty() or asset_catalog==null or not _asset_link_row.visible or not _asset_build_button.visible:return
	var related:=_asset_related_blueprint()
	var kind:String=asset_catalog.connection_kind(selected_id)
	if not related.is_empty() and kind=="reference":
		asset_build_requested.emit(related)
	elif kind=="build":asset_build_requested.emit(selected_id)
	elif kind=="transport":asset_transport_requested.emit(selected_id)
	# A stale related button or a reference-only original never emits a
	# build request after switching owners or content tiers.

func _resource_supply(id:String)->Dictionary:
	if _supply==null:return {}
	var context:Dictionary=_context.call() if _context.is_valid() else {}
	return _supply.describe(id,construction_catalog,_production,context)

func _resource_link(kind:String,id:String,title:String,seen:Dictionary,rows:Array[Dictionary])->void:
	var key:=kind+":"+id
	if id.is_empty() or seen.has(key):return
	if kind=="asset":
		if asset_catalog==null:return
		var profile:Dictionary=asset_catalog.definition(id)
		if profile.is_empty():return
		title=title.get_slice(":",0)+": "+str(profile.get("name",id))
	seen[key]=true
	rows.append({"label":title,"link":{"kind":kind,"id":id}})

func _resource_links(supply:Dictionary)->Array[Dictionary]:
	var rows:Array[Dictionary]=[]
	var seen:Dictionary={}
	for route in supply.get("routes",[]):
		if route.has("asset_id"):_resource_link("asset",str(route.asset_id),"Source:",seen,rows)
		if route.has("building_id"):_resource_link("asset",str(route.building_id),"Facility: "+str(route.building_id),seen,rows)
		for building_id in route.get("building_ids",[]):_resource_link("asset",str(building_id),"Facility: "+str(building_id),seen,rows)
	for producer in supply.get("producers",[]).slice(0,12):
		_resource_link("recipe",str(producer.id),("Producer: " if producer.connected else "Recipe reference: ")+str(producer.name),seen,rows)
	return rows

func _selected_resource_link()->Variant:
	if _asset_resource_picker.selected<0 or _asset_resource_picker.selected>=_asset_resource_picker.item_count:return null
	return _asset_resource_picker.get_selected_metadata()

func _sync_resource_links(rows:Array[Dictionary],preserve:bool)->void:
	var prior:Variant=_selected_resource_link() if preserve else null
	var chosen:=-1
	var unchanged:=_asset_resource_picker.item_count==rows.size()
	for i in rows.size():
		# The same picker previously displayed asset-mode String stock
		# IDs. Guard the metadata type before comparing route Dictionaries.
		if prior is Dictionary and rows[i].link==prior:chosen=i
		if unchanged:
			var held:Variant=_asset_resource_picker.get_item_metadata(i)
			if not held is Dictionary or held!=rows[i].link or _asset_resource_picker.get_item_text(i)!=rows[i].label:unchanged=false
	if preserve and prior is Dictionary and chosen<0:_resource_reselect=true
	if not unchanged:
		if _asset_resource_picker.get_popup().visible:_asset_resource_picker.get_popup().hide()
		_asset_resource_picker.clear()
		for row in rows:
			_asset_resource_picker.add_item(row.label);_asset_resource_picker.set_item_metadata(_asset_resource_picker.item_count-1,row.link)
	if chosen<0 and not _resource_reselect and not rows.is_empty():chosen=0
	if _asset_resource_picker.selected!=chosen:_asset_resource_picker.select(chosen)
	if chosen<0 and _resource_reselect and not rows.is_empty():_asset_resource_picker.text="Choose route"
	_asset_resource_picker.tooltip_text="Choose a current route" if _resource_reselect else ""
	_asset_resource_button.disabled=chosen<0
	_asset_resource_picker.visible=not rows.is_empty();_asset_resource_button.visible=_asset_resource_picker.visible
	_asset_link_row.visible=_asset_resource_picker.visible

func _request_resource_link()->void:
	if not is_visible_in_tree() or _asset_resource_button.disabled:return
	var link:Variant=_selected_resource_link()
	if mode.selected==0 and link is Dictionary:
		# Revalidate the exact reference link against the current actual source
		# policy. A removed route may never redirect a pending physical tap.
		if not _resource_links(_resource_supply(selected_id)).any(func(row):return row.link==link):
			refresh_live_readiness();return
		_open_dependency_reference(str(link.kind),str(link.id))
	elif mode.selected==2 and link is String and not link.is_empty():open_resource_reference(link)

func _resource_details(id:String,preserve:bool=false)->String:
	var r:Dictionary=catalog.resource(id)
	if r.is_empty():return "Unknown resource"
	var supply:=_resource_supply(id)
	if not preserve:_clear_actions()
	var gather_rows:Array[Dictionary]=[]
	if bool(supply.get("can_search_nearby",false)):gather_rows.append({"id":id,"label":catalog.resource_name(id)})
	_gather_reselect=_sync_recipe_picker(gather_choices,gather_button,gather_rows,_gather_reselect,preserve)
	var thermal_use:=ThermalClothing.use_text(id,construction_catalog)
	var lines:Array[String]=[str(r.get("name",id)),"Era: "+str(r.get("era","")),"Category: "+str(r.get("category","")),"Source: "+str(r.get("source",""))+" (catalog reference)","Acquisition: "+str(r.get("acquisition",""))+" (catalog reference)","Uses: "+(thermal_use if not thermal_use.is_empty() else str(r.get("uses","")))]
	var used_in:Array[String]=[]
	for use_recipe in catalog.recipes_using(id):used_in.append(str(use_recipe.name))
	if not used_in.is_empty():lines.append("Used in: "+", ".join(used_in.slice(0,40)))
	# Real source and producer links use the existing compact guide action row,
	# avoiding a second toolbar and extra height on small landscape displays.
	_asset_build_button.hide();_asset_resource_button.text="Open route"
	_sync_resource_links(_resource_links(supply),preserve)
	var gameplay:="Playable route (conditional)" if supply.get("playability")=="playable" else "Reference only"
	if supply.get("playability")=="playable" and supply.get("source_chain_witness")==false:
		gameplay+=" • upstream acquisition route incomplete"
	lines.append("Gameplay: "+gameplay)
	lines.append("Actual game source and availability")
	for line in supply.get("lines",[]):lines.append(str(line))
	return PlayerText.clean("\n\n".join(lines))


func find_reference(query:String,recipe_mode:bool=false)->int:
	if not ready_ui:return 0
	mode.select(1 if recipe_mode else 0);search.text=query
	if recipe_mode and era_filter.item_count>0:era_filter.select(0);station_filter.select(0)
	_filter()
	return _filtered.size()

func select_reference(id:String)->bool:
	# Locate an exact stable ID anywhere in the current filtered results.
	# Selecting a later row must render only its 50-row page.
	for index in range(_filtered.size()):
		if str(_filtered[index].id)!=id:continue
		var target_page:int=index/PAGE_SIZE
		if target_page!=_page:_page=target_page;_render_page()
		var visible_row:int=index%PAGE_SIZE
		if visible_row>=list.item_count or str(list.get_item_metadata(visible_row))!=id:return false
		list.select(visible_row);_selected(visible_row);return true
	return false

func open_asset_reference(id:String)->bool:
	if not ready_ui or asset_catalog==null or id.is_empty():return false
	# Resolve the canonical definition before changing the existing view.
	if asset_catalog.definition(id).is_empty():return false
	_leave_dependency(false)
	mode.select(2);_asset_group="";search.clear();timer.stop();_ensure_rows(2)
	if category_filter.item_count>0:category_filter.select(0)
	if is_instance_valid(connection_filter):connection_filter.select(0)
	if optional_pack_filter.item_count>0:optional_pack_filter.select(0)
	_filter()
	if not select_reference(id):return false
	show();return true

func open_resource_reference(id:String)->bool:
	if not ready_ui or catalog==null or not catalog.has_resource(id):return false
	_leave_dependency(false)
	mode.select(0);search.clear();timer.stop();_filter()
	if not select_reference(id):return false
	show();return true

func find_asset_reference(query:String)->int:
	if not ready_ui:return 0
	mode.select(2);_asset_group="";search.text=query;_ensure_rows(2)
	if category_filter.item_count>0:category_filter.select(0)
	if is_instance_valid(connection_filter):connection_filter.select(0)
	if optional_pack_filter.item_count>0:optional_pack_filter.select(0)
	_filter()
	return _filtered.size()


func bind_workshop(authority,production,context:Callable)->void:
	# Instance IDs are scoped to the construction authority. A new owner can
	# reuse the same ID, so an old deliberate selection must not carry over.
	if ready_ui and mode.selected==1 and not selected_id.is_empty() and (construction_catalog!=authority or _production!=production):
		_gather_reselect=_gather_reselect or not _picker_id(gather_choices).is_empty()
		_station_reselect=_station_reselect or not _picker_id(station_choices).is_empty()
		gather_choices.select(-1);station_choices.select(-1)
		gather_button.disabled=true;station_button.disabled=true
	if ready_ui and mode.selected==0 and not selected_id.is_empty() and (construction_catalog!=authority or _production!=production):
		_resource_reselect=_resource_reselect or _selected_resource_link() is Dictionary
		_gather_reselect=_gather_reselect or not _picker_id(gather_choices).is_empty()
		if _asset_resource_picker.get_popup().visible:_asset_resource_picker.get_popup().hide()
		if gather_choices.get_popup().visible:gather_choices.get_popup().hide()
		_asset_resource_picker.select(-1);gather_choices.select(-1)
		_asset_resource_button.disabled=true;gather_button.disabled=true
	construction_catalog=authority;_production=production;_context=context
	if is_instance_valid(dependency):dependency.model.bind_workshop(authority,production)
	if ready_ui and visible and mode.selected==3:_filter()
	if ready_ui and visible and mode.selected==2 and not selected_id.is_empty() and (_asset_build_button.text=="Review related blueprint" or not _asset_related_blueprint().is_empty()):
		select_reference(selected_id)
	refresh_live_readiness()

func refresh_live_readiness()->void:
	if is_instance_valid(dependency) and dependency.visible:
		dependency.refresh_live();return
	if ready_ui and visible and not selected_id.is_empty():
		if mode.selected==1:
			var recipe:Dictionary=catalog.recipe(selected_id)
			var scroll:float=detail.get_v_scroll_bar().value
			var outer:int=browser_scroll.scroll_vertical
			var text:=_recipe_details(recipe)+"\n\n"+_live_recipe(recipe,true)
			# Replacing unchanged rich text resets selection/scroll on some
			# render frames. Keep the actual widget and current scroll intact.
			if detail.text!=text:
				detail.text=text
				detail.get_v_scroll_bar().value=scroll
			browser_scroll.scroll_vertical=outer
		elif mode.selected==0:
			var scroll:float=detail.get_v_scroll_bar().value
			var outer:int=browser_scroll.scroll_vertical
			var text:=_resource_details(selected_id,true)
			if detail.text!=text:
				detail.text=text
				detail.get_v_scroll_bar().value=scroll
			browser_scroll.scroll_vertical=outer

func _clear_actions()->void:
	if gather_choices==null:return
	_gather_reselect=false;_station_reselect=false;_resource_reselect=false
	if is_instance_valid(_asset_resource_button):_asset_resource_button.disabled=true
	gather_choices.clear();gather_button.disabled=true;gather_button.get_parent().hide()
	station_choices.clear();station_button.disabled=true;station_button.get_parent().hide()
	if is_instance_valid(_asset_link_row):_asset_link_row.hide()

func _picker_id(picker:OptionButton)->String:
	if picker.selected<0 or picker.selected>=picker.item_count:return ""
	var id:Variant=picker.get_selected_metadata()
	return str(id) if id is String else ""

# Preserve exact metadata, never index or label. If a deliberately chosen
# route disappears, no new route is selected until the player chooses one.
# Unchanged lists are not rebuilt (including an open popup or pending tap).
func _sync_recipe_picker(picker:OptionButton,button:Button,rows:Array[Dictionary],reselect:bool,preserve:bool)->bool:
	var previous:=_picker_id(picker) if preserve else ""
	var chosen:=-1
	var unchanged:=picker.item_count==rows.size()
	for i in rows.size():
		if rows[i].id==previous:chosen=i
		if unchanged and (picker.get_item_metadata(i)!=rows[i].id or picker.get_item_text(i)!=rows[i].label):unchanged=false
	if preserve and not previous.is_empty() and chosen<0:reselect=true
	if not unchanged:
		# A changed option list invalidates pending popup input; explicit
		# re-open is safe and the still-valid selected ID is kept.
		if picker.get_popup().visible:picker.get_popup().hide()
		picker.clear()
		for row in rows:
			picker.add_item(row.label);picker.set_item_metadata(picker.item_count-1,row.id)
	if chosen<0 and not reselect and not rows.is_empty():chosen=0
	if picker.selected!=chosen:picker.select(chosen)
	if chosen<0 and reselect and not rows.is_empty():picker.text=("Choose resource" if mode.selected==0 else "Choose shortage") if picker==gather_choices else "Choose workplace"
	picker.tooltip_text="Choose a current option" if reselect else ""
	button.disabled=chosen<0
	button.get_parent().visible=not rows.is_empty()
	return reselect

func _recipe_live_readiness(recipe_id:String)->Dictionary:
	var context:Dictionary=_context.call() if _context.is_valid() else {}
	return _workflow.readiness(recipe_id,construction_catalog,_production,context)

func _request_gathering()->void:
	var id:=_picker_id(gather_choices)
	if not is_visible_in_tree() or gather_button.disabled or id.is_empty():return
	if mode.selected==0:
		if id!=selected_id or not _resource_supply(id).get("can_search_nearby",false):
			refresh_live_readiness();return
	elif mode.selected==1:
		var live:=_recipe_live_readiness(selected_id)
		if not live.get("known",false) or not live.get("shortages",{}).has(id):
			refresh_live_readiness();return
	else:return
	gathering_requested.emit(id)

func _request_workplace()->void:
	var id:=_picker_id(station_choices)
	if not is_visible_in_tree() or mode.selected!=1 or station_button.disabled or id.is_empty() or selected_id.is_empty():return
	var live:=_recipe_live_readiness(selected_id)
	if not live.get("known",false) or not live.get("instances",[]).any(func(row):return row.id==id):
		refresh_live_readiness();return
	recipe_workshop_requested.emit(id,selected_id)

func _add_gather_choice(id:String)->void:
	gather_choices.add_item(catalog.resource_name(id))
	gather_choices.set_item_metadata(gather_choices.item_count-1,id)
	gather_choices.select(0);gather_button.disabled=false;gather_button.get_parent().show()

func _live_recipe(recipe:Dictionary,preserve:bool=false)->String:
	var context:Dictionary=_context.call() if _context.is_valid() else {}
	var live:Dictionary=_workflow.readiness(str(recipe.get("id","")),construction_catalog,_production,context)
	var shortages:Array[Dictionary]=[]
	var workplaces:Array[Dictionary]=[]
	if not live.get("known",false):
		_gather_reselect=_sync_recipe_picker(gather_choices,gather_button,shortages,_gather_reselect,preserve)
		_station_reselect=_sync_recipe_picker(station_choices,station_button,workplaces,_station_reselect,preserve)
		return "Live readiness not available; reference only."
	var lines:Array[String]=["Manual workshop stock • Day %s"%str(context.get("day","?"))]
	for id in live.stock:
		var stock:Dictionary=live.stock[id]
		lines.append("• %s: %d / %d available"%[catalog.resource_name(id),stock.available,stock.required])
		if live.shortages.has(id):
			# Preserve the existing read-only recipe→Nearby shortcut even for
			# an empty search; make the absence of a direct source explicit.
			shortages.append({"id":id,"label":catalog.resource_name(id)})
			var supply:=_resource_supply(id)
			if not supply.get("nearby_discovery",false):lines.append("  No direct Nearby source for this exact stock; open its resource guide for actual routes.")
	for reason in live.reasons:lines.append("• "+str(reason))
	for workplace in live.instances:
		workplaces.append({"id":workplace.id,"label":str(workplace.name)+" · "+str(workplaces.size()+1)})
		lines.append("• %s: %s"%[workplaces.back().label,"Ready to request 1 manual worker" if workplace.ready else "; ".join(workplace.reasons)])
	_gather_reselect=_sync_recipe_picker(gather_choices,gather_button,shortages,_gather_reselect,preserve)
	_station_reselect=_sync_recipe_picker(station_choices,station_button,workplaces,_station_reselect,preserve)
	lines.append("Stock is available inventory, excluding reservations. Open the workplace to submit production. Nearby discovery may not contain a matching harvestable source.")
	return PlayerText.clean("\n".join(lines))
