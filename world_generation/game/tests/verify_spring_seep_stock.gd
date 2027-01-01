extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Seep=preload("res://game/scripts/spring_seep_stock.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Nearby=preload("res://game/scripts/nearby_gather_panel.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")
var checks:=0
var failures:=0

func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",label)
	return ok

func _initialize()->void:call_deferred("run")

func _probe(w)->Array:
	var found:Array=[]
	var seen:Dictionary={}
	# Stratified seed sampling only; no preselected fake resource coordinates.
	# Limit fine sampling to terrain that can actually host this game feature.
	for z in range(200000,1350001,40000):
		for x in range(180000,1320001,40000):
			var pt:Array=w.from_global_meters(x,z)
			var base:Dictionary=w.sample_base(pt[0],pt[1],180)
			if float(base.moisture)<Seep.MIN_MOISTURE or base.water!="none" or base.biome not in [1,2,3,4,9]:continue
			var center:=Loose.source_indices(w,pt[0],pt[1])
			for dz in range(-2,3):
				for dx in range(-2,3):
					var ix:Array=[center[0]+dz,center[1]+dx]
					if seen.has(ix):continue
					seen[ix]=true
					var p:=Loose.source_point(w,ix[0],ix[1])
					if p.is_empty() or not w.valid_location(p[0],p[1]):continue
					var d:=Seep.candidate(w,ix[0],ix[1],p[0],p[1],w.sample_base(p[0],p[1],180))
					if d.is_empty() or Loose.geographic_source(w,ix[0],ix[1])!=d:continue
					found.append(d)
					if found.size()>=30:return found
	return found

func _advance(e,s,day:int)->bool:
	var guard:=0
	while int(e.tick)/Ecology.DAY_TICKS<day and guard<10000:e.advance_days(day,64);guard+=1
	guard=0
	while not s.synchronized(day) and guard<10000:
		var r:Dictionary=s.advance(day,64)
		if not r.ok:return false
		guard+=1
	return s.synchronized(day)

func _view(w,site:Dictionary)->Dictionary:
	var region:=Regions.new();region.configure(w.world_seed)
	var pt:Array=w.global_meters(site.lat,site.lon)
	return {"lat":site.lat,"lon":site.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(pt[0],pt[1],w.side_length_m),"virtual_region_state":region.snapshot()}

func run()->void:
	var w:=World.new()
	if not ck(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION),"Actual current V2 seed"):quit(1);return
	var cells:=_probe(w)
	var site:Dictionary={}
	var freeze_day:=-1
	for d in cells:
		if not Seep.water_open(w,d,0) or not Seep.water_open(w,d,1) or not Seep.water_open(w,d,2):continue
		site=d
		for day in range(90,366):
			if bool(w.sample(d.lat,d.lon,180+day).climate.freeze):freeze_day=day;break
		if freeze_day>=0:break
	if not ck(not site.is_empty(),"Actual accessible distinct seeded inland spring"):quit(1);return
	var ix:=Loose.source_indices(w,site.lat,site.lon)
	var p:=Loose.source_point(w,ix[0],ix[1])
	var sample:Dictionary=w.sample_base(p[0],p[1],180)
	ck(sample.water=="none" and float(sample.freshwater_distance_m)>=Seep.MIN_SURFACE_DISTANCE_M and float(sample.moisture)>=Seep.MIN_MOISTURE,"Not river/lake or salt water")
	ck(site==Seep.candidate(w,ix[0],ix[1],p[0],p[1],sample) and Loose.geographic_source(w,ix[0],ix[1])==site,"Exact seeded source owner")
	var replay:=World.new();replay.configure_virtual(w.world_seed,1500000,7,Binding.LATEST_REVISION)
	ck(_probe(replay)==cells and Loose.geographic_source(replay,ix[0],ix[1])==site,"Exact replay over actual seed")
	var other:=World.new();other.configure_virtual(20261229,1500000,7,Binding.LATEST_REVISION)
	var other_cells:=_probe(other)
	ck(not other_cells.is_empty() and other_cells!=cells,"Distinct seed exposes different spring microfeatures")
	var legacy:=World.new();legacy.configure_virtual(w.world_seed,Coordinates.LEGACY_SIDE_M)
	ck(Seep.candidate(legacy,ix[0],ix[1],p[0],p[1],sample).is_empty(),"Old V1 source policy unchanged")
	var fake:=sample.duplicate(true);fake.water="freshwater lake"
	ck(Seep.candidate(w,ix[0],ix[1],p[0],p[1],fake).is_empty(),"No lake alias")
	fake=sample.duplicate(true);fake.freshwater_distance_m=0
	ck(Seep.candidate(w,ix[0],ix[1],p[0],p[1],fake).is_empty(),"No river alias")
	fake=sample.duplicate(true);fake.moisture=0
	ck(Seep.candidate(w,ix[0],ix[1],p[0],p[1],fake).is_empty(),"Dry ground excluded")
	ck(freeze_day>=0 and not Seep.water_open(w,site,freeze_day),"Actual local winter freeze closes water")
	var e:=Ecology.new();var s:=Session.new()
	if not ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e) and s.synchronized(0),"Actual independent game owner"):quit(1);return
	var supply:=Supply.new(s.catalog)
	var context:Dictionary={"city_v2":true,"flora_revision":Binding.LATEST_REVISION,"camp":true}
	ck(supply.source_routes(Seep.RESOURCE,Binding.LATEST_REVISION,true).size()==1 and supply.source_routes(Seep.RESOURCE,0,false,false).is_empty(),"Exact V2 source route; legacy not advertised")
	var route:=supply.describe(Seep.RESOURCE,s.construction,s.production,context)
	ck(route.source_chain_witness and route.can_search_nearby and route.available_units==0 and s.loose.sites.is_empty(),"Discoverability is read-only, not stock")
	var far:Array=w.geodesic(site.lat,site.lon,400,0)
	ck(not s.loose.quote(site.id,far[0],far[1],"Stone Age",true).ready,"Far source denied")
	ck(not s.loose.quote(site.id,site.lat,site.lon,"Stone Age",false).ready,"Explicit access needed")
	s.loose.set_wild_seed_occupation_guard(func(_lat:float,_lon:float,_r:float)->String:return "occupied fixture")
	ck(not s.loose.quote(site.id,site.lat,site.lon,"Stone Age",true).ready,"Built-over seep blocked")
	s.loose.set_wild_seed_occupation_guard()
	var discovered:=s.discover_nearby(site.lat,site.lon)
	ck(discovered.any(func(r):return r.id==site.id and r.resource_id==Seep.RESOURCE),"Actual session Nearby discovery")
	var panel:=Nearby.new();root.add_child(panel);panel.request_resource(Seep.RESOURCE);panel.show_sources(discovered,s.catalog)
	var idx:=-1
	for i in panel.shown.size():
		if panel.shown[i].id==site.id:idx=i;break
	ck(idx>=0 and panel.resource_filter.get_selected_metadata()==Seep.RESOURCE,"Exact resource visible in real Nearby UI")
	if idx<0:panel.queue_free();quit(1);return
	panel._select(idx)
	ck(panel.detail.text.contains(Seep.POLICY) and panel.detail.text.contains("not potable by default"),"UI names real source and water caveat")
	var result:Array=[]
	panel.collect_requested.connect(func(id):result.append(s.gather_loose(id,site.lat,site.lon,0)))
	panel.collect.pressed.emit();panel.collect.pressed.emit()
	if not ck(result.size()==1 and result[0].ok and result[0].resource_id==Seep.RESOURCE and result[0].units==10,"Real authoritative collection once from actual UI action"):panel.queue_free();quit(1);return
	panel.queue_free()
	var first:Dictionary=result[0]
	ck(s.production.available(Seep.RESOURCE)==10 and s.loose.sites[site.id].remaining==site.capacity-10,"Exact source and destination stock debit/credit")
	var repeat:Dictionary=s.loose.gather({"api":1,"action":"gather_loose","request_id":first.request_id,"source_id":site.id,"quantity":first.units},site.lat,site.lon,"Stone Age",true)
	ck(repeat.ok and repeat.replayed and s.production.available(Seep.RESOURCE)==10,"Replay never mints stock")
	ck(not s.loose.gather({"api":1,"action":"gather_loose","request_id":first.request_id,"source_id":site.id,"quantity":first.units+1},site.lat,site.lon,"Stone Age",true).ok,"Conflicting replay denied")
	var last:=s.gather_loose(site.id,site.lat,site.lon,0)
	ck(last.ok and last.units==site.capacity-10 and not s.gather_loose(site.id,site.lat,site.lon,0).ok,"Finite source exhausted")
	ck(s.production.available(Seep.RESOURCE)==site.capacity and s.production.available("river_freshwater")==0 and s.production.available("lake_freshwater")==0 and s.production.audit().valid,"Exact resource conservation")
	ck(supply.recipe_source_chain("porridge_bread_wheat",s.construction,context).input_chain_witness,"Existing exact recipe now has a full abstract acquisition chain")
	var guide:=Guide.new();root.add_child(guide);guide.asset_catalog=Profiles.new(s.catalog);guide.asset_catalog.construction_catalog=s.construction;guide.bind(s.catalog);guide.bind_workshop(s.construction,s.production,func():return context)
	ck(guide.open_resource_reference(Seep.RESOURCE) and guide.detail.text.contains("wet hillside") and guide.gather_button.get_parent().visible,"Real source-guide route is actionable")
	guide.queue_free()
	var snapshot:=s.snapshot(e);snapshot.view=_view(w,site)
	var forged:=snapshot.duplicate(true);forged.loose.sites[site.id].remaining=1
	ck(s.load_snapshot(forged).is_empty(),"Forged extra source units rejected")
	forged=snapshot.duplicate(true);forged.loose.sites[site.id].definition.resource_id="river_freshwater"
	ck(s.load_snapshot(forged).is_empty(),"Forged wrong stock identity rejected")
	forged=snapshot.duplicate(true);forged.loose.sites[site.id].definition.evidence="fake"
	ck(s.load_snapshot(forged).is_empty(),"Forged source provenance rejected")
	var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(snapshot,"",true,true)))
	if not ck(not restored.is_empty() and s.production.available(Seep.RESOURCE)==site.capacity and s.loose.sites[site.id].remaining==0,"Combined save/reload keeps exact exhausted spring and inventory"):quit(1);return
	e=restored.ecology
	for day in [1,2]:
		if not ck(_advance(e,s,day),"Actual subsequent game day"):quit(1);return
		ck(int(s.loose.sites[site.id].remaining)==2,"At most two units recovered on actual open day")
		var got:=s.gather_loose(site.id,site.lat,site.lon,day)
		ck(got.ok and got.units==2 and not s.gather_loose(site.id,site.lat,site.lon,day).ok,"Actual next-day collection and depletion")
	ck(s.production.available(Seep.RESOURCE)==int(site.capacity)+4 and int(s.loose.sites[site.id].regenerated)==4 and s.production.audit().valid,"Full chronology and stock balance")
	print("SPRING_SEEP_QA checks=",checks," failures=",failures," candidates=",cells.size()," second_seed_candidates=",other_cells.size()," capacity=",site.capacity," collected=",s.production.available(Seep.RESOURCE)," regenerated=",s.loose.sites[site.id].regenerated," freeze_day=",freeze_day," site=",site.id)
	s.close_site_clearance()
	quit(1 if failures else 0)
