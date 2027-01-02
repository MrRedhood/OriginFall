extends VBoxContainer
## One selected paid workplace, no stock, assignment, production or quota
## authority of its own. Existing workshop controls issue all commands.
const Art=preload("res://game/ui/colony_art.gd")
const UITheme=preload("res://game/ui/workbench_theme.gd")
const Text=preload("res://game/scripts/player_readable_text.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
var art:TextureRect
var heading:Label
var crew:Label
var activity:Label
var flow:VBoxContainer
var statistics:Label
var choose:Button
var drawer:PanelContainer
var products:VBoxContainer
var close_button:Button
var page_prev:Button
var page_next:Button
var page_number:Label
var _page:=0
const PAGE_SIZE:=16
var _bounds:Callable
var _pick:Callable
var _visuals=Visuals.new()
var _key:Array=[]
var _options:Array=[]
var _option_ids:Array=[]
var _station:=""
var _selected:=""
var _touch:=48.0
var _font:=16
var _drawer_key:=Rect2()

func configure(parent:Control,bounds:Callable,pick:Callable)->void:
	_bounds=bounds;_pick=pick
	name="SettlementStationOverview"
	add_theme_constant_override("separation",4)
	art=TextureRect.new();art.name="ActualBuildingPreview";art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;art.custom_minimum_size.y=74;add_child(art)
	heading=_label(self,"Production")
	crew=_label(self,"")
	activity=_label(self,"")
	choose=Button.new();choose.name="ChooseProducts";choose.text="Choose products";choose.pressed.connect(_open);add_child(choose)
	flow=VBoxContainer.new();flow.name="RecipeFlow";add_child(flow)
	statistics=_label(self,"")
	drawer=PanelContainer.new();drawer.name="SettlementProductDrawer";parent.add_child(drawer)
	drawer.add_theme_stylebox_override("panel",UITheme.city_panel())
	var column:=VBoxContainer.new();drawer.add_child(column)
	var head:=HBoxContainer.new();column.add_child(head)
	var label:=_label(head,"Choose products");label.size_flags_horizontal=SIZE_EXPAND_FILL
	close_button=Button.new();close_button.text="×";close_button.custom_minimum_size=Vector2(_touch,_touch);close_button.pressed.connect(close_drawer);head.add_child(close_button)
	var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=SIZE_EXPAND_FILL;column.add_child(scroll)
	products=VBoxContainer.new();products.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.add_child(products)
	var page_row:=HBoxContainer.new();column.add_child(page_row)
	page_prev=Button.new();page_prev.text="‹";page_prev.pressed.connect(func():_page=maxi(0,_page-1);_rebuild_products());page_row.add_child(page_prev)
	page_number=_label(page_row,"");page_number.size_flags_horizontal=SIZE_EXPAND_FILL;page_number.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	page_next=Button.new();page_next.text="›";page_next.pressed.connect(func():_page+=1;_rebuild_products());page_row.add_child(page_next)
	for button in [page_prev,page_next]:button.custom_minimum_size=Vector2(_touch,_touch)
	drawer.hide();hide()
	visibility_changed.connect(func():if not is_visible_in_tree():close_drawer())

func _label(parent:Control,caption:String)->Label:
	var l:=Label.new();l.text=caption;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color",UITheme.CITY_INK);parent.add_child(l);return l

func set_mobile_style(touch:float,font:int)->void:
	if _touch==touch and _font==font:return
	_touch=touch;_font=font
	art.custom_minimum_size.y=touch*1.25
	for l in [heading,crew,activity,statistics]:l.add_theme_font_size_override("font_size",font)
	for button in [choose,close_button,page_prev,page_next]:
		button.custom_minimum_size.y=touch;button.add_theme_font_size_override("font_size",font)
	for button in [close_button,page_prev,page_next]:button.custom_minimum_size.x=touch
	for l in flow.get_children():
		if l is Label:l.add_theme_font_size_override("font_size",font)
	for button in products.get_children():
		button.custom_minimum_size.y=touch;button.add_theme_font_size_override("font_size",font)
	_drawer_key=Rect2()
	if drawer.visible:_position_drawer()

func close_drawer()->void:
	if is_instance_valid(drawer):drawer.hide()

func clear()->void:
	close_drawer();hide()
	if _station.is_empty():return
	_key=[];_station="";_selected="";_options=[];_option_ids=[];_page=0;art.texture=null
	for parent in [flow,products]:
		for child in parent.get_children():parent.remove_child(child);child.queue_free()

func _open()->void:
	if _station.is_empty() or _options.is_empty():return
	var selected_index:int=_options.find_custom(func(option):return option.id==_selected)
	_page=maxi(0,selected_index/PAGE_SIZE)
	_rebuild_products()
	_position_drawer()
	drawer.show()

func _position_drawer()->void:
	if not _bounds.is_valid():return
	var rect:Rect2=_bounds.call()
	if rect==_drawer_key:return
	_drawer_key=rect
	var width:=minf(rect.size.x,maxf(_touch*3.6,rect.size.x*.57))
	drawer.position=rect.position
	drawer.size=Vector2(width,rect.size.y)

func _rebuild_products()->void:
	for child in products.get_children():products.remove_child(child);child.queue_free()
	var pages:=maxi(1,ceili(float(_options.size())/PAGE_SIZE))
	_page=clampi(_page,0,pages-1)
	page_prev.disabled=_page==0;page_next.disabled=_page>=pages-1
	page_number.text="%d/%d"%[_page+1,pages]
	for row in _options.slice(_page*PAGE_SIZE,(_page+1)*PAGE_SIZE):
		var b:=Button.new()
		b.text=Text.clean(str(row.name));b.tooltip_text=b.text
		b.clip_text=true;b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		b.custom_minimum_size.y=_touch;b.add_theme_font_size_override("font_size",_font)
		b.icon=_visuals.resource_icon(str(row.get("output","")))
		if b.icon==null:b.icon=Art.icon("Craft")
		b.add_theme_constant_override("icon_max_width",roundi(_touch*.50))
		b.toggle_mode=true;b.set_pressed_no_signal(row.id==_selected)
		b.pressed.connect(func():close_drawer();_pick.call(str(row.id)))
		products.add_child(b)

func update_view(station:String,def:Dictionary,recipe:Dictionary,options:Array,stock,job:Dictionary,names:Array,request:int,recent:Array)->void:
	if station.is_empty() or recipe.is_empty():clear();return
	if station!=_station:close_drawer()
	_station=station;_selected=str(recipe.id)
	var option_ids:Array=options.map(func(option):return str(option.id))
	if option_ids!=_option_ids:
		_option_ids=option_ids
		_options=[]
		for option in options:
			var outputs:Array=option.get("outputs",{}).keys();outputs.sort()
			var inputs:Array=option.get("inputs",{}).keys();inputs.sort()
			var product:=str(stock.resource(str(outputs[0])).get("name",option.name)) if not outputs.is_empty() else str(option.name)
			var material:=str(stock.resource(str(inputs[0])).get("name","")) if not inputs.is_empty() else ""
			_options.append({"id":str(option.id),"name":product+(" · "+material if not material.is_empty() else ""),"output":str(outputs[0]) if not outputs.is_empty() else ""})
	choose.disabled=_options.is_empty()
	if drawer.visible:_position_drawer()
	show()
	var rows:Array=[]
	for spec in [recipe.get("inputs",{}),recipe.get("outputs",{})]:
		var keys:Array=spec.keys();keys.sort()
		var group:Array=[]
		for id in keys:
			var resource:Dictionary=stock.resource(str(id))
			group.append({"id":str(id),"name":str(resource.get("name","Resource")),"units":int(spec[id]),"available":int(stock.available(id))})
		rows.append(group)
	var key:Array=[station,str(recipe.id),request,recipe.get("max_workers"),job,names,recent,rows]
	if key==_key:return
	var changed:bool=_key.is_empty() or station!=_key[0]
	_key=key.duplicate(true)
	if changed:
		art.texture=Art.v1_picture(str(def.get("id","")))
		if art.texture==null:art.texture=Art.picture(str(def.get("id","")))
		art.visible=art.texture!=null
	heading.text=Text.clean(str(def.get("name","Workplace")))
	crew.text="Selected batch workers: %d / %d"%[request,int(recipe.get("max_workers",0))]
	activity.text="Last reconciled shift: "+(", ".join(names) if not names.is_empty() else "No named workers recorded this day.")
	for child in flow.get_children():flow.remove_child(child);child.queue_free()
	for i in rows.size():
		var label:=_label(flow,"Inputs · required / shared stock" if i==0 else "↓  Outputs · per batch / shared stock")
		label.add_theme_font_size_override("font_size",_font)
		for item in rows[i]:
			var row:=HBoxContainer.new();flow.add_child(row)
			var icon:=TextureRect.new();icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.custom_minimum_size=Vector2(_touch*.45,_touch*.45)
			icon.texture=_visuals.resource_icon(item.id)
			if icon.texture==null:icon.texture=Art.icon("Materials")
			row.add_child(icon)
			var caption:=_label(row,Text.clean(item.name)+" · %d / %d"%[item.units,item.available]);caption.size_flags_horizontal=SIZE_EXPAND_FILL;caption.add_theme_font_size_override("font_size",_font)
	var status:="No active production batch" if job.is_empty() else "%s · %d requested, %d crew-hours worked"%[str(job.get("status","")).replace("_"," ").capitalize(),int(job.get("workers",0)),int(job.get("labor_done",0))]
	statistics.text=status+"\nRecent completed batches (24 latest settlement job records): "+str(recent.size())

func _exit_tree()->void:
	if is_instance_valid(drawer):drawer.queue_free()
