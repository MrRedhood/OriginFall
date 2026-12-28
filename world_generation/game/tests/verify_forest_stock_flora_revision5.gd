extends "res://game/tests/verify_wild_stock_flora_revision4.gd"
## New exact wild resources in real procedural regions, never fixture stock.
const CONTRACT5="ffbb97147479ccd5cdc313fa9626885c231bd5cb46871cddfd4c11a7eb6327be"
const REV4_FIXTURE="res://tests/fixtures/flora_revision4_progressed.json"
const REV4_FIXTURE_SHA="1ddbbac18ea6d60cc792db57be47cf76ba8f83ae5b9011be162ffb5b2784ae29"
const FOREST_RES={
	"PLT-000016":["wild_fig","edible",36,2555],
	"PLT-000019":["tamarind_pod","edible",36,5475],
	"PLT-000024":["passion_fruit","edible",12,730],
	"PLT-000036":["brazil_nut","edible",36,10950],
	"PLT-000038":["macadamia_nut","edible",36,4380],
	"PLT-000169":["ebony_log","wood",240,21900],
	"PLT-000193":["sequoia_log","wood",240,36500]
}
const FOREST_LOCS={
	1234567:[["PLT-000193",45122026,101043299,-0.76148905274763,-0.63774330867873],["PLT-000024",60298129,19016330,-0.48929077801412,-2.75517675719825],["PLT-000016",63042552,138025336,-0.44006690884353,-0.40526545231308],["PLT-000038",63042545,298077678,-0.44006690884353,2.76774312781261],["PLT-000019",64268810,136539992,-0.41807280885046,-0.4618141200777],["PLT-000169",66206490,305233512,-0.38331828976109,2.76145994250543],["PLT-000036",66446772,306086619,-0.37900902069595,2.76774312781261]],
	-987654321:[["PLT-000193",46942694,107531462,-0.72883358640187,-0.55606189968539],["PLT-000024",60298131,19016322,-0.48929077801412,-2.75517675719825],["PLT-000016",63042550,138025334,-0.44006690884353,-0.40526545231308],["PLT-000038",63042548,139293077,-0.44006690884353,-0.38013271108437],["PLT-000019",64268810,136860144,-0.41807280885046,-0.45553093477052],["PLT-000169",67165084,140486800,-0.36612504540476,-0.44296456415616],["PLT-000036",67403752,140388462,-0.3618446125507,-0.44924774946334]]
}
func run()->void:
	ck(World.flora_contract(1)=="d0916f62162b8569b3926e49deb82ee3ecf298a7995ca25dc5b3f578d7f8232f" and World.flora_contract(2)==CONTRACT2 and World.flora_contract(3)==CONTRACT3 and World.flora_contract(4)==CONTRACT4 and World.flora_contract(5)==CONTRACT5,"Exact immutable predecessor contracts")
	ck(not World.new().new_world(World.SEED,5) and not World.new().new_world(SEED_OLD,6),"Reference and unknown revision rejected")
	ck(World.saved_flora_revision({"flora_revision":5.1,"flora_contract":CONTRACT5},SEED_OLD)==-1 and World.saved_flora_revision({"flora_revision":5,"flora_contract":CONTRACT4},SEED_OLD)==-1,"Malformed revision and incompatible contract rejected")
	var w
	var prior
	var sources:Dictionary={}
	var previous_count:=0;var new_count:=0;var rev4_count:=0
	for seed in FOREST_LOCS:
		var old=World.new();var new=World.new()
		ck(old.new_world(seed,4) and new.new_world(seed,5),"Actual shared signed seed worlds")
		ck(old.atlas_hash()==new.atlas_hash() and old.environment_hash()==new.environment_hash(),"Exact unchanged physical geography")
		var seen_species:Dictionary={}
		for loc:Array in FOREST_LOCS[seed]:
			var asset:String=loc[0]
			var id:="PLANT:%s:%s:%s"%[seed,loc[1],loc[2]]
			var a:=by_id(rows_at(old,loc[3],loc[4]));var b:=by_id(rows_at(new,loc[3],loc[4]))
			for past in a:
				ck(b.has(past) and a[past]==b[past],"Prior exact source equality")
				previous_count+=1
				if a[past].get("supplemental_revision",0)==4:rev4_count+=1
			for extra in b:
				if a.has(extra):continue
				var row:Dictionary=b[extra]
				var ix:=str(extra).split(":");var sample:Dictionary=new.sample(row.lat,row.lon,180)
				ck(row.get("supplemental_revision",0)==5 and FOREST_RES.has(row.asset) and int(row.asset.substr(4)) in new.habitat.forest_stock_flora_eligible(sample,row.lat),"Every new row is exact eligible species")
				ck(old.natural_plant_number(int(ix[2]),int(ix[3]),sample,row.lat)==0 and new.plant_noise(int(ix[2]),int(ix[3]),0,439)<=.07,"Prior empty slot and bounded rev5 gate")
				new_count+=1
			ck(b.has(id) and not a.has(id) and b.get(id,{}).get("asset")==asset,"Exact actual pinned source in signed seed geography")
			if not b.has(id):quit(1);return
			var item:Dictionary=b[id]
			var actual:Dictionary=new.sample(item.lat,item.lon,180)
			for erroneous in [{"water":"river"},{"salinity":"marine"},{"fictional_terrain":true},{"landform_id":8},{"biome":6},{"soil_type":"bare rock"},{"height":9000.0},{"moisture":.01},{"moisture":.99},{"soil_fertility":0.0},{"climate":{"annual_temperature_c":-90.0}},{"climate":{"annual_temperature_c":75.0}}]:
				var invalid:=actual.duplicate(true);invalid.merge(erroneous,true)
				ck(int(asset.substr(4)) not in new.habitat.forest_stock_flora_eligible(invalid,item.lat),"Reject wrong habitat "+asset+" "+str(erroneous))
			var rebased:=by_id(rows_at(new,item.lat,item.lon))
			ck(rebased.has(id) and rebased[id].asset==asset and rebased[id].lat==item.lat and rebased[id].lon==item.lon,"Stable ID under rebase")
			if asset in ["PLT-000024","PLT-000036","PLT-000038","PLT-000169","PLT-000193"]:
				var no_forest:=actual.duplicate(true);no_forest.forest_id=0
				ck(actual.forest_id>0 and int(asset.substr(4)) not in new.habitat.forest_stock_flora_eligible(no_forest,item.lat),"Exact named forest habitat, forest absence rejected")
			if asset=="PLT-000193":
				var low:=actual.duplicate(true);low.height=100.0
				ck(actual.height>=1100.0 and actual.height<=2600.0 and 193 not in new.habitat.forest_stock_flora_eligible(low,item.lat),"Sequoia actual elevation and reject lowland")

			seen_species[asset]=true
			print("FOREST5_SOURCE ",id," ",asset," ",actual.landform_id," ",actual.soil_type)
			if seed==SEED_OLD:sources[asset]=item
		ck(seen_species.size()==FOREST_RES.size(),"Every seven actual species in signed seed example")
		if seed==SEED_OLD:w=new;prior=old
	ck(previous_count>0 and rev4_count>0 and new_count>=14,"Nonempty comparisons including actual rev4 rows present")
	var geo:="user://forest5_geo.json"
	ck(w.save_geography(geo)==OK,"Rev5 geography descriptor")
	var reread=World.new()
	ck(reread.load_geography(geo) and reread.flora_revision()==5 and reread.atlas_hash()==w.atlas_hash() and reread.environment_hash()==w.environment_hash(),"Actual geography restore exact revision and hashes")
	reread=null
	# Existing automatic region bounds and deterministic historical priority.
	var previous_ecology=Ecology.new();var current_ecology=Ecology.new()
	ck(previous_ecology.initialize(prior,Plants.new(prior.world_seed)) and current_ecology.initialize(w,Plants.new(w.world_seed)),"Actual paired ecology")
	var anchor:Dictionary=sources["PLT-000038"]
	ck(previous_ecology.activate_region(anchor.lat,anchor.lon)==current_ecology.activate_region(anchor.lat,anchor.lon),"Actual region initialization")
	var admitted:=0
	for key in previous_ecology.patches:
		var earlier:Array=previous_ecology.patches[key].plant_ids;var later:Array=current_ecology.patches[key].plant_ids
		ck(later.slice(0,earlier.size())==earlier and later.size()<=current_ecology.MAX_PLANT_SOURCES,"Exact prior admission prefix with bounded candidates")
		admitted+=earlier.size()
	ck(admitted>0,"Prior actual ecology nonempty")
	previous_ecology=null;current_ecology=null
	# Exact real prior committed save with nonempty gathered and felled resources.
	ck(FileAccess.get_sha256(REV4_FIXTURE)==REV4_FIXTURE_SHA,"Original rev4 actual progressed fixture bytes")
	var old_path:="user://forest5_prior.json";remove_file(old_path);remove_file(old_path+".prev")
	ck(DirAccess.copy_absolute(ProjectSettings.globalize_path(REV4_FIXTURE),ProjectSettings.globalize_path(old_path))==OK and metadata(old_path,prior)==4,"Real recent revision4 file metadata")
	var old_session=Session.new();ck(old_session.configure(prior),"Prior session")
	var earlier_state:Dictionary=old_session.restore_file(old_path)
	ck(not earlier_state.is_empty() and old_session.production.available("blueberry")==18 and old_session.production.available("cloudberry")==12 and old_session.production.available("teak_log")==240 and old_session.production.available("mahogany_log")==240 and old_session.construction.current_day()==1,"Actual prior ownership and calendar preserved")
	if earlier_state.is_empty():quit(1);return
	ck(old_session.save(earlier_state.ecology,old_path,earlier_state.view) and metadata(old_path,prior)==4 and FileAccess.get_sha256(old_path+".prev")==REV4_FIXTURE_SHA,"No rewrite of exact prior saved plant profile")
	var e=Ecology.new();var p=Plants.new(w.world_seed);var s=Session.new()
	ck(e.initialize(w,p) and s.configure(w) and s.ensure_gathering(e) and s.production.inventory_snapshot().is_empty(),"Actual new independent owner")
	ck(s.restore_file(old_path).is_empty() and s.save_status.current=="world_mismatch","No implicit old→new migration")
	# Genuine sources, finite receipts, fruit-only mapping never grants wood.
	for asset in FOREST_RES:
		var row:Dictionary=sources[asset];var definition:Array=FOREST_RES[asset]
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
	# Actual climate adapter under controlled weather queries, not stock injection.
	for asset in ["PLT-000016","PLT-000019","PLT-000024","PLT-000036","PLT-000038","PLT-000169"]:
		var row:Dictionary=sources[asset];var sample:Dictionary=w.sample(row.lat,row.lon,180)
		sample.climate.merge({"temperature_c":-5.0,"daylight_hours":12.0,"freeze":true,"drought":false},true)
		ck(not e.plant_habitat_for_weather(asset,sample).suitable and not e.plant_habitat_for_weather(asset,sample).growth_active,"Tropical species freezing stress")
		sample.climate.merge({"temperature_c":22.0,"daylight_hours":12.0,"freeze":false,"drought":false,"season_slot":4},true)
		ck(e.plant_habitat_for_weather(asset,sample).growth_active,"Suitable warm humid growth")
		sample.climate.drought=true
		ck(not e.plant_habitat_for_weather(asset,sample).growth_active,"Drought pauses tropical expansion")
	for asset in ["PLT-000193"]:
		var row:Dictionary=sources[asset];var sample:Dictionary=w.sample(row.lat,row.lon,180)
		sample.climate.merge({"temperature_c":-10.0,"daylight_hours":4.0,"season_slot":3,"freeze":true,"drought":false},true)
		var cold:Dictionary=e.plant_habitat_for_weather(asset,sample)
		ck(cold.suitable and not cold.growth_active and cold.dormant_survival,"Evergreen giant survives ordinary dormant cold")
	day_to(e,s,1)
	for asset in FOREST_RES:
		var row:Dictionary=sources[asset];var definition:Array=FOREST_RES[asset];var tree:Dictionary=p.view(row.id)
		if definition[1]=="edible":ck(int(tree.edible)>=0 and int(tree.edible)<=p.profiles[asset].edible_regen_units and s.production.available(definition[0])==definition[2],"Actual weather day stock regeneration bounded, no player stock grant")
		else:ck(tree.stage=="felled" and tree.wood==0,"No instant mature timber regeneration")
	var save:="user://forest5_session.json";remove_file(save);remove_file(save+".prev")
	ck(s.save(e,save,{"lat":anchor.lat,"lon":anchor.lon,"zoom":80.0}) and metadata(save,w)==5 and s.production.audit().valid,"Actual conserved rev5 save")
	ck(old_session.restore_file(save).is_empty() and old_session.save_status.current=="world_mismatch","Prior world rejects new revision")
	var restored:Dictionary=s.restore_file(save)
	ck(not restored.is_empty() and s.production.audit().valid and restored.ecology.plants.snapshot()==p.snapshot(),"Exact persisted biology and transactions")
	if restored.is_empty():quit(1);return
	for asset in FOREST_RES:ck(s.production.available(FOREST_RES[asset][0])==FOREST_RES[asset][2],"Persisted exact acquired stock")
	# Actual saved plants advanced separately under held suitable climate to
	# show multi-season lifecycle without fabricating a full real weather run.
	var growth=Plants.new(w.world_seed)
	ck(growth.restore(restored.ecology.plants.snapshot()),"Detach genuine restored biological records")
	for asset in FOREST_RES:
		var item:Dictionary=sources[asset];var state:Dictionary=growth.view(item.id)
		ck(growth.update_habitat(item.id,{"temperature_c":state.home.temperature,"humidity":state.home.moisture,"water":"none","growth_active":true}),"Held suitable home conditions for detached growth only")
	var start:int=growth.clock
	advance_plants(growth,start+28)
	for asset in ["PLT-000169","PLT-000193"]:ck(growth.view(sources[asset].id).stage=="felled" and growth.view(sources[asset].id).wood==0,"Felled timber remains finite before seed delay")
	# Felling occurred at day0, clock was1 at restore. Day30 seed, then
	# 28 suitable days to seedling, and exact mature growth periods.
	advance_plants(growth,30)
	for asset in ["PLT-000169","PLT-000193"]:ck(growth.view(sources[asset].id).stage=="seed" and growth.view(sources[asset].id).generation==1,"Natural local seed-bank delay exact")
	advance_plants(growth,58)
	for asset in ["PLT-000169","PLT-000193"]:ck(growth.view(sources[asset].id).stage=="seedling" and growth.view(sources[asset].id).wood==0,"No wood at germinated stage")
	# Natural senescence of the genuine passion vine, seed delay, germination,
	# and long growth; no simulated new player planting or intervention.
	var vine:Dictionary=sources["PLT-000024"]
	var death_day:int=int(growth.profiles[vine.asset].lifespan_days)-int(growth.profiles[vine.asset].growth_ticks)
	advance_plants(growth,death_day)
	ck(growth.view(vine.id).stage=="dead" and growth.view(vine.id).edible==0,"Natural short-lived vine lifespan elapsed")
	advance_plants(growth,death_day+14)
	ck(growth.view(vine.id).stage=="seed" and growth.view(vine.id).generation==1,"Natural vine local seed delay")
	advance_plants(growth,death_day+24)
	ck(growth.view(vine.id).stage=="seedling" and growth.view(vine.id).edible==0,"Exact germination delay")
	advance_plants(growth,death_day+743)
	ck(growth.view(vine.id).stage=="seedling" and growth.view(vine.id).edible==0,"No premature fruit")
	advance_plants(growth,death_day+744)
	ck(growth.view(vine.id).stage=="mature" and growth.view(vine.id).edible==0,"730 suitable growth days before mature")
	advance_plants(growth,death_day+745)
	ck(growth.view(vine.id).edible==1,"New mature vine regenerates bounded fruit stock")
	for asset in ["PLT-000169","PLT-000193"]:
		var item:Dictionary=sources[asset];var maturity:int=FOREST_RES[asset][3]
		advance_plants(growth,30+maturity-1)
		ck(growth.view(item.id).stage=="seedling" and growth.view(item.id).wood==0,"No premature timber stock")
		advance_plants(growth,30+maturity)
		ck(growth.view(item.id).stage=="mature" and growth.view(item.id).wood==240,"Exact multiyear mature timber")
	# Existing original model/state/LOD and wind shader on real imports.
	var bindings:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))
	var bounds:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/site_vegetation_bounds.json")).models
	var tested_meshes:=0
	for asset in FOREST_RES:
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
	print("FOREST_STOCK5_QA checks=",checks," failures=",failures," old_rows=",previous_count," rev4_rows=",rev4_count," new_rows=",new_count," prior_admission=",admitted," meshes=",tested_meshes," stock=",s.production.inventory_snapshot())
	s.close_site_clearance();old_session.close_site_clearance();quit(1 if failures else 0)
