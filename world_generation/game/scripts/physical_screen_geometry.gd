extends RefCounted
## Root-window canvas units vs actual physical input/display pixels.
## Godot CanvasItem.get_screen_transform() need not include the Window's
## content stretch or letterbox offset (notably on Android). The Window's
## final transform includes both.
static func window_from_local(control:Control)->Transform2D:
	return control.get_viewport().get_final_transform()*control.get_global_transform_with_canvas()

static func screen_from_local(control:Control)->Transform2D:
	var result:=window_from_local(control)
	# Android ADB and display-safe rectangles use display coordinates; a
	# fullscreen Android window's origin is normally zero. Desktop probes
	# report window-relative pixels instead of the desktop monitor origin.
	if OS.get_name()=="Android":
		result.origin+=Vector2(control.get_window().position)
	return result

static func point(control:Control,local:Vector2)->Vector2:
	return screen_from_local(control)*local

static func center(control:Control)->Array[int]:
	var p:=point(control,control.size*0.5)
	return [roundi(p.x),roundi(p.y)]

static func safe_edges_from_rect(local_size:Vector2,screen_rect:Rect2,screen_transform:Transform2D,minimum:Vector4)->Vector4:
	if screen_rect.size.x<=0 or screen_rect.size.y<=0 or absf(screen_transform.determinant())<0.000001:
		return minimum
	var inv:=screen_transform.affine_inverse()
	var a:=inv*screen_rect.position
	var b:=inv*screen_rect.end
	if not a.is_finite() or not b.is_finite() or b.x<=a.x or b.y<=a.y:
		return minimum
	# No overlap indicates a stale or unrelated display rect; use defaults.
	if not Rect2(Vector2.ZERO,local_size).intersects(Rect2(a,b-a)):
		return minimum
	return Vector4(
		maxf(minimum.x,clampf(a.x,0,local_size.x*.25)),
		maxf(minimum.y,clampf(a.y,0,local_size.y*.25)),
		maxf(minimum.z,clampf(local_size.x-b.x,0,local_size.x*.25)),
		maxf(minimum.w,clampf(local_size.y-b.y,0,local_size.y*.25)))

## Left, top, right, bottom, expressed in local logical UI units.
static func safe_edges(control:Control,minimum:Vector4)->Vector4:
	if OS.get_name()!="Android":return minimum
	return safe_edges_from_rect(control.size,Rect2(DisplayServer.get_display_safe_area()),screen_from_local(control),minimum)

static func diagnostic(control:Control)->Dictionary:
	var w:=control.get_window()
	var vp:=control.get_viewport()
	var transform:=screen_from_local(control)
	var visible:=vp.get_visible_rect()
	return {"window_px":[w.size.x,w.size.y],"window_origin":[w.position.x,w.position.y],
		"viewport_logical":[visible.size.x,visible.size.y],
		"scale":[transform.x.length(),transform.y.length()],
		"origin":[transform.origin.x,transform.origin.y],"aspect":int(w.content_scale_aspect)}
