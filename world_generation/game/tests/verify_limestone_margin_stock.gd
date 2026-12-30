extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Margin=preload("res://game/scripts/limestone_margin_stock.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const SeedSites=preload("res://game/scripts/wild_seed_sites.gd")
const Granite=preload("res://game/scripts/granite_margin_stock.gd")
const Volcanic=preload("res://game/scripts/volcanic_margin_stock.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",label)
	return ok
func _initialize()->void:call_deferred("run")

func _probe(w)->Array:
	var result:Array=[]
	var seen:Dictionary={}
	for i in 5:
		for z in range(120000,1400000,60000):
			var center:float=(float(i)+.5)*float(w.side_length_m)/5.0
			var bank:float=center+sin(float(z)*.000047+w.terrain.phase+i)*14500.0+sin(float(z)*.00011+w.terrain.phase*.7+i*2.0)*2500.0
			for dz in [-64,0,64]:
				for dx in range(-160,161,16):
					var p:Array=w.from_global_meters(bank+dx,float(z+dz))
					var ij:=Loose.source_indices(w,p[0],p[1]);var k:=str(ij)
					if seen.has(k):continue
					seen[k]=true
					var source:=Loose.geographic_source(w,ij[0],ij[1])
					if source.get("resource_id")==Margin.RESOURCE and source.evidence.contains(Margin.POLICY):result.append(source)
	return result

func run()->void:
	var w:=World.new()
	if not ck(w.configure_virtual(20261230),"Actual V2 seed"):quit(1);return
	var candidates:=_probe(w)
	ck(not candidates.is_empty(),"Authentic deterministic sedimentary fragments on seed")
	var site:Dictionary={}
	for row in candidates:
		if int(row.capacity)>6 and SeedSites.accessible(w,row.lat,row.lon,0) and SeedSites.accessible(w,row.lat,row.lon,1) and SeedSites.accessible(w,row.lat,row.lon,2):site=row;break
	if not ck(not site.is_empty(),"Actual accessible source over three collection days"):quit(1);return
	var ij:=Loose.source_indices(w,site.lat,site.lon)
	var point:Array=Loose.source_point(w,ij[0],ij[1])
	var base:Dictionary=w.sample(point[0],point[1],180)
	ck(base.water=="none" and base.biome==11 and float(base.freshwater_distance_m)>48.0 and float(base.freshwater_distance_m)<=Margin.REACH_M,"Actual dry unoccupied freshwater-margin cell")
	ck(site==Margin.candidate(w,ij[0],ij[1],point[0],point[1],base) and Volcanic.candidate(w,ij[0],ij[1],point[0],point[1],base).is_empty() and Granite.candidate(w,ij[0],ij[1],point[0],point[1],base).is_empty(),"Exact candidate, no previous geothermal/foothill source")
	var replay:=World.new();replay.configure_virtual(w.world_seed)
	var replay_ids:=_probe(replay)
	ck(replay_ids==candidates and Loose.geographic_source(replay,ij[0],ij[1])==site,"Exact deterministic replay across sampled river margins")
	var other:=World.new();other.configure_virtual(20261229)
	var other_ids:=_probe(other)
	ck(not other_ids.is_empty() and other_ids!=candidates,"Other seed yields distinct actual sources")
	var fake:=base.duplicate(true);fake.water="river"
	ck(Margin.candidate(w,ij[0],ij[1],point[0],point[1],fake).is_empty(),"No submerged limestone")
	fake=base.duplicate(true);fake.freshwater_distance_m=32.0
	ck(Margin.candidate(w,ij[0],ij[1],point[0],point[1],fake).is_empty(),"No overlap with old riverbank materials")
	var legacy:=World.new();legacy.configure_virtual(w.world_seed,Coordinates.LEGACY_SIDE_M)
	ck(Margin.candidate(legacy,ij[0],ij[1],point[0],point[1],base).is_empty(),"V1 unchanged")
	var s:=Session.new();var e:=Ecology.new()
	if not ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e) and s.synchronized(0),"Actual independent owner"):quit(1);return
	ck(s.catalog.has_resource("limestone") and s.production.available("limestone")==0 and s.loose.sites.is_empty(),"Discovery grants no stock")
	var supply:=Supply.new(s.catalog)
	ck(supply.source_routes("limestone",9,true).size()==1 and str(supply.source_routes("limestone",9,true)[0].detail).contains("V2 finite") and str(supply.source_routes("limestone",0,false)[0].detail).contains("legacy karst") and supply.source_routes("limestone",0,false,false).is_empty(),"Truthful distinct source routes")
	var far:Array=w.geodesic(site.lat,site.lon,400,0)
	ck(not s.loose.quote(site.id,far[0],far[1],"Stone Age",true).ready,"Remote collection denied")
	s.loose.set_wild_seed_occupation_guard(func(_lat:float,_lon:float,_r:float)->String:return "occupied fixture")
	ck(not s.loose.quote(site.id,site.lat,site.lon,"Stone Age",true).ready,"Occupied land guard")
	s.loose.set_wild_seed_occupation_guard()
	ck(s.loose.discover(site.lat,site.lon,"Stone Age",true).any(func(row):return row.id==site.id and row.resource_id=="limestone"),"Actual Nearby discovery")
	var q:Dictionary=s.loose.quote(site.id,site.lat,site.lon,"Stone Age",true)
	ck(q.ready and q.available==3,"Exact daily quote")
	var gathered:Dictionary=s.gather_loose(site.id,site.lat,site.lon,0)
	if not ck(gathered.ok and gathered.resource_id=="limestone" and gathered.units==3,"Real authorized collection"):quit(1);return
	ck(s.production.available("limestone")==gathered.units and s.loose.sites[site.id].remaining==site.capacity-gathered.units and s.production.audit().valid,"Ledger conserved")
	ck(not s.gather_loose(site.id,site.lat,site.lon,0).ok,"No repeat same-day credit")
	var saved:=s.snapshot(e)
	var region:=Regions.new();region.configure(w.world_seed)
	var global_point:Array=w.global_meters(site.lat,site.lon)
	saved["view"]={"lat":site.lat,"lon":site.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(global_point[0],global_point[1],w.side_length_m),"virtual_region_state":region.snapshot()}
	var corrupted:=saved.duplicate(true);corrupted.loose.sites[site.id].definition.evidence="fake"
	ck(s.load_snapshot(corrupted).is_empty(),"Forged provenance rejected")
	corrupted=saved.duplicate(true);corrupted.loose.sites[site.id].remaining+=1
	ck(s.load_snapshot(corrupted).is_empty(),"Forged stock rejected")
	var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not restored.is_empty() and s.production.available("limestone")==gathered.units and s.loose.sites[site.id].remaining==site.capacity-gathered.units and not s.gather_loose(site.id,site.lat,site.lon,0).ok,"Save/load preserves daily and remaining stock")
	if not restored.is_empty():
		e=restored.ecology
		for d in [1,2]:
			var guard:=0
			while int(e.tick)/Ecology.DAY_TICKS<d and guard<10000:e.advance_days(d,64);guard+=1
			guard=0
			while not s.synchronized(d) and guard<10000:
				var r:Dictionary=s.advance(d,64)
				if not r.ok:break
				guard+=1
			ck(s.synchronized(d),"Actual next-day calendar")
			var before:int=s.loose.sites[site.id].remaining
			var result:Dictionary=s.gather_loose(site.id,site.lat,site.lon,d)
			ck(result.ok and int(result.units)==mini(3,before) and not s.gather_loose(site.id,site.lat,site.lon,d).ok and s.production.audit().valid,"Finite later-day credit")
		ck(s.loose.sites[site.id].remaining==0 and s.loose.sites[site.id].regenerated==0 and s.production.available("limestone")==site.capacity,"Depleted site never regenerated")
	print("LIMESTONE_MARGIN_QA checks=",checks," failures=",failures," candidates=",candidates.size()," second_seed_candidates=",other_ids.size()," site=",site.id," capacity=",site.capacity," collected=",s.production.available("limestone"))
	quit(1 if failures else 0)
