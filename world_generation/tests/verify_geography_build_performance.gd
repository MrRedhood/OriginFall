extends SceneTree
## Exact reproducibility fixture: actual reference and two generated worlds;
## time the deterministic feature/environment phases, not rendering or FPS.
const World=preload("res://planet_world.gd")
const Generator=preload("res://seeded_atlas.gd")
const SEEDS=[20261227,1234567,-90210]
var failures:=0
func ck(ok:bool,label:String)->void:
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func digest(bytes:PackedByteArray)->String:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes);return h.finish().hex_encode()
func canonical(value:Variant)->String:
	return JSON.stringify(value,"",true,true).sha256_text()
func snapshot(w)->Dictionary:
	var f=w.features;var e=w.environment
	var samples:Array=[]
	# Pole, dateline, representative geography and varied seasonal dates.
	for j in range(0,101):
		var x:int=(j*379)%World.WIDTH;var y:int=(j*137)%World.HEIGHT
		var center:Array=w.center(Vector2i(x,y))
		samples.append(w.sample(center[0],center[1],j*23))
	return {"atlas":w.atlas_hash(),"environment":w.environment_hash(),
		"features":canonical([f.oceans,f.seasons,f.mountains,f.rivers,f.lakes,f.forests,f.deposits,f.caves,f.rocks]),
		"forest_cells":digest(f.forest_ids.to_byte_array()),"river_cells":digest(f.route_cells),"river_width":digest(f.river_width),
		"provinces":digest(e.provinces),"province_counts":canonical(e.counts),"landmass_cells":digest(e.landmass_cells.to_byte_array()),
		"landmasses":canonical(e.landmasses),"samples":canonical(samples),"map":digest(w.environment_map_image().get_data()),
		"counts":[f.oceans.size(),f.mountains.size(),f.rivers.size(),f.lakes.size(),f.forests.size(),f.deposits.size(),f.caves.size(),f.rocks.size()]}
func run()->void:
	var baseline_path:="res://tests/fixtures/geography_build_hashes.json"
	var fixture:Variant=JSON.parse_string(FileAccess.get_file_as_string(baseline_path))
	ck(fixture is Dictionary,"pinned core10 regression fixture exists")
	if not fixture is Dictionary:quit(1);return
	var expected:Dictionary=fixture
	var results:Dictionary={}
	for seed in SEEDS:
		var w=World.new()
		var start:=Time.get_ticks_usec()
		ck(w.load_atlas() if seed==World.SEED else w.new_world(seed),"actual world generation "+str(seed))
		if failures>0:quit(1);return
		var initial_ms:=(Time.get_ticks_usec()-start)/1000.0
		var state:=snapshot(w)
		ck(state.counts==[3,325,653,884,5683,7894,3452,5942],"exact feature quotas "+str(seed))
		var pinned:Dictionary=expected.get(str(seed),{})
		ck(pinned.size()==state.size(),"complete pinned hash fields "+str(seed))
		for key in state:
			if key=="counts":
				var exact:Array=[]
				for n in pinned.get("counts",[]):exact.append(int(n))
				ck(exact==state.counts,"pinned feature quotas "+str(seed))
			else:ck(pinned.get(key,"")==state[key],"exact "+str(key)+" hash "+str(seed))
		results[str(seed)]=state
		print("GEOGRAPHY_SEED ",seed," ms=",initial_ms," hashes=",JSON.stringify(state))
	# A generated seed that selects merged ocean basins retains every exact atlas byte.
	var merged:PackedByteArray=Generator.new().generate(20261230)
	ck(merged.size()==World.WIDTH*World.HEIGHT*World.RECORD and digest(merged)=="bf81d65f05a986d67603ac48661ea666d13bd465d5bab01d6a8f7ca53f841724","exact merged ocean seed atlas")
	print("GEOGRAPHY_BUILD_QA seeds=",SEEDS.size()," merged_atlas=1 failures=",failures)
	quit(1 if failures else 0)
