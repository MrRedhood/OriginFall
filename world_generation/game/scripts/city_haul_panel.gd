extends PanelContainer
## Touch-only presentation of the same local and regional haul authority. Provider and
## quote callbacks never mutate the world. The command dispatcher is the
## sole write path and supplies trusted actor/time/context itself.
signal closed
const ThemeUI=preload("res://game/ui/workbench_theme.gd")
const DeskStyle=preload("res://game/ui/compact_management_ui.gd")
const Assets=preload("res://game/scripts/city_haul_catalog.gd")
const Cache=preload("res://game/scripts/local_basket_storage.gd")
const MAX_ENDPOINTS:=64
const MAX_CARRIERS:=64
const MAX_LOTS:=128
const MAX_JOBS:=56 # 24 active plus 32 recent
const REACH_M:=160.0
var provider:Callable
var quote_provider:Callable
var dispatch:Callable
var panel_ready:=false
var depot_picker:OptionButton
var type_picker:OptionButton
var carrier_picker:OptionButton
var lot_picker:OptionButton
var destination_picker:OptionButton
var reserve_picker:OptionButton
var replenish_target_picker:OptionButton
var replenish_picker:OptionButton
var replenish_button:Button
var regional_fee_picker:OptionButton
var regional_replenish_button:Button
var remove_replenish_button:Button
var replenish_details:Label
var job_picker:OptionButton
var assemble_button:Button
var cancel_assembly_button:Button
var request_button:Button
var cancel_job_button:Button
var close_button:Button
var refresh_button:Button
var assembly_details:Label
var carrier_details:Label
var route_details:Label
var job_details:Label
var status_label:Label
var result_label:Label
var progress:ProgressBar
var _content:VBoxContainer
var _scroll:ScrollContainer
var _labels:Array[Label]=[]
var _state:Dictionary={}
var _haul:Dictionary={}
var _endpoints:Dictionary={}
var _carriers:Dictionary={}
var _jobs:Dictionary={}
var _rules:Dictionary={}
var _assembly_quote:Dictionary={}
var _request_quote:Dictionary={}
var _source:=""
var _selected_lots:Dictionary={}
var _busy:=false
var _built:=false

func _ready()->void:
	_build()

func bind(view_provider:Callable,quotes:Callable,command_dispatch:Callable)->void:
	provider=view_provider;quote_provider=quotes;dispatch=command_dispatch
	_build();refresh(true)

func open_panel()->void:
	_build();refresh(true);show()

func _label(text_value:String,heading:bool=false)->Label:
	if heading:
		var band:=DeskStyle.band(_content,text_value,"Transport")
		_labels.append(band);return band
	var label:=Label.new();label.text=text_value;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_content.add_child(label);_labels.append(label);return label

func _detail()->Label:
	var label:=DeskStyle.details(_content);_labels.append(label);return label

func _picker(node_name:String,caption:String)->OptionButton:
	_label(caption)
	var p:=OptionButton.new();p.name=node_name;p.clip_text=true;p.fit_to_longest_item=false
	p.custom_minimum_size.y=48;p.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_content.add_child(p);return p

func _button(node_name:String,caption:String,callback:Callable)->Button:
	var b:=Button.new();b.name=node_name;b.text=caption;b.clip_text=true;b.custom_minimum_size.y=48
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_content.add_child(b);b.pressed.connect(callback);return b

func _build()->void:
	if _built:return
	_built=true
	theme=ThemeUI.create_city();add_theme_stylebox_override("panel",ThemeUI.city_panel())
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",5);add_child(column)
	var header_panel:=PanelContainer.new();header_panel.add_theme_stylebox_override("panel",ThemeUI.box(Color("#285b57"),ThemeUI.CITY_BORDER,6,6,3));column.add_child(header_panel)
	var header:=HBoxContainer.new();header_panel.add_child(header)
	var heading:=Label.new();heading.text="Cargo & routes";heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL;heading.add_theme_font_size_override("font_size",18);heading.add_theme_color_override("font_color",ThemeUI.CITY_PAPER)
	heading.clip_text=true;heading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;header.add_child(heading)
	refresh_button=Button.new();refresh_button.name="HaulRefresh";refresh_button.text="Refresh";refresh_button.custom_minimum_size=Vector2(72,48);header.add_child(refresh_button);refresh_button.pressed.connect(func():refresh(true))
	close_button=Button.new();close_button.name="HaulClose";close_button.text="Close";close_button.custom_minimum_size=Vector2(64,48);header.add_child(close_button)
	close_button.pressed.connect(func():hide();closed.emit())
	result_label=Label.new();result_label.name="HaulResult";result_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	result_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.add_child(result_label);_labels.append(result_label);result_label.hide()
	_scroll=ScrollContainer.new();_scroll.name="HaulScroll";_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL;column.add_child(_scroll)
	_content=VBoxContainer.new();_content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;_content.add_theme_constant_override("separation",7);_scroll.add_child(_content)
	status_label=_detail();status_label.text="Complete a loading depot and assemble a carrier. Move nearby to send or recall cargo."
	_label("1. Assemble a carrier",true)
	depot_picker=_picker("HaulAssemblyDepot","Loading depot")
	type_picker=_picker("HaulCarrierType","Carrier type")
	for type in Assets.VEHICLES:
		var spec:=Assets.vehicle(type);type_picker.add_item(str(spec.name));type_picker.set_item_metadata(type_picker.item_count-1,type)
	type_picker.select(0)
	assembly_details=_detail()
	assemble_button=_button("HaulAssemble","Reserve materials & assemble",_assemble)
	_label("2. Owned carriers",true)
	carrier_picker=_picker("HaulOwnedCarrier","Carrier")
	carrier_details=_detail()
	cancel_assembly_button=_button("HaulCancelAssembly","Cancel unfinished assembly",_cancel_assembly)
	_label("3. Send an owned cargo lot",true)
	lot_picker=_picker("HaulSourceLot","Source lot · whole reserved material")
	destination_picker=_picker("HaulDestination","Receiving depot")
	reserve_picker=_picker("HaulRetainUnits","Keep at source · selected request")
	for amount in [0,1,5,10,20,25,50,75,100,150,200,250,320]:
		reserve_picker.add_item("No reserve floor" if amount==0 else "%d unlocked units"%amount)
		reserve_picker.set_item_metadata(reserve_picker.item_count-1,amount)
	reserve_picker.select(0)
	_label("Excludes committed cargo. Manual shipments check once; enabled routes reuse this floor. Does not prevent later withdrawals.")
	route_details=_detail()
	request_button=_button("HaulRequest","Reserve & request haul",_request)
	_label("4. Automatic storage replenishment",true)
	_label("Use the selected resource, source, destination and source floor. On later days local routes may queue several whole lots up to this target when paid idle carriers are at source. Each needs real named workers. No automatic empty return. Yards, markets and warehouses accept local cargo only. Market provisions are protected; automatic shipping out is unavailable. Regional depot rules require actual route and named cargo work; no OriginCoin toll.")
	replenish_target_picker=_picker("HaulReplenishTarget","Destination stock target")
	for target in [1,5,10,12,20,24,30,40,50,75,100,150,200,250,320]:
		replenish_target_picker.add_item("%d units"%target);replenish_target_picker.set_item_metadata(replenish_target_picker.item_count-1,target)
	replenish_target_picker.select(4)
	replenish_button=_button("HaulReplenishSet","Enable / update local route",_set_replenishment)
	regional_fee_picker=_picker("HaulRegionalFeeCap","Internal freight has no fee")
	for fee in range(1):
		regional_fee_picker.add_item("%d OriginCoin"%fee);regional_fee_picker.set_item_metadata(fee,fee)
	regional_fee_picker.select(0)
	regional_replenish_button=_button("HaulRegionalReplenishSet","Authorize / update regional route",_set_regional_replenishment)
	replenish_picker=_picker("HaulReplenishRules","Enabled routes")
	replenish_details=_detail()
	remove_replenish_button=_button("HaulReplenishRemove","Stop future automatic requests",_remove_replenishment)
	_label("5. Cargo progress",true)
	job_picker=_picker("HaulJobs","Active and recent jobs")
	job_details=_detail()
	progress=ProgressBar.new();progress.name="HaulProgress";progress.custom_minimum_size.y=14;progress.min_value=0;progress.max_value=100;DeskStyle.style_meter(progress);_content.add_child(progress)
	cancel_job_button=_button("HaulCancelJob","Cancel or return cargo",_cancel_job)
	depot_picker.item_selected.connect(func(_i):_review_assembly())
	type_picker.item_selected.connect(func(_i):_review_assembly())
	carrier_picker.item_selected.connect(func(_i):_review_carrier())
	lot_picker.item_selected.connect(func(_i):_review_request())
	destination_picker.item_selected.connect(func(_i):_review_request())
	reserve_picker.item_selected.connect(func(_i):_review_request())
	replenish_target_picker.item_selected.connect(func(_i):_review_request())
	job_picker.item_selected.connect(func(_i):_review_job())
	regional_fee_picker.item_selected.connect(func(_i):_review_request())
	replenish_picker.item_selected.connect(func(_i):_review_replenishment())
	assemble_button.disabled=true;request_button.disabled=true;cancel_assembly_button.disabled=true;cancel_job_button.disabled=true
	for action in [assemble_button,request_button,replenish_button,regional_replenish_button]:DeskStyle.primary(action)

func set_mobile_touch_style(height:float,font:int)->void:
	_build()
	for button in [depot_picker,type_picker,carrier_picker,lot_picker,destination_picker,reserve_picker,replenish_target_picker,regional_fee_picker,replenish_picker,job_picker,assemble_button,replenish_button,regional_replenish_button,remove_replenish_button,cancel_assembly_button,request_button,cancel_job_button,close_button,refresh_button]:
		button.custom_minimum_size.y=maxf(48.0,height);button.add_theme_font_size_override("font_size",font)
		if button is OptionButton:
			button.get_popup().add_theme_font_size_override("font_size",font)
			button.get_popup().add_theme_constant_override("v_separation",maxi(8,ceili(height-button.get_theme_font("font").get_height(font))))
	for label in _labels:label.add_theme_font_size_override("font_size",font)

func _id(picker:OptionButton)->String:
	if picker==null or picker.selected<0:return ""
	return str(picker.get_selected_metadata())

func _fill(picker:OptionButton,rows:Array,empty:String)->void:
	var old:=_id(picker)
	picker.clear()
	var selected:=0
	for row in rows:
		picker.add_item(str(row.label));picker.set_item_metadata(picker.item_count-1,str(row.id))
		if row.id==old:selected=picker.item_count-1
	if rows.is_empty():
		picker.add_item(empty);picker.set_item_metadata(0,"");picker.disabled=true
	else:picker.disabled=false
	picker.select(selected)

func _indexed(rows:Variant,limit:int)->Dictionary:
	var out:Dictionary={}
	if not rows is Array:return out
	for row in rows:
		if out.size()>=limit:break
		if not row is Dictionary or not row.get("id") is String or row.id.is_empty() or out.has(row.id):continue
		out[row.id]=row
	return out

func _endpoint_name(id:String)->String:
	if id.is_empty():return "Unknown endpoint"
	var r:Dictionary=_endpoints.get(id,{})
	return DeskStyle.named_reference(str(r.get("storage_name",r.get("name","Depot"))),id) if not r.is_empty() else DeskStyle.named_reference("Other storage site",id)

func _vehicle_name(row:Dictionary)->String:
	return str(Assets.vehicle(str(row.get("type",""))).get("name",row.get("type","Unknown carrier")))

func _resource_name(id:String)->String:
	var map:Variant=_state.get("resource_names",{})
	if map is Dictionary and map.has(id):return str(map[id])
	return id.replace("_"," ").capitalize()

func _status_text(value:String)->String:
	return value.replace("_"," ").capitalize()

func _endpoint_near(id:String)->bool:
	var row:Dictionary=_endpoints.get(id,{})
	return not row.is_empty() and float(row.get("distance_m",INF))<=REACH_M

func refresh(force:bool=false)->void:
	_build()
	var raw:Variant=provider.call() if provider.is_valid() else {}
	var next:Dictionary=raw if raw is Dictionary else {}
	if not force and next==_state:return
	_state=next.duplicate(true)
	_haul=_state.get("haul",_state)
	panel_ready=bool(_state.get("ok",not _state.is_empty())) and bool(_haul.get("ready",false))
	_endpoints=_indexed(_state.get("endpoints",[]),MAX_ENDPOINTS)
	_carriers=_indexed(_haul.get("vehicles",[]),MAX_CARRIERS)
	_jobs=_indexed(_haul.get("jobs",[]),MAX_JOBS)
	_rules=_indexed(_haul.get("replenishment",[]),16)
	var day:=int(_haul.get("day",0))
	status_label.text="Day %d · %d active cargo jobs. Whole owned lots only; no free materials or instant delivery."%[day,int(_haul.get("active_jobs",0))]
	if _haul.get("regional_enabled",false):status_label.text+=" Nearby storage sites use local shifts; dry interregional corridors connect the original depots only."
	if not panel_ready:status_label.text+="\n"+str(_state.get("reason","Wait for a completed logistics calendar and valid V2 settlement."))
	var endpoints:Array=[];var depots:=_endpoints.keys();depots.sort()
	for id in depots:
		var row:Dictionary=_endpoints[id]
		if Assets.can_assemble(str(row.get("definition_id",""))):endpoints.append({"id":id,"label":_endpoint_name(id)})
	_fill(depot_picker,endpoints,"No loading depot")
	var owned:Array=[];var keys:=_carriers.keys();keys.sort()
	for id in keys:
		var row:Dictionary=_carriers[id]
		if row.get("status")=="cancelled":continue
		owned.append({"id":id,"label":"%s · %s"%[DeskStyle.named_reference(_vehicle_name(row),str(id)),_status_text(str(row.get("status","")))]})
	_fill(carrier_picker,owned,"No owned carrier")
	var recent:Array=[]
	# Preserve authority's active-first + newest history ordering.
	for row in _jobs.values():recent.append({"id":row.id,"label":"%s · %s · %d %s"%[DeskStyle.named_reference("Delivery",str(row.id)),_status_text(str(row.get("status",""))),int(row.get("units",0)),_resource_name(str(row.get("resource","")))]})
	_fill(job_picker,recent,"No cargo job")
	var routes:Array=[]
	for row in _rules.values():
		routes.append({"id":row.id,"label":"%s · %s → %s"%[_resource_name(str(row.resource)),_endpoint_name(str(row.source)),_endpoint_name(str(row.destination))]})
	_fill(replenish_picker,routes,"No enabled route")
	_review_assembly();_review_carrier();_review_job();_review_replenishment()

func _read_quote(command:Dictionary)->Dictionary:
	if not panel_ready or _busy:return {"ok":false,"reason":"Wait for completed logistics calendar."}
	if not quote_provider.is_valid():return {"ok":false,"reason":"No trusted logistics quote provider."}
	var result:Variant=quote_provider.call(command.duplicate(true))
	return result if result is Dictionary else {"ok":false,"reason":"Logistics quote unavailable."}

func _assembly_command()->Dictionary:
	return {"action":"haul_assemble_quote","depot":_id(depot_picker),"type":_id(type_picker)}

func _review_assembly()->void:
	var spec:=Assets.vehicle(_id(type_picker))
	_assembly_quote={}
	assemble_button.disabled=true
	if spec.is_empty():
		assembly_details.text="Choose a supported carrier.";return
	var lines:Array[String]=["%s · %s · %d cargo units · %d workers per travel shift"%[spec.name,spec.era,spec.load,spec.crew],"%d actual assembly shifts · up to %d m per completed travel shift."%[spec.assembly_days,spec.travel_m],"Required owned materials:"]
	var materials:Array=spec.materials.keys();materials.sort()
	for id in materials:lines.append("%s × %d"%[_resource_name(id),int(spec.materials[id])])
	if _id(depot_picker).is_empty():
		lines.append("Build and complete a Footpath Loading Depot first.")
	else:
		_assembly_quote=_read_quote(_assembly_command())
		if bool(_assembly_quote.get("ok",false)):
			lines.append("Ready to reserve the displayed materials; assembly requires actual later worker shifts.")
			assemble_button.disabled=not dispatch.is_valid() or int(_assembly_quote.get("next_serial",0))<=0
		else:lines.append(str(_assembly_quote.get("reason","Assembly unavailable.")))
	assembly_details.text="\n".join(lines)

func _review_carrier()->void:
	var carrier:Dictionary=_carriers.get(_id(carrier_picker),{})
	_source=""
	cancel_assembly_button.disabled=true
	var lot_rows:Array=[];var destinations:Array=[]
	_selected_lots={}
	if carrier.is_empty():carrier_details.text="No owned carrier. Assemble a paid carrier at a completed loading depot."
	else:
		var spec:=Assets.vehicle(str(carrier.get("type","")))
		var state:=str(carrier.get("status",""))
		carrier_details.text="%s · %s\nLocation: %s"%[_vehicle_name(carrier),_status_text(state),_endpoint_name(str(carrier.get("location","")))]
		if state=="assembling":
			carrier_details.text+="\nAssembly %d / %d completed shifts. Materials remain reserved until assembly or cancellation."%[int(carrier.get("assembly_steps",0)),int(spec.get("assembly_days",0))]
			cancel_assembly_button.disabled=not panel_ready or not dispatch.is_valid() or not _endpoint_near(str(carrier.get("depot","")))
		elif state=="ready":
			if not str(carrier.get("active_job","")).is_empty():carrier_details.text+="\nBusy with "+DeskStyle.named_reference("delivery",str(carrier.active_job))
			else:
				_source=str(carrier.get("location",""))
				carrier_details.text+="\nIdle · whole-load capacity %d units."%int(spec.get("load",0))
				var source:Dictionary=_endpoints.get(_source,{})
				for lot in source.get("lots",[]):
					if _selected_lots.size()>=MAX_LOTS:break
					if not lot is Dictionary or not lot.get("id") is String or lot.id.is_empty() or bool(lot.get("haul_locked",false)) or int(lot.get("units",0))<=0 or int(lot.units)>int(spec.get("load",0)) or not Cache.haul_source_resource_allowed(str(source.get("definition_id","")),str(lot.get("resource",""))):continue
					_selected_lots[lot.id]=lot
					lot_rows.append({"id":lot.id,"label":"%s · %d stored units · lot %d"%[str(lot.get("name",_resource_name(str(lot.resource)))),int(lot.units),lot_rows.size()+1]})
				var endpoint_ids:=_endpoints.keys();endpoint_ids.sort()
				for id in endpoint_ids:
					var r:Dictionary=_endpoints[id]
					if id==_source or not Cache.haul_endpoint_supported(str(r.get("definition_id",""))):continue
					var free:=maxi(0,int(r.get("capacity",0))-int(r.get("used",0))-int(r.get("incoming",0)))
					destinations.append({"id":id,"label":"%s · %d free units%s"%[_endpoint_name(id),free," · %.1f km away"%(float(r.distance_m)/1000.0) if float(r.get("distance_m",0))>REACH_M else ""]})
	cancel_assembly_button.visible=not carrier.is_empty() and carrier.get("status")=="assembling"
	_fill(lot_picker,lot_rows,"No unreserved compatible whole lot")
	_fill(destination_picker,destinations,"No other cargo endpoint")
	_review_request()

func _haul_command()->Dictionary:
	var command:Dictionary={"action":"haul_request_quote","source":_source,"destination":_id(destination_picker),"lot_id":_id(lot_picker),"vehicle_id":_id(carrier_picker)}
	var floor_units:int=int(reserve_picker.get_selected_metadata())
	if floor_units>0:command["retain_units"]=floor_units
	return command

func _review_request()->void:
	_request_quote={};request_button.disabled=true
	replenish_button.disabled=true;regional_replenish_button.disabled=true
	if _source.is_empty():
		route_details.text="Choose an idle assembled carrier at an actual storage endpoint.";return
	if not _endpoint_near(_source):
		route_details.text="Move within 160 m of the carrier's actual location: %s."%_endpoint_name(_source);return
	var lot:Dictionary=_selected_lots.get(_id(lot_picker),{})
	if lot.is_empty():
		route_details.text="Store an owned whole cargo lot at %s. Locked lots or loads above carrier capacity cannot be sent."%_endpoint_name(_source);return
	if _id(destination_picker).is_empty():
		route_details.text="Choose another completed receiving storage endpoint. Only the original depots support regional freight.";return
	var source_site:Dictionary=_endpoints.get(_source,{})
	var destination_site:Dictionary=_endpoints.get(_id(destination_picker),{})
	var automatic_source:=Cache.haul_automatic_source_allowed(str(source_site.get("definition_id","")))
	var valid_limits:=int(replenish_target_picker.get_selected_metadata())<=int(destination_site.get("capacity",0)) and int(reserve_picker.get_selected_metadata())<=int(source_site.get("capacity",0))
	replenish_button.disabled=not panel_ready or not dispatch.is_valid() or not _endpoint_near(_id(destination_picker)) or not automatic_source or not valid_limits
	_request_quote=_read_quote(_haul_command())
	var text_value:="%d %s · source %s\nWhole stored lot %d\nDestination: %s"%[int(lot.units),str(lot.get("name",_resource_name(str(lot.resource)))),_endpoint_name(_source),lot_picker.selected+1,_endpoint_name(_id(destination_picker))]
	if bool(_request_quote.get("ok",false)):
		if _request_quote.has("retained_after"):
			text_value+="\nAfter reservation: %d unlocked units of this resource remain at source."%int(_request_quote.retained_after)
		if _request_quote.has("regional"):
			replenish_button.disabled=true
			var route:Dictionary=_request_quote.regional
			regional_replenish_button.disabled=not dispatch.is_valid() or int(route.fee_amount)>int(regional_fee_picker.get_selected_metadata()) or not valid_limits or not automatic_source
			text_value+="\nRegional caravan · %.2f km · regions %d → %d. %d named workers per shift · at least %d game days; storms and worker shortages can delay."%[float(_request_quote.distance_m)/1000.0,int(route.source_region),int(route.destination_region),int(_request_quote.workers),int(_request_quote.required_shifts)]
			text_value+="\nEstimated spoilage %d units in uninterrupted travel; waiting and physical return may increase loss. Destination and return capacity remain reserved until settlement."%int(_request_quote.estimated_loss)
			text_value+="\nNo internal OriginCoin toll; real carrier, crew, stored cargo and travel still required."
		else:
			text_value+="\n%d m · %d named workers per shift · at least %d completed travel shifts. Source lot and receiving capacity are reserved; no stock arrives until actual delivery."%[int(_request_quote.get("distance_m",0)),int(_request_quote.get("workers",0)),int(_request_quote.get("required_shifts",0))]
		request_button.disabled=not dispatch.is_valid() or int(_request_quote.get("next_serial",0))<=0
	else:text_value+="\n"+str(_request_quote.get("reason","Route unavailable."))
	if not automatic_source:text_value+="\nStarter market preserves its local ration service; automatic outgoing replenishment is unavailable."
	if not valid_limits:text_value+="\nReplenishment target and retained floor must fit actual endpoint capacities."
	route_details.text=text_value

func _review_replenishment()->void:
	var row:Dictionary=_rules.get(_id(replenish_picker),{})
	remove_replenish_button.disabled=not panel_ready or not dispatch.is_valid() or row.is_empty()
	if row.is_empty():
		replenish_details.text="No enabled route.";return
	replenish_details.text="%s · %s → %s\nRetain %d at source, target %d at destination. Currently %d unlocked at source, %d unlocked at destination, %d incoming."%[_resource_name(str(row.resource)),_endpoint_name(str(row.source)),_endpoint_name(str(row.destination)),int(row.retain),int(row.target),int(row.source_available),int(row.destination_available),int(row.incoming)]
	if row.has("fee_cap"):replenish_details.text+="\nRegional route · no currency fee or automatic empty returns."
	if int(row.destination_available)+int(row.incoming)>=int(row.target):replenish_details.text+="\nTarget already covered; no new automatic request."
	elif row.get("filter_blocked",false):replenish_details.text+="\nWaiting: destination incoming filter excludes this resource."
	elif int(row.source_available)<=int(row.retain):replenish_details.text+="\nWaiting for more source stock."
	else:replenish_details.text+="\nWaiting for an eligible whole lot, dry route and idle actual carrier at source."

func _set_replenishment()->void:
	if replenish_button.disabled:return
	var lot:Dictionary=_selected_lots.get(_id(lot_picker),{})
	if lot.is_empty():return
	_submit({"api":1,"action":"haul_replenish_set","source":_source,"destination":_id(destination_picker),"resource":str(lot.resource),"target":int(replenish_target_picker.get_selected_metadata()),"retain":int(reserve_picker.get_selected_metadata())})

func _set_regional_replenishment()->void:
	if regional_replenish_button.disabled:return
	var lot:Dictionary=_selected_lots.get(_id(lot_picker),{})
	if lot.is_empty():return
	_submit({"api":1,"action":"haul_regional_replenish_set","source":_source,"destination":_id(destination_picker),"resource":str(lot.resource),"target":int(replenish_target_picker.get_selected_metadata()),"retain":int(reserve_picker.get_selected_metadata()),"fee_cap":int(regional_fee_picker.get_selected_metadata())})

func _remove_replenishment()->void:
	if remove_replenish_button.disabled:return
	_submit({"api":1,"action":"haul_replenish_remove","rule_id":_id(replenish_picker)})

func _review_job()->void:
	var job:Dictionary=_jobs.get(_id(job_picker),{})
	cancel_job_button.disabled=true
	if job.is_empty():
		job_details.text="No cargo job. Calendar progress and delivery receipts appear here.";progress.value=0;progress.hide();return
	progress.show()
	var state:=str(job.get("status",""))
	var travel:=maxi(1,int(job.get("distance_m",1)))
	var moved:=clampi(int(job.get("progress_m",0)),0,travel)
	progress.value=100.0*float(moved)/float(travel)
	var carrier_id:=str(job.get("vehicle_id",""))
	var vehicle:Dictionary=_carriers.get(carrier_id,{})
	var carrier_caption:=DeskStyle.named_reference(_vehicle_name(vehicle) if not vehicle.is_empty() else "Carrier",carrier_id)
	job_details.text="%s · %s\n%s × %d · %s\nFrom %s\nTo %s\n%d / %d m from source · %d outbound shifts · %d return shifts"%[DeskStyle.named_reference("Delivery",str(job.id)),_status_text(state),_resource_name(str(job.get("resource",""))),int(job.get("units",0)),carrier_caption,_endpoint_name(str(job.get("source",""))),_endpoint_name(str(job.get("destination",""))),moved,travel,int(job.get("outbound_steps",0)),int(job.get("return_steps",0))]
	if job.has("regional"):
		var route:Dictionary=job.regional
		job_details.text+="\nRegional route · max %d m per working day. Historical toll paid: %d OriginCoin."%[int(route.speed_m),int(route.fee_amount)]
	match state:
		"queued":job_details.text+="\nCargo still reserved at source; cancellation unlocks it."
		"outbound":job_details.text+="\nCargo currently in transit. Cancellation requests a real return journey."
		"returning":job_details.text+="\nReturning cargo toward the original source; await a completed return."
		"delivered":
			job_details.text+="\nDelivery completed on day %d. Surviving owned cargo arrived at destination."%int(job.get("resolved_day",-1))
		"cancelled":job_details.text+="\nCancelled on day %d. Surviving owned cargo remained at or returned to source."%int(job.get("resolved_day",-1))
	if job.has("regional") and state in ["delivered","cancelled"]:
		var lost:int=int(job.regional.loss_units)
		job_details.text+="\nActual conservation: %d surviving, %d spoiled of %d original units."%[int(job.units)-lost,lost,int(job.units)]
	cancel_job_button.disabled=not panel_ready or not dispatch.is_valid() or state not in ["queued","outbound"] or not _endpoint_near(str(job.get("source","")))
	cancel_job_button.text="Request return journey" if state=="outbound" else "Cancel queued cargo"

func _feedback(text_value:String,ok:bool=false)->void:
	result_label.text=DeskStyle.readable_log(text_value);result_label.visible=not text_value.is_empty();result_label.add_theme_color_override("font_color",ThemeUI.CITY_GOOD if ok else ThemeUI.CITY_WARN)

func _submit(command:Dictionary)->void:
	if not panel_ready or _busy or not dispatch.is_valid():return
	_busy=true
	var result:Variant=dispatch.call(command.duplicate(true))
	_busy=false
	if result is Dictionary:
		var accepted:=bool(result.get("ok",false))
		var message:=str(result.get("reason","Request accepted by the owner; wait for elapsed work and actual stock changes." if accepted else "Request declined by the owner."))
		_feedback(message,accepted)
	else:_feedback("No command result; refresh and inspect the actual owner state.")
	refresh(true)

func _assemble()->void:
	if assemble_button.disabled:return
	var command:=_assembly_command();var fresh:=_read_quote(command)
	if fresh!=_assembly_quote or not bool(fresh.get("ok",false)):
		_review_assembly();_feedback("Assembly conditions changed. Review the new quote before confirming again.");return
	_submit({"api":1,"action":"haul_assemble","depot":command.depot,"type":command.type,"serial":int(fresh.next_serial)})

func _request()->void:
	if request_button.disabled:return
	var command:=_haul_command();var fresh:=_read_quote(command)
	if fresh!=_request_quote or not bool(fresh.get("ok",false)):
		_review_request();_feedback("Cargo conditions changed. Review the new quote before confirming again.");return
	var request:Dictionary={"api":1,"action":"haul_request","source":command.source,"destination":command.destination,"lot_id":command.lot_id,"vehicle_id":command.vehicle_id,"serial":int(fresh.next_serial)}
	if command.has("retain_units"):request["retain_units"]=command.retain_units
	_submit(request)

func _cancel_assembly()->void:
	if cancel_assembly_button.disabled:return
	_submit({"api":1,"action":"haul_cancel_assembly","vehicle_id":_id(carrier_picker)})

func _cancel_job()->void:
	if cancel_job_button.disabled:return
	_submit({"api":1,"action":"haul_cancel","job_id":_id(job_picker)})
