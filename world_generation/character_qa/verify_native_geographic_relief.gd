extends SceneTree
const Relief=preload("res://game/scripts/native_geographic_relief.gd")
const Generated=preload("res://game/scripts/originai_generated_geographic_binding.gd")
const W=preload("res://native_generated_geographic_preview.tscn")
const N=preload("res://native_canonical_preview.tscn")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int)->void:
	for i in n:await process_frame
func ready(w:Node,day:int)->bool:
	var timeout:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<timeout:
		await process_frame;OS.delay_msec(2)
		if w._geo_worker==null and w.session.last_state.get("day",-1)==day and w.session.last_state.get("pending_days",-1)==0 and w.terrain_stream.pending.is_empty() and not w.terrain_nodes.is_empty():return true
	return false
func verify_mesh(relief:RefCounted)->void:
	var complete:Dictionary={}
	for y in range(-1,2):
		for x in range(-1,2):
			var c:=Vector2i(x,y)
			var mesh:ArrayMesh=relief.mesh(c)
			var a:=mesh.surface_get_arrays(0)
			var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
			var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
			ck(vertices.size()==289 and normals.size()==289 and indices.size()==1536,"fixed 512 faces per 3.2km tile")
			var center:=Vector3(x*3200+1600,0,y*3200+1600)
			for i in vertices.size():
				var p:=vertices[i]+center
				var key:=Vector2i(roundi(p.x),roundi(p.z))
				ck(absf(relief.height_at(p.x,p.z)-p.y)<0.00001,"actual sampled grid vertex height")
				ck(normals[i].is_normalized() and normals[i].y>0,"finite upward world normal")
				if complete.has(key):ck(complete[key][0]==p.y and complete[key][1]==normals[i],"shared edge height and normal bit-identical")
				else:complete[key]=[p.y,normals[i]]
			for i in range(0,indices.size(),3):
				var p:Vector3=(vertices[indices[i]]+vertices[indices[i+1]]+vertices[indices[i+2]])/3.0+center
				ck(absf(relief.height_at(p.x,p.z)-p.y)<0.001,"barycentric height on actual triangle")
	ck(complete.size()==2401,"unique full 49×49 source samples, no duplicated edges")
	ck(relief.mesh(Vector2i(2,0))==null and relief.height_at(7000,0)==0.0,"bounded source only")
func verify_view(w:Node)->void:
	var source:Dictionary=w._mapped_relief.snapshot()
	ck(source.sample_count==2401 and source.source_digest==w.session.local_terrain_hash and source.max_m>source.min_m,"actual nonflat verified source")
	var hash:String=w.session.last_state.hash
	ck(w.terrain_nodes.size()<=9 and w.terrain_stream.failed_queries==0,"native bounds")
	for c in w.terrain_nodes:
		var t:MeshInstance3D=w.terrain_nodes[c]
		var m:ArrayMesh=t.mesh
		ck(m!=null and m.surface_get_array_index_len(0)==1536 and t.get_meta("native_world_key")==w.session.world_key,"actual relief uses native tile class receipt")
	for id in w.rows:
		var cell:Vector2i=w.rows[id].native_cell
		var p:Vector3=w.render_position(cell)
		ck(p==w.citizen_view._position(cell) and absf(p.y-w.presentation_ground_height(p.x,p.z))<0.00001,"native cell centre shared by actor and focus")
	for cell in w.marker_nodes:
		var marker:Label3D=w.marker_nodes[cell]
		ck(marker.position==w.render_position(cell)+Vector3(0,3,0),"actual marker alignment")
	for id in w.visual_nodes:
		var actor:Node3D=w.visual_nodes[id]
		ck(actor.position==w.render_position(actor.get_meta("native_cell")),"actual actor alignment")
	for entry in w.decorative_cover.view_snapshot().rows:
		var p:Vector3=entry.position
		ck(absf(p.y-w.presentation_ground_height(p.x,p.z))<0.0001,"actual cover on interpolated terrain")
	for entry in w.structure_presenter.view_snapshot().meshes.values():
		var p:Vector3=entry.position
		ck(absf(p.y-w.presentation_ground_height(p.x,p.z))<0.0001,"symbolic site shell on interpolated terrain")
	for id in w.site_markers:
		var marker:Label3D=w.site_markers[id]
		ck(marker.position==w.render_position(w.settlements[id].native_cell)+Vector3(0,6,0),"actual native site label follows height")
	ck(absf(w._camera_focus.y-w.presentation_ground_height(w._camera_focus.x,w._camera_focus.z))<0.001,"focus on source relief")
	ck(w.session.refresh_state().hash==hash,"presentation preserves native authoritative state")
func run()->void:
	var start:=Time.get_ticks_msec()
	var source:Dictionary=Relief.enrich(Generated.generate.bind("42891",Generated.Cancellation.new()))
	ck(source.ok,"actual positive seed verification+relief worker")
	if not source.ok:print(source);quit(1);return
	var relief:=Relief.new()
	ck(relief.bind(source,source.digest),"bind accepted digest")
	ck(not Relief.new().bind(source,"0".repeat(64)),"reject mismatched source digest")
	var planet:RefCounted=source.planet;var r:Dictionary=source.receipt
	var lat:=float(r.latitude_prad)/Generated.Frame.PICORAD;var lon:=float(r.longitude_prad)/Generated.Frame.PICORAD
	for z in Relief.SIDE:
		for x in Relief.SIDE:
			var mx:=Relief.MIN_M+x*Relief.STEP;var mz:=Relief.MIN_M+z*Relief.STEP
			var p:Array[float]=planet.geodesic(lat,lon,float(mx)-50.0,-(float(mz)-50.0))
			var h:=float(planet.sample(p[0],p[1],0).height)-relief.datum_m
			ck(absf(relief.height_at(mx,mz)-h)<0.001,"independent exact source elevation sample")
	verify_mesh(relief)
	var s:=relief.snapshot()
	print("RELIEF_SOURCE ",s," worker_and_verify_ms=",Time.get_ticks_msec()-start)
	source.clear();planet=null
	var w:=W.instantiate();root.add_child(w)
	await frames(3)
	ck(w.start_world("42891",true).ok,"actual seed verification scheduled")
	ck(await ready(w,0),"actual seeded geography, native owner and relief installed")
	if w.session.last_state.is_empty():print(w.geo_last_result);w.queue_free();quit(1);return
	for i in 200:await process_frame;OS.delay_msec(2)
	ck(w._mapped_relief.snapshot()==s,"independent verification same exact derived relief")
	ck(not w.marker_nodes.is_empty(),"actual citizen markers available")
	ck(not w.decorative_cover.view_snapshot().rows.is_empty(),"actual visible cover loaded")
	# Simulated render-origin change without a native command moves only meshes.
	var stream=w.terrain_stream;var p0:Vector3=stream.nodes.values()[0].position
	var old_origin:Vector2i=stream.origin_cell
	var h0:float=stream.ground_height(50.0,50.0)
	ck(stream.rebase(Vector2i(32,32)),"chunk-aligned render origin accepted")
	ck(stream.nodes.values()[0].position==p0-Vector3(3200,0,3200) and stream.ground_height(-3150,-3150)==h0,"seam and altitude invariant under render rebase")
	ck(stream.rebase(old_origin),"restore display origin")
	verify_view(w)
	var original_hash:String=w.session.last_state.hash
	print("RELIEF_DAY0 ",original_hash)
	for cell in [Vector2i(-32,-32),Vector2i(63,63),Vector2i(-32,63),Vector2i.ZERO]:
		ck(w.focus_native_cell(cell),"bounded mapped camera")
		await frames(20);verify_view(w)
	ck(w.session.last_state.hash==original_hash,"camera, rebase and chunk changes read-only")
	# Mapped coordinates remain exact despite nonzero render altitude.
	ck(w.select_citizen("1"),"actual native founder")
	w._camera.size=12.0;w.focus_native_cell(w.rows["1"].native_cell,true)
	w.inspect_close=true;w.refresh_visuals()
	for i in 400:await process_frame;OS.delay_msec(2)
	ck(not w.visual_nodes.is_empty(),"actual inspected native actor loaded");verify_view(w)
	var old:Vector2i=w.rows["1"].native_cell
	var offer:Dictionary=w.suggest_selected(Vector2i(-3,0))
	ck(offer.ok,"actual native voluntary movement proposal")
	var p:Dictionary=w.advance_day(32)
	while p.ok and p.get("pending_days",0)>0:p=w.advance_day(32)
	ck(p.ok and w.session.last_state.day==1,"actual native day completed")
	await frames(30);verify_view(w)
	var entity:Dictionary=w.session.entity_stats("1")
	var new_cell:=Vector2i(int(entity.cell_x),int(entity.cell_y))
	print("RELIEF_DAY1 hash=",w.session.last_state.hash," cell=",new_cell," old=",old)
	var path:=ProjectSettings.globalize_path("user://relief_qa")
	var saved:Dictionary=w.save_world(path)
	ck(saved.ok and saved.hash==w.session.last_state.hash,"actual mapped checkpoint")
	ck(w.load_world(path).ok and await ready(w,1),"actual verified restore")
	ck(w.session.last_state.hash==saved.hash and w._mapped_relief.snapshot()==s,"exact state and derived relief replay")
	verify_view(w)
	w.queue_free();await frames(3)
	var plain:=N.instantiate();root.add_child(plain);await frames(3)
	ck(plain.start_world("20261227").ok,"ordinary native world")
	ck(plain._presentation_relief()==null and plain.render_position(Vector2i.ZERO).y==0 and plain.presentation_ground_height(200.0,200.0)==0,"ordinary exact flat presentation")
	for t in plain.terrain_nodes.values():ck(t.mesh is PlaneMesh and is_equal_approx(t.position.y,-0.1),"ordinary plane mesh unchanged")
	plain.queue_free();await frames(3)
	print("NATIVE_GEOGRAPHIC_RELIEF checks=",checks," failures=",failures)
	quit(1 if failures else 0)
