class_name OriginFallAssetProfilePanel
extends PanelContainer
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const UITheme=preload("res://game/ui/workbench_theme.gd")
const MANAGED_CARE_FIELDS:=["Managed enclosure","Managed life stage","Individual ration priority","Actual reproduction status","Care ledger","Assigned food (game units)","Assigned water (game units)","Assigned food / water","Last allocated pen shift","Production readiness (not a forecast)","Production support","Last matching pen products","Care details"]
## Presentation-only; receives immutable inspection snapshots, never takes stock.
signal reference_requested(asset_id:String)
var title_label:Label
var body:RichTextLabel
var current:Dictionary={}
var close_button:Button
var reference_button:Button
var action_bar:VBoxContainer
var action_dispatch:Callable
var action_feedback:Label
var action_pending:=false
var profile_revision:=0
var _city_style:=false
const ResourceVisuals=preload("res://game/scripts/resource_visuals.gd")
var visuals
var icon:TextureRect

func _init(icon_source=null)->void:
	# World preview injects one bounded cache; standalone panels keep their
	# own isolated provider, preserving the direct inspection API.
	visuals=icon_source if icon_source!=null else ResourceVisuals.new()

func _release_icon()->void:
	if not is_instance_valid(icon):return
	icon.texture=null;icon.hide()

func _refresh_icon()->void:
	_release_icon()
	if not is_instance_valid(icon) or current.is_empty():return
	icon.texture=visuals.asset_icon(str(current.get("asset_id","")))
	if icon.texture==null:icon.texture=visuals.resource_icon(str(current.get("resource_id","")))
	icon.visible=icon.texture!=null

func _icon_visibility_changed()->void:
	if not is_visible_in_tree():_release_icon()
	elif is_instance_valid(icon) and icon.texture==null and not current.is_empty():_refresh_icon()

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	offset_left=-365;offset_top=142;offset_right=-12;offset_bottom=-12
	mouse_filter=Control.MOUSE_FILTER_STOP
	add_theme_stylebox_override("panel",UITheme.panel_box(14,12))
	var box:=VBoxContainer.new();box.add_theme_constant_override("separation",10);add_child(box)
	var header:=HBoxContainer.new();box.add_child(header)
	title_label=Label.new();title_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;title_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;title_label.add_theme_font_size_override("font_size",21);header.add_child(title_label)
	close_button=Button.new();close_button.text="Close";close_button.custom_minimum_size=Vector2(62,44);header.add_child(close_button);close_button.pressed.connect(close_profile)
	icon=TextureRect.new();icon.custom_minimum_size=Vector2(78,78);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;box.add_child(icon);icon.hide()
	reference_button=Button.new();reference_button.text="View in world guide";reference_button.custom_minimum_size=Vector2(0,42);box.add_child(reference_button)
	reference_button.pressed.connect(func():
		var id:=str(current.get("asset_id",""))
		if not id.is_empty():reference_requested.emit(id))
	action_bar=VBoxContainer.new();box.add_child(action_bar)
	action_feedback=Label.new();action_feedback.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;action_feedback.add_theme_font_size_override("font_size",14);box.add_child(action_feedback);action_feedback.hide()
	body=RichTextLabel.new();body.bbcode_enabled=false;body.scroll_active=true;body.selection_enabled=true;body.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_theme_font_size_override("normal_font_size",16);body.add_theme_color_override("default_color",UITheme.INK);box.add_child(body)
	visibility_changed.connect(_icon_visibility_changed)
	hide()

func enable_city_style()->void:
	_city_style=true;theme=UITheme.create_city()
	add_theme_stylebox_override("panel",UITheme.city_panel(14,12))
	body.add_theme_color_override("default_color",UITheme.CITY_INK)
	title_label.add_theme_color_override("font_color",UITheme.CITY_INK)

func close_profile()->void:
	current={};action_dispatch=Callable();profile_revision+=1;set_action_status("");_release_icon();hide()

static func _line(lines:Array[String],caption:String,value:Variant)->void:
	if value==null:return
	var v:=str(value)
	if not v.is_empty():lines.append(caption+"\n"+v)

func open_profile(profile:Dictionary,actions:Array=[],dispatcher:Callable=Callable())->bool:
	if profile.is_empty() or title_label==null:return false
	current=profile.duplicate(true);profile_revision+=1
	action_dispatch=dispatcher;set_action_status("")
	for child in action_bar.get_children():action_bar.remove_child(child);child.queue_free()
	for action in actions:
		var button:=Button.new();button.text=str(action.get("label","Gather"));button.custom_minimum_size=Vector2(0,48 if action.get("kind")=="managed_priority" else 42);action_bar.add_child(button)
		button.pressed.connect(func():
			if not action_pending and not button.disabled and action_dispatch.is_valid():action_dispatch.call(str(action.get("kind",""))))

	var observed:Dictionary=profile.get("observed",{})
	var resident_name:=str(observed.get("Name","")) if not str(observed.get("Resident ID","")).is_empty() else ""
	# A real selected citizen has a resident identity distinct from the
	# reusable visual asset. Keep current.name and the guide reference intact.
	title_label.text=PlayerText.clean(resident_name if not resident_name.is_empty() else str(profile.get("name","Unknown asset")))
	title_label.tooltip_text=""
	reference_button.visible=resident_name.is_empty()
	_refresh_icon()
	body.text=profile_text(profile)
	body.scroll_to_line(0)
	show();return true

## Pure presentation state. A queued action temporarily disables only the
## buttons on the matching profile, never its Close/guide controls.
func set_action_status(message:String,pending:bool=false,successful:bool=false)->void:
	action_pending=pending
	if action_feedback!=null:
		action_feedback.text=PlayerText.clean(message)
		action_feedback.visible=not message.is_empty()
		action_feedback.add_theme_color_override("font_color",(UITheme.CITY_MUTED if pending else (UITheme.CITY_GOOD if successful else UITheme.CITY_WARN)) if _city_style else (UITheme.MUTED if pending else (UITheme.SUCCESS if successful else UITheme.WARNING)))
	if action_bar!=null:
		for child in action_bar.get_children():
			if child is Button:child.disabled=pending

## Refresh only the observed live fields after the acknowledged transaction.
## Retain the exact selection, reference content, scroll and action callbacks.
func update_action_observed(values:Dictionary)->void:
	if current.is_empty() or body==null or values.is_empty():return
	var observed:Dictionary=current.get("observed",{}).duplicate(true)
	observed.merge(values,true);current["observed"]=observed
	var scroll:float=body.get_v_scroll_bar().value
	body.text=profile_text(current)
	body.get_v_scroll_bar().value=scroll

static func profile_text(profile:Dictionary)->String:
	var lines:Array[String]=[]
	var observed:Dictionary=profile.get("observed",{})
	var named_resident:=not str(observed.get("Resident ID","")).is_empty() and not str(observed.get("Name","")).is_empty()
	if named_resident:
		_line(lines,"Current movement",observed.get("Follow activity",""))
		_line(lines,"Career & education",observed.get("Career & education",""))
		# Residents are people, not catalog models. Only show observed needs,
		# life information and their actual career/family record.
		for caption in ["Age (game years)","Life stage","Sex","Relationship","Hunger deficit","Water deficit","Wellbeing","Sanitation illness","Occupational injury"]:
			_line(lines,caption,observed.get(caption,""))
		return PlayerText.clean("\n\n".join(lines))
	# Selected care records are actionable before the long static catalog
	# descriptions. Do not repeat them at the bottom of the scroll card.
	for caption in MANAGED_CARE_FIELDS:_line(lines,caption,observed.get(caption,""))
	_line(lines,"Category",profile.get("category",""))
	_line(lines,"Description",profile.get("description",""))
	_line(lines,"Uses",profile.get("use",""))
	_line(lines,"Where to find",profile.get("find",""))
	_line(lines,"How to obtain",profile.get("acquire",""))
	_line(lines,"Catalog resource era" if profile.has("plant") else "Era / technology",profile.get("era",""))
	_line(lines,"Availability",profile.get("status",""))
	var connection:Dictionary=profile.get("gameplay_connection",{})
	if not connection.is_empty():
		_line(lines,"Current game connection",str(connection.get("label",""))+" · "+str(connection.get("reason","")))
		for item in connection.get("owned_stock",[]):
			_line(lines,"Available physical stock",str(item.name)+" × "+str(int(item.available_units)))
		if not connection.get("producer_ids",[]).is_empty():_line(lines,"Supported producer recipes",str(connection.producer_ids.size()))

	if not str(profile.get("related_blueprint_id","")).is_empty():
		var scope:="separate paid plan in this city's content tier" if profile.get("related_blueprint_scope")=="current_city" else "separate developer/V2 paid plan"
		_line(lines,"Related paid blueprint",str(profile.get("related_blueprint_name","Available related building"))+" · "+scope+". This historical visual remains reference-only; normal research, materials and construction still apply.")
	_line(lines,"Required research",str(profile.get("research_family","")).replace("_"," ").capitalize())
	_line(lines,"Reference tile footprint",profile.get("reference_tile_footprint",""))
	if profile.has("lifecycle"):
		var l:Dictionary=profile.lifecycle
		lines.append("Life cycle (game days)\nMaturity: %d • lifespan: %d • development: %d\n%s | %s"%[int(l.maturity_days),int(l.lifespan_days),int(l.development_days),l.diet,l.timing_status.replace("_"," ")])
	if profile.has("plant"):
		var p:Dictionary=profile.plant
		lines.append("Growth (game days)\nGermination: %d • maturity: %d • lifespan: %d\nBiological capacity (not player inventory): edible %d, wood %d, nectar %d (game units)"%[int(p.germination_days),int(p.growth_days),int(p.lifespan_days),int(p.edible),int(p.wood),int(p.nectar)])
	if profile.has("construction_requirements"):
		var plan:Dictionary=profile.construction_requirements
		var materials:PackedStringArray=[]
		for name in plan.materials:materials.append("%s × %d"%[name,int(plan.materials[name])])
		lines.append(("%s (game units)\n%s\n%d person-hours • %s × %s m\n%s")%["Construction requirements (reference estimate — no placement)" if profile.get("construction_reference_only",false) else "Construction requirements",", ".join(materials),int(plan.labor_hours),str(plan.width_m),str(plan.depth_m),str(plan.era)])
		_line(lines,"Tile footprint",plan.get("tile_footprint",""))
		var rule:String=str(plan.get("site_rule","")).replace("_"," ")
		_line(lines,"Catalog design role" if profile.get("construction_reference_only",false) else "Verified building role",str(plan.get("role","")).replace("_"," "))
		if not rule.is_empty():_line(lines,"Site requirements","%s • maximum slope %s°"%[rule,str(plan.get("max_slope_deg",0))])
		if str(plan.get("role",""))=="shelter":_line(lines,"Housing capacity",str(plan.get("capacity",0))+" residents")
		if str(plan.get("role",""))=="safety":_line(lines,"Safety staffing capacity",str(plan.get("capacity",0))+" staff")
		if not plan.get("techs",[]).is_empty():_line(lines,"Required knowledge",", ".join(plan.get("technology_names",plan.techs.map(func(id):return str(id).replace("_"," ").capitalize()))))
		if not plan.get("workstation_tags",[]).is_empty():_line(lines,"Workstation capabilities",", ".join(plan.workstation_tags))
		for stage in plan.stages:
			var requirements:PackedStringArray=[]
			for name in stage.materials:requirements.append("%s × %d"%[name,int(stage.materials[name])])
			lines.append("%s • %d person-hours\n%s"%[stage.name,int(stage.labor_hours),", ".join(requirements)])
	elif profile.get("construction_reference_only",false):
		lines.append("Construction\nReference only: no verified construction plan in the current mode.")
	for key in observed:
		var caption:=str(key)
		if named_resident and caption in ["Follow activity","Career & education"]:continue
		if caption in MANAGED_CARE_FIELDS:continue
		if caption in ["Wildlife sighting eligible","Observed species key","Care priority eligible","Care priority active","Render tier","Presentation"] or caption.ends_with(" ID"):continue # Technical/action metadata, not player-facing biology.
		if profile.has("plant") and caption in ["Remaining edible units","Remaining wood units","Remaining seed units"]:caption+=" (observed biology, not inventory)"
		_line(lines,caption,observed[key])
	if not profile.get("linked_resources",[]).is_empty():
		lines.append(("Catalog-linked resources (not availability or inventory)" if profile.has("plant") or profile.get("carcass_catalog_only",false) else "Canonical resource stock")+"\n"+", ".join(profile.linked_resources.map(func(label):return str(label).get_slice(" (",0))))
	if not profile.get("used_in",[]).is_empty():
		lines.append("Used in verified game recipes\n"+", ".join(profile.used_in))
	var recipes:Array=profile.get("recipes",[])
	if not recipes.is_empty():
		lines.append(("Catalog recipes (actual prerequisites apply)" if profile.has("plant") else "Available catalog recipes")+"\n"+ "\n\n".join(recipes))
	elif profile.has("resource_id"):
		lines.append("Recipe\nNo implemented production recipe for this resource yet.")
	return PlayerText.clean("\n\n".join(lines))
