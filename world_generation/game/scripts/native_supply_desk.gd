extends VBoxContainer
## Native supply request controls. No independent resource owner, direct
## gathering, forced actor, or promise of future stock delivery.
const UI=preload("res://game/scripts/native_management_panel.gd")
const Adapter=preload("res://game/scripts/originai_citizen_page_adapter.gd")
const RAW=["Food","Water","Wood","Stone","Fiber","Medicine"]
# Exact pinned native StructureKind recipes, not independent building IDs.
const SHELTER=[0,0,10,4,2,0]
const STORAGE=[0,0,8,6,2,0]
const TRACK_LIMIT:=24
const STATES=["Unknown","Open","Completed","Cancelled"]
var resource_choice:OptionButton
var amount:SpinBox
var priority:SpinBox
var post_button:Button
var target:OptionButton
var fill_button:Button
var stock_label:Label
var shortage_label:Label
var tracked_choice:OptionButton
var lookup:LineEdit
var lookup_button:Button
var status_label:Label
var cancel_button:Button
var notice:Label
var _provider:Callable
var _dispatch:Callable
var _cancel:Callable
var _world:=""
var _signature:=""
var _tracked:Array[Dictionary]=[]
var _selected:=""
var _visible_ids:Array[String]=[]
var _site:Dictionary={}
var _status:Dictionary={}
var _hand_tool:Array=[]
var _missing:Dictionary={}
var _last_ms:=-1000
var _busy:=true
var status_queries:=0

func configure(provider:Callable,post:Callable,cancel:Callable)->void:
	_provider=provider;_dispatch=post;_cancel=cancel
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",8)
	UI.heading(self,"Resource needs & supply requests")
	stock_label=UI.hint(self,"No native settlement selected.")
	target=UI.option(self)
	for name in ["Basic shelter materials","Basic storage materials","Primitive hand-tool batch"]:target.add_item(name)
	target.item_selected.connect(func(_i):_show_shortages())
	shortage_label=UI.hint(self,"Choose a material target.")
	fill_button=_button(self,"Use first missing material",_fill_missing)
	var row:=HBoxContainer.new();add_child(row)
	resource_choice=UI.option(row)
	for name in RAW:resource_choice.add_item(name)
	resource_choice.select(2);amount=UI.spin(row)
	amount.min_value=1;amount.max_value=1000;amount.value=12
	var p_row:=HBoxContainer.new();add_child(p_row)
	var p_label:=Label.new();p_label.text="Priority (0–100)";p_row.add_child(p_label)
	priority=UI.spin(p_row);priority.min_value=0;priority.max_value=100;priority.value=60
	post_button=_button(self,"Request supplies",_post)
	UI.hint(self,"Additional units to deliver, not a target inventory. Higher requested priority can defer lower-priority work; survival and voluntary worker decisions remain native.")
	UI.heading(self,"Tracked supply requests")
	tracked_choice=UI.option(self);tracked_choice.clip_text=true
	tracked_choice.item_selected.connect(func(i):_select_tracked(i))
	var lookup_row:=HBoxContainer.new();add_child(lookup_row)
	lookup=LineEdit.new();lookup.placeholder_text="Native task ID";lookup.max_length=20;lookup.custom_minimum_size.y=48;lookup.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	lookup_row.add_child(lookup)
	lookup_button=_button(lookup_row,"Find ID",_lookup)
	status_label=UI.hint(self,"No tracked native supply request.")
	cancel_button=_button(self,"Cancel open request",_cancel_selected)
	UI.hint(self,"Track up to 24 actual IDs in this local session. Native ABI20 has no full supply-history list; after loading, use a known task ID. Cancellation stops remaining work, not previously delivered stock.")
	notice=UI.hint(self,"")
	visibility_changed.connect(func():
		if is_visible_in_tree():refresh(true))
	set_process(true);_disable(true)

func _button(parent:Container,caption:String,action:Callable)->Button:
	var b:=Button.new();b.text=caption;b.custom_minimum_size.y=48;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.pressed.connect(action);parent.add_child(b);return b

func _ctx()->Dictionary:
	var value:Variant=_provider.call() if _provider.is_valid() else {}
	return value if value is Dictionary else {}

func _ensure_world(world:String)->void:
	if world==_world:return
	_world=world;_signature="";_tracked.clear();_visible_ids.clear();_selected="";_status.clear();_hand_tool.clear()
	if lookup!=null:lookup.text="";notice.text=""

func record_task(world:String,id:String,site:String,resource:int)->void:
	# Receipts are only recorded after a real successful native submission or
	# exact lookup; this local UI index does not persist or assign tasks.
	if world.is_empty() or not Adapter._uint64_string(id) or not Adapter._uint64_string(site) or resource<0 or resource>5:return
	_ensure_world(world)
	for i in range(_tracked.size()-1,-1,-1):
		if _tracked[i].id==id:_tracked.remove_at(i)
	_tracked.push_front({"id":id,"site":site,"resource":resource})
	while _tracked.size()>TRACK_LIMIT:_tracked.pop_back()
	_selected=id;_signature=""

func _process(_dt:float)->void:
	if not is_visible_in_tree():return
	var now:=Time.get_ticks_msec()
	if now-_last_ms<250:return
	_last_ms=now;refresh()

func refresh(force:bool=false)->void:
	if stock_label==null:return
	var c:=_ctx();var session=c.get("session")
	var world:=str(c.get("world",""));_ensure_world(world)
	var site:Dictionary=c.get("site",{});var site_id:=str(site.get("id",""))
	_busy=world.is_empty() or bool(c.get("busy",true)) or bool(c.get("game_over",false))
	var key:="|".join([world,str(c.get("hash","")),site_id,str(c.get("actor_id","")),str(_busy),str(c.get("actor_here",false)),_selected])
	if not force and key==_signature:return
	_signature=key;_site=site.duplicate(true)
	if _busy:
		_disable(true);status_label.text="Native day or view unavailable; requests wait."
		stock_label.text="No completed-day communal stock assessment."
		shortage_label.text="Wait for a completed native day."
		if world.is_empty():stock_label.text="No native world.";shortage_label.text="Select a native camp."
		return
	if session!=null and _hand_tool.is_empty():
		var recipes:Dictionary=session.recipes_native()
		if recipes.ok and recipes.rows.size()==17:_hand_tool=recipes.rows[0].raw.duplicate()
	if site_id.is_empty():
		stock_label.text="No native camp yet. Founders may choose a site independently."
		_disable(true);_show_shortages();return
	var values:Array[String]=[]
	var raw:Array=site.get("raw",[])
	if raw.size()!=6:
		stock_label.text="Actual native stock unavailable.";_disable(true);return
	for i in RAW.size():values.append("%s %d"%[RAW[i],int(raw[i])])
	stock_label.text="Communal available stock (native units)\n"+", ".join(values)
	post_button.disabled=not bool(c.get("actor_here",false))
	lookup_button.disabled=false
	_show_shortages();_fill_tracking(site_id);_refresh_status()

func _disable(value:bool)->void:
	post_button.disabled=value;fill_button.disabled=value;lookup_button.disabled=value;cancel_button.disabled=value

func _show_shortages()->void:
	_missing.clear();fill_button.disabled=true
	var raw:Array=_site.get("raw",[])
	if _busy or raw.size()!=6:shortage_label.text="No completed-day material assessment.";return
	var plan:int=target.selected
	if plan<2:
		if bool(_site.get("shelter" if plan==0 else "storage",false)):
			shortage_label.text="This basic structure already exists.";return
		if int(_site.get("project",0))>0:
			shortage_label.text="Construction already underway; its inputs are reserved. Do not request them again as unreserved shortages.";return
	var needs:Array=SHELTER if plan==0 else (STORAGE if plan==1 else _hand_tool)
	if needs.size()!=6:
		shortage_label.text="Native recipe material data unavailable.";return
	var lines:Array[String]=[]
	for i in needs.size():
		var need:=int(needs[i]);var owned:=int(raw[i])
		if need<=0:continue
		var deficit:=maxi(0,need-owned)
		lines.append("%s %d/%d%s"%[RAW[i],owned,need," • missing %d"%deficit if deficit>0 else ""])
		if deficit>0:_missing[i]=deficit
	shortage_label.text="Material target (does not post work):\n"+"\n".join(lines)
	if _missing.is_empty():shortage_label.text+="\nVisible material quantities met; other native prerequisites still apply."
	fill_button.disabled=_missing.is_empty()

func _fill_missing()->void:
	if fill_button.disabled or _missing.is_empty():return
	var resource:int=int(_missing.keys()[0])
	resource_choice.select(resource);amount.value=int(_missing[resource])
	notice.text="Filled %s × %d. No request posted yet."%[RAW[resource],int(amount.value)]

func _post()->void:
	if post_button.disabled or not _dispatch.is_valid():return
	var c:=_ctx()
	if bool(c.get("busy",true)) or not bool(c.get("actor_here",false)):return
	var r:Variant=_dispatch.call(resource_choice.selected,int(amount.value),int(priority.value))
	if r is Dictionary and r.get("ok",false):notice.text="Native request #%s posted. Residents may refuse or defer."%r.task
	else:notice.text=_failure(r)
	refresh(true)

func _fill_tracking(site_id:String)->void:
	tracked_choice.clear();_visible_ids.clear()
	var index:=-1
	for row in _tracked:
		if row.site!=site_id:continue
		if row.id==_selected:index=_visible_ids.size()
		_visible_ids.append(row.id);tracked_choice.add_item("#%s • %s"%[row.id,RAW[int(row.resource)]])
		tracked_choice.set_item_metadata(tracked_choice.item_count-1,row.id)
	if _visible_ids.is_empty():
		_selected="";tracked_choice.add_item("No locally tracked requests");tracked_choice.disabled=true
	else:
		tracked_choice.disabled=false
		tracked_choice.select(index if index>=0 else 0);_selected=_visible_ids[tracked_choice.selected]

func _select_tracked(index:int)->void:
	if index<0 or index>=_visible_ids.size():return
	_selected=_visible_ids[index];refresh(true)

func _read_task(id:String)->Dictionary:
	var c:=_ctx();var session=c.get("session")
	if session==null or bool(c.get("busy",true)) or not Adapter._uint64_string(id):return {"ok":false}
	status_queries+=1
	return session.supply_status(id)

func _lookup()->void:
	if lookup_button.disabled:return
	var id:=lookup.text.strip_edges()
	if not Adapter._uint64_string(id):
		notice.text="Enter an exact positive native task ID.";return
	var r:=_read_task(id)
	if not r.get("ok",false):notice.text="No readable native supply task with that ID.";return
	if r.site!=str(_site.get("id","")):
		notice.text="Task #%s belongs to camp #%s. Select that camp first."%[r.id,r.site];return
	record_task(_world,r.id,r.site,int(r.resource));notice.text="Found actual native task #%s."%r.id
	refresh(true)

func _refresh_status()->void:
	_status.clear();cancel_button.disabled=true
	if _selected.is_empty():
		status_label.text="No tracked native supply request at this camp.";return
	var r:=_read_task(_selected)
	if not r.get("ok",false) or r.get("site")!=_site.get("id"):
		status_label.text="Native request receipt unavailable.";return
	_status=r
	var state:=int(r.state);var workers:=int(r.workers)
	var text:="#%s • %s • %s\nPriority %d • posted day %d\nDelivered %d/%d native units • %d leased workers"%[r.id,RAW[int(r.resource)],STATES[state],int(r.priority),int(r.posted_day),int(r.progress),int(r.required),workers]
	if state==1 and workers==0:text+="\nWaiting for voluntary workers. Refusal count is not exposed by canonical ABI20."
	elif state==2:text+="\nDelivery complete; inspect actual communal stock separately."
	elif state==3:text+="\nRequest cancelled; any delivered stock remains communal."
	status_label.text=text
	cancel_button.disabled=state!=1 or not bool(_ctx().get("actor_here",false))

func _cancel_selected()->void:
	if cancel_button.disabled or not _cancel.is_valid() or _selected.is_empty():return
	var c:=_ctx()
	if bool(c.get("busy",true)) or not bool(c.get("actor_here",false)):return
	# The UI may have changed since the last display; check exact live ID/site.
	var current:=_read_task(_selected)
	if not current.get("ok",false) or current.site!=str(c.get("site",{}).get("id","")) or int(current.state)!=1:
		notice.text="Selected request is no longer open here.";refresh(true);return
	var result:Variant=_cancel.call(_selected)
	notice.text="Request cancelled. Previously delivered stock unchanged." if result is Dictionary and result.get("ok",false) else _failure(result)
	refresh(true)

func _failure(result:Variant)->String:
	if not result is Dictionary:return "Native request rejected."
	match int(result.get("status",0)):
		1:return "Native request refused: duplicate request, local membership, task state, or other required condition."
		3:return "Wait for native day completion."
		4:return "Native task capacity reached."
	return "Native request rejected: "+str(result.get("reason","status %s"%str(result.get("status","unknown"))))
