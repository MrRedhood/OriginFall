extends VBoxContainer
## Native ABI20 recipe guide and strategic offers. This panel never reads the
## independent OriginFall catalog, assigns a worker, grants stock or skips time.
const UI=preload("res://game/scripts/native_management_panel.gd")
const RAW_NAMES=["Food","Water","Wood","Stone","Fiber","Medicinal materials"]
const GOODS_NAMES=["Hand tool","Split timber","Wood offcut","Dressed stone","Stone rubble","Cordage","Fiber residue","Tool scrap","Fuel","Aggregate","Organic waste","Compost","Crop seed","Potable water","Ash"]
const RECIPE_NAMES=["Primitive hand tool","Split timber","Dress stone","Twist fiber","Recover fuel","Recover aggregate","Compost","Recover tool parts","Repair shelter","Repair storage","Demolish shelter","Demolish storage","Select crop seed","Plant crop","Harvest ripe crop","Treat water","Heat camp"]
const STATES=["Unknown","Open • voluntary work","Completed","Cancelled"]
const PAGE_SIZE:=20
var _context:Callable
var _callback:Callable
var _signature:=""
var _world_key:=""
var _catalog:Array=[]
var _site:Dictionary={}
var _jobs:Array=[]
var _first:=0
var _page:Dictionary={}
var _actor:Dictionary={}
var _busy:=true
var _selected_recipe:=0
var _selected_job:=""
var _last_ms:=-1000
var _selection:OptionButton
var _context_label:Label
var _requirements:Label
var _priority:SpinBox
var _offer:Button
var _history:OptionButton
var _progress:Label
var _page_label:Label
var _prev:Button
var _next:Button
var _cancel:Button
var _message:Label

func configure(context:Callable,outcome:Callable)->void:
	_context=context;_callback=outcome
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",8)
	UI.heading(self,"Native recipes")
	UI.hint(self,"17 prehistoric ABI20 recipes. Native units and skill only; no imported workshop recipes, invented stations or technology unlocks.")
	_context_label=UI.hint(self,"Select a resident and a camp in the other tabs.")
	_selection=UI.option(self);_selection.clip_text=true
	for title in RECIPE_NAMES:_selection.add_item(title)
	_selection.item_selected.connect(func(i):_selected_recipe=i;_show_recipe())
	_requirements=UI.hint(self,"Choose a recipe.")
	var priority_row:=HBoxContainer.new();add_child(priority_row)
	var p:=Label.new();p.text="Priority";priority_row.add_child(p)
	_priority=UI.spin(priority_row);_priority.min_value=0;_priority.max_value=100;_priority.value=60
	_offer=_button(self,"Propose native production",_propose)
	UI.hint(self,"Posting reserves real settlement stock. The proposing resident is not assigned labor; native citizens may refuse. This is not an unlock or instant craft.")
	UI.heading(self,"Native job history")
	_history=UI.option(self);_history.clip_text=true
	_history.item_selected.connect(func(i):
		_selected_job=str(_history.get_item_metadata(i));_show_job())
	var pager:=HBoxContainer.new();add_child(pager)
	_prev=_button(pager,"Previous",func():_first=maxi(1,int(_page.get("first",1))-PAGE_SIZE);refresh(true))
	_page_label=UI.hint(pager,"Jobs");_page_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_next=_button(pager,"Next",func():_first=int(_page.get("next",0));refresh(true))
	_button(self,"Latest jobs",func():_first=0;refresh(true))
	_progress=UI.hint(self,"No native job selected.")
	_cancel=_button(self,"Cancel selected request",_cancel_selected)
	_message=UI.hint(self,"")
	_offer.disabled=true;_cancel.disabled=true
	visibility_changed.connect(func():
		if is_visible_in_tree():refresh(true))
	set_process(true)

func _button(parent:Container,title:String,callback:Callable)->Button:
	var b:=Button.new();b.text=title;b.custom_minimum_size.y=48;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.pressed.connect(callback);parent.add_child(b);return b

func _current()->Dictionary:
	var value:Variant=_context.call() if _context.is_valid() else {}
	return value if value is Dictionary else {}

func _process(_dt:float)->void:
	if not is_visible_in_tree():return
	var now:=Time.get_ticks_msec()
	if now-_last_ms<250:return
	_last_ms=now;refresh()

func refresh(force:bool=false)->void:
	if _selection==null:return
	var context:=_current()
	var session=context.get("session")
	var actor_id:=str(context.get("actor",""));var site_id:=str(context.get("site",""))
	if session==null or session.last_state.is_empty():
		_world_key="";_catalog.clear();_site.clear();_actor.clear();_jobs.clear();_page.clear()
		_context_label.text="No native world.";_offer.disabled=true;_cancel.disabled=true;_requirements.text="Native catalog unavailable.";return
	var busy:bool=bool(context.get("busy",true)) or int(session.last_state.get("pending_days",0))>0
	var state_key:="|".join([session.world_key,str(session.last_state.get("hash","")),site_id,actor_id,str(busy),str(_first)])
	if not force and state_key==_signature:return
	_signature=state_key;_busy=busy
	if _world_key!=session.world_key:
		_world_key=session.world_key;_catalog.clear();_selected_job="";_first=0;_message.text=""
	if busy:
		_context_label.text="Native day or view still settling; commands paused."
		_offer.disabled=true;_cancel.disabled=true;return
	if _catalog.is_empty():
		var recipes:Dictionary=session.recipes_native()
		if recipes.ok:_catalog=recipes.rows
	_site={};_actor={}
	if not site_id.is_empty():
		var site:Dictionary=session.production_site(site_id)
		if site.ok:_site=site
	if not actor_id.is_empty():
		var actor:Dictionary=session.entity_stats(actor_id)
		if actor.ok:_actor=actor
	_context_label.text="Day %d · Camp %s · Resident %s"%[int(session.last_state.day),site_id if not _site.is_empty() else "not selected",str(_actor.get("name","not selected"))]
	_show_recipe()
	_page=session.processing_page(_first,PAGE_SIZE)
	if not _page.ok and _first!=0:
		_first=0;_page=session.processing_page(0,PAGE_SIZE)
	_jobs.clear();_history.clear()
	if _page.ok:
		var current_index:=-1
		for row in _page.rows:
			if not site_id.is_empty() and row.site!=site_id:continue
			_jobs.append(row)
			var index:=_history.item_count
			_history.add_item("#%s · %s · %s"%[row.id,RECIPE_NAMES[int(row.recipe)],STATES[int(row.state)]])
			_history.set_item_metadata(index,row.id)
			if row.id==_selected_job:current_index=index
		if _history.item_count>0:
			_history.select(current_index if current_index>=0 else _history.item_count-1)
			_selected_job=str(_history.get_selected_metadata())
		else:_selected_job=""
		_page_label.text="%d–%d / %d"%[mini(int(_page.first),int(_page.total)),mini(int(_page.first)+PAGE_SIZE-1,int(_page.total)),int(_page.total)]
		_prev.disabled=int(_page.first)<=1;_next.disabled=int(_page.next)==0
	else:
		_page_label.text="History unavailable";_prev.disabled=true;_next.disabled=true
	_show_job()

func _material_lines(names:Array,requirements:Array,available:Array=[])->Array[String]:
	var lines:Array[String]=[]
	for i in requirements.size():
		var need:=int(requirements[i])
		if need==0:continue
		lines.append("%s × %d%s"%[names[i],need,"  (%d available)"%int(available[i]) if available.size()==names.size() else ""])
	return lines

static func _site_blockers(recipe:Dictionary,site:Dictionary)->Array[String]:
	var blockers:Array[String]=[]
	if not site.get("ok",false):return ["Select an actual native settlement."]
	var id:=int(recipe.id)
	if int(site.members)==0:blockers.append("No living residents at this settlement.")
	for i in 6:
		if int(site.raw[i])<int(recipe.raw[i]):blockers.append("Missing "+RAW_NAMES[i])
	for i in 15:
		if int(site.goods[i])<int(recipe.input[i]):blockers.append("Missing "+GOODS_NAMES[i])
	if recipe.needs_tool and (int(site.goods[0])==0 or int(site.tool_uses)==0):blockers.append("Hand tool and remaining uses required for work.")
	if id in [8,10] and not site.shelter_present:blockers.append("Existing basic shelter required.")
	if id in [9,11] and not site.storage_present:blockers.append("Existing basic storage required.")
	if id==8 and site.shelter_present and int(site.shelter_durability)>=100:blockers.append("Shelter is not worn.")
	if id==9 and site.storage_present and int(site.storage_durability)>=100:blockers.append("Storage is not worn.")
	if id in [12,13] and int(site.terrain) not in [1,2,3,9]:blockers.append("Requires native plains, forest, hills or coast.")
	if id==13 and site.crop_present:blockers.append("Existing crop must finish first.")
	if id==14 and (not site.crop_present or not site.crop_ripe):blockers.append("Requires a real ripe crop.")
	if id==16 and int(site.heat_jobs)>0 and int(site.day)<=int(site.last_heat_day)+2:blockers.append("Existing camp heat still active.")
	return blockers

func _actor_possible()->bool:
	return not _actor.is_empty() and not _site.is_empty() and int(_actor.get("life",0))==1 and int(_actor.get("age",0))>=18 and _actor.get("cell_x")==_site.get("cell_x") and _actor.get("cell_y")==_site.get("cell_y")

func _show_recipe()->void:
	_offer.disabled=true
	if _catalog.size()!=17:_requirements.text="Native recipe receipt unavailable.";return
	var r:Dictionary=_catalog[_selected_recipe]
	var lines:Array[String]=["Labor units: %d · Minimum worker skill: %d"%[int(r.labor),int(r.skill)],"Hand tool required for workers." if r.needs_tool else "No hand-tool requirement in native recipe.","Inputs (native units):"]
	var inputs:=_material_lines(RAW_NAMES,r.raw,_site.get("raw",[]))+_material_lines(GOODS_NAMES,r.input,_site.get("goods",[]))
	if inputs.is_empty():lines.append("No fixed material inputs.")
	else:lines.append_array(inputs)
	lines.append("Outputs:")
	var output:=_material_lines(GOODS_NAMES,r.output)
	if not output.is_empty():lines.append_array(output)
	elif _selected_recipe==13:lines.append("Creates native crop plot; growth takes game days.")
	elif _selected_recipe==14:lines.append("Food yield determined by actual mature crop.")
	elif _selected_recipe in [8,9]:lines.append("Repairs existing structure; durability changes on completion.")
	elif _selected_recipe in [10,11]:lines.append("Demolishes existing structure with native salvage/capacity checks.")
	else:lines.append("Native operation result, not a material grant.")
	if _selected_recipe==16:lines.append("Completed work provides temporary camp heat.")
	var blocks:=_site_blockers(r,_site)
	for block in blocks:lines.append("• "+block)
	if not _actor_possible():lines.append("Select a living adult at the camp cell.")
	if blocks.is_empty() and _actor_possible():lines.append("Visible prerequisites met. Native membership, duplicate jobs, capacity, reservations, worker skill and willingness still decide.")
	_requirements.text="\n".join(lines)
	_offer.disabled=_busy or not blocks.is_empty() or not _actor_possible()

func _show_job()->void:
	_cancel.disabled=true
	for row in _jobs:
		if row.id!=_selected_job:continue
		var lines:Array[String]=["%s • %d/%d work units"%[STATES[int(row.state)],int(row.progress),int(row.required)],"Native worker: %s • Refusals: %d • Released leases: %d"%["none" if row.worker=="0" else row.worker,int(row.refusals),int(row.releases)],"Reported result units: %d"%int(row.result_units)]
		var reserved:=_material_lines(RAW_NAMES,row.raw)+_material_lines(GOODS_NAMES,row.goods)
		if int(row.state)==1 and not reserved.is_empty():lines.append("Reserved: "+", ".join(reserved))
		_progress.text="\n".join(lines)
		_cancel.disabled=_busy or int(row.state)!=1 or not _actor_possible() or _site.is_empty() or row.site!=_site.id
		return
	_progress.text="No job for the selected camp on this page. History is global and paged."

func _propose()->void:
	if _offer.disabled:return
	var c:=_current()
	if bool(c.get("busy",true)):return
	var result:Dictionary=c.session.propose_processing(str(c.actor),str(c.site),_selected_recipe,int(_priority.value))
	_message.text="Posted request #%s. Native residents choose whether to work."%result.job if result.ok else _failure_text(result)
	if result.ok:_selected_job=result.job;_first=0
	if _callback.is_valid():_callback.call(_message.text)
	refresh(true)

func _cancel_selected()->void:
	if _cancel.disabled:return
	var c:=_current()
	if bool(c.get("busy",true)):return
	var result:Dictionary=c.session.cancel_processing(str(c.actor),_selected_job)
	_message.text="Native request cancelled; native owner returns its reserved inputs." if result.ok else _failure_text(result)
	if _callback.is_valid():_callback.call(_message.text)
	refresh(true)


func _failure_text(result:Dictionary)->String:
	var status:=int(result.get("status",0))
	match status:
		1:return "Native request refused: check local adult membership, recipe conditions or existing open job."
		3:return "Wait for the native day to complete."
		4:return "Native storage or job capacity limit reached."
		6:return "Native settlement stock insufficient."
	return "Native request refused: "+str(result.get("reason","status %d"%status))


# Read-only navigation from work management. The existing offer/cancel
# buttons, not these selection helpers, own native production commands.
func review_recipe(id:int)->Control:
	if _selection==null or id<0 or id>=RECIPE_NAMES.size():return null
	refresh()
	_selected_recipe=id;_selection.select(id);_show_recipe()
	return _selection

func review_job(id:String)->Control:
	if _history==null or not id.is_valid_int() or int(id)<1 or int(id)>20000:return null
	refresh()
	_first=int(id);_selected_job=id;refresh(true)
	return _history if _selected_job==id else null
