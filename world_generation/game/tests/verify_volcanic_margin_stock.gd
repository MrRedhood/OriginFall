extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Margin=preload("res://game/scripts/volcanic_margin_stock.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",label)
	return ok
func _initialize()->void:call_deferred("run")

func _volcanic(w,x:float,z:float)->bool:
	var p:Array=w.from_global_meters(x,z);var b:Dictionary=w.sample_base(p[0],p[1],180)
	return b.water=="none" and int(b.biome)==10

func _source(w,x:float,z:float)->Dictionary:
	var p:Array=w.from_global_meters(x,z)
	var ij:=Loose.source_indices(w,p[0],p[1]);return Loose.geographic_source(w,ij[0],ij[1])

func _find(w)->Dictionary:
	# Coarse QA probe only, never gameplay. Locate a true terrain transition,
	# then search a small strip of actual fine source cells.
	var spacing:=15000.0
	for j in range(1,100):
		for i in range(1,100):
			var x:=i*spacing;var z:=j*spacing
			if not _volcanic(w,x,z):continue
			for direction in [Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)]:
				var a:=Vector2(x,z);var b:Vector2=a+Vector2(direction)*spacing
				if _volcanic(w,b.x,b.y):continue
				for step in 16:
					var mid:Vector2=(a+b)*.5
					if _volcanic(w,mid.x,mid.y):a=mid
					else:b=mid
				for dz in range(-5,6):
					for dx in range(-5,6):
						var offset:Vector2=b+Vector2(dx*32.0,dz*32.0)
						var source:=_source(w,offset.x,offset.y)
						if source.get("resource_id")==Margin.RESOURCE and int(source.capacity)>Loose.CALDERA_DAILY_LIMIT:return source
	return {}

func run()->void:
	var w:=World.new()
	if not ck(w.configure_virtual(20261230),"Actual V2 world"):quit(1);return
	var site:=_find(w)
	if not ck(not site.is_empty(),"Actual seeded volcanic margin site found"):quit(1);return
	var ij:=Loose.source_indices(w,site.lat,site.lon)
	var point:Array=Loose.source_point(w,ij[0],ij[1])
	var base:Dictionary=w.sample_base(point[0],point[1],180)
	ck(base.water=="none" and base.biome!=10,"Dry non-volcanic unassigned surface cell")
	ck(site==Margin.candidate(w,ij[0],ij[1],point[0],point[1],base) and site.evidence.contains(Margin.POLICY),"Exact policy witness and immutable source identity")
	var basalt_preserved:=false
	for dz in range(-2,3):
		for dx in range(-2,3):
			var pt:Array=w.geodesic(site.lat,site.lon,dx*32.0,dz*32.0)
			var ids:=Loose.source_indices(w,pt[0],pt[1])
			var prior:=Loose.geographic_source(w,ids[0],ids[1])
			if prior.get("resource_id")=="basalt":
				basalt_preserved=prior.capacity==10+floori(w.lattice(ids[0],ids[1],0,681)*13) and prior.evidence=="Actual eligible terrestrial landform; finite loose surface material only" and prior.interval==0 and prior.rate==0
				if basalt_preserved:break
		if basalt_preserved:break
	ck(basalt_preserved,"Actual adjacent legacy basalt source keeps exact identity/evidence/capacity")
	var replay:=World.new();replay.configure_virtual(w.world_seed)
	ck(Loose.geographic_source(replay,ij[0],ij[1])==site,"Identical seeded source replay")
	var fake:=base.duplicate(true);fake.water="ocean"
	ck(Margin.candidate(w,ij[0],ij[1],point[0],point[1],fake).is_empty(),"Reject submerged material")
	fake=base.duplicate(true);fake.biome=10
	ck(Margin.candidate(w,ij[0],ij[1],point[0],point[1],fake).is_empty(),"No second stock from original basalt cell")
	var legacy:=World.new();legacy.configure_virtual(w.world_seed,Coordinates.LEGACY_SIDE_M)
	ck(Margin.candidate(legacy,ij[0],ij[1],point[0],point[1],base).is_empty(),"V1 legacy generation unchanged")
	var s:=Session.new();var e:=Ecology.new()
	if not ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e) and s.synchronized(0),"Actual independent stock owner"):quit(1);return
	ck(s.catalog.has_resource("obsidian") and s.production.inventory_snapshot().is_empty() and s.loose.sites.is_empty(),"Catalog resource exists, discovery grants no stock")
	var far:Array=w.geodesic(site.lat,site.lon,400,0)
	ck(not s.loose.quote(site.id,far[0],far[1],"Stone Age",true).ready,"Remote loose collection denied")
	s.loose.set_wild_seed_occupation_guard(func(_lat:float,_lon:float,_r:float)->String:return "occupied fixture")
	ck(not s.loose.quote(site.id,site.lat,site.lon,"Stone Age",true).ready,"Existing occupied land guard refuses fragment collection")
	s.loose.set_wild_seed_occupation_guard()
	ck(s.loose.discover(site.lat,site.lon,"Stone Age",true).any(func(row):return row.id==site.id and row.resource_id=="obsidian"),"Actual Nearby source discovery includes precise obsidian stock")
	var q:Dictionary=s.loose.quote(site.id,site.lat,site.lon,"Stone Age",true)
	ck(q.ready and q.available==mini(site.capacity,Loose.CALDERA_DAILY_LIMIT),"Exact finite daily collection quote")
	var gathered:Dictionary=s.gather_loose(site.id,site.lat,site.lon,0)
	if not ck(gathered.ok and gathered.resource_id=="obsidian" and gathered.units==q.available,"Actual authorized finite collection"):quit(1);return
	ck(s.production.available("obsidian")==gathered.units and s.loose.sites[site.id].remaining==site.capacity-gathered.units and s.production.audit().valid,"Exact ledger conservation")
	ck(not s.gather_loose(site.id,site.lat,site.lon,0).ok,"No repeated same-day site credit")
	var saved:=s.snapshot(e)
	var region:=Regions.new();region.configure(w.world_seed)
	var global_point:Array=w.global_meters(site.lat,site.lon)
	saved["view"]={"lat":site.lat,"lon":site.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(global_point[0],global_point[1],w.side_length_m),"virtual_region_state":region.snapshot()}
	var corrupted:=saved.duplicate(true);corrupted.loose.sites[site.id].definition.evidence="fake"
	ck(s.load_snapshot(corrupted).is_empty(),"Forged geology provenance rejected")
	corrupted=saved.duplicate(true);corrupted.loose.sites[site.id].remaining+=1
	ck(s.load_snapshot(corrupted).is_empty(),"Forged surface stock rejected")
	var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not restored.is_empty() and s.production.available("obsidian")==gathered.units and s.loose.sites[site.id].remaining==site.capacity-gathered.units and not s.gather_loose(site.id,site.lat,site.lon,0).ok,"Actual save/load retains finite physical source and daily limit")
	if not restored.is_empty():
		e=restored.ecology
		var guard:=0
		while int(e.tick)/Ecology.DAY_TICKS<1 and guard<10000:e.advance_days(1,64);guard+=1
		guard=0
		while not s.synchronized(1) and guard<10000:
			var r:Dictionary=s.advance(1,64)
			if not r.ok:break
			guard+=1
		ck(s.synchronized(1),"Actual next-day calendar")
		var final:Dictionary=s.gather_loose(site.id,site.lat,site.lon,1)
		ck(final.ok and int(final.units)==int(site.capacity)-int(gathered.units) and s.production.available("obsidian")==site.capacity and s.loose.sites[site.id].remaining==0,"Collect only finite remainder next day")
		ck(not s.gather_loose(site.id,site.lat,site.lon,1).ok and s.production.audit().valid,"Depleted nonrenewable site never grants again")
	print("VOLCANIC_MARGIN_QA checks=",checks," failures=",failures," site=",site.id," capacity=",site.capacity," collected=",gathered.units)
	quit(1 if failures else 0)
