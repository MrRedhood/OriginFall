extends Node3D
## Real native canonical gameplay slice. Entire scene reads the single native
## world. The independently generated spherical preview is never started here.
## Ground colors are coarse native chunk terrain classes, NOT the spherical map.
signal exit_requested
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const Presenter=preload("res://game/scripts/citizen_visual_presenter.gd")
const UITheme=preload("res://game/ui/workbench_theme.gd")
const CameraGestures=preload("res://game/scripts/camera_gestures.gd")
const CELL_M:=100.0
const CHUNK_M:=3200.0
const MAX_VISUALS:=8
const TRAVEL_REPLIES:=["Unknown","Accepted","Refused: health","Refused: scarcity","Refused: weather","Refused: preference","Refused: no route"]
const APPEARANCE_NAMESPACE:="originai-native-canonical"
const TERRAIN_NAMES:=["Plains","Forest","Hills","Mountains","Rivers","Lakes","Wetlands","Desert","Coast"]
const TERRAIN_COLORS:=[Color("#66845a"),Color("#304d38"),Color("#93815c"),Color("#686d78"),Color("#426f8b"),Color("#305d83"),Color("#536b60"),Color("#bc9d69"),Color("#8b9b83")]
var session:=Session.new()
var resolver:=Resolver.new()
var presenter:=Presenter.new()
var rows:Dictionary={}
var raw_rows:Dictionary={}
var marker_nodes:Dictionary={}
var visual_nodes:Dictionary={}
var visual_jobs:Array[Dictionary]=[]
var terrain_nodes:Dictionary={}
var selected_id:=""
var inspect_close:=false
var pending_step:=false
var last_status:=""
var current_page:Dictionary={}
var _terrain_root:Node3D
var _citizens:Node3D
var _camera:Camera3D
var _camera_focus:=Vector3.ZERO
var _follow_selected:=true
var _gestures:=CameraGestures.new()
var _status:Label
var _resident_list:ItemList
var _detail:Label
var _notice:Label
var _seed:LineEdit
var _target_x:SpinBox
var _target_y:SpinBox
var _advance:Button
var _suggest:Button
var _save:Button
var _inspect:Button
var _leave_dialog:ConfirmationDialog
var settlements:Dictionary={}
var site_markers:Dictionary={}
var selected_site_id:=""
var _tracked_task:=""
var _autonomy_box:CheckButton
var _camp_box:CheckButton
var _site_list:OptionButton
var _site_summary:Label
var _site_detail:Label
var _resource_choice:OptionButton
var _supply_amount:SpinBox
var _supply_button:Button
var _structure_choice:OptionButton
var _build_button:Button

static func native_position(cell:Vector2i)->Vector3:
	# Exact cell-centre representation at 1m = 1 Godot unit. The ABI does not
	# expose subcell positions, so citizens sharing a cell stay co-located.
	return Vector3((float(cell.x)+0.5)*CELL_M,0,(float(cell.y)+0.5)*CELL_M)

func _ready()->void:
	_terrain_root=Node3D.new();_terrain_root.name="NativeTerrain";add_child(_terrain_root)
	_citizens=Node3D.new();_citizens.name="NativeCitizens";add_child(_citizens)
	_camera=Camera3D.new();_camera.projection=Camera3D.PROJECTION_ORTHOGONAL;_camera.size=220.0;_camera.far=12000.0;add_child(_camera)
	_focus_camera(Vector3.ZERO)
	var environment:=WorldEnvironment.new();var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#23313a");env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e3edf3");env.ambient_light_energy=0.8
	environment.environment=env;add_child(environment)
	var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-60,-30,0);light.light_energy=1.0;add_child(light)
	_build_ui()
	if not resolver.load_catalog():_message("Citizen registry unavailable: "+resolver.error)
	else:_message("Start a canonical native local world or load its checkpoint.")

func _button(parent:Control,label:String,callback:Callable)->Button:
	var b:=Button.new();b.text=label;b.custom_minimum_size.y=48;b.pressed.connect(callback);parent.add_child(b);return b

func _build_ui()->void:
	var layer:=CanvasLayer.new();add_child(layer)
	var root:=Control.new();layer.add_child(root);root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.mouse_filter=Control.MOUSE_FILTER_IGNORE;root.theme=UITheme.create(false,1.0)
	var panel:=PanelContainer.new();root.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);panel.offset_bottom=100
	var top:=VBoxContainer.new();panel.add_child(top)
	var headline:=Label.new();headline.text="ORIGINFALL  •  NATIVE CANONICAL SETTLEMENT";top.add_child(headline)
	var buttons:=HBoxContainer.new();top.add_child(buttons)
	_seed=LineEdit.new();_seed.text="20261227";_seed.placeholder_text="World seed";_seed.custom_minimum_size.x=120;buttons.add_child(_seed)
	_button(buttons,"New founders",func():start_world(_seed.text))
	_advance=_button(buttons,"+1 day",func():advance_day())
	_save=_button(buttons,"Save",func():save_world())
	_button(buttons,"Load",func():load_world())
	_button(buttons,"Overview",func():inspect_close=false;_follow_selected=true;_camera.size=220.0;refresh_visuals())
	_inspect=_button(buttons,"Inspect",func():inspect_close=true;_follow_selected=true;_camera.size=8.0;refresh_visuals())
	_button(buttons,"Menu",_request_exit)
	_leave_dialog=ConfirmationDialog.new();_leave_dialog.title="Return to menu?";_leave_dialog.dialog_text="Save the native settlement first if you wish to keep its current progress.";root.add_child(_leave_dialog);_leave_dialog.confirmed.connect(func():exit_requested.emit())
	_status=Label.new();top.add_child(_status)
	var side:=PanelContainer.new();root.add_child(side);side.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE);side.offset_left=-320;side.offset_top=105;side.offset_bottom=-10
	var scroll:=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;side.add_child(scroll)
	var stack:=VBoxContainer.new();stack.custom_minimum_size.x=280;scroll.add_child(stack)
	var title:=Label.new();title.text="Residents (native, visible cells)";stack.add_child(title)
	_resident_list=ItemList.new();_resident_list.custom_minimum_size=Vector2(285,148);_resident_list.item_selected.connect(func(index:int):select_citizen(str(_resident_list.get_item_metadata(index))));stack.add_child(_resident_list)
	_detail=Label.new();_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_detail.custom_minimum_size.x=270;stack.add_child(_detail)
	var target:=HBoxContainer.new();stack.add_child(target)
	for axis in ["X","Y"]:
		var l:=Label.new();l.text=axis;target.add_child(l)
		var box:=SpinBox.new();box.min_value=-32;box.max_value=31;box.step=1;box.custom_minimum_size.x=95;target.add_child(box)
		if axis=="X":_target_x=box
		else:_target_y=box
	_suggest=_button(stack,"Suggest travel (may refuse)",func():suggest_selected(Vector2i(int(_target_x.value),int(_target_y.value))))
	_autonomy_box=CheckButton.new();_autonomy_box.text="Autonomous founding";stack.add_child(_autonomy_box);_autonomy_box.toggled.connect(toggle_settlement_autonomy)
	_camp_box=CheckButton.new();_camp_box.text="Camp reserve planning";stack.add_child(_camp_box);_camp_box.toggled.connect(toggle_camp_provisioning)
	_site_summary=Label.new();_site_summary.text="Native settlements unavailable";stack.add_child(_site_summary)
	_site_list=OptionButton.new();stack.add_child(_site_list);_site_list.item_selected.connect(func(index:int):select_site(str(_site_list.get_item_metadata(index))))
	_site_detail=Label.new();_site_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stack.add_child(_site_detail)
	var supply_row:=HBoxContainer.new();stack.add_child(supply_row)
	_resource_choice=OptionButton.new()
	for name in ["Food","Water","Wood","Stone","Fiber","Medicine"]:_resource_choice.add_item(name)
	_resource_choice.select(2);supply_row.add_child(_resource_choice)
	_supply_amount=SpinBox.new();_supply_amount.min_value=1;_supply_amount.max_value=100;_supply_amount.value=12;supply_row.add_child(_supply_amount)
	_supply_button=_button(stack,"Request supplies",func():post_supply_selected(_resource_choice.selected,int(_supply_amount.value)))
	_structure_choice=OptionButton.new();_structure_choice.add_item("Basic shelter");_structure_choice.add_item("Basic storage");stack.add_child(_structure_choice)
	_build_button=_button(stack,"Propose construction",func():propose_selected(_structure_choice.selected+1))
	_notice=Label.new();_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;_notice.text="Native 100 m tile / 3.2 km terrain chunks. Shared-cell markers are not invented placements. Independent spherical map and workshop are inactive.";stack.add_child(_notice)
	_update_buttons()

func _message(msg:String)->void:
	last_status=msg
	if _status!=null:
		var p:=session.last_state
		_status.text=msg if p.is_empty() else "Day %d  •  living humans %d  •  pending %d  |  %s"%[int(p.day),int(p.humans),int(p.pending_days),msg]

func _update_buttons()->void:
	if _advance==null:return
	var active:=not session.last_state.is_empty()
	var busy:bool=pending_step or (active and session.last_state.get("pending_days",0)>0)
	_advance.disabled=not active or busy or session.last_state.get("game_over",false)
	_save.disabled=not active
	_inspect.disabled=selected_id.is_empty()
	_suggest.disabled=not active or busy or selected_id.is_empty()
	if _autonomy_box!=null:
		_autonomy_box.disabled=not active or busy
		_camp_box.disabled=not active or busy or not _autonomy_box.button_pressed
		_supply_button.disabled=not active or busy or selected_id.is_empty() or selected_site_id.is_empty()
		_build_button.disabled=_supply_button.disabled

func _focus_camera(target:Vector3)->void:
	if _camera==null:return
	_camera_focus=target
	var distance:=maxf(4.0,_camera.size*0.6)
	_camera.position=target+Vector3(0,distance,distance)
	_camera.look_at(target+Vector3(0,0.8,0))

func start_world(seed:String)->Dictionary:
	var result:=session.start(seed)
	if not result.ok:
		_message("Start failed: "+str(result));return result
	_refresh_complete()
	return result

func _material(color:Color)->StandardMaterial3D:
	var material:=StandardMaterial3D.new();material.albedo_color=color;material.roughness=0.95;return material

func _load_terrain()->bool:
	for node in terrain_nodes.values():
		if is_instance_valid(node):
			node.get_parent().remove_child(node);node.queue_free()
	terrain_nodes.clear()
	for y in [-1,0]:
		for x in [-1,0]:
			var chunk:=session.chunk(x,y)
			if not chunk.ok or int(chunk.get("terrain",0))<1 or int(chunk.terrain)>TERRAIN_NAMES.size():return false
			var tile:=MeshInstance3D.new();var mesh:=PlaneMesh.new();mesh.size=Vector2(CHUNK_M,CHUNK_M);tile.mesh=mesh
			tile.material_override=_material(TERRAIN_COLORS[int(chunk.terrain)-1]);tile.position=Vector3((x+0.5)*CHUNK_M,-0.1,(y+0.5)*CHUNK_M)
			tile.set_meta("native_chunk",Vector2i(x,y));tile.set_meta("native_terrain",int(chunk.terrain));tile.set_meta("native_travel_cost",int(chunk.travel_cost))
			_terrain_root.add_child(tile);terrain_nodes[Vector2i(x,y)]=tile
	return true

func _refresh_complete()->bool:
	if session.last_state.get("pending_days",1)>0:
		pending_step=true;_update_buttons();return false
	var page:=session.citizen_page()
	if not page.ok:
		_message("Native citizen page unavailable: "+str(page));return false
	current_page=page.duplicate(true)
	rows.clear();raw_rows.clear()
	for raw in page.native_rows:raw_rows[raw.id]=raw
	for row in page.rows:rows[row.entity_id]=row
	if not rows.has(selected_id):selected_id="" if rows.is_empty() else str(rows.keys()[0])
	if terrain_nodes.is_empty() and not _load_terrain():
		_message("Native terrain unavailable");return false
	_resident_list.clear()
	for id in rows:
		var r:Dictionary=rows[id];var raw:Dictionary=raw_rows[id]
		var i:=_resident_list.add_item("%s  ·  %dy  ·  (%d,%d)"%[r.display_name,int(raw.age),r.native_cell.x,r.native_cell.y]);_resident_list.set_item_metadata(i,id)
		if id==selected_id:_resident_list.select(i)
	_refresh_details();refresh_visuals();_refresh_site_state()
	_message("Completed-day native view • %d represented, %d unsupported%s"%[rows.size(),page.unsupported.size()," • page limited" if page.next!="0" else ""])
	_update_buttons();return true

func _refresh_details()->void:
	if _detail==null:return
	if selected_id.is_empty() or not rows.has(selected_id):
		_detail.text="No supported living citizen visible.";return
	var r:Dictionary=rows[selected_id]
	var stock:=session.entity_stats(selected_id)
	if not stock.ok:
		_detail.text="%s\nNative stocks unavailable"%r.display_name;return
	var cell:Vector2i=r.native_cell
	var native_chunk:=Vector2i(floori(float(cell.x)/32.0),floori(float(cell.y)/32.0))
	var terrain:="Unknown"
	if terrain_nodes.has(native_chunk):terrain=TERRAIN_NAMES[int(terrain_nodes[native_chunk].get_meta("native_terrain"))-1]
	var amounts:Array=[]
	if stock.resources.ok:
		for item in stock.resources.rows:
			if int(item.native_amount)>0:amounts.append("%s: %d"%[item.label,int(item.native_amount)])
	_detail.text="%s\nID %s | Age %d | Health %d\nCell (%d, %d) — %s\nNative stock (game units): %s"%[r.display_name,selected_id,int(stock.age),int(stock.health),int(stock.cell_x),int(stock.cell_y),terrain,", ".join(amounts) if not amounts.is_empty() else "none"]
	_target_x.value=r.native_cell.x;_target_y.value=r.native_cell.y

func select_citizen(id:String)->bool:
	if not rows.has(id):return false
	selected_id=id;_follow_selected=true;_refresh_details();refresh_visuals();_update_buttons();return true

func _free_visuals()->void:
	for n in visual_nodes.values():
		if is_instance_valid(n):
			n.get_parent().remove_child(n);n.queue_free()
	visual_nodes.clear();visual_jobs.clear()
	for m in marker_nodes.values():
		if is_instance_valid(m):
			m.get_parent().remove_child(m);m.queue_free()
	marker_nodes.clear()

func refresh_visuals()->void:
	if _citizens==null:return
	_free_visuals()
	var grouped:Dictionary={}
	for id in rows:
		var r:Dictionary=rows[id];var cell:Vector2i=r.native_cell
		if not grouped.has(cell):grouped[cell]=[]
		grouped[cell].append(id)
	for cell in grouped:
		var ids:Array=grouped[cell];var pos:=native_position(cell)
		var label:=Label3D.new();label.position=pos+Vector3(0,3,0);label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.pixel_size=0.06;label.outline_size=8;label.modulate=Color.WHITE
		var names:Array[String]=[]
		for id in ids:names.append(str(rows[id].display_name))
		label.text=str(ids.size())+" • "+", ".join(names) if ids.size()>1 else names[0];label.set_meta("native_cell",cell);label.set_meta("entity_ids",ids.duplicate())
		_citizens.add_child(label);marker_nodes[cell]=label
	var ordered:Array=grouped.keys()
	var focus:Vector2i=rows[selected_id].native_cell if rows.has(selected_id) else Vector2i.ZERO
	ordered.sort_custom(func(a:Vector2i,b:Vector2i)->bool:
		var da:=a.distance_squared_to(focus);var db:=b.distance_squared_to(focus)
		return da<db if da!=db else (a.y<b.y if a.y!=b.y else a.x<b.x))
	for cell in ordered.slice(0,1 if inspect_close else MAX_VISUALS):
		var ids:Array=grouped[cell];var id:String=selected_id if selected_id in ids else str(ids[0])
		var recipe:=resolver.resolve(rows[id],APPEARANCE_NAMESPACE,"R0" if inspect_close else "R1")
		if recipe.ok:
			visual_jobs.append({"id":id,"cell":cell,"recipe":recipe})
	if _follow_selected and rows.has(selected_id):_focus_camera(native_position(rows[selected_id].native_cell))

func _service_visuals()->void:
	if not presenter.pending.is_empty():
		var result:=presenter.poll()
		if result.status=="loading":return
	if visual_jobs.is_empty():return
	var job:Dictionary=visual_jobs[0]
	var req:=presenter.request(job.recipe)
	if not req.ok:
		if req.status!="busy":visual_jobs.pop_front()
		return
	if req.status!="ready":return
	visual_jobs.pop_front()
	var made:=presenter.instantiate_ready(job.recipe)
	if not made.ok:
		if made.get("reason","")=="Active citizen render budget reached":visual_jobs.push_front(job)
		return
	var actor:Node3D=made.actor
	actor.position=native_position(job.cell);_citizens.add_child(actor);visual_nodes[job.id]=actor
	if actor.get_node_or_null("CitizenMotion") is AnimationPlayer:
		var motion:AnimationPlayer=actor.get_node("CitizenMotion")
		# Only play an explicitly authored idle clip if present, never invent walking.
		for name in made.animation_map:
			if str(name).to_lower().contains("idle"):
				motion.play(made.animation_map[name]);break

func advance_day(budget:int=32)->Dictionary:
	if pending_step:return {"ok":false,"reason":"Native day already pending"}
	var result:=session.step(1,budget)
	if result.ok:
		pending_step=int(result.pending_days)>0
		if not pending_step:_refresh_complete()
		else:_message("Advancing native day in budgeted slices")
	else:_message("Advance blocked: "+str(result))
	_update_buttons();return result

func _process(_delta:float)->void:
	if pending_step:
		var result:=session.step(0,32)
		if not result.ok:
			pending_step=false;_message("Native step blocked: "+str(result))
		elif int(result.pending_days)==0:
			pending_step=false;_refresh_complete()
		_update_buttons()
	_service_visuals()

func suggest_selected(cell:Vector2i)->Dictionary:
	var result:=session.offer_travel(selected_id,cell)
	var reply:int=int(result.get("reply",0))
	_message("Travel suggestion: "+TRAVEL_REPLIES[reply if reply>=0 and reply<TRAVEL_REPLIES.size() else 0]+" (not a forced move)" if result.ok else "Travel suggestion rejected: "+str(result))
	return result

func save_world(directory:String=ProjectSettings.globalize_path("user://native_canonical"))->Dictionary:
	var r:=session.save_checkpoint(directory)
	_message("Native checkpoint generation "+str(r.get("generation")) if r.ok else "Native checkpoint failed: "+str(r))
	return r

func load_world(directory:String=ProjectSettings.globalize_path("user://native_canonical"))->Dictionary:
	var r:=session.load_checkpoint(directory)
	if not r.ok:
		_message("Native restore failed: "+str(r));return r
	_free_visuals()
	for n in terrain_nodes.values():
		if is_instance_valid(n):
			n.get_parent().remove_child(n);n.queue_free()
	terrain_nodes.clear();rows.clear();raw_rows.clear();selected_id=""
	for marker in site_markers.values():
		if is_instance_valid(marker):marker.get_parent().remove_child(marker);marker.queue_free()
	site_markers.clear();settlements.clear();selected_site_id="";_tracked_task=""
	_resident_list.clear();_detail.text=""
	pending_step=int(session.last_state.pending_days)>0
	if not pending_step:_refresh_complete()
	else:_message("Restored pending native day; resuming")
	_update_buttons();return r


func _request_exit()->void:
	if is_instance_valid(_leave_dialog):
		_leave_dialog.popup_centered()

func _input(event:InputEvent)->void:
	_gestures.observe(event)

func _unhandled_input(event:InputEvent)->void:
	if _camera==null or (is_instance_valid(_leave_dialog) and _leave_dialog.visible):return
	var gesture:=_gestures.accept(event)
	if gesture.is_empty():return
	get_viewport().set_input_as_handled()
	if gesture.has("tap"):
		var nearest:=""
		var distance:=30.0
		for id in rows:
			var pos:=native_position(rows[id].native_cell)
			if _camera.is_position_behind(pos):continue
			var d:=_camera.unproject_position(pos).distance_to(gesture.tap)
			if d<distance or (is_equal_approx(d,distance) and (nearest.is_empty() or str(id)<nearest)):
				nearest=str(id);distance=d
		if not nearest.is_empty():select_citizen(nearest)
		return
	var pan:Vector2=gesture.get("pan",Vector2.ZERO)
	var factor:float=gesture.get("factor",1.0)
	if not pan.is_finite() or not is_finite(factor) or factor<=0.0:return
	var old:=_camera.size
	_camera.size=clampf(old*factor,8.0,1800.0)
	var metres_per_screen_pixel:float=(old+_camera.size)*0.5/maxf(1.0,get_viewport().get_visible_rect().size.y)
	_camera_focus.x=clampf(_camera_focus.x-clampf(pan.x,-4096,4096)*metres_per_screen_pixel,-3200.0,3200.0)
	_camera_focus.z=clampf(_camera_focus.z-clampf(pan.y,-4096,4096)*metres_per_screen_pixel,-3200.0,3200.0)
	if pan!=Vector2.ZERO:_follow_selected=false
	_focus_camera(_camera_focus)
	if inspect_close and (not _follow_selected or _camera.size>14.0):
		inspect_close=false;refresh_visuals()

func _notification(what:int)->void:
	if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT,NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:_gestures.reset(true)
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:_request_exit()
func _resource_text(items:Array)->String:
	var values:Array[String]=[]
	for item in items:
		if item.native_amount>0:values.append("%s %d"%[item.label,int(item.native_amount)])
	return ", ".join(values) if not values.is_empty() else "none"

func _refresh_site_state()->void:
	if _site_list==null:return
	var policy:=session.autonomy_status();var page:=session.settlement_page()
	if not policy.ok or not page.ok:
		_site_detail.text="Native settlement data unavailable.";return
	_autonomy_box.set_pressed_no_signal(policy.autonomy)
	_camp_box.set_pressed_no_signal(policy.camp_reserves)
	settlements.clear()
	for row in page.rows:settlements[row.id]=row
	if not settlements.has(selected_site_id):selected_site_id="" if settlements.is_empty() else str(settlements.keys()[0])
	_site_list.clear()
	for id in settlements:
		var row:Dictionary=settlements[id]
		_site_list.add_item("%s (%d residents)"%[row.name,int(row.members)])
		var index:=_site_list.item_count-1;_site_list.set_item_metadata(index,id)
		if id==selected_site_id:_site_list.select(index)
	for node in site_markers.values():
		if is_instance_valid(node):
			node.get_parent().remove_child(node);node.queue_free()
	site_markers.clear()
	for id in settlements:
		var row:Dictionary=settlements[id];var cell:Vector2i=row.native_cell
		if cell.x<-32 or cell.x>31 or cell.y<-32 or cell.y>31:continue
		var marker:=Label3D.new();marker.position=native_position(cell)+Vector3(0,6,0);marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;marker.pixel_size=0.08
		marker.modulate=Color("#f1d5a1");marker.outline_size=8
		marker.text="%s • %s"%[row.name,"shelter built" if row.shelter else ("project %d/%d"%[int(row.work),int(row.required)] if row.project>0 else "camp")]
		marker.set_meta("native_settlement_id",id);_citizens.add_child(marker);site_markers[id]=marker
	_site_summary.text="Sites: %d occupied, %d vacant, %d abandoned%s"%[int(policy.occupied),int(policy.vacant),int(policy.abandoned)," (first 50 shown)" if page.next!=0 else ""]
	_refresh_site_detail();_update_buttons()

func _refresh_site_detail()->void:
	if _site_detail==null:return
	if not settlements.has(selected_site_id):
		_site_detail.text="No native camp yet. Founders may gather, survive and choose a site independently; founding is not guaranteed.";return
	var row:Dictionary=settlements[selected_site_id]
	var text:="Cell (%d,%d) • %s\nNative stocks: %s\nShelter: %s • Storage: %s"%[row.native_cell.x,row.native_cell.y,"autonomously founded" if row.autonomous else "native registered site",_resource_text(row.resources.rows),"built" if row.shelter else "not built","built" if row.storage else "not built"]
	if row.project>0:text+="\nNative %s project: %d/%d work"%["shelter" if row.project==1 else "storage",int(row.work),int(row.required)]
	if not _tracked_task.is_empty():
		var task:=session.supply_status(_tracked_task)
		if task.ok and task.site==selected_site_id:text+="\nLatest supply: %d/%d, workers %d, state %d"%[int(task.progress),int(task.required),int(task.workers),int(task.state)]
	_site_detail.text=text

func select_site(id:String)->bool:
	if not settlements.has(id):return false
	selected_site_id=id;_refresh_site_detail();_update_buttons();return true

func toggle_settlement_autonomy(enabled:bool)->Dictionary:
	var r:=session.set_settlement_autonomy(enabled)
	_refresh_site_state()
	_message("Native settlement autonomy "+("enabled" if enabled else "disabled")+"; founding still voluntary" if r.ok else "Native autonomy refused: "+str(r));return r

func toggle_camp_provisioning(enabled:bool)->Dictionary:
	var r:=session.set_camp_provisioning(enabled)
	_refresh_site_state()
	_message("Native personal reserve planning "+("enabled" if enabled else "disabled")+"; no resource grant" if r.ok else "Native provisioning refused: "+str(r));return r

func post_supply_selected(resource:int,amount:int,priority:int=60)->Dictionary:
	var r:=session.propose_supply(selected_id,selected_site_id,resource,amount,priority)
	if r.ok:
		_tracked_task=r.task
		_refresh_site_state()
	_message("Native supply task posted; workers choose whether to help" if r.ok else "Supply proposal rejected: "+str(r));return r

func propose_selected(kind:int)->Dictionary:
	var r:=session.propose_build(selected_id,selected_site_id,kind)
	if r.ok:_refresh_site_state()
	_message("Native construction proposed; material escrow and voluntary labor required" if r.ok else "Construction proposal rejected: "+str(r));return r
func _exit_tree()->void:
	_gestures.reset(true)
	# ResourceLoader owns one asynchronous citizen pack request. Drain it on
	# scene teardown, just like the spherical preview, so a fast transition
	# cannot leak a completed but unclaimed RefCounted resource.
	if not presenter.pending.is_empty():
		var path:String=presenter.pending
		if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
		presenter.pending=""
	presenter.clear_cache()
	session=null
