extends ColorRect
## Browse only. The existing workshop owns each quote, review and command.
const Art=preload("res://game/ui/colony_art.gd")
const Palette=preload("res://game/ui/workbench_theme.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const GROUPS=["All","Homes","Food","Stores","Craft","Water","Services","Roads","Research"]
signal preview_requested(id:String)
var workshop:Control
var frame:PanelContainer
var search:LineEdit
var grid:GridContainer
var scroll:ScrollContainer
var info:RichTextLabel
var hero:TextureRect
var preview:Button
var side:VBoxContainer
var title:Label
var tabs:Array[Button]=[]
var nav:Array[Button]=[]
var entries:Array=[]
var selection:Dictionary={}
var group:="All"
var touch:=48.0
var font_size:=16
var last_poll:=0
var owner_revision:=-1
var owner_id:=0

class Tile extends Button:
	var picture:Texture2D
	var data:Dictionary
	var caption_size:=14
	func _draw()->void:
		var font:=get_theme_font("font")
		var line:=font.get_height(caption_size)
		var h:=size.y-line*2-11
		var factor:=minf((size.x-12)/picture.get_width(),h/picture.get_height())
		var extent:=picture.get_size()*factor
		draw_texture_rect(picture,Rect2(Vector2((size.x-extent.x)*.5,4+(h-extent.y)*.5),extent),false)
		if Art.SURVEY_MESH.has(data.id):
			draw_rect(Rect2(3,3,64,22),Color("#194e51"))
			draw_string(font,Vector2(5,19),"Survey",HORIZONTAL_ALIGNMENT_CENTER,59,13,Color.WHITE)
		var tint:=Color("#f4c477") if button_pressed else Color("#cce2d1")
		draw_rect(Rect2(2,h+6,size.x-4,size.y-h-8),tint)
		var caption:=str(data.name).trim_suffix(" exterior")
		var first:=""
		var second:=""
		for word in caption.split(" "):
			if second.is_empty() and font.get_string_size(first+word,HORIZONTAL_ALIGNMENT_LEFT,-1,caption_size).x<size.x-9:first+=word+" "
			else:second+=word+" "
		var y:=h+7+font.get_ascent(caption_size)
		if second.is_empty():y+=line*.5
		for part in [first,second]:
			var label:String=part.strip_edges()
			if label.is_empty():continue
			while label.length()>2 and font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,caption_size).x>size.x-9:
				label=label.left(-2)+"…"
			draw_string(font,Vector2(4,y),label,HORIZONTAL_ALIGNMENT_CENTER,size.x-8,caption_size,Color("#153f41"))
			y+=line

func _button(parent:Control,caption:String,action:Callable)->Button:
	var b:=Button.new()
	b.text=caption;b.pressed.connect(action);parent.add_child(b)
	b.add_theme_stylebox_override("normal",Palette.box(Color("#d6eadc"),Color("#80a89a"),8,5,2))
	for state in ["hover","pressed","hover_pressed","focus"]:
		b.add_theme_stylebox_override(state,Palette.box(Art.GOLD,Color("#bd8438"),8,5,2))
	for state in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color","font_focus_color"]:b.add_theme_color_override(state,Art.INK)
	nav.append(b)
	return b

func configure(parent:Control,owner:Control)->void:
	workshop=owner
	name="ColonyBlueprints";color=Color("#071e25a8")
	parent.add_child(self);set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame=PanelContainer.new();add_child(frame)
	var paper:=Palette.box(Art.PAPER,Color("#76b6a3"),16,12,10)
	paper.set_border_width_all(3);paper.shadow_size=10;paper.shadow_color=Color("#081e2466")
	frame.add_theme_stylebox_override("panel",paper)
	var col:=VBoxContainer.new();frame.add_child(col)
	var bar:=HBoxContainer.new();col.add_child(bar)
	title=Label.new();title.text="Construction";title.add_theme_color_override("font_color",Art.INK);bar.add_child(title)
	search=LineEdit.new();search.placeholder_text="Find a building";search.clear_button_enabled=true
	search.size_flags_horizontal=SIZE_EXPAND_FILL;bar.add_child(search)
	search.text_changed.connect(func(_s):_populate())
	for i in range(1,4):
		var button:=_button(bar,["","Projects","Craft","Stock"][i],_manage.bind(i))
		button.tooltip_text="Open "+button.text
	_button(bar,"×",_dismiss).tooltip_text="Close construction"
	var filters:=HBoxContainer.new();col.add_child(filters)
	for key in GROUPS:
		var tab:=_button(filters,key,_filter.bind(key))
		tab.icon=Art.icon(key);tab.tooltip_text=key;tab.toggle_mode=true
		tab.size_flags_horizontal=SIZE_EXPAND_FILL;tabs.append(tab)
	var body:=HBoxContainer.new();body.size_flags_vertical=SIZE_EXPAND_FILL;col.add_child(body)
	scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.scroll_deadzone=10;body.add_child(scroll)
	grid=GridContainer.new();grid.size_flags_horizontal=SIZE_EXPAND_FILL;scroll.add_child(grid)
	grid.add_theme_constant_override("h_separation",7);grid.add_theme_constant_override("v_separation",7)
	side=VBoxContainer.new();body.add_child(side)
	hero=TextureRect.new();hero.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;hero.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;side.add_child(hero)
	info=RichTextLabel.new();info.size_flags_vertical=SIZE_EXPAND_FILL;info.add_theme_color_override("default_color",Art.INK);side.add_child(info)
	preview=_button(side,"Preview site",_preview)
	preview.add_theme_stylebox_override("normal",Palette.box(Art.GOLD,Color("#bb873f"),9,5,3))
	resized.connect(_layout)
	workshop.visibility_changed.connect(func():
		if not workshop.visible:hide())
	hide()

func _layout()->void:
	if not visible or not is_inside_tree():return
	var edge:=Geometry.safe_edges(self,Vector4(8,8,8,8))
	var avail:=size-Vector2(edge.x+edge.z,edge.y+edge.w)
	var scale:=maxf(.4,Geometry.screen_from_local(self).y.length())
	touch=clampf(48.0/scale,48,92);font_size=clampi(roundi(14/scale),16,26)
	var bounds:=Vector2(minf(1240,avail.x),minf(800,avail.y))
	frame.position=Vector2(edge.x,edge.y)+(avail-bounds)*.5;frame.size=bounds
	title.visible=bounds.x>800;title.add_theme_font_size_override("font_size",font_size+5)
	for b in nav:
		b.custom_minimum_size=Vector2(touch,touch);b.add_theme_font_size_override("font_size",font_size)
		b.add_theme_constant_override("icon_max_width",roundi(touch*.54))
	search.add_theme_font_size_override("font_size",font_size)
	for i in tabs.size():
		tabs[i].text=GROUPS[i] if bounds.x>=9*(font_size*5+touch*.6+14) else ""
		tabs[i].icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if tabs[i].text.is_empty() else HORIZONTAL_ALIGNMENT_LEFT
	side.custom_minimum_size.x=roundf(clampf(bounds.x*.27,195,320))
	hero.visible=bounds.y>touch*3+240
	hero.custom_minimum_size.y=clampf(bounds.y*.22,90,175) if hero.visible else 0.0
	info.add_theme_font_size_override("normal_font_size",font_size)
	grid.columns=clampi(int((bounds.x-side.custom_minimum_size.x-55)/maxf(117,font_size*7.6)),2,5)
	for tile in grid.get_children():_size_tile(tile)

func _size_tile(tile:Tile)->void:
	tile.caption_size=font_size-2
	tile.custom_minimum_size=Vector2(0,maxf(112,font_size*7.9))
	tile.queue_redraw()

func open()->void:
	if not workshop._guard_binding():return
	owner_revision=workshop._binding_revision;owner_id=workshop._authority.get_instance_id()
	entries=workshop._authority.definitions()
	search.release_focus()
	if workshop._authority.has_method("homes_in_radius"):entries.append_array(Art.SURVEYS)
	show();move_to_front();_layout();_populate()

func _valid_owner()->bool:
	return workshop._binding_current() and owner_id==workshop._authority.get_instance_id() and owner_revision==workshop._binding_revision

func _process(_delta:float)->void:
	if not visible:return
	if not _valid_owner():hide();return
	if Time.get_ticks_msec()-last_poll>600:
		last_poll=Time.get_ticks_msec()
		_describe()

func _filter(key:String)->void:
	group=key;_populate()

func _populate()->void:
	for child in grid.get_children():
		grid.remove_child(child);child.queue_free()
	title.text="Construction" if group=="All" else group
	for i in tabs.size():tabs[i].set_pressed_no_signal(GROUPS[i]==group)
	var query:=search.text.strip_edges().to_lower()
	var chosen:Tile
	var normal:=Palette.box(Color("#f4ecd2"),Color("#b4c8b4"),10,0,0)
	var active:=Palette.box(Color("#ffebba"),Color("#cc8c37"),10,0,0)
	active.set_border_width_all(3)
	for d in entries:
		var kind:=Art.category(d)
		if group!="All" and group!=kind:continue
		var words:="%s %s %s %s"%[d.name,d.era,d.id,kind]
		if d.id=="BLD-910003":words+=" clinic health"
		if not query.is_empty() and not words.to_lower().contains(query):continue
		var tile:=Tile.new();tile.data=d;tile.picture=Art.picture(d.id)
		if tile.picture==null:tile.picture=Art.icon(kind)
		tile.tooltip_text=d.name;tile.toggle_mode=true;tile.size_flags_horizontal=SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("normal",normal)
		for state in ["pressed","hover","hover_pressed","focus"]:tile.add_theme_stylebox_override(state,active)
		grid.add_child(tile);_size_tile(tile)
		tile.pressed.connect(_pick.bind(tile))
		if chosen==null or d.id==selection.get("id",""):chosen=tile
	scroll.scroll_vertical=0
	if chosen!=null:_pick(chosen)
	else:
		selection={};hero.texture=null;preview.disabled=true;info.text="No buildings found. Try another category or search."

func _pick(tile:Tile)->void:
	selection=tile.data;hero.texture=tile.picture
	for other in grid.get_children():
		other.set_pressed_no_signal(other==tile);other.queue_redraw()
	preview.text="Survey range" if Art.SURVEY_MESH.has(selection.id) else "Preview site"
	preview.disabled=false;info.scroll_to_line(0);_describe()

func _describe()->void:
	if selection.is_empty() or not _valid_owner():return
	var d:=selection
	var rows:=PackedStringArray([d.name,"%s · %s"%[Art.category(d),d.era],"%s × %s m"%[d.site_width_m,d.site_depth_m]])
	var radius:=int(Art.RANGES.get(d.id,0))
	if radius>0:rows.append("Planning radius  %d m"%radius)
	if Art.SURVEY_MESH.has(d.id):
		rows.append("\nSurvey only")
		rows.append("Compare nearby homes by straight-line distance. Construction and services are unavailable.")
		var message:="\n".join(rows)
		if info.text!=message:info.text=message
		return
	if d.capacity>0:rows.append("Capacity  %d"%d.capacity)
	if not d.techs.is_empty():rows.append("Requires  "+", ".join(d.techs))
	var total:Dictionary={}
	var hours:=0
	for stage in d.stages:
		hours+=int(stage.labor_hours)
		for id in stage.materials:total[id]=int(total.get(id,0))+int(stage.materials[id])
	rows.append("%d crew-hours"%hours)
	rows.append("\nMaterials · standard")
	for id in total:
		var missing:=maxi(0,int(total[id])-int(workshop._production.available(id)))
		rows.append("%s  ×%d%s"%[workshop._production.resource(id).get("name",id),total[id],"  (%d short)"%missing if missing else ""])
	if not str(d.get("notes","")).is_empty():rows.append("\n"+str(d.notes))
	var body:="\n".join(rows)
	if info.text!=body:info.text=body

func _preview()->void:
	if selection.is_empty() or not _valid_owner():return
	var id:=str(selection.id)
	if Art.SURVEY_MESH.has(id):
		hide();workshop.start_survey(selection);preview_requested.emit(id);return
	if workshop._current_def==id and workshop._current_material_plan!="standard":
		# The catalog quotes standard materials. Never silently carry an
		# alternate choice into a newly selected site.
		workshop._material_definition=""
	if not workshop.select_building_definition(id):return
	hide()
	if not workshop._review_mode:workshop._toggle_review_mode()
	preview_requested.emit(id)

func _dismiss()->void:
	hide();workshop.hide()

func _manage(tab:int)->void:
	if not _valid_owner():return
	hide();workshop._switch_tab(tab)
