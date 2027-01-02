extends VBoxContainer
## Embedded, scroll-parent-friendly field controls. The sole command payload
## is an existing field identity and crop ID; no caller-supplied seed amount,
## dimensions, weather, labor or day. Actual authority rechecks every option.
const DeskStyle=preload("res://game/ui/compact_management_ui.gd")
const UITheme=preload("res://game/ui/workbench_theme.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var _cycle_meter_row:HBoxContainer
var _sow_meter:Dictionary={}
var _growth_meter:Dictionary={}
var _harvest_meter:Dictionary={}
var _planting_meter:Dictionary={}
var _touch_floor:=0.0
var provider:Callable
var dispatch:Callable
var field_choices:OptionButton
var crop_choices:OptionButton
var details:Label
var crop_details:Label
var result_label:Label
var fertilizer:OptionButton
var soil_button:Button
var survey_sow_button:Button
var sow_button:Button
var selected_sow_button:Button
var harvest_button:Button
var early_button:Button
var auto_harvest_button:Button
var auto_sow_button:Button
var stop_auto_sow_button:Button
var seed_reserve:SpinBox
var rotation_picker:OptionButton
var _rotation_choice:=""
var auto_sow_details:Label
var _auto_sow_key:Array=[]
var fields:Array=[]
var crops:Array=[]
var selected_field:=""
var selected_crop:=""
var panel_ready:=false

func bind(view_provider:Callable,command_dispatch:Callable)->void:
	provider=view_provider;dispatch=command_dispatch;_auto_sow_key=[]
	if field_choices==null:_build_ui()
	refresh()

func _label(text_value:String)->Label:
	var label:=Label.new();label.text=text_value;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_child(label);return label
func _picker()->OptionButton:
	var picker:=OptionButton.new();picker.custom_minimum_size.y=44;picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	DeskStyle.picker(picker);add_child(picker);return picker
func _build_ui()->void:
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	theme=UITheme.create_city();add_theme_constant_override("separation",5)
	DeskStyle.band(self,"Fields & harvests","Food")
	_label("Build and prepare the field first. Owned seeds, willing workers, suitable weather and harvest season are required.")
	field_choices=_picker();field_choices.name="FarmField";field_choices.item_selected.connect(_select_field)
	details=DeskStyle.details(self)
	_cycle_meter_row=HBoxContainer.new();_cycle_meter_row.add_theme_constant_override("separation",6);add_child(_cycle_meter_row)
	_sow_meter=DeskStyle.meter(_cycle_meter_row,"Sowing")
	_growth_meter=DeskStyle.meter(_cycle_meter_row,"Growth")
	_harvest_meter=DeskStyle.meter(_cycle_meter_row,"Harvest")
	_cycle_meter_row.hide()
	crop_choices=_picker();crop_choices.name="FarmCrop";crop_choices.item_selected.connect(_select_crop)
	crop_details=DeskStyle.details(self)
	_planting_meter=DeskStyle.meter(self,"Owned seeds");_planting_meter.box.hide()
	fertilizer=OptionButton.new();fertilizer.name="FieldFertilizer";fertilizer.custom_minimum_size.y=48;DeskStyle.picker(fertilizer);add_child(fertilizer)
	fertilizer.item_selected.connect(_show_dose)
	sow_button=Button.new();sow_button.custom_minimum_size.y=44;sow_button.text="Order sowing";sow_button.pressed.connect(func():_act({"api":1,"action":"farm_sow","instance_id":selected_field,"crop_id":selected_crop}));add_child(sow_button)
	selected_sow_button=Button.new();selected_sow_button.name="FarmSelectedSeedSow";selected_sow_button.custom_minimum_size.y=48;selected_sow_button.hide()
	selected_sow_button.pressed.connect(func():
		if crop_choices.selected<0 or crop_choices.selected>=crops.size():return
		var chosen:Dictionary=crops[crop_choices.selected]
		_act({"api":1,"action":"farm_sow","instance_id":selected_field,"crop_id":selected_crop,"seed_stock":str(chosen.get("selected_seed_id",""))}))
	add_child(selected_sow_button)
	soil_button=Button.new();soil_button.name="FarmSoilSurvey";soil_button.custom_minimum_size.y=48;soil_button.text="Survey field soil";soil_button.pressed.connect(func():_act({"api":1,"action":"farm_survey","instance_id":selected_field}));add_child(soil_button)
	survey_sow_button=Button.new();survey_sow_button.name="FarmSurveySow";survey_sow_button.custom_minimum_size.y=48;survey_sow_button.text="Sow with fertile tile bonus";survey_sow_button.pressed.connect(func():_act({"api":1,"action":"farm_sow","instance_id":selected_field,"crop_id":selected_crop,"soil_survey":true}));add_child(survey_sow_button)
	harvest_button=Button.new();harvest_button.custom_minimum_size.y=44;harvest_button.text="Order harvest";harvest_button.pressed.connect(func():_act({"api":1,"action":"farm_harvest","instance_id":selected_field}));add_child(harvest_button)
	early_button=Button.new();early_button.name="FarmEmergencyHarvest";early_button.custom_minimum_size.y=48;early_button.text="Emergency cut (reduced yield)";early_button.pressed.connect(func():_act({"api":1,"action":"farm_harvest_early","instance_id":selected_field}));add_child(early_button)
	auto_harvest_button=Button.new();auto_harvest_button.custom_minimum_size.y=48;auto_harvest_button.toggle_mode=true
	auto_harvest_button.toggled.connect(func(enabled):_act({"api":1,"action":"farm_auto_harvest","instance_id":selected_field,"enabled":enabled}));add_child(auto_harvest_button)
	DeskStyle.band(self,"Auto-sowing & retained seeds","Plants")
	seed_reserve=SpinBox.new();seed_reserve.name="AutoSowSeedReserve";seed_reserve.min_value=0;seed_reserve.max_value=1000000000;seed_reserve.step=1;seed_reserve.prefix="Keep ";seed_reserve.custom_minimum_size.y=48;seed_reserve.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(seed_reserve)
	_label("Optional rotation crop • same seed floor per crop")
	rotation_picker=_picker();rotation_picker.name="FarmRotationCrop";rotation_picker.custom_minimum_size.y=48;rotation_picker.clip_text=true
	rotation_picker.item_selected.connect(func(_i):_rotation_choice=str(rotation_picker.get_selected_metadata()))
	auto_sow_button=Button.new();auto_sow_button.name="FarmAutoSow";auto_sow_button.custom_minimum_size.y=48;auto_sow_button.text="Enable / update auto-sowing"
	auto_sow_button.pressed.connect(_save_auto_sow);add_child(auto_sow_button)
	stop_auto_sow_button=Button.new();stop_auto_sow_button.name="FarmStopAutoSow";stop_auto_sow_button.custom_minimum_size.y=48;stop_auto_sow_button.text="Stop future sowing"
	stop_auto_sow_button.pressed.connect(func():_act({"api":1,"action":"farm_auto_sow","instance_id":selected_field,"enabled":false}));add_child(stop_auto_sow_button)
	auto_sow_details=DeskStyle.details(self)
	result_label=_label("")
	for button in [sow_button,selected_sow_button,survey_sow_button,harvest_button,auto_sow_button]:DeskStyle.primary(button)
	get_viewport().size_changed.connect(_physical_touch)
	_physical_touch()

func _physical_touch()->void:
	if not is_instance_valid(sow_button) or not is_inside_tree():return
	var scale:=Geometry.window_from_local(self).y.length()
	if not is_finite(scale) or scale<=0.0:return
	var height:=maxf(48.0,ceilf(48.0/scale))
	if is_equal_approx(height,_touch_floor):return
	_touch_floor=height
	for control in [field_choices,crop_choices,fertilizer,sow_button,selected_sow_button,soil_button,survey_sow_button,harvest_button,early_button,auto_harvest_button,seed_reserve,rotation_picker,auto_sow_button,stop_auto_sow_button]:
		control.custom_minimum_size.y=height
		if control is OptionButton:
			control.get_popup().add_theme_constant_override("v_separation",maxi(8,ceili(height-control.get_theme_font("font").get_height(control.get_theme_font_size("font_size")))))

func refresh()->void:
	if field_choices==null:return
	var state:Dictionary=provider.call() if provider.is_valid() else {}
	panel_ready=bool(state.get("ok",false));visible=panel_ready
	fields=state.get("fields",[]);field_choices.clear()
	if fields.is_empty():
		field_choices.add_item("No crop farms yet");field_choices.disabled=true;_select_field(-1);return
	field_choices.disabled=false
	var index:=0
	for i in fields.size():
		var row:Dictionary=fields[i]
		var plan:Dictionary=row.get("cycle",{}).get("forecast",{})
		var flag:=""
		if not plan.is_empty():
			flag="Check storage" if plan.awaiting_stock else "Too late" if plan.too_late else "%dd left"%plan.days_left
			flag+=" · "
		field_choices.add_item("%s%s · %d×%d"%[flag,DeskStyle.named_reference(str(row.name),str(row.id)),int(row.width),int(row.depth)])
		if row.id==selected_field:index=i
	field_choices.select(index);_select_field(index)
func _select_field(index:int)->void:
	crop_choices.clear();crops=[]
	_cycle_meter_row.hide()
	if index<0 or index>=fields.size():
		selected_field="";soil_button.disabled=true;survey_sow_button.hide();early_button.disabled=true;early_button.hide();details.text="No field selected. Open Build → Food and choose a general, paddy or specialist farm.";crop_choices.add_item("No available crop");crop_choices.disabled=true;_select_crop(-1);harvest_button.disabled=true;auto_harvest_button.disabled=true;auto_harvest_button.set_pressed_no_signal(false);auto_harvest_button.text="Auto-harvest: OFF";auto_sow_button.disabled=true;stop_auto_sow_button.disabled=true;seed_reserve.editable=false;rotation_picker.disabled=true;auto_sow_details.text="";return
	var field:Dictionary=fields[index];selected_field=str(field.id);soil_button.disabled=not panel_ready
	var cycle:Dictionary=field.get("cycle",{})
	var early:Dictionary=field.get("early_quote",{})
	early_button.visible=not cycle.is_empty() and not bool(cycle.get("early_harvest",false)) and int(cycle.get("mature_day",-1))<0
	early_button.disabled=not panel_ready or not bool(field.get("early_ready",false))
	early_button.tooltip_text=str(field.get("early_reason",""))
	early_button.text=("%s · %d units"%["Young crop harvest" if early.get("young",false) else "Emergency cut",int(early.units)]) if not early.is_empty() else "Emergency cut (reduced yield)"
	auto_harvest_button.set_pressed_no_signal(bool(field.get("auto_harvest",false)))
	auto_harvest_button.text="Auto-harvest: ON" if auto_harvest_button.button_pressed else "Auto-harvest: OFF"
	auto_harvest_button.disabled=not panel_ready or (not auto_harvest_button.button_pressed and not bool(field.get("auto_harvest_can_enable",false)))
	auto_harvest_button.tooltip_text="Orders mature crops in their harvest season when workforce is available. Auto-sowing is a separate optional policy."
	var rule:Dictionary=field.get("auto_sow",{})
	var key:Array=[selected_field,rule.get("crop",""),rule.get("alternate",""),rule.get("retain",0),not rule.is_empty()]
	if key!=_auto_sow_key:
		_auto_sow_key=key.duplicate(true)
		seed_reserve.value=int(rule.get("retain",0))
		_rotation_choice=str(rule.get("alternate",""))
		if not rule.is_empty():selected_crop=str(rule.crop)
	stop_auto_sow_button.disabled=not panel_ready or not bool(field.get("auto_sow_can_disable",false))
	auto_sow_details.text="Off. Explicitly select a crop; by default sowing is manual."
	if not rule.is_empty():
		auto_sow_details.text="Auto-sowing: %s · keep %d seed units.\n%s."%[str(rule.crop).replace("_"," ").capitalize(),int(rule.retain),str(rule.get("reason","Waiting for eligible field and willing farmer"))]
		if rule.has("alternate"):auto_sow_details.text+="\nRotation: %s / %s · next: %s. Switch only after completed harvest."%[str(rule.crop).replace("_"," ").capitalize(),str(rule.alternate).replace("_"," ").capitalize(),str(rule.get("next_crop_name",rule.crop))]
	details.text="%s • %d × %d tiles (%d m²) • %s"%[str(field.name),int(field.width),int(field.depth),int(field.area),"Operational" if field.operational else "Construction or repair needed"]
	var soil:Dictionary=field.get("survey",{})
	if not soil.is_empty():details.text+="\nSurvey (16m cells): %d/%d fertile tiles · %d%% average fertility. Bonus doubles only those tiles."%[int(soil.fertile_tiles),int(field.area),int(soil.average_percent)]
	if not cycle.is_empty():
		_cycle_meter_row.show()
		for meter in [[_sow_meter,"Sowing",float(cycle.sow_progress)],[_growth_meter,"Growth",float(cycle.growth_progress)],[_harvest_meter,"Harvest",float(cycle.harvest_progress)]]:
			DeskStyle.set_fraction(meter[0],"%s %d%%"%[meter[1],floori(100.0*meter[2])],meter[2],1.0)
		if cycle.get("early_harvest",false):details.text+="\nEarly cut, frozen at %d%% growth. Expected %d %s; remaining growth forfeited."%[floori(100.0*float(cycle.growth_progress)),int(cycle.harvest_units),str(cycle.output_name)]
		elif not early.is_empty():
			details.text+="\nEmergency cut now: %d %s at %d%% growth; lower yield is irreversible."%[int(early.units),str(cycle.output_name),int(early.ripeness_percent)]
			if int(early.straw)>0:details.text+=" Plus %d straw."%int(early.straw)
		elif early_button.visible and early_button.disabled:details.text+="\nEmergency cut: "+str(field.get("early_reason",""))
		if cycle.has("fertile_tiles"):details.text+="\nSurveyed sowing · %d fertile tiles; base yield %d before weather."%[int(cycle.fertile_tiles),int(cycle.base_harvest_units)]
		details.text+="\n%s · %s"%[str(cycle.name),str(cycle.status).replace("_"," ").capitalize()]
		details.text+="\nSowing %d%% · growth %d%% · harvest %d%%"%[floori(100.0*float(cycle.sow_progress)),floori(100.0*float(cycle.growth_progress)),floori(100.0*float(cycle.harvest_progress))]
		if int(cycle.get("sown_day",-1))>=0:details.text+="\nSown on game day %d"%int(cycle.sown_day)
		if int(cycle.get("mature_day",-1))>=0:details.text+=" · mature day %d"%int(cycle.mature_day)
		if cycle.has("harvest_start_day"):details.text+="\nHarvest window: days %d–%d"%[int(cycle.harvest_start_day),int(cycle.harvest_end_day)]
		if int(cycle.get("weather_damage_bp",0))>0:details.text+="\nWeather loss: %.1f%% · expected %d of %d units"%[float(cycle.weather_damage_bp)/100.0,int(cycle.harvest_units),int(cycle.get("harvestable_base_units",cycle.base_harvest_units))]
		if cycle.has("weather_watch"):
			var risk:Dictionary=cycle.weather_watch
			details.text+="\n3-day warning · %s · %.1f%% of base yield at risk from day %d."%[risk.risk,float(risk.loss_bp)/100.0,risk.first_day]
		if cycle.has("seed_stock"):details.text+="\nPlanted with dedicated selected stock."
		if cycle.has("manure"):details.text+="\nFertilized · up to %d %s before weather losses"%[cycle.base_harvest_units,cycle.output_name]
		if cycle.has("straw_harvest_units"):details.text+="\nExpected straw: %d of %d game units (weather-adjusted). Both outputs must fit stock capacity."%[int(cycle.straw_harvest_units),int(cycle.get("straw_harvestable_base_units",cycle.straw_base_units))]
		if cycle.has("forecast"):
			var plan:Dictionary=cycle.forecast
			if plan.awaiting_stock:
				details.text+="\nHarvest cut. Check stock space before the crop expires."
			elif plan.too_late:
				details.text+="\nToo late to finish before spoilage, even at full staffing."
			else:
				details.text+="\n%d days left · %d worker-days needed · plan for %d workers daily in clear weather."%[plan.days_left,plan.worker_days,plan.daily_crew]
				if cycle.status=="ready":details.text+="\nOrder harvest now to start tomorrow."
				else:details.text+="\nCrews harvest the earliest deadlines first."
	else:
		var last:Dictionary=field.get("last_cycle",{})
		if not last.is_empty():
			details.text+="\nPrevious %s: %s"%[str(last.name),str(last.status).capitalize()]
			if last.status=="harvested":details.text+=" • %d %s credited on day %d"%[int(last.harvest_units),str(last.output_name),int(last.harvest_day)]
			if last.status=="harvested" and last.has("straw_harvest_units"):details.text+=" + %d straw credited"%int(last.straw_harvest_units)
		else:details.text+="\nNo crop cycle."
	harvest_button.disabled=not panel_ready or not bool(field.get("harvest_ready",false));harvest_button.tooltip_text=str(field.get("harvest_reason",""))
	if harvest_button.disabled and not cycle.is_empty() and not str(field.get("harvest_reason","")).is_empty():details.text+="\nHarvest: "+str(field.harvest_reason)
	crops=field.get("crops",[])
	if crops.is_empty():crop_choices.add_item("No supported crop");crop_choices.disabled=true;_select_crop(-1);return
	crop_choices.disabled=false
	var selection:=0
	for i in crops.size():
		var crop:Dictionary=crops[i]
		crop_choices.add_item(str(crop.name))
		if crop.id==selected_crop:selection=i
	crop_choices.select(selection);_select_crop(selection)
func _show_dose(index:int)->void:
	if crop_choices.selected<0 or crop_choices.selected>=crops.size():return
	var crop:Dictionary=crops[crop_choices.selected]
	sow_button.text="Order sowing • %d units"%int(crop.seed_units) if index<=0 else ("Sow with compost · up to %d units" if index<fertilizer.item_count and fertilizer.get_item_metadata(index)=="sugarcane_residue_compost" else "Sow with manure · up to %d units")%(int(crop.harvest_units)+floori(int(crop.harvest_units)*0.2))

func _select_crop(index:int)->void:
	fertilizer.clear();fertilizer.hide();survey_sow_button.hide();survey_sow_button.disabled=true;selected_sow_button.hide();selected_sow_button.disabled=true
	_planting_meter.box.hide()
	if index<0 or index>=crops.size():
		selected_crop="";sow_button.disabled=true;auto_sow_button.disabled=true;seed_reserve.editable=false;rotation_picker.disabled=true;crop_details.text="";return
	var crop:Dictionary=crops[index];selected_crop=str(crop.id)
	crop_details.text="%d owned %s units committed • %d suitable growth days\nSow: %s · Harvest: %s\nExpected raw harvest: %d %s"%[int(crop.seed_units),str(crop.get("input_name","planting stock")),int(crop.growth_days),str(crop.sow_seasons),str(crop.harvest_seasons),int(crop.harvest_units),str(crop.output_name)]
	crop_details.text+="\nOwned planting stock: %d; missing: %d"%[int(crop.get("seed_stock",0)),maxi(0,int(crop.seed_units)-int(crop.get("seed_stock",0)))]
	var owned:=int(crop.get("seed_stock",0));var required:=int(crop.seed_units)
	DeskStyle.set_fraction(_planting_meter,"Owned planting stock · %d available / %d required"%[owned,required],owned,required,required>0)
	if int(crop.get("seed_saving_pct",0))>0:crop_details.text+="\nResearched seed method: up to %d%% saving; %d units saved on this field."%[int(crop.seed_saving_pct),int(crop.seed_saved_units)]
	if crop.has("straw_base_units"):crop_details.text+="\nPotential wheat straw: %d game units; actual harvest depends on weather, work and stock space."%int(crop.straw_base_units)
	var reason:=str(crop.get("reason",""))
	if not reason.is_empty():crop_details.text+="\n"+DeskStyle.readable_log(reason)
	sow_button.text="Order sowing • %d units"%int(crop.seed_units)
	sow_button.disabled=not panel_ready or not bool(crop.get("sow_ready",false))
	if int(crop.get("selected_seed_stock",0))>0:
		selected_sow_button.show()
		selected_sow_button.text="Sow selected stock • %d units"%int(crop.seed_units)
		selected_sow_button.disabled=not panel_ready or not bool(crop.get("selected_sow_ready",false))
		selected_sow_button.tooltip_text=str(crop.get("selected_seed_reason",""))
		crop_details.text+="\nDedicated selected planting stock: %d owned; same seed cost and harvest."%int(crop.selected_seed_stock)
	var field:Dictionary=fields[field_choices.selected] if field_choices.selected>=0 and field_choices.selected<fields.size() else {}
	var soil:Dictionary=field.get("survey",{})
	if int(soil.get("fertile_tiles",0))>0:
		var extra:=int(soil.fertile_tiles)*int(crop.harvest_units)/int(field.area)
		crop_details.text+="\nSurveyed sowing: up to %d %s (+%d; normal seed cost, before manure). Weather, work and space still apply."%[int(crop.harvest_units)+extra,str(crop.output_name),extra]
		survey_sow_button.show();survey_sow_button.disabled=sow_button.disabled
	if field.get("kind","")=="general" and (not sow_button.disabled or not selected_sow_button.disabled) and int(crop.harvest_units)>=5:
		fertilizer.add_item("Manual sowing · no fertilizer")
		for option in field.get("fertilizers",[]):
			fertilizer.add_item("%d × %s (+20%%)"%[option.units,option.name])
			fertilizer.set_item_metadata(fertilizer.item_count-1,option.id)
		fertilizer.show()
		if fertilizer.item_count==1:crop_details.text+="\nOptional boost needs one manure or compost type, 1 unit per 10 tiles rounded up."
	auto_sow_button.disabled=not panel_ready or not bool(field.get("auto_sow_can_enable",false)) or not bool(crop.get("auto_sow_allowed",false))
	seed_reserve.editable=not auto_sow_button.disabled
	rotation_picker.clear();rotation_picker.add_item("No rotation");rotation_picker.set_item_metadata(0,"")
	var selected:=0
	for candidate in crops:
		if candidate.id==selected_crop or not bool(candidate.get("auto_sow_allowed",false)):continue
		rotation_picker.add_item(str(candidate.name));rotation_picker.set_item_metadata(rotation_picker.item_count-1,str(candidate.id))
		if candidate.id==_rotation_choice:selected=rotation_picker.item_count-1
	rotation_picker.select(selected)
	_rotation_choice=str(rotation_picker.get_selected_metadata())
	rotation_picker.disabled=auto_sow_button.disabled or rotation_picker.item_count<=1

func _save_auto_sow()->void:
	if auto_sow_button.disabled:return
	var cmd:Dictionary={"api":1,"action":"farm_auto_sow","instance_id":selected_field,"enabled":true,"crop_id":selected_crop,"retain_units":int(seed_reserve.value)}
	if not _rotation_choice.is_empty():cmd["alternate_crop_id"]=_rotation_choice
	_act(cmd)

func _act(cmd:Dictionary)->void:
	if not panel_ready or not dispatch.is_valid() or selected_field.is_empty():return
	if cmd.action=="farm_sow" and ((selected_sow_button.disabled if cmd.has("seed_stock") else sow_button.disabled) or selected_crop.is_empty() or (cmd.get("soil_survey",false) and survey_sow_button.disabled)):return
	if cmd.action=="farm_survey" and soil_button.disabled:return
	if cmd.action=="farm_sow" and fertilizer.visible and fertilizer.selected>0:
		cmd["manure"]=fertilizer.get_item_metadata(fertilizer.selected)
	if cmd.action=="farm_harvest" and harvest_button.disabled:return
	if cmd.action=="farm_harvest_early" and early_button.disabled:return
	if cmd.action=="farm_auto_harvest" and auto_harvest_button.disabled:return
	if cmd.action=="farm_auto_sow" and (auto_sow_button.disabled if bool(cmd.enabled) else stop_auto_sow_button.disabled):return
	var result:Variant=dispatch.call(cmd)
	result_label.text=DeskStyle.readable_log(str(result.get("reason","Field action returned no result"))) if result is Dictionary else "Field action unavailable"
	result_label.add_theme_color_override("font_color",UITheme.CITY_GOOD if result is Dictionary and result.get("ok",false) else UITheme.CITY_WARN)
	refresh()
