extends Control
## Original timber/seed crest. Vector strokes only: no third-party logo.
func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
func _draw()->void:
	var k:=minf(size.x/105.0,size.y/58.0)
	if k<=0.0:return
	var base:=Vector2(0,size.y-58.0*k)
	draw_set_transform(base,0.0,Vector2.ONE*k)
	var line:=Color("#263e30")
	var ivory:=Color("#fff2cd")
	var gold:=Color("#e8bf6c")
	var pale:=Color("#87b9a3")
	draw_circle(Vector2(47,28),22,Color("#3e6756"))
	draw_arc(Vector2(47,28),22,0,TAU,48,ivory,1.3,true)
	# A sunrise over a shelter, then a branching seed on the right.
	draw_circle(Vector2(48,17),8,gold)
	draw_colored_polygon(PackedVector2Array([Vector2(31,31),Vector2(47,20),Vector2(64,31),Vector2(60,31),Vector2(60,43),Vector2(35,43),Vector2(35,31)]),ivory)
	draw_polyline(PackedVector2Array([Vector2(31,31),Vector2(47,20),Vector2(64,31)]),line,2.6,true)
	draw_rect(Rect2(44,34,7,9),line)
	draw_line(Vector2(77,45),Vector2(77,13),ivory,2.8,true)
	for sign_value in [-1,1]:
		var sign_float:=float(sign_value)
		var pts:=PackedVector2Array([Vector2(77,31),Vector2(77+sign_float*13,20),Vector2(77+sign_float*7,34)])
		draw_colored_polygon(pts,pale)
	draw_line(Vector2(19,48),Vector2(100,48),gold,2.8,true)
	draw_arc(Vector2(47,28),25,0.15,PI-.15,24,Color("#263e30"),1.4,true)
	draw_set_transform(Vector2.ZERO)
