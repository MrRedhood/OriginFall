extends "res://game/tests/verify_forest_stock_flora_revision5.gd"
## New exact wild resources in real procedural regions, never fixture stock.
const CONTRACT6="824d5fefd2b484360d1f6da0fe980426be9d786a764bd68cddb7595f4a9a3bab"
const LEGACY_BINDING_SHA="24faed53819e091a8e455b16e58a0967b9ae79fc80723e360064a392054b8191"
const CURRENT_BINDING_SHA="0833e639f8433f16aa9745c050a1ad72c39acbe5636159b3fa5ad89222066561"
const BindingCatalog=preload("res://game/scripts/gather_binding_catalog.gd")
const REV5_FIXTURE="res://tests/fixtures/flora_revision5_progressed.json"
const REV5_FIXTURE_SHA="6ce27a8e829b363df84a8f66d4644644b16e954ea0187a19b9c1177c3f99898e"
const RAW_RES={
	"PLT-000007":["elderberry","edible",18,730],
	"PLT-000009":["sloe","edible",18,730],
	"PLT-000037":["cashew_nut","edible",36,2555],
	"PLT-000039":["shea_nut","edible",36,7300],
	"PLT-000040":["kola_nut","edible",36,4380],
	"PLT-000042":["nettle_leaf","edible",12,100],
	"PLT-000049":["sorrel_leaf","edible",12,100],
	"PLT-000061":["plantain_leaf","edible",12,100]
}
const RAW_LOCS={
	1234567:[["PLT-000009",43242796,19989468,-0.79519479019905,-2.62951305105466],["PLT-000061",43242798,19989473,-0.79519479019905,-2.62951305105466],["PLT-000049",43242787,19989456,-0.79519479019905,-2.62951305105466],["PLT-000042",43242792,19989456,-0.79519479019905,-2.62951305105466],["PLT-000007",44190216,21330897,-0.77820191495678,-2.60438030982594],["PLT-000037",64268807,136539990,-0.41807280885046,-0.4618141200777],["PLT-000039",64268808,136539990,-0.41807280885046,-0.4618141200777],["PLT-000040",65965828,305023672,-0.38763506049161,2.76774312781261]],
	-987654321:[["PLT-000061",43242784,19498918,-0.79519479019905,-2.64207942166902],["PLT-000042",43242800,19989453,-0.79519479019905,-2.62951305105466],["PLT-000049",43242801,19989453,-0.79519479019905,-2.62951305105466],["PLT-000009",43242798,19989463,-0.79519479019905,-2.62951305105466],["PLT-000007",44190200,21330883,-0.77820191495678,-2.60438030982594],["PLT-000037",64268812,136860137,-0.41807280885046,-0.45553093477052],["PLT-000039",64268813,136860134,-0.41807280885046,-0.45553093477052],["PLT-000040",67165099,140486801,-0.36612504540476,-0.44296456415616]]
}
func run()->void:
	ck(World.flora_contract(1)=="d0916f62162b8569b3926e49deb82ee3ecf298a7995ca25dc5b3f578d7f8232f" and World.flora_contract(2)==CONTRACT2 and World.flora_contract(3)==CONTRACT3 and World.flora_contract(4)==CONTRACT4 and World.flora_contract(5)==CONTRACT5 and World.flora_contract(6)==CONTRACT6,"Exact immutable predecessor contracts")
	ck(not World.new().new_world(World.SEED,6) and not World.new().new_world(SEED_OLD,9),"Reference and unknown revision rejected")
	ck(World.saved_flora_revision({"flora_revision":6.1,"flora_contract":CONTRACT6},SEED_OLD)==-1 and World.saved_flora_revision({"flora_revision":6,"flora_contract":CONTRACT5},SEED_OLD)==-1,"Malformed revision and incompatible contract rejected")
	var legacy_bindings:Dictionary=BindingCatalog.for_revision(0)
	var extended:Dictionary=BindingCatalog.for_revision(6)
	ck(FileAccess.get_sha256(BindingCatalog.BASE_PATH)==LEGACY_BINDING_SHA and extended.get("digest")==CURRENT_BINDING_SHA and not legacy_bindings.is_empty(),"Exact immutable legacy bytes and separately versioned digest")
	for revision in range(6):
		ck(BindingCatalog.for_revision(revision)==legacy_bindings and legacy_bindings.digest==LEGACY_BINDING_SHA,"Every earlier world retains exact mapping and byte digest")
	ck(extended.profiles.size()==legacy_bindings.profiles.size()+RAW_RES.size() and BindingCatalog.for_revision(14).is_empty(),"Exact additive mapping size and unknown revision rejected")
	for k in legacy_bindings.profiles:ck(extended.profiles.get(k)==legacy_bindings.profiles[k],"Exact predecessor mapping")
	for k in RAW_RES:
		ck(not legacy_bindings.profiles.has(k) and extended.profiles.get(k,{}).get("lanes",{})=={"edible":RAW_RES[k][0]},"Exact new raw stock mapping, never invented wood")
	var w
	var prior
	var sources:Dictionary={}
	var previous_count:=0;var new_count:=0;var rev5_count:=0
	for seed in RAW_LOCS:
		var old=World.new();var new=World.new()
		ck(old.new_world(seed,5) and new.new_world(seed,6),"Actual shared signed seed worlds")
		ck(old.atlas_hash()==new.atlas_hash() and old.environment_hash()==new.environment_hash(),"Exact unchanged physical geography")
		var seen_species:Dictionary={};var window_cache:Dictionary={}
		for loc:Array in RAW_LOCS[seed]:
			var asset:String=loc[0]
			var id:="PLANT:%s:%s:%s"%[seed,loc[1],loc[2]]
			var key:="%s:%s"%[loc[3],loc[4]]
			var a:Dictionary;var b:Dictionary
			if not window_cache.has(key):
				a=by_id(rows_at(old,loc[3],loc[4]));b=by_id(rows_at(new,loc[3],loc[4]))
				window_cache[key]=[a,b]
				for past in a:
					ck(b.has(past) and a[past]==b[past],"Prior exact source equality")
					previous_count+=1
					if a[past].get("supplemental_revision",0)==5:rev5_count+=1
				for extra in b:
					if a.has(extra):continue
					var row:Dictionary=b[extra]
					var ix:=str(extra).split(":");var sample:Dictionary=new.sample(row.lat,row.lon,180)
					ck(row.get("supplemental_revision",0)==6 and RAW_RES.has(row.asset) and int(row.asset.substr(4)) in new.habitat.raw_stock_flora_eligible(sample,row.lat),"Every new row is exact eligible species")
					ck(old.natural_plant_number(int(ix[2]),int(ix[3]),sample,row.lat)==0 and new.plant_noise(int(ix[2]),int(ix[3]),0,441)<=.08,"Prior empty slot and bounded rev6 gate")
					new_count+=1

			else:
				a=window_cache[key][0];b=window_cache[key][1]
			ck(b.has(id) and not a.has(id) and b.get(id,{}).get("asset")==asset,"Exact actual pinned source in signed seed geography")
			if not b.has(id):quit(1);return
			var item:Dictionary=b[id]
			var actual:Dictionary=new.sample(item.lat,item.lon,180)
			for erroneous in [{"water":"river"},{"salinity":"marine"},{"fictional_terrain":true},{"landform_id":8},{"biome":6},{"soil_type":"bare rock"},{"height":9000.0},{"moisture":.01},{"moisture":.99},{"soil_fertility":0.0},{"climate":{"annual_temperature_c":-90.0}},{"climate":{"annual_temperature_c":75.0}}]:
				var invalid:=actual.duplicate(true);invalid.merge(erroneous,true)
				ck(int(asset.substr(4)) not in new.habitat.raw_stock_flora_eligible(invalid,item.lat),"Reject wrong habitat "+asset+" "+str(erroneous))
			var rebased:=by_id(rows_at(new,item.lat,item.lon))
			ck(rebased.has(id) and rebased[id].asset==asset and rebased[id].lat==item.lat and rebased[id].lon==item.lon,"Stable ID under rebase")
			if asset=="PLT-000040":
				var no_forest:=actual.duplicate(true);no_forest.forest_id=0
				ck(actual.forest_id>0 and 40 not in new.habitat.raw_stock_flora_eligible(no_forest,item.lat),"Kola exact named forest habitat, forest absence rejected")

			seen_species[asset]=true
			print("RAW6_SOURCE ",id," ",asset," ",actual.landform_id," ",actual.soil_type)
			if seed==SEED_OLD:sources[asset]=item
		ck(seen_species.size()==RAW_RES.size(),"Every eight actual species in signed seed example")
		if seed==SEED_OLD:w=new;prior=old
	ck(previous_count>0 and rev5_count>0 and new_count>=16,"Nonempty comparisons including actual rev5 rows present")
	var geo:="user://raw6_geo.json"
	ck(w.save_geography(geo)==OK,"Rev6 geography descriptor")
	var reread=World.new()
	ck(reread.load_geography(geo) and reread.flora_revision()==6 and reread.atlas_hash()==w.atlas_hash() and reread.environment_hash()==w.environment_hash(),"Actual geography restore exact revision and hashes")
	reread=null
	# Existing automatic region bounds and deterministic historical priority.
	var previous_ecology=Ecology.new();var current_ecology=Ecology.new()
	ck(previous_ecology.initialize(prior,Plants.new(prior.world_seed)) and current_ecology.initialize(w,Plants.new(w.world_seed)),"Actual paired ecology")
	var anchor:Dictionary=sources["PLT-000042"]
	ck(previous_ecology.activate_region(anchor.lat,anchor.lon)==current_ecology.activate_region(anchor.lat,anchor.lon),"Actual region initialization")
	var admitted:=0
	for key in previous_ecology.patches:
		var earlier:Array=previous_ecology.patches[key].plant_ids;var later:Array=current_ecology.patches[key].plant_ids
		ck(later.slice(0,earlier.size())==earlier and later.size()<=current_ecology.MAX_PLANT_SOURCES,"Exact prior admission prefix with bounded candidates")
		admitted+=earlier.size()
	ck(admitted>0,"Prior actual ecology nonempty")
	previous_ecology=null;current_ecology=null
	# Exact real prior committed save with nonempty gathered and felled resources.
	ck(FileAccess.get_sha256(REV5_FIXTURE)==REV5_FIXTURE_SHA,"Original rev5 actual progressed fixture bytes")
	var old_path:="user://raw6_prior.json";remove_file(old_path);remove_file(old_path+".prev")
	ck(DirAccess.copy_absolute(ProjectSettings.globalize_path(REV5_FIXTURE),ProjectSettings.globalize_path(old_path))==OK and metadata(old_path,prior)==5,"Real recent revision5 file metadata")
	var old_session=Session.new();ck(old_session.configure(prior),"Prior session")
	var earlier_state:Dictionary=old_session.restore_file(old_path)
	ck(not earlier_state.is_empty() and old_session.production.available("wild_fig")==36 and old_session.production.available("passion_fruit")==12 and old_session.production.available("sequoia_log")==240 and old_session.production.available("ebony_log")==240 and old_session.construction.current_day()==1,"Actual prior ownership and calendar preserved")
	if earlier_state.is_empty():quit(1);return
	ck(old_session.gathering.binding_digest==LEGACY_BINDING_SHA,"Actual prior owner uses exact legacy binding digest")
	ck(old_session.save(earlier_state.ecology,old_path,earlier_state.view) and metadata(old_path,prior)==5 and FileAccess.get_sha256(old_path+".prev")==REV5_FIXTURE_SHA,"No rewrite of exact prior saved plant profile")
	var e=Ecology.new();var p=Plants.new(w.world_seed);var s=Session.new()
	ck(e.initialize(w,p) and s.configure(w) and s.ensure_gathering(e) and s.production.inventory_snapshot().is_empty(),"Actual new independent owner")
	ck(s.gathering.binding_digest==CURRENT_BINDING_SHA,"Actual new owner uses exact additive binding digest")
	ck(s.restore_file(old_path).is_empty() and s.save_status.current=="world_mismatch","No implicit old→new migration")
	# Genuine sources, finite receipts, fruit-only mapping never grants wood.
	for asset in RAW_RES:
		var row:Dictionary=sources[asset];var definition:Array=RAW_RES[asset]
		var distant:Array[float]=w.geodesic(row.lat,row.lon,500,0)
		ck(not s.gather_plant(e,row,definition[1],distant[0],distant[1]).ok,"Remote source denied")
		var forged:=row.duplicate(true);forged.asset="PLT-000001"
		ck(not s.gathering.register_candidate(forged,row.lat,row.lon,true),"Forged exact identity denied")
		ck(not old_session.gathering.bindings.has(asset) and not old_session.gathering.register_candidate(row,row.lat,row.lon,true),"Prior revision grants neither binding nor procedural source")
		var total:=0
		while total<int(definition[2]):
			var receipt:Dictionary=s.gather_plant(e,row,definition[1],row.lat,row.lon)
			ck(receipt.ok and receipt.resource_id==definition[0] and int(receipt.units)>0,"Actual finite gather")
			if not receipt.ok:quit(1);return
			total+=int(receipt.units)
		ck(total==definition[2] and s.production.available(definition[0])==total,"Exact full capacity acquired once")
		ck(not s.gather_plant(e,row,definition[1],row.lat,row.lon).ok,"Empty source cannot duplicate")
		if definition[1]=="edible":
			ck(not s.gather_plant(e,row,"wood",row.lat,row.lon).ok and p.view(row.id).edible==0,"Food-only biological source cannot grant unmapped timber")
		else:
			ck(p.view(row.id).stage=="felled" and p.view(row.id).wood==0,"Real timber source felled")
	# Actual climate response queries, no persisted synthetic climate.
	for asset in ["PLT-000007","PLT-000009","PLT-000042","PLT-000049","PLT-000061"]:
		var row:Dictionary=sources[asset];var sample:Dictionary=w.sample(row.lat,row.lon,180)
		sample.climate.merge({"temperature_c":-15.0,"daylight_hours":4.0,"season_slot":3,"freeze":true,"drought":false},true)
		var cold:Dictionary=e.plant_habitat_for_weather(asset,sample)
		ck(cold.suitable and not cold.growth_active and cold.dormant_survival,"Hardy shrub/leaf winter dormancy")
		sample.climate.merge({"temperature_c":16.0,"daylight_hours":12.0,"season_slot":1,"freeze":false,"drought":false},true)
		ck(e.plant_habitat_for_weather(asset,sample).growth_active,"Suitable active warm season")
		sample.climate.drought=true
		ck(not e.plant_habitat_for_weather(asset,sample).growth_active,"Drought pauses raw-stock growth")
	for asset in ["PLT-000037","PLT-000039","PLT-000040"]:
		var row:Dictionary=sources[asset];var sample:Dictionary=w.sample(row.lat,row.lon,180)
		sample.climate.merge({"temperature_c":-5.0,"daylight_hours":12.0,"freeze":true},true)
		ck(not e.plant_habitat_for_weather(asset,sample).suitable and not e.plant_habitat_for_weather(asset,sample).growth_active,"Tropical nut freezing stress")
	day_to(e,s,1)
	for asset in RAW_RES:
		var row:Dictionary=sources[asset];var definition:Array=RAW_RES[asset];var tree:Dictionary=p.view(row.id)
		if definition[1]=="edible":ck(int(tree.edible)>=0 and int(tree.edible)<=p.profiles[asset].edible_regen_units and s.production.available(definition[0])==definition[2],"Actual weather day stock regeneration bounded, no player stock grant")
		else:ck(tree.stage=="felled" and tree.wood==0,"No instant mature timber regeneration")
	var save:="user://raw6_session.json";remove_file(save);remove_file(save+".prev")
	ck(s.save(e,save,{"lat":anchor.lat,"lon":anchor.lon,"zoom":80.0}) and metadata(save,w)==6 and s.production.audit().valid,"Actual conserved rev6 save")
	ck(old_session.restore_file(save).is_empty() and old_session.save_status.current=="world_mismatch","Prior world rejects new revision")
	var saved:Dictionary=Session._read_verified_payload(save).data
	ck(saved.gathering.binding_digest==CURRENT_BINDING_SHA,"New save has exact additive mapping digest")
	var forged_mapping:=saved.duplicate(true);forged_mapping.gathering.binding_digest=LEGACY_BINDING_SHA
	ck(s.load_snapshot(forged_mapping).is_empty(),"Old digest cannot authorize new raw-stock state")
	forged_mapping=saved.duplicate(true);forged_mapping.gathering.receipts["manual:1"].resource_id="sloe"
	ck(s.load_snapshot(forged_mapping).is_empty(),"Forged receipt resource cannot change exact binding or inventory")
	var restored:Dictionary=s.restore_file(save)
	ck(not restored.is_empty() and s.production.audit().valid and restored.ecology.plants.snapshot()==p.snapshot(),"Exact persisted biology and transactions")
	if restored.is_empty():quit(1);return
	for asset in RAW_RES:ck(s.production.available(RAW_RES[asset][0])==RAW_RES[asset][2],"Persisted exact acquired stock")
	# Actual saved plants advanced separately under held suitable climate to
	# show multi-season lifecycle without fabricating a full real weather run.
	var growth=Plants.new(w.world_seed)
	ck(growth.restore(restored.ecology.plants.snapshot()),"Detach genuine restored biological records")
	for asset in RAW_RES:
		var item:Dictionary=sources[asset];var state:Dictionary=growth.view(item.id)
		ck(growth.update_habitat(item.id,{"temperature_c":state.home.temperature,"humidity":state.home.moisture,"water":"none","growth_active":true}),"Held suitable home conditions for detached growth only")
	# Natural seed-bank regeneration of actual harvested leaf and shrub
	# records after legitimate life spans. No new planting or yield injection.
	for asset in ["PLT-000042","PLT-000007"]:
		var item:Dictionary=sources[asset];var spec:Dictionary=growth.profiles[asset]
		var death_day:int=int(spec.lifespan_days)-int(spec.growth_ticks)
		advance_plants(growth,death_day-1)
		ck(growth.view(item.id).stage=="mature","Natural source remains mature before lifespan end")
		advance_plants(growth,death_day)
		ck(growth.view(item.id).stage=="dead" and growth.view(item.id).edible==0,"Natural lifespan elapsed without invented replacement stock")
		var start:int=death_day+int(spec.seed_delay_ticks)
		advance_plants(growth,start-1)
		ck(growth.view(item.id).stage=="dead","No instant respawn before local seed delay")
		advance_plants(growth,start)
		ck(growth.view(item.id).stage=="seed" and growth.view(item.id).generation==1,"Exact local seed-bank regeneration")
		advance_plants(growth,start+int(spec.germination_days))
		ck(growth.view(item.id).stage=="seedling" and growth.view(item.id).edible==0,"Germination not harvest-ready")
		advance_plants(growth,start+int(spec.growth_ticks)-1)
		ck(growth.view(item.id).stage=="seedling" and growth.view(item.id).edible==0,"No premature leaf/berry harvest")
		advance_plants(growth,start+int(spec.growth_ticks))
		ck(growth.view(item.id).stage=="mature" and growth.view(item.id).edible==0,"Exact existing suitable growth days before mature")
		advance_plants(growth,start+int(spec.growth_ticks)+1)
		ck(growth.view(item.id).edible==1,"Only finite existing daily raw-stock regeneration")
	# Existing original model/state/LOD and wind shader on real imports.
	var bindings:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))
	var bounds:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/site_vegetation_bounds.json")).models
	var tested_meshes:=0
	for asset in RAW_RES:
		var binding:Dictionary=bindings[asset];var filename:="res://natural_assets/"+str(binding.pack)
		var pack=ResourceLoader.load(filename)
		ck(pack is PackedScene and FileAccess.get_sha256(filename)==bounds[asset].pack_sha256,"Existing exact original GLB pack checksum")
		if not pack is PackedScene:continue
		var model=pack.instantiate();var mesh:=mesh_named(model,asset+"_R1")
		ck(mesh!=null and mesh.get_aabb().size.y>0.0,"Actual original R1 geometry")
		if mesh!=null:
			tested_meshes+=1
			var motion:=Motion.new();var wind_mesh:=motion.build_mesh(mesh,binding)
			motion.update_weather(wind_mesh,{"wind_m_s":17.0,"wind_bearing_rad":1.2},9.0)
			var animated:=false
			for i in range(wind_mesh.get_surface_count()):
				var mat=wind_mesh.surface_get_material(i)
				if mat is ShaderMaterial and float(mat.get_shader_parameter("wind_m_s"))==17.0 and float(mat.get_shader_parameter("visual_seconds"))==9.0:animated=true
			ck(animated,"Real existing wind shader applied")
		for stage in binding.states:
			var sm:=mesh_named(model,asset+"_"+stage)
			ck(sm!=null and sm.get_surface_count()>0,"Actual imported lifecycle state "+str(stage));tested_meshes+=1
		model.free()
	print("RAW_STOCK6_QA checks=",checks," failures=",failures," old_rows=",previous_count," rev5_rows=",rev5_count," new_rows=",new_count," prior_admission=",admitted," meshes=",tested_meshes," stock=",s.production.inventory_snapshot())
	s.close_site_clearance();old_session.close_site_clearance();quit(1 if failures else 0)
