extends VBoxContainer
## Presentation-only edit of a manually selected station/recipe/stock target.
const UITheme=preload("res://game/ui/workbench_theme.gd")
var output:OptionButton
var target:SpinBox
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

func configure(submit:Callable)->void:
	_send=submit
	add_theme_constant_override("separation",4)
	var title:=Label.new();title.text="Repeat to stock target";title.add_theme_color_override("font_color",UITheme.INK);add_child(title)
	caption=Label.new();caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;caption.add_theme_color_override("font_color",UITheme.MUTED);add_child(caption)
	output=OptionButton.new();output.name="QuotaOutput";output.custom_minimum_size.y=42;output.size_flags_horizontal=Control.SIZE_EXPAND_FILL;add_child(output)
	target=SpinBox.new();target.name="QuotaTarget";target.min_value=1;target.max_value=1000000000;target.step=1;target.value=10;target.custom_minimum_size.y=42;target.size_flags_horizontal=Control.SIZE_EXPAND_FILL;target.prefix="Target ";add_child(target)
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
	_rule=context.get("quota_rules",{}).get(station,{})
	var choice:Array=recipe.get("outputs",{}).keys();choice.sort()
	var key:Array=[station,_recipe,_rule]
	if key!=_key:
		_key=key.duplicate(true);output.clear()
		for id in choice:
			output.add_item(str(stock.resource(id).get("name",id)));output.set_item_metadata(output.item_count-1,id)
			if _rule.get("output")==id:output.select(output.item_count-1)
		if not _rule.is_empty():target.value=int(_rule.target)
		else:target.value=10
	var boundary:bool=context.get("quota_boundary",false)
	var same:bool=_rule.is_empty() or _rule.recipe==_recipe
	var permitted:bool=station_ok and not recipe.is_empty() and stock.catalog.era_allows(str(context.get("era","")),str(recipe.get("era",""))) and recipe.get("tech") in context.get("techs",[])
	set_button.disabled=not boundary or not same or not permitted or choice.is_empty()
	output.disabled=not boundary or not same
	target.editable=boundary and same
	pause_button.disabled=not boundary or _rule.is_empty()
	stop_button.disabled=not boundary or _rule.is_empty()
	pause_button.text="Resume new batches" if not _rule.is_empty() and not _rule.enabled else "Pause new batches"
	var text:="One normal batch per available game day. Uses owned inputs and the selected manual crew; no forced citizens or automatic resource grants."
	if not _rule.is_empty():
		var current:int=stock.available(_rule.output)
		var resource:=str(stock.resource(_rule.output).get("name",_rule.output))
		text="Active rule: %s %d/%d owned • %s.\nPause/stop stops new batches only. Cancel the actual job separately."%[resource,current,int(_rule.target),"enabled" if _rule.enabled else "paused"]
		if not same:text+="\nSelect the rule's recipe or stop it before changing."
	caption.text=text
func _save_rule()->void:
	if not set_button.disabled and output.selected>=0 and _send.is_valid():_send.call({"action":"quota_set","station":_station,"recipe":_recipe,"output":str(output.get_selected_metadata()),"target":int(target.value),"workers":_workers})
func _pause()->void:
	if not pause_button.disabled and _send.is_valid():_send.call({"action":"quota_pause" if _rule.enabled else "quota_resume","station":_station})
func _stop()->void:
	if not stop_button.disabled and _send.is_valid():_send.call({"action":"quota_stop","station":_station})
