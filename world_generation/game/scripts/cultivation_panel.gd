class_name OriginFallCultivationPanel
extends PanelContainer
## Copy-only horticulture UI. The preview dispatcher supplies actual viewpoint
## and synchronized calendar; the panel cannot specify seed count or coordinates.
const UITheme=preload("res://game/ui/workbench_theme.gd")
var provider:Callable
var dispatch:Callable
var choices:OptionButton
var details:Label
var status:Label
var plant_button:Button
var harvest_button:Button
var current_rows:Array=[]
var selected:=""
var boundary_ready:=false

func bind(view_provider:Callable,command_dispatch:Callable)->void:
	provider=view_provider;dispatch=command_dispatch
	if plant_button==null:_build_ui()
	refresh()

func _build_ui()->void:
	add_theme_stylebox_override("panel",UITheme.panel_box(12,10))
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var col:=VBoxContainer.new()
	col.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation",8)
	scroll.add_child(col)
	var heading:=Label.new()
	heading.text="Cultivation • Hazel orchard trial"
	heading.add_theme_font_size_override("font_size",18)
	heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	col.add_child(heading)
	var overview:=Label.new()
	overview.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	overview.text="Gather an actual raw hazelnut from wild hazel in suitable woodland. Plant at the current camera centre on clear, suitable ground. The first crop takes 730 in-game days and yields 18 stock units. Collect within the following 365 in-game days. One harvest only in this local trial."
	col.add_child(overview)
	plant_button=Button.new()
	plant_button.custom_minimum_size=Vector2(0,44)
	plant_button.text="Plant one owned hazelnut here"
	plant_button.pressed.connect(func():_act({"api":1,"action":"plant_hazel"}))
	col.add_child(plant_button)
	choices=OptionButton.new()
	choices.custom_minimum_size=Vector2(0,44)
	choices.item_selected.connect(_select)
	col.add_child(choices)
	details=Label.new()
	details.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	col.add_child(details)
	harvest_button=Button.new()
	harvest_button.custom_minimum_size=Vector2(0,44)
	harvest_button.text="Collect selected mature plot"
	harvest_button.pressed.connect(func():_act({"api":1,"action":"harvest_hazel","id":selected}))
	col.add_child(harvest_button)
	var update:=Button.new()
	update.custom_minimum_size=Vector2(0,44)
	update.text="Refresh plots near current location"
	update.pressed.connect(refresh)
	col.add_child(update)
	var close:=Button.new()
	close.custom_minimum_size=Vector2(0,44)
	close.text="Close"
	close.pressed.connect(hide)
	col.add_child(close)
	status=Label.new()
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	col.add_child(status)

func refresh()->void:
	if plant_button==null:return
	var v:Dictionary=provider.call() if provider.is_valid() else {}
	boundary_ready=bool(v.get("ready",false))
	plant_button.disabled=not boundary_ready or int(v.get("available",0))<1 or int(v.get("history_count",0))>=int(v.get("max_history",0))
	plant_button.text="Plant owned hazelnut here • %d available"%int(v.get("available",0))
	current_rows=v.get("plots",[])
	choices.clear()
	var index:=-1
	for i in current_rows.size():
		var row:Dictionary=current_rows[i]
		choices.add_item("%s • %s • %.0fm"%[row.id,row.state,row.distance_m])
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
		harvest_button.disabled=true
		details.text+="\nWaiting for the game calendar."
	if int(v.get("flora_revision",-1))==0 and int(v.get("available",0))<1:details.text+="\nThis legacy flora world has no natural hazel distribution; use a newly seeded world."

func _select(index:int)->void:
	if index<0 or index>=current_rows.size():
		selected="";details.text="No nearby cultivation plot.";harvest_button.disabled=true;return
	var row:Dictionary=current_rows[index]
	selected=row.id
	details.text="Planted day %d • First crop day %d\nLast harvest day %d\n%s"%[row.planted_day,row.mature_day,int(row.window_end)-1,"%d days remaining"%int(row.days_remaining) if row.state=="growing" else str(row.state).capitalize()]
	harvest_button.disabled=not boundary_ready or row.state!="ready"

func _act(command:Dictionary)->void:
	var result:Dictionary=dispatch.call(command) if dispatch.is_valid() else {"ok":false,"reason":"No current world"}
	status.text=str(result.get("reason","Unknown response"))
	if result.get("ok",false) and result.has("units"):status.text+=" (%d units)"%int(result.units)
	refresh()
