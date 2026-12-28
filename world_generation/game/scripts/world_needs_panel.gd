extends VBoxContainer
## Read-only needs panel, supplied with a bounded copied authoritative view.
const UITheme=preload("res://game/ui/workbench_theme.gd")
const MAX_ROWS:=16
var _summary:Label
var _scroll:ScrollContainer
var _list:VBoxContainer
var _view:Dictionary={}
var _navigate:Callable
var _touch:=48.0
var _font:=16
var rows:Array[Button]=[]
var _labels:Array[Label]=[]
func configure(navigate:Callable)->void:
	_navigate=navigate
	add_theme_constant_override("separation",8)
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	_summary=Label.new();_summary.name="WorldNeedsSummary";_summary.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_summary.add_theme_color_override("font_color",UITheme.MUTED);add_child(_summary)
	_scroll=ScrollContainer.new();_scroll.name="WorldNeedsScroll";_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;_scroll.custom_minimum_size.y=60;add_child(_scroll)
	_list=VBoxContainer.new();_list.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_list.add_theme_constant_override("separation",6);_scroll.add_child(_list)
	_summary.text="Workshop preparing…"
func set_touch_style(touch:float,font:int)->void:
	_touch=touch;_font=font
	if _summary==null:return
	_summary.add_theme_font_size_override("font_size",font)
	for label in _labels:label.add_theme_font_size_override("font_size",font)
	for b in rows:
		b.custom_minimum_size.y=_touch
		b.add_theme_font_size_override("font_size",font)
func _clear_rows()->void:
	for child in _list.get_children():_list.remove_child(child);child.queue_free()
	rows.clear();_labels.clear()
func _small_label(text_value:String,color:Color)->Label:
	var label:=Label.new();label.text=text_value;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.add_theme_color_override("font_color",color);label.add_theme_font_size_override("font_size",_font);_labels.append(label);return label
func update_view(view:Dictionary)->void:
	if view==_view:return
	_view=view.duplicate(true);_clear_rows()
	if not view.get("ok",false):
		_summary.text=str(view.get("reason","Workshop preparing…"))
		return
	_summary.text="Day %d  •  %d requiring attention\nProjects %d · Craft %d · Repairs %d"%[view.day,view.attention,view.projects,view.production,view.repair_needs]
	if int(view.get("cache_count",0))>0:_summary.text+="\nLocal caches %d · %d stored · %d full"%[view.cache_count,view.cache_used,view.cache_full]
	var quotas:Array=view.get("quotas",[])
	if not quotas.is_empty():
		_summary.text+="
Repeat stock targets %d"%quotas.size()
		for rule in quotas.slice(0,8):
			var card:=PanelContainer.new();card.add_theme_stylebox_override("panel",UITheme.box(Color("#203736"),Color("#41645b"),8,8,6));_list.add_child(card)
			var col:=VBoxContainer.new();card.add_child(col)
			col.add_child(_small_label("%s  %d/%d owned"%[rule.resource,rule.owned,rule.target],UITheme.INK))
			col.add_child(_small_label(str(rule.reason)+(" • %d pending, not owned"%rule.incoming if int(rule.incoming)>0 else ""),UITheme.MUTED))
			var detail:=Button.new();detail.name="WorldQuota_"+str(rule.station);detail.text="Review repeat target";detail.custom_minimum_size.y=_touch;detail.add_theme_font_size_override("font_size",_font);col.add_child(detail);rows.append(detail)
			detail.pressed.connect(_open.bind(str(view.owner_key),"quota",str(rule.station)))
	if int(view.matches)==0 and quotas.is_empty():
		_list.add_child(_small_label("No active construction, repair needs or production jobs. Start in Build & craft when ready.",UITheme.MUTED));return
	if int(view.matches)>view.rows.size():
		_list.add_child(_small_label("Showing %d of %d entries, attention first."%[view.rows.size(),view.matches],UITheme.MUTED))
	_summary.tooltip_text="Missing amounts apply to the current stage of each project; shared available stock is not duplicated or promised."
	for row in view.rows.slice(0,MAX_ROWS):
		var card:=PanelContainer.new();card.add_theme_stylebox_override("panel",UITheme.box(Color("#203736"),Color("#41645b"),8,8,6));_list.add_child(card)
		var col:=VBoxContainer.new();col.add_theme_constant_override("separation",3);card.add_child(col)
		col.add_child(_small_label(str(row.name),UITheme.INK))
		var title:=str(row.title)+" • "+str(row.stage)
		col.add_child(_small_label(title,UITheme.WARNING if int(row.priority)<3 else UITheme.MUTED))
		if not row.missing.is_empty():
			var names:PackedStringArray=[]
			for entry in row.missing:names.append("%s %d"%[entry.name,entry.units])
			if int(row.more_missing)>0:names.append("+%d resource types"%row.more_missing)
			var shortage:=_small_label("Stage missing: "+", ".join(names),UITheme.MUTED)
			shortage.tooltip_text=_summary.tooltip_text
			col.add_child(shortage)
		var detail:=Button.new();detail.name="WorldNeeds_"+str(row.id);detail.text="Project details" if row.kind=="project" else ("Open cache" if row.kind=="cache" else "Craft details");detail.custom_minimum_size.y=_touch;detail.add_theme_font_size_override("font_size",_font);col.add_child(detail);rows.append(detail)
		detail.pressed.connect(_open.bind(str(view.owner_key),str(row.kind),str(row.id)))
func _open(owner_key:String,kind:String,id:String)->void:
	if not _navigate.is_valid() or not _navigate.call(owner_key,kind,id):
		_summary.text="Selection changed. Wait for the refreshed workshop and try again."
