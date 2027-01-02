class_name OriginFallCultivationPanel
extends PanelContainer
## Copy-only horticulture UI. The preview dispatcher supplies actual viewpoint
## and synchronized calendar; the panel cannot specify seed count or coordinates.
const FieldPanel=preload("res://game/scripts/city_crop_farm_panel.gd")
var field_panel
var _farm_state:Dictionary={}
const UITheme=preload("res://game/ui/workbench_theme.gd")
const DeskStyle=preload("res://game/ui/compact_management_ui.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var _plot_meter:Dictionary={}
var _touch_floor:=0.0
var _close_local:Button
var _update_local:Button
var provider:Callable
var dispatch:Callable
var choices:OptionButton
var crop_choices:OptionButton
var crop_options:Array=[]
var selected_asset:="PLT-000027"
var overview:Label
var crop_ready:=false
var details:Label
var status:Label
var plant_button:Button
var seed_search_button:Button
var animal_search_button:Button
var pasture_report:Label
var area_box:VBoxContainer
var area_task:OptionButton
var area_pick:Button
var area_send:Button
var area_cancel_pending:Button
var area_size:Label
var area_control:Callable
const CoastalDebris=preload("res://game/scripts/coastal_debris_stock.gd")
const Ore=preload("res://game/scripts/ore_weathering_stock.gd")
const NativeRock=preload("res://game/scripts/native_surface_rock_stock.gd")
const AREA_ACTIONS:=["wood","stone","seeds","crops","herbs","animals","spring_water","halite","gypsum_rock","native_copper","cassiterite","kaolin_clay"]+Ore.RESOURCES+CoastalDebris.RESOURCES+NativeRock.RESOURCES

func area_selection(width:int,height:int)->void:
	area_send.disabled=width<=0 or height<=0
	area_size.text="Tap terrain or drag across it to size the search." if area_send.disabled else "%d × %d m • %d search cells"%[width*32,height*32,width*height]

func _area_controls(col:Control)->void:
	area_box=VBoxContainer.new();col.add_child(area_box);area_box.hide()
	DeskStyle.band(area_box,"Wilderness searches","Gather")
	area_task=OptionButton.new();area_task.custom_minimum_size.y=48;DeskStyle.picker(area_task)
	for title in ["Collect wood","Collect stones","Search for seeds","Search for crops","Gather herbs","Search for domestic animals","Collect spring water","Collect salt crust","Collect gypsum","Collect native copper","Collect cassiterite","Collect kaolin clay"]:area_task.add_item(title)
	for id in Ore.RESOURCES:area_task.add_item("Collect "+Ore.title(id).to_lower())
	for title in ["Collect coastal beach pebbles","Collect coastal driftwood"]:area_task.add_item(title)
	for id in NativeRock.RESOURCES:area_task.add_item("Collect "+id.replace("_"," "))
	area_box.add_child(area_task)
	area_size=Label.new();area_size.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;area_box.add_child(area_size)
	area_pick=Button.new();area_pick.toggle_mode=true;area_pick.text="Select search area";area_pick.custom_minimum_size.y=44;area_box.add_child(area_pick)
	area_pick.toggled.connect(func(enabled):
		area_selection(0,0)
		if area_control.is_valid():area_control.call("choose" if enabled else "cancel",""))
	area_send=Button.new();area_send.text="Queue area search";area_send.custom_minimum_size.y=44;area_box.add_child(area_send)
	area_send.pressed.connect(func():
		if not area_control.is_valid():return
		var result:Dictionary=area_control.call("send",AREA_ACTIONS[area_task.selected])
		area_size.text=result.reason
		if result.ok:
			area_pick.set_pressed_no_signal(false);area_send.disabled=true
		refresh())
	area_cancel_pending=Button.new();area_cancel_pending.text="Cancel pending search orders";area_cancel_pending.custom_minimum_size.y=44;area_box.add_child(area_cancel_pending);area_cancel_pending.hide()
	area_cancel_pending.pressed.connect(func():
		if not area_control.is_valid():return
		var result:Dictionary=area_control.call("cancel_pending","")
		area_size.text=result.reason;refresh())
	area_selection(0,0)
	visibility_changed.connect(func():
		if not visible and area_pick.button_pressed:area_pick.button_pressed=false)

var harvest_button:Button
var irrigation_button:Button
var raw_rainwater:=0
var irrigation_supported:=false
var current_rows:Array=[]
var selected:=""
var boundary_ready:=false

func bind(view_provider:Callable,command_dispatch:Callable)->void:
	provider=view_provider;dispatch=command_dispatch
	if plant_button==null:_build_ui()
	field_panel.bind(func():return _farm_state,dispatch)
	refresh()

func _build_ui()->void:
	theme=UITheme.create_city()
	add_theme_stylebox_override("panel",UITheme.city_panel(8,7))
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var col:=VBoxContainer.new()
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",8)
	scroll.add_child(col)
	DeskStyle.band(col,"Fields, orchards & wildlife","Food")
	_area_controls(col)
	seed_search_button=Button.new();seed_search_button.text="Search wilderness for seeds";seed_search_button.custom_minimum_size.y=44
	seed_search_button.pressed.connect(func():_act({"api":1,"action":"search_wild_seeds"}));col.add_child(seed_search_button);seed_search_button.hide()
	animal_search_button=Button.new();animal_search_button.text="Search wilderness for animals";animal_search_button.custom_minimum_size.y=44
	animal_search_button.pressed.connect(func():_act({"api":1,"action":"search_wild_animals"}));col.add_child(animal_search_button);animal_search_button.hide()
	pasture_report=DeskStyle.details(col)
	pasture_report.name="PastureSearchReport"
	field_panel=FieldPanel.new();col.add_child(field_panel)
	DeskStyle.band(col,"Orchards & individual plots","Plants")
	overview=DeskStyle.details(col,"Plant an owned propagule at the current camera centre. Suitable ground and growing time are required. One finite first harvest.")
	crop_choices=OptionButton.new();DeskStyle.picker(crop_choices)
	crop_choices.custom_minimum_size=Vector2(0,44)
	crop_choices.item_selected.connect(_select_crop)
	col.add_child(crop_choices)
	plant_button=Button.new()
	plant_button.custom_minimum_size=Vector2(0,44)
	plant_button.text="Plant one owned hazelnut here"
	plant_button.pressed.connect(func():_act({"api":1,"action":"plant_hazel"} if selected_asset=="PLT-000027" else {"api":1,"action":"plant_crop","asset":selected_asset}))
	col.add_child(plant_button)
	choices=OptionButton.new();DeskStyle.picker(choices)
	choices.custom_minimum_size=Vector2(0,44)
	choices.item_selected.connect(_select)
	col.add_child(choices)
	details=DeskStyle.details(col)
	_plot_meter=DeskStyle.meter(col,"Growth");_plot_meter.box.hide()
	harvest_button=Button.new()
	harvest_button.custom_minimum_size=Vector2(0,44)
	harvest_button.text="Collect selected mature plot"
	harvest_button.pressed.connect(func():_act({"api":1,"action":"harvest_plot","id":selected}))
	col.add_child(harvest_button)
	irrigation_button=Button.new();irrigation_button.custom_minimum_size=Vector2(0,44)
	irrigation_button.text="Water selected berry (1 raw rainwater)"
	irrigation_button.pressed.connect(func():_act({"api":1,"action":"irrigate_crop","id":selected}))
	col.add_child(irrigation_button)
	_update_local=Button.new()
	_update_local.custom_minimum_size=Vector2(0,48)
	_update_local.text="Refresh plots near current location"
	_update_local.pressed.connect(refresh)
	col.add_child(_update_local)
	_close_local=Button.new()
	_close_local.custom_minimum_size=Vector2(0,48)
	_close_local.text="Close"
	_close_local.pressed.connect(hide)
	col.add_child(_close_local)
	status=Label.new()
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	col.add_child(status)
	for button in [plant_button,harvest_button,area_send]:DeskStyle.primary(button)
	get_viewport().size_changed.connect(_physical_touch)
	_physical_touch()

func _physical_touch()->void:
	if not is_instance_valid(plant_button) or not is_inside_tree():return
	var scale:=Geometry.window_from_local(self).y.length()
	if not is_finite(scale) or scale<=0.0:return
	var height:=maxf(48.0,ceilf(48.0/scale))
	if is_equal_approx(height,_touch_floor):return
	_touch_floor=height
	for control in [area_task,area_pick,area_send,area_cancel_pending,seed_search_button,animal_search_button,crop_choices,plant_button,choices,harvest_button,irrigation_button,_update_local,_close_local]:
		control.custom_minimum_size.y=height
		if control is OptionButton:
			control.get_popup().add_theme_constant_override("v_separation",maxi(8,ceili(height-control.get_theme_font("font").get_height(control.get_theme_font_size("font_size")))))

func refresh()->void:
	if plant_button==null:return
	var v:Dictionary=provider.call() if provider.is_valid() else {}
	boundary_ready=bool(v.get("ready",false))
	area_box.visible=area_control.is_valid()
	var native_ready:=bool(v.get("native_rock_search",false))
	for i in range(AREA_ACTIONS.size()-NativeRock.RESOURCES.size(),AREA_ACTIONS.size()):
		area_task.set_item_disabled(i,not native_ready)
		area_task.get_popup().set_item_tooltip(i,"" if native_ready else "Requires a new 500 km world")
	if not native_ready and area_task.selected>=AREA_ACTIONS.size()-NativeRock.RESOURCES.size():area_task.select(0)
	# Terrain selection is a read-only preview; keep it cancellable even
	# while a world boundary is pending or the queue is full. The authoritative
	# send command rejects any actual unavailable queue admission.
	var pending:=int(v.get("pending_area_count",0))
	area_cancel_pending.visible=area_box.visible and pending>0
	area_cancel_pending.disabled=not bool(v.get("seed_search_ready",false))
	area_cancel_pending.text="Cancel %d pending search order(s)"%pending
	seed_search_button.visible=not area_box.visible and bool(v.get("seed_search",false));seed_search_button.disabled=not bool(v.get("seed_search_ready",false))
	pasture_report.visible=seed_search_button.visible or area_box.visible
	pasture_report.get_parent().visible=pasture_report.visible
	pasture_report.text=DeskStyle.readable_log(str(v.get("pasture_report","")))
	if pasture_report.text.is_empty():pasture_report.text="Queue distinct areas; idle adults share the work. Other finds vary. Animals need a compatible pen within 1.5 km and one active escort."
	animal_search_button.visible=seed_search_button.visible;animal_search_button.disabled=seed_search_button.disabled
	_farm_state=v.get("farms",{})
	if field_panel!=null:field_panel.refresh()
	raw_rainwater=int(v.get("raw_rainwater",0));irrigation_supported=bool(v.get("irrigation_supported",false))
	irrigation_button.visible=irrigation_supported
	irrigation_button.text="Water selected berry • %d raw rainwater owned"%raw_rainwater
	crop_ready=boundary_ready and int(v.get("history_count",0))<int(v.get("max_history",0))
	crop_options=v.get("crops",[])
	crop_choices.clear()
	var crop_index:=0
	for i in crop_options.size():
		var crop:Dictionary=crop_options[i]
		crop_choices.add_item("%s • %d owned"%[crop.name,int(crop.available)])
		if crop.asset==selected_asset:crop_index=i
	if crop_options.is_empty():
		crop_choices.add_item("No available crop routes");crop_choices.disabled=true;plant_button.disabled=true
	else:
		crop_choices.disabled=false;crop_choices.select(crop_index);_select_crop(crop_index)
	current_rows=v.get("plots",[])
	choices.clear()
	var index:=-1
	for i in current_rows.size():
		var row:Dictionary=current_rows[i]
		choices.add_item("%s · %s · %.0f m"%[DeskStyle.named_reference(str(row.get("name","Hazel")),str(row.id)),str(row.state).replace("_"," ").capitalize(),row.distance_m])
		if row.id==selected:index=i
	if current_rows.is_empty():
		choices.add_item("No plots within 160m")
		choices.disabled=true
		index=-1
	else:
		choices.disabled=false
		if index<0:index=0
		choices.select(index)
	_select(index)
	if not boundary_ready:
		harvest_button.disabled=true;irrigation_button.disabled=true
		details.text+="\nWaiting for the game calendar."
	if int(v.get("flora_revision",-1))==0 and int(v.get("available",0))<1:details.text+="\nThis legacy flora world has no natural hazel distribution; use a newly seeded world."

func _select(index:int)->void:
	_plot_meter.box.hide()
	if index<0 or index>=current_rows.size():
		selected="";details.text="No nearby cultivation plot.";harvest_button.disabled=true;irrigation_button.disabled=true;return
	var row:Dictionary=current_rows[index]
	selected=row.id
	if row.get("orchard",false):
		details.text="%s • living perennial tree • planted day %d\n%d/%d suitable juvenile days • %s"%[row.name,row.planted_day,row.growth_days,row.required_days,str(row.state).replace("_"," ").capitalize()]
		if int(row.mature_day)>=0:details.text+="\nFruit development: %d/%d suitable days • harvested seasons: %d\nTree remains until its modeled lifespan ends on day %d."%[int(row.fruit_days),int(row.fruit_required),int(row.harvest_count),int(row.end_day)]
		else:details.text+="\nWeather-limited juvenile growth; no instant crop."
		if row.has("module_id"):details.text+="\n"+DeskStyle.named_reference("Paid orchard yard",str(row.module_id))
		if int(row.mature_day)>=0:DeskStyle.set_fraction(_plot_meter,"Fruit development · %d / %d suitable days"%[row.fruit_days,row.fruit_required],float(row.fruit_days),float(row.fruit_required),int(row.fruit_required)>0)
		else:DeskStyle.set_fraction(_plot_meter,"Juvenile growth · %d / %d suitable days"%[row.growth_days,row.required_days],float(row.growth_days),float(row.required_days),int(row.required_days)>0)
	elif row.has("asset"):
		DeskStyle.set_fraction(_plot_meter,"Growth · %d / %d suitable days"%[row.growth_days,row.required_days],float(row.growth_days),float(row.required_days),int(row.required_days)>0)
		details.text="%s • planted day %d\n%d/%d suitable days • %s"%[row.name,row.planted_day,row.growth_days,row.required_days,row.state.capitalize()]
		if int(row.mature_day)>=0:details.text+="\nFirst crop day %d • collect through day %d"%[row.mature_day,int(row.window_end)-1]
		elif row.state=="growing":
			details.text+="\nWeather or winter pauses growth; attempt ends on day %d."%int(row.deadline_day)
			if row.get("watered_tomorrow",false):details.text+="\nAlready watered for tomorrow only."
			elif irrigation_supported and row.get("hand_irrigation_eligible",false):details.text+="\nOwned basin rainwater may help tomorrow only if moisture is limiting and weather otherwise suitable."
	else:details.text="Planted day %d • First crop day %d\nLast harvest day %d\n%s"%[row.planted_day,row.mature_day,int(row.window_end)-1,"%d days remaining"%int(row.days_remaining) if row.state=="growing" else str(row.state).capitalize()]
	if not str(row.get("harvest_season","")).is_empty():details.text+="\nHarvest season: "+str(row.harvest_season)+" • opens day "+str(row.get("harvest_start",-1)) if int(row.get("harvest_start",-1))>=0 else "\nHarvest season: "+str(row.harvest_season)
	harvest_button.disabled=not boundary_ready or row.state!="ready"
	irrigation_button.disabled=not boundary_ready or not irrigation_supported or raw_rainwater<1 or not row.get("hand_irrigation_eligible",false) or row.state!="growing" or bool(row.get("watered_tomorrow",false))

func _select_crop(index:int)->void:
	if index<0 or index>=crop_options.size():plant_button.disabled=true;return
	var crop:Dictionary=crop_options[index];selected_asset=crop.asset
	var cap_ready:=boundary_ready and bool(crop.get("capacity_allowed",false)) if crop.get("orchard",false) else crop_ready
	plant_button.disabled=not cap_ready or int(crop.available)<1 or not bool(crop.get("season_allowed",true))
	plant_button.text="Plant owned %s here • %d available"%[str(crop.get("input_name",crop.name)).to_lower(),int(crop.available)]
	if crop.get("orchard",false):
		overview.text="%s: plant one owned exact %s after basic agriculture research. %d suitable juvenile days, then %d suitable fruit days before a finite %d-unit seasonal harvest. Tree remains living and can fruit in a later year; no automatic seeds."%[crop.name,crop.input_name,crop.growth,crop.fruit_required,crop.yield]
		if crop.get("commodity",false) or crop.get("ingredient_only",false):overview.text+="\nRaw processing/ingredient stock only; no automatic ready meal."
		if not crop.get("research_allowed",false):overview.text+="\nRequires purchased basic agriculture research."
	elif crop.get("processed_seed",false):
		overview.text="%s: consumes one owned exact %s, recovered through the verified Forest Fruit and Nut Gathering Hut seed-only recipe. %d suitable in-game days and a finite %d-unit first raw stock harvest within %d days of maturity. No instant growth, separate seed grant, food safety claim or Neolithic unlock."%[crop.name,crop.input_name,crop.growth,crop.yield,crop.window]
	elif crop.get("seed_stock",false):
		overview.text="%s: consumes one owned exact %s, not harvested leaves. %d suitable in-game days, one finite %d-unit leaf harvest within %d days of maturity; no seed multiplication. Requires version 8 mature seed collection."%[crop.name,crop.input_name,crop.growth,crop.yield,crop.window]
	elif crop.suitable_days:
		overview.text="%s: consumes one owned whole raw fruit as an abstract game propagule. %d suitable in-game days, pausing for winter or poor natural moisture; one finite %d-unit first harvest within %d days of maturity. No separate seed grant or Neolithic farm unlock."%[crop.name,crop.growth,crop.yield,crop.window]
	else:overview.text="Gather an actual raw hazelnut from wild hazel; plant on suitable clear woodland ground. Original orchard trial: first crop in 730 in-game days, 18 stock units, collect within 365 days. One harvest only."

	if crop.has("sow_season"):
		overview.text+="\nPlant: "+str(crop.sow_season)+" • Harvest: "+str(crop.harvest_season)+("\nSuitable calendar season (site/weather still apply)." if crop.season_allowed else "\nOut of planting season.")

func _act(command:Dictionary)->void:
	var result:Dictionary=dispatch.call(command) if dispatch.is_valid() else {"ok":false,"reason":"No current world"}
	status.text=DeskStyle.readable_log(str(result.get("reason","Unknown response")))
	status.add_theme_color_override("font_color",UITheme.CITY_GOOD if result.get("ok",false) else UITheme.CITY_WARN)
	if result.get("ok",false) and result.has("units"):status.text+=" (%d units)"%int(result.units)
	refresh()
