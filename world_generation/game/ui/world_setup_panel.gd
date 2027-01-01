extends VBoxContainer
## Original map setup panel: explicit seed, existing challenge/climate,
## actual terrain preview and selected legal starting region. All creation
## stays in the existing menu/world controller and camp confirmation.
signal launch_requested(request:Dictionary)
signal feedback_changed(text:String,ready:bool)
const Preview=preload("res://game/scripts/world_setup_preview.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Climate=preload("res://game/scripts/virtual_world_environment.gd")
const UI=preload("res://game/ui/workbench_theme.gd")
var _seed_text:=""
var _difficulty:="normal"
var _climate:="temperate"
var _scale:=1.0
var _touch:=60.0
var _thread:Thread
var _job
var _result:Dictionary={}
var _region:=-1
var seed_field:LineEdit
var difficulty_picker:OptionButton
var climate_picker:OptionButton
var terrain_picker:OptionButton
var generate_button:Button
var random_button:Button
var auto_region_button:Button
var overview:TextureRect
var local_map:TextureRect
var location_label:Label
var detail_label:Label
var supplies_label:Label
var _maps:BoxContainer
var _layout:BoxContainer
var _map_status:Label
var _pending_feedback:=""

func configure(seed_text:String,difficulty:String,climate:String,scale:float,touch:float)->void:
	_seed_text=seed_text if not seed_text.is_empty() else str(_random_seed())
	_difficulty=difficulty if Camp.valid_difficulty(difficulty) else "normal"
	_climate=climate if Climate.valid_climate(climate) else "temperate"
	_scale=clampf(scale,1.0,1.5);_touch=clampf(touch,60.0,134.0)

func _random_seed()->int:
	return maxi(1,int(Time.get_unix_time_from_system())*1000000+int(randi()%1000000))

func _ready()->void:
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",12)
	theme=UI.create_city()
	theme.default_font_size=roundi(19.0*_scale)
	_layout=BoxContainer.new();_layout.add_theme_constant_override("separation",12);_layout.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(_layout)
	var controls:=_card(_layout)
	controls.add_child(_label("WORLD OPTIONS",14,UI.CITY_GOOD))
	controls.add_child(_label("Map seed",18))
	var seed_row:=HBoxContainer.new();seed_row.add_theme_constant_override("separation",8);controls.add_child(seed_row)
	seed_field=LineEdit.new();seed_field.name="SetupSeed";seed_field.placeholder_text="Nonzero signed seed";seed_field.max_length=20;seed_field.text=_seed_text;seed_field.custom_minimum_size.y=_touch;seed_field.size_flags_horizontal=Control.SIZE_EXPAND_FILL;seed_row.add_child(seed_field)
	random_button=_button("Random","SetupRandomSeed",_randomize_seed);seed_row.add_child(random_button)
	controls.add_child(_label("Opening difficulty",18))
	difficulty_picker=_picker(controls,"SetupDifficulty",Camp.DIFFICULTIES,func(id):return Camp.difficulty_name(id),_difficulty)
	supplies_label=_label("",15,UI.CITY_MUTED);controls.add_child(supplies_label)
	controls.add_child(_label("Climate",18))
	climate_picker=_picker(controls,"SetupClimate",Climate.CLIMATE_IDS,func(id):return Climate.climate_name(id),_climate)
	controls.add_child(_label("Starting landscape",18))
	terrain_picker=_picker(controls,"SetupTerrain",Preview.PREFERENCES,func(id):return Preview.NAMES[id],"balanced")
	detail_label=_label("",15,UI.CITY_MUTED);controls.add_child(detail_label)
	generate_button=_button("Generate map preview","GenerateMapPreview",_generate);generate_button.size_flags_horizontal=Control.SIZE_EXPAND_FILL;controls.add_child(generate_button)
	controls.add_child(_label("1,500 × 1,500 km seamless world. The active 3D window is bounded to 12 × 12 km. Starting terrain selects a location, not a new world size or terrain generator.",14,UI.CITY_MUTED))
	var view:=_card(_layout)
	view.add_child(_label("SEE YOUR WORLD",14,UI.CITY_GOOD))
	_map_status=_label("Generate a preview from the exact seed.",18);view.add_child(_map_status)
	_maps=BoxContainer.new();_maps.add_theme_constant_override("separation",10);_maps.size_flags_horizontal=Control.SIZE_EXPAND_FILL;view.add_child(_maps)
	var global_col:=VBoxContainer.new();global_col.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_maps.add_child(global_col)
	global_col.add_child(_label("Whole-world overview",15,UI.CITY_MUTED))
	overview=_map("SetupWorldMap");global_col.add_child(overview);overview.gui_input.connect(_map_input)
	global_col.add_child(_label("Tap a region to survey that area.",13,UI.CITY_MUTED))
	var local_col:=VBoxContainer.new();local_col.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_maps.add_child(local_col)
	local_col.add_child(_label("Starting area · 12 km",15,UI.CITY_MUTED))
	local_map=_map("SetupLocalMap");local_map.mouse_filter=Control.MOUSE_FILTER_IGNORE;local_col.add_child(local_map)
	local_col.add_child(_label("Cross marks the proposed camp, not owned land.",13,UI.CITY_MUTED))
	location_label=_label("No starting site selected yet.",17);view.add_child(location_label)
	auto_region_button=_button("Find suggested area","SetupAutoRegion",_choose_auto);view.add_child(auto_region_button);auto_region_button.disabled=true
	view.add_child(_label("You can still move the camp marker after entering. No region, citizen or inventory is created by this preview.",14,UI.CITY_MUTED))
	seed_field.text_changed.connect(func(_value):_changed_map_inputs())
	difficulty_picker.item_selected.connect(func(_idx):_refresh_summaries())
	climate_picker.item_selected.connect(func(_idx):_changed_map_inputs())
	terrain_picker.item_selected.connect(func(_idx):_changed_map_inputs())
	resized.connect(_adapt_layout)
	_refresh_summaries();_adapt_layout();set_process(false)

func _label(text:String,points:int=18,color:Color=UI.CITY_INK)->Label:
	var l:=Label.new();l.text=text;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.add_theme_font_size_override("font_size",roundi(points*_scale));l.add_theme_color_override("font_color",color)
	return l

func _card(parent:Container)->VBoxContainer:
	var p:=PanelContainer.new();p.size_flags_horizontal=Control.SIZE_EXPAND_FILL;p.add_theme_stylebox_override("panel",UI.city_panel(12,10));parent.add_child(p)
	var c:=VBoxContainer.new();c.add_theme_constant_override("separation",8);c.size_flags_horizontal=Control.SIZE_EXPAND_FILL;p.add_child(c);return c

func _button(text:String,id:String,action:Callable)->Button:
	var b:=Button.new();b.name=id;b.text=text;b.custom_minimum_size.y=_touch;b.add_theme_font_size_override("font_size",roundi(18*_scale));b.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING;b.pressed.connect(action);return b

func _picker(parent:Container,id:String,options:Array,display:Callable,selected:String)->OptionButton:
	var p:=OptionButton.new();p.name=id;p.custom_minimum_size.y=_touch;p.size_flags_horizontal=Control.SIZE_EXPAND_FILL;p.add_theme_font_size_override("font_size",roundi(18*_scale))
	for value in options:
		p.add_item(str(display.call(value)));p.set_item_metadata(p.item_count-1,value)
	p.select(options.find(selected))
	var popup:=p.get_popup();popup.add_theme_constant_override("v_separation",ceili(_touch));popup.add_theme_font_size_override("font_size",roundi(18*_scale))
	parent.add_child(p);return p

func _map(id:String)->TextureRect:
	var p:=TextureRect.new();p.name=id;p.custom_minimum_size=Vector2(140,150);p.size_flags_horizontal=Control.SIZE_EXPAND_FILL;p.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;p.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;p.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	# A neutral grey card, not a fabricated map, before generation.
	var image:=Image.create_empty(4,4,false,Image.FORMAT_RGB8);image.fill(Color("#acb7a5"));p.texture=ImageTexture.create_from_image(image)
	return p

func refresh_touch_floor(touch:float)->void:
	_touch=clampf(touch,60.0,134.0)
	for picker in [difficulty_picker,climate_picker,terrain_picker]:
		if is_instance_valid(picker):
			picker.custom_minimum_size.y=_touch
			picker.get_popup().add_theme_constant_override("v_separation",ceili(_touch))
	for control in [seed_field,random_button,generate_button,auto_region_button]:
		if is_instance_valid(control):control.custom_minimum_size.y=_touch

func _adapt_layout()->void:
	if _layout==null:return
	_layout.vertical=size.x<820.0*_scale
	_maps.vertical=size.x<460.0*_scale
	var width:=clampf(size.x/(1.0 if _layout.vertical else 2.0),250,620)
	var map_height:=clampf(width/2.3,145,260)
	for p in [overview,local_map]:
		if p!=null:p.custom_minimum_size.y=map_height if not _maps.vertical else minf(width,260.0)

func difficulty()->String:return str(difficulty_picker.get_item_metadata(difficulty_picker.selected))
func climate()->String:return str(climate_picker.get_item_metadata(climate_picker.selected))
func terrain()->String:return str(terrain_picker.get_item_metadata(terrain_picker.selected))
func _seed_valid()->bool:return Preview.valid_seed(seed_field.text)
func _busy()->bool:return _thread!=null

func _refresh_summaries()->void:
	var stock:=Camp.opening_supplies(difficulty())
	supplies_label.text="30 survivors (10 male, 20 female) · "+Camp.difficulty_summary(difficulty())+" Branches %d. %s."%[stock.oak_branch,Climate.climate_summary(climate())]
	detail_label.text=Preview.DETAILS[terrain()]
	generate_button.disabled=not _seed_valid() or _busy()
	_feedback("Preview ready. Start with the highlighted proposed area." if ready_to_launch() else ("Generate a map to inspect an actual starting site." if _seed_valid() else "Use a nonzero signed integer seed."))

func _feedback(text:String)->void:
	_pending_feedback=text;feedback_changed.emit(text,ready_to_launch())

func ready_to_launch()->bool:
	return not _busy() and _seed_valid() and bool(_result.get("ok",false)) and _result.get("seed")==seed_field.text and _result.get("climate")==climate() and _result.get("terrain")==terrain() and Preview.valid_site_payload(_result.get("site",{}),seed_field.text.to_int(),climate())

func _randomize_seed()->void:
	if _busy():return
	seed_field.text=str(_random_seed());_changed_map_inputs()

func _changed_map_inputs()->void:
	if _busy():return
	_result={};_region=-1
	var blank:=Image.create_empty(4,4,false,Image.FORMAT_RGB8);blank.fill(Color("#acb7a5"))
	overview.texture=ImageTexture.create_from_image(blank);local_map.texture=ImageTexture.create_from_image(blank)
	auto_region_button.disabled=true;location_label.text="No starting site selected yet.";_map_status.text="Preview needs regeneration."
	_refresh_summaries()

func _set_busy(active:bool)->void:
	seed_field.editable=not active
	random_button.disabled=active
	climate_picker.disabled=active;terrain_picker.disabled=active
	generate_button.disabled=active or not _seed_valid()
	auto_region_button.disabled=active or _result.is_empty()
	set_process(active)

func _generate()->void:
	if _busy() or not _seed_valid():return
	_start_survey(_region)

func _choose_auto()->void:
	if _busy() or not _seed_valid():return
	_start_survey(-1)

func _start_survey(region:int)->void:
	if _busy():return
	_region=region
	_result={}
	_job=Preview.new();_thread=Thread.new()
	_set_busy(true);_map_status.text="Surveying exact seeded terrain…";location_label.text="Checking legal camp ground…"
	_feedback("Preparing actual local preview. You may return without creating a world.")
	var err:=_thread.start(_job.generate.bind(seed_field.text.to_int(),climate(),terrain(),region))
	if err!=OK:
		_thread=null;_job=null;_set_busy(false);_map_status.text="Could not start preview.";_feedback("Try the preview again.")

func _process(_delta:float)->void:
	if _thread==null or _thread.is_alive():return
	var answer:Variant=_thread.wait_to_finish()
	_thread=null;_job=null
	_result=answer if answer is Dictionary else {}
	_set_busy(false)
	if _result.get("cancelled",false):return
	if _result.get("overview") is Image:overview.texture=ImageTexture.create_from_image(_result.overview)
	if _result.get("local") is Image:local_map.texture=ImageTexture.create_from_image(_result.local)
	else:
		var blank:=Image.create_empty(4,4,false,Image.FORMAT_RGB8);blank.fill(Color("#acb7a5"));local_map.texture=ImageTexture.create_from_image(blank)
	if bool(_result.get("ok",false)):
		var site:Dictionary=_result.site;var summary:Dictionary=_result.summary
		_map_status.text="Verified start · "+str(summary.biome)
		var distance:="not within the local source-distance model" if not is_finite(float(summary.freshwater_m)) else "%.0f m"%float(summary.freshwater_m)
		location_label.text="Region %d · East %.1f km / South %.1f km\n%.0f m elevation · %.1f°C at start · Freshwater %s"%[int(site.region_id)+1,float(site.x_m)/1000.0,float(site.z_m)/1000.0,float(summary.height),float(summary.temperature),distance]
		_feedback("Selected area is camp-approved; final placement remains yours.")
	else:
		_map_status.text="No verified starting site";location_label.text=str(_result.get("reason","Preview could not be prepared."))
		_feedback(location_label.text)
	auto_region_button.disabled=not _result.has("overview")

func _map_input(event:InputEvent)->void:
	if _busy() or not _result.has("overview"):return
	var p:=Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:p=event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:p=event.position
	else:return
	var side:=minf(overview.size.x,overview.size.y)
	if side<=0:return
	var corner:=(overview.size-Vector2(side,side))*.5
	var uv:=(p-corner)/side
	var region:=Preview.region_at(uv)
	if region>=0:
		overview.accept_event();_start_survey(region)

func launch()->void:
	if not ready_to_launch():_feedback("Generate a valid map and starting point first.");return
	launch_requested.emit({"seed":seed_field.text.to_int(),"difficulty":difficulty(),"climate":climate(),"site":_result.site.duplicate(true)})

func _exit_tree()->void:
	if _thread!=null:
		if _job!=null:_job.cancel()
		_thread.wait_to_finish();_thread=null;_job=null
