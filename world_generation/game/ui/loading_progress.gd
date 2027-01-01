extends CanvasLayer
## One lightweight original loading surface, reused by bootstrap and world entry.
## Unknown work is indeterminate. Only the ResourceLoader's reported fraction
## and actual completed chunk counts are presented as numeric progress.
signal retry_requested
signal back_requested
const ART_PATH = "res://game/ui/loading_city.webp"
var _root:Control
var _art:TextureRect
var _status:Label
var _detail:Label
var _bar:ProgressBar
var _retry:Button
var _back:Button
var _art_pending:=false
var _art_started:=false
func _ready()->void:
	layer=100
	_root=Control.new();_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(_root)
	var base:=ColorRect.new();base.color=Color("#172426");base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);base.mouse_filter=Control.MOUSE_FILTER_IGNORE;_root.add_child(base)
	_art=TextureRect.new();_art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;_art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);_art.mouse_filter=Control.MOUSE_FILTER_IGNORE;_root.add_child(_art)
	# Preserve the actual city artwork in the upper view. A vertical
	# scrim improves small text contrast only near the lower loading HUD.
	var veil:=TextureRect.new();var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.0,0.48,0.72,1.0])
	gradient.colors=PackedColorArray([Color(0.025,0.04,0.045,0.07),Color(0.025,0.04,0.045,0.12),Color(0.025,0.04,0.045,0.55),Color(0.025,0.04,0.045,0.82)])
	var scrim:=GradientTexture2D.new();scrim.gradient=gradient;scrim.width=8;scrim.height=128;scrim.fill_from=Vector2(0,0);scrim.fill_to=Vector2(0,1)
	veil.texture=scrim;veil.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);veil.mouse_filter=Control.MOUSE_FILTER_IGNORE;_root.add_child(veil)
	var margin:=MarginContainer.new();margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);margin.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for side in ["left","right","top","bottom"]:margin.add_theme_constant_override("margin_"+side,24)
	_root.add_child(margin)
	var content:=VBoxContainer.new();content.alignment=BoxContainer.ALIGNMENT_END;content.add_theme_constant_override("separation",8);margin.add_child(content)
	var title:=Label.new();title.text="ORIGINFALL";title.add_theme_font_size_override("font_size",35);title.add_theme_color_override("font_color",Color("#f0e4c9"));content.add_child(title)
	_status=Label.new();_status.name="LoadingPhase";_status.add_theme_font_size_override("font_size",22);_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;content.add_child(_status)
	_bar=ProgressBar.new();_bar.name="ActualLoadingProgress";_bar.custom_minimum_size=Vector2(0,16);_bar.show_percentage=false;_bar.max_value=1.0
	var fill:=StyleBoxFlat.new();fill.bg_color=Color("#b8c9b3");fill.set_corner_radius_all(8);_bar.add_theme_stylebox_override("fill",fill)
	var bg:=StyleBoxFlat.new();bg.bg_color=Color("#354b48");bg.set_corner_radius_all(8);_bar.add_theme_stylebox_override("background",bg)
	content.add_child(_bar)
	_detail=Label.new();_detail.add_theme_font_size_override("font_size",15);_detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;content.add_child(_detail)
	var actions:=HBoxContainer.new();content.add_child(actions)
	_retry=Button.new();_retry.name="LoadingRetry";_retry.text="Try again";_retry.custom_minimum_size=Vector2(130,60);actions.add_child(_retry);_retry.pressed.connect(func():retry_requested.emit())
	_back=Button.new();_back.name="LoadingBack";_back.text="Back";_back.custom_minimum_size=Vector2(120,60);actions.add_child(_back);_back.pressed.connect(func():back_requested.emit())
	show_phase("Opening OriginFall…","Preparing the game interface.")
	# Do not compete with the first scene request before its first process frame.
	set_process(false)
func _process(_delta:float)->void:
	if _art_pending:
		var state:=ResourceLoader.load_threaded_get_status(ART_PATH)
		if state==ResourceLoader.THREAD_LOAD_LOADED:
			var texture:=ResourceLoader.load_threaded_get(ART_PATH) as Texture2D
			if _root.visible:_art.texture=texture
			_art_pending=false;set_process(false)
		elif state in [ResourceLoader.THREAD_LOAD_FAILED,ResourceLoader.THREAD_LOAD_INVALID_RESOURCE]:
			_art_pending=false;set_process(false)
func start_art()->void:
	if _art_started:return
	_art_started=true
	if ResourceLoader.exists(ART_PATH):
		# A bootstrap can hand off while its art is still loading. Reuse
		# that same outstanding resource request instead of duplicating it.
		var prior:=ResourceLoader.load_threaded_get_status(ART_PATH)
		_art_pending=prior in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED] or ResourceLoader.load_threaded_request(ART_PATH)==OK
		set_process(_art_pending)
func show_phase(title:String,detail:String="",fraction:float=-1.0)->void:
	_root.show();_status.text=title;_detail.text=detail
	_bar.show();_bar.indeterminate=fraction<0.0
	if fraction>=0.0:_bar.value=clampf(fraction,0.0,1.0)
	_retry.hide();_back.hide()
func show_failure(detail:String,allow_back:bool=true)->void:
	_root.show();_status.text="Could not finish loading"
	_detail.text=detail;_bar.hide();_retry.show();_back.visible=allow_back
func hide_progress()->void:
	_root.hide();_art.texture=null;_art_started=false
func is_showing()->bool:return is_instance_valid(_root) and _root.visible
func _exit_tree()->void:
	if _art_pending:
		# Collect our one small texture request before freeing the owner.
		var state:=ResourceLoader.load_threaded_get_status(ART_PATH)
		if state in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]:ResourceLoader.load_threaded_get(ART_PATH)
		_art_pending=false

