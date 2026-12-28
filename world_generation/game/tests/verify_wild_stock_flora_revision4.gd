extends "res://game/tests/verify_regional_flora_revision3.gd"
## New exact wild resources in real procedural regions, never fixture stock.
const CONTRACT4="e67b4846bc36ef6b31e4f5174d090155dc258585df90cbca769cf98dc53e757d"
const REV3_FIXTURE="res://tests/fixtures/flora_revision3_progressed.json"
const REV3_FIXTURE_SHA="b8ddffaaa5bdb1af253be5356751a2b51e27b5f7a8495c367feb94715fc836c9"
const WILD_RES={
	"PLT-000006":["blueberry","edible",18,730],
	"PLT-000012":["bilberry","edible",18,730],
	"PLT-000013":["lingonberry","edible",18,730],
	"PLT-000014":["cloudberry","edible",12,100],
	"PLT-000015":["mulberry","edible",36,2920],
	"PLT-000030":["walnut","edible",36,12775],
	"PLT-000032":["hickory_nut","edible",36,16425],
	"PLT-000033":["pecan","edible",36,9125],
	"PLT-000161":["teak_log","wood",240,10950],
	"PLT-000162":["mahogany_log","wood",240,18250]
}
const WILD_LOCS={
	1234567:[["PLT-000014",20369490,39987667,-1.20544976476918,-1.13411494794592],["PLT-000013",24367795,46633824,-1.13373629539629,-1.16553087448181],["PLT-000012",32586938,170578140,-0.98631792741253,2.40331837999619],["PLT-000006",41953366,19752133,-0.81832195063156,-2.62322986574748],["PLT-000032",45429327,21538001,-0.75597718859494,-2.61066349513312],["PLT-000030",46643003,21194731,-0.73420878745336,-2.62951305105466],["PLT-000015",51000069,25399270,-0.65606059092492,-2.56668119798286],["PLT-000161",64268809,136539991,-0.41807280885046,-0.4618141200777],["PLT-000162",65965834,305023689,-0.38763506049161,2.76774312781261],["PLT-000033",108949473,293537530,0.38331828976109,2.53526536814427]],
	-987654321:[["PLT-000014",20369494,107697630,-1.20544976476918,2.26508830323824],["PLT-000013",24367793,46633819,-1.13373629539629,-1.16553087448181],["PLT-000012",32586937,170578155,-0.98631792741253,2.40331837999619],["PLT-000006",41953366,19752133,-0.81832195063156,-2.62322986574748],["PLT-000032",45429330,21028219,-0.75597718859494,-2.62322986574748],["PLT-000030",46642994,21194730,-0.73420878745336,-2.62951305105466],["PLT-000015",50434951,23547346,-0.66619619886949,-2.60438030982594],["PLT-000161",64268807,136860131,-0.41807280885046,-0.45553093477052],["PLT-000162",67165083,140486783,-0.36612504540476,-0.44296456415616],["PLT-000033",101205724,97381183,0.24442659154656,-1.34145985512178]]
}
func run()->void:
	ck(World.flora_contract(1)=="d0916f62162b8569b3926e49deb82ee3ecf298a7995ca25dc5b3f578d7f8232f" and World.flora_contract(2)==CONTRACT2 and World.flora_contract(3)==CONTRACT3 and World.flora_contract(4)==CONTRACT4,"Exact immutable predecessor contracts")
	ck(not World.new().new_world(World.SEED,4) and not World.new().new_world(SEED_OLD,8),"Reference and unknown revision rejected")
	ck(World.saved_flora_revision({"flora_revision":4.1,"flora_contract":CONTRACT4},SEED_OLD)==-1 and World.saved_flora_revision({"flora_revision":4,"flora_contract":CONTRACT3},SEED_OLD)==-1,"Malformed revision and incompatible contract rejected")
	var w
	var prior
	var sources:Dictionary={}
	var previous_count:=0;var new_count:=0;var rev3_count:=0
	for seed in WILD_LOCS:
		var old=World.new();var new=World.new()
		ck(old.new_world(seed,3) and new.new_world(seed,4),"Actual shared signed seed worlds")
		ck(old.atlas_hash()==new.atlas_hash() and old.environment_hash()==new.environment_hash(),"Exact unchanged physical geography")
		var seen_species:Dictionary={}
		for loc:Array in WILD_LOCS[seed]:
			var asset:String=loc[0]
			var id:="PLANT:%s:%s:%s"%[seed,loc[1],loc[2]]
			var a:=by_id(rows_at(old,loc[3],loc[4]));var b:=by_id(rows_at(new,loc[3],loc[4]))
			for past in a:
				ck(b.has(past) and a[past]==b[past],"Prior exact source equality")
				previous_count+=1
				if a[past].get("supplemental_revision",0)==3:rev3_count+=1
			for extra in b:
				if a.has(extra):continue
				var row:Dictionary=b[extra]
				var ix:=str(extra).split(":");var sample:Dictionary=new.sample(row.lat,row.lon,180)
				ck(row.get("supplemental_revision",0)==4 and WILD_RES.has(row.asset) and int(row.asset.substr(4)) in new.habitat.wild_stock_flora_eligible(sample,row.lat),"Every new row is exact eligible species")
				ck(old.natural_plant_number(int(ix[2]),int(ix[3]),sample,row.lat)==0 and new.plant_noise(int(ix[2]),int(ix[3]),0,437)<=.08,"Prior empty slot and bounded rev4 gate")
				new_count+=1
			ck(b.has(id) and not a.has(id) and b.get(id,{}).get("asset")==asset,"Exact actual pinned source in signed seed geography")
			if not b.has(id):quit(1);return
			var item:Dictionary=b[id]
			var actual:Dictionary=new.sample(item.lat,item.lon,180)
			for erroneous in [{"water":"river"},{"salinity":"marine"},{"fictional_terrain":true},{"landform_id":8},{"biome":6},{"soil_type":"bare rock"},{"height":9000.0},{"moisture":.01},{"moisture":.99},{"soil_fertility":0.0},{"climate":{"annual_temperature_c":-90.0}},{"climate":{"annual_temperature_c":75.0}}]:
				var invalid:=actual.duplicate(true);invalid.merge(erroneous,true)
				ck(int(asset.substr(4)) not in new.habitat.wild_stock_flora_eligible(invalid,item.lat),"Reject wrong habitat "+asset+" "+str(erroneous))
			var rebased:=by_id(rows_at(new,item.lat,item.lon))
			ck(rebased.has(id) and rebased[id].asset==asset and rebased[id].lat==item.lat and rebased[id].lon==item.lon,"Stable ID under rebase")
			if asset=="PLT-000033":ck(actual.landform_id==23 and actual.freshwater_distance_m<450 and actual.water=="none","Pecan genuine drained river-valley geography")
			seen_species[asset]=true
			print("WILD4_SOURCE ",id," ",asset," ",actual.landform_id," ",actual.soil_type)
			if seed==SEED_OLD:sources[asset]=item
		ck(seen_species.size()==WILD_RES.size(),"Every 10 actual species in signed seed example")
		if seed==SEED_OLD:w=new;prior=old
	ck(previous_count>0 and rev3_count>0 and new_count>=20,"Nonempty comparisons including actual rev3 rows present")
	var geo:="user://wild4_geo.json"
	ck(w.save_geography(geo)==OK,"Rev4 geography descriptor")
	var reread=World.new()
	ck(reread.load_geography(geo) and reread.flora_revision()==4 and reread.atlas_hash()==w.atlas_hash() and reread.environment_hash()==w.environment_hash(),"Actual geography restore exact revision and hashes")
	reread=null
	# Existing automatic region bounds and deterministic historical priority.
	var previous_ecology=Ecology.new();var current_ecology=Ecology.new()
	ck(previous_ecology.initialize(prior,Plants.new(prior.world_seed)) and current_ecology.initialize(w,Plants.new(w.world_seed)),"Actual paired ecology")
	var anchor:Dictionary=sources["PLT-000015"]
	ck(previous_ecology.activate_region(anchor.lat,anchor.lon)==current_ecology.activate_region(anchor.lat,anchor.lon),"Actual region initialization")
	var admitted:=0
	for key in previous_ecology.patches:
		var earlier:Array=previous_ecology.patches[key].plant_ids;var later:Array=current_ecology.patches[key].plant_ids
		ck(later.slice(0,earlier.size())==earlier and later.size()<=current_ecology.MAX_PLANT_SOURCES,"Exact prior admission prefix with bounded candidates")
		admitted+=earlier.size()
	ck(admitted>0,"Prior actual ecology nonempty")
	previous_ecology=null;current_ecology=null
	# Exact real prior committed save with nonempty gathered and felled resources.
	ck(FileAccess.get_sha256(REV3_FIXTURE)==REV3_FIXTURE_SHA,"Original rev3 actual progressed fixture bytes")
	var old_path:="user://wild4_prior.json";remove_file(old_path);remove_file(old_path+".prev")
	ck(DirAccess.copy_absolute(ProjectSettings.globalize_path(REV3_FIXTURE),ProjectSettings.globalize_path(old_path))==OK and metadata(old_path,prior)==3,"Real recent revision3 file metadata")
	var old_session=Session.new();ck(old_session.configure(prior),"Prior session")
	var earlier_state:Dictionary=old_session.restore_file(old_path)
	ck(not earlier_state.is_empty() and old_session.production.available("jackfruit")==10 and old_session.production.available("chestnut_log")==240 and old_session.production.available("stone_pine_log")==240 and old_session.construction.current_day()==1,"Actual prior ownership and calendar preserved")
	if earlier_state.is_empty():quit(1);return
	ck(old_session.save(earlier_state.ecology,old_path,earlier_state.view) and metadata(old_path,prior)==3 and FileAccess.get_sha256(old_path+".prev")==REV3_FIXTURE_SHA,"No rewrite of exact prior saved plant profile")
	var e=Ecology.new();var p=Plants.new(w.world_seed);var s=Session.new()
	ck(e.initialize(w,p) and s.configure(w) and s.ensure_gathering(e) and s.production.inventory_snapshot().is_empty(),"Actual new independent owner")
	ck(s.restore_file(old_path).is_empty() and s.save_status.current=="world_mismatch","No implicit old→new migration")
	# Genuine sources, finite receipts, fruit-only mapping never grants wood.
	for asset in WILD_RES:
		var row:Dictionary=sources[asset];var definition:Array=WILD_RES[asset]
		var distant:Array[float]=w.geodesic(row.lat,row.lon,500,0)
		ck(not s.gather_plant(e,row,definition[1],distant[0],distant[1]).ok,"Remote source denied")
		var forged:=row.duplicate(true);forged.asset="PLT-000001"
		ck(not s.gathering.register_candidate(forged,row.lat,row.lon,true),"Forged exact identity denied")
		ck(not old_session.gathering.register_candidate(row,row.lat,row.lon,true),"Prior revision cannot instantiate new source")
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
	# Seasonal adapter on genuine source home samples (weather inputs controlled
	# only in these validation queries, no artificial stock or persisted climate).
	for asset in ["PLT-000006","PLT-000012","PLT-000013","PLT-000014"]:
		var row:Dictionary=sources[asset];var sample:Dictionary=w.sample(row.lat,row.lon,180)
		sample.climate.merge({"temperature_c":-20.0,"daylight_hours":4.0,"season_slot":3,"freeze":true,"drought":false},true)
		var cold:Dictionary=e.plant_habitat_for_weather(asset,sample)
		ck(cold.suitable and not cold.growth_active and cold.dormant_survival,"Hardy berry winter dormant instead of instant cold death")
		sample.climate.merge({"temperature_c":15.0,"daylight_hours":12.0,"season_slot":1,"freeze":false,"drought":false},true)
		ck(e.plant_habitat_for_weather(asset,sample).growth_active,"Suitable growing season")
		sample.climate.drought=true
		ck(not e.plant_habitat_for_weather(asset,sample).growth_active,"Drought pauses growth")
	for asset in ["PLT-000161","PLT-000162"]:
		var row:Dictionary=sources[asset];var sample:Dictionary=w.sample(row.lat,row.lon,180)
		sample.climate.merge({"temperature_c":-5.0,"daylight_hours":12.0,"freeze":true},true)
		ck(not e.plant_habitat_for_weather(asset,sample).suitable and not e.plant_habitat_for_weather(asset,sample).growth_active,"Tropical species freezing stress")
	day_to(e,s,1)
	for asset in WILD_RES:
		var row:Dictionary=sources[asset];var definition:Array=WILD_RES[asset];var tree:Dictionary=p.view(row.id)
		if definition[1]=="edible":ck(int(tree.edible)>=0 and int(tree.edible)<=p.profiles[asset].edible_regen_units and s.production.available(definition[0])==definition[2],"Actual weather day stock regeneration bounded, no player stock grant")
		else:ck(tree.stage=="felled" and tree.wood==0,"No instant mature timber regeneration")
	var save:="user://wild4_session.json";remove_file(save);remove_file(save+".prev")
	ck(s.save(e,save,{"lat":anchor.lat,"lon":anchor.lon,"zoom":80.0}) and metadata(save,w)==4 and s.production.audit().valid,"Actual conserved rev4 save")
	ck(old_session.restore_file(save).is_empty() and old_session.save_status.current=="world_mismatch","Prior world rejects new revision")
	var restored:Dictionary=s.restore_file(save)
	ck(not restored.is_empty() and s.production.audit().valid and restored.ecology.plants.snapshot()==p.snapshot(),"Exact persisted biology and transactions")
	if restored.is_empty():quit(1);return
	for asset in WILD_RES:ck(s.production.available(WILD_RES[asset][0])==WILD_RES[asset][2],"Persisted exact acquired stock")
	# Actual saved plants advanced separately under held suitable climate to
	# show multi-season lifecycle without fabricating a full real weather run.
	var growth=Plants.new(w.world_seed)
	ck(growth.restore(restored.ecology.plants.snapshot()),"Detach genuine restored biological records")
	for asset in WILD_RES:
		var item:Dictionary=sources[asset];var state:Dictionary=growth.view(item.id)
		ck(growth.update_habitat(item.id,{"temperature_c":state.home.temperature,"humidity":state.home.moisture,"water":"none","growth_active":true}),"Held suitable home conditions for detached growth only")
	var start:int=growth.clock
	advance_plants(growth,start+28)
	for asset in ["PLT-000161","PLT-000162"]:ck(growth.view(sources[asset].id).stage=="felled" and growth.view(sources[asset].id).wood==0,"Felled timber remains finite before seed delay")
	# Felling occurred at day0, clock was1 at restore. Day30 seed, then
	# 28 suitable days to seedling, and exact mature growth periods.
	advance_plants(growth,30)
	for asset in ["PLT-000161","PLT-000162"]:ck(growth.view(sources[asset].id).stage=="seed" and growth.view(sources[asset].id).generation==1,"Natural local seed-bank delay exact")
	advance_plants(growth,58)
	for asset in ["PLT-000161","PLT-000162"]:ck(growth.view(sources[asset].id).stage=="seedling" and growth.view(sources[asset].id).wood==0,"No wood at germinated stage")
	# Natural senescence of the existing cloudberry is observed, then exact
	# local seed delay/germination/maturity; no player planting API involved.
	var cloud:Dictionary=sources["PLT-000014"]
	var death_day:int=int(growth.profiles[cloud.asset].lifespan_days)-int(growth.profiles[cloud.asset].growth_ticks)
	advance_plants(growth,death_day)
	ck(growth.view(cloud.id).stage=="dead" and growth.view(cloud.id).edible==0,"Natural herb lifespan elapsed")
	advance_plants(growth,death_day+14)
	ck(growth.view(cloud.id).stage=="seed" and growth.view(cloud.id).generation==1,"Natural cloudberry local seed delay")
	advance_plants(growth,death_day+24)
	ck(growth.view(cloud.id).stage=="seedling" and growth.view(cloud.id).edible==0,"Exact germination delay")
	advance_plants(growth,death_day+113)
	ck(growth.view(cloud.id).stage=="seedling" and growth.view(cloud.id).edible==0,"No premature berry")
	advance_plants(growth,death_day+114)
	ck(growth.view(cloud.id).stage=="mature" and growth.view(cloud.id).edible==0,"One hundred suitable growth days before mature")
	advance_plants(growth,death_day+115)
	ck(growth.view(cloud.id).edible==1,"New mature berry regenerates bounded stock")
	for asset in ["PLT-000161","PLT-000162"]:
		var item:Dictionary=sources[asset];var maturity:int=WILD_RES[asset][3]
		advance_plants(growth,30+maturity-1)
		ck(growth.view(item.id).stage=="seedling" and growth.view(item.id).wood==0,"No premature timber stock")
		advance_plants(growth,30+maturity)
		ck(growth.view(item.id).stage=="mature" and growth.view(item.id).wood==240,"Exact multiyear mature timber")
	# Existing original model/state/LOD and wind shader on real imports.
	var bindings:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))
	var bounds:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/site_vegetation_bounds.json")).models
	var tested_meshes:=0
	for asset in WILD_RES:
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
	print("WILD_STOCK4_QA checks=",checks," failures=",failures," old_rows=",previous_count," rev3_rows=",rev3_count," new_rows=",new_count," prior_admission=",admitted," meshes=",tested_meshes," stock=",s.production.inventory_snapshot())
	s.close_site_clearance();old_session.close_site_clearance();quit(1 if failures else 0)
