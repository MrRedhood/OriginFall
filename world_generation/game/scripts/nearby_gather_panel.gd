class_name OriginFallNearbyGatherPanel
extends PanelContainer
const UITheme=preload("res://game/ui/workbench_theme.gd")
## Pure UI for bounded manual source discovery. Discovery itself is read-only.
var rows:Array=[]
var shown:Array=[]
var search:LineEdit
var resource_filter:OptionButton
var _pending:bool=false
var _requested_resource:=""
var list:ItemList
var detail:RichTextLabel
var collect:Button
var refresh:Button
var message:Label
var selected_id:=""
var catalog
signal collect_requested(id:String)
signal refresh_requested
func _ready()->void:
	add_theme_stylebox_override("panel",UITheme.panel_box(12,10))
	var box:=VBoxContainer.new();add_child(box)
	var h:=HBoxContainer.new();box.add_child(h)
	var title:=Label.new();title.text="Gather nearby";title.add_theme_font_size_override("font_size",20);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;h.add_child(title)
	var close:=Button.new();close.text="Close";close.custom_minimum_size=Vector2(60,42);h.add_child(close);close.pressed.connect(hide)
	message=Label.new();message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;box.add_child(message)
	search=LineEdit.new();search.placeholder_text="Find a material or source";search.custom_minimum_size=Vector2(0,40);box.add_child(search);search.text_changed.connect(func(_text):_filter())
	resource_filter=OptionButton.new();resource_filter.custom_minimum_size=Vector2(0,40);resource_filter.clip_text=true;box.add_child(resource_filter);resource_filter.item_selected.connect(func(_i):_filter())
	list=ItemList.new();list.size_flags_vertical=Control.SIZE_EXPAND_FILL;list.custom_minimum_size=Vector2(0,130);box.add_child(list);list.item_selected.connect(_select)
	detail=RichTextLabel.new();detail.bbcode_enabled=false;detail.scroll_active=true;detail.size_flags_vertical=Control.SIZE_EXPAND_FILL;box.add_child(detail)
	var buttons:=HBoxContainer.new();box.add_child(buttons)
	collect=Button.new();collect.text="Collect up to 10 units";collect.custom_minimum_size=Vector2(0,44);collect.size_flags_horizontal=Control.SIZE_EXPAND_FILL;buttons.add_child(collect);collect.disabled=true
	collect.pressed.connect(func():
		if not _pending and not selected_id.is_empty():
			_pending=true;collect.disabled=true;refresh.disabled=true
			message.text="Collection requested. Waiting for the authoritative game-day boundary."
			collect_requested.emit(selected_id))
	refresh=Button.new();refresh.text="Refresh";refresh.custom_minimum_size=Vector2(78,44);buttons.add_child(refresh);refresh.pressed.connect(func():
		if not _pending:refresh_requested.emit())
	hide()

func request_resource(id:String)->void:
	_requested_resource=id
	if search!=null:search.text=""

func show_sources(values:Array,data)->void:
	catalog=data;rows=values.duplicate(true);_pending=false;refresh.disabled=false
	var last_filter:String=_requested_resource
	if last_filter.is_empty() and resource_filter.selected>=0:last_filter=str(resource_filter.get_selected_metadata())
	resource_filter.clear();resource_filter.add_item("All nearby materials");resource_filter.set_item_metadata(0,"")
	var names:Dictionary={}
	for row in rows:names[row.resource_id]=row.resource_name
	if not last_filter.is_empty() and not names.has(last_filter) and catalog.has_resource(last_filter):names[last_filter]=catalog.resource_name(last_filter)
	var ids:=names.keys();ids.sort_custom(func(a,b):return names[a]<names[b] if names[a]!=names[b] else a<b)
	var index:=0
	for id in ids:
		resource_filter.add_item(str(names[id]));resource_filter.set_item_metadata(resource_filter.item_count-1,id)
		if id==last_filter:index=resource_filter.item_count-1
	resource_filter.select(index);_requested_resource=""
	_filter();show()

func _filter()->void:
	if list==null:return
	shown.clear();list.clear();selected_id="";collect.disabled=true;detail.text="Select a verified reachable source."
	var exact:String=str(resource_filter.get_selected_metadata()) if resource_filter.selected>=0 else ""
	var needle:=search.text.strip_edges().to_lower()
	for row in rows:
		if not exact.is_empty() and row.resource_id!=exact:continue
		if not needle.is_empty() and not (str(row.resource_name)+" "+str(row.resource_id)+" "+str(row.evidence)).to_lower().contains(needle):continue
		shown.append(row)
		list.add_item("%s • %d units • %.0f m"%[row.resource_name,int(row.available),float(row.distance_m)])
	message.text="%d of %d accessible finite sources within 160 m. Choose one to collect manually."%[shown.size(),rows.size()] if not shown.is_empty() else "No matching reachable finite source. Try another material, inspect living plants, or move to suitable terrain."
	if _pending:message.text="Collection requested. Waiting for the authoritative game-day boundary."

func _select(i:int)->void:
	if i<0 or i>=shown.size():return
	var r:Dictionary=shown[i];selected_id=r.id
	var meta:Dictionary=catalog.resource(r.resource_id)
	detail.text="%s\n\n%s\n\nUses: %s\n\nAccessible stock: %d / %d game units\nSource: %s\nDistance: %.0f m\n\n%s"%[r.resource_name,meta.get("source",""),meta.get("uses",""),int(r.stock),int(r.capacity),r.evidence,float(r.distance_m),"Raw water is not potable by default." if r.kind=="water" else ("Beneath all three reed products is one shared finite aboveground pool. Collecting one reduces the other choices." if r.kind=="reed_fiber" else ("Mature bamboo only. One game stock unit may recover every 60 in-game days during healthy growth; no instant refill." if r.kind=="plant_cutting" else "Regeneration only follows the actual simulated site rules."))]
	collect.disabled=_pending
