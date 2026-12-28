extends VBoxContainer
## Canonical v20 work management: actual native production leases and
## practice, not separate district professions/workplaces or forced labor.
const UI=preload("res://game/scripts/native_management_panel.gd")
const Guide=preload("res://game/scripts/native_recipe_guide.gd")
const DOMAINS=["Material craft","Recycling","Agriculture","Structural upkeep","Utilities"]
const STATES=["Unknown","Open","Completed","Cancelled"]
var _context:Callable
var _review_recipe:Callable
var _review_job:Callable
var _outcome:Callable
var _signature:=""
var _world:=""
var _last_ms:=-1000
var _catalog:Array=[]
var receipt:Dictionary={}
var site_receipt:Dictionary={}
var jobs:Array=[]
var _selected_recipe:=0
var _selected_job:=""
var toggle:Button
var body:VBoxContainer
var policy:CheckButton
var overview:Label
var experience:Label
var recipe_choice:OptionButton
var readiness:Label
var review_recipe:Button
var job_choice:OptionButton
var job_detail:Label
var review_job:Button
var notice:Label

func configure(context:Callable,recipe_action:Callable,job_action:Callable,outcome:Callable)->void:
	_context=context;_review_recipe=recipe_action;_review_job=job_action;_outcome=outcome
	UI.heading(self,"Work & production")
	toggle=_button(self,"Open work desk",func():
		body.visible=not body.visible;toggle.text="Hide work desk" if body.visible else "Open work desk"
		if body.visible:refresh())
	body=VBoxContainer.new();body.hide();add_child(body);body.add_theme_constant_override("separation",6)
	UI.hint(body,"Canonical camps use temporary voluntary work leases. This native ABI has no canonical profession/workplace assignment, wage or dedicated staffed-factory registry. The separate district workforce is not mixed into this world.")
	overview=UI.hint(body,"")
	policy=UI.toggle(body,"Work experience policy")
	policy.toggled.connect(_policy)
	experience=UI.hint(body,"")
	UI.heading(body,"Production readiness")
	UI.hint(body,"Known native stock and facility checks shared with Craft. No guarantee of task capacity, membership or worker acceptance.")
	recipe_choice=UI.option(body);recipe_choice.clip_text=true
	for recipe in Guide.RECIPE_NAMES:recipe_choice.add_item(recipe)
	recipe_choice.item_selected.connect(func(i):_selected_recipe=i;_show_recipe())
	readiness=UI.hint(body,"")
	review_recipe=_button(body,"Review recipe in Craft",func():
		if not review_recipe.disabled:_review_recipe.call(_selected_recipe))
	UI.heading(body,"Recent processing work")
	UI.hint(body,"Latest 20 worldwide native production jobs, filtered to this site. This is not every open job or all assigned citizens.")
	job_choice=UI.option(body);job_choice.clip_text=true
	job_choice.item_selected.connect(func(i):_selected_job=job_choice.get_item_metadata(i);_show_job())
	job_detail=UI.hint(body,"")
	review_job=_button(body,"Review job in Craft",func():
		if not review_job.disabled:_review_job.call(_selected_job))
	notice=UI.hint(body,"")
	visibility_changed.connect(func():
		if is_visible_in_tree() and body.visible:refresh())
	review_recipe.disabled=true;review_job.disabled=true;policy.disabled=true

func _button(parent:Container,caption:String,callback:Callable)->Button:
	var b:=Button.new();b.text=caption;b.custom_minimum_size.y=48;b.pressed.connect(callback);parent.add_child(b);return b

func _current()->Dictionary:
	var c:Variant=_context.call() if _context.is_valid() else {}
	return c if c is Dictionary else {}

func _process(_dt:float)->void:
	if not is_visible_in_tree() or not body.visible:return
	var t:=Time.get_ticks_msec()
	if t-_last_ms<250:return
	_last_ms=t;refresh()

func refresh(force:bool=false)->void:
	if not is_visible_in_tree() or body==null or not body.visible:return
	var c:=_current();var world:=str(c.get("world",""));var site:Dictionary=c.get("site",{});var id:=str(site.get("id",""));var actor:=str(c.get("actor_id",""))
	if world!=_world:_world=world;_catalog=[];_selected_job="";receipt={};notice.text=""
	var sig:="%s|%s|%s|%s|%s"%[world,c.get("hash",""),c.get("busy",true),id,actor]
	if not force and sig==_signature:return
	_signature=sig
	if world.is_empty() or c.get("busy",true):
		receipt={};site_receipt={};jobs=[];job_choice.clear();overview.text="Wait for completed native day."
		experience.text="";readiness.text="";job_detail.text="";policy.disabled=true;review_recipe.disabled=true;review_job.disabled=true;return
	receipt=c.session.work_status(actor if not actor.is_empty() else "0")
	if not receipt.get("ok",false):
		overview.text="Native work evidence unavailable.";site_receipt={};jobs=[];job_choice.clear()
		experience.text="";readiness.text="";job_detail.text="";policy.disabled=true;review_recipe.disabled=true;review_job.disabled=true;return
	policy.set_pressed_no_signal(receipt.enabled);policy.disabled=c.get("game_over",false)
	if _catalog.is_empty():
		var catalog:Dictionary=c.session.recipes_native()
		if catalog.ok:_catalog=catalog.rows
	site_receipt={};jobs=[];job_choice.clear()
	if not id.is_empty():
		site_receipt=c.session.production_site(id)
		var page:Dictionary=c.session.processing_page()
		if page.ok:
			for j in page.rows:
				if j.site==id:
					jobs.append(j);job_choice.add_item("#%s • %s • %s"%[j.id,Guide.RECIPE_NAMES[int(j.recipe)],STATES[int(j.state)]])
					job_choice.set_item_metadata(job_choice.item_count-1,j.id)
	if site_receipt.get("ok",false):
		var workers:Dictionary={};var open:=0
		for j in jobs:
			if int(j.state)==1:
				open+=1
				if j.worker!="0":workers[j.worker]=true
		overview.text="Camp #%s • %d residents. Real shelter %s, storage %s. Native communal capacity %d, hand tools %d / remaining uses %d."%[id,int(site_receipt.members),"built" if site_receipt.shelter_present else "absent","built" if site_receipt.storage_present else "absent",int(site_receipt.capacity),int(site_receipt.goods[0]),int(site_receipt.tool_uses)]
		overview.text+="\nIn recent job window: %d open requests, %d distinct recorded leased workers."%[open,workers.size()]
	else:overview.text="Choose an actual camp to see stock, conditions and work."
	overview.text+="\nWorldwide actual practice profiles: %d. After %d same-domain recorded work days an eligible volunteer may perform one extra useful labor unit. No profession or skill granted."%[int(receipt.profiles),int(receipt.threshold)]
	var lines:PackedStringArray=["Recorded worldwide practice (days / useful work / bonus):"]
	for i in 5:
		lines.append("%s: %s / %s / %s"%[DOMAINS[i],receipt.days[i],receipt.work[i],receipt.bonus[i]])
	var resident:Variant=receipt.resident
	if resident!=null:
		lines.append("Selected resident #%s • general skill %d • health %d/100 • fatigue %d/100."%[resident.id,int(resident.skill),int(resident.health),int(resident.fatigue)])
		var p:Variant=resident.practice
		if p==null:lines.append("No recorded processing practice. This is not a profession.")
		else:
			for i in 5:lines.append("%s: %d days, %d useful work."%[DOMAINS[i],int(p.days[i]),int(p.work[i])])
			lines.append("Last real work: Day %d • job #%s • %s • %d useful units."%[int(p.last_day),p.last_job,DOMAINS[int(p.last_domain)],int(p.last_units)])
	else:lines.append("Select a living adult resident for individual practice.")
	experience.text="\n".join(lines)
	# All 17 recipe IDs and exact domain assignment are queried from native.
	for i in recipe_choice.item_count:
		var suffix:="Unknown"
		if _catalog.size()==17 and site_receipt.get("ok",false):
			suffix="Known checks met" if _blockers(i).is_empty() else "Blocked"
		recipe_choice.set_item_text(i,Guide.RECIPE_NAMES[i]+" • "+suffix)
	_show_recipe()
	var found:=false
	for i in job_choice.item_count:
		if job_choice.get_item_metadata(i)==_selected_job:job_choice.select(i);found=true;break
	if not found and job_choice.item_count>0:
		job_choice.select(job_choice.item_count-1);_selected_job=job_choice.get_selected_metadata()
	elif job_choice.item_count==0:_selected_job=""
	_show_job()

func _blockers(id:int)->Array[String]:
	var blockers:Array[String]=Guide._site_blockers(_catalog[id],site_receipt)
	for j in jobs:
		if int(j.recipe)==id and int(j.state)==1:
			blockers.append("Recent open request for same recipe.");break
	return blockers

func _show_recipe()->void:
	review_recipe.disabled=true
	if not receipt.get("ok",false) or _catalog.size()!=17 or not site_receipt.get("ok",false):
		readiness.text="Actual recipe/site receipt unavailable.";return
	var id:=_selected_recipe;var r:Dictionary=_catalog[id];var blocked:=_blockers(id)
	readiness.text="%s • %s • %d required work units • worker skill %d."%[Guide.RECIPE_NAMES[id],DOMAINS[int(receipt.domains[id])],int(r.labor),int(r.skill)]
	readiness.text+="\n"+("Known site checks met; native still validates prerequisites and worker eligibility." if blocked.is_empty() else "\n".join(blocked))
	if not _current().get("actor_here",false):readiness.text+="\nSelect a co-located adult to propose; native checks actual membership."
	var person:Variant=receipt.resident
	if person!=null and int(person.skill)<int(r.skill):readiness.text+="\nSelected adult's current general skill is below the worker requirement. They are not assigned work by making a proposal."
	review_recipe.disabled=false

func _show_job()->void:
	review_job.disabled=true;job_detail.text="No job selected in recent window."
	for j in jobs:
		if j.id!=_selected_job:continue
		job_detail.text="#%s • %s • %d/%d useful work • %d refusals / %d released leases • reported output %d."%[j.id,STATES[int(j.state)],int(j.progress),int(j.required),int(j.refusals),int(j.releases),int(j.result_units)]
		if int(j.state)==1 and j.worker!="0":job_detail.text+="\nRecorded worker #%s • lease through Day %d."%[j.worker,int(j.lease_until)]
		elif int(j.state)==1:job_detail.text+="\nAwaiting voluntary worker."
		review_job.disabled=false;return

func _policy(on:bool)->void:
	var c:=_current()
	if c.get("busy",true):refresh(true);return
	var r:Dictionary=c.session.set_work_proficiency(on)
	notice.text="Native processing experience policy updated." if r.ok else "Native work policy rejected."
	if r.ok:_outcome.call(notice.text)
	refresh(true)
