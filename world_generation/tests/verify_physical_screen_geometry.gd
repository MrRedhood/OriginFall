extends SceneTree
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1;push_error(label)

func near(a:Vector2,b:Vector2)->bool:
	return a.distance_to(b)<1.0

func _initialize()->void:
	call_deferred("run")

func run()->void:
	var configured_scale:=root.content_scale_factor
	check(is_equal_approx(configured_scale,0.75),"Default game UI is exactly 75% canvas scale")
	# Preserve the historical screenshot mapping at its original scale.
	root.content_scale_factor=1.0
	var frame:=Control.new()
	root.add_child(frame);frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var button:=Button.new();frame.add_child(button)
	button.position=Vector2(315,134);button.size=Vector2(100,60)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.size=Vector2i(640,320)
	await process_frame
	await process_frame
	# Observed actual API24 screenshot: center in logical coords (365,164)
	# appeared near (258,88) in the 640×320 capture. KEEP letterboxes by 64px.
	check(near(button.get_global_rect().get_center(),Vector2(365,164)),"legacy logical point")
	check(near(Geometry.point(button,button.size*.5),Vector2(258.667,87.467)),"actual screenshot physical mapping")
	check(near(root.get_final_transform().origin,Vector2(64,0)),"legacy letterbox offset")
	check(Geometry.safe_edges_from_rect(frame.size,Rect2(0,0,640,320),Geometry.screen_from_local(frame),Vector4(18,14,18,14))==Vector4(18,14,18,14),"keep full safe rect no invented inset")
	check(root.content_scale_aspect==Window.CONTENT_SCALE_ASPECT_KEEP,"legacy fixture configured")
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_factor=configured_scale
	for window_size in [Vector2i(640,320),Vector2i(720,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2400,1080)]:
		root.size=window_size
		await process_frame
		await process_frame
		var t:=Geometry.screen_from_local(frame)
		var old_scale:=minf(float(window_size.x)/960.0,float(window_size.y)/600.0)
		check(absf(t.x.length()/old_scale-0.75)<0.005 and absf(t.y.length()/old_scale-0.75)<0.005,"75% physical canvas scale "+str(window_size))
		check(near(t*Vector2.ZERO,Vector2.ZERO),"expanded origin "+str(window_size))
		check(near(t*frame.size,Vector2(window_size)),"expanded full viewport "+str(window_size))
		var p:=Geometry.point(button,button.size*.5)
		check(near(t.affine_inverse()*p,button.get_global_rect().get_center()),"inverse actual control coordinates")
		check(Geometry.center(button)==[roundi(p.x),roundi(p.y)],"probe rounds physical coords")
		var safe:=Rect2(24,12,window_size.x-42,window_size.y-30)
		var result:=Geometry.safe_edges_from_rect(frame.size,safe,t,Vector4.ZERO)
		check(near(t*Vector2(result.x,result.y),safe.position),"safe left/top exact "+str(window_size))
		check(near(t*(frame.size-Vector2(result.z,result.w)),safe.end),"safe right/bottom exact "+str(window_size))
		check(Geometry.safe_edges_from_rect(frame.size,Rect2(Vector2.ZERO,Vector2(window_size)),t,Vector4(8,8,8,8))==Vector4(8,8,8,8),"no bogus padding")
		print("GEOMETRY ",JSON.stringify(Geometry.diagnostic(frame)))
	check(Geometry.safe_edges_from_rect(frame.size,Rect2(),Geometry.screen_from_local(frame),Vector4(8,8,8,8))==Vector4(8,8,8,8),"invalid safe rect fallback")
	check(Geometry.safe_edges_from_rect(frame.size,Rect2(9000,9000,20,20),Geometry.screen_from_local(frame),Vector4(8,8,8,8))==Vector4(8,8,8,8),"non-overlapping safe rect fallback")
	print("SCREEN_GEOMETRY: %d/%d checks passed"%[checks-failures,checks])
	quit(1 if failures else 0)
