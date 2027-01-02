extends VBoxContainer
## Dedicated optional housing parcel control. Normal Direct Build remains
## independent. Exact owner review at map focus and an explicit second tap.
var provider:Callable
var reviewer:Callable
var dispatch:Callable
var resource_name:Callable
var home:OptionButton
var rotation_button:Button
var review_button:Button
var enable_button:Button
var parcel:OptionButton
var disable_button:Button
var detail:RichTextLabel
var _quote:Dictionary={}
var _orientation:=0

func configure(p:Callable,r:Callable,d:Callable,n:Callable)->void:
	provider=p;reviewer=r;dispatch=d;resource_name=n
	var top:=HBoxContainer.new();add_child(top)
	home=OptionButton.new();home.name="ResidentialHome";home.size_flags_horizontal=Control.SIZE_EXPAND_FILL;home.clip_text=true;top.add_child(home)
	rotation_button=_button(top,"Rotate 0°","ResidentialRotate",func():
		_orientation=(_orientation+90)%360;rotation_button.text="Rotate %d°"%_orientation;_reset())
	home.item_selected.connect(func(_i):_reset())
	var actions:=HBoxContainer.new();add_child(actions)
	review_button=_button(actions,"Review at map center","ResidentialReview",_review)
	enable_button=_button(actions,"Enable parcel","ResidentialEnable",_enable)
	var controls:=HBoxContainer.new();add_child(controls)
	parcel=OptionButton.new();parcel.name="ResidentialParcel";parcel.clip_text=true;parcel.size_flags_horizontal=Control.SIZE_EXPAND_FILL;controls.add_child(parcel)
	disable_button=_button(controls,"Disable parcel","ResidentialDisable",_disable)
	parcel.item_selected.connect(func(_i):disable_button.disabled=parcel.selected<0 or not bool(parcel.get_item_metadata(parcel.selected).enabled))
	detail=RichTextLabel.new();detail.name="ResidentialDetail";detail.scroll_active=true;detail.size_flags_vertical=Control.SIZE_EXPAND_FILL;detail.custom_minimum_size.y=24;add_child(detail)
	_reset()

func _button(parent:Control,caption:String,node_name:String,callback:Callable)->Button:
	var b:=Button.new();b.text=caption;b.name=node_name;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.clip_text=true;parent.add_child(b);b.pressed.connect(callback);return b

func set_touch_style(touch:float,font:int)->void:
	for b in [home,rotation_button,review_button,enable_button,parcel,disable_button]:
		b.custom_minimum_size.y=touch;b.add_theme_font_size_override("font_size",font)
	for opt in [home,parcel]:
		opt.get_popup().add_theme_font_size_override("font_size",font)
		opt.get_popup().add_theme_constant_override("v_separation",maxi(8,roundi(touch-font*1.3)))
	detail.add_theme_font_size_override("normal_font_size",font)

func refresh()->void:
	var state:Dictionary=provider.call() if provider.is_valid() else {}
	home.clear()
	for row in state.get("homes",[]):
		home.add_item(str(row.name));home.set_item_metadata(home.item_count-1,row.id)
	parcel.clear()
	for row in state.get("parcels",[]):
		parcel.add_item("%s · %s"%[row.name,row.status]);parcel.set_item_metadata(parcel.item_count-1,row)
	review_button.disabled=home.item_count==0 or parcel.item_count>=int(state.get("parcel_limit",16))
	disable_button.disabled=parcel.item_count==0 or parcel.selected<0 or not bool(parcel.get_item_metadata(parcel.selected).enabled)
	_reset()
	var d:Dictionary=state.get("demand",{})
	detail.text="Center the map on a clear road-front site before opening this panel.\n%d resident beds needed; %d already committed. %d/%d historical parcels. Review the exact paid home before enabling. Existing projects remain ordinary construction."%[int(d.get("unmet_beds",0)),int(d.get("already_committed_beds",0)),parcel.item_count,int(state.get("parcel_limit",16))]

func _reset()->void:
	_quote={};enable_button.disabled=true
	if is_instance_valid(detail):detail.text="Review this housing parcel before enabling."

func _review()->void:
	if home.selected<0 or not reviewer.is_valid():return
	_quote=reviewer.call(str(home.get_item_metadata(home.selected)),_orientation)
	enable_button.disabled=not bool(_quote.get("ok",false))
	if enable_button.disabled:
		detail.text=str(_quote.get("reason","Site review unavailable."));return
	var materials:Array=[]
	for res in _quote.bill:
		materials.append("%s × %d"%[str(resource_name.call(res)),int(_quote.bill[res])])
	var shortage:Array=[]
	for res in _quote.materials_missing:
		shortage.append("%s × %d"%[str(resource_name.call(res)),int(_quote.materials_missing[res])])
	detail.text="%s • %d × %d tiles • %d m maintained road frontage\n%d beds • %d crew-hours\nMaterials: %s\n%s\n%d resident beds still needed. Enabling waits for real demand and supplies; no building is free."%[_quote.name,int(_quote.tiles.width),int(_quote.tiles.depth),int(_quote.frontage_m),int(_quote.capacity),int(_quote.labor),", ".join(materials),"All bill materials accessible." if shortage.is_empty() else "Still missing: "+", ".join(shortage),int(_quote.demand.unmet_beds)]

func _enable()->void:
	if enable_button.disabled or _quote.is_empty():return
	var q:=_quote
	var result:Dictionary=dispatch.call({"api":1,"action":"create_residential_parcel","definition_id":q.definition_id,"point":q.point,"orientation":q.orientation,"token":q.token})
	refresh();detail.text=str(result.get("reason","Request unavailable."))

func _disable()->void:
	if parcel.selected<0 or disable_button.disabled:return
	var row:Dictionary=parcel.get_item_metadata(parcel.selected)
	var result:Dictionary=dispatch.call({"api":1,"action":"disable_residential_parcel","parcel":row.id})
	refresh();detail.text=str(result.get("reason","Request unavailable."))
