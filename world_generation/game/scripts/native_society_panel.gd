extends VBoxContainer
## Explicitly expanded, bounded read-only population and significant public
## life records; no households/relationships inferred or reproduction controls.
const UI=preload("res://game/scripts/native_management_panel.gd")
const STAGE=["Unknown","Infant","Young child","Child","Adolescent","Adult","Elder"]
const LIFE=["Unknown","Living","Deceased","Worldbound Guardian","Retired (synthetic)"]
const PAGE_SIZE:=20
var _context:Callable
var _signature:=""
var _world:=""
var _first:="1"
var _last_ms:=-1000
var _selected:=""
var receipt:Dictionary={}
var toggle:Button
var body:VBoxContainer
var summary:Label
var history:Label
var records:OptionButton
var detail:Label
var counter:Label
var previous:Button
var next:Button

func configure(context:Callable)->void:
	_context=context
	UI.heading(self,"Population & history")
	toggle=_button(self,"Open population records",func():
		body.visible=not body.visible
		toggle.text="Hide population records" if body.visible else "Open population records"
		if body.visible:refresh())
	body=VBoxContainer.new();add_child(body);body.hide();body.add_theme_constant_override("separation",6)
	UI.hint(body,"Global native records, independent of camera. Parent and guardian links reflect recorded identity, not a household registry. No private relationship choices or direct reproduction controls.")
	summary=UI.hint(body,"No active native world.")
	var pager:=HBoxContainer.new();body.add_child(pager)
	previous=_button(pager,"Previous",func():_first=str(maxi(1,int(_first)-PAGE_SIZE));refresh(true))
	counter=UI.hint(pager,"Page");counter.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	next=_button(pager,"Next",func():
		if receipt.get("next","0")!="0":_first=receipt.next;refresh(true))
	records=UI.option(body);records.clip_text=true
	records.item_selected.connect(func(i):_selected=str(records.get_item_metadata(i));_show_record())
	detail=UI.hint(body,"No selected record.")
	UI.heading(body,"Public life history")
	history=UI.hint(body,"")
	visibility_changed.connect(func():
		if is_visible_in_tree() and body.visible:refresh())
	previous.disabled=true;next.disabled=true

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
	var c:=_current()
	var world:=str(c.get("world",""))
	if _world!=world:
		_world=world;_first="1";_selected="";receipt={}
	var signature:="%s|%s|%s|%s"%[world,c.get("hash",""),c.get("busy",true),_first]
	if not force and signature==_signature:return
	_signature=signature
	if world.is_empty() or c.get("busy",true):
		receipt={};summary.text="No active native world." if world.is_empty() else "Wait for completed native day."
		records.clear();detail.text="";history.text="";counter.text="Page unavailable";previous.disabled=true;next.disabled=true;return
	receipt=c.session.society_page(_first,PAGE_SIZE)
	if not receipt.get("ok",false):
		summary.text="Public population data unavailable.";records.clear();detail.text="";history.text=""
		previous.disabled=true;next.disabled=true;return
	summary.text="Worldwide: %d living humans • %d living entities • %d nonliving records • %d total records.\nLOD tiers S0–S4: %s / %s / %s / %s / %s."%[int(receipt.humans),int(receipt.living),int(receipt.records)-int(receipt.living),int(receipt.records),int(receipt.tiers[0]),int(receipt.tiers[1]),int(receipt.tiers[2]),int(receipt.tiers[3]),int(receipt.tiers[4])]
	var stages:=[0,0,0,0,0,0,0]
	var lives:=[0,0,0,0,0]
	var page_humans:=0
	for row in receipt.rows:
		lives[int(row.life)]+=1
		if row.species==1:
			page_humans+=1
			if row.life==1:stages[int(row.stage)]+=1
	summary.text+="\nThis page only: Human %d, other %d • living %d, deceased %d, guardians %d, retired %d.\nLiving human stages on this page: infant %d, young child %d, child %d, adolescent %d, adult %d, elder %d."%[page_humans,receipt.rows.size()-page_humans,lives[1],lives[2],lives[3],lives[4],stages[1],stages[2],stages[3],stages[4],stages[5],stages[6]]
	counter.text="%s–%d / %d"%[receipt.first,int(receipt.first)+receipt.rows.size()-1,int(receipt.records)]
	previous.disabled=int(receipt.first)<=1;next.disabled=receipt.next=="0"
	records.clear()
	for row in receipt.rows:
		records.add_item("#%s %s • %d yr • %s"%[row.id,row.name,int(row.age),LIFE[int(row.life)]])
		records.set_item_metadata(records.item_count-1,row.id)
	var found:=false
	for i in records.item_count:
		if records.get_item_metadata(i)==_selected:records.select(i);found=true;break
	if not found and records.item_count>0:
		records.select(0);_selected=records.get_item_metadata(0)
	_show_record()
	var lines:PackedStringArray=["Worldwide lifetime event totals: births %s • biological lives ended/ascension %s • guardianships accepted %s. Recent public events (bounded recent window, not exhaustive):"%[receipt.births,receipt.life_ended,receipt.guardianships]]
	for e in receipt.events:
		match int(e.kind):
			4:lines.append("Day %d • Guardianship recorded: resident #%s and dependent #%s"%[int(e.day),e.actor,e.peer])
			10:lines.append("Day %d • Birth: resident #%s"%[int(e.day),e.actor])
			11:lines.append("Day %d • Resident #%s: %s"%[int(e.day),e.actor,"Worldbound Guardian" if int(e.life)==3 else "Life ended"])
	if receipt.events.is_empty():lines.append("No public life events in recent window.")
	history.text="\n".join(lines)

func _show_record()->void:
	detail.text="No selected record."
	for row in receipt.get("rows",[]):
		if row.id!=_selected:continue
		var species:="Human" if row.species==1 else "Other native species (detail %d)"%int(row.detail)
		detail.text="#%s %s • %s • %d years • %s"%[row.id,row.name,species,int(row.age),LIFE[int(row.life)]]
		if row.species==1:
			detail.text+="\nLife stage: "+STAGE[int(row.stage)]
			detail.text+="\nRecorded birth: "+("Day %d"%int(row.birth_day) if row.birth_day!=null else "not recorded in simulation")
			var parents:PackedStringArray=[];var guardians:PackedStringArray=[]
			for id in row.parents:
				if id!="0":parents.append("#"+id)
			for id in row.guardians:guardians.append("#"+id)
			detail.text+="\nRecorded parent IDs: "+(", ".join(parents) if not parents.is_empty() else "none recorded")
			detail.text+="\nRecorded guardian IDs: "+(", ".join(guardians) if not guardians.is_empty() else "none recorded")
		if row.life==1:detail.text+="\nSimulation tier: S%d"%int(row.lod)
		break
