extends VBoxContainer
## Read-only selected-site knowledge, plus a genuine voluntary native agenda.
const UI=preload("res://game/scripts/native_management_panel.gd")
const RAW=["Food","Water","Wood","Stone","Fiber","Medicinal materials"]
const EXP=["Unknown","Refused","Outbound","Surveying","Returning","Completed","Abandoned","Participant ended"]
const RESEARCH=["Unknown","Open","Validated","Failed","Cancelled","Expired"]
var _context:Callable
var _outcome:Callable
var _signature:=""
var _target_key:=""
var _target:=Vector2i.ZERO
var _has_target:=false
var _last_ms:=-1000
var status:Label
var detail:Label
var target_label:Label
var notice:Label
var resource:OptionButton
var offer:Button
var clear:Button
var camera_target:Button
var nearby_target:Button
var receipt:Dictionary={}

func configure(context:Callable,outcome:Callable)->void:
	_context=context;_outcome=outcome
	UI.heading(self,"Knowledge & exploration")
	UI.hint(self,"Prioritize a local resource survey. Healthy interested adults can refuse, gather their own travel supplies, travel and return observations. Two comparable independent returns and 2 stone + 2 fiber enable voluntary trials and validation. No research points or automatic unlock.")
	status=UI.hint(self,"Select a native camp.")
	resource=UI.option(self)
	for name in RAW:resource.add_item(name)
	resource.select(3)
	camera_target=_button("Survey camera cell",func():
		var c:=_current()
		_set_target(c.get("camera",Vector2i.ZERO)))
	nearby_target=_button("Choose cell east of camp",func():
		var c:=_current()
		var site:Dictionary=c.get("site",{})
		if not site.is_empty():_set_target(site.native_cell+Vector2i.RIGHT))
	target_label=UI.hint(self,"Choose a target 1–32 cells from camp.")
	offer=_button("Propose survey priority",_offer)
	clear=_button("Clear future survey priority",_clear)
	detail=UI.hint(self,"")
	notice=UI.hint(self,"")
	visibility_changed.connect(func():
		if is_visible_in_tree():refresh())
	refresh()

func _button(caption:String,callback:Callable)->Button:
	var b:=Button.new();b.text=caption;b.custom_minimum_size.y=48;b.pressed.connect(callback);add_child(b);return b

func _current()->Dictionary:
	var value:Variant=_context.call() if _context.is_valid() else {}
	return value if value is Dictionary else {}

func _set_target(cell:Vector2i)->void:
	if not is_visible_in_tree():return
	_target=cell;_has_target=true
	_controls(_current())

func _process(_delta:float)->void:
	if not is_visible_in_tree():return
	var now:=Time.get_ticks_msec()
	if now-_last_ms<250:return
	_last_ms=now;refresh()

func _controls(c:Dictionary)->void:
	var site:Dictionary=c.get("site",{})
	var busy:bool=c.get("busy",true) or c.get("game_over",false)
	var local:bool=c.get("actor_here",false)
	var distance:=0
	if _has_target and not site.is_empty():
		var delta:Vector2i=_target-site.native_cell;distance=absi(delta.x)+absi(delta.y)
		target_label.text="Target (%d, %d) • %d cells from camp"%[_target.x,_target.y,distance]
	else:target_label.text="Choose a target 1–32 cells from camp."
	camera_target.disabled=busy or site.is_empty()
	nearby_target.disabled=camera_target.disabled
	offer.disabled=busy or site.is_empty() or not local or not _has_target or distance<1 or distance>32 or not receipt.get("ok",false)
	clear.disabled=busy or not local or receipt.get("agenda")==null

func refresh(force:bool=false)->void:
	if status==null or not is_visible_in_tree():return
	var c:=_current();var site:Dictionary=c.get("site",{})
	var sid:=str(site.get("id",""))
	var identity:="%s|%s"%[c.get("world",""),sid]
	if _target_key!=identity:
		_target_key=identity;_has_target=false;receipt={};notice.text=""
	var signature:="%s|%s|%s|%s"%[identity,c.get("hash",""),c.get("busy",true),c.get("actor_id","")]
	if not force and signature==_signature:
		_controls(c);return
	_signature=signature
	if c.get("busy",true) or site.is_empty():
		receipt={};status.text="Wait for completed native day." if c.get("busy",true) else "Select a native camp."
		detail.text="";_controls(c);return
	receipt=c.session.knowledge_status(sid)
	if not receipt.get("ok",false):
		status.text="Native science status unavailable."
		detail.text="";_controls(c);return
	var a:Variant=receipt.agenda
	status.text="No survey priority." if a==null else "Priority: %s at (%d, %d) • Day %d • proposer #%s"%[RAW[int(a.resource)],int(a.x),int(a.y),int(a.configured_day),a.proposer]
	var tech:Variant=receipt.technology
	status.text+="\nSurvey technique: %d station day(s)."%int(receipt.survey_days)
	if tech!=null:status.text+=" Local calibration validated Day %d (research #%s)."%[int(tech.learned_day),tech.research]
	elif int(receipt.survey_days)==2:status.text+=" Not locally validated."
	var lines:PackedStringArray=["Returned observations: %d (latest up to 8). Historical, not current stock."%int(receipt.archive_count)]
	for o in receipt.observations:
		lines.append("Day %d • %s at (%d,%d): %s/%s • observer #%s"%[int(o.day),RAW[int(o.resource)],int(o.x),int(o.y),o.available,o.capacity,o.observer])
	lines.append("Expeditions at this camp in latest 8 worldwide:")
	for e in receipt.expeditions:
		lines.append("#%s • resident #%s • %s • %d/%d survey days • used food %d / water %d"%[e.id,e.actor,EXP[int(e.status)],int(e.progress),int(e.required),int(e.food_used),int(e.water_used)])
	lines.append("Research at this camp in latest 8 worldwide:")
	for r in receipt.research:
		lines.append("#%s • %s • %d/4 steps • %d refusals • stone/fiber reserved %d/%d"%[r.id,RESEARCH[int(r.status)],int(r.progress),int(r.refusals),int(r.reserved[3]),int(r.reserved[4])])
	detail.text="\n".join(lines)
	_controls(c)

func _offer()->void:
	refresh()
	if offer.disabled:return
	var c:=_current()
	var r:Dictionary=c.session.configure_knowledge(c.actor_id,str(c.site.id),_target,resource.selected)
	notice.text="Priority accepted. No worker assigned." if r.ok else "Native proposal refused. Select a healthy eligible adult at camp and a reachable target."
	if r.ok:_outcome.call(notice.text)
	refresh(true)

func _clear()->void:
	refresh()
	if clear.disabled:return
	var c:=_current()
	var r:Dictionary=c.session.clear_knowledge(c.actor_id,str(c.site.id))
	notice.text="Priority cleared. Existing expeditions and research remain native-owned." if r.ok else "Native clear refused."
	if r.ok:_outcome.call(notice.text)
	refresh(true)
