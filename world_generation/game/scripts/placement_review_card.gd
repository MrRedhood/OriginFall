extends VBoxContainer
## A bounded presentation copy. Actual commands, reviewed-site ticket,
## costs, ownership and the camera remain in the existing workshop.
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const UI=preload("res://game/ui/workbench_theme.gd")
var thumb:TextureRect
var heading:HBoxContainer
var cost_label:Label
var full_detail:RichTextLabel
var rotate_button:Button
var plan_button:Button
var cancel_button:Button
var current:Dictionary={}
var _touch:=54.0
var _font:=16
var _style_applied:=false
func configure(rotate:Callable,place:Callable,cancel:Callable)->void:
	add_theme_constant_override("separation",5)
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	heading=HBoxContainer.new();add_child(heading)
	heading.size_flags_vertical=Control.SIZE_EXPAND_FILL
	thumb=TextureRect.new();thumb.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;thumb.custom_minimum_size.x=68
	heading.add_child(thumb)
	cost_label=Label.new();cost_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;cost_label.max_lines_visible=3;cost_label.clip_text=true;cost_label.add_theme_color_override("font_color",UI.MUTED);cost_label.size_flags_vertical=Control.SIZE_EXPAND_FILL;cost_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;heading.add_child(cost_label)
	full_detail=RichTextLabel.new();full_detail.fit_content=false;full_detail.scroll_active=true;full_detail.bbcode_enabled=false;full_detail.size_flags_vertical=Control.SIZE_EXPAND_FILL;add_child(full_detail);full_detail.hide()
	resized.connect(_adapt_detail)
	var actions:=HBoxContainer.new();actions.add_theme_constant_override("separation",4);add_child(actions)
	rotate_button=_action(actions,"Rotate",rotate)
	plan_button=_action(actions,"Plan",place);UI.apply_primary(plan_button)
	cancel_button=_action(actions,"Cancel",cancel)
	for spec in [[rotate_button,"#eeba60"],[plan_button,"#94d7bb"],[cancel_button,"#f6ac8c"]]:
		var button:Button=spec[0]
		button.add_theme_stylebox_override("normal",UI.box(Color(spec[1]),Color("#32524b"),22,5,2))
		button.add_theme_color_override("font_color",Color("#153536"))
	set_mobile_touch_style(_touch,_font)
	show_receipt({})
func _action(row:HBoxContainer,caption:String,callback:Callable)->Button:
	var b:=Button.new();b.text=caption;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.pressed.connect(callback);row.add_child(b);return b
func set_mobile_touch_style(height:float,font:int)->void:
	if not is_instance_valid(cost_label) or (_style_applied and _touch==height and _font==font):return
	_style_applied=true;_touch=height;_font=font
	cost_label.add_theme_font_size_override("font_size",maxi(12,font-1))
	for b in [rotate_button,plan_button,cancel_button]:
		b.custom_minimum_size=Vector2(0,height);b.add_theme_font_size_override("font_size",font)
	# Keep content readable in a shallow landscape panel. The full original
	# assessment (including every material and condition) remains one tap away.
	cost_label.custom_minimum_size.y=maxf(54.0,float(font+8)*2.0)
	full_detail.add_theme_font_size_override("normal_font_size",maxi(14,font-1))
	_adapt_detail()
func show_receipt(receipt:Dictionary)->void:
	if current==receipt and not receipt.is_empty():return
	var changed:bool=receipt.get("definition_id","")!=current.get("definition_id","")
	if changed:
		thumb.texture=preload("res://game/ui/colony_art.gd").picture(str(receipt.get("definition_id","")))
	current=receipt.duplicate(true)
	cost_label.text=str(receipt.get("summary","Select a building and review the site."))
	cost_label.tooltip_text=str(receipt.get("full_detail",cost_label.text))
	var bill:=str(receipt.get("bill",""))
	var detail:=(bill+"\n\n" if not bill.is_empty() else "")+str(receipt.get("full_detail",""))
	if full_detail.text!=detail:full_detail.text=detail
	if changed:full_detail.scroll_to_line(0)
	_adapt_detail()
	rotate_button.disabled=not bool(receipt.get("rotate",false))
	plan_button.disabled=not bool(receipt.get("plan",false))
	cancel_button.disabled=not bool(receipt.get("preview",false))
	cancel_button.text="Resume" if bool(receipt.get("cancelled",false)) else "Cancel"
	rotate_button.tooltip_text="Rotate the current footprint one cardinal step"
	plan_button.tooltip_text="Plan only this reviewed blueprint; construction still requires materials and labor"
	cancel_button.tooltip_text="Resume site preview" if bool(receipt.get("cancelled",false)) else "Cancel preview only; no placed project is removed"

func _adapt_detail()->void:
	if not is_instance_valid(full_detail):return
	var wide:=size.y*Geometry.screen_from_local(self).y.length()>=235.0
	thumb.visible=wide and thumb.texture!=null
	var show_costs:=wide or not str(current.get("bill","")).is_empty()
	if full_detail.is_visible()!=show_costs:
		full_detail.visible=show_costs
		heading.size_flags_vertical=Control.SIZE_FILL if show_costs else Control.SIZE_EXPAND_FILL
	var line_height:=maxf(float(_font+6),float(cost_label.get_line_height()+2))
	var height:=line_height*(3.0 if wide else (1.0 if show_costs else 2.0))
	if cost_label.custom_minimum_size.y!=height:cost_label.custom_minimum_size.y=height
	var caption:=str(current.get("summary" if wide else "compact_summary","Choose a blueprint and review its site."))
	if show_costs and not wide:
		caption=str(current.get("status",""))+" · "+caption.get_slice("\n",0)
	if cost_label.text!=caption:cost_label.text=caption
