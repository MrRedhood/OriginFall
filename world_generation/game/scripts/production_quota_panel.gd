extends VBoxContainer
const ReserveResearch=preload("res://game/scripts/city_inventory_reserve_research.gd")
const Aromatic=preload("res://game/scripts/city_aromatic_process.gd")
## Presentation-only edit of a manually selected station/recipe/stock target.
const UITheme=preload("res://game/ui/workbench_theme.gd")
var output:OptionButton
var target:SpinBox
var retain_input:OptionButton
var retain_units:SpinBox
var secondary_input:OptionButton
var secondary_units:SpinBox
var _secondary_unlocked:=false
var set_button:Button
var pause_button:Button
var stop_button:Button
var caption:Label
var _station:=""
var _recipe:=""
var _workers:=1
var _rule:Dictionary={}
var _send:Callable
var _key:Array=[]
var _shared:Dictionary={}

func configure(submit:Callable)->void:
	_send=submit
	add_theme_constant_override("separation",4)
	var title:=Label.new();title.text="Repeat to shared stock target";title.add_theme_color_override("font_color",UITheme.INK);add_child(title)
	caption=Label.new();caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.add_theme_color_override("font_color",UITheme.MUTED);add_child(caption)
	output=OptionButton.new();output.name="QuotaOutput";output.custom_minimum_size.y=42;output.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(output);output.item_selected.connect(_select_output)
	target=SpinBox.new();target.name="QuotaTarget";target.min_value=1;target.max_value=1000000000;target.step=1;target.value=10;target.custom_minimum_size.y=42;target.size_flags_horizontal=Control.SIZE_EXPAND_FILL;target.prefix="Target ";add_child(target)
	retain_input=OptionButton.new();retain_input.name="QuotaReserveInput";retain_input.custom_minimum_size.y=48;retain_input.size_flags_horizontal=Control.SIZE_EXPAND_FILL;retain_input.clip_text=true;retain_input.fit_to_longest_item=false;add_child(retain_input)
	retain_units=SpinBox.new();retain_units.name="QuotaReserveUnits";retain_units.min_value=1;retain_units.max_value=1000000000;retain_units.step=1;retain_units.value=1;retain_units.custom_minimum_size.y=48;retain_units.size_flags_horizontal=Control.SIZE_EXPAND_FILL;retain_units.prefix="Keep ";add_child(retain_units)
	secondary_input=OptionButton.new();secondary_input.name="QuotaSecondaryReserveInput";secondary_input.custom_minimum_size.y=48;secondary_input.size_flags_horizontal=Control.SIZE_EXPAND_FILL;secondary_input.clip_text=true;secondary_input.fit_to_longest_item=false;add_child(secondary_input);secondary_input.hide()
	secondary_units=SpinBox.new();secondary_units.name="QuotaSecondaryReserveUnits";secondary_units.min_value=1;secondary_units.max_value=1000000000;secondary_units.step=1;secondary_units.value=1;secondary_units.custom_minimum_size.y=48;secondary_units.size_flags_horizontal=Control.SIZE_EXPAND_FILL;secondary_units.prefix="Also keep ";add_child(secondary_units);secondary_units.hide()
	retain_input.item_selected.connect(func(_i):_sync_reserves())
	secondary_input.item_selected.connect(func(_i):_sync_reserves())
	set_button=_button("Save repeat target","QuotaSet",_save_rule)
	pause_button=_button("Pause new batches","QuotaPause",_pause)
	stop_button=_button("Stop repeat; keep current job","QuotaStop",_stop)
	hide()
func _button(label:String,node_name:String,action:Callable)->Button:
	var b:=Button.new();b.name=node_name;b.text=label;b.custom_minimum_size.y=44;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.pressed.connect(action);add_child(b);return b

func update_selection(context:Dictionary,station:String,recipe:Dictionary,stock,station_ok:bool,workers:int)->void:
	visible=bool(context.get("quota_enabled",false)) and not station.is_empty()
	if not visible:return
	_station=station;_recipe=str(recipe.get("id",""));_workers=workers
	var rules:Dictionary=context.get("quota_rules",{})
	_rule=rules.get(station,{})
	_shared={}
	for id in rules:
		var rule:Dictionary=rules[id]
		if id!=station:_shared[str(rule.output)]=int(rule.target)
	var choice:Array=recipe.get("outputs",{}).keys();choice.sort()
	var bill:Dictionary=Aromatic.ingredients(recipe) if recipe.has("inputs") else {}
	var dual_allowed:=ReserveResearch.allowed(context.get("techs",[]),str(context.get("era","")),stock.catalog) and bill.size()>=2
	_secondary_unlocked=dual_allowed
	var key:Array=[station,_recipe,_rule,_shared,dual_allowed]
	if key!=_key:
		_key=key.duplicate(true);output.clear()
		for id in choice:
			output.add_item(str(stock.resource(id).get("name",id)));output.set_item_metadata(output.item_count-1,id)
			if _rule.get("output")==id:output.select(output.item_count-1)
		retain_input.clear();retain_input.add_item("No input reserve");retain_input.set_item_metadata(0,"");retain_input.select(0)
		var inputs:Array=bill.keys();inputs.sort()
		for id in inputs:
			retain_input.add_item("Keep "+str(stock.resource(id).get("name",id)))
			retain_input.set_item_metadata(retain_input.item_count-1,id)
			if _rule.get("retain_input")==id:retain_input.select(retain_input.item_count-1)
		retain_units.value=int(_rule.get("retain_units",1))
		secondary_input.clear();secondary_input.add_item("No second reserve");secondary_input.set_item_metadata(0,"");secondary_input.select(0)
		if dual_allowed:
			for id in inputs:
				secondary_input.add_item("Also keep "+str(stock.resource(id).get("name",id)))
				secondary_input.set_item_metadata(secondary_input.item_count-1,id)
				if _rule.get("secondary_input")==id:secondary_input.select(secondary_input.item_count-1)
		secondary_units.value=int(_rule.get("secondary_units",1))
		if not _rule.is_empty():target.value=int(_rule.target)
		else:_select_output(output.selected)
	var boundary:bool=context.get("quota_boundary",false)
	var same:bool=_rule.is_empty() or _rule.recipe==_recipe
	var permitted:bool=station_ok and not recipe.is_empty() and stock.catalog.era_allows(str(context.get("era","")),str(recipe.get("era",""))) and recipe.get("tech") in context.get("techs",[])
	set_button.disabled=not boundary or not same or not permitted or choice.is_empty()
	output.disabled=not boundary or not same or not _rule.is_empty()
	target.editable=boundary and same
	retain_input.disabled=not boundary or not same or not permitted
	_sync_reserves()
	pause_button.disabled=not boundary or _rule.is_empty()
	stop_button.disabled=not boundary or _rule.is_empty()
	pause_button.text="Resume new batches" if not _rule.is_empty() and not _rule.enabled else "Pause new batches"
	var text:="One normal batch per available station each game day. Multiple stations producing the same stock share one settlement target. Uses owned inputs and selected crew. Optional input reserve applies to this station only."
	if dual_allowed:text+=" Research allows a second distinct ingredient reserve."
	elif bill.size()>=2:text+=" Research Inventory Reserve Planning for a second ingredient reserve."
	if not _rule.is_empty():
		var current:int=stock.available(_rule.output)
		var resource:=str(stock.resource(_rule.output).get("name",_rule.output))
		text="Shared target: %s %d/%d owned • this station %s.\nEditing the target updates every station making this stock. Pause/stop affects this station only; cancel the actual job separately."%[resource,current,int(_rule.target),"enabled" if _rule.enabled else "paused"]
		if _rule.has("retain_input"):
			var input_name:=str(stock.resource(_rule.retain_input).get("name",_rule.retain_input))
			text+="\nKeep %d %s available (now %d) before starting another batch."%[int(_rule.retain_units),input_name,int(stock.available(_rule.retain_input))]
		if _rule.has("secondary_input"):
			var second_name:=str(stock.resource(_rule.secondary_input).get("name",_rule.secondary_input))
			text+="\nAlso keep %d %s available (now %d)."%[int(_rule.secondary_units),second_name,int(stock.available(_rule.secondary_input))]
		if dual_allowed and not _rule.has("secondary_input"):text+="\nAdd a second distinct ingredient reserve below."
		if not same:text+="\nSelect the rule's recipe or stop it before changing."
	caption.text=text
func _sync_reserves()->void:
	var primary:=str(retain_input.get_selected_metadata())
	retain_units.editable=not retain_input.disabled and not primary.is_empty()
	secondary_input.visible=_secondary_unlocked;secondary_units.visible=_secondary_unlocked
	secondary_input.disabled=retain_input.disabled or primary.is_empty() or not _secondary_unlocked
	var secondary:=str(secondary_input.get_selected_metadata())
	if primary.is_empty() or primary==secondary:
		secondary_input.select(0);secondary=""
	secondary_units.editable=not secondary_input.disabled and not secondary.is_empty()

func _select_output(index:int)->void:
	if not _rule.is_empty() or index<0 or index>=output.item_count:return
	var id:=str(output.get_item_metadata(index))
	target.value=int(_shared.get(id,10))
func _save_rule()->void:
	if set_button.disabled or output.selected<0 or not _send.is_valid():return
	var command:Dictionary={"action":"quota_set","station":_station,"recipe":_recipe,"output":str(output.get_selected_metadata()),"target":int(target.value),"workers":_workers}
	var input:=str(retain_input.get_selected_metadata())
	if not input.is_empty():
		command["retain_input"]=input;command["retain_units"]=int(retain_units.value)
	if _secondary_unlocked and not input.is_empty():
		var second:=str(secondary_input.get_selected_metadata())
		if not second.is_empty() and second!=input:
			command["secondary_input"]=second;command["secondary_units"]=int(secondary_units.value)
	_send.call(command)
func _pause()->void:
	if not pause_button.disabled and _send.is_valid():_send.call({"action":"quota_pause" if _rule.enabled else "quota_resume","station":_station})
func _stop()->void:
	if not stop_button.disabled and _send.is_valid():_send.call({"action":"quota_stop","station":_station})
