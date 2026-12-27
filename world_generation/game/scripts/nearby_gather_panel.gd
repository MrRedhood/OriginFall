class_name OriginFallNearbyGatherPanel
extends PanelContainer
## Pure UI for bounded manual source discovery. Discovery itself is read-only.
var rows:Array=[]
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
	var style:=StyleBoxFlat.new();style.bg_color=Color("#172b2e");style.border_color=Color("#82b5a1");style.set_border_width_all(1);style.set_corner_radius_all(12)
	style.content_margin_left=12;style.content_margin_right=12;style.content_margin_top=10;style.content_margin_bottom=10;add_theme_stylebox_override("panel",style)
	var box:=VBoxContainer.new();add_child(box)
	var h:=HBoxContainer.new();box.add_child(h)
	var title:=Label.new();title.text="Gather nearby";title.add_theme_font_size_override("font_size",20);title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;h.add_child(title)
	var close:=Button.new();close.text="Close";close.custom_minimum_size=Vector2(60,42);h.add_child(close);close.pressed.connect(hide)
	message=Label.new();message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;box.add_child(message)
	list=ItemList.new();list.size_flags_vertical=Control.SIZE_EXPAND_FILL;list.custom_minimum_size=Vector2(0,130);box.add_child(list);list.item_selected.connect(_select)
	detail=RichTextLabel.new();detail.bbcode_enabled=false;detail.scroll_active=true;detail.size_flags_vertical=Control.SIZE_EXPAND_FILL;box.add_child(detail)
	var buttons:=HBoxContainer.new();box.add_child(buttons)
	collect=Button.new();collect.text="Collect up to 10 units";collect.custom_minimum_size=Vector2(0,44);collect.size_flags_horizontal=Control.SIZE_EXPAND_FILL;buttons.add_child(collect);collect.disabled=true
	collect.pressed.connect(func():
		if not selected_id.is_empty():collect_requested.emit(selected_id))
	refresh=Button.new();refresh.text="Refresh";refresh.custom_minimum_size=Vector2(78,44);buttons.add_child(refresh);refresh.pressed.connect(func():refresh_requested.emit())
	hide()

func show_sources(values:Array,data)->void:
	catalog=data;rows=values.duplicate(true);list.clear();selected_id="";collect.disabled=true;detail.text="Select a verified reachable source."
	message.text="%d accessible finite sources near the worksite (within 160 m)."%rows.size() if not rows.is_empty() else "No eligible sources here. Explore suitable terrain or living plants."
	for row in rows:list.add_item("%s • %d units • %.0f m"%[row.resource_name,int(row.available),float(row.distance_m)])
	show()

func _select(i:int)->void:
	if i<0 or i>=rows.size():return
	var r:Dictionary=rows[i];selected_id=r.id
	var meta:Dictionary=catalog.resource(r.resource_id)
	detail.text="%s\n\n%s\n\nUses: %s\n\nAccessible stock: %d / %d game units\nSource: %s\nDistance: %.0f m\n\n%s"%[r.resource_name,meta.get("source",""),meta.get("uses",""),int(r.stock),int(r.capacity),r.evidence,float(r.distance_m),"Raw water is not potable by default." if r.kind=="water" else ("Beneath all three reed products is one shared finite aboveground pool. Collecting one reduces the other choices." if r.kind=="reed_fiber" else "Regeneration only follows the actual simulated site rules.")]
	collect.disabled=false
