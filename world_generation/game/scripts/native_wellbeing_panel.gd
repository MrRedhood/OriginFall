extends VBoxContainer
## Public native care ledger and voluntary sanitation service. Game mechanics
## only; no health changes, treatment advice, forced worker or resource grants.
const UI=preload("res://game/scripts/native_management_panel.gd")
const STAGES=["Unknown","Susceptible","Exposed","Infectious","Recovered"]
const JOB_STATES=["Unknown","Open","Completed","Cancelled","Expired"]
var _context:Callable
var _outcome:Callable
var _signature:=""
var _identity:=""
var _last_ms:=-1000
var _selected:=""
var receipt:Dictionary={}
var selected_job:Dictionary={}
var status:Label
var health:Label
var job:Label
var events:Label
var notice:Label
var offer:Button
var cancel:Button
var history:OptionButton
var lookup:LineEdit
var lookup_button:Button

func configure(context:Callable,outcome:Callable)->void:
	_context=context;_outcome=outcome
	UI.heading(self,"Camp wellbeing")
	UI.hint(self,"Fictional health simulation. Cleanup reserves 1 communal treated-water unit for voluntary adult labor; completed service applies to onsite residents for two following game days. It does not guarantee protection or cure illness. Use Craft → Treat water for stock if needed.")
	status=UI.hint(self,"Choose a camp.")
	health=UI.hint(self,"")
	offer=_button("Propose camp cleanup",_offer)
	history=UI.option(self);history.clip_text=true
	history.item_selected.connect(func(i):
		_selected=str(history.get_item_metadata(i));_show_job(_current(),false))
	lookup=LineEdit.new();lookup.placeholder_text="Saved cleanup job ID";lookup.custom_minimum_size.y=48
	add_child(lookup)
	lookup_button=_button("Find cleanup record",func():
		var c:=_current()
		if lookup_button.disabled:return
		_selected=lookup.text.strip_edges();_show_job(c,false))
	job=UI.hint(self,"No job selected.")
	cancel=_button("Cancel selected cleanup",_cancel)
	events=UI.hint(self,"")
	notice=UI.hint(self,"")
	visibility_changed.connect(func():
		if is_visible_in_tree():refresh())
	refresh()

func _button(label:String,cb:Callable)->Button:
	var b:=Button.new();b.text=label;b.custom_minimum_size.y=48;b.pressed.connect(cb);add_child(b);return b

func _current()->Dictionary:
	var value:Variant=_context.call() if _context.is_valid() else {}
	return value if value is Dictionary else {}

func _process(_delta:float)->void:
	if not is_visible_in_tree():return
	var now:=Time.get_ticks_msec()
	if now-_last_ms<250:return
	_last_ms=now;refresh()

func _controls(c:Dictionary)->void:
	var busy:bool=c.get("busy",true) or c.get("game_over",false)
	var local:bool=c.get("actor_here",false)
	offer.disabled=busy or not local or not receipt.get("ok",false) or int(receipt.get("potable",0))<1 or int(receipt.get("reserved",1))>0 or receipt.get("service_today",true) or receipt.get("service_next",true)
	lookup_button.disabled=busy or not receipt.get("ok",false)
	cancel.disabled=busy or not local or not receipt.get("ok",false) or selected_job.get("status")!=1

func refresh(force:bool=false)->void:
	if status==null or not is_visible_in_tree():return
	var c:=_current();var site:Dictionary=c.get("site",{})
	var id:=str(site.get("id",""));var identity:="%s|%s"%[c.get("world",""),id]
	if _identity!=identity:
		_identity=identity;_selected="";receipt={};selected_job={};notice.text="";lookup.clear()
	var signature:="%s|%s|%s|%s"%[identity,c.get("hash",""),c.get("busy",true),c.get("actor_id","")]
	if not force and signature==_signature:_controls(c);return
	_signature=signature
	if c.get("busy",true) or site.is_empty():
		receipt={};selected_job={};history.clear();status.text="Wait for completed native day." if c.get("busy",true) else "Choose a camp."
		health.text="";events.text="";job.text="No current cleanup status.";_controls(c);return
	var actor:=str(c.get("actor_id",""))
	receipt=c.session.wellbeing_status(id,actor if not actor.is_empty() else "0")
	if not receipt.get("ok",false):
		selected_job={};history.clear();status.text="Native wellbeing is unavailable.";job.text="";health.text="";events.text="";_controls(c);return
	status.text="Communal treated water: %d • cleanup reserved: %d\nCommunal medicine: %d\nCleanup service today: %s • next day: %s"%[int(receipt.potable),int(receipt.reserved),int(receipt.medicine),"active" if receipt.service_today else "none","active" if receipt.service_next else "none"]
	if int(receipt.potable)==0:status.text+="\nMissing treated water. See Craft."
	var counts:Array=receipt.global_disease
	health.text="Worldwide living humans (fictional disease): susceptible %d, exposed %d, infectious %d, recovered %d."%[int(counts[0]),int(counts[1]),int(counts[2]),int(counts[3])]
	var r:Variant=receipt.resident
	if r!=null:
		health.text+="\nSelected resident #%s • %s • health %d/100 • injury %d • illness %d\nLast health update day %d: injury recovery %d, illness recovery %d, medicine used %s. Own medicine %d, donated lifetime %s."%[r.id,STAGES[int(r.stage)],int(r.health),int(r.injury),int(r.illness),int(r.medical_day),int(r.injury_recovered),int(r.illness_recovered),"yes" if r.medicine_used else "no",int(r.medicine_owned),r.donated]
	else:health.text+="\nNo selected living human health record."
	history.clear()
	for entry in receipt.jobs:
		history.add_item("Job #%s • %s"%[entry.id,JOB_STATES[int(entry.status)]])
		history.set_item_metadata(history.item_count-1,entry.id)
	if _selected.is_empty() and not receipt.jobs.is_empty():_selected=receipt.jobs.back().id
	for i in history.item_count:
		if history.get_item_metadata(i)==_selected:history.select(i)
	_show_job(c,true)
	var lines:PackedStringArray=["Worldwide voluntary medicine aid events: "+receipt.global_aid+" (latest 8 worldwide below). Aid requires willing participants and personally owned medicine. No direct care order."]
	for a in receipt.aid:
		lines.append("Day %d • resident #%s helped #%s at (%d,%d)"%[int(a.day),a.donor,a.patient,int(a.x),int(a.y)])
	events.text="\n".join(lines)
	_controls(c)

func _show_job(c:Dictionary,_use_receipt:bool)->void:
	selected_job={}
	if not receipt.get("ok",false) or _selected.is_empty() or c.get("busy",true):
		job.text="No cleanup record selected.";_controls(c);return
	for entry in receipt.jobs:
		if entry.id==_selected:selected_job=entry;break
	if selected_job.is_empty():
		var r:Dictionary=c.session.sanitation_status(_selected)
		if r.ok and r.job.site==str(c.site.id):selected_job=r.job
	if selected_job.is_empty():
		job.text="No readable cleanup record at this camp.";_controls(c);return
	var r:=selected_job
	job.text="Cleanup #%s • %s • proposed Day %d • worker %s • refusals %d"%[r.id,JOB_STATES[int(r.status)],int(r.posted_day),"not assigned" if r.worker=="0" else "#"+r.worker,int(r.refusals)]
	if r.ended_day!=null:job.text+=" • ended Day %d"%int(r.ended_day)
	_controls(c)

func _offer()->void:
	refresh()
	if offer.disabled:return
	var c:=_current()
	var r:Dictionary=c.session.offer_sanitation(c.actor_id,str(c.site.id))
	notice.text="Cleanup proposed; one treated-water unit reserved, no worker assigned." if r.ok else "Native cleanup refused. Requires a healthy eligible adult at camp."
	if r.ok:_selected=r.job;_outcome.call(notice.text)
	refresh(true)

func _cancel()->void:
	refresh()
	if cancel.disabled:return
	var c:=_current()
	var r:Dictionary=c.session.cancel_sanitation(c.actor_id,_selected)
	notice.text="Cleanup cancelled; reserved treated water returned." if r.ok else "Native cleanup cancellation refused."
	if r.ok:_outcome.call(notice.text)
	refresh(true)
