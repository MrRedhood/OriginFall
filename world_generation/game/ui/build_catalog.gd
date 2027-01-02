extends ColorRect
## Browse only. The existing workshop owns each quote, review and command.
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const Art=preload("res://game/ui/colony_art.gd")
const WeatherRefuge=preload("res://game/scripts/city_weather_refuge.gd")
const Thermal=preload("res://game/scripts/city_thermal_service.gd")
const ManualWater=preload("res://game/scripts/city_raw_water_tanks.gd")
const Palette=preload("res://game/ui/workbench_theme.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const PavedRoads=preload("res://game/scripts/city_paved_road_variants.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
var build_toggle:Button
var _v1_mode:=false
var _v1_rows:Dictionary={}
var _v1_error:=""

var locked:Dictionary={}
var requirements:Dictionary={}
var progress_key:Array=[]
var milestone:=""
var rows:=1
var tile_height:=112.0
const Bill=preload("res://game/scripts/construction_bill.gd")
const Coin=preload("res://game/scripts/city_citizen_money.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const SafetyBuildings=preload("res://game/scripts/city_safety_buildings.gd")
const ExtraHousing=preload("res://game/scripts/city_housing_expansion.gd")
const CivicVariants=preload("res://game/scripts/city_civic_variant_catalog.gd")
const SpecialStorage=preload("res://game/scripts/city_specialized_storage.gd")
const HaulCatalog=preload("res://game/scripts/city_haul_catalog.gd")
const RecipeVariants=preload("res://game/scripts/city_recipe_variants.gd")
const RawWaterCatalog=preload("res://game/scripts/city_raw_water_catalog.gd")
const OilExtras=preload("res://game/scripts/city_oil_fixture_extras.gd")
const SolarLight=preload("res://game/scripts/city_solar_streetlight_catalog.gd")
const Lights=preload("res://game/scripts/city_outdoor_lighting_catalog.gd")
const HygieneCatalog=preload("res://game/scripts/city_hygiene_catalog.gd")
const ResearchSupport=preload("res://game/scripts/city_research_support_catalog.gd")
const PracticalSchool=preload("res://game/scripts/city_practical_school_catalog.gd")
const SurfaceCatalog=preload("res://game/scripts/city_surface_worksite_catalog.gd")
const MetalWorks=preload("res://game/scripts/city_commissioned_metal_stock.gd")
const Census=preload("res://game/scripts/city_census_office.gd")
const Grain=preload("res://game/scripts/city_grain_elevator.gd")
const Segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
const Glass=preload("res://game/scripts/city_glass_workshop.gd")
const WoodTool=preload("res://game/scripts/city_wood_tool_workshop.gd")
const WoodTub=preload("res://game/scripts/city_wood_tub_workshop.gd")
const Cobbler=preload("res://game/scripts/city_cobbler_workshop.gd")
const Reserve=preload("res://game/scripts/city_manual_reserve_depot.gd")
const SeedBank=preload("res://game/scripts/city_seed_bank.gd")
const StarterMarket=preload("res://game/scripts/city_starter_market.gd")
const SnackCatalog=preload("res://game/scripts/city_snack_market_catalog.gd")
const MasonryCatalog=preload("res://game/scripts/city_masonry_workshop_catalog.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const PortableCatalog=preload("res://game/scripts/city_portable_shelter_catalog.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")
const Forage=preload("res://game/scripts/city_forage_worksite_aliases.gd")
const OrchardModules=preload("res://game/scripts/city_orchard_module_aliases.gd")
const FieldAliases=preload("res://game/scripts/city_crop_field_aliases.gd")
const ManualWorkshops=preload("res://game/scripts/city_manual_workshop_variants.gd")
const MaterialTrade=preload("res://game/scripts/city_player_material_trade.gd")
const Memorial=preload("res://game/scripts/city_memorial_ground.gd")
const PreventiveCare=preload("res://game/scripts/city_preventive_care.gd")
const TargetedCare=preload("res://game/scripts/city_targeted_care.gd")
const Ranger=preload("res://game/scripts/city_forest_ranger.gd")
const NoticeBoard=preload("res://game/scripts/city_public_notice_board.gd")
const StorageBuildings=preload("res://game/scripts/city_storage_catalog.gd")
const TrainingBuildings=preload("res://game/scripts/city_training_buildings.gd")
const GROUPS=["All","Homes","Food","Stores","Craft","Water","Services","Roads","Research"]
signal preview_requested(id:String)
signal camp_requested
var home:Button
var close_button:Button
var _browse_cache_timer:Timer
var workshop:Control
var frame:PanelContainer
var detail_shell:PanelContainer
var filter_row:HBoxContainer
var _dock_bounds:Callable
var _dock_key:=Vector4.ZERO
var search:LineEdit
var grid:Control
var matches:Array=[]
var exteriors:Array=[]
var _unplanned:Array=[]
var _unplanned_owner:=0
var exterior_profiles
var stride:Vector2
var columns:=0
var _range:=Vector2i(-1,-1)
var _active_tiles:Dictionary={}
var _finger:=-1
var _origin:=Vector2.ZERO
var _start_offset:=0
var _dragged:=false
var _tap_card:=-1
var _coast:=0.0
var _fraction:=0.0
var _normal:StyleBoxFlat
var _selected:StyleBoxFlat
var scroll:ScrollContainer
var info:RichTextLabel
var hero:TextureRect
var preview:Button
var research_shortcut:Button
var _shortcut_gate:Callable
var _shortcut_dispatch:Callable
var _shortcut_name:Callable
var _shortcut_family:=""
var side:VBoxContainer
var title:Label
var all_plans:Button
var tabs:Array[Button]=[]
var nav:Array[Button]=[]
var entries:Array=[]
var _catalog_entries:Array=[]
var selection:Dictionary={}
var _selection_reselect:=false
var group:="All"
var touch:=48.0
var font_size:=16
var last_poll:=0
var owner_revision:=-1
var owner_id:=0
var _stock_badge_key:Array=[] # only visible tile readiness; no full-catalog stock scan

class Tile extends Button:
	var picture:Texture2D
	var data:Dictionary
	var caption_size:=14
	var restricted:=false
	var stock_badge:=""
	var stock_tip:=""
	var base_tip:=""
	func _draw()->void:
		var font:=get_theme_font("font")
		var line:=font.get_height(caption_size)
		var h:=size.y-line*2-11
		var factor:=minf((size.x-12)/picture.get_width(),h/picture.get_height())
		var extent:=picture.get_size()*factor
		draw_texture_rect(picture,Rect2(Vector2((size.x-extent.x)*.5,4+(h-extent.y)*.5),extent),false)
		if data.has("cell") or data.get("playability")==Playability.REFERENCE:
			draw_rect(Rect2(3,3,75,22),Color("#42535d"))
			draw_string(font,Vector2(5,19),"View only",HORIZONTAL_ALIGNMENT_CENTER,71,13,Color.WHITE)
		elif data.get("survey_only",false):
			draw_rect(Rect2(3,3,64,22),Color("#194e51"))
			draw_string(font,Vector2(5,19),"Survey",HORIZONTAL_ALIGNMENT_CENTER,59,13,Color.WHITE)
		elif restricted:
			draw_rect(Rect2(3,3,65,22),Color("#563f37"))
			draw_string(font,Vector2(5,19),"Locked",HORIZONTAL_ALIGNMENT_CENTER,60,13,Color.WHITE)
		elif not stock_badge.is_empty():
			var badge_font:=clampi(caption_size,13,18)
			var badge_w:=minf(size.x-6,font.get_string_size(stock_badge,HORIZONTAL_ALIGNMENT_LEFT,-1,badge_font).x+12)
			var badge_h:=font.get_height(badge_font)+6
			var positive:=stock_badge in ["All stock","Stage 1 OK"]
			draw_rect(Rect2(3,3,badge_w,badge_h),Color("#245c50") if positive else Color("#80542b"))
			draw_string(font,Vector2(5,6+font.get_ascent(badge_font)),stock_badge,HORIZONTAL_ALIGNMENT_CENTER,badge_w-4,badge_font,Color.WHITE)
		var tint:=Color("#f4c477") if button_pressed else Color("#cce2d1")
		draw_rect(Rect2(2,h+6,size.x-4,size.y-h-8),tint)
		var caption:=PlayerText.clean(str(data.name)).trim_suffix(" exterior")
		var first:=""
		var second:=""
		for word in caption.split(" "):
			if second.is_empty() and font.get_string_size(first+word,HORIZONTAL_ALIGNMENT_LEFT,-1,caption_size).x<size.x-9:first+=word+" "
			else:second+=word+" "
		var y:=h+7+font.get_ascent(caption_size)
		if second.is_empty():y+=line*.5
		for part in [first,second]:
			var label:String=part.strip_edges()
			if label.is_empty():continue
			while label.length()>2 and font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,caption_size).x>size.x-9:
				label=label.left(-2)+"…"
			draw_string(font,Vector2(4,y),label,HORIZONTAL_ALIGNMENT_CENTER,size.x-8,caption_size,Color("#153f41"))
			y+=line

func _button(parent:Control,caption:String,action:Callable)->Button:
	var b:=Button.new()
	b.text=caption;b.pressed.connect(action);parent.add_child(b)
	b.add_theme_stylebox_override("normal",Palette.box(Color("#e0ede1"),Color("#91b2a5"),8,5,2))
	for state in ["hover","pressed","hover_pressed","focus"]:
		b.add_theme_stylebox_override(state,Palette.box(Color("#bedfd0"),Color("#649f91"),8,5,2))
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:b.add_theme_color_override(state,Art.INK)
	nav.append(b)
	return b

## The active V1 map explicitly opts into the roster. Legacy worlds retain
## their historical gallery, while V1 uses only authoritative active IDs.
func set_v1_mode(enabled:bool)->bool:
	_v1_mode=enabled;_v1_rows.clear();_v1_error=""
	if not enabled:return true
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string(Art.V1_ROSTER)) if FileAccess.file_exists(Art.V1_ROSTER) else null
	if not doc is Dictionary or doc.get("schema")!=1 or not doc.get("buildings") is Array or doc.buildings.size()>256:
		_v1_error="V1 construction roster unavailable";return false
	var cards:Dictionary=Art.v1_index().get("cards",{})
	for row in doc.buildings:
		if not row is Dictionary or row.get("state")!="active":continue
		if not row.get("id") is String or row.get("definition_id")!=row.id or not row.get("archetype_id") is String or _v1_rows.has(row.id) or not cards.has(row.id):
			_v1_rows.clear();_v1_error="V1 build card or authoritative ID mismatch";return false
		_v1_rows[row.id]=row.duplicate(true)
	if _v1_rows.is_empty() or _v1_rows.size()!=cards.size():
		_v1_rows.clear();_v1_error="V1 build card coverage incomplete";return false
	return true

func configure(parent:Control,owner:Control)->void:
	workshop=owner
	name="ColonyBlueprints";color=Color("#071e25a8")
	parent.add_child(self);set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame=PanelContainer.new();add_child(frame)
	var paper:=Palette.box(Palette.CITY_PAPER,Color("#86ada0"),12,12,10)
	paper.set_border_width_all(2);paper.shadow_size=6;paper.shadow_color=Color("#17393066")
	frame.add_theme_stylebox_override("panel",paper)
	var col:=VBoxContainer.new();frame.add_child(col)
	var header:=PanelContainer.new();header.name="ConstructionCatalogHeader";col.add_child(header)
	header.add_theme_stylebox_override("panel",Palette.box(Color("#285d59"),Color("#86b2a3"),7,2,1))
	var bar:=HBoxContainer.new();header.add_child(bar)
	title=Label.new();title.text="Construction";title.add_theme_color_override("font_color",Color("#f6f4e5"));bar.add_child(title)
	all_plans=_button(bar,"All plans",func():
		if _valid_owner():_refresh_access(true))
	all_plans.toggle_mode=true
	all_plans.tooltip_text="Include locked plans and reference-only designs; reference cards cannot place buildings."
	all_plans.hide()
	search=LineEdit.new();search.placeholder_text="Find a building";search.clear_button_enabled=true
	search.size_flags_horizontal=SIZE_EXPAND_FILL;bar.add_child(search)
	search.text_changed.connect(func(_s):_populate())
	home=_button(bar,"Camp",func():
		if _valid_owner():
			_dismiss()
			camp_requested.emit())
	home.tooltip_text="Return to the settlement marker"
	home.hide()
	for i in range(1,4):
		var button:=_button(bar,["","Projects","Craft","Stock"][i],_manage.bind(i))
		button.tooltip_text="Open "+button.text
	close_button=_button(bar,"×",_dismiss)
	close_button.tooltip_text="Close construction"
	var filters:=HBoxContainer.new();col.add_child(filters);filter_row=filters
	for key in GROUPS:
		var tab:=_button(filters,key,_filter.bind(key))
		tab.icon=Art.icon(key);tab.tooltip_text=key;tab.toggle_mode=true
		tab.size_flags_horizontal=SIZE_EXPAND_FILL;tabs.append(tab)
	var body:=HBoxContainer.new();body.size_flags_vertical=SIZE_EXPAND_FILL;col.add_child(body)
	scroll=ScrollContainer.new();scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.scroll_deadzone=10;body.add_child(scroll)
	grid=Control.new();scroll.add_child(grid)
	grid.mouse_filter=Control.MOUSE_FILTER_PASS
	_normal=Palette.box(Color("#f4f3e5"),Color("#adc6b7"),8,0,0)
	_selected=Palette.box(Color("#e0eedc"),Color("#568e7d"),8,0,0)
	_selected.set_border_width_all(3)
	scroll.get_h_scroll_bar().value_changed.connect(func(_v):_show_window())
	scroll.resized.connect(_show_window)
	_browse_cache_timer=Timer.new();_browse_cache_timer.one_shot=true;_browse_cache_timer.wait_time=20.0
	_browse_cache_timer.process_mode=Node.PROCESS_MODE_ALWAYS;add_child(_browse_cache_timer)
	_browse_cache_timer.timeout.connect(func():
		if not visible:Art.trim_cold_browse_cache())
	visibility_changed.connect(func():
		if _dock_bounds.is_valid():workshop.set_catalog_cover(visible)
		if not visible:
			_stop_drag()
			_clear_tiles()
			hero.texture=null
			_browse_cache_timer.start()
		else:_browse_cache_timer.stop())
	detail_shell=PanelContainer.new();detail_shell.name="CatalogDetailInspector";body.add_child(detail_shell)
	detail_shell.add_theme_stylebox_override("panel",Palette.box(Color("#faf8ea"),Color("#94b4a7"),8,2,1))
	side=VBoxContainer.new();detail_shell.add_child(side)
	hero=TextureRect.new();hero.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;hero.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;side.add_child(hero)
	info=RichTextLabel.new();info.size_flags_vertical=SIZE_EXPAND_FILL;info.add_theme_color_override("default_color",Art.INK);side.add_child(info)
	preview=_button(side,"Preview site",_preview)
	preview.add_theme_stylebox_override("normal",Palette.box(Color("#417b6e"),Color("#83b8a5"),8,5,3))
	for state in ["hover","pressed","hover_pressed","focus"]:preview.add_theme_stylebox_override(state,Palette.box(Color("#4b887a"),Color("#91c4af"),8,5,3))
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:preview.add_theme_color_override(state,Color("#fff8e6"))
	research_shortcut=_button(side,"Research",_review_required_research)
	research_shortcut.tooltip_text="Review the required research family; no points spent"
	research_shortcut.hide();research_shortcut.disabled=true
	resized.connect(_layout)
	workshop.visibility_changed.connect(func():
		if not workshop.visible:hide())
	hide()

func configure_research_shortcut(gate:Callable,dispatch:Callable,name_provider:Callable=Callable())->void:
	_shortcut_gate=gate;_shortcut_dispatch=dispatch;_shortcut_name=name_provider

func _reset_research_shortcut()->void:
	_shortcut_family=""
	if is_instance_valid(research_shortcut):
		research_shortcut.hide();research_shortcut.disabled=true
	if is_instance_valid(preview):preview.show()

## Reuse the disabled preview's footprint, not another vertical row in
## the short mobile card. Only a currently locked operational definition
## with a genuine unpaid family may offer navigation.
func _sync_research_shortcut()->void:
	var target:=""
	if visible and _valid_owner() and not selection.is_empty() and not selection.has("cell") and selection.get("playability")==Playability.PLAYABLE and locked.has(selection.id) and preview.disabled and _shortcut_gate.is_valid() and _shortcut_dispatch.is_valid():
		target=str(_shortcut_gate.call(str(selection.id)))
	# A steady 600ms description refresh must not toggle an active touch
	# target or reflow the card. Update only on real evidence changes.
	if target==_shortcut_family and research_shortcut.visible==not target.is_empty() and preview.visible==target.is_empty():return
	_shortcut_family=target
	research_shortcut.visible=not target.is_empty();research_shortcut.disabled=target.is_empty()
	preview.visible=target.is_empty()

func _review_required_research()->void:
	if not visible or not _valid_owner() or not is_instance_valid(research_shortcut) or not research_shortcut.visible or research_shortcut.disabled or _shortcut_family.is_empty():return
	var id:=str(selection.get("id",""));var family:=_shortcut_family
	_refresh_access()
	_sync_research_shortcut()
	if id.is_empty() or id!=str(selection.get("id","")) or family!=_shortcut_family or research_shortcut.disabled:return
	if bool(_shortcut_dispatch.call(id,family)):
		hide();workshop.hide()

# Leave the original HUD Build toggle usable while the catalog is open.
# Keep the live city accessible while the build strip sits above its category dock.
# Standalone/legacy workshop fixtures retain their original full-screen browser.
func enable_city_dock(bounds:Callable)->void:
	_dock_bounds=bounds
	if detail_shell.get_parent()!=self:detail_shell.reparent(self,false)
	filter_row.hide()
	color=Color.TRANSPARENT
	frame.name="SettlementBuildStrip"
	_layout.call_deferred()

func _has_point(at:Vector2)->bool:
	if _dock_bounds.is_valid():
		var global_point:=get_global_transform()*at
		return frame.get_global_rect().has_point(global_point) or detail_shell.get_global_rect().has_point(global_point)
	if is_instance_valid(build_toggle) and build_toggle.is_visible_in_tree():
		if build_toggle.get_global_rect().has_point(get_global_transform()*at):return false
		var dock:Node=build_toggle.get_parent().get_parent()
		if dock is ScrollContainer and dock.name=="SettlementCategoryDock" and dock.get_global_rect().has_point(get_global_transform()*at):return false
	return Rect2(Vector2.ZERO,size).has_point(at)

func _layout()->void:
	if not visible or not is_inside_tree():return
	var edge:=Geometry.safe_edges(self,Vector4(8,8,8,8))
	var avail:=size-Vector2(edge.x+edge.z,edge.y+edge.w)
	if is_instance_valid(build_toggle) and build_toggle.is_visible_in_tree():
		var room:=build_toggle.get_global_rect().position.y-edge.y-6
		if room>=290:avail.y=minf(avail.y,room)
	var scale:=maxf(.4,Geometry.screen_from_local(self).y.length())
	touch=clampf(48.0/scale,48,128);font_size=clampi(roundi(14/scale),16,35)
	if _dock_bounds.is_valid():
		_layout_dock(edge,scale)
		return
	var bounds:=Vector2(minf(1240,avail.x),minf(800,avail.y))
	frame.position=Vector2(edge.x,edge.y)+(avail-bounds)*.5;frame.size=bounds
	title.visible=bounds.x>800 and not all_plans.visible;title.add_theme_font_size_override("font_size",font_size+5)
	for b in nav:
		b.custom_minimum_size=Vector2(touch,touch);b.add_theme_font_size_override("font_size",font_size)
		b.add_theme_constant_override("icon_max_width",roundi(touch*.54))
	search.add_theme_font_size_override("font_size",font_size)
	for i in tabs.size():
		tabs[i].text=GROUPS[i] if bounds.x>=9*(font_size*5+touch*.6+14) else ""
		tabs[i].icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if tabs[i].text.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	side.custom_minimum_size.x=roundf(clampf(bounds.x*.27,195,320))
	# The selected strip card already shows this exact image. Avoid a
	# redundant large illustration on short Android screens; the reclaimed
	# physical height makes its costs and actual effects easier to read.
	hero.visible=bounds.y>touch*3+240 and bounds.y*scale>=400.0
	hero.custom_minimum_size.y=clampf(bounds.y*.22,90,175) if hero.visible else 0.0
	info.add_theme_font_size_override("normal_font_size",font_size)
	var space:=maxf(104,bounds.y-2*touch-76)
	rows=clampi(int(space/(maxf(128,font_size*7.5)+7)),1,3)
	tile_height=minf(218,floorf((space+7)/rows)-7)
	_arrange()

func _layout_dock(edge:Vector4,scale:float)->void:
	var safe:=Vector4(_dock_bounds.call())
	_dock_key=safe
	var left:=maxf(edge.x,safe.x+8)
	var right:=minf(size.x-edge.z,safe.z)
	var top:=maxf(edge.y,safe.y+6)
	var bottom:=minf(size.y-edge.w,safe.w-8)
	var width:=maxf(touch*3,right-left)
	var height:=maxf(touch*2.6,bottom-top)
	var inspector_w:=clampf(width*.30,touch*2.8,touch*4.4)
	var strip_h:=minf(maxf(touch*2.65,height*.42),height)
	# Short phones use an adjacent inspector rather than covering the center.
	frame.position=Vector2(left,bottom-strip_h)
	frame.size=Vector2(maxf(touch*3,width-inspector_w-6),strip_h)
	detail_shell.position=Vector2(right-inspector_w,top)
	detail_shell.size=Vector2(inspector_w,height)
	title.hide();hero.hide();hero.custom_minimum_size.y=0
	side.custom_minimum_size=Vector2.ZERO
	for b in nav:
		b.custom_minimum_size=Vector2(touch,touch)
		b.add_theme_font_size_override("font_size",font_size)
		b.add_theme_constant_override("icon_max_width",roundi(touch*.52))
		if b.text in ["Projects","Craft","Stock"]:b.visible=frame.size.x>=touch*10.0
	search.custom_minimum_size.x=0
	search.add_theme_font_size_override("font_size",font_size)
	# The short, narrow detail pane can show more of the actual cost and
	# role explanation without shrinking navigation or confirmation targets.
	info.add_theme_font_size_override("normal_font_size",maxi(12,ceili(12.0/scale)) if size.y*scale<400.0 else font_size)
	rows=1
	tile_height=maxf(touch*1.35,strip_h-touch-32)
	_arrange()

# Keep a single horizontal strip in column-major order. The visible window
# owns its textures. No page remains pinned by an off-screen pool of buttons.
func _arrange()->void:
	_stop_drag()
	stride=Vector2(maxf(136,font_size*8.0)+7,tile_height+7)
	columns=ceili(float(matches.size())/rows)
	grid.custom_minimum_size=Vector2(maxf(0,columns*stride.x-7),rows*stride.y-7)
	_clear_tiles()
	_show_window()

func _clear_tiles()->void:
	for tile in _active_tiles.values():
		grid.remove_child(tile)
		tile.queue_free()
	_active_tiles.clear()
	_range=Vector2i(-1,-1)
	_stock_badge_key.clear()

func _show_window()->void:
	if not visible or matches.is_empty() or stride.x<=0 or not is_instance_valid(scroll):return
	var first:=maxi(0,floori(scroll.scroll_horizontal/stride.x)-1)*rows
	var last:=mini(matches.size(),(ceili((scroll.scroll_horizontal+scroll.size.x)/stride.x)+1)*rows)
	if _range==Vector2i(first,last):return
	_range=Vector2i(first,last)
	var context:Dictionary=workshop._ctx()
	for index in _active_tiles.keys():
		if index>=first and index<last:continue
		var old:Tile=_active_tiles[index]
		_active_tiles.erase(index)
		grid.remove_child(old)
		old.queue_free()
	for i in range(first,last):
		if _active_tiles.has(i):continue
		var d:Dictionary=matches[i]
		var tile:=Tile.new()
		tile.data=d
		tile.restricted=locked.has(d.id)
		tile.picture=_picture(d)
		tile.caption_size=font_size-2
		tile.tooltip_text=PlayerText.clean(str(d.name))
		if d.get("playability")==Playability.REFERENCE:tile.tooltip_text+=" · Reference only"
		tile.base_tip=tile.tooltip_text
		_update_tile_stock(tile,context)
		tile.toggle_mode=true
		tile.add_theme_stylebox_override("normal",_normal)
		for state in ["pressed","hover","hover_pressed","focus"]:tile.add_theme_stylebox_override(state,_selected)
		grid.add_child(tile)
		tile.position=Vector2(i/rows,i%rows)*stride
		tile.size=stride-Vector2(7,7)
		tile.set_pressed_no_signal(selection.get("id","")==d.id)
		tile.pressed.connect(_activate_card.bind(i))
		_active_tiles[i]=tile

## Minimum-footprint, standard-material budget preview only. It never
## claims site validity, workforce availability, or permission to place.
func _stock_status(d:Dictionary,context:Dictionary)->Dictionary:
	if not bool(context.get("camp",false)) or d.has("cell") or d.get("playability")==Playability.REFERENCE or d.get("survey_only",false) or locked.has(d.id):return {}
	if context.has("quota_boundary") and not bool(context.quota_boundary):return {}
	var minimum:int=Plots.minimum(d.id) if Plots.is_plot(d.id) else 0
	var definition:Dictionary=workshop._authority.placement_definition(d.id,minimum,minimum)
	if definition.is_empty():return {}
	var plan:Dictionary=definition
	if workshop._authority.tile_placement_enabled():
		plan=workshop._authority.upgraded_placement_definition(d.id,minimum,minimum,context.get("techs",[]))
	if plan.is_empty() or plan.stages.is_empty():return {}
	var total:Dictionary={}
	for stage in plan.stages:
		for id in stage.materials:total[id]=int(total.get(id,0))+int(stage.materials[id])
	var first:Dictionary=plan.stages[0].materials
	var first_ok:=true
	for id in first:
		if int(workshop._production.available(id))<int(first[id]):first_ok=false;break
	var full_ok:=true
	for id in total:
		if int(workshop._production.available(id))<int(total[id]):full_ok=false;break
	var badge:="All stock" if full_ok else "Stage 1 OK" if first_ok else "Need stock"
	var reason:="Standard materials for "+("minimum plot" if minimum>0 else "this footprint")+": "+("all stages held in available stock" if full_ok else "first stage held in available stock" if first_ok else "first-stage materials missing")+". Stock check only; site and labor still need review."
	return {"badge":badge,"reason":reason}

func _update_tile_stock(tile:Tile,context:Dictionary)->void:
	var status:=_stock_status(tile.data,context)
	var badge:String=str(status.get("badge",""))
	var tip:String=str(status.get("reason",""))
	if badge==tile.stock_badge and tip==tile.stock_tip:return
	tile.stock_badge=badge;tile.stock_tip=tip
	tile.tooltip_text=tile.base_tip+("\n"+tip if not tip.is_empty() else "")
	tile.queue_redraw()

func _refresh_visible_stock(context:Dictionary)->void:
	var key:Array=[workshop._production.economy_revision(),bool(context.get("camp",false)),context.get("techs",[]),bool(context.get("quota_boundary",true))]
	if key==_stock_badge_key:return
	_stock_badge_key=key.duplicate(true)
	for tile in _active_tiles.values():_update_tile_stock(tile,context)

func _picture(d:Dictionary)->Texture2D:
	if d.get("reference_card",false):
		var actual:=Art.v1_picture(str(d.id)) if _v1_mode else Art.picture(str(d.id))
		return actual if actual!=null else Art.icon(Art.category(d))
	var picture:=Art.v1_picture(d.id) if _v1_mode else (Art.exterior(d.cell) if d.has("cell") else Art.picture(d.id))
	return picture if picture!=null else Art.icon(Art.category(d))

func _read_exteriors()->void:
	if not exteriors.is_empty() or not Art.legacy_gallery_available():return
	var records:Variant=JSON.parse_string(FileAccess.get_file_as_string(Art.INDEX))
	if not records is Array or records.size()>Art.SHEET_COUNT*Art.CELLS_PER_PAGE:return
	# Cell zero is the procedural dirt road's thumbnail, already in the registry.
	var checked:Array=[]
	for i in range(1,records.size()):
		var r:Variant=records[i]
		if r is Array and r.size()==4 and (Plots.is_plot(str(r[0])) or SafetyBuildings.has(str(r[0])) or TrainingBuildings.has(str(r[0])) or StorageBuildings.has(str(r[0])) or Industry.has(str(r[0])) or ExtraHousing.has(str(r[0])) or CivicVariants.has(str(r[0])) or SpecialStorage.has(str(r[0])) or HaulCatalog.has(str(r[0])) or RecipeVariants.has(str(r[0])) or RawWaterCatalog.has(str(r[0])) or Lights.has(str(r[0])) or HygieneCatalog.has(str(r[0])) or PracticalSchool.has(str(r[0])) or SurfaceCatalog.has(str(r[0])) or SnackCatalog.has(str(r[0])) or MasonryCatalog.has(str(r[0])) or PortableCatalog.has(str(r[0]))) and workshop._authority.tile_placement_enabled():continue
		if not r is Array or r.size()!=4 or not r[0] is String or not r[1] is String or not r[2] is String or not r[3] is String:return
		checked.append({"id":r[0],"name":r[1],"gallery_group":r[2],"era":r[3],"cell":i,
			"keywords":("%s %s %s %s"%r).to_lower()})
	exteriors=checked

func open()->void:
	if not workshop._guard_binding():return
	owner_revision=workshop._binding_revision;owner_id=workshop._authority.get_instance_id()
	entries=workshop._authority.definitions()
	if _v1_mode:
		exteriors.clear()
		var active:Array=[]
		for d in entries:
			if (PavedRoads.has(str(d.id)) and d==PavedRoads.definition(str(d.id))) or Cobbler.has(str(d.id)) or WoodTub.has(str(d.id)) or WoodTool.has(str(d.id)) or SeedBank.has(str(d.id)) or Segmented.has(str(d.id)) or Glass.has(str(d.id)) or Reserve.has(str(d.id)) or Grain.has(str(d.id)) or Census.has(str(d.id)) or MetalWorks.has(str(d.id)) or StarterMarket.has(str(d.id)) or Exteriors.has(d.id) or Plots.is_plot(str(d.id)) or SafetyBuildings.has(str(d.id)) or TrainingBuildings.has(str(d.id)) or StorageBuildings.has(str(d.id)) or Industry.has(str(d.id)) or ExtraHousing.has(str(d.id)) or CivicVariants.has(str(d.id)) or SpecialStorage.has(str(d.id)) or HaulCatalog.has(str(d.id)) or RecipeVariants.has(str(d.id)) or RawWaterCatalog.has(str(d.id)) or Lights.has(str(d.id)) or HygieneCatalog.has(str(d.id)) or PracticalSchool.has(str(d.id)) or SurfaceCatalog.has(str(d.id)) or SnackCatalog.has(str(d.id)) or MasonryCatalog.has(str(d.id)) or PortableCatalog.has(str(d.id)):active.append(d);continue
			if not _v1_rows.has(d.id):continue
			var row:Dictionary=_v1_rows[d.id]
			# Manifest metadata augments presentation only. Costs and site
			# approval always come from the existing construction owner.
			if row.definition_id!=d.id or str(row.archetype_id)!=str(d.get("archetype_id",d.id)) or str(row.get("role",""))!=str(d.role):continue
			d["v1_biome"]=row.biome if row.get("biome") is String else "";d["v1_archetype"]=str(row.archetype_id)
			active.append(d)
		entries=active
		if _v1_error.is_empty() and entries.filter(func(plan):return not plan.has("exterior_style")).size()-((Plots.IDS.size()+SafetyBuildings.IDS.size()+TrainingBuildings.IDS.size()+1+Industry.ROWS.size()+ExtraHousing.IDS.size()+CivicVariants.IDS.size()+CivicVariants.LEISURE_IDS.size()+CivicVariants.PUBLIC_LEISURE_IDS.size()+SpecialStorage.IDS.size()+HaulCatalog.IDS.size()+RecipeVariants.IDS.size()+RawWaterCatalog.IDS.size()+Lights.IDS.size()+HygieneCatalog.IDS.size()+PracticalSchool.IDS.size()+SpecialStorage.LATE_IDS.size()+SurfaceCatalog.IDS.size()+SnackCatalog.IDS.size()+SnackCatalog.MEAL_IDS.size()+SnackCatalog.SPECIALTY_IDS.size()+MasonryCatalog.IDS.size()+PortableCatalog.IDS.size()+MetalWorks.IDS.size()+1+int(not workshop._authority.definition(Census.ID).is_empty())+int(not workshop._authority.definition(Grain.ID).is_empty())+int(not workshop._authority.definition(Reserve.ID).is_empty())+int(not workshop._authority.definition(Glass.ID).is_empty())+int(not workshop._authority.definition(Segmented.ID).is_empty())+int(not workshop._authority.definition(SeedBank.ID).is_empty())+int(not workshop._authority.definition(WoodTool.ID).is_empty())+int(not workshop._authority.definition(WoodTub.ID).is_empty())+int(not workshop._authority.definition(Cobbler.ID).is_empty())+int(workshop._authority.definition(PavedRoads.STONE)==PavedRoads.definition(PavedRoads.STONE))+int(workshop._authority.definition(PavedRoads.COBBLE)==PavedRoads.definition(PavedRoads.COBBLE))) if workshop._authority.has_method("tile_placement_enabled") and workshop._authority.tile_placement_enabled() else 0)!=_v1_rows.size():_v1_error="Some V1 definitions are unavailable in this world"
	else:
		if workshop._ctx().get("research_enabled",false):exteriors.clear()
		else:_read_exteriors()
	# Preserve legacy preview galleries; V2 presents only proven operational
	# plans by default. The All plans button includes explicitly marked
	# reference designs without authorizing construction.
	if bool(workshop._ctx().get("research_enabled",false)):
		for d in entries:
			var evidence:Dictionary=workshop._plan_evidence(d)
			d["playability"]=evidence.status
			d["playability_reason"]=evidence.reason
	_catalog_entries=entries.duplicate(true)
	search.release_focus()
	show();move_to_front();_layout();_refresh_access(true)

func _refresh_access(force:bool=false)->void:
	var c:Dictionary=workshop._ctx()
	milestone=c.get("milestone","")
	var key:=[c.get("camp",false),c.get("era","Stone Age"),c.get("techs",[]),c.get("research_gates",{}),c.get("research_enabled",false),bool(c.get("origincoin",{}).get("active",false))]
	if not force and key==progress_key:
		_refresh_visible_stock(c)
		return
	progress_key=key.duplicate(true)
	home.visible=bool(key[0])
	all_plans.visible=bool(key[4])
	if all_plans.visible:title.hide()
	var include_locked:=all_plans.visible and all_plans.button_pressed
	locked.clear();requirements.clear()
	var ready:Array=[]
	var future:Array=[]
	var surveys:Array=[]
	var references:Array=[]
	for original in _catalog_entries:
		var d:Dictionary=original.duplicate(true)
		var age:String=Camp.required(d,Construction.ERA_ORDER,bool(key[4])) if key[0] else d.era
		requirements[d.id]=age
		var reasons:=PackedStringArray()
		if bool(key[4]):
			if d.id=="BLD-000031":d.name="Starter School · Communal Hearth"
			elif d.id=="BLD-910003":d.name="Starter Clinic · Restoration Infirmary"
			elif d.id=="PBL-000045":d.name="Elementary School · Schoolhouse"
			elif d.id=="BLD-910011":d.name="High School · Academy"
			var gate:String=str(key[3].get(d.id,""))
			if not gate.is_empty():
				var research_name:=gate.replace("_"," ").capitalize()
				var parts:=gate.split("_")
				if parts.size()==3 and parts[0]=="family" and parts[1].is_valid_int():
					var rank:=int(parts[1])
					if rank>=0 and rank<Construction.ERA_ORDER.size():research_name=Construction.ERA_ORDER[rank]+" "+parts[2].capitalize()
				if _shortcut_name.is_valid():
					var actual_name:=str(_shortcut_name.call(gate))
					if not actual_name.is_empty():research_name=actual_name
				reasons.append("Research "+research_name)
		if Construction.ERA_ORDER.find(key[1])<Construction.ERA_ORDER.find(age):reasons.append(age)
		for tech in d.techs:
			if tech not in key[2]:reasons.append(str(tech).replace("_"," ").replace("."," ").capitalize())
		if d.get("playability")==Playability.REFERENCE:
			d["survey_only"]=false
			references.append(d)
			continue
		d["survey_only"]=not reasons.is_empty() and Art.SURVEY_MESH.has(d.id)
		if d.survey_only and not include_locked:surveys.append(d)
		elif reasons.is_empty():ready.append(d)
		else:
			d["survey_only"]=false
			locked[d.id]=", ".join(reasons)
			future.append(d)
	entries=ready if bool(key[4]) and not include_locked else ready+future+surveys+references
	_populate(not force)

func _valid_owner()->bool:
	return workshop._binding_current() and owner_id==workshop._authority.get_instance_id() and owner_revision==workshop._binding_revision

# A swipe can start directly on a Button. Capture only the card strip so
# recycling the pressed button cannot interrupt the gesture or place a site.
func _stop_drag()->void:
	_finger=-1
	_tap_card=-1
	_coast=0
	_fraction=0

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:_stop_drag()

func _card_at(pos:Vector2)->int:
	if not scroll.get_global_rect().has_point(pos):return -1
	for i in _active_tiles:
		if _active_tiles[i].get_global_rect().has_point(pos):return i
	return -1

func _input(event:InputEvent)->void:
	if not is_visible_in_tree() or not is_instance_valid(scroll):return
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):return
	var pos:Vector2=get_canvas_transform().affine_inverse()*event.position
	if event is InputEventScreenTouch and event.pressed and not event.canceled:
		if not scroll.get_global_rect().has_point(pos):return
		var bar:=scroll.get_h_scroll_bar()
		if bar.visible and bar.get_global_rect().has_point(pos):return
		get_viewport().set_input_as_handled()
		if _finger>=0 and _finger!=event.index:
			_tap_card=-1
			return
		_stop_drag()
		_finger=event.index
		_origin=pos
		_start_offset=scroll.scroll_horizontal
		_dragged=false
		_tap_card=_card_at(pos)
		return
	if _finger<0 or event.index!=_finger:return
	get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch and event.canceled:
		_stop_drag()
		return
	if _origin.distance_to(pos)>10:_dragged=true
	if _dragged:
		scroll.scroll_horizontal=maxi(0,roundi(_start_offset+_origin.x-pos.x))
		if event is InputEventScreenDrag:
			_coast=clampf(-event.velocity.x,-3500,3500)
	if event is InputEventScreenTouch:
		var chosen:=_tap_card
		_finger=-1
		_tap_card=-1
		if not _dragged and chosen>=0 and _card_at(pos)==chosen:_activate_card(chosen)

func _process(_delta:float)->void:
	if not visible:return
	if _finger<0 and absf(_coast)>18:
		var dt:=minf(_delta,.06)
		_fraction+=_coast*dt
		var step:=roundi(_fraction)
		_fraction-=step
		var old:=scroll.scroll_horizontal
		scroll.scroll_horizontal=maxi(0,old+step)
		_coast=0 if step!=0 and scroll.scroll_horizontal==old else _coast*exp(-5.5*dt)
	if not _valid_owner():hide();return
	if _dock_bounds.is_valid() and Vector4(_dock_bounds.call())!=_dock_key:_layout()
	if Time.get_ticks_msec()-last_poll>600:
		last_poll=Time.get_ticks_msec()
		_refresh_access()
		_describe()

func open_category(key:String)->void:
	if key not in GROUPS:return
	search.text="";_filter(key)

func _filter(key:String)->void:
	group=key;_populate()

func _load_remaining_exteriors()->void:
	if exterior_profiles==null or _unplanned_owner==owner_id:return
	_unplanned.clear()
	var existing:Dictionary={}
	for plan in _catalog_entries:existing[plan.id]=true
	for row in exterior_profiles.reference_rows():
		var id:String=row[0]
		if existing.has(id) or id.get_slice("-",0) not in ["BLD","PBL","INF","LGT","WTR","HUT"]:continue
		_unplanned.append({"id":id,"name":row[1],"gallery_group":_reference_group(str(row[1]),str(row[2])),"era":row[3],"cell":-1,"reference_card":true,"keywords":(" ".join(row)).to_lower()})
	_unplanned_owner=owner_id

static func _reference_group(name:String,kind:String)->String:
	var label:=name.to_lower()
	var words:=label.split(" ",false)
	if kind=="Water infrastructure exterior":return "Water"
	if kind=="Lighting asset":return "Services"
	for spec in [["Research",["school","university","academy","college","research","library","institute"]],["Homes",["house","home","apartment","residence","villa","bungalow","shelter","hut","tent"]],["Stores",["warehouse","storage","stockpile","depot","silo","cellar","granary"]],["Water",["water","aqueduct","reservoir","well","pumping"]],["Food",["farm","orchard","pasture","ranch","livestock","barn","food","fish","bakery","butcher","winery","dairy","mill"]],["Roads",["road","bridge","tunnel","railway","station","airport","harbor","harbour","dock","port"]],["Services",["clinic","hospital","police","firehouse","court","municipal","sanitation","chapel","cemetery","temple","market","park","plaza","theatre","theater"]]]:
		for word in spec[1]:
			if words.has(word) or label.begins_with(word+" ") or label.ends_with(" "+word):return spec[0]
	return "Craft" if kind in ["Building exterior","Late-era civilian building exterior"] else "Services"

func _chosen_identity(d:Dictionary,preserve:bool)->bool:
	if d.id!=selection.get("id",""):return false
	# A legacy gallery card is not the same action as a real paid plan,
	# even when the old authored visual happens to share its ID.
	return not preserve or d.has("cell")==selection.has("cell") and d.get("cell",-2)==selection.get("cell",-2)

func _empty_selection(message:String)->void:
	workshop.site_preview_changed.emit({})
	selection={};hero.texture=null;_reset_research_shortcut();preview.disabled=true
	preview.text="Select a plan" if _selection_reselect else "Preview site"
	info.text=message

func _populate(preserve:bool=false)->void:
	if not preserve:_selection_reselect=false
	var previous:=str(selection.get("id",""))
	var prior_scroll:=scroll.scroll_horizontal
	_clear_tiles()
	matches.clear()
	title.text="Construction" if group=="All" else group
	for i in tabs.size():tabs[i].set_pressed_no_signal(GROUPS[i]==group)
	var query:=search.text.strip_edges().to_lower()
	var chosen:=-1
	for d in entries:
		var kind:=Art.category(d)
		if group!="All" and group!=kind:continue
		var words:="%s %s %s %s %s %s"%[d.name,requirements.get(d.id,d.era),d.id,kind,d.get("v1_biome",""),d.get("v1_archetype","")]
		# A separately paid plan can use an original authored visual under
		# a different ID. Find that exact commissioned identity without
		# relabeling or hiding its historical reference-only plan.
		if d.get("playability")==Playability.PLAYABLE:words+=" "+str(d.get("commissioned_visual",""))+" "+str(d.get("starter_market_visual",""))
		if d.get("playability")==Playability.PLAYABLE and PavedRoads.has(str(d.id)):words+=" "+PavedRoads.visual(str(d.id))
		if d.id=="BLD-910003":words+=" clinic health"
		words+=" "+StorageBuildings.search_aliases(str(d.id))
		if d.id in [MaterialTrade.ID,MaterialTrade.TERMINAL] or MaterialTrade.LocalVariants.has(d.id):words+=" trade trading merchant materials exchange"
		if locked.has(d.id):words+=" "+str(locked[d.id])
		if not query.is_empty() and not words.to_lower().contains(query):continue
		if _chosen_identity(d,preserve):chosen=matches.size()
		matches.append(d)
	if all_plans.visible and all_plans.button_pressed:
		_load_remaining_exteriors()
		for record in _unplanned:
			if group!="All" and group!=Art.category(record):continue
			if not query.is_empty() and not record.keywords.contains(query):continue
			if _chosen_identity(record,preserve):chosen=matches.size()
			matches.append(record)
	for d in exteriors:
		if _v1_mode:break
		# Use the identical semantic categorization as live cards. A
		# legacy reference gallery may contain the same visual identity as
		# a newer auxiliary store; its source gallery label is not the
		# authoritative category shown in the current build menu.
		var kind:=Art.category(d)
		if group!="All" and group!=kind:continue
		if not query.is_empty() and not (str(d.keywords)+" "+kind.to_lower()).contains(query):continue
		if _chosen_identity(d,preserve):chosen=matches.size()
		matches.append(d)
	if not preserve:scroll.scroll_horizontal=0
	_arrange()
	if preserve:scroll.scroll_horizontal=prior_scroll
	if preserve and not previous.is_empty() and chosen<0:_selection_reselect=true
	if not matches.is_empty():
		if chosen>=0 or not _selection_reselect:
			_select(chosen if chosen>=0 else 0,preserve and chosen>=0)
			if not preserve:_reveal.call_deferred(chosen if chosen>=0 else 0,selection.id)
		else:
			_empty_selection("The selected plan is no longer in these results. Choose another plan.")
	else:
		_empty_selection(_v1_error if _v1_mode and not _v1_error.is_empty() else "No unlocked buildings in this category yet. Use Research to unlock more." if progress_key.size()>4 and bool(progress_key[4]) else "No buildings found. Try another category or search.")

func _reveal(index:int,id:String)->void:
	if not visible or selection.get("id","")!=id:return
	var start:=float(index/rows)*stride.x
	if start+stride.x>scroll.scroll_horizontal+scroll.size.x or start<scroll.scroll_horizontal:
		scroll.scroll_horizontal=int(start)

# Deliberate touch/keyboard activation opens the live placement overlay in
# one step. Automatic selection during search/filter/poll is read-only;
# dragging the scrolling strip never commits a site.
func _activate_card(index:int)->void:
	if not visible or not _valid_owner() or index<0 or index>=matches.size():return
	_select(index)
	if not preview.disabled and not locked.has(selection.id) and not bool(selection.get("survey_only",false)) and not selection.has("cell"):_preview()

func _select(index:int,preserve:bool=false)->void:
	if index<0 or index>=matches.size():return
	var previous_id:String=str(selection.get("id",""))
	var same:=preserve and _chosen_identity(matches[index],true)
	_selection_reselect=false
	selection=matches[index]
	if not same:
		_reset_research_shortcut()
		# An old footprint is not consent to build the newly selected asset.
		if previous_id!=str(selection.id):workshop.site_preview_changed.emit({})
		hero.texture=_picture(selection)
	for i in _active_tiles:_active_tiles[i].set_pressed_no_signal(i==index)
	if not same:info.scroll_to_line(0)
	if selection.has("cell"):
		workshop.site_preview_changed.emit({})
		preview.disabled=true
		preview.text="View only"
		var details:=PackedStringArray([selection.name,Art.category(selection)])
		if not selection.era.is_empty():details.append(selection.era)
		if exterior_profiles!=null:
			var profile:Dictionary=exterior_profiles.definition(selection.id)
			if not profile.get("description","").is_empty():details.append(profile.description)
		details.append("Design reference. No construction plan available." if selection.get("reference_card",false) else "Exterior preview. No construction plan available.")
		var body:=PlayerText.clean("\n".join(details))
		if info.text!=body:
			var scroll_value:float=info.get_v_scroll_bar().value
			info.text=body
			if same:info.get_v_scroll_bar().value=scroll_value
		return
	preview.text="Survey range" if selection.survey_only else "Preview site"
	preview.disabled=selection.get("playability")==Playability.REFERENCE or (locked.has(selection.id) and (progress_key[0] or _v1_mode or all_plans.button_pressed))
	if preview.disabled:
		preview.text="View only" if selection.get("playability")==Playability.REFERENCE else "Locked";workshop.site_preview_changed.emit({})
	if not same:info.scroll_to_line(0)
	_describe()

func _describe()->void:
	if selection.is_empty() or selection.has("cell") or not _valid_owner():return
	_sync_research_shortcut()
	var d:=selection
	var rows:=PackedStringArray([d.name,"%s · %s"%[Art.category(d),requirements.get(d.id,d.era)]])
	# At compact phone widths the material list fills several lines. Expose
	# the access state before it; a quoted cost never implies permission.
	if d.get("playability")==Playability.REFERENCE:rows[1]="Reference only · "+rows[1]
	elif locked.has(d.id):rows.append("Locked · "+locked[d.id])
	elif d.survey_only:rows.append("Survey only · Build in "+d.era)
	var bill_at:=rows.size()
	rows.append("%s × %s m"%[d.site_width_m,d.site_depth_m])
	if d.has("playability"):
		rows.append(("Reference only · " if d.playability==Playability.REFERENCE else "Playable · ")+str(d.playability_reason))
	if workshop._authority.has_method("tile_placement_enabled") and workshop._authority.tile_placement_enabled():
		rows.append(("%d–%d tiles per side · drag to size"%[Plots.minimum(d.id),Plots.maximum(d.id)]) if Plots.is_plot(d.id) else "%d × %d tiles"%[ceili(d.site_width_m),ceili(d.site_depth_m)])
	if _v1_mode:
		if not _v1_error.is_empty():rows.append(_v1_error)
		if not str(d.get("v1_biome","")).is_empty():rows.append("Exterior style · "+str(d.v1_biome))
		if ExtraHousing.has(str(d.id)):rows.append("Housing style · "+str(d.get("housing_biome","")))
		if str(d.get("v1_archetype",d.id))!=d.id:rows.append("Shared housing rules")
	var thermal:Dictionary=Thermal.spec(str(d.id))
	var water_reach:=ManualWater.manual_reach(str(d.id))
	var market_range:=Art.market_preview_spec(str(d.id))
	var radius:=int(Art.RANGES.get(d.id,0))
	if str(thermal.get("mode",""))=="dual":
		rows.append("64 m local thermal refuge; Modern energy research required.")
		rows.append("Cold: 4 firewood/day, up to 60 residents; dry heat: 8 rainwater/day, up to 40. Drinking first; not electric AC.")
	elif not thermal.is_empty():
		rows.append("%s eligibility radius: %s m · capacity %d"%["Heating" if str(thermal.mode)=="heat" else "Cooling / shade",str(thermal.radius_m),int(thermal.capacity)])
		rows.append("Planned range only; up to %s°C relief when eligible and operating."%str(absf(float(thermal.delta_c))))
		rows.append("Fuel: %d %s per active service day."%[int(thermal.units),str(workshop._production.resource(str(thermal.resource)).get("name",thermal.resource))] if not str(thermal.resource).is_empty() else "Passive shade; no fuel or electrical utility.")
	elif water_reach>0:
		rows.append("Manual raw-water reach: %.0f m · planned only"%water_reach)
		rows.append("Completed liquid raw-water stock and communal room required. Not potable water, pipe coverage or automatic delivery.")
	elif not market_range.is_empty():
		rows.append("%.0f m manual market stock access · planned only"%market_range.manual_reach)
		rows.append("Local cargo up to %.0f m; communal ration release only when market is within %.0f m of the camp. Not household service coverage."%[market_range.cargo_reach,market_range.camp_reach])
	elif radius>0:rows.append("Planning radius  %d m"%radius)
	if d.survey_only:
		rows.append("Compare nearby homes by straight-line distance. Construction and services are unavailable.")
		rows.append("Future construction costs")
	if not milestone.is_empty():rows.append("Next · "+milestone)
	if d.id==Plots.STORAGE_YARD:rows.append("Early open stockpile; later enclosed warehouse requires its own research.")
	if d.id==StorageBuildings.CELLAR and StorageBuildings.cellar_matches(workshop._authority.definition(d.id)):rows.append("Root storage capacity · %d units (%d per lot)"%[StorageBuildings.CELLAR_CAPACITY,StorageBuildings.CELLAR_LOT])
	var canonical:Dictionary=workshop._authority.definition(d.id)
	var auxiliary_storage:bool=workshop._authority.tile_placement_enabled() and StorageBuildings.aux_matches(canonical)
	var auxiliary_housing:bool=workshop._authority.tile_placement_enabled() and ExtraHousing.aux_matches(canonical)
	var timber_tank:bool=RawWaterCatalog.timber_supported(workshop._authority,canonical)
	var manual_receiver:bool=RawWaterCatalog.ManualReceivers.supported(workshop._authority,canonical)
	if manual_receiver:rows.append("Raw rainwater capacity · %d abstract units; manual existing liquid stock only."%RawWaterCatalog.ManualReceivers.capacity(str(d.id)))
	if Segmented.supported(workshop._authority,canonical):rows.append("Raw rainwater capacity · %d abstract units; no measured liquid volume or automatic service."%Segmented.CAPACITY)
	if timber_tank:rows.append("Raw rainwater capacity · %d abstract units; schematic card, original timber exterior in world."%RawWaterCatalog.TIMBER_CAPACITY)
	if auxiliary_storage:
		rows.append("Owned stock capacity · %d units (%d per lot)"%[StorageBuildings.aux_capacity(d.id),StorageBuildings.aux_lot(d.id)])
	if auxiliary_housing:
		rows.append("Housing capacity · %d residents"%workshop._authority.housing_capacity_for_definition(d.id))
	if d.capacity>0:rows.append("Safety staff capacity  %d"%d.capacity if SafetyBuildings.has(d.id) else ("Planning capacity (minimum plot)  %d"%d.capacity if Plots.is_plot(d.id) else "Capacity  %d"%d.capacity))
	if not d.techs.is_empty():rows.append("Requires  "+", ".join(d.techs))
	if Industry.is_specialized(str(d.id)):
		rows.append("Occupation: "+Industry.profession(str(d.id)))
		for recipe in Industry.recipes(str(d.id),workshop._production):rows.append("Produces · "+str(recipe.name))
	var context:Dictionary=workshop._ctx()
	var stages:Array=d.stages
	if workshop._authority.has_method("upgraded_placement_definition") and workshop._authority.tile_placement_enabled():
		var upgraded:Dictionary=workshop._authority.upgraded_placement_definition(d.id,Plots.minimum(d.id) if Plots.is_plot(d.id) else 0,Plots.minimum(d.id) if Plots.is_plot(d.id) else 0,context.get("techs",[]))
		if not upgraded.is_empty():
			stages=upgraded.stages
			var effects:Dictionary=upgraded.get("construction_efficiency",{})
			if int(effects.get("speed_pct",0))>0 or int(effects.get("material_pct",0))>0:rows.append("Research upgrades: +%d%% speed · %d%% material saving"%[int(effects.speed_pct),int(effects.material_pct)])
	var total:Dictionary={}
	var hours:=0
	for stage in stages:
		hours+=int(stage.labor_hours)
		for id in stage.materials:total[id]=int(total.get(id,0))+int(stage.materials[id])
	rows.append("%d crew-hours"%hours)
	var size_min:int=Plots.minimum(d.id) if Plots.is_plot(d.id) else 0
	var price_def:Dictionary=workshop._authority.placement_definition(d.id,size_min,size_min)
	var bill:=Bill.lines(total,workshop._production,context.get("origincoin",{}),price_def)
	if size_min>0:bill.insert(0,"%d × %d minimum plot · resize on site"%[size_min,size_min])
	# Keep costs above long service descriptions, but below access state.
	for i in bill.size():rows.insert(i+bill_at,bill[i])
	rows.append("Materials are consumed by stage. Work waits for missing stock.")
	# Preserve the historical catalog fingerprint while displaying the
	# actual live livestock mechanic, not its former planning-only note.
	if str(d.get("role",""))=="livestock":rows.append("\nCompleted enclosure: compatible captured animals, finite feed/water and grazing; idle keeper shifts collect species-specific goods. Empty pens remain inactive.")
	elif d.id==Plots.STORAGE_YARD:rows.append("\nCompleted open stockpile: finite durable material custody. Local cargo within 160 m needs a paid carrier and named shifts. Optional replenishment only queues whole lots with an idle carrier at source; no free stock or empty return.")
	elif StarterMarket.has(str(d.id)):rows.append("\nCompleted market: finite owned provisions and material distribution. Local cargo can deliver compatible goods within %.0f m through paid carriers. Only non-ration materials may be sent out manually; automatic outgoing routes and hauling away provisions are unavailable."%market_range.cargo_reach)
	elif preload("res://game/scripts/city_commissioned_power.gd").supported(d):rows.append("\n"+preload("res://game/scripts/city_commissioned_power.gd").equipment_description(str(d.id)))
	elif StorageBuildings.has(str(d.id)):rows.append("\nCompleted warehouse: finite dry cargo custody. Local cargo within 160 m uses paid carriers and actual named shifts; optional replenishment needs a carrier at source. No regional freight or empty return from this warehouse. The shared finite merchant offers the same 17 baseline goods and researched finite metal and equipment imports here after OriginCoin research; retrieve stored lots before sale.")
	elif MaterialTrade.LocalVariants.has(d.id) and MaterialTrade.LocalVariants.matches(canonical):rows.append("\n"+MaterialTrade.LocalVariants.notes(d.id))
	elif d.id==MaterialTrade.TERMINAL and MaterialTrade.matches(workshop._authority.definition(d.id)):rows.append("\nActual regional delivery terminal: access the same finite merchant only on a real delivery day. Retrieve one matching whole delivered lot before each sale. No external caravan or sailing simulation.")
	elif d.id==MaterialTrade.ID and MaterialTrade.matches(workshop._authority.definition(d.id)):rows.append("\nCompleted trading yard supports explicit purchases and sales of 17 baseline materials, fuel, crafted goods and wild apples plus researched finite metal and equipment imports with one finite external merchant. Twelve added types enter merchant stock only through your real sales. OriginCoin is earned by actual sales; no automatic wealth or stock.")
	elif d.id in ["PBL-000179","PBL-000180"] and Exteriors.matches(d):rows.append("\nCompleted wastewater endpoint. In Plan, connect a researched paid bathhouse, lift and yard using owned ceramic pipe. Captures only actual wash receipts; drains finite buffers before permanent retirement. Only installed endpoints of a fully drained, retired route may be demolished; no installed pipe refund. No drinking water or stock output.")
	elif Thermal.district_matches(canonical):rows.append("\nCompleted local thermal refuge, activated only after Modern Energy research. Paid heat or low-humidity evaporative cooling within 64m; drinking-water allocation takes priority. No electric AC or distribution pipes.")
	elif WeatherRefuge.matches(canonical):rows.append("\n"+WeatherRefuge.notes())
	elif Memorial.matches(canonical):rows.append("\n"+Memorial.notes(canonical))
	elif PreventiveCare.matches(canonical):rows.append("\n"+PreventiveCare.notes(str(d.id)))
	elif TargetedCare.matches(canonical):rows.append("\n"+TargetedCare.notes(str(d.id)))
	elif not NoticeBoard.PublicServices.spec(str(d.id)).is_empty() and NoticeBoard.matches(workshop._authority.definition(d.id)):rows.append("\n"+NoticeBoard.PublicServices.notes(str(d.id)))
	elif SolarLight.matches(canonical,workshop._authority):rows.append("\n"+SolarLight.NOTES)
	elif OilExtras.matches(canonical,workshop._authority):rows.append("\n"+OilExtras.notes(str(d.id))+" Installation parts: "+str(OilExtras.bill(str(d.id))))
	elif ResearchSupport.matches(canonical,workshop._authority):rows.append("\n"+ResearchSupport.description(str(d.id)))
	elif PracticalSchool.alias_matches(canonical,workshop._authority):rows.append("\n"+PracticalSchool.alias_description(str(d.id)))
	elif NoticeBoard.health_has(str(d.id)) and NoticeBoard.matches(workshop._authority.definition(d.id)):rows.append("\n"+NoticeBoard.health_description(str(d.id)))
	elif NoticeBoard.ForestSurvey.matches(canonical):rows.append("\n"+NoticeBoard.ForestSurvey.notes())
	elif Ranger.matches(canonical):rows.append("\n"+Ranger.notes())
	elif d.id==NoticeBoard.ID and NoticeBoard.matches(workshop._authority.definition(d.id)):rows.append("\nCompleted board lets the player read actual notices, current workforce requests, trade balance and nearby freight. No automatic citizen bonuses or income.")
	elif d.id==StorageBuildings.CELLAR and StorageBuildings.cellar_matches(workshop._authority.definition(d.id)):rows.append("\nCompleted cellar stores actual harvested roots, up to 300 abstract units. No temperature preservation, spoilage suppression or free stock.")
	elif Grain.matches(canonical):rows.append("\n"+Grain.NOTES+" Capacity %d, whole lot up to %d abstract units."%[Grain.CAPACITY,Grain.LOT])
	elif Reserve.matches(canonical):rows.append("\n"+str(canonical.notes))
	elif Cobbler.matches(canonical):rows.append("\n"+Cobbler.NOTES)
	elif WoodTub.matches(canonical):rows.append("\n"+WoodTub.NOTES)
	elif WoodTool.matches(canonical):rows.append("\n"+WoodTool.NOTES)
	elif SeedBank.matches(canonical):rows.append("\n"+SeedBank.NOTES)
	elif timber_tank:rows.append("\n"+RawWaterCatalog.TIMBER_NOTES)
	elif manual_receiver:rows.append("\n"+RawWaterCatalog.ManualReceivers.NOTES)
	elif auxiliary_housing:rows.append("\nCompleted farmhouse provides household shelter within the normal housing owner. No automatic farming or heating.")
	elif Plots.PenAliases.supported(canonical,workshop._authority):rows.append("\n"+Plots.PenAliases.notes(str(d.id)))
	elif Forage.supported(canonical,workshop._authority):rows.append("\n"+Forage.notes(str(d.id)))
	elif OrchardModules.supported(canonical,workshop._authority):rows.append("\n"+OrchardModules.notes(str(d.id)))
	elif FieldAliases.supported(canonical,workshop._authority):rows.append("\n"+FieldAliases.notes(str(d.id)))
	elif ManualWorkshops.matches(canonical) and workshop._authority.tile_placement_enabled():rows.append("\n"+ManualWorkshops.notes(str(d.id)))
	elif Tailor.matches(canonical) and workshop._authority.tile_placement_enabled():rows.append("\n"+Tailor.NOTES)
	elif auxiliary_storage:rows.append("\n"+StorageBuildings.aux_notes(d.id))
	elif SnackCatalog.has(str(d.id)):rows.append("\n"+str(d.notes).replace("living-cost/ration reserves","essential ration reserves"))
	elif not str(d.get("notes","")).is_empty():rows.append("\n"+str(d.notes))
	var body:=PlayerText.clean("\n".join(rows))
	if info.text!=body:
		var scroll_value:float=info.get_v_scroll_bar().value
		info.text=body
		info.get_v_scroll_bar().value=scroll_value

func _preview()->void:
	if not visible or selection.is_empty() or selection.has("cell") or not _valid_owner() or preview.disabled or not preview.visible:return
	var id:=str(selection.id)
	# The catalog polls progression for display. A physical tap between
	# polls must not act on another plan or a now-ineligible old selection.
	_refresh_access()
	if str(selection.get("id",""))!=id or preview.disabled or not preview.visible:return
	if selection.survey_only:
		hide();workshop.start_survey(selection);preview_requested.emit(id);return
	if workshop._current_def==id and workshop._current_material_plan!="standard":
		# The catalog quotes standard materials. Never silently carry an
		# alternate choice into a newly selected site.
		workshop._material_definition=""
	if not workshop.select_building_definition(id):return
	hide()
	if not workshop._review_mode:workshop._toggle_review_mode()
	else:workshop._refresh_site()
	preview_requested.emit(id)

func _dismiss()->void:
	hide();workshop.hide()

func _manage(tab:int)->void:
	if not _valid_owner():return
	hide();workshop._switch_tab(tab)
