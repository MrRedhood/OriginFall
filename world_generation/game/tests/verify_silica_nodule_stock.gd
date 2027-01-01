extends "res://game/tests/verify_limestone_margin_stock.gd"
const Silica=preload("res://game/scripts/silica_nodule_stock.gd")
const Nearby=preload("res://game/scripts/nearby_gather_panel.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")

func _silica_probe(w)->Dictionary:
	var result:Dictionary={"chert":[],"flint":[]}
	var seen:Dictionary={}
	for i in 5:
		for z in range(120000,1400000,60000):
			var center:float=(float(i)+.5)*float(w.side_length_m)/5.0
			var bank:float=center+sin(float(z)*.000047+w.terrain.phase+i)*14500.0+sin(float(z)*.00011+w.terrain.phase*.7+i*2.0)*2500.0
			for dz in [-64,0,64]:
				for dx in range(-224,225,16):
					var p:Array=w.from_global_meters(bank+dx,float(z+dz))
					var ij:=Loose.source_indices(w,p[0],p[1]);var k:=str(ij)
					if seen.has(k):continue
					seen[k]=true
					var source:=Loose.geographic_source(w,ij[0],ij[1])
					if Silica.is_nodule(source):
						if result[source.resource_id].size()<12:result[source.resource_id].append(source)
					if result.chert.size()>=12 and result.flint.size()>=12:return result
	return result

func _advance_source(e,s,day:int)->bool:
	var guard:=0
	while int(e.tick)/Ecology.DAY_TICKS<day and guard<10000:e.advance_days(day,64);guard+=1
	guard=0
	while not s.synchronized(day) and guard<10000:
		var r:Dictionary=s.advance(day,64)
		if not r.ok:return false
		guard+=1
	return s.synchronized(day)

func _source_checkpoint(w,s,e,site:Dictionary)->Dictionary:
	var saved:Dictionary=s.snapshot(e)
	var region:=Regions.new();region.configure(w.world_seed);region.advance_to(s.construction.current_day())
	var global_point:Array=w.global_meters(site.lat,site.lon)
	saved["view"]={"lat":site.lat,"lon":site.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(global_point[0],global_point[1],w.side_length_m),"virtual_region_state":region.snapshot()}
	return saved

func _test_source(w,site:Dictionary)->int:
	var id:String=site.resource_id
	var ij:=Loose.source_indices(w,site.lat,site.lon)
	var p:Array=Loose.source_point(w,ij[0],ij[1])
	var base:Dictionary=w.sample_base(p[0],p[1],180)
	ck(base.water=="none" and base.biome==11 and Loose.has_nearby_limestone(w,site.lat,site.lon),"Exact sedimentary source and actual earlier limestone witness "+id)
	ck(Loose.geographic_source(w,ij[0],ij[1],false).is_empty(),"Never replaces an older resource identity "+id)
	ck(site==Silica.candidate(w,ij[0],ij[1],p[0],p[1],base,Loose.has_nearby_limestone),"Exact seeded candidate "+id)
	var fake:=base.duplicate(true);fake.water="river"
	ck(Silica.candidate(w,ij[0],ij[1],p[0],p[1],fake,Loose.has_nearby_limestone).is_empty(),"No submerged nodule "+id)
	ck(Silica.candidate(w,ij[0],ij[1],p[0],p[1],base,func(_w,_lat,_lon):return false).is_empty(),"No source without actual nearby limestone")
	var legacy:=World.new();legacy.configure_virtual(w.world_seed,Coordinates.LEGACY_SIDE_M)
	ck(Silica.candidate(legacy,ij[0],ij[1],p[0],p[1],base,Loose.has_nearby_limestone).is_empty(),"Historical world policy unchanged "+id)
	var s:=Session.new();var e:=Ecology.new()
	if not ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e) and s.synchronized(0),"Actual independent owner "+id):return 0
	var supply:=Supply.new(s.catalog)
	var context:Dictionary={"city_v2":true,"flora_revision":Binding.LATEST_REVISION}
	var route:=supply.describe(id,s.construction,s.production,context)
	ck(route.source_chain_witness and route.can_search_nearby and route.available_units==0 and supply.source_routes(id,0,false).is_empty(),"Exact V2 route is not a stock grant "+id)
	var far:Array=w.geodesic(site.lat,site.lon,400,0)
	ck(not s.loose.quote(site.id,far[0],far[1],"Stone Age",true).ready,"Far access denied "+id)
	s.loose.set_wild_seed_occupation_guard(func(_lat:float,_lon:float,_r:float)->String:return "occupied fixture")
	ck(not s.loose.quote(site.id,site.lat,site.lon,"Stone Age",true).ready,"Occupied ground guard "+id)
	s.loose.set_wild_seed_occupation_guard()
	var discovered:=s.discover_nearby(site.lat,site.lon)
	var panel:=Nearby.new();root.add_child(panel)
	panel.request_resource(id);panel.show_sources(discovered,s.catalog)
	var idx:=-1
	for i in panel.shown.size():
		if panel.shown[i].id==site.id:idx=i;break
	if not ck(idx>=0 and panel.resource_filter.get_selected_metadata()==id,"Actual Nearby menu identifies requested exact resource "+id):panel.free();return 0
	panel._select(idx)
	var result:Array=[]
	panel.collect_requested.connect(func(source_id):result.append(s.gather_loose(source_id,site.lat,site.lon,0)))
	panel.collect.pressed.emit();panel.collect.pressed.emit();panel.free()
	if not ck(result.size()==1 and result[0].ok and result[0].resource_id==id and result[0].units==3,"Actual player collect dispatch once "+id):return 0
	ck(s.production.available(id)==3 and int(s.loose.sites[site.id].remaining)==int(site.capacity)-3 and not s.gather_loose(site.id,site.lat,site.lon,0).ok,"Finite same-day cap "+id)
	var saved:=_source_checkpoint(w,s,e,site)
	var forged:=saved.duplicate(true);forged.loose.sites[site.id].definition.resource_id="flint" if id=="chert" else "chert"
	ck(s.load_snapshot(forged).is_empty(),"Reject cross-species geology substitution "+id)
	forged=saved.duplicate(true);forged.loose.sites[site.id].remaining+=1
	ck(s.load_snapshot(forged).is_empty(),"Reject over-credit "+id)
	var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	if not ck(not restored.is_empty() and not s.gather_loose(site.id,site.lat,site.lon,0).ok,"Valid full save, daily cap survives load "+id):return 0
	e=restored.ecology
	for day in range(1,5):
		if not ck(_advance_source(e,s,day),"Actual next day "+id):return 0
		var before:int=s.loose.sites[site.id].remaining
		var gathered:=s.gather_loose(site.id,site.lat,site.lon,day)
		if before>0:
			ck(gathered.ok and int(gathered.units)==mini(3,before) and not s.gather_loose(site.id,site.lat,site.lon,day).ok,"Finite later day collection "+id)
		else:ck(not gathered.ok,"Empty source yields nothing "+id)
	ck(int(s.loose.sites[site.id].remaining)==0 and int(s.loose.sites[site.id].regenerated)==0 and int(s.production.available(id))==int(site.capacity) and s.production.audit().valid,"Exact non-regenerating stock exhausted "+id)
	ck(not s.load_snapshot(JSON.parse_string(JSON.stringify(_source_checkpoint(w,s,e,site),"",true,true))).is_empty(),"Exhausted stock restored "+id)
	return int(site.capacity)

func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	var tier:String=str(ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
	var w:=World.new()
	if not ck(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION),"Actual V2 world"):quit(1);return
	var candidates:=_silica_probe(w)
	if not ck(not candidates.chert.is_empty() and not candidates.flint.is_empty(),"Both exact materials generated in real geography"):quit(1);return
	var replay:=World.new();replay.configure_virtual(w.world_seed,1500000,7,Binding.LATEST_REVISION)
	ck(_silica_probe(replay)==candidates,"Real deterministic seeded replay")
	var other:=World.new();other.configure_virtual(20261229,1500000,7,Binding.LATEST_REVISION)
	var second:=_silica_probe(other)
	ck(not second.chert.is_empty() and not second.flint.is_empty() and second!=candidates,"Different seed exposes distinct exact sites")
	var amounts:Dictionary={}
	for id in Silica.RESOURCES:
		var site:Dictionary={}
		for candidate in candidates[id]:
			var accessible:=true
			for day in range(5):
				if not Silica.accessible(w,candidate.lat,candidate.lon,day):accessible=false;break
			if accessible:site=candidate;break
		if not ck(not site.is_empty(),"Actual multi-day accessible site "+id):continue
		amounts[id]=_test_source(w,site)
	print("SILICA_NODULE_QA checks=%d failures=%d chert=%d flint=%d chert_sites=%d flint_sites=%d tier=%s"%[checks,failures,int(amounts.get("chert",0)),int(amounts.get("flint",0)),candidates.chert.size(),candidates.flint.size(),tier])
	quit(1 if failures else 0)
