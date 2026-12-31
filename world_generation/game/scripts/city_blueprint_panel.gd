extends PanelContainer
## Touch-first local district clipboard and completed-day planning grid.
## UI retains a bounded template only for this owner, never a save draft or
## copied resource ledger. Camera remains independently controlled by player.
const Coverage=preload("res://game/scripts/city_planning_coverage.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Zones=preload("res://game/scripts/city_zoning_registry.gd")
const Utilities=preload("res://game/scripts/city_utility_inspection.gd")
signal quote_changed(quote:Dictionary)
signal coverage_changed(data:Dictionary)
signal maintenance_site_requested(instance_id:String)
signal closed
var _session_provider:Callable
var _point_provider:Callable
var _dispatch:Callable
var _bound_session
var _owner_revision:=-1
var _first:Array=[]
var _layout:Dictionary={}
var _request:Dictionary={}
var _quote:Dictionary={}
var _rotation:=0
var _quoted_day:=-1
var _elapsed:=0.0
var _built:=false
var _layout_area:=Vector2.ZERO
var _layout_size:=Vector2.ZERO
var _status:Label
var _bill:Label
var _copy_first:Button
var _copy_second:Button
var _rotate:Button
var _review:Button
var _confirm:Button
var _accept:CheckBox
var _overlay_mode:OptionButton
var _overlay_grid:GridContainer
var _overlay_summary:Label
var _sewer_action:Button
var _sewer_order:Dictionary={}
var _utility_button:Button
var _utility_summary:Label
var _utility_day:=-1
var _overlay_cells:Array=[]
var _overlay_refresh:Button
var _dated_inspected_day:=-1
var _condition_picker:OptionButton
var _condition_open:Button
var _condition_ids:Array=[]
var _zone_provider:Callable
var _zone_first:Array=[]
var _zone_selected:=0
var _zone_quote:Dictionary={}
var _zone_kind:OptionButton
var _zone_status:Label
var _zone_confirm:Button
var _zone_delete:Button
var _zone_controls:Array[Control]=[]
var _zone_tab:Control

func configure(session_provider:Callable,point_provider:Callable,dispatch:Callable=Callable())->void:
	_session_provider=session_provider;_point_provider=point_provider;_dispatch=dispatch
	if not _built:_build()
	_reset()
	hide()
func configure_zoning(provider:Callable)->void:
	_zone_provider=provider
	if is_instance_valid(_zone_tab):
		var tabs:=_zone_tab.get_parent() as TabContainer
		tabs.set_tab_hidden(tabs.get_tab_idx_from_control(_zone_tab),not provider.is_valid())
	_zone_reset()
func _label(parent:Control,value:String)->Label:
	var label:=Label.new();label.text=value;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(label);return label
func _button(parent:Control,caption:String,name_value:String,action:Callable)->Button:
	var b:=Button.new();b.text=caption;b.name=name_value;b.custom_minimum_size.y=48;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.pressed.connect(action);parent.add_child(b);return b
func _build()->void:
	_built=true;name="DistrictPlanning"
	custom_minimum_size=Vector2(260,160)
	clip_contents=true
	var frame:=VBoxContainer.new();frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL;frame.size_flags_vertical=Control.SIZE_EXPAND_FILL;add_child(frame)
	var top:=HBoxContainer.new();frame.add_child(top);_label(top,"District planning")
	var close:=_button(top,"Close","PlanningClose",close_panel);close.size_flags_horizontal=Control.SIZE_SHRINK_END
	var tabs:=TabContainer.new();tabs.name="PlanningTabs";tabs.size_flags_vertical=Control.SIZE_EXPAND_FILL;frame.add_child(tabs)
	var blue_scroll:=ScrollContainer.new();blue_scroll.name="Copy & paste";blue_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;tabs.add_child(blue_scroll)
	var blue:=VBoxContainer.new();blue.size_flags_horizontal=Control.SIZE_EXPAND_FILL;blue_scroll.add_child(blue)
	_label(blue,"Copy up to 24 existing building footprints: set two corners, move the camera to a new location, rotate and review. Citizens build approved plans normally using real materials and labor. Pause the calendar to review if needed.")
	_copy_first=_button(blue,"Set first corner","PlanningFirst",_capture_first)
	_copy_second=_button(blue,"Copy to opposite corner","PlanningCopy",_capture_second)
	_rotate=_button(blue,"Rotate: 0°","PlanningRotate",_change_rotation)
	_review=_button(blue,"Review paste here","PlanningReview",_review_destination)
	_accept=CheckBox.new();_accept.text="Accept displayed site cautions";_accept.custom_minimum_size.y=48;_accept.toggled.connect(func(_v):_update_buttons());blue.add_child(_accept)
	_confirm=_button(blue,"Plan reviewed district","PlanningPaste",_confirm_paste)
	_button(blue,"Clear clipboard","PlanningClear",_reset)
	_status=_label(blue,"Select the first corner.")
	_bill=_label(blue,"")
	var overlay_scroll:=ScrollContainer.new();overlay_scroll.name="Local overlays";overlay_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;tabs.add_child(overlay_scroll)
	var overlay:=VBoxContainer.new();overlay.size_flags_horizontal=Control.SIZE_EXPAND_FILL;overlay_scroll.add_child(overlay)
	_overlay_mode=OptionButton.new();_overlay_mode.name="PlanningLayer";_overlay_mode.custom_minimum_size.y=48
	for label in ["Raw-water access","Hygiene / comfort","Service sites","Construction bottlenecks","Road & path network","Roadside frontage","Heating range","Cooling / shade range","Housing & shelter","Building condition","Development suitability"]:_overlay_mode.add_item(label)
	_overlay_mode.item_selected.connect(func(_i):_refresh_overlay());overlay.add_child(_overlay_mode)
	_overlay_refresh=_button(overlay,"Inspect current camera area","PlanningOverlayRefresh",_refresh_overlay)
	var grid_wrap:=CenterContainer.new();overlay.add_child(grid_wrap)
	_overlay_grid=GridContainer.new();_overlay_grid.columns=Coverage.GRID;_overlay_grid.add_theme_constant_override("h_separation",2);_overlay_grid.add_theme_constant_override("v_separation",2);grid_wrap.add_child(_overlay_grid)
	for i in Coverage.GRID*Coverage.GRID:
		var cell:=ColorRect.new();cell.custom_minimum_size=Vector2(22,22);cell.color=Color("#52605d");cell.mouse_filter=Control.MOUSE_FILTER_IGNORE;_overlay_grid.add_child(cell);_overlay_cells.append(cell)
	_condition_picker=OptionButton.new();_condition_picker.name="ConditionSite";_condition_picker.custom_minimum_size.y=48;_condition_picker.hide();overlay.add_child(_condition_picker)
	_condition_open=_button(overlay,"Open site / repair review","ConditionOpen",_open_condition_site);_condition_open.hide()
	_condition_picker.item_selected.connect(func(i):_condition_open.disabled=i<0 or i>=_condition_ids.size())
	_utility_button=_button(overlay,"Inspect utility network readiness","UtilitySurvey",_inspect_utilities)
	_utility_summary=_label(overlay,"Inspect local utilities.")
	_sewer_action=_button(overlay,"Review wastewater","SewerAction",_apply_sewer)
	_sewer_action.hide()
	_overlay_summary=_label(overlay,"Select a layer and inspect the current camera area.")
	var zone_scroll:=ScrollContainer.new();zone_scroll.name="Zones";zone_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;tabs.add_child(zone_scroll);_zone_tab=zone_scroll
	var zone_box:=VBoxContainer.new();zone_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL;zone_scroll.add_child(zone_box)
	_label(zone_box,"District zones mark development intent only. Set corners on the 1m tile map. A maintained dirt road must share an edge; use Build for real construction.")
	_zone_kind=OptionButton.new();_zone_kind.name="ZoneCategory";_zone_kind.custom_minimum_size.y=48
	for kind in Zones.TYPES:_zone_kind.add_item(kind.capitalize())
	_zone_kind.item_selected.connect(func(_i):_zone_invalidate("Category changed. Review the zone again."));zone_box.add_child(_zone_kind);_zone_controls.append(_zone_kind)
	_zone_controls.append(_button(zone_box,"New zone","ZoneNew",_zone_reset))
	_zone_controls.append(_button(zone_box,"Select zone at camera","ZoneSelect",_zone_select))
	_zone_controls.append(_button(zone_box,"View nearby zones","ZoneNearby",_zone_nearby))
	_zone_controls.append(_button(zone_box,"Set first corner","ZoneFirst",_zone_capture))
	var zone_review_button:=_button(zone_box,"Review zone","ZoneReview",_zone_review)
	zone_review_button.tooltip_text="Review the opposite camera corner, or the selected existing zone."
	_zone_controls.append(zone_review_button)
	_zone_confirm=_button(zone_box,"Save reviewed zone","ZoneConfirm",_zone_commit);_zone_controls.append(_zone_confirm)
	_zone_delete=_button(zone_box,"Remove selected zone","ZoneDelete",_zone_erase);_zone_controls.append(_zone_delete)
	_zone_status=_label(zone_box,"Select a category and first corner.")
	tabs.set_tab_hidden(tabs.get_tab_idx_from_control(zone_scroll),not _zone_provider.is_valid())
	tabs.tab_changed.connect(func(_i):
		_forget_quote();_zone_invalidate("Select or review a zone here.");coverage_changed.emit({}))
	_zone_update()
	set_process(true)
func _session():
	return _session_provider.call() if _session_provider.is_valid() else null
func _sync_owner()->bool:
	var session=_session()
	var revision:=int(session.construction.view_binding_revision()) if session!=null and session.ready and session.construction!=null else -1
	if session!=_bound_session or revision!=_owner_revision:
		_bound_session=session;_owner_revision=revision;_reset()
	return session!=null and session.ready and revision>=0
func _point()->Array:
	if not _point_provider.is_valid():return []
	var value:Variant=_point_provider.call()
	if value is Array and value.size()==2:return value.duplicate()
	return []
## `area` is the safe UI root's usable viewport. Keep a nonmodal camera
## lane visible on the left; all long content scrolls, even at 640×320.
func layout_for_viewport(area:Vector2)->void:
	if not area.is_finite() or area.x<=0 or area.y<=0:return
	_layout_area=area
	_apply_layout()
	call_deferred("_apply_layout")
func _apply_layout()->void:
	var area:=_layout_area
	if area==Vector2.ZERO:return
	var width:=minf(380.0,maxf(272.0,area.x*.43))
	width=minf(width,maxf(120.0,area.x-12.0))
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position=Vector2(maxf(0.0,area.x-width-6.0),minf(54.0,area.y*.17))
	_layout_size=Vector2(width,maxf(160.0,area.y-position.y-minf(62.0,area.y*.19)))
	# Godot's logical canvas can be scaled down on narrow phones. Match
	# the HUD's actual 48-pixel touch target, not a fixed logical height.
	var scale:=1.0
	var canvas:=get_parent() as Control
	# Standalone layout/test callers can supply a logical area that is not
	# their actual viewport. Only the real matching canvas applies stretch.
	if is_instance_valid(canvas) and canvas.size.is_equal_approx(area):
		var actual_scale:=Geometry.window_from_local(canvas).y.length()
		if is_finite(actual_scale) and actual_scale>=.25:scale=actual_scale
	var touch:=maxf(48.0,ceilf(48.0/scale))
	for control in [_copy_first,_copy_second,_rotate,_review,_confirm,_accept,_overlay_refresh,_overlay_mode,_condition_picker,_condition_open,_utility_button,_sewer_action,find_child("PlanningClose",true,false),find_child("PlanningClear",true,false)]:
		if is_instance_valid(control):control.custom_minimum_size.y=touch
	for control in _zone_controls:
		if is_instance_valid(control):control.custom_minimum_size.y=touch
	if is_instance_valid(_zone_kind):
		_zone_kind.get_popup().add_theme_constant_override("v_separation",ceili(touch))
	var tabs:=find_child("PlanningTabs",true,false) as TabContainer
	if is_instance_valid(tabs):tabs.get_tab_bar().custom_minimum_size.y=touch
	size=_layout_size

func open_for_world()->void:
	if not _built:_build()
	_sync_owner();show();_update_buttons();call_deferred("_apply_layout")
func close_panel()->void:
	_clear_overlay_cells("Select a layer and inspect the current camera area.")
	hide();_forget_quote();_zone_invalidate("");coverage_changed.emit({});closed.emit()
func _forget_quote()->void:
	_request={};_quote={};_elapsed=0.0;_quoted_day=-1
	if is_instance_valid(_accept):_accept.set_pressed_no_signal(false)
	quote_changed.emit({})
func _clear_condition_picker()->void:
	_condition_ids.clear()
	if is_instance_valid(_condition_picker):_condition_picker.clear();_condition_picker.hide()
	if is_instance_valid(_condition_open):_condition_open.disabled=true;_condition_open.hide()
func _clear_overlay_cells(message:String)->void:
	_utility_day=-1
	_sewer_order.clear()
	if is_instance_valid(_sewer_action):_sewer_action.hide()
	if is_instance_valid(_utility_summary):_utility_summary.text="Inspect local utilities."
	_dated_inspected_day=-1;_clear_condition_picker()
	if is_instance_valid(_overlay_summary):_overlay_summary.text=message
	for cell in _overlay_cells:cell.color=Color("#52605d")
func _reset()->void:
	_first=[];_layout={};_rotation=0;_forget_quote();_zone_reset()
	if is_instance_valid(_status):_status.text="Select the first corner.";_bill.text=""
	coverage_changed.emit({})
	_clear_overlay_cells("Select a layer and inspect the current camera area.")
	_update_buttons()
func _update_buttons()->void:
	if not _built or not is_instance_valid(_confirm):return
	var available:bool=_bound_session!=null and _bound_session.ready
	_copy_first.disabled=not available;_copy_second.disabled=not available or _first.is_empty()
	_rotate.disabled=_layout.is_empty();_rotate.text="Rotate: %d°"%_rotation
	_review.disabled=not available or _layout.is_empty();_accept.visible=bool(_quote.get("conditional",false))
	_confirm.disabled=not bool(_quote.get("ok",false)) or (_accept.visible and not _accept.button_pressed)
func _capture_first()->void:
	if not _sync_owner():return
	_first=_point();_layout={};_forget_quote();_bill.text=""
	_status.text="First corner captured. Move to the opposite corner." if not _first.is_empty() else "No valid map center."
	_update_buttons()
func _capture_second()->void:
	if not _sync_owner() or _first.is_empty():return
	var day:int=_bound_session.construction.current_day();var r:Dictionary=_bound_session.blueprint_copy(_first,_point(),day)
	_layout=r.get("layout",{});_forget_quote();_rotation=0
	_status.text=str(r.get("reason","Copy failed."));_bill.text=""
	_update_buttons()
func _change_rotation()->void:
	_rotation=posmod(_rotation+90,360);_forget_quote();_status.text="Rotation changed. Review destination again.";_bill.text="";_update_buttons()
func _review_destination()->void:
	if not _sync_owner() or _layout.is_empty():return
	var anchor:=_point()
	if anchor.is_empty():_status.text="No map position.";return
	_request={"layout":_layout.duplicate(true),"anchor":anchor,"rotation":_rotation}
	_quoted_day=_bound_session.construction.current_day();_accept.set_pressed_no_signal(false);_review_current()
func _review_current()->void:
	if _request.is_empty() or _bound_session==null:return
	_quote=_bound_session.blueprint_quote(_request,_quoted_day)
	_status.text=str(_quote.get("reason","Review unavailable."));_render_bill();_update_buttons();quote_changed.emit(_quote.duplicate(true))
func _render_bill()->void:
	if _quote.get("rows",[]).is_empty():_bill.text="";return
	var lines:Array[String]=["%d plans · %d × %d tiles · %d crew-hours (base)"%[int(_quote.get("count",0)),int(_quote.get("width",0)),int(_quote.get("depth",0)),int(_quote.get("labor_hours",0))]]
	for row in _quote.rows:
		var notes:Array=[];notes.append_array(row.get("blockers",[]));notes.append_array(row.get("cautions",[]))
		lines.append("%s — %s%s"%[str(row.name),str(row.status)," · "+"; ".join(notes) if not notes.is_empty() else ""])
	var ids:Array=_quote.get("materials",{}).keys();ids.sort()
	lines.append("Materials: required / available / missing")
	for id in ids:lines.append("%s: %d / %d / %d"%[str(id).replace("_"," "),int(_quote.materials[id]),int(_quote.available[id]),int(_quote.shortage.get(id,0))])
	_bill.text="\n".join(lines)
func _confirm_paste()->void:
	if not _sync_owner() or _confirm.disabled:return
	var raw:Dictionary={"api":1,"action":"paste_blueprint","request":_request.duplicate(true),"token":str(_quote.get("token","")),"accept_conditional":_accept.button_pressed}
	var result:Dictionary=_dispatch.call(raw,_quoted_day) if _dispatch.is_valid() else _bound_session.command(raw,_quoted_day)
	_forget_quote();_bill.text=""
	_status.text=str(result.get("reason","Placement rejected."))
	if result.get("planned_ids",[]) is Array and not result.get("planned_ids",[]).is_empty():_bill.text="Accepted: "+", ".join(result.planned_ids)
	_update_buttons()
func _open_condition_site()->void:
	if not visible or not _sync_owner() or _overlay_mode.selected!=Coverage.MODES.find("condition") or not _condition_open.visible or _condition_open.disabled:return
	var selected:=_condition_picker.selected
	if selected<0 or selected>=_condition_ids.size():return
	var id:String=str(_condition_ids[selected])
	var day:int=_bound_session.construction.current_day()
	if day!=_dated_inspected_day:_refresh_overlay();return
	# Fresh live owner query; no repair is scheduled by navigation.
	var latest:Dictionary=_bound_session.planning_coverage(_point(),"condition",day)
	if not latest.ok or not latest.sites.any(func(row):return str(row.id)==id):_refresh_overlay();return
	maintenance_site_requested.emit(id)

func _inspect_utilities()->void:
	if not _sync_owner():return
	var day:int=_bound_session.construction.current_day()
	var report:=Utilities.read(_bound_session,_point(),day)
	_utility_summary.text=Utilities.caption(report)
	_utility_day=day
	_sewer_action.hide()
	_sewer_order.clear()
	if not report.ok or _bound_session.sewer==null:return
	var net=_bound_session.sewer
	if not net.route.is_empty():
		var state:String="Retired" if net.retired() else ("Draining" if net.drain_day>=0 else "Connected")
		_utility_summary.text+="\n%s · Lift %d · Raw %d · Treated %d · Last outflow %d"%[state,net.buffers[0],net.buffers[1],net.buffers[2],net.view().last.get("outflow",0)]
		_utility_summary.text+="\nOnly these installed endpoints may be demolished after full drainage and permanent retirement; ordinary researched stage salvage, no pipe refund."
		if net.exhausted():
			_utility_summary.text+="\nHistory retained; route retired." if net.retired() else "\nIntake automatically closed at history limit; retained wastewater drains when route is ready."
			return
		if net.drain_day>=0:return
		_sewer_order={"api":1,"action":"disconnect_sewer"}
		_sewer_action.text="Retire permanently · drain first"
	else:
		var q:Dictionary=report.sewer.get("route",{})
		if not q.get("ok",false) or not net.eligible(_bound_session.research,day):return
		_utility_summary.text+="\nOne lifetime route · %s → %s → %s"%[q.source,q.lift,q.yard]
		_utility_summary.text+="\nOnly these installed endpoints may be demolished after full drainage and permanent retirement; ordinary researched stage salvage, no pipe refund."
		_sewer_order={"api":1,"action":"install_sewer","source":q.source,"lift":q.lift,"yard":q.yard}
		_sewer_action.text="Install · spend %d pipes"%q.pipe_units
	_sewer_action.show()

func _apply_sewer()->void:
	if not _sync_owner() or _sewer_order.is_empty() or _utility_day!=_bound_session.construction.current_day():return
	var result:Dictionary=_dispatch.call(_sewer_order.duplicate(),_utility_day) if _dispatch.is_valid() else _bound_session.command(_sewer_order.duplicate(),_utility_day)
	_inspect_utilities()
	if not result.ok:_utility_summary.text+="\n"+str(result.reason)

func _refresh_overlay()->void:
	if not _sync_owner():return
	if not _request.is_empty():_forget_quote();_update_buttons()
	var mode:String=Coverage.MODES[_overlay_mode.selected];var point:=_point();var day:int=_bound_session.construction.current_day()
	_dated_inspected_day=-1;_clear_condition_picker()
	var data:Dictionary=_bound_session.planning_coverage(point,mode,day)
	if not data.ok:_clear_overlay_cells(str(data.reason));coverage_changed.emit({});return
	var palette:=[Color("#53605d"),Color("#b87765"),Color("#d1ad68"),Color("#5da88c")]
	if mode=="bottlenecks":palette=[Color("#53605d"),Color("#5da88c"),Color("#d1ad68"),Color("#b87765")]
	for i in _overlay_cells.size():
		var cell:Dictionary=data.cells[i];_overlay_cells[i].color=Color("#292f36") if cell.outside else palette[clampi(int(cell.grade),0,3)]
	var legend:="Gray: none · red: not operational · amber: no daily evidence · green: stock/staff/visits" if mode!="bottlenecks" else "Gray: none · green: active · amber: crew/repair delay · red: missing material"
	if mode=="water":legend="Gray: outside manual reach · red: unavailable structure · amber: no liquid action · green: eligible manual action"
	if mode=="routes":legend="Gray: no route · red: unusable or unfinished · amber: isolated · green: connected"
	if mode=="frontage":legend="Gray: no maintained site · red: no maintained route nearby · amber: nearby route · green: shared edge"
	if mode in ["heat","cool"]:legend="Gray: no eligible radius · red: planned/blocked · amber: no active service · green: active today (limited capacity)"
	if mode=="housing":legend="Gray: no tile shelter · red: unavailable · amber: outside settlement · green: eligible beds"
	if mode=="condition":legend="Gray: no completed structure · red: unavailable or repair · amber: worn at/below 50% · green: above 50%"
	if mode=="development":legend="Gray: outside · red: terrain prohibited or route surface · amber: missing access or conditional ground · green: suitable with nearby road and service"
	var lines:Array[String]=["Day %d · 9 × 9 cells, %dm each · %d nearby sites"%[day,int(data.cell_m),int(data.site_count)],"Center cell = camera. "+legend,str(data.scope),str(data.reason)]
	for key in data.summary:
		if data.summary[key] is Array:
			for row in data.summary[key]:lines.append("%s: missing %d now, %d total"%[row.id,row.missing_now,row.missing_total])
		else:lines.append("%s: %s"%[str(key).replace("_"," "),str(data.summary[key])])
	if mode=="condition":
		# Prioritize structurally unavailable then lowest current condition
		# among the owner's bounded 128 local rows, stable ID tie-break.
		var ordered:Array=data.sites.duplicate()
		ordered.sort_custom(func(a,b):return int(a.severity)<int(b.severity) if a.severity!=b.severity else int(a.condition)<int(b.condition) if a.condition!=b.condition else str(a.id)<str(b.id))
		for site in ordered.slice(0,16):
			_condition_ids.append(str(site.id))
			_condition_picker.add_item("%s · %.1f%%"%[str(site.name).left(42),float(site.condition)/100.0])
		_condition_picker.visible=not _condition_ids.is_empty();_condition_open.visible=_condition_picker.visible
		_condition_open.disabled=_condition_ids.is_empty()
		if not _condition_ids.is_empty():_condition_picker.select(0)
		# List the same urgent sites first, without modifying owner output.
		data.sites=ordered
	for row in data.sites.slice(0,12):
		var detail:=" · %d maintained adjacent"%int(row.maintained_neighbors) if mode=="routes" else " · "+str(row.blocker) if not str(row.get("blocker","")).is_empty() else ""
		if mode=="water":
			var v:Dictionary=row.water_access
			var held:=int(v.get("remaining",v.get("stored",0)))
			detail=" · %d / %d raw units held · %.0fm from camera (%.0fm reach)"%[held,int(v.capacity),float(row.camera_distance_m),float(v.reach_m)]
			if v.kind=="raw_water_tank":detail+=" · %d incoming · %d eligible whole lots"%[int(v.in_transit),int(v.withdrawable_lots)]
			if bool(v.ready):
				detail+=" · %d-unit %s %s"%[int(row.evidence),"collection" if v.kind=="rain_basin" else "largest withdrawal","eligible here" if row.camera_ready else "eligible within reach"]
			else:detail+=" · "+str(v.reason)
			if int(row.water_workers_today)>0:
				detail+=" · %d actual workers collected %d today"%[int(row.water_workers_today),int(row.water_collected_today)]
				if not row.water_worker_names.is_empty():detail+=": "+", ".join(row.water_worker_names)+(" +%d more"%(int(row.water_workers_today)-row.water_worker_names.size()) if int(row.water_workers_today)>row.water_worker_names.size() else "")
		if mode=="frontage":
			detail=" · %dm shared edge with %s"%[int(row.shared_edge_m),str(row.route_id)] if int(row.severity)==3 else " · %.1fm geometric gap to %s"%[float(row.gap_m),str(row.route_id)] if int(row.severity)==2 else " · no maintained tile route within %dm"%int(data.summary.proximity_limit_m)
		if mode in ["heat","cool"]:
			var v:Dictionary=row.thermal
			detail=" · %sm radius · %s°C relief · max %d people · %s"%[str(v.radius_m),str(absf(float(v.delta_c))),int(v.capacity),"%d served today"%int(v.get("served",0)) if v.active else "inactive today" if int(row.severity)==2 else "planned/blocked"]
			if not str(v.get("resource","")).is_empty():detail+=" · %d %s paid today"%[int(v.units),str(v.resource).replace("_"," ")] if v.funded else " · no current fuel receipt"
			else:detail+=" · passive (no fuel)"
		if mode=="housing":
			var h:Dictionary=row.housing
			detail=" · %d nominal beds · %s · %.1fm from camp · %s"%[int(h.capacity),"%.1f%% condition"%(float(h.condition)/100.0) if row.status in ["complete","repairing"] else "construction pending",float(h.distance_m),"eligible" if h.eligible else "outside radius" if h.operational else "unavailable"]
			if h.eligible and h.has("assigned_names"):
				if h.get("interim",false):detail+=" · interim beds · permanent homes take priority"
				if h.get("courtyard",false):detail+=" · spare beds open to elder volunteers"
				detail+=" · family spaces %d/%d · %d beds reserved for births"%[h.family_count,h.family_slots,h.reserved_births]
				if not h.assigned_names.is_empty():
					detail+=" · %d registered · beds for "%int(h.get("registered",0))+", ".join(h.assigned_names.slice(0,6))
					if h.assigned_names.size()>6:detail+=" and %d others"%(h.assigned_names.size()-6)
			if int(data.summary.daily_location_observations)==0:detail+=" · no daily observations yet"
			else:
				detail+=" · %d observed at home (%d cold, %d comfortable, %d hot)"%[int(h.observed),int(h.cold),int(h.comfortable),int(h.hot)]
				if not h.observed_names.is_empty():detail+=" · "+", ".join(h.observed_names)+(" +%d more"%(int(h.observed)-h.observed_names.size()) if int(h.observed)>h.observed_names.size() else "")
				if int(h.prior_location_observations)>0:detail+=" · %d earlier observations at previous site"%int(h.prior_location_observations)
		if mode=="condition":
			detail=" · %.1f%% condition · %.2f percentage points wear/day%s"%[float(row.condition)/100.0,float(row.wear_per_day)/100.0," (conditional site)" if row.conditional_site else ""]
			if row.status=="repairing":
				detail+=" · repair %d / %d crew-hours%s"%[int(row.repair_hours_done),int(row.repair_hours)," · materials reserved" if row.repair_materials_reserved else ""]
			elif row.days_to_threshold==0:detail+=" · already below structural threshold"
			else:detail+=" · estimated %d days to closure at unchanged wear"%int(row.days_to_threshold)
			if not row.repair_materials.is_empty():
				detail+=" · paid repair needs "
				var bill:Array[String]=[]
				for resource in row.repair_materials:bill.append("%s ×%d"%[str(resource).replace("_"," "),int(row.repair_materials[resource])])
				detail+=", ".join(bill)
				if not row.shortage.is_empty():
					var short:Array[String]=[]
					for resource in row.shortage:short.append("%s ×%d"%[str(resource).replace("_"," "),int(row.shortage[resource])])
					detail+=" · missing "+", ".join(short)
			if not str(row.blocker).is_empty():detail+=" · "+str(row.blocker).replace("_"," ")
		lines.append("%s • %s%s"%[row.name,row.status,detail])
	_overlay_summary.text="\n".join(lines)
	if mode in ["water","heat","cool","housing","condition","development"]:_dated_inspected_day=day
	coverage_changed.emit(data.duplicate(true))
func _zone_owner():
	return _zone_provider.call() if _zone_provider.is_valid() else null
func _zone_context()->bool:
	return visible and _sync_owner() and _zone_owner()!=null and not _point().is_empty() and _bound_session.synchronized(int(_bound_session.construction.current_day()))
func _zone_update()->void:
	if is_instance_valid(_zone_confirm):_zone_confirm.disabled=not bool(_zone_quote.get("ok",false))
	if is_instance_valid(_zone_delete):_zone_delete.disabled=_zone_selected==0
func _zone_invalidate(message:String)->void:
	_zone_quote={}
	if not message.is_empty() and is_instance_valid(_zone_status):_zone_status.text=message
	quote_changed.emit({})
	_zone_update()
func _zone_reset()->void:
	_zone_selected=0;_zone_first=[];_zone_invalidate("Select a category and first corner.")
func _zone_marker(row:Dictionary)->void:
	if row.has("lat"):quote_changed.emit({"rows":[row]})
func _zone_select()->void:
	if not _zone_context():return
	var row:Dictionary=_zone_owner().at_point(_bound_session.world,_point())
	if row.is_empty():_zone_reset();_zone_status.text="No zone under the camera.";return
	_zone_selected=int(row.id);_zone_first=[]
	_zone_kind.select(Zones.TYPES.find(str(row.kind)))
	_zone_invalidate("Zone %d · %s · %d × %d tiles. Change category, review current, set new corners, or remove."%[row.id,str(row.kind).capitalize(),row.tiles.width,row.tiles.depth])
	var geo:Array=_bound_session.world.from_global_meters(float(row.tiles.x)+float(row.tiles.width)*.5,float(row.tiles.z)+float(row.tiles.depth)*.5)
	_zone_marker({"lat":float(geo[0]),"lon":float(geo[1]),"width_m":row.tiles.width,"depth_m":row.tiles.depth,"orientation_deg":0,"status":"pending","zone_kind":row.kind})
func _zone_nearby()->void:
	if not _zone_context():return
	var rows:Array=_zone_owner().nearby(_bound_session.world,_point())
	_zone_invalidate("Showing %d nearest zones within 200m (maximum 24). Green housing · blue commerce · ochre industry · violet office · teal municipal."%rows.size())
	if not rows.is_empty():quote_changed.emit({"rows":rows})
func _zone_capture()->void:
	if not _zone_context():return
	_zone_first=_point()
	_zone_invalidate("First corner captured. Move the camera to the opposite corner.")
func _zone_review()->void:
	if not _zone_context():return
	var rect:Dictionary={}
	if not _zone_first.is_empty():rect=Zones.rect_points(_bound_session.world,_zone_first,_point())
	elif _zone_selected>0:rect=_zone_owner().record(_zone_selected).get("tiles",{})
	if rect.is_empty():_zone_invalidate("Choose valid corners within 1–32 tiles per side.");return
	_zone_quote=_zone_owner().quote(_bound_session.world,_bound_session.construction,int(_bound_session.construction.current_day()),Zones.TYPES[maxi(0,_zone_kind.selected)],rect,_zone_selected)
	_zone_status.text=str(_zone_quote.get("reason","Zone review unavailable."))
	_zone_update()
	_zone_marker(_zone_quote)
func _zone_commit()->void:
	if not _zone_context() or _zone_confirm.disabled:return
	var result:Dictionary=_zone_owner().commit(_bound_session.world,_bound_session.construction,int(_bound_session.construction.current_day()),_zone_quote)
	if result.get("ok",false):
		_zone_selected=int(result.id);_zone_first=[]
	_zone_invalidate(str(result.get("reason","Zone not saved.")))
func _zone_erase()->void:
	if not _zone_context() or _zone_selected<=0:return
	var id:=_zone_selected
	var removed:bool=_zone_owner().erase(id)
	_zone_reset()
	_zone_status.text="Zone %d removed. Construction is unchanged."%id if removed else "Zone already removed."
func _process(delta:float)->void:
	if not visible or not _built:return
	if _utility_day>=0 and _bound_session!=null and int(_bound_session.construction.current_day())!=_utility_day:
		_sewer_action.hide();_sewer_order.clear();_utility_day=-1;_utility_summary.text="Calendar changed. Inspect utility readiness again."
	# The first TabContainer minimum-size pass may grow the window before
	# its scroll children settle. Restore the safe viewport dimensions.
	if _layout_size!=Vector2.ZERO and (size.x>_layout_size.x+.5 or size.y>_layout_size.y+.5):_apply_layout()
	if not _sync_owner():return
	if _dated_inspected_day>=0 and int(_bound_session.construction.current_day())!=_dated_inspected_day:
		_clear_overlay_cells("Calendar changed. Inspect the current area again.");coverage_changed.emit({})
	if not _zone_quote.is_empty() and int(_bound_session.construction.current_day())!=int(_zone_quote.get("day",-1)):
		_zone_invalidate("Calendar changed. Review zoning again.")
	if _request.is_empty():return
	if int(_bound_session.construction.current_day())!=_quoted_day:
		_forget_quote();_status.text="Calendar changed. Review destination again.";_update_buttons();return
	if not bool(_quote.get("pending",false)):return
	_elapsed+=delta
	if _elapsed>=.8:_elapsed=0.0;_review_current()
