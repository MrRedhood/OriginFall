extends VBoxContainer
## Compact, bounded supply-chain browser. Navigation only, never a
## production command or implicit collection. Every link uses exact IDs.
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const View=preload("res://game/scripts/recipe_dependency_view.gd")
const ThemeFactory=preload("res://game/ui/workbench_theme.gd")
const MAX_DEPTH:=8
var model:=View.new()
var history:Array[Dictionary]=[]
var scroll:ScrollContainer
var body:VBoxContainer
var heading:Label
var notice:Label
var _context:Callable
var _open_reference:Callable
var _discover:Callable
var _view:Dictionary={}
var _font:=16
var _touch:=48.0
var _buttons:Array[Button]=[]
var _labels:Array[Label]=[]
var prev_paths:Button
var next_paths:Button
var source_links:Array[Button]=[]
var producer_links:Array[Button]=[]
var ingredient_links:Array[Button]=[]
var station_link:Button
var full_reference:Button
var discovery_button:Button
var _resource_tabs:HBoxContainer
var sources_tab:Button
var paths_tab:Button
var _live_key:Array=[]
var _last_poll_ms:=-1000

func configure(context:Callable,open_reference:Callable,discover:Callable)->void:
	_context=context;_open_reference=open_reference;_discover=discover
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",4)
	heading=Label.new();heading.name="SupplyChainHeading";heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;heading.add_theme_color_override("font_color",ThemeFactory.ACCENT);heading.add_theme_font_size_override("font_size",_font+2);add_child(heading)
	notice=Label.new();notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;notice.add_theme_color_override("font_color",ThemeFactory.MUTED);notice.add_theme_font_size_override("font_size",_font);add_child(notice);notice.hide()
	_resource_tabs=HBoxContainer.new();_resource_tabs.add_theme_constant_override("separation",4);add_child(_resource_tabs)
	sources_tab=Button.new();sources_tab.text="Sources";sources_tab.toggle_mode=true;sources_tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL;sources_tab.custom_minimum_size=Vector2(_touch,_touch);_resource_tabs.add_child(sources_tab)
	paths_tab=Button.new();paths_tab.text="Recipes";paths_tab.toggle_mode=true;paths_tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL;paths_tab.custom_minimum_size=Vector2(_touch,_touch);_resource_tabs.add_child(paths_tab)
	sources_tab.pressed.connect(_section.bind("sources"));paths_tab.pressed.connect(_section.bind("producers"));_resource_tabs.hide()
	scroll=ScrollContainer.new();scroll.name="SupplyChainScroll";scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.custom_minimum_size.y=56;add_child(scroll)
	body=VBoxContainer.new();body.add_theme_constant_override("separation",6);body.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(body)
	hide();set_process(false)

func set_touch_style(touch:float,font:int)->void:
	if _touch==touch and _font==font:return
	_touch=touch;_font=font
	heading.add_theme_font_size_override("font_size",font+2);notice.add_theme_font_size_override("font_size",font)
	for label in _labels:label.add_theme_font_size_override("font_size",font)
	for b in _buttons+[sources_tab,paths_tab]:
		b.custom_minimum_size=Vector2(touch,touch);b.add_theme_font_size_override("font_size",font)

func clear_view()->void:
	history.clear();_view.clear();_live_key.clear()
	set_process(false)
	if is_instance_valid(body):_clear()
	hide()

func current()->Dictionary:
	return history[-1].duplicate() if not history.is_empty() else {}

func start(kind:String,id:String)->bool:
	if not model.exists(kind,id):return false
	history=[{"kind":kind,"id":id,"page":0,"section":"sources"}];_view={}
	show();set_process(true);_render(true);return true

func navigate(kind:String,id:String)->bool:
	if not model.exists(kind,id):
		_message("This reference is not in the current guide.");return false
	for i in range(history.size()-1,-1,-1):
		if history[i].kind==kind and history[i].id==id:
			history.resize(i+1);_render(true);return true
	if history.size()>=MAX_DEPTH:
		_message("Chain depth limit. Use Back to explore another route.");return false
	history.append({"kind":kind,"id":id,"page":0,"section":"sources"})
	_render(true);return true

func back()->bool:
	if history.size()<=1:return false
	history.pop_back()
	_render(true);return true

func _page(delta:int)->void:
	if history.is_empty():return
	history[-1].page=maxi(0,int(history[-1].page)+delta)
	_render(true)

func _section(which:String)->void:
	if history.is_empty() or history[-1].kind!="resource":return
	history[-1].section=which;_render(true)

func _process(_delta:float)->void:
	if not visible or not is_visible_in_tree() or history.is_empty():return
	var now:=Time.get_ticks_msec()
	if now-_last_poll_ms<500:return
	_last_poll_ms=now
	var context:Dictionary=_context.call() if _context.is_valid() else {}
	if model.live_key(context)!=_live_key:_render(false)

func refresh_live()->void:
	if visible and not history.is_empty():_render(false)

func _message(text:String)->void:
	notice.text=text;notice.visible=not text.is_empty()

func _clear()->void:
	for child in body.get_children():body.remove_child(child);child.queue_free()
	_buttons.clear();_labels.clear();source_links.clear();producer_links.clear();ingredient_links.clear()
	prev_paths=null;next_paths=null;station_link=null;full_reference=null;discovery_button=null

func _text(parent:Container,text:String,color:Color=ThemeFactory.INK)->Label:
	var label:=Label.new();label.text=PlayerText.clean(text);label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.add_theme_font_size_override("font_size",_font);label.add_theme_color_override("font_color",color);parent.add_child(label);_labels.append(label);return label

func _button(parent:Container,text:String,action:Callable,tip:String="")->Button:
	var b:=Button.new();b.text=PlayerText.clean(text);b.tooltip_text=PlayerText.clean(tip if not tip.is_empty() else text);b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;b.clip_text=true
	b.custom_minimum_size=Vector2(_touch,_touch);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.add_theme_font_size_override("font_size",_font)
	parent.add_child(b);b.pressed.connect(action);_buttons.append(b);return b

func _card(parent:Container)->VBoxContainer:
	var panel:=PanelContainer.new();panel.add_theme_stylebox_override("panel",ThemeFactory.box(Color("#203736"),Color("#41645b"),8,8,6));parent.add_child(panel)
	var col:=VBoxContainer.new();col.add_theme_constant_override("separation",4);panel.add_child(col);return col

func _open(kind:String,id:String)->void:
	if not _open_reference.is_valid() or not _open_reference.call(kind,id):_message("Exact reference unavailable in the current guide.")

func _find(id:String)->void:
	if _discover.is_valid():_discover.call(id)

func _render(reset_scroll:bool)->void:
	if history.is_empty():return
	var node:Dictionary=history[-1]
	var context:Dictionary=_context.call() if _context.is_valid() else {}
	_live_key=model.live_key(context)
	var data:=model.snapshot(node.kind,node.id,int(node.page),context)
	if data.is_empty():_message("Reference unavailable; the catalog may have changed.");return
	if not reset_scroll and data==_view:return
	var last_y:=scroll.scroll_vertical
	_view=data;_clear();_message("")
	heading.text=PlayerText.clean(str(data.name))
	_resource_tabs.visible=data.kind=="resource"
	if data.kind=="resource":
		sources_tab.set_pressed_no_signal(node.section=="sources")
		paths_tab.set_pressed_no_signal(node.section=="producers");paths_tab.text="Recipes "+str(data.total)
	_text(body,str(data.kind).capitalize()+" reference",ThemeFactory.MUTED)
	match str(data.kind):
		"recipe":_recipe(data)
		"resource":_resource(data,str(node.section))
		"asset":_asset(data)
	scroll.set_deferred("scroll_vertical",0 if reset_scroll else last_y)

func _recipe(d:Dictionary)->void:
	_text(body,"%s • %s\n%d game hours minimum · %d crew-hours"%[d.era,d.tech,d.hours,d.labor],ThemeFactory.MUTED)
	_text(body,"Inputs • available / required game units",ThemeFactory.ACCENT)
	for material in d.inputs:
		var amount:=str(material.available)+"/"+str(material.required) if material.available>=0 else "— / "+str(material.required)
		var line:="%s  ·  %s"%[material.name,amount]
		var b:=_button(body,line,navigate.bind("resource",str(material.id)),str(material.name)+" · exact current stock where known")
		b.name="ChainInput_"+str(material.id);ingredient_links.append(b)
		if int(material.available)>=0 and int(material.available)<int(material.required):b.add_theme_color_override("font_color",ThemeFactory.WARNING)
	if int(d.input_total)>d.inputs.size():_text(body,"Further ingredients in full recipe reference.",ThemeFactory.MUTED)
	var station:=_card(body)
	_text(station,str(d.station_name))
	_text(station,"Workplaces • "+("%d operational matching workplaces"%d.station_count if d.station_count>=0 else "Workplaces not checked"),ThemeFactory.MUTED)
	if not d.construction.is_empty():
		_text(station,"Construction: "+str(d.construction.era)+(" • "+", ".join(d.construction.techs) if not d.construction.techs.is_empty() else ""),ThemeFactory.MUTED)
	if d.station_profile:
		station_link=_button(station,"Station profile",navigate.bind("asset",str(d.station)),str(d.station_name))
		station_link.name="ChainStationProfile"
	if not str(d.station_status).is_empty():_text(station,d.station_status,ThemeFactory.WARNING)
	for n in d.notes:_text(body,str(n),ThemeFactory.WARNING)
	_text(body,"Produces",ThemeFactory.ACCENT)
	for output in d.outputs:
		var b:=_button(body,"%s × %d"%[output.name,output.units],navigate.bind("resource",str(output.id)),str(output.name))
		b.name="ChainOutput_"+str(output.id)
	if int(d.output_total)>d.outputs.size():_text(body,"Further outputs in full recipe reference.",ThemeFactory.MUTED)
	if not d.quotes.is_empty():
		_text(body,"Checked manual request (1 worker)",ThemeFactory.ACCENT)
		for q in d.quotes:
			_text(body,str(q.name)+" • "+("Ready to request" if q.ready else "; ".join(q.reasons)),ThemeFactory.MUTED if q.ready else ThemeFactory.WARNING)
		if d.station_count>d.quotes.size():_text(body,"%d of %d station instances checked; full recipe guide lists others."%[d.quotes.size(),d.station_count],ThemeFactory.MUTED)
	full_reference=_button(body,"Open recipe & workplace",_open.bind("recipe",str(d.id)))
	full_reference.name="ChainOpenRecipe"

func _resource(d:Dictionary,section:String)->void:
	_text(body,"%s • %s"%[d.category,d.era],ThemeFactory.MUTED)
	_text(body,"Available stock: "+(str(d.available)+" game units" if d.available>=0 else "not verified"),ThemeFactory.ACCENT)
	if d.era_known and not d.source_era_allowed:_text(body,"Source era requirement: "+str(d.era),ThemeFactory.WARNING)
	if section=="sources":
		var source:=_card(body)
		_text(source,"Catalog source",ThemeFactory.ACCENT)
		if not str(d.source).is_empty():_text(source,d.source)
		if not str(d.acquisition).is_empty():_text(source,d.acquisition,ThemeFactory.MUTED)
		if not d.sources.rows.is_empty():
			_text(body,"Exact supported source profiles",ThemeFactory.ACCENT)
			for link in d.sources.rows:
				var b:=_button(body,str(link.name)+" • "+str(link.lane),navigate.bind("asset",str(link.id)),str(link.name)+" — reference only; actual access, maturity, reach and finite stock still apply")
				b.name="ChainSource_"+str(link.id);b.disabled=not bool(link.available);source_links.append(b)
			if int(d.sources.total)>d.sources.rows.size():_text(body,"Additional exact source links not shown in this bounded view.",ThemeFactory.MUTED)
			_text(body,"Source profile is not a nearby stock receipt.",ThemeFactory.MUTED)
		else:_text(body,"No exact natural-source profile linked here. Actual reachable sources may still be found through nearby discovery.",ThemeFactory.MUTED)
		if not d.sources.art.is_empty():
			var art:Dictionary=d.sources.art
			var b:=_button(body,"Material appearance: "+str(art.name),navigate.bind("asset",str(art.id)),"Catalog appearance, not a harvestable source: "+str(art.name))
			b.name="ChainMaterialProfile"
		discovery_button=_button(body,"Check nearby sources",_find.bind(str(d.id)),"Existing finite source-discovery workflow; no transfer is performed here.")
		discovery_button.name="ChainCheckNearby"
	else:
		_text(body,"%d production routes"%d.total,ThemeFactory.ACCENT)
		if d.producers.is_empty():_text(body,"No validated producer in the current recipe catalog.",ThemeFactory.MUTED)
		for route in d.producers:
			var card:=_card(body)
			_text(card,"%s × %d"%[route.name,route.units])
			_text(card,"%s · %s"%[route.era,route.station_name],ThemeFactory.MUTED)
			if route.station_count>=0:_text(card,"%d matching workplaces"%route.station_count,ThemeFactory.MUTED)
			for note in route.notes:_text(card,str(note),ThemeFactory.WARNING)
			if not str(route.station_status).is_empty():_text(card,route.station_status,ThemeFactory.WARNING)
			var b:=_button(card,"View recipe path",navigate.bind("recipe",str(route.id)),str(route.name)+" • "+str(route.station_name))
			b.name="ChainProducer_"+str(route.id);producer_links.append(b)
		if d.pages>1:
			var paging:=HBoxContainer.new();paging.add_theme_constant_override("separation",4);body.add_child(paging)
			prev_paths=_button(paging,"Previous",_page.bind(-1));prev_paths.name="ChainPreviousPaths";prev_paths.disabled=d.page<=0
			_text(paging,"%d/%d"%[d.page+1,d.pages],ThemeFactory.MUTED)
			next_paths=_button(paging,"Next",_page.bind(1));next_paths.name="ChainNextPaths";next_paths.disabled=d.page>=d.pages-1
	full_reference=_button(body,"Open resource guide",_open.bind("resource",str(d.id)))
	full_reference.name="ChainOpenResource"

func _asset(d:Dictionary)->void:
	_text(body,"Exact linked asset definition, not a placed or owned instance.",ThemeFactory.MUTED)
	for key in ["description","find","acquire","uses","era"]:
		var text:=str(d.get(key,""))
		var caption:String={"find":"Where to find","acquire":"How to obtain","uses":"Uses","era":"Art/catalog era"}.get(key,str(key).capitalize())
		if not text.is_empty():_text(body,caption+": "+text)
	if not d.construction.is_empty():
		_text(body,"Current construction blueprint: "+str(d.construction.era),ThemeFactory.ACCENT)
		if not d.construction.techs.is_empty():_text(body,"Construction knowledge: "+", ".join(d.construction.techs),ThemeFactory.MUTED)
		for n in d.construction.notes:_text(body,str(n),ThemeFactory.WARNING)
	full_reference=_button(body,"Open full asset profile",_open.bind("asset",str(d.id)))
	full_reference.name="ChainOpenAsset"
