extends VBoxContainer
## Actual generic native crop plot. Shared processing owner supplies seed,
## planting/harvest and compost jobs. No separate stock or instant farming.
const Adapter=preload("res://game/scripts/originai_citizen_page_adapter.gd")
const UI=preload("res://game/scripts/native_management_panel.gd")
const IDS=[12,13,14,6]
const TITLES=["Select crop seed","Plant native plot","Harvest ripe crop","Make compost"]
const RAW=["Food","Water","Wood","Stone","Fiber","Medicine"]
const GOODS=["Hand tool","Split timber","Wood offcut","Dressed stone","Stone rubble","Cordage","Fiber residue","Tool scrap","Fuel","Aggregate","Organic waste","Compost","Crop seed","Treated water","Ash"]
const STATES=["Unknown","Open","Completed","Cancelled"]
var _context:Callable
var _outcome:Callable
var _signature:=""
var _identity:=""
var _last_ms:=-1000
var _selected:=""
var receipt:Dictionary={}
var jobs:Array=[]
var selected_job:Dictionary={}
var toggle:Button
var body:VBoxContainer
var policy:CheckButton
var status:Label
var crop_label:Label
var soil_label:Label
var progress:ProgressBar
var priority:SpinBox
var cards:Array[Button]=[]
var requirements:Array[Label]=[]
var records:OptionButton
var lookup:LineEdit
var lookup_button:Button
var detail:Label
var cancel_button:Button
var notice:Label

func configure(context:Callable,outcome:Callable)->void:
	_context=context;_outcome=outcome
	UI.heading(self,"Cultivation & food")
	toggle=_button(self,"Open cultivation desk",func():
		body.visible=not body.visible;toggle.text="Hide cultivation desk" if body.visible else "Open cultivation desk"
		if body.visible:refresh())
	body=VBoxContainer.new();add_child(body);body.hide();body.add_theme_constant_override("separation",6)
	UI.hint(body,"One generic primitive native crop plot per camp; seed/food units are game abstractions, not a named species. Planting and harvest require voluntary processing work, not instant placement.")
	status=UI.hint(body,"")
	crop_label=UI.hint(body,"")
	progress=ProgressBar.new();progress.max_value=20;progress.show_percentage=false;progress.custom_minimum_size.y=12;body.add_child(progress)
	UI.hint(body,"Twenty suitable in-game growth days; actual weather can delay or destroy crops. Native irrigation consumes existing communal water below moisture 35, retains four emergency units. No direct irrigation command or public weather forecast in this API.")
	policy=UI.toggle(body,"Persistent soil care (world policy)")
	policy.toggled.connect(_policy_changed)
	soil_label=UI.hint(body,"")
	UI.hint(body,"Tracked soil loses fertility after harvest. Fallow recovery: up to 1 point per 30 game days; actual volunteer can spend 1 free communal compost for up to 6 points. Enabling does not restore soil or alter existing planted fertility.")
	var row:=HBoxContainer.new();body.add_child(row);var l:=Label.new();l.text="Work priority";row.add_child(l)
	priority=UI.spin(row);priority.min_value=0;priority.max_value=100;priority.value=100
	for i in 4:
		requirements.append(UI.hint(body,TITLES[i]))
		cards.append(_button(body,TITLES[i]+" proposal",_offer.bind(i)))
	UI.heading(body,"Actual cultivation jobs")
	records=UI.option(body);records.clip_text=true
	records.item_selected.connect(func(i):
		_selected=records.get_item_metadata(i);_show_job())
	lookup=LineEdit.new();lookup.placeholder_text="Older farm job ID";lookup.custom_minimum_size.y=48;body.add_child(lookup)
	lookup_button=_button(body,"Find farm job",func():_selected=lookup.text.strip_edges();_show_job())
	detail=UI.hint(body,"")
	cancel_button=_button(body,"Cancel selected open job",_cancel)
	notice=UI.hint(body,"")
	visibility_changed.connect(func():
		if body.visible and is_visible_in_tree():refresh())
	for b in cards:b.disabled=true
	cancel_button.disabled=true

func _button(parent:Container,caption:String,callback:Callable)->Button:
	var b:=Button.new();b.text=caption;b.custom_minimum_size.y=48;b.pressed.connect(callback);parent.add_child(b);return b

func _current()->Dictionary:
	var c:Variant=_context.call() if _context.is_valid() else {}
	return c if c is Dictionary else {}

func _process(_delta:float)->void:
	if not is_visible_in_tree() or not body.visible:return
	var t:=Time.get_ticks_msec()
	if t-_last_ms<250:return
	_last_ms=t;refresh()

func refresh(force:bool=false)->void:
	if not is_visible_in_tree() or body==null or not body.visible:return
	var c:=_current();var site:Dictionary=c.get("site",{})
	var identity:="%s|%s"%[c.get("world",""),site.get("id","")]
	if _identity!=identity:
		_identity=identity;_selected="";receipt={};jobs=[];selected_job={};lookup.clear();notice.text=""
	var sig:="%s|%s|%s|%s"%[identity,c.get("hash",""),c.get("busy",true),c.get("actor_id","")]
	if not force and sig==_signature:return
	_signature=sig
	if c.get("busy",true) or site.is_empty():
		receipt={};jobs=[];selected_job={};records.clear();status.text="Wait for completed native day." if c.get("busy",true) else "Choose a native camp."
		crop_label.text="";soil_label.text="";detail.text="";progress.value=0;_controls();return
	receipt=c.session.farm_status(str(site.id))
	if not receipt.get("ok",false):
		jobs=[];selected_job={};status.text="Native farm data unavailable.";crop_label.text="";soil_label.text="";progress.value=0;detail.text="";records.clear();_controls();return
	var page:Dictionary=c.session.processing_page(0,20)
	jobs=[]
	if page.ok:
		for j in page.rows:
			if j.site==str(site.id) and int(j.recipe) in IDS:jobs.append(j)
	status.text="Camp owned food %d • water %d • crop seed %d • organic waste %d • compost %d."%[int(receipt.raw[0]),int(receipt.raw[1]),int(receipt.goods[12]),int(receipt.goods[10]),int(receipt.goods[11])]
	status.text+="\nWorldwide native ledger: %s seeds sown • %s food harvested • %s failed crops • %s water used for irrigation."%[receipt.sown,receipt.harvested,receipt.failed,receipt.irrigated_total]
	var crop:Variant=receipt.crop
	progress.value=0
	if crop==null:crop_label.text="No existing native crop plot."
	else:
		progress.value=int(crop.growth)
		crop_label.text="Planted Day %d • last growth Day %d • %d/20 suitable growth units.\nMoisture %d/100 • health %d/100 • planted fertility %d/100 • %d dry days • actual irrigation %d unit(s)."%[int(crop.planted_day),int(crop.last_growth_day),int(crop.growth),int(crop.moisture),int(crop.health),int(crop.fertility),int(crop.dry_days),int(crop.irrigated)]
		crop_label.text+="\nRipe: %d native food units available if harvested by willing workers and capacity permits."%int(crop["yield"]) if crop.ripe else "\nNot ripe. Harvest unavailable."
	var soil:Dictionary=receipt.soil
	policy.set_pressed_no_signal(receipt.soil_enabled)
	soil_label.text="Suitable native terrain." if soil.supported else "Unsuitable native terrain: seed selection and planting unavailable."
	if soil.supported:
		soil_label.text+="\nSoil base %d • current %d • %d recorded soil harvests • %d amendments."%[int(soil.base),int(soil.current),int(soil.harvests),int(soil.amendments)]
		soil_label.text+="\nDepleted %s • fallow recovery %s • compost recovery %s."%[soil.depleted,soil.recovered,soil.compost_recovered]
		if soil.fallow_anchor!=null:soil_label.text+=" Fallow clock Day %d."%int(soil.fallow_anchor)
		if soil.last_amend_day!=null:soil_label.text+=" Last amendment Day %d by resident #%s."%[int(soil.last_amend_day),soil.last_amender]
	records.clear()
	for j in jobs:
		records.add_item("#%s • %s • %s"%[j.id,TITLES[IDS.find(int(j.recipe))],STATES[int(j.state)]])
		records.set_item_metadata(records.item_count-1,j.id)
	if _selected.is_empty() and not jobs.is_empty():_selected=jobs.back().id
	for i in records.item_count:
		if records.get_item_metadata(i)==_selected:records.select(i);break
	_show_job()

func _controls()->void:
	if cancel_button==null:return
	var c:=_current();var ready:bool=receipt.get("ok",false) and not c.get("busy",true) and not c.get("game_over",false)
	var here:bool=c.get("actor_here",false)
	policy.disabled=not ready
	lookup_button.disabled=not ready
	cancel_button.disabled=not ready or not here or selected_job.get("state",0)!=1
	for i in 4:
		cards[i].disabled=true
		if not ready:
			requirements[i].text=TITLES[i]+": native conditions unavailable."
			continue
		var r:Dictionary=receipt.recipes[i]
		var lines:PackedStringArray=["%s • %d work • skill %d"%[TITLES[i],int(r.labor),int(r.skill)]]
		var blockers:PackedStringArray=[]
		for k in ["raw","input"]:
			var stock:Array=receipt.raw if k=="raw" else receipt.goods
			var names:Array=RAW if k=="raw" else GOODS
			for j in r[k].size():
				var needed:=int(r[k][j])
				if needed>0:
					lines.append("%s %d/%d available"%[names[j],int(stock[j]),needed])
					if int(stock[j])<needed:blockers.append("Missing "+names[j])
		var outputs:PackedStringArray=[]
		for j in r.output.size():
			if int(r.output[j])>0:outputs.append("%d %s"%[int(r.output[j]),GOODS[j]])
		if not outputs.is_empty():lines.append("Outputs: "+", ".join(outputs))
		if i<=1 and not receipt.soil.supported:blockers.append("Unsuitable native terrain")
		if i==1 and receipt.crop!=null:blockers.append("Existing crop")
		if i==2 and (receipt.crop==null or not receipt.crop.ripe):blockers.append("Requires ripe native crop")
		if i==2 and receipt.crop!=null and receipt.crop.ripe:lines.append("Current yield %d; native checks storage room."%int(receipt.crop["yield"]))
		for j in jobs:
			if int(j.recipe)==IDS[i] and int(j.state)==1:blockers.append("Existing open native job");break
		if not here:blockers.append("Select a co-located adult; native validates membership")
		if not blockers.is_empty():lines.append(", ".join(blockers))
		else:lines.append("Native checks stock, work and task capacity.")
		requirements[i].text="\n".join(lines)
		cards[i].disabled=not blockers.is_empty()

func _show_job()->void:
	selected_job={};detail.text="No selected job. Recent latest 20 worldwide processing jobs filtered to this camp."
	var c:=_current()
	if c.get("busy",true) or not receipt.get("ok",false) or _selected.is_empty():_controls();return
	for row in jobs:
		if row.id==_selected:selected_job=row;break
	if selected_job.is_empty() and Adapter._uint64_string(_selected) and int(_selected)>0 and int(_selected)<=20000:
		var page:Dictionary=c.session.processing_page(int(_selected),1)
		if page.ok and page.rows.size()==1 and page.rows[0].site==str(c.site.id) and int(page.rows[0].recipe) in IDS:selected_job=page.rows[0]
	if selected_job.is_empty():detail.text="No readable cultivation job at this camp.";_controls();return
	var r:=selected_job
	detail.text="#%s • %s • %s • %d/%d work • worker %s • refusals %d • output units %d"%[r.id,TITLES[IDS.find(int(r.recipe))],STATES[int(r.state)],int(r.progress),int(r.required),"unassigned" if r.worker=="0" else "#"+r.worker,int(r.refusals),int(r.result_units)]
	_controls()

func _policy_changed(on:bool)->void:
	var c:=_current()
	if c.get("busy",true):refresh(true);return
	var r:Dictionary=c.session.set_soil_care(on)
	notice.text="Native soil care policy updated." if r.ok else "Native soil policy refused."
	if r.ok:_outcome.call(notice.text)
	refresh(true)

func _offer(i:int)->void:
	refresh()
	if cards[i].disabled:return
	var c:=_current();var r:Dictionary=c.session.propose_processing(c.actor_id,str(c.site.id),IDS[i],int(priority.value))
	notice.text="Native job proposed; no worker assigned or instant yield." if r.ok else "Native proposal rejected; check local resident, conditions and capacity."
	if r.ok:_selected=r.job;_outcome.call(notice.text)
	refresh(true)

func _cancel()->void:
	refresh()
	if cancel_button.disabled:return
	var c:=_current();var r:Dictionary=c.session.cancel_processing(c.actor_id,_selected)
	notice.text="Native processing cancelled; any remaining reservation returned." if r.ok else "Native cancellation refused."
	if r.ok:_outcome.call(notice.text)
	refresh(true)
