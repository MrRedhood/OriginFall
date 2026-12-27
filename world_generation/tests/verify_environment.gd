extends SceneTree
const World=preload("res://planet_world.gd")
var errors:=0
func ck(b:bool,m:String)->void:
	if not b:errors+=1;push_error(m)
func _initialize()->void:
	var start:=Time.get_ticks_msec()
	var w:=World.new()
	if not w.load_atlas():push_error("reference load failed");quit(1);return
	var e=w.environment
	print("REFERENCE atlas=",w.atlas_hash()," environments=",w.environment_hash()," load_ms=",Time.get_ticks_msec()-start)
	ck(w.atlas_hash()=="a495de1cb6a71aa1693f0d309c26b17a6f2e4472134b00a0d354c43fc5097a39","preserve reference atlas")
	ck(e.provinces.size()==500000 and e.profiles.size()==54,"bounded complete province layer")
	var total:=0;var seen:=0;var fiction:=0
	for id in e.profiles:
		var count:int=e.counts[id]
		total+=count
		if count>0:seen+=1
		if count>0 and e.profiles[id].fictional:fiction+=1
		print("PROFILE ",id," ",e.profiles[id].name," cells=",count)
	ck(total==500000,"exact province coverage")
	var land_area:int=0
	var islands:=0
	for lm in e.landmasses:
		land_area+=lm.area_km2
		if lm.kind=="island":islands+=1
	ck(land_area==7500000000000 and islands>0,"true connected landmass/island areas")
	print("LANDMASSES=",e.landmasses.size()," islands=",islands," area=",land_area)
	ck(seen==54 and fiction==13,"all requested profile families occur")
	# Annual climate / daylength reverses between hemispheres, and weather is reproducible.
	var a:=w.sample(.83,1.1,0);var b:=w.sample(.83,1.1,182)
	var c:=w.sample(-.83,1.1,0);var d:=w.sample(-.83,1.1,182)
	ck(a.climate.daylight_hours<b.climate.daylight_hours and c.climate.daylight_hours>d.climate.daylight_hours,"opposed hemispheric seasons")
	ck(a.season!=b.season and c.season!=d.season,"season names change")
	ck(a.height==b.height,"season changes presentation, not geography")
	ck(w.sample(.83,1.1,0)==a,"deterministic environmental query")
	# Preserve all numeric owner requirements.
	ck(w.features.mountains.size()==325 and w.features.rivers.size()==653 and w.features.lakes.size()==884 and w.features.forests.size()==5683 and w.features.deposits.size()==7894 and w.features.caves.size()==3452 and w.features.rocks.size()==5942,"counts preserved")
	var peak:Dictionary=w.features.mountains[0]
	ck(absf(w.sample(peak.lat,peak.lon).height-230000)<.01,"peak preserved")
	var counts:=[0,0,0,0]
	for i in range(0,w.atlas.size(),8):counts[w.atlas[i]]+=1
	ck(counts==[375000,25000,35000,65000],"ocean areas preserved")
	# Reference coastal boundary: learn distance across same actual coast and
	# check near-boundary shelf/depth without changing either ocean label.
	var found:=false
	for y in range(100,400):
		if found:break
		for x in range(World.WIDTH-1):
			var land:=w.field(Vector2i(x,y));var sea:=w.field(Vector2i(x+1,y))
			if land.ocean==0 and sea.ocean>0:
				var p:=w.center(Vector2i(x,y))
				var lon:float=(x+1)*TAU/World.WIDTH-PI
				var eps:=100.0/(World.RADIUS_M*cos(p[0]))
				var lhs:=w.sample(p[0],lon-eps,180);var rhs:=w.sample(p[0],lon+eps,180)
				ck(lhs.ocean==0 and rhs.ocean>0,"coastal ownership exact")
				ck(lhs.height>=0 and rhs.height<0 and rhs.height>=-3,"shallow coastal shelf")
				found=true;break
	ck(found,"coast test coverage")
	# Actual geometry and deterministic vegetation/terrain, independent of seasonal color.
	w.set_anchor(.3,.4)
	var m:=w.build_chunk(Vector2i.ZERO,0)
	var n:=w.build_chunk(Vector2i(1,0),182)
	ck(m.get_surface_count()==1 and n.get_surface_count()==1,"chunks built")
	var p0:=w.natural_instances(Vector2i.ZERO,0);var p1:=w.natural_instances(Vector2i.ZERO,190)
	var ids0:Dictionary={};var ids1:Dictionary={}
	for row in p0:ids0[row.id]=row.asset
	for row in p1:ids1[row.id]=row.asset
	ck(ids0==ids1,"season independent plant identities")
	var actual_vegetation:=false
	for i in range(0,w.environment.provinces.size()):
		if w.environment.provinces[i]!=44:continue
		var q:=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var s0:=w.sample(q[0],q[1],180)
		if w.habitat.flora_eligible(s0.vegetation_pool,s0,q[0]).is_empty():continue
		w.set_anchor(q[0],q[1])
		if not w.natural_instances(Vector2i.ZERO).is_empty():actual_vegetation=true;break
	ck(actual_vegetation,"actual fictional forest vegetation emitted")
	var cold:={"water":"none","temp":-20.0,"height":100.0,"moisture":.4,"climate":{"annual_temperature_c":-18.0}}
	ck(w.habitat.flora_eligible([65,211,35],cold,.8).is_empty(),"frost-sensitive flora rejected")
	var warm:={"water":"none","temp":24.0,"height":150.0,"moisture":.6,"climate":{"annual_temperature_c":23.0}}
	var warm_pool:Array=w.habitat.flora_eligible([20,21,35,291],warm,.1)
	ck(warm_pool.has(20) and not warm_pool.has(291),"tropical flora and fictional frost habitat")
	# A real ocean cell cannot be a land construction site.
	var ocean_position:Array=[]
	for i in range(0,w.atlas.size(),8):
		if w.atlas[i]>0:ocean_position=w.center(Vector2i((i/8)%World.WIDTH,(i/8)/World.WIDTH));break
	ck(w.assess_site(ocean_position[0],ocean_position[1],40).result=="prohibited","site assessment excludes water")
	# Legacy v1 geography descriptor still verifies and restores without the opt-in layer.
	var fp:=FileAccess.open("user://environment_legacy.json",FileAccess.WRITE)
	fp.store_string(JSON.stringify({"version":1,"seed":"20261227","reference":true,"atlas_sha256":w.atlas_hash()}));fp.close()
	var legacy:=World.new()
	ck(legacy.load_geography("user://environment_legacy.json") and legacy.environment_revision==0,"legacy descriptor restored")
	ck(not legacy.sample(.3,.4).has("landform_id"),"legacy appearance stays v1")
	var tchunk:=Time.get_ticks_msec()
	w.build_chunk(Vector2i.ZERO,180);w.build_water(Vector2i.ZERO,180);w.natural_instances(Vector2i.ZERO,180)
	print("ONE COMPLETE 128m CHUNK wall_ms=",Time.get_ticks_msec()-tchunk)
	# Descriptor carries environment version and checksum.
	var restored:=World.new()
	ck(w.save_geography("user://environment_reference.json",true)==OK and restored.load_geography("user://environment_reference.json"),"environment descriptor")
	ck(restored.environment_hash()==w.environment_hash(),"environment checksum")
	var original_hash:=w.environment_hash()
	var t:=Time.get_ticks_msec()
	ck(w.new_world(1234567),"new seed generation")
	print("NEW atlas=",w.atlas_hash()," environment=",w.environment_hash()," ms=",Time.get_ticks_msec()-t)
	ck(w.atlas_hash()=="03e7d9b15a179bc2af84779ca898196709a3cd635cb71c4784f36a60c4386716","v1 seeded atlas unchanged")
	ck(w.environment_hash()!=original_hash,"new environments")
	var hash_new:=w.environment_hash()
	ck(w.new_world(1234567) and w.environment_hash()==hash_new,"same seed environment replay")
	print("ENVIRONMENT FAILURES=",errors)
	quit(1 if errors else 0)
