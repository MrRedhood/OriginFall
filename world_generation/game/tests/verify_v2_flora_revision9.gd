extends SceneTree
const W=preload("res://game/scripts/virtual_world.gd")
const World=preload("res://planet_world.gd")
const Habitat=preload("res://habitats.gd")
const Bind=preload("res://game/scripts/gather_binding_catalog.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const STOCK={"PLT-000023":["guava","edible",36],"PLT-000048":["watercress","edible",12],"PLT-000050":["purslane","edible",12],"PLT-000051":["lambsquarters","edible",12],"PLT-000166":["cork_oak_acorn","edible",36],"PLT-000170":["sandalwood_heartwood","wood",240],"PLT-000194":["coast_redwood_log","wood",240],"PLT-000197":["alder_log","wood",240],"PLT-000198":["aspen_log","wood",240],"PLT-000202":["neem_tree_log","wood",240]}
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",label)
	return ok
func _initialize()->void:call_deferred("run")

func _window(w,p:Array)->Dictionary:
	var view=w.render_snapshot();view.set_anchor(p[0],p[1]);var out:Dictionary={}
	for z in range(-1,2):
		for x in range(-1,2):
			for row in view.natural_instances(Vector2i(x,z),180):out[row.id]=row
	return out

func _discover(w)->Dictionary:
	var found:Dictionary={};var attempts:Dictionary={}
	# Deterministic coarse QA sampling only; runtime generation remains the
	# existing sparse selected 16m cells. Lake/river margins are sampled
	# specifically because 12m bank habitats are narrower than coarse grid.
	for z in 150:
		for x in 150:
			var p:Array=w.from_global_meters(5000.0+x*9950.0,5000.0+z*9950.0)
			var site:Dictionary=w.sample(p[0],p[1],180)
			var allowed:Array=w.habitat.expansion_flora_eligible(site,p[0])
			var need:=false
			for n in allowed:
				if not found.has("PLT-%06d"%n):need=true
			if not need:continue
			for n in allowed:attempts[n]=int(attempts.get(n,0))+1
			for row in _window(w,p).values():
				if row.get("supplemental_revision")==9 and not found.has(row.asset):found[row.asset]=row
			if found.size()==STOCK.size():return found
	# Actual seeded meander geometry: sample nominal river banks by world
	# terrain's exact channel equations and small dry/wet offsets.
	for z in range(20000,1480000,10000):
		if found.has("PLT-000048") and found.has("PLT-000197"):break
		for i in 5:
			var cx:float=(i+.5)*w.side_length_m/5
			var phase:float=w.terrain.phase
			var bank:float=cx+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			var width:float=30.0+22.0*(.5+.5*sin(z*.000032+i+phase))
			for sign in [-1,1]:
				var p:Array=w.from_global_meters(bank+sign*(width+6.0),float(z))
				var site:Dictionary=w.sample(p[0],p[1],180)
				var allowed:Array=w.habitat.expansion_flora_eligible(site,p[0])
				if not (48 in allowed or 197 in allowed):continue
				for row in _window(w,p).values():
					if row.get("supplemental_revision")==9 and not found.has(row.asset):found[row.asset]=row
	print("REV9_DISCOVER ",found.keys()," sample attempts ",attempts)
	return found

func run()->void:
	ck(World.flora_contract(8)=="ce72f7d0e3809b5cb37f863c02c3c3bc8d54b28c8203b6761bc9fde0df3b6f1e","Exact old published flora8 contract")
	var b8:=Bind.for_revision(8);var b9:=Bind.for_revision(9)
	ck(b8.digest=="de4a70c9699149fd8fab6e76aa5b12e7980c8c676359f897afe5299d55603a34" and b9.digest=="db9fc46a031ad6fad50e7c80ec5ea716cae594550e5c4924151d65c4eff0c67c","Exact old and new gather digest")
	var old_exact:=true
	for id in b8.profiles:
		if b9.profiles.get(id)!=b8.profiles[id]:old_exact=false
	ck(old_exact and b9.profiles.size()==b8.profiles.size()+5,"No historical resource binding changed")
	ck(not World.new().new_world(1,9) and not W.new().configure_virtual(1,Coordinates.LEGACY_SIDE_M,0,9),"Revision9 is V2-only")
	var prior:=W.new();var newer:=W.new()
	if not ck(prior.configure_virtual(20261230,Coordinates.SIDE_M,0,8) and newer.configure_virtual(20261230,Coordinates.SIDE_M,0,9),"Actual paired same-seed V2 worlds"):quit(1);return
	ck(prior.atlas_hash()==newer.atlas_hash() and prior.environment_hash()==newer.environment_hash(),"Exact unchanged terrain identity")
	var found:=_discover(newer)
	if not ck(found.size()==STOCK.size(),"All 10 authored species discovered from actual V2 terrain"):quit(1);return
	var old_count:=0;var additions:=0;var old_source:Dictionary={};var old_lane:=""
	for asset in found:
		var item:Dictionary=found[asset];var p:Array=[item.lat,item.lon]
		var a:=_window(prior,p);var b:=_window(newer,p)
		for id in a:
			ck(b.has(id) and b[id]==a[id],"Exact old source unchanged "+id)
			old_count+=1
			if old_source.is_empty() and b8.profiles.has(a[id].asset):
				for lane in ["edible","wood"]:
					if b8.profiles[a[id].asset].lanes.has(lane):
						old_source=a[id];old_lane=lane;break
		for id in b:
			if a.has(id):continue
			var row:Dictionary=b[id];var ix:=str(id).split(":");var sample:=newer.sample(row.lat,row.lon,180)
			ck(row.get("supplemental_revision")==9 and STOCK.has(row.asset) and int(str(row.asset).substr(4)) in Habitat.new().expansion_flora_eligible(sample,row.lat),"Exact new habitat-qualified flora")
			ck(prior.natural_plant_number(int(ix[2]),int(ix[3]),sample,row.lat)==0,"New flora fills only prior empty cell")
			additions+=1
		ck(b.has(item.id) and b[item.id].asset==asset,"Exact stable source across camera rebase")
		var wrong:=newer.sample(item.lat,item.lon,180);wrong.water="river"
		ck(int(asset.substr(4)) not in Habitat.new().expansion_flora_eligible(wrong,item.lat),"Submerged source rejected")
		print("REV9_ACTUAL_SOURCE ",asset," ",item.id)
	ck(old_count>0 and additions>=10,"Actual old sources and new extra rows compared")
	var s:=Session.new();var e:=Ecology.new();var plants:=Plants.new(newer.world_seed)
	if not ck(s.configure(newer) and e.initialize(newer,plants,null,false) and s.ensure_gathering(e) and s.synchronized(0),"Actual independent revision9 owners"):quit(1);return
	ck(s.production.inventory_snapshot().is_empty() and s.gathering.binding_digest==b9.digest,"No stock before collection")
	for asset in STOCK:
		var row:Dictionary=found[asset];var cfg:Array=STOCK[asset]
		ck(s.gathering.bindings[asset].lanes=={cfg[1]:cfg[0]},"Exact resource lane")
		var distant:Array=newer.geodesic(row.lat,row.lon,500,0)
		ck(not s.gather_plant(e,row,cfg[1],distant[0],distant[1]).ok,"Remote collection refused")
		var granted:=0
		while granted<int(cfg[2]):
			var receipt:=s.gather_plant(e,row,cfg[1],row.lat,row.lon)
			if not ck(receipt.ok and receipt.resource_id==cfg[0] and int(receipt.units)>0,"Actual finite resource collection "+asset):quit(1);return
			granted+=int(receipt.units)
		ck(granted==int(cfg[2]) and s.production.available(cfg[0])==granted and not s.gather_plant(e,row,cfg[1],row.lat,row.lon).ok,"Exact capacity and depletion")
		if cfg[1]=="edible":ck(not s.gather_plant(e,row,"wood",row.lat,row.lon).ok,"No unmapped timber from food-only source")
		else:ck(plants.view(row.id).stage=="felled","Actual wood harvest fells source")
	ck(s.production.audit().valid,"Exact conserved actual receipts")
	# Actual day progression; raw edible biomass can recover only by its
	# established capped growth profile, never creating player stock.
	var guard:=0
	while int(e.tick)/Ecology.DAY_TICKS<1 and guard<10000:e.advance_days(1,64);guard+=1
	guard=0
	while not s.synchronized(1) and guard<10000:
		var advanced:Dictionary=s.advance(1,64)
		if not advanced.ok:break
		guard+=1
	ck(s.synchronized(1),"Actual budgeted next-day growth")
	for asset in STOCK:
		var row:Dictionary=found[asset];var cfg:Array=STOCK[asset];var state:Dictionary=plants.view(row.id)
		if cfg[1]=="edible":ck(int(state.edible)<=plants.profiles[asset].edible_regen_units and s.production.available(cfg[0])==cfg[2],"Actual bounded mature biomass recovery, no automatic stock")
		else:ck(state.stage=="felled" and state.wood==0 and s.production.available(cfg[0])==cfg[2],"No instant mature wood regrowth")
	var anchor:Dictionary=found["PLT-000050"]
	var region:=Regions.new();region.configure(newer.world_seed);ck(region.advance_to(1),"Actual matching regional calendar")
	var gp:Array=newer.global_meters(anchor.lat,anchor.lon)
	var view={"lat":anchor.lat,"lon":anchor.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(gp[0],gp[1],newer.side_length_m),"virtual_region_state":region.snapshot()}
	var snap:=s.snapshot(e);snap["view"]=view
	ck(snap.flora_revision==9 and snap.flora_contract==World.flora_contract(9),"Exact persisted flora revision9")
	var corrupted:=snap.duplicate(true);corrupted.flora_revision=8;corrupted.flora_contract=World.flora_contract(8)
	ck(s.load_snapshot(corrupted).is_empty(),"Cannot silently reinterpret rev9 as rev8")
	var old_session:=Session.new();var old_ecology:=Ecology.new()
	ck(old_session.configure(prior) and old_ecology.initialize(prior,Plants.new(prior.world_seed),null,false) and old_session.ensure_gathering(old_ecology) and old_session.load_snapshot(snap).is_empty(),"Historical revision8 rejects revision9 state")
	if ck(not old_source.is_empty(),"Existing prior source available for compatibility test"):
		var old_receipt:=old_session.gather_plant(old_ecology,old_source,old_lane,old_source.lat,old_source.lon)
		ck(old_receipt.ok,"Actual prior V2 flora8 positive ownership")
		var old_view:=view.duplicate(true);var old_regions:=Regions.new();old_regions.configure(prior.world_seed);old_view.virtual_region_state=old_regions.snapshot()
		var old_snap:=old_session.snapshot(old_ecology);old_snap["view"]=old_view
		# Godot JSON loads integers as float variants; compare canonical
		# serialized JSON-normalized state rather than incidental number tags.
		var old_hash:=JSON.stringify(JSON.parse_string(JSON.stringify(old_snap,"",true,true)),"",true,true).sha256_text()
		ck(s.load_snapshot(old_snap).is_empty(),"Revision9 cannot reinterpret existing progressed revision8 save")
		var old_loaded:=old_session.load_snapshot(JSON.parse_string(JSON.stringify(old_snap,"",true,true)))
		ck(not old_loaded.is_empty() and old_session.production.available(old_receipt.resource_id)==old_receipt.units,"Actual original V2 ownership survives version update")
		if not old_loaded.is_empty():
			var again:=old_session.snapshot(old_loaded.ecology);again["view"]=old_view
			var restored_hash:=JSON.stringify(JSON.parse_string(JSON.stringify(again,"",true,true)),"",true,true).sha256_text()
			ck(restored_hash==old_hash,"Prior revision8 canonical state hash exact after reload")
			print("REV8_CANONICAL_STATE_HASH ",old_hash)
	var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(snap,"",true,true)))
	ck(not restored.is_empty() and s.production.audit().valid and restored.ecology.plants.snapshot()==plants.snapshot(),"Exact new flora biology and receipt restore")
	print("V2_FLORA9_QA checks=",checks," failures=",failures," old_rows=",old_count," new_rows=",additions," species=",found.size())
	quit(1 if failures else 0)
