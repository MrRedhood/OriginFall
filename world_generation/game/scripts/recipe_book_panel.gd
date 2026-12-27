class_name OriginFallRecipeBookPanel
extends PanelContainer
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
var _filtered:Array[Dictionary]=[]
var _page:=0
var timer:Timer
var selected_id:=""
var ready_ui:=false
var visuals=preload("res://game/scripts/resource_visuals.gd").new()
var icon:TextureRect

func bind(data)->void:
	catalog=data
	_all_resources.clear();_all_recipes.clear()
	if catalog!=null and catalog.valid:
		for id in catalog.resource_ids():
			var v:Dictionary=catalog.resource(id)
			_all_resources.append({"id":id,"name":v.name,"search":("%s %s %s %s"%[id,v.name,v.get("category",""),v.get("era","")]).to_lower()})
		for r in catalog.list_recipes():
			_all_recipes.append({"id":r.id,"name":r.name,"search":("%s %s %s %s"%[r.id,r.name,r.era,r.workstation]).to_lower()})
	_all_resources.sort_custom(func(a,b):return a.name.to_lower()<b.name.to_lower() if a.name!=b.name else a.id<b.id)
	_all_recipes.sort_custom(func(a,b):return a.name.to_lower()<b.name.to_lower() if a.name!=b.name else a.id<b.id)
	if ready_ui:_filter()

func _ready()->void:
	ready_ui=true
	var skin:=StyleBoxFlat.new();skin.bg_color=Color("#172b2e");skin.border_color=Color("#82b5a1");skin.set_border_width_all(1);skin.set_corner_radius_all(12)
	skin.content_margin_left=12;skin.content_margin_right=12;skin.content_margin_top=10;skin.content_margin_bottom=10;add_theme_stylebox_override("panel",skin)
	var col:=VBoxContainer.new();col.add_theme_constant_override("separation",6);add_child(col)
	var header:=HBoxContainer.new();col.add_child(header)
	var title:=Label.new();title.text="World reference guide";title.add_theme_font_size_override("font_size",21);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(title)
	var close:=Button.new();close.text="Close";close.custom_minimum_size=Vector2(60,42);header.add_child(close);close.pressed.connect(hide)
	mode=OptionButton.new();mode.add_item("Resources");mode.add_item("Recipes");mode.add_item("Assets");mode.custom_minimum_size=Vector2(0,42);col.add_child(mode);mode.item_selected.connect(func(_i):_filter())
	search=LineEdit.new();search.placeholder_text="Search names, eras or IDs";search.custom_minimum_size=Vector2(0,40);col.add_child(search)
	timer=Timer.new();timer.one_shot=true;timer.wait_time=.16;add_child(timer);timer.timeout.connect(_filter)
	search.text_changed.connect(func(_value):timer.start())
	list=ItemList.new();list.custom_minimum_size=Vector2(0,120);list.size_flags_vertical=Control.SIZE_EXPAND_FILL;list.item_selected.connect(_selected);col.add_child(list)
	var pages:=HBoxContainer.new();col.add_child(pages)
	prev=Button.new();prev.text="Previous";prev.custom_minimum_size=Vector2(74,36);pages.add_child(prev);prev.pressed.connect(func():_page=maxi(0,_page-1);_render_page())
	page_label=Label.new();page_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;pages.add_child(page_label)
	next=Button.new();next.text="Next";next.custom_minimum_size=Vector2(74,36);pages.add_child(next);next.pressed.connect(func():_page+=1;_render_page())
	icon=TextureRect.new();icon.custom_minimum_size=Vector2(82,82);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;col.add_child(icon);icon.hide()
	detail=RichTextLabel.new();detail.bbcode_enabled=false;detail.scroll_active=true;detail.custom_minimum_size=Vector2(0,110);detail.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(detail)
	_filter();hide()

func _filter()->void:
	if not ready_ui:return
	var needle:=search.text.strip_edges().to_lower();_filtered.clear()
	if mode.selected==2 and not _asset_rows_loaded and asset_catalog!=null:
		_asset_rows_loaded=true
		for row in asset_catalog.reference_rows():
			_all_assets.append({"id":row[0],"name":row[1],"search":("%s %s %s %s"%[row[0],row[1],row[2],row[3]]).to_lower()})
	var rows:Array[Dictionary]=_all_assets if mode.selected==2 else (_all_resources if mode.selected==0 else _all_recipes)
	for r in rows:
		if needle.is_empty() or r.search.contains(needle):_filtered.append(r)
	_page=0;_render_page()

func _render_page()->void:
	list.clear();selected_id="";icon.hide();detail.text="Choose a resource, recipe or asset. Reference entries do not grant access, unlock technology, or create stock."
	var pages:=maxi(1,ceili(float(_filtered.size())/PAGE_SIZE))
	_page=clampi(_page,0,pages-1)
	for i in range(_page*PAGE_SIZE,mini(_filtered.size(),(_page+1)*PAGE_SIZE)):
		var r:Dictionary=_filtered[i];list.add_item(r.name);list.set_item_metadata(list.item_count-1,r.id)
	page_label.text="%d / %d • %d results"%[_page+1,pages,_filtered.size()]
	prev.disabled=_page==0;next.disabled=_page>=pages-1

func _recipe_details(r:Dictionary)->String:
	if r.is_empty():return "No supported recipe"
	var lines:Array[String]=[str(r.name),"Era: "+str(r.era),"Station: "+str(catalog.workstation(r.workstation).get("name",r.workstation)),"Technology: "+str(catalog.technology(r.tech).get("name",r.tech)),"Minimum %d game hours; %d person-hours; up to %d workers."%[int(r.min_hours),int(r.labor_hours),int(r.max_workers)],"Inputs (abstract game stock units):"]
	if construction_catalog!=null:
		var d:Dictionary=construction_catalog.definition(r.workstation)
		if d.is_empty():lines.append("Station unavailable in the current terrestrial preview; future environmental/site support required.")
		elif r.id=="felt" and r.workstation=="BLD-000100" and d.get("operation_blockers",[])==["Process water and cloth washing are not yet simulated"] and construction_catalog.has_method("local_water_view"):
			lines.append("Manual local water service: 2 delivered raw rainwater stock units per accepted job, from a completed nearby catchment. Bronze Age workshop entitlement required; not unlocked by this reference.")
		elif not d.get("operation_blockers",[]).is_empty():lines.append("Operation service blockers: "+", ".join(d.operation_blockers))
	for id in r.inputs:lines.append("• %s × %d"%[catalog.resource(id).get("name",id),int(r.inputs[id])])
	lines.append("Outputs:")
	for id in r.outputs:lines.append("• %s × %d"%[catalog.resource(id).get("name",id),int(r.outputs[id])])
	if int(r.loss_units)>0:lines.append("Accounted loss: %d unit(s)"%int(r.loss_units))
	lines.append("Actual production requires valid inventory, unlocked knowledge, completed compatible building, voluntary/assigned available labor and elapsed game time.")
	return "\n".join(lines)

func _selected(i:int)->void:
	if i<0 or i>=list.item_count:return
	selected_id=str(list.get_item_metadata(i))
	if mode.selected==2:
		var profile:Dictionary=asset_catalog.inspect(selected_id) if asset_catalog!=null else {}
		if profile.is_empty():detail.text="Asset reference unavailable";icon.hide();return
		detail.text=ProfilePanel.profile_text(profile)
		icon.texture=visuals.asset_icon(selected_id)
		if icon.texture==null:icon.texture=visuals.resource_icon(str(profile.get("resource_id","")))
		icon.visible=icon.texture!=null
	elif mode.selected==1:
		var recipe:Dictionary=catalog.recipe(selected_id)
		detail.text=_recipe_details(recipe)
		icon.texture=null
		for resource in recipe.get("outputs",{}):
			var tex:Texture2D=visuals.resource_icon(resource)
			if tex!=null:icon.texture=tex;break
		icon.visible=icon.texture!=null
	else:
		var r:Dictionary=catalog.resource(selected_id)
		icon.texture=visuals.resource_icon(selected_id);icon.visible=icon.texture!=null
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
	detail.scroll_to_line(0)

func find_reference(query:String,recipe_mode:bool=false)->int:
	if not ready_ui:return 0
	mode.select(1 if recipe_mode else 0);search.text=query;_filter()
	return _filtered.size()

func select_reference(id:String)->bool:
	for i in list.item_count:
		if str(list.get_item_metadata(i))==id:
			list.select(i);_selected(i);return true
	return false

func find_asset_reference(query:String)->int:
	if not ready_ui:return 0
	mode.select(2);search.text=query;_filter()
	return _filtered.size()
