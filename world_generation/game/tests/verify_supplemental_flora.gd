extends "res://game/tests/verify_stone_age_bootstrap.gd"
## Exact old reference and generated-world comparison, finite sources,
## suitable/prohibited habitat gates, real revisioned save and recovery.
const SEED_OLD=1234567
const FIXTURE="res://tests/fixtures/flora_revision0_progressed.json"
const FIXTURE_SHA="6338a080d6a5f0225a190030aaf27452cd0399d4bf59af40c84ce436ef5e04d6"
const SUPPLEMENT_IDS=["PLT-000002","PLT-000003","PLT-000004","PLT-000005","PLT-000008","PLT-000011","PLT-000027","PLT-000041"]
const RESOURCE_IDS={"PLT-000002":"wild_pear","PLT-000003":"crabapple","PLT-000004":"blackberry","PLT-000005":"raspberry","PLT-000008":"wild_strawberry","PLT-000011":"rose_hip","PLT-000027":"hazelnut","PLT-000041":"dandelion_leaf"}
const REF_CASES=[
	[-0.66111840550861,-2.22110600608798,520,"84c18eb4eac936935a9846c5ec383f3f7e7cad489b8d5b3fda219a4b25ab606a"],
	[-0.48476457217222,-2.10800875924686,138,"b46820822f42377e8bdff7ced00bcb60ec02c12667004e568bee7e201020bfd5"],
	[-0.33630356072501,-0.94561947829125,502,"eecc1dec27d8f5c09106c43b3b79b38ffc389afcb7f5d61d2e0e149da04da182"],
	[0.400622288398921,-3.107025395254,50,"75460aae38f69fe6572be17b0a9015fa937bae0a189ee914a924a84fd532415a"]
]
func rows_at(w,lat:float,lon:float)->Array:
	var view=w.render_snapshot();view.set_anchor(lat,lon)
	ck(view.flora_revision()==w.flora_revision() and view.reference_mode==w.reference_mode,"Read-only render copies exact flora revision")
	var result:Array=[]
	for z in range(-1,2):
		for x in range(-1,2):result.append_array(view.natural_instances(Vector2i(x,z),180))
	return result
func by_id(rows:Array)->Dictionary:
	var out:Dictionary={}
	for row in rows:
		ck(not out.has(row.id),"Unique stable row "+str(row.id))
		out[row.id]=row
	return out
func find_new(w,limit:int=SUPPLEMENT_IDS.size())->Dictionary:
	var found:Dictionary={};var tries:=0
	for i in range(w.environment.provinces.size()):
		if int(w.environment.provinces[i]) not in [1,2,6,23,39]:continue
		var ll:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH));var sample:Dictionary=w.sample(ll[0],ll[1],180)
		var candidates:Array[int]=w.habitat.supplemental_flora_eligible(sample,ll[0])
		if not candidates.any(func(number):return not found.has("PLT-%06d"%number)):continue
		var view=w.render_snapshot();view.set_anchor(ll[0],ll[1]);tries+=1
		for z in range(-1,2):
			for x in range(-1,2):
				for row in view.natural_instances(Vector2i(x,z),180):
					if row.get("supplemental",false) and not found.has(row.asset):found[row.asset]={"plant":row,"anchor":ll}
		if found.size()>=limit or tries>=256:break
	return found
func remove_file(path:String)->void:
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
func write_raw(path:String,value:String)->void:
	var f=FileAccess.open(path,FileAccess.WRITE)
	if f!=null:f.store_string(value);f.close()
func write_envelope(path:String,payload:Dictionary)->void:
	var text:=JSON.stringify(payload,"",true,true)
	write_raw(path,JSON.stringify({"sha256":text.sha256_text(),"payload":text}))
func metadata(path:String,w)->int:
	return Session.startup_flora_revision(path,int(w.world_seed),w.atlas_hash(),w.environment_hash())
func run()->void:
	var reference=World.new();ck(reference.load_atlas() and reference.flora_revision()==World.FLORA_LEGACY and reference.reference_mode,"Actual historical reference revision0")
	for sample in REF_CASES:
		var rows:=rows_at(reference,sample[0],sample[1])
		ck(rows.size()==sample[2] and JSON.stringify(rows,"",true,true).sha256_text()==sample[3] and not rows.any(func(row):return row.get("supplemental",false)),"Exact old reference natural row count/hash")
	ck(not World.new().new_world(World.SEED,World.FLORA_SUPPLEMENTAL),"Reference cannot opt into new flora")
	var legacy=World.new();var modern=World.new()
	ck(legacy.new_world(SEED_OLD,World.FLORA_LEGACY) and modern.new_world(SEED_OLD,World.FLORA_SUPPLEMENTAL),"Actual independently generated old/new revision worlds")
	ck(legacy.atlas_hash()==modern.atlas_hash() and legacy.environment_hash()==modern.environment_hash(),"Physical atlas/environment unchanged by flora revision")
	ck(legacy.flora_revision()==0 and modern.flora_revision()==1 and not legacy.reference_mode and not modern.reference_mode,"Explicit distinct flora revision")
	var found:=find_new(modern)
	ck(found.size()==SUPPLEMENT_IDS.size() and SUPPLEMENT_IDS.all(func(asset):return found.has(asset)),"All eight approved actual wild candidates occur "+str(found.keys()))
	if found.size()!=SUPPLEMENT_IDS.size():quit(1);return
	var count_new:=0;var count_primary:=0
	for asset in SUPPLEMENT_IDS:
		var row:Dictionary=found[asset].plant;var ll:Array=found[asset].anchor
		var a:=by_id(rows_at(legacy,ll[0],ll[1]));var b:=by_id(rows_at(modern,ll[0],ll[1]))
		for id in a:
			ck(b.has(id) and a[id]==b[id],"Exact primary legacy row unchanged "+str(id));count_primary+=1
		for id in b:
			if a.has(id):continue
			ck(bool(b[id].get("supplemental",false)) and b[id].asset in SUPPLEMENT_IDS,"Only approved additions in previous empty slots");count_new+=1
		ck(not a.has(row.id) and b.has(row.id),"Supplemental identity was absent in old world")
		var sample:Dictionary=modern.sample(row.lat,row.lon,180)
		ck(int(asset.substr(4)) in modern.habitat.supplemental_flora_eligible(sample,row.lat),"Actual habitat exact for "+asset)
		var rebased:=by_id(rows_at(modern,row.lat,row.lon))
		ck(rebased.has(row.id) and rebased[row.id].asset==row.asset and rebased[row.id].lat==row.lat and rebased[row.id].lon==row.lon and rebased[row.id].scale==row.scale,"Actual supplemental identity across rebase")
	ck(count_primary>0 and count_new>0,"Nonempty exact primary and supplemental comparison")
	var good_sample:Dictionary=modern.sample(found["PLT-000003"].plant.lat,found["PLT-000003"].plant.lon,180)
	var lat:float=found["PLT-000003"].plant.lat
	for change in [{"water":"river"},{"salinity":"marine"},{"fictional_terrain":true},{"landform_id":8},{"height":5000},{"moisture":0.03},{"moisture":0.99},{"climate":{"annual_temperature_c":-30}},{"climate":{"annual_temperature_c":45}},{"climate":{}}]:
		var bad:=good_sample.duplicate(true);bad.merge(change,true)
		ck(modern.habitat.supplemental_flora_eligible(bad,lat).is_empty(),"Prohibited habitat rejected "+str(change))
	# Individual habitat discrimination: an otherwise suitable open prairie
	# can support dandelion, not woodland-only pear/hazel/canes.
	var open_ground:=good_sample.duplicate(true)
	open_ground.merge({"landform_id":2,"height":100.0,"moisture":.50,"climate":{"annual_temperature_c":12.0}},true)
	ck(modern.habitat.supplemental_flora_eligible(open_ground,lat)==[41],"Only approved prairie dandelion, no woodland fruit trees or canes")
	var cool_wood:=open_ground.duplicate(true);cool_wood.landform_id=6;cool_wood.climate={"annual_temperature_c":2.5}
	var cool_candidates:Array[int]=modern.habitat.supplemental_flora_eligible(cool_wood,lat)
	ck(5 in cool_candidates and 2 not in cool_candidates and 27 not in cool_candidates,"Cool woodland supports raspberry, not warmer pear or hazel")
	# Also sample actual prohibited geography from the generated atlas, not
	# only synthetic climate mutations of a suitable source.
	for province in [8,14,32]:
		var target:Array=[]
		for cell in range(modern.environment.provinces.size()):
			if int(modern.environment.provinces[cell])!=province:continue
			var ll:Array=modern.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH))
			if int(modern.sample(ll[0],ll[1],180).landform_id)==province:target=ll;break
		ck(not target.is_empty(),"Actual prohibited province exists "+str(province))
		if not target.is_empty():ck(not rows_at(modern,target[0],target[1]).any(func(row):return row.get("supplemental",false)),"Actual prohibited terrain/ocean has no supplemental source "+str(province))
	# Automatic ecological admission preserves the complete legacy prefix
	# of each bounded patch; new rows may only fill spare slots.
	var prior_ecology=Ecology.new();var next_ecology=Ecology.new()
	ck(prior_ecology.initialize(legacy,Plants.new(legacy.world_seed)) and next_ecology.initialize(modern,Plants.new(modern.world_seed)),"Actual paired ecology owners")
	var origin:Array=found["PLT-000003"].anchor
	ck(prior_ecology.activate_region(origin[0],origin[1])==next_ecology.activate_region(origin[0],origin[1]),"Actual same active ecology region")
	var admitted:=0
	for k in prior_ecology.patches:
		var old_ids:Array=prior_ecology.patches[k].plant_ids
		var new_ids:Array=next_ecology.patches[k].plant_ids
		ck(new_ids.slice(0,old_ids.size())==old_ids and new_ids.size()<=next_ecology.MAX_PLANT_SOURCES,"Exact old automatic primary admission prefix "+str(k))
		admitted+=old_ids.size()
	ck(admitted>0,"Actual old primary ecology population admitted")
	prior_ecology=null;next_ecology=null
	# Exact old generated-world file from the frozen pre-feature implementation.
	ck(FileAccess.get_sha256(FIXTURE)==FIXTURE_SHA,"Authentic old implementation fixture hash")
	var path0:="user://flora_old_generated_test.json";remove_file(path0);remove_file(path0+".prev")
	ck(DirAccess.copy_absolute(ProjectSettings.globalize_path(FIXTURE),ProjectSettings.globalize_path(path0))==OK,"Copied exact old fixture")
	ck(metadata(path0,legacy)==0,"Old startup metadata selects revision0 before any owner")
	var old_session=Session.new();ck(old_session.configure(legacy),"Old revision owner")
	var restored_old:Dictionary=old_session.restore_file(path0)
	ck(not restored_old.is_empty() and old_session.construction.current_day()==6 and old_session.production.available("oak_log")==220,"Actual old progressed construction/inventory restored")
	if restored_old.is_empty():quit(1);return
	ck(old_session.production.job("BUILDJOB-00000001").status=="running","Old pending job preserved")
	day_to(restored_old.ecology,old_session,7)
	ck(old_session.production.job("BUILDJOB-00000001").status=="completed" and old_session.production.available("green_firewood")==8 and old_session.production.audit().valid,"Old job completes exactly once")
	ck(old_session.save(restored_old.ecology,path0,restored_old.view),"Old restored world remains schema4 and rotates previous")
	ck(Session._read_verified_payload(path0).data.schema==4 and not Session._read_verified_payload(path0).data.has("flora_revision") and FileAccess.get_sha256(path0+".prev")==FIXTURE_SHA,"Exact old schema and original predecessor retained")
	var wrong=Session.new();ck(wrong.configure(modern),"Other revision owner valid independently")
	ck(wrong.restore_file(path0).is_empty() and wrong.save_status.current=="world_mismatch" and not wrong.save_status.previous_available,"Same seed wrong flora revision cannot load or alter existing old world")
	# Genuine selected sources and exact stock receipts, no credits/fixtures.
	var e=Ecology.new();ck(e.initialize(modern,Plants.new(modern.world_seed)),"Ordinary revision1 ecology")
	var s=Session.new();ck(s.configure(modern) and s.ensure_gathering(e),"Ordinary revision1 workshop")
	ck(s.production.inventory_snapshot().is_empty(),"No initial revision1 stock")
	var before_sites:int=e.plant_locations.size()
	for asset in SUPPLEMENT_IDS:
		var row:Dictionary=found[asset].plant
		var expected:String=RESOURCE_IDS[asset]
		ck(not old_session.gathering.register_candidate(row,row.lat,row.lon,true),"Revision0 cannot materialize previously absent supplemental candidate")
		var fake:=row.duplicate(true);fake.asset="PLT-000001"
		ck(not s.gathering.register_candidate(fake,row.lat,row.lon,true),"Wrong species rejected at exact supplemental identity")
		var remote:Array[float]=modern.geodesic(row.lat,row.lon,500.0,0.0)
		ck(not s.gather_plant(e,row,"edible",remote[0],remote[1]).ok and s.production.available(expected)==0,"Unreachable real source gives no stock "+expected)
		var result:Dictionary=s.gather_plant(e,row,"edible",row.lat,row.lon)
		ck(result.ok and result.resource_id==expected and result.units>0 and s.production.available(expected)==result.units,"Actual ordinary finite supplemental food receipt "+expected)
		ck(s.gathering.receipts.size()==s.gather_serial,"Exact receipt sequence")
		ck(not s.gather_plant(e,row,"wood",row.lat,row.lon).ok and s.production.available(expected)==result.units,"No unsupported wood transfer from edible source")
		var assessment:Dictionary=s.site_clearance.assess(row.lat,row.lon,4,4,0)
		var obstructs:bool=assessment.obstructions.any(func(o):return o.id==row.id)
		var herb:bool=asset in ["PLT-000008","PLT-000041"]
		ck(assessment.ok and (not obstructs if herb else obstructs),"Actual supplemental measured geometry differentiates small herbs and standing woody plants "+asset)
	ck(e.plant_locations.size()==before_sites+SUPPLEMENT_IDS.size() and s.production.audit().valid,"Only eight actual source records; conserved stock")
	var path1:="user://flora_new_generated_test.json";remove_file(path1);remove_file(path1+".prev");remove_file(path1+".tmp");remove_file(path1+".corrupt."+"corrupt-current".sha256_text())
	var view:Dictionary={"lat":found["PLT-000003"].plant.lat,"lon":found["PLT-000003"].plant.lon,"zoom":80.0}
	ck(s.save(e,path1,view),"Revision1 actual supplemental save commit")
	var raw:Dictionary=Session._read_verified_payload(path1).data
	ck(raw.schema==Session.SUPPLEMENTAL_SCHEMA and raw.flora_revision==1 and raw.flora_contract==World.flora_contract(1) and raw.ecology.version==Ecology.SUPPLEMENTAL_SCHEMA and raw.ecology.flora_revision==1,"Both authoritative versioned metadata contracts persisted")
	ck(metadata(path1,modern)==1,"Revision1 startup metadata chosen")
	var current_hash:String=FileAccess.get_sha256(path1)
	var wrong_old=Session.new();ck(wrong_old.configure(legacy),"Legacy owner for cross-revision rejection")
	ck(wrong_old.restore_file(path1).is_empty() and wrong_old.save_status.current=="world_mismatch","Revision0 rejects revision1 save")
	var bad:=raw.duplicate(true);bad.flora_contract="invalid"
	ck(s.load_snapshot(bad).is_empty(),"Forged flora contract rejected")
	bad=raw.duplicate(true);bad.schema=4;bad.erase("flora_revision");bad.erase("flora_contract")
	ck(s.load_snapshot(bad).is_empty(),"Revision1 cannot be downgraded")
	bad=raw.duplicate(true);bad.ecology.flora_contract="invalid"
	ck(s.load_snapshot(bad).is_empty(),"Nested ownership flora contract cannot be forged")
	var source_id:String=found["PLT-000003"].plant.id
	bad=raw.duplicate(true);bad.ecology.plant_locations[source_id].asset="PLT-000011";bad.ecology.plants.plants[source_id].asset="PLT-000011"
	ck(s.load_snapshot(bad).is_empty(),"Source identity cannot be relabeled to another allowed wild species")
	day_to(e,s,2)
	ck(s.save(e,path1,view) and FileAccess.get_sha256(path1+".prev")==current_hash,"Actual revision1 save rotation protects predecessor")
	var fresh=Session.new();ck(fresh.configure(modern),"Fresh actual modern owner")
	var restored:Dictionary=fresh.restore_file(path1)
	ck(not restored.is_empty() and fresh.construction.current_day()==2 and fresh.production.snapshot()==s.production.snapshot(),"Revision1 actual completed restore exact stock")
	# Wrong-hash checksum-valid metadata must not select our flora revision.
	var wrong_hash:Dictionary=raw.duplicate(true);wrong_hash.atlas="bad"
	write_envelope(path1,wrong_hash)
	ck(metadata(path1,modern)==1,"Wrong geography current ignored; exact previous revision selected")
	write_raw(path1,"corrupt-current")
	ck(metadata(path1,modern)==1,"Corrupted current uses checked previous revision metadata")
	ck(fresh.restore_file(path1).is_empty() and fresh.save_status.previous_available,"Recovery still requires explicit previous restore")
	var recovered:Dictionary=fresh.restore_previous(path1)
	var baseline=preload("res://production_engine.gd").new(fresh.catalog)
	ck(baseline.restore(raw.production),"Independent historic production snapshot validates")
	ck(not recovered.is_empty() and fresh.construction.current_day()==0 and fresh.production.snapshot()==baseline.snapshot(),"Actual previous revision1 restore and complete exact production state")
	ck(FileAccess.get_file_as_string(path1)=="corrupt-current","Current damaged bytes not changed on restore")
	if recovered.is_empty():quit(1);return
	ck(fresh.save_recovered(recovered.ecology,path1,recovered.view),"Explicit recovery keeps revision1")
	var recovered_file:Dictionary=Session._read_verified_payload(path1)
	ck(recovered_file.code=="payload" and metadata(path1,modern)==1 and recovered_file.data.schema==5,"Recovered generation retains exact version")
	# Geography descriptor and second independent seed replay.
	var descriptor:="user://flora_geography_descriptor.json";remove_file(descriptor)
	ck(modern.save_geography(descriptor)==OK,"Exact revision1 descriptor written")
	var descriptor_data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(descriptor))
	ck(descriptor_data.version==World.SUPPLEMENTAL_GEOGRAPHY_SCHEMA and descriptor_data.generator_revision==1 and descriptor_data.flora_revision==1,"New descriptor schema rejects historical readers")
	var descriptor_world=World.new()
	ck(descriptor_world.load_geography(descriptor) and descriptor_world.flora_revision()==1 and descriptor_world.atlas_hash()==modern.atlas_hash(),"Descriptor selects exact flora revision before use")
	descriptor_data.version=1;write_raw(descriptor,JSON.stringify(descriptor_data))
	ck(not World.new().load_geography(descriptor),"Forged legacy descriptor revision rejected")
	var other_seed:=987654321
	var random_a=World.new();var random_b=World.new()
	ck(random_a.new_world(other_seed,1) and random_b.new_world(other_seed,1),"Second independently regenerated seed")
	var random_candidates:=find_new(random_a,1)
	ck(not random_candidates.is_empty(),"Actual supplemental source on second seed")
	if not random_candidates.is_empty():
		var ll:Array=random_candidates.values()[0].anchor
		ck(rows_at(random_a,ll[0],ll[1])==rows_at(random_b,ll[0],ll[1]),"Same second seed/revision yields identical natural rows")
	print("SUPPLEMENTAL_FLORA_QA checks=",checks," failures=",failures," compared_primary=",count_primary," additions=",count_new," sources=",s.production.inventory_snapshot()," old_fixture=",FIXTURE_SHA," contract=",World.flora_contract(1)," second_seed=",other_seed)
	for owner in [old_session,wrong,s,wrong_old,fresh]:owner.close_site_clearance()
	quit(1 if failures else 0)
