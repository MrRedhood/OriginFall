extends VBoxContainer
## Read-only needs panel, supplied with a bounded copied authoritative view.
const UITheme=preload("res://game/ui/workbench_theme.gd")
const MAX_ROWS:=16
var _summary:Label
var _scroll:ScrollContainer
var _list:VBoxContainer
var _view:Dictionary={}
var _navigate:Callable
var _clothing_dispatch:Callable
var _wash_dispatch:Callable
var _ration_dispatch:Callable
var ration_button:Button
var wash_button:Button
var clothing_button:Button
var _touch:=48.0
var _font:=16
var rows:Array[Button]=[]
var _labels:Array[Label]=[]
func configure(navigate:Callable,clothing_dispatch:Callable=Callable(),wash_dispatch:Callable=Callable(),ration_dispatch:Callable=Callable())->void:
	_navigate=navigate;_clothing_dispatch=clothing_dispatch;_wash_dispatch=wash_dispatch;_ration_dispatch=ration_dispatch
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
		b.custom_minimum_size.y=maxf(48.0,_touch) if b in [clothing_button,wash_button,ration_button] else _touch
		b.add_theme_font_size_override("font_size",font)
func _clear_rows()->void:
	for child in _list.get_children():_list.remove_child(child);child.queue_free()
	rows.clear();_labels.clear();clothing_button=null;wash_button=null;ration_button=null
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
	var clothing:Dictionary=view.get("thermal_clothing",{})
	if not clothing.is_empty():
		var card:=PanelContainer.new();card.add_theme_stylebox_override("panel",UITheme.box(Color("#203736"),Color("#41645b"),8,8,6));_list.add_child(card)
		var col:=VBoxContainer.new();card.add_child(col)
		col.add_child(_small_label("Adult thermal clothing",UITheme.INK))
		col.add_child(_small_label("Winter cloaks: %d/%d adults with one · %d stock\nSummer outfits: %d/%d adults with one · %d stock"%[int(clothing.winter_owned),int(clothing.adults),int(clothing.winter_stock),int(clothing.summer_owned),int(clothing.adults),int(clothing.summer_stock)],UITheme.MUTED))
		var cloaks:=int(clothing.get("cloaks_due",0))
		var outfits:=int(clothing.get("outfits_due",0))
		if cloaks+outfits>0:
			var alert:=_small_label("Expiring in 30 days · %d cloaks · %d summer outfits"%[cloaks,outfits],UITheme.MUTED)
			alert.name="ReplacementWatch"
			alert.text+="\nShort of replacements at current stock · %d cloaks · %d summer outfits"%[maxi(0,cloaks-int(clothing.winter_stock)),maxi(0,outfits-int(clothing.summer_stock))]
			col.add_child(alert)
		col.add_child(_small_label("Optional issue from exact crafted stock on a later cold/hot day. Existing garments remain with their recipients for their service interval. No child fitting or free stock.",UITheme.MUTED))
		clothing_button=Button.new();clothing_button.name="WorldThermalClothingDistribution";clothing_button.text="Pause new clothing issues" if clothing.enabled else "Enable adult clothing distribution";clothing_button.disabled=not _clothing_dispatch.is_valid();clothing_button.custom_minimum_size.y=maxf(48.0,_touch);clothing_button.add_theme_font_size_override("font_size",_font);col.add_child(clothing_button);rows.append(clothing_button)
		clothing_button.pressed.connect(_set_clothing.bind(not bool(clothing.enabled)))
		if clothing.get("history_full",false):col.add_child(_small_label("Clothing history limit reached; no new issue until supported capacity expansion.",UITheme.WARNING))
	var rations:Dictionary=view.get("vulnerable_rations",{})
	if not rations.is_empty():
		var card:=PanelContainer.new();card.add_theme_stylebox_override("panel",UITheme.box(Color("#203736"),Color("#41645b"),8,8,6));_list.add_child(card)
		var col:=VBoxContainer.new();card.add_child(col)
		col.add_child(_small_label("Vulnerable ration priority",UITheme.INK))
		col.add_child(_small_label("%d of %d residents eligible: %d children · %d pregnancies · %d elders (groups may overlap)\nCurrent accumulated need: %d eligible residents hungry · %d thirsty"%[int(rations.vulnerable),int(rations.living),int(rations.children),int(rations.pregnant),int(rations.elderly),int(rations.vulnerable_hunger),int(rations.vulnerable_thirst)],UITheme.MUTED))
		col.add_child(_small_label("Optional when food or water runs short. Greater accumulated deprivation comes first; only equal need favors children, currently pregnant residents and elders aged 60+. Rotating fairness within each group; no additional rations or immunity.",UITheme.MUTED))
		ration_button=Button.new();ration_button.name="WorldVulnerableRationPriority";ration_button.text="Disable vulnerable ration priority" if rations.enabled else "Enable vulnerable ration priority";ration_button.disabled=not _ration_dispatch.is_valid();ration_button.custom_minimum_size.y=maxf(48.0,_touch);ration_button.add_theme_font_size_override("font_size",_font);col.add_child(ration_button);rows.append(ration_button)
		ration_button.pressed.connect(_set_ration.bind(not bool(rations.enabled)))
	var hygiene:Dictionary=view.get("preventive_wash",{})
	if not hygiene.is_empty():
		var card:=PanelContainer.new();card.add_theme_stylebox_override("panel",UITheme.box(Color("#203736"),Color("#41645b"),8,8,6));_list.add_child(card)
		var col:=VBoxContainer.new();card.add_child(col)
		col.add_child(_small_label("Preventive washing",UITheme.INK))
		col.add_child(_small_label("%d residents exposed · %d ill\n%d potential priority candidates (before next day's work and willingness)"%[int(hygiene.exposed),int(hygiene.ill),int(hygiene.eligible_risk)],UITheme.MUTED))
		col.add_child(_small_label("Actual paid washes today: %d · %d available sites / %d nominal seats\nRaw rainwater surplus after ration protection: %d units"%[int(hygiene.paid_wash_today),int(hygiene.wash_sites),int(hygiene.wash_seats),int(hygiene.wash_water_budget)],UITheme.MUTED))
		col.add_child(_small_label("Optional priority for existing exposure or illness. Visits still require willingness, named staff, capacity and owned water. Preventive washing only, not diagnosis or treatment.",UITheme.MUTED))
		wash_button=Button.new();wash_button.name="WorldPreventiveWashPriority";wash_button.text="Disable preventive wash priority" if hygiene.enabled else "Enable preventive wash priority";wash_button.disabled=not _wash_dispatch.is_valid();wash_button.custom_minimum_size.y=maxf(48.0,_touch);wash_button.add_theme_font_size_override("font_size",_font);col.add_child(wash_button);rows.append(wash_button)
		wash_button.pressed.connect(_set_wash.bind(not bool(hygiene.enabled)))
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
func _set_clothing(enabled:bool)->void:
	if not _clothing_dispatch.is_valid():return
	var result:Variant=_clothing_dispatch.call(enabled)
	if result is Dictionary:_summary.text=str(result.get("reason","Clothing policy updated."))
	if result is Dictionary and result.get("ok",false) and clothing_button!=null:clothing_button.disabled=true

func _set_ration(enabled:bool)->void:
	if not _ration_dispatch.is_valid():return
	var result:Variant=_ration_dispatch.call(enabled)
	if result is Dictionary:_summary.text=str(result.get("reason","Vulnerable ration priority updated."))
	if result is Dictionary and result.get("ok",false) and ration_button!=null:ration_button.disabled=true

func _set_wash(enabled:bool)->void:
	if not _wash_dispatch.is_valid():return
	var result:Variant=_wash_dispatch.call(enabled)
	if result is Dictionary:_summary.text=str(result.get("reason","Preventive wash priority updated."))
	if result is Dictionary and result.get("ok",false) and wash_button!=null:wash_button.disabled=true

func _open(owner_key:String,kind:String,id:String)->void:
	if not _navigate.is_valid() or not _navigate.call(owner_key,kind,id):
		_summary.text="Selection changed. Wait for the refreshed workshop and try again."
