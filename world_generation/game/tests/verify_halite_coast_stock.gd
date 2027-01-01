extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Coast=preload("res://game/scripts/halite_coast_stock.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")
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
	# Stratified actual warm sea/land transitions. Narrow the continuous
	# shoreline crossing before checking deterministic 32m source cells.
	for axis in [0,1]:
		for fixed in range(20000,1480000,20000):
			if axis==0 and fixed<750000:continue
			var last:=0
			var first:Array=w.from_global_meters(0 if axis==0 else fixed,fixed if axis==0 else 0)
			var was_ocean:bool=w.sample_base(first[0],first[1],180).water=="ocean"
			for moving in range(10000,1500000,10000):
				var p:Array=w.from_global_meters(moving if axis==0 else fixed,fixed if axis==0 else moving)
				var ocean:bool=w.sample_base(p[0],p[1],180).water=="ocean"
				if ocean!=was_ocean:
					var lo:=float(last);var hi:=float(moving)
					for i in 16:
						var mid:float=(lo+hi)*.5
						var q:Array=w.from_global_meters(mid if axis==0 else fixed,fixed if axis==0 else mid)
						if (w.sample_base(q[0],q[1],180).water=="ocean")==was_ocean:lo=mid
						else:hi=mid
					for across in range(-5,6):
						for along in range(-2,3):
							var target:float=(lo+hi)*.5+32.0*across
							var side:float=float(fixed)+32.0*along
							var q:Array=w.from_global_meters(target if axis==0 else side,side if axis==0 else target)
							if not w.valid_location(q[0],q[1]):continue
							var ix:=Loose.source_indices(w,q[0],q[1])
							if seen.has(ix):continue
							seen[ix]=true
							var center:=Loose.source_point(w,ix[0],ix[1])
							if center.is_empty() or not w.valid_location(center[0],center[1]):continue
							var d:=Coast.candidate(w,ix[0],ix[1],center[0],center[1],w.sample_base(center[0],center[1],180))
							if d.is_empty() or Loose.geographic_source(w,ix[0],ix[1])!=d:continue
							result.append(d)
							if result.size()>=24:return result
				was_ocean=ocean;last=moving
	return result

func _advance(e,s,day:int)->bool:
	var guard:=0
	while int(e.tick)/Ecology.DAY_TICKS<day and guard<10000:e.advance_days(day,64);guard+=1
	guard=0
	while not s.synchronized(day) and guard<10000:
		var r:Dictionary=s.advance(day,64)
		if not r.ok:return false
		guard+=1
	return s.synchronized(day)

func run()->void:
	var w:=World.new()
	if not ck(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION),"Actual V2 seed"):quit(1);return
	var sites:=_probe(w)
	var site:Dictionary={}
	for d in sites:
		if Coast.accessible(w,d.lat,d.lon,0) and Coast.accessible(w,d.lat,d.lon,1) and Coast.accessible(w,d.lat,d.lon,2) and Coast.accessible(w,d.lat,d.lon,3):site=d;break
	if not ck(not site.is_empty(),"Real qualifying dry warm marine margin"):quit(1);return
	var ix:=Loose.source_indices(w,site.lat,site.lon);var p:=Loose.source_point(w,ix[0],ix[1])
	var base:Dictionary=w.sample_base(p[0],p[1],180)
	ck(site==Coast.candidate(w,ix[0],ix[1],p[0],p[1],base) and site.capacity>=6 and site.capacity<=10 and site.rate==0 and site.interval==0,"Exact nonrenewable salt crust")
	var replay:=World.new();replay.configure_virtual(w.world_seed,1500000,7,Binding.LATEST_REVISION)
	ck(_probe(replay)==sites,"Seed determinism")
	var other:=World.new();other.configure_virtual(20261229,1500000,7,Binding.LATEST_REVISION)
	var other_sites:=_probe(other)
	ck(not other_sites.is_empty() and other_sites!=sites,"Distinct seeded marine sources")
	var fake:=base.duplicate(true);fake.water="ocean"
	ck(Coast.candidate(w,ix[0],ix[1],p[0],p[1],fake).is_empty(),"Cannot collect ocean as halite")
	fake=base.duplicate(true);fake.freshwater_distance_m=5
	ck(Coast.candidate(w,ix[0],ix[1],p[0],p[1],fake).is_empty(),"Freshwater margin excluded")
	fake=base.duplicate(true);fake.moisture=1.0
	ck(Coast.candidate(w,ix[0],ix[1],p[0],p[1],fake).is_empty(),"Damp non-evaporative terrain excluded")
	var legacy:=World.new();legacy.configure_virtual(w.world_seed,Coordinates.LEGACY_SIDE_M)
	ck(Coast.candidate(legacy,ix[0],ix[1],p[0],p[1],base).is_empty(),"V1 source policy untouched")
	var e:=Ecology.new();var s:=Session.new()
	if not ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e) and s.synchronized(0),"Actual game owner"):quit(1);return
	var supply:=Supply.new(s.catalog);var context:Dictionary={"city_v2":true,"camp":true,"flora_revision":Binding.LATEST_REVISION}
	ck(supply.source_routes(Coast.RESOURCE,Binding.LATEST_REVISION,true).size()==1 and supply.source_routes(Coast.RESOURCE,0,false,false).is_empty(),"Distinct V2 Nearby resource route")
	ck(supply.describe(Coast.RESOURCE,s.construction,s.production,context).source_chain_witness and s.production.available(Coast.RESOURCE)==0 and s.loose.sites.is_empty(),"Read-only source evidence, no grant")
	ck(s.discover_nearby(site.lat,site.lon).any(func(row):return row.id==site.id and row.resource_id==Coast.RESOURCE),"Actual Nearby source listing")
	var far:Array=w.geodesic(site.lat,site.lon,400,0)
	ck(not s.loose.quote(site.id,far[0],far[1],"Stone Age",true).ready,"Remote collection denied")
	s.loose.set_wild_seed_occupation_guard(func(_lat:float,_lon:float,_r:float)->String:return "covered")
	ck(not s.loose.quote(site.id,site.lat,site.lon,"Stone Age",true).ready,"Built-over crust denied")
	s.loose.set_wild_seed_occupation_guard()
	for day in range(4):
		if day>0 and not ck(_advance(e,s,day),"Actual day boundary"):quit(1);return
		var remaining:=int(site.capacity) if not s.loose.sites.has(site.id) else int(s.loose.sites[site.id].remaining)
		var transfer:=s.gather_loose(site.id,site.lat,site.lon,day)
		ck((transfer.ok and transfer.units==mini(3,remaining)) if remaining>0 else not transfer.ok,"Actual finite salt transfer")
		ck(not s.gather_loose(site.id,site.lat,site.lon,day).ok,"Daily cap or exhaustion")
		ck(s.production.audit().valid,"Exact authoritative conservation")
	ck(s.loose.sites[site.id].remaining==0 and s.loose.sites[site.id].regenerated==0 and s.production.available(Coast.RESOURCE)==site.capacity,"Exhausted stock never regenerates")
	ck(supply.recipe_source_chain("preserve_cabbage",s.construction,context).input_chain_witness,"Preserving recipe gains full witness with spring and salt")
	var saved:=s.snapshot(e)
	var region:=Regions.new();region.configure(w.world_seed);region.advance_to(3)
	var coords:Array=w.global_meters(site.lat,site.lon)
	saved.view={"lat":site.lat,"lon":site.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(coords[0],coords[1],w.side_length_m),"virtual_region_state":region.snapshot()}
	var forged:=saved.duplicate(true);forged.loose.sites[site.id].regenerated=1
	ck(s.load_snapshot(forged).is_empty(),"Reject fabricated regeneration")
	var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not restored.is_empty() and s.production.available(Coast.RESOURCE)==site.capacity and s.loose.sites[site.id].remaining==0 and not s.gather_loose(site.id,site.lat,site.lon,3).ok,"Save preserves true finite exhaustion")
	print("HALITE_COAST_QA checks=",checks," failures=",failures," first_seed_sites=",sites.size()," other_seed_sites=",other_sites.size()," collected=",s.production.available(Coast.RESOURCE)," capacity=",site.capacity," site=",site.id)
	s.close_site_clearance();quit(1 if failures else 0)
