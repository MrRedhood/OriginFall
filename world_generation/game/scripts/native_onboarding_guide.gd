extends Control
## Read-only guidance for the actual native world. No command dispatch,
## inventory creation, template settlement, forced actor or calendar change.
const UI=preload("res://game/ui/workbench_theme.gd")
const TOUCH:=48.0
# Verified native StructureKind::BasicShelter recipe(), OriginAI 755e27c
# src/world_v3/settlements.rs. Game units only; native command remains final.
const SHELTER_RAW:=[0,0,10,4,2,0]
const RAW_NAMES:=["Food","Water","Wood","Stone","Fiber","Medicine"]
var panel:PanelContainer
var open_button:Button
var hide_button:Button
var route_button:Button
var focus_button:Button
var title:Label
var body:Label
var step_label:Label
var scroll:ScrollContainer
var _top:Control
var _drawer:Control
var _context:Callable
var _receipts:Callable
var _focus:Callable
var _cached_key:=""
var _last_refresh:=-1000
var _layout_pending:=false
var current:Dictionary={}

func configure(root:Control,top:Control,drawer:Control,context:Callable,receipts:Callable,focus:Callable)->void:
	_top=top;_drawer=drawer;_context=context;_receipts=receipts;_focus=focus
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	root.add_child(self);set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	resized.connect(_queue_layout);_top.resized.connect(_queue_layout)
	panel.minimum_size_changed.connect(_queue_layout)
	_drawer.panel.visibility_changed.connect(func():
		if _drawer.panel.visible and is_open():close_guide())
	_queue_layout()

func _button(parent:Control,caption:String,callback:Callable)->Button:
	var b:=Button.new();b.text=caption;b.custom_minimum_size.y=TOUCH
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.pressed.connect(callback);parent.add_child(b);return b

func _build()->void:
	open_button=_button(self,"First steps",open_guide);open_button.name="OpenNativeFirstSteps";open_button.custom_minimum_size.x=144
	panel=PanelContainer.new();panel.name="NativeOnboardingGuide";panel.add_theme_stylebox_override("panel",UI.panel_box(10,8));add_child(panel)
	var col:=VBoxContainer.new();col.add_theme_constant_override("separation",5);panel.add_child(col)
	var header:=HBoxContainer.new();col.add_child(header)
	var label:=Label.new();label.text="First settlement";label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;label.add_theme_font_size_override("font_size",18);header.add_child(label)
	hide_button=_button(header,"Hide",close_guide);hide_button.name="HideNativeFirstSteps";hide_button.custom_minimum_size.x=60;hide_button.size_flags_horizontal=Control.SIZE_FILL
	step_label=Label.new();step_label.add_theme_color_override("font_color",UI.TEAL);step_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;col.add_child(step_label)
	scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(scroll)
	var stack:=VBoxContainer.new();stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL;stack.add_theme_constant_override("separation",8);scroll.add_child(stack)
	title=Label.new();title.add_theme_font_size_override("font_size",18);title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stack.add_child(title)
	body=Label.new();body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stack.add_child(body)
	var notice:=Label.new();notice.text="Native local world only: autonomous decisions, native game units. Independent spherical workshop is separate.";notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;notice.add_theme_color_override("font_color",UI.MUTED);notice.add_theme_font_size_override("font_size",13);stack.add_child(notice)
	var footer:=HBoxContainer.new();col.add_child(footer)
	route_button=_button(footer,"Show controls",_navigate);route_button.name="NativeGuideNavigate";route_button.add_theme_font_size_override("font_size",14)
	focus_button=_button(footer,"Focus camp",_focus_site);focus_button.name="NativeGuideFocusSite";focus_button.add_theme_font_size_override("font_size",14)
	focus_button.hide();panel.hide();set_process(false)

func is_open()->bool:
	return panel!=null and panel.visible

func open_guide()->void:
	_drawer.close_drawer()
	panel.show();open_button.hide();set_process(true)
	_refresh(true);_queue_layout()

func close_guide()->void:
	panel.hide();open_button.show();set_process(false);_queue_layout()

func _navigate()->void:
	# These are navigation actions only; intentionally no pressed signal on
	# New founders/Play/+1 day/Request supplies/Propose construction/Craft.
	var route:=int(current.get("route",-1))
	close_guide()
	if route>=0 and route<_drawer.pages.size():_drawer.open_drawer();_drawer.show_page(route)

func _focus_site()->void:
	if not _context.is_valid() or not _focus.is_valid():return
	var view:Variant=_context.call()
	var site:Variant=view.get("site",{}) if view is Dictionary else {}
	if not view is Dictionary or view.get("busy",true) or not site is Dictionary or site.get("id","")!=current.get("focus_site","") or str(site.get("id","")).is_empty():return
	_focus.call(str(site.id))
	close_guide()

func _process(_delta:float)->void:
	var now:=Time.get_ticks_msec()
	if now-_last_refresh>=250:
		_last_refresh=now;_refresh()

func _refresh(force:bool=false)->void:
	if not _context.is_valid():return
	var raw:Variant=_context.call()
	var view:Dictionary=raw if raw is Dictionary else {}
	var key:="|".join([str(view.get("world","")),str(view.get("hash","")),str(view.get("busy",true)),str(view.get("site",{}).get("id","")),str(view.get("actor_id","")),str(view.get("tracked",""))])
	if not force and key==_cached_key:return
	_cached_key=key
	var receipts:Dictionary={}
	if not view.is_empty() and not view.get("busy",true) and _receipts.is_valid():
		var result:Variant=_receipts.call()
		if result is Dictionary:receipts=result
	var next:=project_view(view,receipts)
	if current.get("stage")!=next.stage:scroll.scroll_vertical=0
	current=next
	step_label.text=current.step;title.text=current.title;body.text=current.detail
	route_button.text=current.action;focus_button.visible=not str(current.get("focus_site","")).is_empty()
	_queue_layout()

static func _view(stage:String,step:String,title_text:String,detail:String,route:int=-1,action:String="Show controls",focus_site:String="")->Dictionary:
	return {"stage":stage,"step":step,"title":title_text,"detail":detail,"route":route,"action":action,"focus_site":focus_site}

static func _counts(values:Variant,count:int)->bool:
	if not values is Array or values.size()!=count:return false
	for n in values:
		if not (n is int or n is float) or not is_finite(float(n)) or float(n)!=floor(float(n)) or float(n)<0 or float(n)>4294967295:return false
	return true

static func _amounts(need:Array,available:Array)->String:
	if not _counts(need,6) or not _counts(available,6):return "Material receipt unavailable."
	var lines:Array[String]=[]
	for i in 6:
		if int(need[i])>0:
			lines.append("%s %d/%d%s"%[RAW_NAMES[i],int(available[i]),int(need[i])," (missing %d)"%maxi(0,int(need[i])-int(available[i])) if int(available[i])<int(need[i]) else ""])
	return " · ".join(lines) if not lines.is_empty() else "No fixed raw inputs."

static func _material_short(need:Array,available:Array)->bool:
	if not _counts(need,6) or not _counts(available,6):return true
	for i in 6:
		if int(available[i])<int(need[i]):return true
	return false

## Pure projection of actual bounded native receipts. Unknown or outdated
## sources fail closed; no state mutations or implicit orders.
static func project_view(view:Dictionary,receipts:Dictionary)->Dictionary:
	if view.is_empty():
		return _view("arrival","1 / 5  ·  Arrival","Start the five founders","New founders above starts five canonical people with no supplies, tools or shelter. Choose a seed, or Load a native checkpoint. The guide never starts a world.")
	if view.get("game_over",false):
		return _view("ended","Native world status","No living biological humans","The native owner reports extinction. The guide cannot resume or create inhabitants. Use the world controls for your checkpoint or return to the menu.")
	if view.get("busy",true):
		return _view("updating","Completed-day view","Native work is updating","Use Pause above to finish or inspect a completed-day view. Instructions wait for current native receipts; no old stock is treated as available.")
	var policy:Dictionary=receipts.get("policy",{})
	var site:Dictionary=view.get("site",{})
	if not policy.get("ok",false):
		return _view("unavailable","2 / 5  ·  Camp","Settlement data unavailable","Open Settlement to inspect the current native state. Founding is voluntary; unavailable information is not evidence of a camp.",1,"Settlement")
	if int(policy.get("occupied",-1))==0:
		var text:="Five founders start without supplies; current living humans: %d. "%int(view.get("humans",0))
		text+="Autonomous founding is enabled. Use Play or +1 day above, allow citizens to survive and choose a camp. A camp is not guaranteed." if policy.get("autonomy",false) else "Autonomous founding is disabled. Review Settlement policies and enable it if desired; citizens still choose whether to found."
		return _view("await_camp","2 / 5  ·  Camp","Wait for a voluntary camp",text,1,"Settlement")
	if not site.has("id") or int(site.get("members",0))<=0 or int(site.get("lifecycle",0))!=1:
		return _view("choose_camp","2 / 5  ·  Camp","Select an occupied native camp","The native owner reports %d occupied settlement(s). Choose an actual occupied camp in Settlement. Do not infer materials from a vacant or unseen site."%int(policy.occupied),1,"Settlement")
	var site_id:=str(site.id)
	var prefix:="%s · %d residents. "%[str(site.get("name","Native camp")),int(site.members)]
	if not view.get("actor_here",false):
		return _view("choose_resident","3 / 5  ·  Resident","Choose a resident at the camp",prefix+"Select a living adult in Residents at this camp cell. Native membership, willingness and other conditions still determine whether proposals are accepted.",0,"Residents",site_id)
	var raw:Variant=site.get("raw",[])
	if not _counts(raw,6):
		return _view("unavailable","3 / 5  ·  Supplies","Native material data unavailable",prefix+"Inspect the selected site in Settlement; do not assume materials exist.",1,"Settlement",site_id)
	if not site.get("shelter",false):
		if int(site.get("project",0))>0:
			var project_name:="Shelter" if int(site.project)==1 else "Storage"
			return _view("building","4 / 5  ·  Construction",project_name+" project in progress",prefix+"Native work: %d/%d. Advance game time using the top controls; workers choose whether to contribute. No completion date is promised."%[int(site.get("work",0)),int(site.get("required",0))],1,"Settlement",site_id)
		if _material_short(SHELTER_RAW,raw):
			var task:Dictionary=receipts.get("supply",{})
			var details:=prefix+"Shelter material target (native game units): "+_amounts(SHELTER_RAW,raw)+". Choose a missing resource and quantity in Settlement, then Request supplies. Actual stock and workers are validated by OriginAI."
			if task.get("ok",false) and str(task.get("site",""))==site_id:
				details+="\nLatest tracked supply: %s %d/%d, %d workers."%[RAW_NAMES[clampi(int(task.get("resource",0)),0,5)],int(task.get("progress",0)),int(task.get("required",0)),int(task.get("workers",0))]
			return _view("supplies","3 / 5  ·  Supplies","Gather shelter materials",details,1,"Settlement",site_id)
		return _view("propose_shelter","4 / 5  ·  Construction","Propose basic shelter",prefix+"Current native stock meets the pinned material target: "+_amounts(SHELTER_RAW,raw)+". Choose Basic shelter and Propose construction in Settlement. Native reservations, membership and voluntary labor still decide.",1,"Settlement",site_id)
	var detail:=prefix+"Native shelter exists. Open Craft to read real recipe prerequisites and request labor. No tool or worker is granted automatically."
	var recipe:Dictionary=receipts.get("hand_tool",{})
	if recipe.get("id",-1)==0 and _counts(recipe.get("raw"),6):
		detail+="\nPrimitive hand tool raw inputs: "+_amounts(recipe.raw,raw)+". Labor units: %d; minimum worker skill: %d."%[int(recipe.get("labor",0)),int(recipe.get("skill",0))]
		var goods:Variant=site.get("goods",[])
		if _counts(goods,15):detail+=" Hand tools currently in camp: %d."%int(goods[0])
		if recipe.get("needs_tool",true)==false:detail+=" This recipe does not itself require a hand tool."
	var job:Dictionary=receipts.get("hand_tool_job",{})
	if str(job.get("site",""))==site_id and int(job.get("recipe",-1))==0 and int(job.get("state",0))==1:
		detail+="\nOpen hand-tool job: %d/%d native work; worker %s."%[int(job.get("progress",0)),int(job.get("required",0)),"not assigned" if str(job.get("worker","0"))=="0" else str(job.worker)]
		return _view("craft_job","5 / 5  ·  Craft","Hand-tool labor requested",detail,3,"Craft",site_id)
	return _view("craft","5 / 5  ·  Craft","Learn native production",detail,3,"Craft",site_id)

func _queue_layout()->void:
	if _layout_pending:return
	_layout_pending=true;_layout.call_deferred()

func _layout()->void:
	_layout_pending=false
	if not is_inside_tree() or panel==null:return
	var left:=8.0;var bottom:=8.0;var top:=8.0
	if OS.get_name()=="Android":
		var safe:=DisplayServer.get_display_safe_area()
		if safe.size.x>0 and safe.size.y>0:
			var inv:=get_screen_transform().affine_inverse()
			var a:=inv*Vector2(safe.position);var b:=inv*Vector2(safe.end)
			if a.is_finite() and b.is_finite() and b.y>a.y:
				left=maxf(left,clampf(a.x,0,size.x*.25));bottom=maxf(bottom,clampf(size.y-b.y,0,size.y*.25))
	if is_instance_valid(_top):top=maxf(top,_top.get_global_rect().end.y-get_global_rect().position.y+8)
	var available:=maxf(1,size.y-top-bottom)
	var w:=minf(maxf(1,size.x-left-8),clampf(size.x*.42,300.0,350.0))
	var h:=minf(330.0,available)
	panel.position=Vector2(left,size.y-bottom-h);panel.size=Vector2(w,h)
	open_button.position=Vector2(left,size.y-bottom-TOUCH);open_button.size=Vector2(144,TOUCH)
