extends SceneTree
const Presenter := preload("res://game/scripts/building_presenter.gd")
class Provider:
	extends RefCounted
	var catalog: Dictionary = {}
	var snapshot: Dictionary = {}
	func visual_catalog() -> Dictionary:
		return catalog
	func render_snapshot(_lat: float, _lon: float, _distance: float, _limit: int) -> Dictionary:
		return snapshot
var checks := 0
var failures := 0
func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)
func _initialize() -> void:
	call_deferred("_run")
func wait_for(view: Node, count: int) -> void:
	var deadline := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < deadline:
		var outcome: Dictionary = view.refresh(0.0, 0.0)
		if outcome.ok and outcome.unresolved == 0 and outcome.visible == count:
			return
		await process_frame
func _run() -> void:
	var provider := Provider.new()
	provider.catalog = {"ok": true, "version": 1, "world_seed": "20261229", "definitions": [{"id":"BLD-000001","pack_file":"Primitive_Shelters_001.glb","mesh_roles":{"complete":"R1","near":"R0","far":"R2","construction":"frame","damaged":"damaged"},"state_mesh_proxy":false}]}
	var rows: Array = []
	for i in 48:
		var x := float(i % 8) * 4
		var z := float(floori(i / 8.0)) * 4
		rows.append({"id":"b%02d"%i,"definition_id":"BLD-000001","status":"complete","condition":10000,"distance_m":150.0,"position":[x,0.0,z],"orientation_deg":90 if i%2 else 0})
	provider.snapshot = {"ok":true,"version":1,"world_seed":"20261229","rows":rows}
	var p := Presenter.new()
	root.add_child(p)
	ck(p.bind_source(provider), "real approved manifest")
	await wait_for(p,48)
	var first := p.view_snapshot()
	ck(first.meshes.size()==48 and p.batch_metrics().instances==48 and p.batch_metrics().buckets==1, "48 actual authored R1 meshes use one bucket")
	var picks: Array = p.inspection_candidates()
	ck(picks.size()==48 and picks[0].asset=="BLD-000001" and picks[0].id=="b00", "exact batched inspection identities")
	ck(picks[1].transform.origin.x==4.0, "actual picked transform")
	var children := p.get_children()
	var individual := 0
	for child in children:
		if child is MeshInstance3D and not child.is_queued_for_deletion():
			individual += 1
	ck(individual==0, "no individual complete-building mesh nodes")
	var measured: Dictionary = p.batch_metrics()
	var work_before:=p.batch_refresh_diagnostics()
	p.refresh(0.0,0.0)
	var work_after:=p.batch_refresh_diagnostics()
	ck(p.batch_metrics().updated_buckets==0, "unchanged completed view no uploads")
	ck(work_after.submissions==work_before.submissions and work_after.unchanged_skips==work_before.unchanged_skips+1,"unchanged exact set bypasses bucket grouping entirely")
	# No stale fast path under a changed GPU guard.
	p._batcher.instance_limit=47
	var guarded:Dictionary=p.refresh(0.0,0.0)
	ck(guarded.ok and guarded.visible==48 and guarded.batched==0 and p.batch_metrics().instances==0,"changed guard falls back to exact individual geometry")
	ck(p.view_snapshot().meshes==first.meshes and p.inspection_candidates()==picks,"guard fallback does not lose a building or inspection identity")
	p._batcher.instance_limit=4096
	await wait_for(p,48)
	ck(p.batch_metrics().instances==48,"restored guard re-enables batching")
	rows[1].position[0]+=128.0
	p.refresh(0.0,0.0)
	ck(p.batch_metrics().updated_buckets>0 and p.inspection_candidates()[1].transform.origin.x==132.0,"a real transform/sector change invalidates the skip")
	rows[1].position[0]-=128.0
	p.refresh(0.0,0.0)
	ck(p.view_snapshot().meshes==first.meshes and p.inspection_candidates()==picks,"exact projection restored after movement")
	p.batch_static=false
	await wait_for(p,48)
	ck(p.view_snapshot().meshes==first.meshes and p.batch_metrics().instances==0, "legacy individual exact view comparison")
	ck(p.inspection_candidates()==picks, "individual/batched pick parity")
	p.batch_static=true
	await wait_for(p,48)
	ck(p.batch_metrics().instances==48, "restore batch mode")
	rows[1].status="building"
	rows[1].labor_progress_bp=4200
	await wait_for(p,48)
	ck(p.batch_metrics().instances==47 and p.view_snapshot().meshes.b01.mesh=="BLD-000001_frame", "actual construction frame remains individual")
	rows[1].status="complete";rows[1].erase("labor_progress_bp")
	rows[1].distance_m=25.0
	await wait_for(p,48)
	ck(p.batch_metrics().instances==48 and p.batch_metrics().buckets==2 and p.view_snapshot().meshes.b01.mesh=="BLD-000001_R0", "actual near LOD re-buckets")
	rows[1].distance_m=400.0
	await wait_for(p,48)
	ck(p.view_snapshot().meshes.b01.mesh=="BLD-000001_R2" and p.batch_metrics().buckets==2, "actual far LOD re-buckets")
	rows.resize(1)
	await wait_for(p,1)
	ck(p.batch_metrics().instances==1 and p.batch_metrics().buckets==1 and p.inspection_candidates().size()==1, "eviction drops old buckets and picks")
	p.clear_view()
	ck(p.batch_metrics().instances==0 and p.view_snapshot().meshes.is_empty(), "clear frees batch")
	p.queue_free()
	print("BUILDING_STATIC_BATCH_QA checks=%d failures=%d baseline_actors=48 batched_instances=%d batches=%d triangles=%d surfaces=%d" % [checks,failures,measured.instances,measured.buckets,measured.active_triangles,measured.surface_submissions])
	quit(1 if failures else 0)
