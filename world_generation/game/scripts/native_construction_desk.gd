extends VBoxContainer
## Two genuine native structure types, scoped to a registered camp. No
## arbitrary placement, private task inspection, independent stock or labor.
const UI=preload("res://game/scripts/native_management_panel.gd")
const NAMES=["","Basic shelter","Basic storage"]
# Pinned OriginAI v20 StructureKind::recipe/labor. Public snapshot supplies
# current project progress and built material condition, not a recipe catalog.
const MATERIALS=[[],[0,0,10,4,2,0],[0,0,8,6,2,0]]
const WORK=[0,12,8]
const RAW_NAMES=["Food","Water","Wood","Stone","Fiber","Medicine"]
var _context:Callable
var _post:Callable
var _cancel:Callable
var _focus:Callable
var _signature:=""
var _identity:=""
var _last_ms:=-1000
var selected_kind:=1
var cards:Array[Button]=[]
var receipt:Dictionary={}
var site_label:Label
var requirements:Label
var current:Label
var progress:ProgressBar
var build_button:Button
var cancel_button:Button
var focus_button:Button
var notice:Label

func configure(context:Callable,post:Callable,cancel:Callable,focus:Callable)->void:
	_context=context;_post=post;_cancel=cancel;_focus=focus
	UI.heading(self,"Construction desk")
	UI.hint(self,"Choose a structure for the selected registered camp. Native placement is one camp cell; no free placement, surveyed individual footprint or assigned crew. Supplies reserve upfront. Citizens choose whether to contribute work.")
	site_label=UI.hint(self,"Choose a camp.")
	focus_button=_button("Focus camp on map",func():
		var c:=_current()
		if not c.get("site",{}).is_empty():_focus.call(c.site.native_cell))
	for i in range(1,3):
		var b:=_button(NAMES[i],_choose.bind(i))
		b.icon=preload("res://game/ui/colony_art.gd").picture("BLD-000001" if i==1 else "BLD-000021")
		b.expand_icon=true;b.icon_alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_constant_override("icon_max_width",80)
		b.custom_minimum_size.y=78
		b.toggle_mode=true;cards.append(b)
	cards[0].set_pressed_no_signal(true)
	requirements=UI.hint(self,"")
	build_button=_button("Propose construction",_offer)
	UI.heading(self,"Current project")
	current=UI.hint(self,"No current project.")
	progress=ProgressBar.new();progress.show_percentage=false;progress.custom_minimum_size.y=12;add_child(progress)
	cancel_button=_button("Cancel current project",_cancel_project)
	notice=UI.hint(self,"")
	visibility_changed.connect(func():
		if is_visible_in_tree():refresh())
	refresh()

func _button(label:String,callback:Callable)->Button:
	var b:=Button.new();b.text=label;b.custom_minimum_size.y=48;b.pressed.connect(callback);add_child(b);return b

func _current()->Dictionary:
	var r:Variant=_context.call() if _context.is_valid() else {}
	return r if r is Dictionary else {}

func _choose(i:int)->void:
	selected_kind=i
	for j in cards.size():cards[j].set_pressed_no_signal(j+1==i)
	_show(_current())

func _process(_delta:float)->void:
	if not is_visible_in_tree():return
	var t:=Time.get_ticks_msec()
	if t-_last_ms<250:return
	_last_ms=t;refresh()

func refresh(force:bool=false)->void:
	if site_label==null or not is_visible_in_tree():return
	var c:=_current();var site:Dictionary=c.get("site",{})
	var identity:="%s|%s"%[c.get("world",""),site.get("id","")]
	if identity!=_identity:_identity=identity;receipt={};notice.text=""
	var sig:="%s|%s|%s|%s"%[identity,c.get("hash",""),c.get("busy",true),c.get("actor_id","")]
	if not force and sig==_signature:return
	_signature=sig
	if c.get("busy",true) or site.is_empty():receipt={}
	else:receipt=c.session.construction_status(str(site.id))
	_show(c)

func _show(c:Dictionary)->void:
	if build_button==null:return
	var site:Dictionary=c.get("site",{})
	var busy:bool=c.get("busy",true) or c.get("game_over",false)
	var ready:bool=receipt.get("ok",false) and not busy and not site.is_empty()
	var here:bool=c.get("actor_here",false)
	focus_button.disabled=site.is_empty()
	build_button.disabled=true;cancel_button.disabled=true
	var kind:=selected_kind
	var req:Array=MATERIALS[kind]
	var description:="Shelter offers native protection when usable." if kind==1 else "Storage raises communal raw capacity from 100 to 500 units when built."
	var pieces:PackedStringArray=[description,"Native recipe: %d work units. Game-balance raw units, not real material measurements."%WORK[kind]]
	for i in [2,3,4]:
		pieces.append("%s %d required"%[RAW_NAMES[i],req[i]])
	if not ready:
		for j in cards.size():cards[j].text=NAMES[j+1]
		site_label.text="Wait for completed native day." if busy else "Choose a camp."
		requirements.text="\n".join(pieces);current.text="No current construction receipt.";progress.value=0;return
	site_label.text="%s • native cell (%d,%d) • capacity %d • %d residents"%[site.name,int(receipt.x),int(receipt.y),int(receipt.capacity),int(receipt.members)]
	var missing:=false
	for j in range(1,3):
		var built:Variant=receipt.conditions[j-1]
		var suffix:="Built" if built!=null else ("In progress" if int(receipt.project)==j else "Not built")
		cards[j-1].text=NAMES[j]+" • "+suffix
	pieces.resize(2)
	for i in [2,3,4]:
		var amount:=int(receipt.raw[i])
		var lack:=maxi(0,int(req[i])-amount)
		if lack>0:missing=true
		pieces.append("%s %d/%d available%s"%[RAW_NAMES[i],amount,int(req[i])," • missing %d"%lack if lack>0 else ""])
	var condition:Variant=receipt.conditions[kind-1]
	if condition!=null:
		var materials:PackedStringArray=[]
		for i in [2,3,4]:materials.append("%s %d"%[RAW_NAMES[i],int(condition.material[i])])
		pieces.append("Built Day %d • durability %d/100 • repairs %d • last inspection Day %d"%[int(condition.built_day),int(condition.durability),int(condition.repairs),int(condition.last_inspection)])
		pieces.append("Actual structural material: "+", ".join(materials))
		pieces.append("Repair or demolition: Craft, when available.")
	elif int(receipt.project)==kind:pieces.append("Recipe already reserved for current project; available stock excludes escrow.")
	elif int(receipt.project)>0:pieces.append("Another project is active at this camp.")
	elif missing:pieces.append("Gather shortages through the Supply desk first.")
	elif not here:pieces.append("Select a co-located adult resident; native validates membership.")
	else:pieces.append("Material prerequisites available; native checks member and task limits.")
	requirements.text="\n".join(pieces)
	var active:=int(receipt.project)
	if active>0:
		var held:PackedStringArray=[]
		for i in [2,3,4]:held.append("%s %d"%[RAW_NAMES[i],MATERIALS[active][i]])
		current.text="%s • %d/%d actual work.\nNative reservation: %s.\nNo public crew/refusal count or finish date; workers are voluntary. Cancellation returns all reserved materials; expended labor is lost."%[NAMES[active],int(receipt.work),int(receipt.required),", ".join(held)]
		progress.max_value=float(receipt.required);progress.value=float(receipt.work)
	else:
		current.text="No active native project. Existing structures are recorded on the cards; cancelled project history is not exposed."
		progress.max_value=1;progress.value=0
	build_button.disabled=active>0 or condition!=null or missing or not here
	cancel_button.disabled=active==0 or not here

func _offer()->void:
	refresh()
	if build_button.disabled:return
	var r:Dictionary=_post.call(selected_kind)
	notice.text="Proposal accepted. Materials reserved; work not assigned." if r.ok else "Native construction refused. Check resident membership, stock and task limit."
	refresh(true)

func _cancel_project()->void:
	refresh()
	if cancel_button.disabled:return
	var r:Dictionary=_cancel.call()
	notice.text="Project cancelled. Reserved materials returned; worked time is lost." if r.ok else "Native cancellation refused."
	refresh(true)
