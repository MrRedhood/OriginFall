extends SceneTree
const Preview=preload("res://game/scripts/native_canonical_preview.gd")
const Structures=preload("res://game/scripts/native_structure_presenter.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String):
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func settle(scene:Node)->Dictionary:
	var snapshot:Dictionary=scene.structure_presenter.view_snapshot()
	for i in range(300):
		if not snapshot.pending and (snapshot.meshes.size()==snapshot.wanted or not snapshot.failed.is_empty()):break
		await process_frame
		OS.delay_msec(2)
		snapshot=scene.structure_presenter.view_snapshot()
	return snapshot

func run():
	var fixture:=OS.get_environment("ORIGINFALL_QA_SETTLEMENT_FIXTURE")
	ck(fixture.is_absolute_path(),"native fixture")
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("20261227",true).ok,"actual canonical founding")
	for day in range(1,4):
		var step:Dictionary=scene.session.step(1,512)
		while step.pending_days>0:step=scene.session.step(0,512)
		scene._refresh_complete()
	ck(scene.settlements.size()==1 and scene.settlements.values()[0].founded_day==3,"actual voluntary founding on day three")
	ck(scene.structure_presenter.view_snapshot().meshes.is_empty(),"founding alone creates no completed model")
	ck(scene.load_world(fixture).ok,"actual empty native camp checkpoint")
	ck(scene.structure_presenter.view_snapshot().meshes.is_empty(),"empty site has no structure")
	scene.select_citizen("1");scene.select_site("1")
	for item in [[2,12,80],[3,6,70],[4,4,60]]:
		ck(scene.post_supply_selected(item[0],item[1],item[2]).ok,"real native supply")
	var accepted:=-1;var finished:=-1;var saw_frame:=false;var last_hash:=""
	for day in range(1,91):
		var step:Dictionary=scene.session.step(1,512)
		while step.pending_days>0:step=scene.session.step(0,512)
		var site:Dictionary=scene.session.settlement_page().rows[0]
		if accepted<0 and site.raw[2]>=10 and site.raw[3]>=4 and site.raw[4]>=2:
			for id in ["1","2","3","4","5"]:
				scene.selected_id=id
				var result:Dictionary=scene.propose_selected(1)
				if result.ok:
					accepted=day
					site=scene.session.settlement_page().rows[0]
					ck(site.project==1 and site.work==0 and not site.shelter,"actual proposed unworked project")
					break
		scene._refresh_complete()
		scene.focus_native_cell(site.native_cell)
		last_hash=scene.session.last_state.hash
		var snapshot:Dictionary=await settle(scene)
		ck(snapshot.failed.is_empty(),"actual manifest-approved mesh available")
		ck(snapshot.triangles<=Structures.MAX_TRIANGLES and snapshot.cached_packs<=2,"budget")
		ck(scene.session.refresh_state().hash==last_hash,"visual read-only state hash")
		if site.project==1 and site.work>0 and not site.shelter:
			saw_frame=true
			ck(snapshot.meshes.size()==1 and snapshot.meshes.values()[0].mesh=="BLD-000001_frame","actual unfinished frame art")
		elif site.shelter:
			finished=day
			ck(snapshot.meshes.size()==1 and snapshot.meshes.values()[0].mesh=="BLD-000001_R1","actual completed shelter R1 art")
			break
		else:ck(snapshot.meshes.is_empty(),"no premature mesh")
	ck(accepted==44 and finished==50 and saw_frame,"native fixture timeline day44→50")
	if finished<0:quit(1);return
	var completed:Dictionary=scene.settlements["1"]
	var receipt:Dictionary=scene.structure_presenter.view_snapshot()
	var symbol:Dictionary=receipt.meshes.values()[0]
	ck(symbol.cell==completed.native_cell and symbol.sites==["1"] and symbol.triangles==280,"exact source identity cell and actual triangle count")
	var checkpoint:=ProjectSettings.globalize_path("user://native_structure_qa")
	var save:Dictionary=scene.save_world(checkpoint);ck(save.ok,"save actual shelter state")
	ck(scene.focus_native_cell(Vector2i(100,100)),"pan beyond native site")
	await process_frame
	ck(scene.structure_presenter.view_snapshot().meshes.is_empty(),"bounded camera culls")
	ck(scene.focus_native_cell(completed.native_cell),"rebase back to actual site")
	receipt=await settle(scene)
	ck(receipt.meshes.size()==1 and receipt.meshes.values()[0].cell==completed.native_cell,"camera rebase preserves native cell")
	ck(scene.load_world(checkpoint).ok and scene.session.last_state.hash==save.hash,"restore exact native state")
	scene.focus_native_cell(completed.native_cell)
	receipt=await settle(scene)
	ck(receipt.meshes.size()==1 and receipt.meshes.values()[0].mesh=="BLD-000001_R1","completed native shelter reconstituted")
	# Real native storage, also earned through supplies and completed work.
	ck(scene.load_world(fixture).ok,"restore original empty camp for independent native storage scenario")
	scene.select_citizen("1");scene.select_site("1")
	for item in [[2,12,80],[3,10,70],[4,5,60]]:
		var posted:Dictionary=scene.post_supply_selected(item[0],item[1],item[2])
		ck(posted.ok,"additional actual native storage supply")
	var storage_accepted:=-1;var storage_done:=-1;var saw_storage_frame:=false
	for day in range(1,181):
		var step:Dictionary=scene.session.step(1,512)
		while step.pending_days>0:step=scene.session.step(0,512)
		var site:Dictionary=scene.session.settlement_page().rows[0]
		if storage_accepted<0 and site.raw[2]>=8 and site.raw[3]>=6 and site.raw[4]>=2:
			for id in ["1","2","3","4","5"]:
				scene.selected_id=id
				if scene.propose_selected(2).ok:
					storage_accepted=day
					site=scene.session.settlement_page().rows[0]
					break
		scene._refresh_complete();scene.focus_native_cell(site.native_cell)
		var visuals:Dictionary=await settle(scene)
		var meshes:Array=[]
		for mesh in visuals.meshes.values():meshes.append(mesh.mesh)
		if site.project==2 and site.work>0 and not site.storage:
			saw_storage_frame=true
			ck("BLD-000021_frame" in meshes and "BLD-000021_R1" not in meshes,"storage unfinished frame only")
		if site.storage:
			storage_done=day
			ck("BLD-000021_R1" in meshes and "BLD-000021_frame" not in meshes,"real completed storage symbolic model")
			break
	ck(storage_accepted>0 and storage_done>storage_accepted and saw_storage_frame,"actual storage work timeline")
	print("NATIVE_STORAGE accepted_day=",storage_accepted," completed_day=",storage_done)
	# Controlled read-only projection stress: no native operations or invented
	# checkpoint. Exercises all existing mesh roles and budget-clamped symbols.
	var projection:=Structures.new();root.add_child(projection)
	var rows:Dictionary={}
	for i in range(50):
		var id:=str(i+1);rows[id]={"id":id,"native_cell":Vector2i(i%10,i/10),"shelter":true,"storage":true,"project":2,"work":1,"required":12}
	ck(projection.reconcile(rows,"qa-render-fixture",1,Vector2i.ZERO,Vector2i.ZERO,1800.0),"controlled projection")
	for i in range(500):
		projection.service()
		await process_frame
		OS.delay_msec(2)
		var status:Dictionary=projection.view_snapshot()
		if not status.pending and status.wanted==status.meshes.size():break
	var status:Dictionary=projection.view_snapshot()
	ck(status.wanted==24 and status.meshes.size()==24 and status.cached_packs==2 and status.triangles<=Structures.MAX_TRIANGLES and status.failed.is_empty(),"bounded 8 cells, 24 symbols, 2 GLB packs")
	var counts:Dictionary={}
	for r in status.meshes.values():counts[r.mesh]=counts.get(r.mesh,0)+1
	ck(counts=={"BLD-000001_R2":8,"BLD-000021_R2":8,"BLD-000021_frame":8},"exact imported far and storage frame roles")
	var colocated:Dictionary={}
	for i in 4:
		var id:=str(i+1)
		colocated[id]={"id":id,"native_cell":Vector2i.ZERO,"shelter":true,"storage":true,"project":1,"work":1,"required":12}
	ck(projection.reconcile(colocated,"qa-render-fixture",2,Vector2i.ZERO,Vector2i.ZERO,220.0),"co-located native rows projected as one diagram")
	for i in range(8):projection.service()
	var grouped:Dictionary=projection.view_snapshot()
	ck(grouped.meshes.size()==3 and grouped.wanted==3,"one per kind rather than twelve overlapping models")
	var xs:Array=[]
	for r in grouped.meshes.values():
		ck(r.cell==Vector2i.ZERO and r.sites==["1","2","3","4"],"all native IDs retained in symbolic grouping")
		xs.append(r.position.x)
	xs.sort()
	ck(xs==[44.0,50.0,56.0],"explicit bounded diagram offsets only")
	projection.clear_view();ck(projection.view_snapshot().meshes.is_empty(),"clear view instantly")
	projection.queue_free();scene.queue_free();await process_frame;await process_frame
	print("NATIVE_STRUCTURE_PRESENTATION checks=",checks," failures=",failures," accepted_day=",accepted," finished_day=",finished," stress_triangles=",status.triangles)
	quit(1 if failures else 0)
