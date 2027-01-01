extends "res://game/tests/verify_winnowing_yard.gd"
## Real finite V2 geology, paid construction, ordinary named production,
## exact historical catalog migration. All flows are abstract game stock.
const Metal=preload("res://game/scripts/city_commissioned_metal_stock.gd")
const Magnetite=preload("res://game/scripts/river_magnetite_margin_stock.gd")
const PreviousCatalog="res://tests/fixtures/production_catalog_848.json"
const PREVIOUS_SHA:="f20c061ac6bb7386d0dc74f13d13fd43a9c11692a0462ae9a2775103f4e1ee01"
const PREVIOUS_SOURCE_SHA:="9632798e1ff55056d468c3b567ce97366216152b079a60b66dc6859d24395b17"
const PACKS:={Metal.PIT:["c44f37cdbe1bb7897bc888938de99313500bade75d6c62affe4c59d079bc9bfb",2365876,{"R0":302,"R1":188,"R2":131,"frame":28,"damaged":140}],Metal.BLOOM:["79d8a670f79e5ec20030ba20a2965ed49b89f53c8a5f5bfdbae0db2fed033327",1545720,{"R0":220,"R1":168,"R2":140}]}

func actual_geometry()->bool:
	for id in Metal.IDS:
		var path:="res://game/building_assets/"+Metal.pack(id)
		var bytes:=FileAccess.get_file_as_bytes(path)
		var approved:Array=PACKS[id]
		if not ck(bytes.size()==int(approved[1]) and FileAccess.get_sha256(path)==approved[0] and bytes.decode_u32(0)==0x46546C67,"Exact original authored GLB bytes "+id):return false
		var gltf:Dictionary=JSON.parse_string(bytes.slice(20,20+bytes.decode_u32(12)).get_string_from_utf8())
		var actual:Dictionary={}
		for node in gltf.nodes:
			var title:String=str(node.get("name",""))
			if not title.begins_with(Metal.visual_id(id)+"_") or not node.has("mesh"):continue
			var role:String=title.get_slice("_",1)
			if role not in approved[2]:continue
			var count:=0;var lo:=Vector3(INF,INF,INF);var hi:=Vector3(-INF,-INF,-INF)
			for primitive in gltf.meshes[int(node.mesh)].primitives:
				var indices:Dictionary=gltf.accessors[int(primitive.indices)]
				var position:Dictionary=gltf.accessors[int(primitive.attributes.POSITION)]
				count+=int(indices.count)/3
				var pmin:=Vector3(float(position.min[0]),float(position.min[1]),float(position.min[2]))
				var pmax:=Vector3(float(position.max[0]),float(position.max[1]),float(position.max[2]))
				lo=Vector3(minf(lo.x,pmin.x),minf(lo.y,pmin.y),minf(lo.z,pmin.z))
				hi=Vector3(maxf(hi.x,pmax.x),maxf(hi.y,pmax.y),maxf(hi.z,pmax.z))
			actual[role]=count
			var d:Dictionary=Metal.definition(id)
			# Original authored nodes have no translation/scale/rotation, and
			# pit depression is intentional while all X/Z extents fit site.
			ck(not node.has("matrix") and not node.has("translation") and not node.has("scale") and not node.has("rotation") and lo.x>=-float(d.site_width_m)/2 and hi.x<=float(d.site_width_m)/2 and lo.z>=-float(d.site_depth_m)/2 and hi.z<=float(d.site_depth_m)/2 and (absf(lo.y)<=.001 if id==Metal.BLOOM else lo.y>=-.181),"Actual source bounds contained "+id+" "+role)
		ck(actual==approved[2],"Exact source GLB triangle counts "+id)
		var scene:PackedScene=load(path)
		if not ck(scene!=null,"Actual imported original pack "+id):return false
		var model:=scene.instantiate()
		for role in approved[2]:
			var mesh:=model.find_child(Metal.visual_id(id)+"_"+str(role),true,false) as MeshInstance3D
			ck(mesh!=null and mesh.mesh!=null and mesh.mesh.get_faces().size()/3==int(approved[2][role]),"Actual imported exact triangle count "+id+" "+str(role))
		model.free()
	return failures==0

func collect_iron(w,s)->bool:
	var seen:Dictionary={};var old:Dictionary={};var silica:Dictionary={};var outcrops:Dictionary={};var sources:Array=[];var acquired:=0
	for i in 5:
		for z in range(120000,1400000,60000):
			var midpoint:float=(float(i)+.5)*float(w.side_length_m)/5.0
			var bank:float=midpoint+sin(float(z)*.000047+w.terrain.phase+i)*14500.0+sin(float(z)*.00011+w.terrain.phase*.7+i*2.0)*2500.0
			for dz in [-64,0,64]:
				for dx in range(-160,161,16):
					var p:Array=w.from_global_meters(bank+dx,float(z+dz));var ij:=Loose.source_indices(w,p[0],p[1]);var key:=str(ij)
					if seen.has(key):continue
					seen[key]=true
					var d:=Loose.geographic_source(w,ij[0],ij[1])
					if Loose.MineralOutcrop.Ore.is_ore(d):
						ck(Loose.geographic_source(w,ij[0],ij[1],true,true,false,false).is_empty(),"New exact weathered ore did not replace original magnetite or other source")
						continue
					if Loose.MineralOutcrop.is_outcrop(d):
						ck(Loose.geographic_source(w,ij[0],ij[1],true,false,false,false).is_empty(),"Exact later outcrop did not replace an original river, magnetite or silica source")
						outcrops[key]=d
						continue
					if Loose.CoastalDebris.is_debris(d):
						ck(Loose.geographic_source(w,ij[0],ij[1],true,true,true,false).is_empty(),"Exact new coastal debris cannot alter the earlier river or ore transect")
						continue
					if d.is_empty():continue
					if d.resource_id in ["chert","flint"]:silica[key]=d;continue
					if d.resource_id!=Magnetite.RESOURCE:old[key]=d;continue
					sources.append(d)
					if not Seeds.accessible(w,d.lat,d.lon,0):continue
					var base:Dictionary=w.sample_base(d.lat,d.lon,180)
					ck(base.water=="none" and base.biome==11 and base.temp>=4 and base.temp<=22 and base.freshwater_distance_m>48 and base.freshwater_distance_m<=96 and Loose.has_nearby_original_sand(w,d.lat,d.lon) and Loose.source_near_river(w,d.lat,d.lon) and d.interval==0 and d.rate==0,"Exact dry temperate river-sand witnesses")
					var far:Array=w.geodesic(d.lat,d.lon,500,0)
					ck(not s.loose.quote(d.id,far[0],far[1],"Stone Age",true).ready,"Remote collection denied")
					var r:Dictionary=s.gather_loose(d.id,d.lat,d.lon,0)
					if r.ok:
						ck(r.units==3 and r.resource_id==Magnetite.RESOURCE and s.loose.sites[d.id].remaining==d.capacity-3 and not s.gather_loose(d.id,d.lat,d.lon,0).ok,"Finite exact daily 3-unit source, no duplicate")
						acquired+=int(r.units)
	ck(outcrops.size()==128 and outcrops.values().all(func(row):return row.resource_id=="gypsum_rock") and JSON.stringify(outcrops,"",true,true).sha256_text()==OUTCROP_GEOGRAPHY_SHA,"Exact separate 128 later gypsum-only outcrops in this transect, no original source replacement")
	if not ck(seen.size()==3630 and old.size()==1772 and JSON.stringify(old,"",true,true).sha256_text()==PREVIOUS_SOURCE_SHA and exact_silica_additions(silica) and sources.size()==6 and acquired==15,"All historical sources and exact additive silica retained; six candidate/five actual magnetite sites"):return false
	var replay:=W.new();replay.configure_virtual(w.world_seed)
	var legacy:=W.new();legacy.configure_virtual(w.world_seed,Coords.LEGACY_SIDE_M)
	for d in sources:
		var ij:=Loose.source_indices(w,d.lat,d.lon)
		var base:Dictionary=w.sample(d.lat,d.lon,180);var bad:=base.duplicate(true);bad.water="river"
		ck(d==Loose.geographic_source(replay,ij[0],ij[1]) and Magnetite.candidate(legacy,ij[0],ij[1],d.lat,d.lon,base,Loose.has_nearby_original_sand,Loose.source_near_river).is_empty() and Magnetite.candidate(w,ij[0],ij[1],d.lat,d.lon,bad,Loose.has_nearby_original_sand,Loose.source_near_river).is_empty(),"Exact seed replay; old V1 and submerged cells excluded")
	print("WROUGHT_IRON_SOURCE actual_magnetite=",acquired," original_count=",old.size()," old_hash=",PREVIOUS_SOURCE_SHA)
	return true

func temperate_camp(w)->Array:
	for z in range(800000,1400000,50000):
		for x in range(100000,1400000,50000):
			var p:Array=w.from_global_meters(x,z);var base:Dictionary=w.sample(p[0],p[1],180)
			if base.water!="none" or base.moisture>.45 or not Camp.site(w,p[0],p[1]).is_empty():continue
			var mild:=true
			for at in [180,190,200,210,220,230]:
				var t:float=w.sample(p[0],p[1],at).temp
				if t<16.0 or t>28.0:mild=false;break
			if mild:return p
	return []

func paid_plan(w,s,id:String,camp:Array,day:int,crew:int=4)->Dictionary:
	var site:=find_site(w,s,id,camp,day)
	if site.is_empty():return {}
	var answer:Dictionary=s.command({"api":1,"action":"place","definition_id":id,"lat":site[0],"lon":site[1],"accept_conditional":true},day)
	if not answer.ok or not s.command({"api":1,"action":"set_crew","instance_id":answer.instance.id,"workers":crew},day).ok:return {}
	return answer.instance

func buy_family(s,building:String,day:int)->bool:
	var gate:String=s.research.gates.get(building,"")
	if gate.is_empty():return false
	var chain:Array=[]
	while not gate.is_empty() and not s.research.purchased.has(gate):
		if gate in chain:return false
		chain.push_front(gate);gate=str(s.research.nodes[gate].prior)
	for id in chain:
		var r:Dictionary=s.command({"api":1,"action":"research_unlock","research_id":id},day)
		if not r.ok:print("RESEARCH ERROR ",id,r);return false
	return true

func completed_jobs(s,e,jobs:Array,day:int)->int:
	for target in range(day+1,day+6):
		if not day_to(e,s,target):return -1
		if jobs.all(func(j):return s.production.job(j).status=="completed"):return target
	return -1

func construction_bills(s,item:Dictionary)->bool:
	var d:Dictionary=s.construction.definition(item.definition_id)
	for i in d.stages.size():
		var bill:Dictionary=s.production.reservation("build:"+item.id+":stage:"+str(i))
		if bill.get("status")!="consumed" or not d.stages[i].materials.keys().all(func(k):return int(bill.requirements.get(k,0))==int(d.stages[i].materials[k])):return false
	return true

func run()->void:
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual current seeded V2 owners"):quit(1);return
	s.set_site_async_generation(false)
	var predecessor:=Catalog.new(PreviousCatalog)
	var release_path:="res://tests/fixtures/production_catalog_952.json"
	var release:=Catalog.new(release_path)
	var approved:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/city_playability_manifest.json"))
	ck(predecessor.valid and predecessor.digest==PREVIOUS_SHA and predecessor.list_recipes().size()==848 and s.catalog.accepts_save_digest(predecessor.digest) and not s.catalog.save_resource_allowed(predecessor.digest,"charcoal"),"Exact 848 ancestry; new stock and recipes cannot leak into old digest")
	ck(FileAccess.get_sha256(release_path)=="17513d27c4ba396ff8134fef4262f8b120b357ae5118d64db037bee487259496" and release.valid and release.list_recipes().size()==952 and release.resource_count()==2652 and s.catalog.accepts_save_digest(release.digest) and s.catalog.compatibility_errors.is_empty(),"Exact published 952 recipe/2652 resource predecessor retained")
	ck(release.list_recipes().all(func(q):return s.catalog.save_recipe_allowed(release.digest,q.id) and s.catalog.recipe(q.id)==q) and release.resource_ids().all(func(id):return s.catalog.save_resource_allowed(release.digest,id) and s.catalog.resource(id)==release.resource(id)),"Every released 952 recipe and resource remains exact and historically admitted")
	ck(approved.schema==1 and s.catalog.list_recipes().size()==int(approved.counts.recipes.playable)+int(approved.counts.recipes.reference_only) and s.catalog.resource_count()==int(approved.counts.resources.playable)+int(approved.counts.resources.reference_only),"Live catalog totals match the current canonical compiled evidence, not a stale release count")
	ck(s.definitions.records.size()==(2364+2+int(preload("res://game/scripts/city_census_office.gd").enabled())+int(preload("res://game/scripts/city_grain_elevator.gd").enabled())+int(preload("res://game/scripts/city_manual_reserve_depot.gd").enabled())+int(preload("res://game/scripts/city_glass_workshop.gd").enabled())+int(preload("res://game/scripts/city_segmented_raw_tank.gd").enabled())+int(preload("res://game/scripts/city_seed_bank.gd").enabled())+int(preload("res://game/scripts/city_wood_tool_workshop.gd").enabled())+int(preload("res://game/scripts/city_wood_tub_workshop.gd").enabled())+int(preload("res://game/scripts/city_cobbler_workshop.gd").enabled())) and 2362 in s.definitions.compatible_prefix_counts and s.definitions.records.slice(2362,2364).map(func(d):return d.id)==Metal.IDS and s.construction.definition(Metal.PIT_VISUAL).role=="exterior" and s.construction.definition(Metal.BLOOM_VISUAL).role=="exterior","Original reference definitions retained; only two paid gameplay plans added")
	for id in Metal.IDS:
		ck(Playability.building(s.construction.definition(id),s.catalog,s.construction).effects==["manual_recipe"],"Exact manual production capability "+id)
	if not ck(actual_geometry(),"Exact original GLB source bytes, nodes, triangles, bounds"):quit(1);return
	var camp:=temperate_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and gather_other_stock(w,s,e) and collect_sources(w,s) and gather_mineral(w,s,"cobble",[43811962,87578895],30) and gather_mineral(w,s,"river_pebble",[43804466,87596256],62) and gather_mineral(w,s,"river_gravel",[43804466,87596256],30) and collect_iron(w,s),"All actual finite ordinary source materials plus opening stock"):quit(1);return
	var items:Array=[]
	for id in ["BLD-000031","BLD-000031","BLD-000001","BLD-000001","BLD-000021","BLD-000133"]:
		var item:=paid_plan(w,s,id,camp,0)
		if not ck(not item.is_empty(),"Actual paid starter milestone "+id):quit(1);return
		items.append(item)
	var day:=0
	for at in range(1,10):
		day=at
		if not ck(day_to(e,s,day),"Actual named building day"):quit(1);return
		if day>=3 and items.all(func(item):return s.construction.is_operational(item.id)):break
	if not ck(items.all(func(item):return s.construction.is_operational(item.id)) and s.current_era()=="Neolithic","Actual six completed structures and real elapsed early era"):quit(1);return
	var qa_credit:=60
	if not ck(s.research.restore({"schema":1,"earned":qa_credit,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit historical QA accelerated earned research balance; no runtime point grant"):quit(1);return
	if not ck(buy_family(s,Metal.PIT,day) and buy_family(s,"BLD-000040",day),"Actual ordered paid Neolithic fuel and pottery research"):quit(1);return
	var pit:=paid_plan(w,s,Metal.PIT,camp,day,8);var kiln:=paid_plan(w,s,"BLD-000040",camp,day,8)
	if not ck(not pit.is_empty() and not kiln.is_empty(),"Actual paid pit clay/stone and pottery stages"):quit(1);return
	var thatch:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":items[0].id,"recipe_id":"reed_thatch_handbundle","workers":2},day)
	if not ck(thatch.ok,"Actual owned reed thatch for kiln"):quit(1);return
	day=completed_jobs(s,e,[thatch.job_id],day)
	if not ck(day>=0,"Elapsed actual thatch labor"):quit(1);return
	for i in 4:
		var split:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":items[5].id,"recipe_id":"split_oak_log","workers":2},day)
		if not ck(split.ok,"Actual finite harvested log splitting"):quit(1);return
		day=completed_jobs(s,e,[split.job_id],day)
		if not ck(day>=0,"Elapsed named splitting"):quit(1);return
	if not ck(s.production.available("green_firewood")>=30 and s.construction.is_operational(pit.id) and s.construction.is_operational(kiln.id) and construction_bills(s,pit) and construction_bills(s,kiln),"Actual fully paid commissioned stone/clay pit and pottery kiln"):quit(1);return
	var drying:Array=[]
	for i in 2:
		var j:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":items[i].id,"recipe_id":"dry_firewood_hearth_small","workers":1},day)
		if not ck(j.ok,"Actual green-wood escrow in separate paid hearth"):quit(1);return
		drying.append(j.job_id)
	day=completed_jobs(s,e,drying,day)
	if not ck(day>=0,"Elapsed two drying jobs"):quit(1);return
	var third:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":items[0].id,"recipe_id":"dry_firewood_hearth_small","workers":1},day)
	if not ck(third.ok,"Actual final fuel batch"):quit(1);return
	day=completed_jobs(s,e,[third.job_id],day)
	if not ck(day>=0 and s.production.available("dry_firewood")==15 and s.production.available("charcoal")==0,"Exactly 15 owned dry fuel units, no free charcoal"):quit(1);return
	var carbon:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":pit.id,"recipe_id":Metal.PIT_RECIPE,"workers":2},day)
	var brick:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":kiln.id,"recipe_id":"brick_from_clay","workers":2},day)
	if not ck(carbon.ok and brick.ok and s.production.available("dry_firewood")==3 and s.production.available("charcoal")==0,"Exact finite inputs reserved, no premature charcoal or brick"):quit(1);return
	day=completed_jobs(s,e,[carbon.job_id,brick.job_id],day)
	if not ck(day>=0 and s.production.available("charcoal")==4 and s.production.available("fired_brick")==8,"Paid exact charcoal and brick outputs"):quit(1);return
	var second_brick:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":kiln.id,"recipe_id":"brick_from_clay","workers":2},day)
	if not ck(second_brick.ok,"Paid second lining brick batch"):quit(1);return
	day=completed_jobs(s,e,[second_brick.job_id],day)
	if not ck(day>=0 and s.production.available("fired_brick")==16 and s.production.available("charcoal")==4 and s.construction.finished_structures()==8,"Eight paid real milestones and actual brick/charcoal commissioning stock"):quit(1);return
	if not ck(not s.research.buy(s.research.gates[Metal.BLOOM],s.camp.rank,day).ok,"Cannot skip actual Iron Age research"):quit(1);return
	if not ck(day_to(e,s,35) and s.current_era()=="Iron Age" and s.survival.living_count()>0,"Actual elapsed Iron milestone with eight paid buildings and living workers"):quit(1);return
	day=35
	if not ck(buy_family(s,Metal.BLOOM,day),"Actual ordered Iron Age research paid with explicit historical balance"):quit(1);return
	var bloom:=paid_plan(w,s,Metal.BLOOM,camp,day,8)
	if not ck(not bloom.is_empty(),"Actual Iron Age bloomery with non-metal paid brick/fireclay stages"):quit(1);return
	for at in range(day+1,day+9):
		day=at
		if not ck(day_to(e,s,day),"Actual elapsed bloomery work"):quit(1);return
		if s.construction.is_operational(bloom.id):break
	if not ck(s.construction.is_operational(bloom.id) and construction_bills(s,bloom) and s.production.available("fired_brick")==0,"All 16 actual kiln-made bricks consumed in paid bloomery commission"):quit(1);return
	ck(not s.construction.recipe_quote(bloom.id,Metal.BLOOM_RECIPE,s.current_techs(),"Bronze Age",2).ready and not s.construction.recipe_quote(bloom.id,Metal.BLOOM_RECIPE,[],"Iron Age",2).ready and not s.construction.recipe_quote(pit.id,Metal.BLOOM_RECIPE,s.current_techs(),"Iron Age",2).ready,"Exact station, era and research enforced")
	var iron:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":bloom.id,"recipe_id":Metal.BLOOM_RECIPE,"workers":2},day)
	if not ck(iron.ok and s.production.available("river_magnetite_sand")==5 and s.production.available("charcoal")==0 and s.production.available("wrought_iron")==0,"Exact finite iron input reservation, no premature output"):quit(1);return
	var pending:=checkpoint(w,s,e,camp);var loaded:=s.load_snapshot(pending)
	if not ck(not loaded.is_empty() and checkpoint(w,s,loaded.ecology,camp)==pending,"Actual pending paid job exact restore"):quit(1);return
	e=loaded.ecology
	var prior_stock:=Stock.new(s.catalog);var fake:Dictionary=pending.production.duplicate(true);fake.catalog_digest=PREVIOUS_SHA
	ck(not prior_stock.restore(fake),"Cannot forge historical digest carrying new charcoal or bloomery work")
	var finished:=completed_jobs(s,e,[iron.job_id],day)
	if not ck(finished>=0 and s.production.available("wrought_iron")==4 and s.production.available("pig_iron")==0 and s.production.available("structural_steel_beam")==0 and s.production.available("glass_pane")==0 and s.production.audit().valid,"Four actual workable iron units only, no pig iron, steel, glass or power"):quit(1);return
	var final:=checkpoint(w,s,e,camp);var h:=JSON.stringify(final,"",true,true).sha256_text()
	var replay:=s.load_snapshot(pending)
	if not ck(not replay.is_empty() and day_to_budget(replay.ecology,s,finished,1) and checkpoint(w,s,replay.ecology,camp)==final,"Exact real named production continuation across budgets1/128"):quit(1);return
	e=replay.ecology
	ck(not s.construction.recipe_quote(bloom.id,Metal.BLOOM_RECIPE,s.current_techs(),"Iron Age",1).ready,"Finishing cannot duplicate finite ore or charcoal")
	var source:=Source.new();ck(source.configure(w,s.construction),"Actual renderer view binding")
	var visual:Dictionary=source.visual_catalog()
	for id in Metal.IDS:
		var entries:Array=visual.definitions.filter(func(d):return d.id==id)
		ck(entries.size()==1 and entries[0].authored_metal_stock and entries[0].pack_file==Metal.pack(id) and entries[0].mesh_roles==Metal.roles(id),"Exact approved original render binding, no alias visual count")
	var presenter:=Presenter.new();root.add_child(presenter)
	if not ck(presenter.bind_source(source),"Actual strict authored metal presenter binding"):presenter.queue_free();quit(1);return
	# Both paid sites use the approved original mesh nodes in actual distance LOD
	# presentation, not just a raw GLB manifest or procedural stand-in.
	for pair in [[Metal.PIT,pit.id],[Metal.BLOOM,bloom.id]]:
		var def_id:String=pair[0];var inst:String=pair[1];var site:Dictionary=s.construction.get_instance(inst)
		w.set_anchor(site.lat,site.lon)
		for lod in [[0.0,"R0"],[150.0,"R1"],[380.0,"R2"]]:
			var cam:Array=w.geodesic(site.lat,site.lon,float(lod[0]),0.0)
			var wanted:String=def_id+"_"+str(lod[1]);var deadline:=Time.get_ticks_msec()+15000
			while Time.get_ticks_msec()<deadline:
				presenter.refresh(cam[0],cam[1],420)
				if presenter.view_snapshot().meshes.get(inst,{}).get("mesh")==wanted:break
				await process_frame
			ck(presenter.view_snapshot().meshes.get(inst,{}).get("mesh")==wanted,"Actual paid metal-worksite mesh "+wanted)
		var preview:=presenter.preview_mesh(def_id)
		ck(preview!=null and preview.get_faces().size()/3==int(PACKS[def_id][2].R0),"Actual original placement preview "+def_id)
	presenter.queue_free();await process_frame
	ck(s.production.snapshot().external.keys().all(func(id):return str(id).begins_with("camp:") or str(id).begins_with("gather:") or str(id).begins_with("loose:")),"All actual external stocks opening/gathered, no fixture metals or fuel")
	var reopened:=s.load_snapshot(final)
	ck(not reopened.is_empty() and checkpoint(w,s,reopened.ecology,camp)==final,"Exact completed full save")
	print("COMMISSIONED_WROUGHT_IRON_QA checks=",checks," failures=",failures," day=",finished," actual_magnetite=15 charcoal=4 brick_commission=16 wrought_iron=4 pig_iron=0 steel=0 state_sha256=",h)
	s.close_site_clearance();quit(1 if failures else 0)
