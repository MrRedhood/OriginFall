extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const Renderer=preload("res://game/scripts/native_planned_route_presenter.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func settle(scene:Node)->void:
	for i in 60:
		await process_frame
		if scene.terrain_stream.pending.is_empty() and not scene._camera_view_dirty:break
func actual_chain(r:Dictionary)->void:
	ck(r.ok and r.kind=="native_planned_local_route" and r.cells.size()<=96,"actual capped native route")
	var last:Vector2i=r.current
	for cell in r.cells:
		ck(absi(cell.x-last.x)+absi(cell.y-last.y)==1,"actual cardinal queued edge")
		last=cell
	ck((r.cells.is_empty() and r.destination==null) or last==r.destination,"actual local destination matches queue")
func run()->void:
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("20261227").ok and scene.select_citizen("1"),"actual Om selected")
	await settle(scene)
	var hash:String=scene.session.last_state.hash
	ck(scene.session.planned_route_queries==0 and not scene.planned_route_view.snapshot().visible,"route is opt-in")
	scene._route_toggle.button_pressed=true;scene._service_planned_route()
	var empty:Dictionary=scene.planned_route_receipt
	ck(empty.ok and empty.cells.is_empty() and empty.destination==null,"no fabricated initial route")
	ck(scene.session.refresh_state().hash==hash,"initial route query does not mutate authority")
	var counter:int=scene.session.planned_route_queries
	for i in 10:scene._service_planned_route()
	ck(scene.session.planned_route_queries==counter,"same completed state does not repeat request")
	var result:Dictionary=scene.suggest_selected(Vector2i(-20,0))
	ck(result.ok and result.reply==1,"actual voluntary native Om 20-cell travel accepted")
	scene._service_planned_route();await settle(scene);scene._service_planned_route()
	var route:Dictionary=scene.planned_route_receipt.duplicate(true)
	if route.is_empty():ck(false,"actual route missing");scene.free();quit(1);return
	actual_chain(route)
	ck(route.current==Vector2i.ZERO and route.destination==Vector2i(-20,0) and route.cells.size()==20,"actual initial queued plan 20 cells, not history")
	var stats:Dictionary=scene.session.resident_profile("1")
	ck(stats.ok and stats.destination.x==-20 and stats.destination.y==0,"actual public destination agreement")
	ck(scene._route_label.text.contains("not traveled history") and scene._route_label.text.contains("2000 m"),"explicit plan-only visual label")
	var shown:Dictionary=scene.planned_route_view.snapshot()
	ck(shown.visible and shown.segments.size()==20 and shown.triangles==122,"actual 20 dashes and destination bounded geometry")
	var node:MeshInstance3D=scene.get_node("NativePlannedRouteDashed")
	var rebuilds:int=shown.rebuilds
	for i in 32:scene._service_planned_route()
	ck(scene.planned_route_view.snapshot().rebuilds==rebuilds,"unchanged presentation key avoids geometry rebuilds")
	ck(node.get_meta("presentation_only") and node.get_meta("route_kind")=="queued_plan_not_occupied_history","explicit presentation-only metadata")
	var vertices:PackedVector3Array=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	ck(vertices.size()==shown.triangles*3,"actual generated mesh only checked edges")
	for segment in shown.segments:
		ck(scene.terrain_nodes.has(Renderer._chunk(segment[0])) and scene.terrain_nodes.has(Renderer._chunk(segment[1])),"only loaded native terrain")
	# Direct presentation rebase of the same verified receipt, no native calls.
	var before:Vector3=vertices[0]
	scene.planned_route_view.present(route,Vector2i(32,0),scene.terrain_nodes,Vector2i.ZERO,true)
	var after:Vector3=node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX][0]
	ck(is_equal_approx(before.x-after.x,3200.0) and is_equal_approx(before.z,after.z),"exact local-coordinate rebase")
	scene.planned_route_view.present(route,scene.render_origin_cell,scene.terrain_nodes,scene.camera_native_cell(),true)
	var forged:=route.duplicate(true);forged.cells[0]=Vector2i(99,99)
	scene.planned_route_view.present(forged,scene.render_origin_cell,scene.terrain_nodes,scene.camera_native_cell(),true)
	ck(not scene.planned_route_view.snapshot().visible,"noncardinal forged presentation rejected")
	scene._service_planned_route()
	hash=scene.session.last_state.hash;counter=scene.session.planned_route_queries
	ck(scene.open_regional_map(),"actual modal map opens")
	scene._service_planned_route()
	ck(not scene.planned_route_view.snapshot().visible and scene.session.planned_route_queries==counter,"map hides route, no queries")
	scene.regional_map.close_map();scene._service_planned_route()
	ck(scene.planned_route_view.snapshot().visible and scene.session.refresh_state().hash==hash,"closing map restores same plan without mutation")
	scene._view_planned_destination();await settle(scene);scene._service_planned_route()
	ck(scene.camera_native_cell()==Vector2i(-20,0) and scene.session.refresh_state().hash==hash,"actual native destination camera focus only")
	scene.focus_native_cell(Vector2i.ZERO,true);await settle(scene)
	ck(scene.select_citizen("2"),"switch real resident")
	scene._service_planned_route()
	ck(scene.planned_route_receipt.get("id")=="2" and scene.planned_route_receipt.cells.is_empty() and not scene.planned_route_view.snapshot().visible,"no previous resident path leakage")
	ck(scene.select_citizen("1"),"select Om again");scene._service_planned_route()
	ck(scene.planned_route_receipt.cells==route.cells,"same actual queued plan")
	var progress:Dictionary=scene.session.step(1,1)
	ck(progress.ok and progress.pending_days>0,"actual pending native work")
	counter=scene.session.planned_route_queries
	scene._service_planned_route()
	ck(scene.planned_route_receipt.is_empty() and not scene.planned_route_view.snapshot().visible and scene.session.planned_route_queries==counter,"pending day hides stale plan, no native call")
	ck(not scene.session.planned_route("1").ok and scene.session.planned_route_queries==counter,"direct session refuses pending route query")
	while progress.ok and progress.pending_days>0:progress=scene.session.step(0,32)
	ck(progress.ok and scene.session.last_state.day==1,"actual completed native day")
	scene._refresh_complete();scene._service_planned_route();await settle(scene)
	var remaining:Dictionary=scene.planned_route_receipt.duplicate(true)
	actual_chain(remaining)
	ck(remaining.current==Vector2i(-11,0) and remaining.cells.size()==9 and remaining.destination==route.destination,"actual occupied current position and remaining native queue")
	ck(remaining.cells==route.cells.slice(11),"receipt contains only remaining planned cells, not past occupied history")
	hash=scene.session.last_state.hash
	var directory:=ProjectSettings.globalize_path("user://route_qa")
	ck(scene.save_world(directory).ok,"actual checkpoint saves route authority")
	var old_key:String=scene.session.world_key
	ck(scene.load_world(directory).ok,"actual checkpoint reload")
	scene._service_planned_route();await settle(scene)
	ck(scene.session.world_key!=old_key and scene.session.last_state.hash==hash and scene.planned_route_receipt.cells==remaining.cells,"native saved queue read on fresh runtime, no visual state authority")
	scene._route_toggle.button_pressed=false;scene._service_planned_route()
	ck(not scene.planned_route_view.snapshot().visible and scene.planned_route_receipt.is_empty(),"disable optional overlay")
	scene.free();await process_frame;await process_frame
	print("NATIVE_PLANNED_ROUTE checks=",checks," failures=",failures," initial=",route.cells.size()," remaining=",remaining.cells.size()," hash=",hash," triangles=",shown.triangles)
	quit(1 if failures else 0)
