extends SceneTree
const Map=preload("res://game/scripts/native_regional_map.gd")
const Stream=preload("res://game/scripts/native_chunk_stream.gd")
var checks:=0
var failures:=0
func ck(ok:bool,reason:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(reason)
func _initialize()->void:call_deferred("run")
func settle(scene:Node)->Dictionary:
	var deadline:=Time.get_ticks_msec()+20000
	var previous:int=scene.session.chunk_queries
	while Time.get_ticks_msec()<deadline:
		await process_frame
		var now:int=scene.session.chunk_queries
		ck(now-previous<=1,"shared map/local one native chunk query per frame")
		previous=now
		var view:Dictionary=scene.regional_map.view_snapshot()
		if view.pending==0:return view
	ck(false,"regional map did not finish")
	return scene.regional_map.view_snapshot()

func verify_actual(scene:Node,view:Dictionary)->void:
	ck(view.checked.size()<=view.side*view.side and view.cache<=Map.MAX_CACHE and view.failures==0,"bounded checked class cache")
	var sample_count:=0
	for c in view.checked:
		# Test-only actual ABI query, independent comparison, no fake class.
		var receipt:Dictionary=scene.session.chunk(c.x,c.y)
		ck(Stream.valid_chunk(c) and receipt.ok and int(receipt.terrain)==view.checked[c],"actual native chunk classification")
		sample_count+=1
		if sample_count>=15:break
	for r in view.markers:
		for id in r.ids:
			var source:Dictionary=scene.rows if r.kind=="citizen" else scene.settlements
			ck(source.has(id) and source[id].native_cell==r.cell,"actual marker identity and native cell")
		var pixel:Vector2=scene.regional_map._pixel_for_cell(r.cell)
		ck(pixel.is_equal_approx(r.pixel),"marker exact projected native cell")

func touch(index:int,point:Vector2,down:bool)->InputEventScreenTouch:
	var e:=InputEventScreenTouch.new();e.index=index;e.position=point;e.pressed=down;return e
func drag(index:int,point:Vector2)->InputEventScreenDrag:
	var e:=InputEventScreenDrag.new();e.index=index;e.position=point;return e

func run()->void:
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("20261227",true).ok,"actual native world")
	var hash_before:String=scene.session.last_state.hash
	ck(scene.open_regional_map(),"open actual native regional map")
	await process_frame
	var map:Control=scene.regional_map
	ck(map.visible and map.side_count()==9 and not scene._terrain_root.visible and not scene._citizens.visible,"default 28.8km square and hidden 3D draw work")
	ck(not map.tap_tile(map.first_chunk()),"unchecked terrain cannot focus")
	var view:Dictionary=await settle(scene)
	ck(view.checked.size()==81,"all requested 9x9 actual classifications")
	verify_actual(scene,view)
	ck(view.markers.size()>=1 and view.markers[0].ids.size()==5 and view.markers[0].cell==Vector2i.ZERO,"five co-located actual founders")
	ck(scene.session.refresh_state().hash==hash_before,"actual read-only map preserves authoritative hash")
	# Combined approved onboarding and map: topmost modal is closed first.
	map.close_map();scene.onboarding_guide.open_guide()
	ck(scene.open_regional_map() and scene.onboarding_guide.is_open(),"map can overlay open read-only guide")
	scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ck(not map.visible and scene.onboarding_guide.is_open() and not scene._leave_dialog.visible,"Back closes map before guide")
	scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ck(not scene.onboarding_guide.is_open() and not scene._leave_dialog.visible,"Back closes guide before menu")
	scene.management_panel.open_drawer()
	scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ck(not scene.management_panel.panel.visible and not scene._leave_dialog.visible,"Back closes drawer before menu")
	ck(scene.open_regional_map(),"reopen actual native map")
	# Mobile gestures routed by actual input helper, no 3D movement.
	var region:Rect2=map._map_rect()
	var screen_origin:Vector2=map._canvas.get_global_rect().position
	var point:=screen_origin+region.get_center()
	var old_centre:Vector2i=map.centre
	var old_local:Vector2i=scene.camera_native_cell()
	map._input(touch(0,point,true))
	map._input(drag(0,point+Vector2(region.size.x/3.0,0)))
	map._input(touch(0,point+Vector2(region.size.x/3.0,0),false))
	ck(map.centre.x<old_centre.x and scene.camera_native_cell()==old_local,"touch drag only pans regional map")
	var a:=point-Vector2(36,0);var b:=point+Vector2(36,0)
	map._input(touch(0,a,true));map._input(touch(1,b,true))
	map._input(drag(1,b+Vector2(50,0)))
	map._input(touch(1,b+Vector2(50,0),false));map._input(touch(0,a,false))
	ck(map.side_count()==5,"pinch expands content to smaller regional extent")
	map._zoom(2);ck(map.side_count()==15,"48 km detail extent")
	ck(map.pan_chunks(Vector2i(125,-125)),"wide native pan")
	view=await settle(scene);verify_actual(scene,view)
	ck(view.checked.size()==225,"all requested 15x15 exact class tiles")
	ck(map.pan_chunks(Vector2i(200,-200)),"second wide native pan")
	view=await settle(scene);verify_actual(scene,view)
	ck(view.checked.size()==225 and view.cache==Map.MAX_CACHE,"bounded LRU cache over multiple wide regions")
	var selected:Vector2i=map.centre
	ck(map.tap_tile(selected) and not map.visible and scene._terrain_root.visible and scene._citizens.visible,"checked tile closes map and restores local presentation")
	ck(scene.camera_native_cell()==selected*32+Vector2i(16,16),"exact native chunk centre focus and camera rebase")
	ck(scene.session.refresh_state().hash==hash_before,"panning/focus no authority mutation")
	# Pending work stops BOTH map and local stream queries.
	ck(scene.open_regional_map(),"open map at new actual camera")
	var pending:Dictionary=scene.session.step(1,1)
	ck(pending.ok and pending.pending_days>0,"actual incomplete day")
	var before_calls:int=scene.session.chunk_queries
	map.pan_chunks(Vector2i(400,0))
	for i in 8:await process_frame
	ck(scene.session.chunk_queries==before_calls,"zero native chunk calls during pending work")
	scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ck(not map.visible and not scene._leave_dialog.visible,"Android back closes map first")
	for i in 3:await process_frame
	ck(scene.session.chunk_queries==before_calls,"local stream also waits for completed day")
	while pending.pending_days>0:pending=scene.session.step(0,512)
	ck(pending.ok,"finish actual pending day")
	scene._refresh_complete()
	# Real native day-three founding marker only after completed receipts.
	for day in range(2,4):
		var step:Dictionary=scene.session.step(1,512)
		while step.pending_days>0:step=scene.session.step(0,512)
		scene._refresh_complete()
	ck(scene.settlements.size()==1,"actual voluntary camp at day three")
	var site:Dictionary=scene.settlements.values()[0]
	scene.focus_native_cell(site.native_cell)
	ck(scene.open_regional_map(),"actual map around real native site")
	await process_frame
	view=await settle(scene);verify_actual(scene,view)
	ck(view.markers.any(func(m):return m.kind=="site" and m.cell==site.native_cell and site.id in m.ids),"actual site marker from native receipt")
	# Stale or unavailable site receipt must never be labelled current.
	scene._site_receipt_day=-1
	scene._update_map_markers()
	ck(not map.view_snapshot().markers.any(func(m):return m.kind=="site"),"stale site receipt withheld")
	scene._refresh_site_state();scene._update_map_markers()
	ck(map.view_snapshot().markers.any(func(m):return m.kind=="site"),"current site receipt restored")
	# Native coordinate boundary is half-open; map clamped at edges.
	map.pan_chunks(Vector2i(1249999,-1249999))
	view=await settle(scene);verify_actual(scene,view)
	ck(map.first_chunk().y==-Map.LIMIT and map.first_chunk().x+map.side_count()==Map.LIMIT,"bounded native half-open edge map")
	# Modal geometry responsive in four Android landscape aspect ratios.
	for size in [Vector2i(960,600),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2400,1080)]:
		root.size=size;await process_frame;await process_frame
		var panel:Rect2=map._panel.get_global_rect();var canvas:Rect2=map._canvas.get_global_rect()
		ck(panel.size.x<=map.size.x and panel.size.y<=map.size.y and panel.has_point(canvas.position) and panel.has_point(canvas.end-Vector2.ONE),"landscape modal fits viewport")
		ck(canvas.size.x>0 and canvas.size.y>0 and map._map_rect().size.x>100,"landscape usable map")
	var path:=ProjectSettings.globalize_path("user://native_regional_map_checkpoint")
	var saved:Dictionary=scene.save_world(path)
	ck(saved.ok,"actual save with map open")
	var restored:Dictionary=scene.load_world(path)
	ck(restored.ok and restored.hash==saved.hash and not map.visible and map.checked.is_empty() and scene._terrain_root.visible,"load resets classification cache and modal, preserves native hash")
	scene.queue_free();await process_frame;await process_frame
	print("NATIVE_REGIONAL_MAP checks=",checks," failures=",failures," cache=",view.cache)
	quit(1 if failures else 0)
