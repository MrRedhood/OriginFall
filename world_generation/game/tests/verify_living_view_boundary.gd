extends SceneTree
const View=preload("res://game/scripts/living_view_source.gd")
const WaterVisual=preload("res://game/scripts/animal_water_visual.gd")
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plant=preload("res://plant_ecology.gd")
var checks:=0
var failures:=0
func expect(v:bool,label:String)->void:
	checks+=1
	if not v:failures+=1;push_error(label)
func _initialize()->void:call_deferred("_test")
func _expected_position(world,ecology,a:Dictionary)->Vector3:
	# Original living presenter projection, test-local comparison.
	var xy:Array=world.local_xy(a.lat,a.lon)
	var state:Dictionary=world.sample(a.lat,a.lon,180+ecology.tick/Ecology.DAY_TICKS)
	var altitude:float=state.height
	var profile:Dictionary=ecology.profiles.get(a.taxon_model_id,{})
	if a.action=="swim" or profile.get("domain","") in ["marine","freshwater"]:
		if state.water!="none":altitude=float(state.water_height)-minf(1.2,maxf(.15,float(state.get("water_depth_m",2.0))*.25))
	if _expected_water_depth(state,profile,a)>0.0:altitude=float(state.water_height)
	if a.action=="fly":altitude=maxf(altitude,float(state.water_height))+10.0
	return Vector3(xy[0],altitude-world.anchor_height,xy[1])
func _expected_water_depth(state:Dictionary,profile:Dictionary,a:Dictionary)->float:
	var depth:float=float(state.get("water_depth_m",0.0))
	if profile.get("domain","") in ["amphibious","marine","freshwater"] and state.water!="none" and a.action!="fly" and WaterVisual.has_policy(str(a.taxon_model_id)) and is_finite(depth) and depth>.001 and is_finite(float(state.water_height)):return depth
	return 0.0
func _test()->void:
	var scene=load("res://planet_preview.tscn").instantiate()
	root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<deadline and (scene.living==null or not scene.living.ready_for_life or scene.chunks.size()!=25 or scene.living.placed_animals==0):
		await create_timer(.1).timeout
	expect(scene.living.ready_for_life and scene.chunks.size()==25 and scene.living.placed_animals>0,"actual world, plants and animal meshes")
	if failures>0:scene.queue_free();quit(1);return
	var live=scene.living;live.game_speed=0
	# Freeze only test observation once current authoritative tick settles.
	var stop:=Time.get_ticks_msec()+10000
	while not live._at_boundary() and Time.get_ticks_msec()<stop:
		await process_frame
	expect(live._at_boundary() and live.focus_job==null,"safe observation boundary")
	var world=scene.world;var ecology=live.ecology;var plants=live.plants
	var source:=View.new();expect(source.configure(world,ecology,plants),"actual matching owners")
	var other=World.new()
	expect(not View.new().configure(other,ecology,plants),"foreign world rejected")
	expect(not View.new().configure(world,ecology,Plant.new(world.world_seed)),"foreign plant owner rejected")
	var hash_before:String=ecology.state_hash()
	var lat:float=live.focus_lat;var lon:float=live.focus_lon
	var legacy:Array=ecology.visible_snapshots(lat,lon,450,24)
	var snapshot:Dictionary=source.wildlife_snapshot(lat,lon)
	expect(snapshot.ok and snapshot.version==1 and snapshot.world_seed==str(world.world_seed) and snapshot.tick==ecology.tick,"exact version, seed, tick")
	expect(not legacy.is_empty() and snapshot.rows.size()==legacy.size() and snapshot.rows.size()<=24,"same bounded selected animals")
	var fields=["id","bearing","action","life_stage","age_days","health","represented_count","species_id","taxon_model_id","juvenile_visual_available","juvenile_render_mode","juvenile_visual_fallback","visual_scale","growth_progress","juvenile_growth_ratio","action_sequence","inspection"]
	for i in snapshot.rows.size():
		var a:Dictionary=snapshot.rows[i];var b:Dictionary=legacy[i]
		var sample:Dictionary=world.sample(b.lat,b.lon,180+ecology.tick/Ecology.DAY_TICKS)
		var profile:Dictionary=ecology.profiles.get(b.taxon_model_id,{})
		var depth:float=_expected_water_depth(sample,profile,b)
		expect(a.size()==fields.size()+1+int(depth>0.0)+int(b.has("carcass_offer"))+int(b.has("hand_feed_offer")),"only exact approved render/inspection fields")
		expect(a.has("visual_water_depth_m")==bool(depth>0.0) and (depth==0.0 or a.visual_water_depth_m==depth),"Only selected actual local visual water depth")
		for field in fields:expect(a[field]==b[field],"legacy exact scalar parity "+field)
		expect(a.inspection.size()==6 and a.inspection.sex==(str(b.get("sex","unknown")) if int(b.represented_count)==1 else "group") and a.inspection.hunger==int(b.hunger) and a.inspection.thirst==int(b.thirst) and a.inspection.fatigue==int(b.fatigue),"Exact bounded new inspection evidence")
		expect(a.render_position==_expected_position(world,ecology,b),"exact local render position with selected surface baseline")
		if b.has("carcass_offer"):expect(a.get("carcass_offer")==b.carcass_offer and a.action=="dead","Exact collection offer on dead mapped animal only")
		expect(not a.has("lifecycle") and not a.has("owner") and not a.has("care") and not a.has("lat") and not a.has("lon"),"private state and geodetic coordinates absent")
		var seen:Dictionary=live.inspect_observed("animal",a.id)
		expect(seen==View.animal_observed(a),"published observed metadata matches actual UI boundary")
	var legacy_bytes:=JSON.stringify(legacy).to_utf8_buffer().size()
	var projected_bytes:=JSON.stringify(snapshot.rows).to_utf8_buffer().size()
	expect(projected_bytes<legacy_bytes,"actual smaller serialized display payload")
	var first:Dictionary=snapshot.rows[0].duplicate()
	snapshot.rows[0].id="forged"
	expect(source.wildlife_snapshot(lat,lon).rows[0]==first,"returned wildlife mutation isolated")
	expect(source.wildlife_snapshot(lat,lon,450,0).rows.is_empty(),"zero cap")
	expect(not source.wildlife_snapshot(lat,lon,450,25).ok,"oversized cap rejected")
	expect(not source.wildlife_snapshot(lat,lon,451,24).ok,"nonlocal radius rejected")
	expect(not source.wildlife_snapshot(NAN,lon,450,24).ok,"nonfinite coordinate rejected")
	expect(live.inspect_observed("animal","MISSING").is_empty(),"unknown animal has no observed details")
	expect(source.plant_observed("DETAIL:fake").is_empty(),"decorative terrain has no stock")
	expect(source.plant_observed("PLANT:fake").is_empty(),"unknown plant has no stock")
	var plant_id:String=plants.plants.keys()[0];var actual:Dictionary=plants.view(plant_id)
	var details:=source.plant_observed(plant_id)
	expect(details.size()==3 and details["Current growth stage"]==actual.stage and details["Remaining edible units"]==actual.edible and details["Remaining wood units"]==actual.wood,"actual plant projection exact stage/stock")
	details["Remaining wood units"]=-999
	expect(source.plant_observed(plant_id)["Remaining wood units"]==actual.wood,"plant projection mutation isolated")
	expect(live.inspect_observed("natural",plant_id)==source.plant_observed(plant_id),"actual host routes observed plant scalars")
	# Actual visible, ray-picked natural object with a registered finite
	# stock: interactive profile must consume the bounded projection.
	var found:Dictionary={}
	var screen:=Vector2.ZERO
	for c in scene._inspect_candidates():
		if c.kind!="natural" or live.inspect_observed("natural",c.id).is_empty():continue
		var center:Vector3=c.transform*c.bounds.get_center()
		if scene.camera.is_position_behind(center):continue
		var pos:Vector2=scene.camera.unproject_position(center)
		if not root.get_visible_rect().has_point(pos):continue
		var picked:Dictionary=scene.inspect_screen(pos)
		if picked.is_empty() or live.inspect_observed("natural",str(picked.get("instance_id",""))).is_empty():continue
		found=picked;screen=pos;break
	expect(not found.is_empty(),"actual ray-pick of authoritative registered plant")
	if not found.is_empty():
		var observed:Dictionary=live.inspect_observed("natural",found.instance_id)
		expect(found.observed["Current growth stage"]==observed["Current growth stage"] and found.observed["Remaining edible units"]==observed["Remaining edible units"] and found.observed["Remaining wood units"]==observed["Remaining wood units"],"actual displayed profile exact finite plant scalars")
		scene._tap_profile(screen)
		expect(scene.profile_panel.visible and scene.profile_panel.current.instance_id==found.instance_id and scene.profile_panel.current.observed==found.observed,"actual opened UI receives same observed profile")
		print("LIVING_BOUNDARY_SELECTED ",found.instance_id)
		scene.profile_panel.close_profile()
	expect(ecology.state_hash()==hash_before,"all read-only display queries preserve exact authoritative world hash")
	# A real temporary worker makes the host's read guard close. This
	# fixture deliberately performs no ecology/stock work on that worker.
	var prior=live.focus_job
	live.focus_job=Thread.new()
	expect(live.focus_job.start(func():OS.delay_msec(40))==OK,"actual worker guard fixture started")
	expect(live.inspect_observed("natural",plant_id).is_empty(),"plant UI guarded during active owner window")
	live.focus_job.wait_to_finish();live.focus_job=prior
	var free_world:=World.new()
	var free_ecology:=Ecology.new()
	var free_plants:=Plant.new(free_world.world_seed)
	# Weak owner references must not keep a local preview alive; the
	# configured actual source below gets destroyed with its actual host.
	scene.queue_free();await process_frame;await process_frame
	# Work only with a detached intentionally configured empty owner (not a
	# fabricated state or new population), then expire all three owners.
	free_ecology.world=free_world;free_ecology.plants=free_plants
	var weak:=View.new();expect(weak.configure(free_world,free_ecology,free_plants),"detached owner view configure")
	free_ecology=null;free_plants=null;free_world=null
	expect(not weak.wildlife_snapshot(0,0).ok and weak.plant_observed("PLANT:fake").is_empty(),"expired owners fail closed")
	print("LIVING_VIEW_BOUNDARY checks=",checks," failures=",failures," actual_animals=",legacy.size()," world_hash=",hash_before," legacy_json_bytes=",legacy_bytes," projected_json_bytes=",projected_bytes)
	quit(1 if failures else 0)
