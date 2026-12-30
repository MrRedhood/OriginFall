extends SceneTree
const W=preload("res://game/scripts/virtual_world.gd")
const World=preload("res://planet_world.gd")
const Habitat=preload("res://habitats.gd")
const Botan=preload("res://game/scripts/botanical_clipping.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Seeds=preload("res://game/scripts/wild_seed_sites.gd")
const Bind=preload("res://game/scripts/gather_binding_catalog.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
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

func _scan(w,p:Array,found:Dictionary)->void:
	var sample:Dictionary=w.sample(p[0],p[1],180)
	var allowed:Array=w.habitat.botanical_flora_eligible(sample,p[0])
	var need:=false
	for n in allowed:
		if not found.has("PLT-%06d"%n):need=true
	if not need:return
	for row in _window(w,p).values():
		if row.get("supplemental_revision")==10 and not found.has(row.asset) and not bool(w.sample(row.lat,row.lon,180).climate.storm):found[row.asset]=row

func _discover(w)->Dictionary:
	var found:Dictionary={}
	for z in 150:
		for x in 150:
			_scan(w,w.from_global_meters(5000.0+x*9950.0,5000.0+z*9950.0),found)
			if found.size()==Botan.PRODUCTS.size():return found
	# QA samples actual narrow river margins; gameplay still uses existing
	# bounded local cells and never performs this coarse map survey.
	for z in range(20000,1480000,10000):
		for i in 5:
			var cx:float=(i+.5)*w.side_length_m/5;var phase:float=w.terrain.phase
			var bank:float=cx+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			var width:float=30.0+22.0*(.5+.5*sin(z*.000032+i+phase))
			for sign in [-1,1]:_scan(w,w.from_global_meters(bank+sign*(width+10.0),float(z)),found)
			if found.size()==Botan.PRODUCTS.size():return found
	return found

func _progress(s,e,day:int)->bool:
	var guard:=0
	while int(e.tick)/Ecology.DAY_TICKS<day and guard<10000:
		e.advance_days(day,64);guard+=1
	guard=0
	while not s.synchronized(day) and guard<10000:
		var r:Dictionary=s.advance(day,64)
		if not r.ok:return false
		guard+=1
	return s.synchronized(day)

func _view(w,anchor:Dictionary,day:int)->Dictionary:
	var regions:=Regions.new();regions.configure(w.world_seed);regions.advance_to(day)
	var gp:Array=w.global_meters(anchor.lat,anchor.lon)
	return {"lat":anchor.lat,"lon":anchor.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(gp[0],gp[1],w.side_length_m),"virtual_region_state":regions.snapshot()}

func run()->void:
	var old:=W.new();var w:=W.new()
	if not ck(old.configure_virtual(20261230,Coordinates.SIDE_M,0,9) and w.configure_virtual(20261230,Coordinates.SIDE_M,0,10),"Explicit actual V2 revision9 and revision10 worlds"):quit(1);return
	ck(not W.new().configure_virtual(1,Coordinates.LEGACY_SIDE_M,0,10) and not World.new().new_world(1,10),"Revision10 V2 only")
	ck(World.flora_contract(9)=="f3386848c30bdfaa1cd0102b2856c8d0e161f622a00c03640ba0f16402cb2b12" and World.flora_contract(9)!=World.flora_contract(10) and Bind.for_revision(9)==Bind.for_revision(10),"Distinct geography revision, exact old edible/wood bindings unchanged")
	var found:=_discover(w)
	print("REV10_DISCOVER ",found.keys())
	if not ck(found.size()==Botan.PRODUCTS.size(),"All ten authored clipping plants found in actual V2 terrain"):quit(1);return
	var old_count:=0;var added:=0;var prior_source:Dictionary={}
	var bindings:Dictionary=Bind.for_revision(9).profiles
	for asset in found:
		var row:Dictionary=found[asset];var point:Array=[row.lat,row.lon]
		var a:=_window(old,point);var b:=_window(w,point)
		for id in a:
			ck(b.has(id) and b[id]==a[id],"Exact unchanged prior source")
			old_count+=1
			if prior_source.is_empty() and a[id].get("supplemental_revision")==9 and bindings.has(a[id].asset) and bindings[a[id].asset].lanes.has("edible"):prior_source=a[id]
		for id in b:
			if a.has(id):continue
			var item:Dictionary=b[id];var ix:=str(id).split(":");var base:Dictionary=w.sample(item.lat,item.lon,180)
			ck(item.get("supplemental_revision")==10 and Botan.PRODUCTS.has(item.asset) and int(str(item.asset).substr(4)) in w.habitat.botanical_flora_eligible(base,item.lat),"Exact new dry habitat")
			ck(old.natural_plant_number(int(ix[2]),int(ix[3]),base,item.lat)==0,"New plant occupies only former empty slot")
			added+=1
		ck(b.has(row.id) and b[row.id].asset==asset,"Exact stable source under camera rebase")
		ck(Loose.plant_resource_ids(asset,9).is_empty() and Loose.plant_resource_ids(asset,10)==[Botan.PRODUCTS[asset][0]],"Versioned exact nonfood raw resource lane")
	ck(old_count>0 and added>=10,"Prior and new nonempty source comparisons")
	var s:=Session.new();var e:=Ecology.new();var plants:=Plants.new(w.world_seed)
	if not ck(s.configure(w) and e.initialize(w,plants,null,false) and s.ensure_gathering(e) and s.synchronized(0),"Actual independent city, plant and stock owners"):quit(1);return
	ck(s.production.inventory_snapshot().is_empty(),"No source stock granted before collection")
	var expected:Dictionary={};var sites:Dictionary={}
	for asset in Botan.PRODUCTS:
		var row:Dictionary=found[asset];var rid:String=Botan.PRODUCTS[asset][0];var profile:Dictionary=plants.profiles[asset]
		ck(profile.edible_capacity==0 and profile.wood_capacity==0 and s.catalog.has_resource(rid),"No fabricated biological food or wood capacity")
		var far:Array=w.geodesic(row.lat,row.lon,500,0)
		ck(not s.gather_selected_loose(e,row,rid,far[0],far[1]).ok,"Remote source refused")
		ck(not s.gather_plant(e,row,"edible",row.lat,row.lon).ok and not s.gather_plant(e,row,"wood",row.lat,row.lon).ok,"No raw herb becomes food or wood gathering")
		ck(s.gathering.register_candidate(row,row.lat,row.lon,true,true),"Actual selected raw-material source registration "+asset)
		var before:Dictionary=plants.view(row.id)
		ck(Botan.healthy(before),"Actual healthy mature source "+asset+" "+str(before))
		if not Botan.healthy(before):quit(1);return
		var nectar:int=before.nectar
		if asset=="PLT-000053":
			s.loose.set_wild_seed_occupation_guard(func(_a:float,_b:float,_r:float)->String:return "occupied fixture")
			ck(not s.gather_selected_loose(e,row,rid,row.lat,row.lon).ok,"Occupied living material source cannot be collected")
			s.loose.set_wild_seed_occupation_guard(Callable(s.construction,"vegetation_occupation"))
		var receipt:=s.gather_selected_loose(e,row,rid,row.lat,row.lon)
		if not ck(receipt.ok and receipt.resource_id==rid,"Actual finite selected plant clipping "+asset):quit(1);return
		var d:Dictionary=s.loose.sites[receipt.source_id]
		expected[rid]=int(receipt.units);sites[asset]=receipt.source_id
		ck(Botan.is_clipping(d.definition) and d.initial==receipt.units and d.remaining==0 and d.initial>=3 and d.initial<=6 and d.definition.interval==Botan.PRODUCTS[asset][1],"Exact single finite material pool and capacity")
		ck(not s.gather_selected_loose(e,row,rid,row.lat,row.lon).ok and s.production.available(rid)==expected[rid] and plants.view(row.id).nectar==nectar and plants.view(row.id).stage=="mature","No duplicate, no nectar conversion or felling")
	ck(s.production.audit().valid and s.loose.snapshot().schema==Loose.BOTANICAL_SCHEMA,"Exact physical ledger and versioned clipping snapshot")
	# Real existing seed cache alongside new clipping owner: the newer
	# loose snapshot must preserve both historical and new lane types.
	var seed_row:Dictionary={}
	var center:Dictionary=found["PLT-000053"]
	for z in range(-8,9):
		for x in range(-8,9):
			var point:Array=w.geodesic(center.lat,center.lon,x*32.0,z*32.0)
			var candidate:=Seeds.definition(w,Seeds.cell_id(w,point[0],point[1]))
			if not candidate.is_empty() and Seeds.accessible(w,candidate.lat,candidate.lon,0):seed_row=candidate;break
		if not seed_row.is_empty():break
	ck(not seed_row.is_empty(),"Actual existing wilderness seed cache alongside clipping")
	if not seed_row.is_empty():
		var seed_receipt:=s.gather_loose(seed_row.id,seed_row.lat,seed_row.lon,0)
		ck(seed_receipt.ok and s.loose.snapshot().schema==Loose.BOTANICAL_SCHEMA and s.production.available(seed_row.resource_id)==seed_row.capacity,"Mixed historical seed and new clipping stock")
		if not seed_receipt.ok:quit(1);return
	for day in range(1,61):
		if not ck(_progress(s,e,day),"Actual budgeted ecology/calendar day"):quit(1);return
		for asset in sites:
			var source:Dictionary=s.loose.sites[sites[asset]]
			ck(source.regenerated<=floori(float(day)/source.definition.interval) and source.remaining<=source.definition.capacity,"Bounded scheduled raw-stock regrowth")
			ck(s.production.available(source.definition.resource_id)==expected[source.definition.resource_id],"No automatic raw inventory credit")
	var recovered:=0
	for asset in sites:
		var source:Dictionary=s.loose.sites[sites[asset]]
		recovered+=int(source.regenerated)
	ck(recovered>0,"Actual weather-dependent partial biomass recovered")
	# Continue actual seasons until winter. Nonfood pool cannot recover when
	# mature biology is inactive/frozen or unhealthy at the scheduled day.
	var winter_blocked:=0
	for day in range(61,181):
		var previous:Dictionary={}
		for asset in sites:previous[asset]=s.loose.sites[sites[asset]].duplicate(true)
		if not ck(_progress(s,e,day),"Actual later seasonal calendar"):quit(1);return
		for asset in sites:
			var source:Dictionary=s.loose.sites[sites[asset]]
			if day%int(source.definition.interval)==0:
				var healthy:=Botan.healthy(plants.view(source.definition.plant_id))
				if not healthy:winter_blocked+=1
				var expected_growth:=1 if healthy and previous[asset].remaining<source.definition.capacity else 0
				ck(int(source.regenerated)-int(previous[asset].regenerated)==expected_growth,"Actual healthy scheduled recovery; inactive/frozen/depleted lifecycle cannot regenerate")
			ck(source.regenerated<=floori(float(day)/source.definition.interval) and source.remaining<=source.definition.capacity and s.production.available(source.definition.resource_id)==expected[source.definition.resource_id],"Later seasonal material capacity and no automatic player inventory")
	ck(winter_blocked>0,"Actual seasonal inactive/unhealthy scheduled recovery gates")
	var dormant_collection_checked:=false
	for asset in sites:
		var source:Dictionary=s.loose.sites[sites[asset]]
		if not Botan.healthy(plants.view(source.definition.plant_id)) and source.remaining>0:
			var row:Dictionary=found[asset];var rid:String=source.definition.resource_id
			ck(not s.gather_selected_loose(e,row,rid,row.lat,row.lon).ok and s.production.available(rid)==expected[rid],"Actual dormant plant clipping refused despite remaining raw reserve")
			dormant_collection_checked=true;break
	ck(dormant_collection_checked,"Actual winter material-access rejection scenario")
	var anchor:Dictionary=found["PLT-000053"]
	var saved:=s.snapshot(e);saved["view"]=_view(w,anchor,180)
	var corrupted:=saved.duplicate(true);corrupted.loose.schema=Loose.WILD_SEED_SCHEMA
	ck(s.load_snapshot(corrupted).is_empty(),"New clipping stock cannot be smuggled into old loose schema")
	corrupted=saved.duplicate(true);var first:String=sites["PLT-000053"];corrupted.loose.sites[first].regenerated+=100;corrupted.loose.sites[first].remaining+=100
	ck(s.load_snapshot(corrupted).is_empty(),"Forged regrowth/capacity rejected")
	var canonical:Dictionary=JSON.parse_string(JSON.stringify(saved,"",true,true))
	var ec_check:=Ecology.new();ec_check.initialize(w,Plants.new(w.world_seed),null,false)
	ck(ec_check.restore(canonical.ecology) and s.loose.validate_snapshot(canonical.loose,canonical.production,canonical.ecology),"Independent biology and clipping/seed owner validation")
	var restored:=s.load_snapshot(canonical)
	ck(not restored.is_empty() and s.production.audit().valid,"Exact progressed revision10 restore")
	if not restored.is_empty():
		for asset in sites:
			var source:Dictionary=s.loose.sites[sites[asset]]
			ck(source==saved.loose.sites[sites[asset]],"Exact clipping identity/stock/day restore")
		if not seed_row.is_empty():ck(s.production.available(seed_row.resource_id)==seed_row.capacity and s.loose.sites[seed_row.id].remaining==0,"Mixed prior seed receipt survives new clipping-schema restore")
	var old_session:=Session.new();var old_e:=Ecology.new()
	ck(old_session.configure(old) and old_e.initialize(old,Plants.new(old.world_seed),null,false) and old_session.ensure_gathering(old_e) and old_session.load_snapshot(saved).is_empty(),"Prior revision9 cannot accept new flora10 snapshot")
	if ck(not prior_source.is_empty(),"Actual revision9 source available for old positive receipt"):
		var previous:=old_session.gather_plant(old_e,prior_source,"edible",prior_source.lat,prior_source.lon)
		ck(previous.ok,"Actual prior rev9 positive resource receipt")
		if previous.ok:
			var snap:=old_session.snapshot(old_e);snap["view"]=_view(old,prior_source,0)
			var old_loaded:=old_session.load_snapshot(JSON.parse_string(JSON.stringify(snap,"",true,true)))
			ck(not old_loaded.is_empty() and old_session.production.available(previous.resource_id)==previous.units,"Prior positive ownership exact restore")
	ck(s.production.audit().valid,"Final conserved stock")
	print("V2_FLORA10_QA checks=",checks," failures=",failures," old_rows=",old_count," new_rows=",added," recovered_60_days=",recovered," winter_blocked=",winter_blocked," species=",found.size())
	quit(1 if failures else 0)
