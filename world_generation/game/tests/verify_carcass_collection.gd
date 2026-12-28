extends SceneTree
const World=preload("res://planet_world.gd")
const Plants=preload("res://plant_ecology.gd")
const E=preload("res://game/scripts/animal_ecology.gd")
const Production=preload("res://production_engine.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Preview=preload("res://planet_preview.gd")
const Living=preload("res://game/scripts/living_world.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const CP=preload("res://game/scripts/construction_panel.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func select_native(w,e,model:String)->String:
	# Actual deterministic procedural cohort, not a forged animal or initialized stock.
	for i in range(w.environment.provinces.size()):
		var pos:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		if not e.native_candidates(pos[0],pos[1]).has(model):continue
		var t:Vector2i=e.tile(pos[0],pos[1])
		for dx in range(-2,3):
			for dz in range(-2,3):
				var cell:=t+Vector2i(dx,dz)
				var plan:Array=e._planned_native_cohort(cell,e.key(cell))
				for a in plan:
					if a.species_id!=model or a.life_stage=="juvenile":continue
					if e._ensure_patch(cell,true):return a.id
	return ""
func _run()->void:
	var w:=World.new()
	if not w.load_atlas():quit(1);return
	var plants:=Plants.new(w.world_seed);var e:=E.new()
	ck(e.initialize(w,plants,null,false),"Real owner")
	var deer:=select_native(w,e,"FAU-000030")
	var rabbit:=select_native(w,e,"FAU-000031")
	ck(not deer.is_empty() and not rabbit.is_empty(),"Two actual seeded mapped species")
	if deer.is_empty() or rabbit.is_empty():quit(1);return
	var a:Dictionary=e.entities[deer]
	var b:Dictionary=e.entities[rabbit]
	var session:=Session.new()
	ck(session.configure(w) and session.ensure_gathering(e),"Actual combined authority")
	ck(session.production.inventory_snapshot().is_empty(),"No starting stock")
	ck(not session.collect_carcass(e,deer,a.lat,a.lon).ok,"Live animal not collectible")
	# Controlled mortality fixture operates only on actual admitted native animals.
	e._kill(a,"QA controlled death")
	ck(a.has("death_tick") and a.death_tick==e.tick and a.carcass_created==a.carcass_remaining,"Actual capacity and known game-clock death")
	var legacy:Dictionary=e.snapshot();legacy.entities[deer].erase("death_tick")
	var legacy_e:=E.new();legacy_e.initialize(w,Plants.new(w.world_seed),null,false)
	ck(legacy_e.restore(legacy) and legacy_e.carcass_offer(legacy_e.entities[deer]).is_empty(),"Unknown historical death not converted into stock")
	var remote:Array=w.geodesic(a.lat,a.lon,250.0,0.0)
	ck(not session.collect_carcass(e,deer,remote[0],remote[1]).ok and not session.collect_carcass(e,"MISSING",a.lat,a.lon).ok,"Distance and identity gates")
	var synthetic:=E.new();synthetic.initialize(w,Plants.new(w.world_seed),null,true)
	var synthetic_id:=synthetic.create_test_actor("FAU-000030",a.lat,a.lon,"female")
	ck(not synthetic_id.is_empty(),"Explicit synthetic fixture")
	if not synthetic_id.is_empty():
		synthetic._kill(synthetic.entities[synthetic_id],"fixture")
		ck(synthetic.carcass_offer(synthetic.entities[synthetic_id]).is_empty(),"Synthetic corpse never creates player stock")
	# Actual finite meal shares inventory before collection; consumer is an explicitly
	# owner-admitted QA animal, no human actions or stock grants.
	var consumer:Array=e.admit_managed("qa:consumer","PAN-000053",a.lat,a.lon,1,0)
	ck(not consumer.is_empty(),"Actual fixture consumer")
	if consumer.is_empty():quit(1);return
	var c:Dictionary=e.entities[consumer[0]]
	var pr:Dictionary=e.profiles[c.species_id]
	ck(e._feed(c,pr,[{"id":deer,"distance":0.5}]),"Actual wildlife consumes same carcass pool")
	var stock_before:int=a.carcass_remaining
	ck(stock_before<a.carcass_created,"Wildlife already reduced pool")
	# Render exact native deer asset and ray-pick using actual preview path.
	w.set_anchor(a.lat,a.lon)
	var living:=Living.new();root.add_child(living);living.set_process(false)
	living.world=w;living.ecology=e;living.plants=plants;living.ready_for_life=true
	ck(living._view_source.configure(w,e,plants),"Actual read-only view binding")
	var projected:Dictionary=living._view_source.wildlife_snapshot(a.lat,a.lon)
	living.actor_snapshots.assign(projected.rows)
	var row:Dictionary={}
	for item in projected.rows:
		if item.id==deer:row=item;break
	ck(not row.is_empty() and row.carcass_offer.available==stock_before,"Projected actual remaining stock")
	living.presenter.async_pack_loading=false
	ck(living.presenter.show_entity(row,row.render_position,row.bearing,"dead"),"Actual imported deer mesh shown")
	var scene:=Preview.new();scene.world=w;scene.living=living;scene.workshop=session
	scene.profile_catalog=Profiles.new(session.catalog)
	scene.profile_panel=ProfilePanel.new();root.add_child(scene.profile_panel)
	scene.construction_panel=CP.new();root.add_child(scene.construction_panel);scene.construction_panel.hide()
	scene.recipe_book=Control.new();root.add_child(scene.recipe_book)
	scene.gather_panel=Control.new();root.add_child(scene.gather_panel)
	var cam:=Camera3D.new();root.add_child(cam);scene.camera=cam;cam.make_current()
	var candidates:Array=living.presenter.inspection_candidates()
	ck(candidates.size()==1 and candidates[0].id==deer,"Actual visible animal pick bound")
	if candidates.is_empty():scene.free();quit(1);return
	var target:Vector3=candidates[0].transform*candidates[0].bounds.get_center()
	cam.position=target+Vector3(0,2,7);cam.look_at(target)
	await process_frame
	scene._tap_profile(cam.unproject_position(target))
	ck(scene.profile_panel.visible and scene.profile_panel.current.get("instance_id")==deer,"Actual ray-click dead animal opens exact profile")
	ck(scene.profile_panel.action_bar.get_child_count()==1 and scene.profile_panel.action_bar.get_child(0).text.contains("Deer meat"),"Actual mapped collection button")
	if scene.profile_panel.action_bar.get_child_count()!=1:scene.free();quit(1);return
	scene.profile_panel.action_bar.get_child(0).pressed.emit()
	ck(scene.pending_gather.get("kind")=="carcass" and scene.profile_panel.action_pending,"Actual button queues one collection")
	scene.workshop_dirty=false
	scene._process_workshop()
	ck(scene.pending_gather.is_empty() and not scene.profile_panel.action_pending and session.production.available("deer_meat")==10,"Actual queued dispatch credits committed stock")
	ck(a.carcass_remaining==stock_before-10 and a.carcass_consumed+a.carcass_remaining==a.carcass_created and a.carcass_player_units==10,"Player cannot duplicate already-consumed wildlife stock")
	ck(scene.profile_panel.action_feedback.text.contains("10") and scene.profile_panel.current.observed["Carcass collectable stock (game units)"]==a.carcass_remaining,"Profile shows committed feedback and new quantity")
	# Same finite pool remains available to wildlife and cannot be replenished.
	ck(e._feed(c,pr,[{"id":deer,"distance":0.5}]),"Wildlife can continue consuming the remainder")
	e._kill(b,"QA controlled death")
	# Separate synthetic destination capacity fixture: do not alter real workshop inventory.
	var full:=Production.new(session.catalog)
	ck(full.credit_external("rabbit_meat",full.MAX_STOCK,"qa:capacity"),"Explicit isolated full-capacity fixture")
	var remaining:int=b.carcass_remaining
	var receipts:int=e.carcass_claims.size()
	ck(not e.collect_carcass(rabbit,b.lat,b.lon,full,Session.ERA,true).ok and b.carcass_remaining==remaining and e.carcass_claims.size()==receipts,"Rejected destination leaves source untouched")
	var result:Dictionary=session.collect_carcass(e,rabbit,b.lat,b.lon)
	ck(result.ok and result.resource_id=="rabbit_meat" and session.production.available("rabbit_meat")==10,"Second mapped resource exact")
	var claims_before:=e.carcass_claims.size()
	# End of in-game eligibility window purely game balance. No real food safety.
	var late:=E.new();late.initialize(w,Plants.new(w.world_seed),null,false)
	ck(late.restore(e.snapshot()),"Current claim state independently restorable")
	late.tick=late.entities[rabbit].death_tick+E.CARCASS_WINDOW_TICKS
	ck(late.carcass_offer(late.entities[rabbit]).is_empty(),"Window expires without renewing source")
	ck(e.carcass_claims.size()==claims_before and session.production.audit().valid,"Production conserved and no side effects from read-only queries")
	var owned:Array=e.admit_managed("qa:owned","PAN-000026",a.lat,a.lon,1,0)
	ck(owned.size()==1,"Actual owned fixture")
	if not owned.is_empty():
		e._kill(e.entities[owned[0]],"QA controlled death")
		ck(not session.collect_carcass(e,owned[0],a.lat,a.lon).ok,"Owned/unmapped carcass rejected")
	var snapshot:Dictionary=session.snapshot(e)
	var path:="user://carcass_collection_fixture.json"
	ck(session.save(e,path),"Actual combined atomic save")
	var restored:Dictionary=session.restore_file(path)
	ck(not restored.is_empty() and restored.ecology.state_hash()==e.state_hash() and session.production.available("deer_meat")==10,"Actual reset/reload retains player and wildlife pool")
	if restored.is_empty():scene.free();quit(1);return
	var old_hash:String=restored.ecology.state_hash()
	var raw:Dictionary=snapshot.duplicate(true)
	raw.ecology.carcass_claims.values()[0].units+=1
	ck(session.load_snapshot(raw).is_empty(),"Forged source receipt rejected")
	raw=snapshot.duplicate(true);raw.ecology.entities[deer].carcass_player_units+=1
	ck(session.load_snapshot(raw).is_empty(),"Forged per-source player debit rejected")
	raw=snapshot.duplicate(true);raw.ecology.carcass_claims.clear()
	ck(session.load_snapshot(raw).is_empty(),"Missing source receipt rejected")
	raw=snapshot.duplicate(true);raw.ecology.carcass_claim_version=2
	ck(session.load_snapshot(raw).is_empty(),"Unknown receipt version rejected")
	raw=snapshot.duplicate(true);var external_id:String=raw.ecology.carcass_claims.keys()[0]
	raw.production.external[external_id].quantity+=1
	raw.production.inventory[raw.production.external[external_id].resource]+=1
	ck(session.load_snapshot(raw).is_empty(),"Consistent forged destination ledger fails actual cross-owner match")
	raw=snapshot.duplicate(true);raw.ecology.entities[deer].death_tick=-1
	ck(session.load_snapshot(raw).is_empty(),"Invalid death provenance rejected")
	raw=snapshot.duplicate(true);raw.ecology.entities[deer].death_tick=[]
	ck(session.load_snapshot(raw).is_empty(),"Malformed nested death clock rejected before arithmetic")
	raw=snapshot.duplicate(true);raw.ecology.entities[deer].carcass_player_units={"forged":10}
	ck(session.load_snapshot(raw).is_empty(),"Malformed nested debit rejected before arithmetic")
	ck(restored.ecology.state_hash()==old_hash,"Failed loads preserve current authority")
	# Actual exhausted carcass + archive preserves claim history.
	while a.carcass_remaining>0:
		if not e._feed(c,pr,[{"id":deer,"distance":0.5}]):break
	ck(a.carcass_remaining==0 and a.carcass_consumed==a.carcass_created,"Exhausted source cannot replenish")
	e.active.clear();e.compact_inactive(64)
	ck(e.archive.actors.has(deer) and e.entity_record(deer).carcass_player_units==10,"Cold carcass retains exact player transfer")
	var archived:=E.new();archived.initialize(w,Plants.new(w.world_seed),null,false)
	ck(archived.restore(e.snapshot()) and archived.state_hash()==e.state_hash(),"Archived claim validated across exact restore")
	ck(archived.carcass_offer(archived.entity_record(deer)).is_empty(),"Archived depleted source offers no new stock")
	var combined_archive:Dictionary=session.load_snapshot(session.snapshot(e))
	ck(not combined_archive.is_empty() and combined_archive.ecology.archive.actors.has(deer) and session.production.available("deer_meat")==10,"Combined restore reconciles actual archived player stock")
	var mid_native:Dictionary=late.entities[rabbit]
	# Actually execute native accelerated simulation until eligibility expires.
	late.tick=int(mid_native.death_tick)
	var start_day:int=late.tick/E.DAY_TICKS
	while late.tick/E.DAY_TICKS<start_day+1:late.advance_days(start_day+1,256)
	ck(late.carcass_offer(late.entities[rabbit]).is_empty() and late.carcass_claims.size()==claims_before,"Actual elapsed day cannot renew or duplicate the claim")
	print("CARCASS COLLECTION QA ",checks," checks; ",failures," failures")
	for node in [scene.profile_panel,scene.construction_panel,scene.recipe_book,scene.gather_panel,cam,living]:node.queue_free()
	scene.free();session.close_site_clearance()
	for suffix in ["",".prev"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	await process_frame
	quit(1 if failures else 0)
