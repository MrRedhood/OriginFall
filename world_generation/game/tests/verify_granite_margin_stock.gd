extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Margin=preload("res://game/scripts/granite_margin_stock.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const SeedSites=preload("res://game/scripts/wild_seed_sites.gd")
const Volcanic=preload("res://game/scripts/volcanic_margin_stock.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",label)
	return ok
func _initialize()->void:call_deferred("run")

func _mountain(w,x:float,z:float)->bool:
	var p:Array=w.from_global_meters(x,z);var b:Dictionary=w.sample_base(p[0],p[1],180)
	return b.water=="none" and int(b.biome)==9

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
			if not _mountain(w,x,z):continue
			for direction in [Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)]:
				var a:=Vector2(x,z);var b:Vector2=a+Vector2(direction)*spacing
				if _mountain(w,b.x,b.y):continue
				for step in 16:
					var mid:Vector2=(a+b)*.5
					if _mountain(w,mid.x,mid.y):a=mid
					else:b=mid
				for dz in range(-5,6):
					for dx in range(-5,6):
						var offset:Vector2=b+Vector2(dx*32.0,dz*32.0)
						var source:=_source(w,offset.x,offset.y)
						if source.get("resource_id")==Margin.RESOURCE and int(source.capacity)>Loose.CALDERA_DAILY_LIMIT and SeedSites.accessible(w,source.lat,source.lon,0) and SeedSites.accessible(w,source.lat,source.lon,1) and SeedSites.accessible(w,source.lat,source.lon,2):return source
	return {}

func run()->void:
	var w:=World.new()
	if not ck(w.configure_virtual(20261230),"Actual V2 world"):quit(1);return
	var site:=_find(w)
	if not ck(not site.is_empty(),"Actual seeded mountain-margin granite site found"):quit(1);return
	var ij:=Loose.source_indices(w,site.lat,site.lon)
	var point:Array=Loose.source_point(w,ij[0],ij[1])
	var base:Dictionary=w.sample_base(point[0],point[1],180)
	ck(base.water=="none" and base.biome!=9,"Dry non-alpine unassigned surface cell")
	ck(site==Margin.candidate(w,ij[0],ij[1],point[0],point[1],base) and site.evidence.contains(Margin.POLICY) and Volcanic.candidate(w,ij[0],ij[1],point[0],point[1],base).is_empty(),"Exact policy witness, no prior volcanic stock, immutable source identity")
	var cobble_preserved:=false
	for dz in range(-2,3):
		for dx in range(-2,3):
			var pt:Array=w.geodesic(site.lat,site.lon,dx*32.0,dz*32.0)
			var ids:=Loose.source_indices(w,pt[0],pt[1])
			var prior:=Loose.geographic_source(w,ids[0],ids[1])
			if prior.get("resource_id")=="cobble":
				cobble_preserved=prior.capacity==10+floori(w.lattice(ids[0],ids[1],0,681)*13) and prior.evidence=="Actual eligible terrestrial landform; finite loose surface material only" and prior.interval==0 and prior.rate==0
				if cobble_preserved:break
		if cobble_preserved:break
	ck(cobble_preserved,"Actual adjacent legacy cobble source keeps exact identity/evidence/capacity")
	var replay:=World.new();replay.configure_virtual(w.world_seed)
	ck(Loose.geographic_source(replay,ij[0],ij[1])==site,"Identical seeded source replay")
	var fake:=base.duplicate(true);fake.water="ocean"
	ck(Margin.candidate(w,ij[0],ij[1],point[0],point[1],fake).is_empty(),"Reject submerged material")
	fake=base.duplicate(true);fake.biome=9
	ck(Margin.candidate(w,ij[0],ij[1],point[0],point[1],fake).is_empty(),"No second stock from original cobble cell")
	var legacy:=World.new();legacy.configure_virtual(w.world_seed,Coordinates.LEGACY_SIDE_M)
	ck(Margin.candidate(legacy,ij[0],ij[1],point[0],point[1],base).is_empty(),"V1 legacy generation unchanged")
	var s:=Session.new();var e:=Ecology.new()
	if not ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e) and s.synchronized(0),"Actual independent stock owner"):quit(1);return
	ck(s.catalog.has_resource("granite") and s.production.inventory_snapshot().is_empty() and s.loose.sites.is_empty(),"Catalog resource exists, discovery grants no stock")
	var supply:=Supply.new(s.catalog)
	ck(supply.source_routes("granite",9,true).size()==1 and supply.source_routes("granite",9,true)[0].kind=="nearby" and supply.source_routes("granite",0,false).is_empty(),"Exact new guide route limited to V2 mode")
	var far:Array=w.geodesic(site.lat,site.lon,400,0)
	ck(not s.loose.quote(site.id,far[0],far[1],"Stone Age",true).ready,"Remote loose collection denied")
	s.loose.set_wild_seed_occupation_guard(func(_lat:float,_lon:float,_r:float)->String:return "occupied fixture")
	ck(not s.loose.quote(site.id,site.lat,site.lon,"Stone Age",true).ready,"Existing occupied land guard refuses fragment collection")
	s.loose.set_wild_seed_occupation_guard()
	ck(s.loose.discover(site.lat,site.lon,"Stone Age",true).any(func(row):return row.id==site.id and row.resource_id=="granite"),"Actual Nearby source discovery includes precise granite stock")
	var q:Dictionary=s.loose.quote(site.id,site.lat,site.lon,"Stone Age",true)
	ck(q.ready and q.available==mini(site.capacity,Loose.CALDERA_DAILY_LIMIT),"Exact finite daily collection quote")
	var gathered:Dictionary=s.gather_loose(site.id,site.lat,site.lon,0)
	if not ck(gathered.ok and gathered.resource_id=="granite" and gathered.units==q.available,"Actual authorized finite collection"):quit(1);return
	ck(s.production.available("granite")==gathered.units and s.loose.sites[site.id].remaining==site.capacity-gathered.units and s.production.audit().valid,"Exact ledger conservation")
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
	ck(not restored.is_empty() and s.production.available("granite")==gathered.units and s.loose.sites[site.id].remaining==site.capacity-gathered.units and not s.gather_loose(site.id,site.lat,site.lon,0).ok,"Actual save/load retains finite physical source and daily limit")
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
		ck(final.ok and int(final.units)==mini(Loose.CALDERA_DAILY_LIMIT,int(site.capacity)-int(gathered.units)) and s.production.available("granite")==int(gathered.units)+int(final.units),"Collect only finite remainder next day")
		ck(not s.gather_loose(site.id,site.lat,site.lon,1).ok and s.production.audit().valid,"Second same-day collection denied")
		if int(s.loose.sites[site.id].remaining)>0:
			guard=0
			while int(e.tick)/Ecology.DAY_TICKS<2 and guard<10000:e.advance_days(2,64);guard+=1
			guard=0
			while not s.synchronized(2) and guard<10000:
				var r2:Dictionary=s.advance(2,64)
				if not r2.ok:break
				guard+=1
			ck(s.synchronized(2),"Actual third collection day")
			var last:Dictionary=s.gather_loose(site.id,site.lat,site.lon,2)
			ck(last.ok and s.production.available("granite")==site.capacity,"Finite residual stock collected")
		ck(s.loose.sites[site.id].remaining==0 and s.loose.sites[site.id].regenerated==0 and not s.gather_loose(site.id,site.lat,site.lon,s.loose.clock).ok and s.production.audit().valid,"Depleted nonrenewable site never grants again")
	if failures==0:
		# Deliberately credit finite fixture quantities of other already-known
		# building inputs. All granite must originate solely in actual source
		# receipts above, never a fixture or a substituted resource.
		var owner=s.construction
		var d:Dictionary=owner.definition("BLD-000075")
		ck(d.name=="Grain Grinding Hut" and int(d.stages[2].materials.granite)==4,"Exact historical grinding station granite requirement")
		var day:int=owner.current_day()
		for i in d.stages.size():
			for id in d.stages[i].materials:
				if id!="granite":ck(s.production.credit_external(id,int(d.stages[i].materials[id]),"fixture:grinding_hut:"+str(i)+":"+id),"Finite non-granite existing input "+id)
		var chosen:Array=[]
		var gate:String=str(s.research.gates.get(d.id,""))
		var authorized:Array=d.techs.duplicate()
		if not gate.is_empty():
			ck(s.research.nodes.has(gate) and s.research.nodes[gate].playability=="playable","Actual named research family required")
			authorized.append("research."+gate)
		owner.assign_camp([site.lat,site.lon])
		# The real seed is used for placement assessment, never an invented flat
		# world. Grant the established Neolithic test-era entitlement to owner
		# (this fixture tests supply+consumption, not research-point accrual).
		for z in range(-8,9):
			for x in range(-8,9):
				var p:Array=w.geodesic(site.lat,site.lon,x*32.0,z*32.0)
				if not w.valid_location(p[0],p[1]) or w.distance_m(site.lat,site.lon,p[0],p[1])<20.0:continue
				var build_assessment:Dictionary=owner.assess(d.id,p[0],p[1],day,authorized,"Neolithic")
				if build_assessment.ok:chosen=p;break
			if not chosen.is_empty():break
		if not ck(not chosen.is_empty(),"Real seeded local build placement available"):quit(1);return
		ck(not owner.assess(d.id,chosen[0],chosen[1],day,authorized,"Stone Age").ok,"Original Neolithic gate remains enforced")
		var owned:int=s.production.available("granite")
		if not gate.is_empty():ck(not owner.assess(d.id,chosen[0],chosen[1],day,d.techs,"Neolithic").ok,"Original actual research gate remains enforced")
		var placed:Dictionary=owner.place(d.id,chosen[0],chosen[1],day,authorized,true,"Neolithic")
		if not ck(placed.ok,"Actual authorized Grain Grinding Hut placement"):quit(1);return
		var instance:String=placed.instance.id
		ck(owner.set_crew(instance,4).ok,"Actual builder assignment")
		var spent_day:=day
		for i in range(1,31):
			spent_day=day+i
			for steps in 10000:
				var r:Dictionary=owner.advance_calendar(spent_day,64)
				if not r.ok:break
				if not r.pending:break
			if owner.is_operational(instance):break
		ck(owner.is_operational(instance),"Actual staged construction reaches operational grinding hut")
		var receipt:Dictionary=s.production.reservations_snapshot().get("build:"+instance+":stage:2",{})
		ck(receipt.get("status")=="consumed" and int(receipt.get("requirements",{}).get("granite",0))==4 and s.production.available("granite")==owned-4 and s.production.audit().valid,"Exactly four gathered granite units consumed by actual construction, reconciled ledger")
		var granite_external:=0
		for key in s.production.snapshot().external:
			var row:Dictionary=s.production.snapshot().external[key]
			if row.resource=="granite":
				ck(str(key).begins_with("loose:"),"Granite from real loose receipt only")
				granite_external+=int(row.quantity)
		ck(granite_external==int(site.capacity),"No test fixture or duplicated granite supply")
		print("GRANITE_HUT_CONSUMPTION acquired=",granite_external," consumed=",receipt.get("requirements",{}).get("granite",0)," remaining=",s.production.available("granite")," completed_day=",spent_day)
		# Demonstrate the actual now-operational early station provides a real
		# milling action; only its finite non-granite wheat input is a fixture.
		ck(int(owner.get_instance(instance).crew)==0,"Construction automatically releases crew on completion")
		var milling:Dictionary=s.catalog.recipe("mill_bread_wheat")
		ck(milling.workstation==d.id and milling.inputs.size()==1 and int(milling.inputs.get("bread_wheat",0))==10 and milling.outputs.size()==1 and int(milling.outputs.get("wheat_flour",0))==8,"Actual unchanged milling recipe")
		ck(s.production.credit_external("bread_wheat",10,"fixture:owned_wheat_for_milling"),"Finite raw wheat stock fixture")
		ck(not owner.recipe_quote(instance,milling.id,authorized,"Neolithic",1).ready,"No milling without actual required technology")
		var milling_techs:Array=authorized.duplicate();milling_techs.append(milling.tech)
		var job:Dictionary=owner.start_recipe(instance,milling.id,milling_techs,"Neolithic",1)
		if not ck(job.ok and s.production.available("bread_wheat")==0,"Authorized actual mill reserves owned wheat"):quit(1);return
		for i in 10000:
			var r:Dictionary=owner.advance_calendar(spent_day+1,64)
			if not r.ok or not r.pending:break
		ck(s.production.job(job.job_id).status=="completed" and s.production.available("wheat_flour")==8 and s.production.audit().valid,"Actual milling job completes: ten wheat into eight flour, two abstract loss")
		print("GRANITE_HUT_MILLING output=",s.production.available("wheat_flour")," job=",job.job_id)
	print("GRANITE_MARGIN_QA checks=",checks," failures=",failures," site=",site.id," capacity=",site.capacity," collected=",gathered.units)
	quit(1 if failures else 0)
