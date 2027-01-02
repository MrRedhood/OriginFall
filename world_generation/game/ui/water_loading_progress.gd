extends ProgressBar
## Presentation-only vessel. Width tracks real observed progress; when
## indeterminate no part of the vessel is represented as completed.
## One CanvasItem, bounded 15 fps ornament animation, no extra textures.
const REDRAW_SECONDS:=1.0/15.0
const INTERIOR_MARGIN:=3.0
var _phase:=0.0
var _elapsed:=0.0
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	show_percentage=false
	max_value=1.0;step=0.0
	# Keep ProgressBar's semantics (value, max, indeterminate) for callers
	# while drawing the liquid itself ourselves.
	add_theme_stylebox_override("background",StyleBoxEmpty.new())
	add_theme_stylebox_override("fill",StyleBoxEmpty.new())
	value_changed.connect(func(_value:float):queue_redraw())
	visibility_changed.connect(_refresh_processing)
	_refresh_processing()

func _refresh_processing()->void:
	set_process(is_visible_in_tree() and not Engine.is_editor_hint())

func _process(delta:float)->void:
	_elapsed=minf(REDRAW_SECONDS*2.0,_elapsed+maxf(delta,0.0))
	if _elapsed<REDRAW_SECONDS:return
	_phase=fposmod(_phase+_elapsed,120.0);_elapsed=0.0
	queue_redraw()

func actual_filled_fraction()->float:
	return 0.0 if indeterminate else clampf(ratio,0.0,1.0)

func _draw()->void:
	if size.x<=INTERIOR_MARGIN*2 or size.y<=INTERIOR_MARGIN*2:return
	var shell:=Rect2(Vector2.ZERO,size)
	draw_rect(shell,Color("#c2d5c7"))
	draw_rect(shell.grow(-1.0),Color("#233e3b"))
	var inner:=shell.grow(-INTERIOR_MARGIN)
	var fraction:=actual_filled_fraction()
	if indeterminate:
		# Empty vessel with a traveling ripple marker, not a fictional
		# determinate fill. Unknown stages retain their textual status.
		var center:=inner.position+Vector2(inner.size.x*(0.5+0.47*sin(_phase*1.7)),inner.size.y*0.5)
		for i in 3:
			draw_circle(center+Vector2(-float(i)*5.0,0),2.0-float(i)*0.35,Color(0.58,0.87,0.86,0.88-float(i)*0.2))
		return
	if fraction<=0.0:return
	# Horizontal filled length is exact; ripples remain inside that width.
	var fill_width:=inner.size.x*fraction
	var water:=Rect2(inner.position,Vector2(fill_width,inner.size.y))
	draw_rect(water,Color("#298b99"))
	var highlight:=Rect2(water.position,Vector2(fill_width,water.size.y*0.34))
	draw_rect(highlight,Color("#79d0c7"))
	var points:=PackedVector2Array()
	for i in range(13):
		var x:=fill_width*float(i)/12.0
		var y:=water.size.y*0.43+sin(x*0.045+_phase*3.0)*minf(1.7,water.size.y*0.12)
		points.append(water.position+Vector2(x,y))
	if fill_width>1.0:draw_polyline(points,Color(0.80,0.98,0.92,0.75),1.0,true)
	if fraction<1.0:
		draw_line(Vector2(water.end.x,water.position.y),water.end,Color("#c0eae2"),1.0)
