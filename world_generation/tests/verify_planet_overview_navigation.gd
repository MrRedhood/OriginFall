extends SceneTree
const Map=preload("res://game/scripts/planet_overview_map.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func frames(n:int=6)->void:
	for i in n:await process_frame
func wait_ready(s:Node)->bool:
	var end:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<end:
		if s.workshop!=null and s.workshop.ready and s.living!=null and s.living.ready_for_life and s.living.focus_job==null and s.workshop.synchronized(s._current_game_day()):return true
		await create_timer(.05).timeout
	return false
func mouse(p:Vector2,pressed:bool)->void:
	var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed
	root.push_input(e,false)
func mouse_move(p:Vector2,delta:Vector2)->void:
	var e:=InputEventMouseMotion.new();e.position=p;e.global_position=p;e.relative=delta;e.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(e,false)
func touch(index:int,p:Vector2,pressed:bool,canceled:bool=false)->void:
	var e:=InputEventScreenTouch.new();e.index=index;e.position=p;e.pressed=pressed;e.canceled=canceled;e.device=0
	root.push_input(e,false)
func drag(index:int,p:Vector2,delta:Vector2)->void:
	var e:=InputEventScreenDrag.new();e.index=index;e.position=p;e.relative=delta;e.device=0
	root.push_input(e,false)
func click(c:Control)->void:
	var p:=Geometry.point(c,c.size*.5);mouse(p,true);mouse(p,false)
	await frames()
func within(c:Control,view:Vector2)->bool:
	return Rect2(Vector2.ZERO,view).grow(1).encloses(c.get_global_rect())
func owner_hash(s:Node)->String:
	return JSON.stringify([s.world.atlas_hash(),s.world.environment_hash(),s.workshop.production.snapshot(),s.workshop.construction.snapshot(),s.living.ecology.tick]).sha256_text()
func math_checks()->void:
	for y in [0,1,20,160,249,250,400,498,499]:
		for x in [0,1,17,499,500,998,999]:
			var lat:=asin((float(y)+.5)*2.0/500.0-1.0)
			var lon:=(float(x)+.5)*TAU/1000.0-PI
			var uv:=Map.uv_for(lat,lon)
			var point:=Map.point_for(uv)
			ck(absf(point[0]-lat)<.000002 and absf(point[1]-lon)<.000002,"Actual equal-area cell center round trip")
	ck(Map.uv_for(0,PI).distance_to(Map.uv_for(0,-PI))<.000001,"Wrap exact antimeridian")
	ck(is_equal_approx(Map.point_for(Vector2(0,0))[0],PI/2) and is_equal_approx(Map.point_for(Vector2(0,1))[0],-PI/2),"North and south latitude limits")
func run()->void:
	math_checks()
	Input.use_accumulated_input=false
	root.content_scale_size=Vector2i(960,600)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size=Vector2i(640,320)
	var s=load("res://planet_preview.tscn").instantiate();root.add_child(s)
	ck(await wait_ready(s),"Actual independent planet and workshop ready")
	if failures:quit(1);return
	s.living.game_speed=0
	# Let initial bounded local terrain/camera baseline settle first.
	var end:=Time.get_ticks_msec()+90000
	while Time.get_ticks_msec()<end and (s.chunks.size()<25 or s.chunk_worker!=null):
		await create_timer(.03).timeout
	await frames()
	var before:=owner_hash(s)
	var rev:int=s.stream_revision
	await click(s.hud_layout._map_button)
	var m:Map=s.map
	ck(s.map_open and m.visible and s.atlas_panel.visible and m.toolbar.visible,"Original planet map opens with named features and navigation")
	ck(not root.disable_3d,"Split map preserves actual visible 3D terrain")
	ck(m.texture.get_size()==Vector2(1000,500),"Original real equal-area source texture reused")
	var rid:=m.texture.get_rid()
	var location:Array=s.world.geodesic(s.world.anchor_lat,s.world.anchor_lon,s.target.x,-s.target.z)
	ck(m.camera_uv.distance_to(Map.uv_for(location[0],location[1]))<.000001,"Actual current camera focus marker")
	var initial_width:=m.size.x
	for viewport in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=viewport;await frames(12)
		ck(within(m,s.ui_root.size) and within(m.toolbar,s.ui_root.size),"Map and toolbar fully inside "+str(viewport))
		ck(not m.get_global_rect().intersects(m.toolbar.get_global_rect()) and not m.toolbar.get_global_rect().intersects(s.atlas_panel.get_global_rect()),"Map/toolbar do not overlap feature drawer")
		ck(not m.toolbar.get_global_rect().intersects(s.hud_layout._dock.get_global_rect()),"Map toolbar clear of thumb dock")
		var atlas_panel=s.atlas_panel
		ck(not atlas_panel.get_global_rect().intersects(s.hud_layout._stock_row.get_global_rect()),"Responsive feature panel never overlays world stock")
		ck(not atlas_panel.get_global_rect().intersects(s.hud_layout._dock.get_global_rect()),"Feature panel remains above thumb dock")
		for control in [atlas_panel.close_button,atlas_panel.category_picker,atlas_panel.search_edit,atlas_panel.next_button,atlas_panel.prev_button]:
			var t:=Geometry.screen_from_local(control)
			ck(control.size.y*t.y.length()>=47.5 and control.size.x*t.x.length()>=47.5,"Actual atlas option/search/pagination touch size")
		atlas_panel.body_scroll.ensure_control_visible(atlas_panel.next_button);await frames()
		await click(atlas_panel.next_button)
		ck(atlas_panel.page_label.text.begins_with("2 /"),"Real scroll-accessible Next page click")
		atlas_panel.body_scroll.ensure_control_visible(atlas_panel.prev_button);await frames()
		await click(atlas_panel.prev_button)
		ck(atlas_panel.page_label.text.begins_with("1 /"),"Real scroll-accessible Previous page click")
		atlas_panel.body_scroll.scroll_vertical=0;await frames()
		var scale:=Geometry.screen_from_local(m.expand_button)
		ck(m.expand_button.size.y*scale.y.length()>=47.5 and m.expand_button.size.x*scale.x.length()>=47.5,"Expand target at least 48 physical pixels")
		var split_width:=m.size.x
		await click(m.expand_button)
		ck(m.expanded and not s.atlas_panel.visible and s.map_open and m.toolbar.visible,"Actual Expand toggles map-only without closing")
		ck(root.disable_3d,"Opaque full map skips hidden 3D render only")
		ck(m.size.x>split_width+8.0 and m._backdrop.visible and within(m,s.ui_root.size) and within(m.toolbar,s.ui_root.size),"Wide map uses available bounded area")
		ck(m.zoom_in.visible and m.zoom_out.visible,"Button zoom reachable in wide map")
		for b in [m.zoom_out,m.zoom_in,m.expand_button,m.close_button]:
			var t:=Geometry.screen_from_local(b)
			ck(b.size.y*t.y.length()>=47.5 and b.size.x*t.x.length()>=47.5,"Actual wide map target touch size")
		await click(m.zoom_in)
		ck(m.overview_zoom>1 and s.map_open,"Actual plus button zooms without jumping")
		await click(m.expand_button)
		ck(not m.expanded and not m._backdrop.visible and s.atlas_panel.visible and s.map_open,"Return to named features, same world map")
		ck(not root.disable_3d,"Feature split immediately restores 3D")
	ck(m.texture.get_rid()==rid,"No duplicate texture or regenerated atlas after layout and zoom")
	# Preserve an externally disabled viewport rather than enabling it on exit.
	root.disable_3d=true
	await click(m.expand_button);await click(m.expand_button)
	ck(root.disable_3d and not m.expanded,"Original externally disabled setting preserved across modal cycle")
	root.disable_3d=false
	root.size=Vector2i(640,320);await frames(12)
	await click(m.expand_button)
	ck(m.expanded,"Wide map at narrow physical viewport")
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	ck(root.disable_3d and m.expanded and m._contacts.is_empty(),"Focus loss cancels gestures and leaves current opaque render gate")
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	ck(root.disable_3d and m.expanded,"Focus resume keeps expanded atlas display state")
	# Focal zoom maintains real atlas point except at the polar boundaries.
	var focal:=m.size*Vector2(.47,.54)
	var geo:=m.atlas_uv(focal)
	m.zoom_at(1.3,focal)
	ck(m.atlas_uv(focal).distance_to(geo)<.000001,"Exact visual focal coordinate during zoom")
	for i in 30:m.zoom_at(2,m.size*.5)
	ck(m.overview_zoom==Map.MAX_ZOOM,"Maximum atlas magnification bounded")
	m.center_uv=Vector2(.995,.5);m._clamp_view();m._apply_view()
	ck(m.atlas_uv(m.size*Vector2(.95,.5)).x<.1,"Actual antimeridian viewport wraps")
	m.pan_by(Vector2(0,100000))
	ck(m.center_uv.y>=.5/m.overview_zoom-.000001,"Latitude limited at polar edge")
	m.pan_by(Vector2(0,-100000))
	ck(m.center_uv.y<=1-.5/m.overview_zoom+.000001,"Opposite polar edge bounded")
	m.center_uv=Vector2(.5,.5);m._apply_view()
	# Genuine mouse drag never requests a viewpoint on press or release.
	var p:=Geometry.point(m,m.size*.5);var move:=Vector2(35,10)
	var accepted:=m.accepted_points;var center:=m.center_uv
	mouse(p,true);await frames(2)
	ck(m.accepted_points==accepted and s.map_open,"Mouse press only starts a gesture")
	mouse_move(p+move,move);mouse(p+move,false);await frames()
	ck(m.center_uv.distance_to(center)>.001 and m.accepted_points==accepted and s.map_open,"Actual mouse drag pans but never jumps")
	# Raw touch/pinch on the actual GUI, not direct callback invocation.
	m.zoom_at(.25,m.size*.5)
	var a:=Geometry.point(m,m.size*Vector2(.35,.5));var b:=Geometry.point(m,m.size*Vector2(.65,.5))
	var first_zoom:=m.overview_zoom
	touch(0,a,true);touch(1,b,true);await frames(2)
	drag(1,b+Vector2(35,0),Vector2(35,0));await frames(2)
	touch(1,b+Vector2(35,0),false);touch(0,a,false);await frames()
	ck(m.overview_zoom>first_zoom and s.map_open and m.accepted_points==accepted,"Actual two-finger pinch magnifies without accidental jump")
	center=m.center_uv
	touch(0,p,true);await frames(2);drag(0,p+Vector2(30,12),Vector2(30,12));touch(0,p+Vector2(30,12),false);await frames()
	ck(m.center_uv.distance_to(center)>.001 and m.accepted_points==accepted,"Actual one-finger pan does not select")
	# A second contact elsewhere disarms a potential map tap.
	var outside:=Geometry.point(s.ui_root,Vector2(2,2))
	touch(0,p,true);touch(1,outside,true);touch(1,outside,false);touch(0,p,false);await frames()
	ck(s.map_open and m.accepted_points==accepted,"Second contact outside map cannot synthesize a tap")
	ck(m.texture.get_rid()==rid and owner_hash(s)==before and s.stream_revision==rev,"All browsing leaves atlas, economy, clock, local stream and original texture unchanged")
	# The viewport flag only suppresses drawing; the actual independent
	# ecology and workshop owners continue to complete explicit game time.
	var day_before:int=s._current_game_day()
	s.living.request_days(1)
	var deadline:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<deadline and (s._current_game_day()<day_before+1 or s.living.calendar_target!=0 or not s.workshop.synchronized(s._current_game_day())):
		await create_timer(.04).timeout
	ck(root.disable_3d and s._current_game_day()==day_before+1 and s.workshop.synchronized(day_before+1),"Real ecology/workshop advance a full day behind opaque atlas")
	ck(s.stream_revision==rev and s.map_open,"Simulation progress does not trigger a viewpoint rebase")
	# Capture final before executing the real requested camera jump.
	if DisplayServer.get_name()!="headless" and not OS.get_environment("MAP_CAPTURE").is_empty():
		await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(OS.get_environment("MAP_CAPTURE")+"/world_atlas_wide.png")
	var local:=m.size*Vector2(.61,.43)
	var expected:=Map.point_for(m.atlas_uv(local))
	var physical:=Geometry.point(m,local)
	mouse(physical,true);await frames(2)
	ck(s.map_open and s.stream_revision==rev,"Exact map tap press never unloads chunks")
	mouse(physical,false);await frames()
	ck(not s.map_open and m.accepted_points==accepted+1 and s.stream_revision==rev+1,"Single released map tap performs exactly one real camera jump")
	ck(s.world.distance_m(s.world.anchor_lat,s.world.anchor_lon,expected[0],expected[1])<2000.0 and s.world.cell(s.world.anchor_lat,s.world.anchor_lon)==s.world.cell(expected[0],expected[1]),"Rendered map UV maps to actual same equal-area location")
	ck(not m.toolbar.visible and not m._backdrop.visible and not m.expanded,"Closing jump hides map controls and resets browse mode")
	ck(not root.disable_3d,"Real viewpoint jump restores actual 3D render")
	# Open the atlas immediately during the real destination's local
	# terrain stream. Gating must not suspend its pending worker or uploads.
	await click(s.hud_layout._map_button);await click(m.expand_button)
	ck(root.disable_3d and m.expanded,"Opaque map remains usable while destination streams")
	ck(await wait_ready(s),"Real destination world is ready even while gated")
	var stream_end:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<stream_end and (s.chunks.size()<25 or s.chunk_worker!=null or not s.pending.is_empty()):
		await create_timer(.03).timeout
	ck(root.disable_3d and s.chunks.size()==25 and s.chunk_worker==null and s.pending.is_empty(),"All 25 real destination chunks complete even with 3D drawing disabled")
	await click(m.close_button)
	ck(not root.disable_3d,"Return to fully streamed actual destination")
	await click(s.hud_layout._map_button)
	ck(s.map_open and s.atlas_panel.visible and not m.expanded and m.overview_zoom==1.0,"Next map enters full planet with named features")
	await click(m.expand_button);await click(m.close_button)
	ck(not s.map_open and not m._backdrop.visible,"Actual full-screen Close returns to current world without relocating")
	ck(not root.disable_3d,"Explicit Close restores prior 3D setting")
	await click(s.hud_layout._map_button)
	var atlas=s.atlas_panel.catalog;var rows:Dictionary=atlas.page(atlas.begin_query("","forest"),0,24)
	ck(rows.ok and not rows.rows.is_empty(),"Actual named forests retain list navigation")
	if rows.ok and not rows.rows.is_empty():
		var d:Dictionary=atlas.locate(rows.rows[0].key,atlas.revision())
		s.atlas_panel.locate_requested.emit(d.key,d.latitude_radians,d.longitude_radians,d.seed)
		ck(not s.map_open and s.world.distance_m(s.world.anchor_lat,s.world.anchor_lon,d.latitude_radians,d.longitude_radians)<.05,"Exact named feature double-precision jump unchanged")
	# Scene teardown while expanded must not leave the next menu or world
	# using a disabled root viewport.
	ck(await wait_ready(s),"Real named destination ready")
	await click(s.hud_layout._map_button);await click(m.expand_button)
	ck(m.expanded and root.disable_3d,"Expanded map active immediately before scene teardown")
	var source:=m.texture.get_size();var points:=m.accepted_points
	s.queue_free();await frames()
	ck(not root.disable_3d,"Scene exit releases render gate and restores exact prior viewport setting")
	print("PLANET_OVERVIEW_NAVIGATION checks=",checks," failures=",failures," source=",source," accepted_points=",points," range=",Map.MAX_ZOOM)
	quit(1 if failures else 0)
