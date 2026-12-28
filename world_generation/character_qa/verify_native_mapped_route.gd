extends SceneTree
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var scene:Node=load("res://native_mapped_preview.tscn").instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("20261227").ok,"actual fixed source worker")
	var end:=Time.get_ticks_msec()+180000
	while scene._geo_worker!=null and Time.get_ticks_msec()<end:
		await process_frame;OS.delay_msec(4)
	ck(scene._geo_worker==null and scene.geo_last_result.get("ok",false) and scene.session.is_local_terrain(),"actual verified mapped local authority")
	if not scene.geo_last_result.get("ok",false):scene.free();quit(1);return
	ck(scene.select_citizen("1"),"actual mapped Om selected")
	var result:Dictionary=scene.suggest_selected(Vector2i(-3,0))
	ck(result.ok and result.reply==1,"actual mapped voluntary travel")
	scene._route_toggle.button_pressed=true;scene._service_planned_route()
	for i in 40:
		await process_frame
		if scene.terrain_stream.pending.is_empty():break
	var r:Dictionary=scene.planned_route_receipt
	ck(r.get("ok",false) and r.current==Vector2i.ZERO and r.destination==Vector2i(-3,0) and r.cells.size()==3,"actual mapped route queue")
	for cell in r.cells:ck(scene.session.chunk_allowed(floori(float(cell.x)/32.0),floori(float(cell.y)/32.0)),"all queued nodes inside actual mapped source")
	ck(scene.planned_route_view.snapshot().visible,"mapped queued path overlay visible")
	var mesh_node:MeshInstance3D=scene.get_node("NativePlannedRouteDashed")
	var vertices:PackedVector3Array=mesh_node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var low:=INF;var high:=-INF
	for v in vertices:
		ck(absf(v.y-(scene.presentation_ground_height(v.x,v.z)+0.65))<0.001,"every dashed vertex conforms to actual mapped relief")
		low=minf(low,v.y);high=maxf(high,v.y)
	ck(high-low>0.001,"actual mapped path uses nonflat sampled relief")
	var hash:String=scene.session.last_state.hash
	ck(not scene.suggest_selected(Vector2i(64,0)).ok,"outside actual source rejected")
	scene._service_planned_route()
	ck(scene.session.refresh_state().hash==hash and scene.planned_route_receipt.cells==r.cells,"outside source cannot change existing plan")
	scene.free();await process_frame;await process_frame
	print("NATIVE_MAPPED_ROUTE checks=",checks," failures=",failures)
	quit(1 if failures else 0)
