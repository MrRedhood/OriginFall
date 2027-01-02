extends SceneTree
## Fresh player descriptor and real historical saves must not alias. Old
## coordinate/ledger contracts remain tested by verify_virtual_world etc.
const V=preload("res://game/scripts/virtual_world.gd")
const C=preload("res://game/scripts/virtual_world_coordinates.gd")
const R=preload("res://game/scripts/virtual_region_state.gd")
const H=preload("res://game/scripts/virtual_horizon.gd")
const Starts=preload("res://game/scripts/virtual_start_presets.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Tiles=preload("res://game/scripts/construction_tiles.gd")
const Scene=preload("res://planet_preview.tscn")
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",why)
func _initialize()->void:call_deferred("run")
func checkpoint(w,ledger,point:Array)->Dictionary:
	var xy:Array=w.global_meters(point[0],point[1])
	return {"lat":point[0],"lon":point[1],"zoom":38.0,"render_window_km":12,"virtual_position":C.from_meters(xy[0],xy[1],w.side_length_m),"virtual_region_state":ledger.snapshot()}
func roundtrip(w)->void:
	var point:=Starts.point(w)
	ck(point.size()==2,"actual seeded legal camp suggestion")
	if point.size()!=2:return
	var s:=Session.new();var e:=Ecology.new()
	ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e) and s.found_camp(point[0],point[1]),"real independent settlement, ecology and founded camp")
	if s.camp==null:s.close_site_clearance();return
	ck(Tiles.enabled(w) and s.research!=null and s.survival.living_count()==30,"actual city features and starting citizens available")
	var xy:Array=w.global_meters(point[0],point[1]);var ledger:=R.new()
	ledger.configure(w.world_seed,w.side_length_m/10000)
	var region:=C.region(xy[0],xy[1],w.side_length_m)
	ck(ledger.register_region(region,30) and ledger.claim_active(region),"only actual populated region is registered")
	var view:=checkpoint(w,ledger,point)
	var journal:=Journal.new();journal.observe_calendar(0,30,"")
	view["city_journal"]=journal.snapshot();view["city_calendar_credit"]=0.5
	var path:="user://originfall_world_%s.json"%w.world_seed
	if FileAccess.file_exists(path):
		ck(false,"QA save path is occupied; refuses overwrite");s.close_site_clearance();return
	ck(s.save(e,path,view),"real checksummed settlement writer")
	var loader:=Scene.instantiate()
	loader.set_virtual_world_requested()
	var loaded:Dictionary=loader._prepare_initial_world(w.world_seed,true)
	ck(loaded.get("world") is V and loaded.world.side_length_m==w.side_length_m and loaded.world.atlas_hash()==w.atlas_hash() and loaded.world.environment_hash()==w.environment_hash(),"actual Resume geography selector restores exact old/new map descriptor")
	if loaded.get("world") is V:
		var next:=Session.new()
		ck(next.configure(loaded.world),"fresh actual restore owner")
		var state:=next.restore_file(path)
		ck(not state.is_empty() and next.camp!=null and next.survival.living_count()==30 and next.production.inventory_snapshot()==s.production.inventory_snapshot(),"no population or resource change across real save restore")
		var restored_view:Dictionary=state.get("view",{})
		var saved_journal:Variant=restored_view.get("city_journal")
		ck(Journal.valid_snapshot(saved_journal,0) and int(saved_journal.last_day)==0 and saved_journal.entries.size()==1 and int(saved_journal.entries[0].day)==0 and str(saved_journal.entries[0].text)==str(view.city_journal.entries[0].text) and str(saved_journal.entries[0].kind)==str(view.city_journal.entries[0].kind) and is_equal_approx(float(restored_view.get("city_calendar_credit",-1)),0.5),"real dated city journal and partial calendar credit survive exact map restore")
		next.close_site_clearance()
	loader.free();s.close_site_clearance()
	DirAccess.remove_absolute(path)
	if FileAccess.file_exists(path+".prev"):DirAccess.remove_absolute(path+".prev")
func run()->void:
	var fresh:=Scene.instantiate();fresh.set_virtual_world_requested()
	var prepared:Dictionary=fresh._prepare_initial_world(20270101,false)
	ck(prepared.get("world") is V and prepared.world.side_length_m==C.PLAY_SIDE_M and prepared.world.virtual_contract()==C.PLAY_CONTRACT,"actual fresh game entry selects 500km V3, not archived size")
	if not prepared.get("world") is V:fresh.free();quit(1);return
	var w=prepared.world;fresh.free()
	ck(w.atlas_hash()==V.atlas_identity(w.world_seed,C.PLAY_SIDE_M) and w.atlas_hash()!=V.atlas_identity(w.world_seed,C.SIDE_M) and w.atlas_hash()!=V.atlas_identity(w.world_seed,C.LEGACY_SIDE_M),"unique descriptor rejects all size aliases")
	var region_biomes:Dictionary={}
	for z in range(C.PLAY_REGION_COUNT):
		for x in range(C.PLAY_REGION_COUNT):
			var mx:float=(x+.5)*C.REGION_M;var mz:float=(z+.5)*C.REGION_M
			var tuple:=C.from_meters(mx,mz,C.PLAY_SIDE_M)
			ck(tuple.region_id==z*50+x and C.to_meters(tuple,C.PLAY_SIDE_M)==[mx,mz],"exact region address")
			var row:Dictionary=w.terrain.sample(mx,mz)
			ck(row.water!="outside world" and is_finite(float(row.height)),"each actual region has deterministic terrain")
			region_biomes[row.biome]=true
	ck(region_biomes.size()>=6,"actual terrain diversity")
	ck(w.region_summary(2499,172).region_id==2499 and w.region_summary(2500,172).is_empty(),"no invented regions beyond 2500")
	var last:Array=w.from_global_meters(499999.99,499999.99)
	ck(w.valid_location(last[0],last[1]),"last centimetre remains valid")
	var outside:Array=w.from_global_meters(500000.01,499999.0)
	ck(not w.valid_location(outside[0],outside[1]) and w.sample(outside[0],outside[1],0).water=="outside world","no wrapped or green fake terrain outside map")
	w.set_anchor(last[0],last[1])
	var edge:Dictionary=w.prepare_chunk_data(Vector2i.ZERO,180,true,true)
	ck(edge.get("partial_edge",false) and edge.ground_vertices.size()==25 and edge.ground_indices.size()==96,"final 32m fine tile has correct clipped triangles")
	for v in edge.ground_vertices:ck(v.x<=32 and v.z<=32,"fine edge never projects exterior land")
	var horizon:=H.new();root.add_child(horizon);horizon.configure(w,40)
	horizon.update_window(499999.99,499999.99,w.origin_chunk)
	ck(horizon.requested.size()==36 and horizon.render_window_km==12 and horizon.metrics().coarse_bounds_m==[488000,488000,500000,500000],"12km window is exact at actual map edge")
	horizon.set_sky_color(Color("#7893af"))
	ck(horizon.material.get_shader_parameter("sky_color")==Color("#7893af") and horizon.material.get_shader_parameter("coarse_max")==Vector2(500000-w.origin_chunk.x*128,500000-w.origin_chunk.y*128),"actual shader sky/bounds uniforms match physical edge")
	var deadline:=Time.get_ticks_msec()+30000
	while horizon.resident.size()<36 and Time.get_ticks_msec()<deadline:await process_frame
	ck(horizon.resident.size()==36 and horizon.metrics().coarse_triangles==18432 and horizon.pending.is_empty(),"actual bounded 36 coarse mesh publications")
	horizon.queue_free();await process_frame
	# Compare optimized render-only sampling against the exact public path
	# for V3 and historical V1/V2. Water heights and land snow color stay exact.
	for side in [C.PLAY_SIDE_M,C.SIDE_M,C.LEGACY_SIDE_M]:
		var test:=V.new();test.configure_virtual(20261227,side)
		for z in range(11):
			var gz:float=(z+.5)*side/11.0
			var geo_row:=test.from_global_meters(0,gz)
			var canonical:=test.global_meters(geo_row[0],geo_row[1])
			var scan:=test.terrain.channel_row(canonical[1])
			for x in range(13):
				var gx:float=(x+.5)*side/13.0
				var ll:=test.from_global_meters(gx,gz);var xy:=test.global_meters(ll[0],ll[1])
				ck(test.terrain.sample(xy[0],xy[1])==test.terrain.sample(xy[0],xy[1],scan),"optimized row equals point equation")
				var original:=test.sample(ll[0],ll[1],180)
				var render:=test.coarse_render_sample(gx,gz,180,scan)
				var h:float=original.height if original.water=="none" else maxf(float(original.height),float(original.water_height))
				var color:Color=original.surface_color if original.water=="none" else Color("#477e9b")
				ck(render.height==h and render.color==color,"coarse display matches authoritative height/tint")
	var ledger:=R.new();ledger.configure(42,C.PLAY_REGION_COUNT)
	ck(ledger.metrics().addressable_regions==2500 and ledger.snapshot().regions.is_empty(),"unvisited regions use no records")
	ck(ledger.register_region(Vector2i(49,49),3) and not ledger.register_region(Vector2i(50,0)),"new region bounds")
	ck(ledger.region_population(Vector2i(49,49))==int(ledger.region_snapshot(Vector2i(49,49)).population) and ledger.region_population(Vector2i(50,0))==-1,"Scalar population agrees with actual ledger, refuses exterior region")
	var old_sum:=0;var scalar_sum:=0
	var began:=Time.get_ticks_usec()
	for i in 10000:old_sum+=int(ledger.region_snapshot(Vector2i(49,49)).population)
	var old_usec:=Time.get_ticks_usec()-began;began=Time.get_ticks_usec()
	for i in 10000:scalar_sum+=ledger.region_population(Vector2i(49,49))
	var scalar_usec:=Time.get_ticks_usec()-began
	ck(old_sum==scalar_sum and scalar_sum==30000,"Population hot-path preserves every actual returned value")
	print("REGIONAL_POPULATION_READ_QA snapshots_usec=",old_usec," scalar_usec=",scalar_usec," loops=10000")
	var saved:=ledger.snapshot();var restored:=R.new()
	ck(saved.schema==R.PLAY_SCHEMA and saved.region_count==50 and restored.restore(saved) and restored.snapshot()==saved,"exact V3 sparse ledger roundtrip")
	var forged:=saved.duplicate(true);forged.region_count=150
	ck(not restored.restore(forged),"forged size cannot alias V2 save")
	var live:=V.new();live.configure_virtual(20270101,C.PLAY_SIDE_M,7,15,"mild");roundtrip(live)
	var old:=V.new();old.configure_virtual(20270102,C.SIDE_M,7,15,"temperate");roundtrip(old)
	print("VIRTUAL_500_WORLD_QA checks=",checks," failures=",failures," regions=2500 biomes=",region_biomes.size()," bounded_triangles=18432")
	quit(1 if failures else 0)
