class_name OriginFallRecipeBookPanel
extends PanelContainer
const RecipeReferenceStatus=preload("res://game/scripts/recipe_reference_status.gd")
const UITheme=preload("res://game/ui/workbench_theme.gd")
## Browsable reference for the entire independent catalog including locked
## content. Read-only; never grants tech, stock, station or production rights.
const PAGE_SIZE:=50
var catalog
var construction_catalog
var asset_catalog
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
var mode:OptionButton
var search:LineEdit
var list:ItemList
var page_label:Label
var detail:RichTextLabel
var prev:Button
var next:Button
var _all_resources:Array[Dictionary]=[]
var _all_recipes:Array[Dictionary]=[]
var _all_assets:Array[Dictionary]=[]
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
var _icon_resources:Array[String]=[]

func _init(icon_source=null)->void:
	visuals=icon_source if icon_source!=null else ResourceVisuals.new()

func _release_icon()->void:
	if not is_instance_valid(icon):return
	icon.texture=null;icon.hide()

func _reset_icon_selection()->void:
	_icon_asset_id="";_icon_resources.clear();_release_icon()

func _refresh_selected_icon()->void:
	_release_icon()
	if not is_instance_valid(icon) or selected_id.is_empty():return
	if not _icon_asset_id.is_empty():icon.texture=visuals.asset_icon(_icon_asset_id)
	if icon.texture==null:
		for resource in _icon_resources:
			var tex:Texture2D=visuals.resource_icon(resource)
			if tex!=null:icon.texture=tex;break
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
	_all_resources.clear();_all_recipes.clear();_all_assets.clear();_filtered.clear()
	_resource_rows_loaded=false;_recipe_rows_loaded=false;_asset_rows_loaded=false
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
		for r in catalog.list_recipes():
			_all_recipes.append({"id":r.id,"name":r.name,"search":("%s %s %s %s"%[r.id,r.name,r.era,r.workstation]).to_lower()})
		_all_recipes.sort_custom(func(a,b):return a.name.to_lower()<b.name.to_lower() if a.name!=b.name else a.id<b.id)
	elif selected_mode==2 and not _asset_rows_loaded and asset_catalog!=null:
		_asset_rows_loaded=true
		for row in asset_catalog.reference_rows():
			_all_assets.append({"id":row[0],"name":row[1],"search":("%s %s %s %s"%[row[0],row[1],row[2],row[3]]).to_lower()})

func open_guide()->void:
	if _needs_filter:_filter()
	show()

func _ready()->void:
	ready_ui=true
	add_theme_stylebox_override("panel",UITheme.panel_box(12,10))
	var col:=VBoxContainer.new();col.add_theme_constant_override("separation",6);add_child(col)
	var header:=HBoxContainer.new();col.add_child(header)
	var title:=Label.new();title.text="World reference guide";title.add_theme_font_size_override("font_size",21);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(title)
	var close:=Button.new();close.text="Close";close.custom_minimum_size=Vector2(60,42);header.add_child(close);close.pressed.connect(hide)
	mode=OptionButton.new();mode.add_item("Resources");mode.add_item("Recipes");mode.add_item("Assets");mode.custom_minimum_size=Vector2(0,42);col.add_child(mode);mode.item_selected.connect(func(_i):_filter())
	search=LineEdit.new();search.placeholder_text="Search names, eras or IDs";search.max_length=160;search.custom_minimum_size=Vector2(0,40);col.add_child(search)
	timer=Timer.new();timer.one_shot=true;timer.wait_time=.16;add_child(timer);timer.timeout.connect(_filter)
	search.text_changed.connect(func(_value):timer.start())
	list=ItemList.new();list.custom_minimum_size=Vector2(0,120);list.size_flags_vertical=Control.SIZE_EXPAND_FILL;list.item_selected.connect(_selected);col.add_child(list)
	var pages:=HBoxContainer.new();col.add_child(pages)
	prev=Button.new();prev.text="Previous";prev.custom_minimum_size=Vector2(74,36);pages.add_child(prev);prev.pressed.connect(func():_page=maxi(0,_page-1);_render_page())
	page_label=Label.new();page_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;pages.add_child(page_label)
	next=Button.new();next.text="Next";next.custom_minimum_size=Vector2(74,36);pages.add_child(next);next.pressed.connect(func():_page+=1;_render_page())
	icon=TextureRect.new();icon.custom_minimum_size=Vector2(82,82);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;col.add_child(icon);icon.hide()
	detail=RichTextLabel.new();detail.bbcode_enabled=false;detail.scroll_active=true;detail.custom_minimum_size=Vector2(0,110);detail.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(detail)
	visibility_changed.connect(_icon_visibility_changed)
	_filter();hide()

func _filter()->void:
	if not ready_ui:return
	var needle:=search.text.left(160).strip_edges().to_lower();_filtered.clear()
	_ensure_rows(mode.selected);_needs_filter=false
	var rows:Array[Dictionary]=_all_assets if mode.selected==2 else (_all_resources if mode.selected==0 else _all_recipes)
	for r in rows:
		if needle.is_empty() or r.search.contains(needle):_filtered.append(r)
	_page=0;_render_page()

func _render_page()->void:
	list.clear();selected_id="";_reset_icon_selection();detail.text="Choose a resource, recipe or asset. Reference entries do not grant access, unlock technology, or create stock."
	var pages:=maxi(1,ceili(float(_filtered.size())/PAGE_SIZE))
	_page=clampi(_page,0,pages-1)
	for i in range(_page*PAGE_SIZE,mini(_filtered.size(),(_page+1)*PAGE_SIZE)):
		var r:Dictionary=_filtered[i];list.add_item(r.name);list.set_item_metadata(list.item_count-1,r.id)
	page_label.text="%d / %d • %d results"%[_page+1,pages,_filtered.size()]
	prev.disabled=_page==0;next.disabled=_page>=pages-1

func _recipe_details(r:Dictionary)->String:
	if r.is_empty():return "No supported recipe"
	var lines:Array[String]=[str(r.name),"Era: "+str(r.era),"Station: "+str(catalog.workstation(r.workstation).get("name",r.workstation)),"Technology: "+str(catalog.technology(r.tech).get("name",r.tech)),"Minimum %d game hours; %d person-hours; up to %d workers."%[int(r.min_hours),int(r.labor_hours),int(r.max_workers)],"Inputs (abstract game stock units):"]
	var status:=RecipeReferenceStatus.describe(r,construction_catalog)
	if not status.is_empty():lines.append(status)
	for id in r.inputs:lines.append("• %s × %d"%[catalog.resource(id).get("name",id),int(r.inputs[id])])
	lines.append("Outputs:")
	for id in r.outputs:lines.append("• %s × %d"%[catalog.resource(id).get("name",id),int(r.outputs[id])])
	if int(r.loss_units)>0:lines.append("Accounted loss: %d unit(s)"%int(r.loss_units))
	lines.append("Actual production requires valid inventory, unlocked knowledge, completed compatible building, voluntary/assigned available labor and elapsed game time.")
	return "\n".join(lines)

func _selected(i:int)->void:
	if i<0 or i>=list.item_count:return
	selected_id=str(list.get_item_metadata(i));_reset_icon_selection()
	if mode.selected==2:
		var profile:Dictionary=asset_catalog.inspect(selected_id) if asset_catalog!=null else {}
		if profile.is_empty():detail.text="Asset reference unavailable";return
		detail.text=ProfilePanel.profile_text(profile)
		_icon_asset_id=selected_id
		_icon_resources.append(str(profile.get("resource_id","")))
	elif mode.selected==1:
		var recipe:Dictionary=catalog.recipe(selected_id)
		detail.text=_recipe_details(recipe)
		for resource in recipe.get("outputs",{}):_icon_resources.append(str(resource))
	else:
		var r:Dictionary=catalog.resource(selected_id)
		_icon_resources.append(selected_id)
		var lines:Array[String]=[str(r.get("name",selected_id)),"Era: "+str(r.get("era","")),"Category: "+str(r.get("category","")),"Source: "+str(r.get("source","")),"Acquisition: "+str(r.get("acquisition","")),"Uses: "+str(r.get("uses",""))]
		var used_in:Array[String]=[]
		for use_recipe in catalog.recipes_using(selected_id):used_in.append(str(use_recipe.name))
		if not used_in.is_empty():lines.append("Used in: "+", ".join(used_in.slice(0,40)))
		var recipes:Array=catalog.recipes_for_output(selected_id)
		if recipes.is_empty():lines.append("No validated manufacturing recipe yet; find a supported source or production route.")
		else:
			lines.append("Recipes:")
			for recipe in recipes:lines.append(_recipe_details(recipe))
		detail.text="\n\n".join(lines)
	_refresh_selected_icon()
	detail.scroll_to_line(0)

func find_reference(query:String,recipe_mode:bool=false)->int:
	if not ready_ui:return 0
	mode.select(1 if recipe_mode else 0);search.text=query;_filter()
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
	mode.select(2);search.text=id;timer.stop();_filter()
	if not select_reference(id):return false
	show();return true

func open_resource_reference(id:String)->bool:
	if not ready_ui or catalog==null or not catalog.has_resource(id):return false
	mode.select(0);search.text=id;timer.stop();_filter()
	if not select_reference(id):return false
	show();return true

func find_asset_reference(query:String)->int:
	if not ready_ui:return 0
	mode.select(2);search.text=query;_filter()
	return _filtered.size()
