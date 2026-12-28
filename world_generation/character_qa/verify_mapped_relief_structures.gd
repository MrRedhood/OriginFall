extends SceneTree
const W=preload("res://native_mapped_preview.tscn")
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:call_deferred("run")
func run()->void:
	var w:=W.instantiate();root.add_child(w)
	await process_frame
	ck(w.start_world("20261227",true).ok,"actual fixed mapped start")
	var end:=Time.get_ticks_msec()+180000
	while w._geo_worker!=null and Time.get_ticks_msec()<end:
		await process_frame;OS.delay_msec(4)
	ck(w.geo_last_result.get("ok",false),"actual approved source installed")
	if w.session.last_state.is_empty():quit(1);return
	var found:=false;var requested:=false;var built:=false
	for day in range(1,91):
		var r:Dictionary=w.session.step(1,512)
		while r.pending_days>0:r=w.session.step(0,512)
		w._refresh_complete()
		if w.settlements.is_empty():continue
		var id:String=w.settlements.keys()[0]
		var row:Dictionary=w.settlements[id]
		var cell:Vector2i=row.native_cell
		if not found:
			found=true;w.select_site(id);w.focus_native_cell(cell)
			for i in range(20):await process_frame
			ck(w.site_markers.has(id),"actual native mapped site label")
			if w.site_markers.has(id):
				var marker:Label3D=w.site_markers[id]
				ck(marker.position==w.render_position(cell)+Vector3(0,6,0),"actual site label follows sampled surface")
			# A voluntary directive must be accepted by a real native actor.
			for id_actor in ["1","2","3","4","5"]:
				w.selected_id=id_actor
				for item in [[2,12,80],[3,6,70],[4,4,60]]:
					var reply:Dictionary=w.post_supply_selected(item[0],item[1],item[2])
					if reply.ok:print("MAPPED_SUPPLY ",id_actor," ",item," ",reply)
		if not requested and row.raw[2]>=10 and row.raw[3]>=4 and row.raw[4]>=2:
			for id_actor in ["1","2","3","4","5"]:
				w.selected_id=id_actor
				var reply:Dictionary=w.propose_selected(1)
				if reply.ok:requested=true;break
		if row.project==1 and row.work>0 or row.shelter:
			w.focus_native_cell(cell)
			for i in 200:await process_frame;OS.delay_msec(2)
			var snap:Dictionary=w.structure_presenter.view_snapshot()
			ck(not snap.meshes.is_empty(),"actual native constructed frame/shell imported")
			for m in snap.meshes.values():
				var p:Vector3=m.position
				ck(absf(p.y-w.presentation_ground_height(p.x,p.z))<0.0001,"actual symbolic construction sits on source surface")
			var hash:String=w.session.last_state.hash
			ck(w.session.refresh_state().hash==hash,"structure rendering no authority change")
			if row.shelter:built=true;break
		if w.session.last_state.game_over:break
	ck(found,"native autonomous camp actually formed")
	print("MAPPED_RELIEF_SITE checks=",checks," failures=",failures," camp=",found," project_requested=",requested," completed=",built)
	w.queue_free();await process_frame;quit(1 if failures else 0)
