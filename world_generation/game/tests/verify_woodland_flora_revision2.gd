extends "res://game/tests/verify_supplemental_flora.gd"
## Published rev1 replay and actual rev2 finite timber→existing recipes.
const WOOD_IDS={"PLT-000150":"ash_log","PLT-000151":"elm_log","PLT-000154":"poplar_log","PLT-000158":"cedar_log"}
const PUBLISHED_FIXTURE="res://tests/fixtures/flora_revision1_progressed.json"
const PUBLISHED_SHA="42346b222bc4ca9ab0afefe156467416fbfbda5c2edf43009808196817487623"
const PUBLISHED_CONTRACT="d0916f62162b8569b3926e49deb82ee3ecf298a7995ca25dc5b3f578d7f8232f"
const PUBLISHED_ROWS=[
	[-0.79519478035817,-2.62951306029604,196,"5900c918f7546c0221032f168e94dcc9b9b0cc8a4682a1edf2a4fb2c65ac17db"],
	[-0.77820188370256,-2.60438036614609,166,"858c646db976e3710d039aa6819dc6edffd61eb7f795deb2c85776bbc8e4f9dd"]
]
func find_woodlands(w)->Dictionary:
	var found:Dictionary={};var tries:=0
	for i in range(w.environment.provinces.size()):
		if int(w.environment.provinces[i]) not in [6,7,23,39]:continue
		var ll:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH));var sample:Dictionary=w.sample(ll[0],ll[1],180)
		var ids:Array[int]=w.habitat.supplemental_flora_eligible(sample,ll[0],2)
		if not ids.any(func(n):var id:="PLT-%06d"%n;return WOOD_IDS.has(id) and not found.has(id)):continue
		var view=w.render_snapshot();view.set_anchor(ll[0],ll[1]);tries+=1
		for z in range(-1,2):
			for x in range(-1,2):
				for row in view.natural_instances(Vector2i(x,z),180):
					if row.get("supplemental",false) and WOOD_IDS.has(row.asset) and not found.has(row.asset):found[row.asset]={"plant":row,"anchor":ll}
		if found.size()==WOOD_IDS.size() or tries>=256:break
	return found
func run()->void:
	ck(World.flora_contract(1)==PUBLISHED_CONTRACT and World.flora_contract(2)=="931dfb888c6d7466ed6c114751201e2b57aac51d9ecaa82c779964054543fc4a" and World.flora_contract(2)!=PUBLISHED_CONTRACT,"Immutable published revision1 and distinct revision2 contract")
	ck(not World.new().new_world(World.SEED,2) and not World.new().new_world(SEED_OLD,6),"Reference stays revision0; unknown revision rejected")
	var legacy=World.new();var prior=World.new();var modern=World.new()
	ck(legacy.new_world(SEED_OLD,0) and prior.new_world(SEED_OLD,1) and modern.new_world(SEED_OLD,2),"Three independently generated exact versions")
	ck(legacy.atlas_hash()==prior.atlas_hash() and prior.atlas_hash()==modern.atlas_hash() and legacy.environment_hash()==prior.environment_hash() and prior.environment_hash()==modern.environment_hash(),"Physical geography identical all revisions")
	for item in PUBLISHED_ROWS:
		var rows:=rows_at(prior,item[0],item[1])
		ck(rows.size()==item[2] and JSON.stringify(rows,"",true,true).sha256_text()==item[3],"Exact published rev1 natural rows")
	var found:=find_woodlands(modern)
	ck(found.size()==4,"All four new actual woodland species occur "+str(found.keys()))
	if found.size()!=4:quit(1);return
	var original_count:=0;var added_count:=0
	for asset in WOOD_IDS:
		var row:Dictionary=found[asset].plant;var ll:Array=found[asset].anchor
		var a:=by_id(rows_at(legacy,ll[0],ll[1]));var b:=by_id(rows_at(prior,ll[0],ll[1]));var c:=by_id(rows_at(modern,ll[0],ll[1]))
		for id in a:
			ck(b.has(id) and a[id]==b[id] and c.has(id) and a[id]==c[id],"Exact legacy primary across all three versions");original_count+=1
		for id in c:
			if a.has(id):continue
			var part:Array=id.split(":")
			ck(c[id].get("supplemental",false) and (c[id].asset in SUPPLEMENT_IDS or WOOD_IDS.has(c[id].asset)) and modern.plant_noise(int(part[2]),int(part[3]),0,433)<=.12,"Supplemental new slot respects same density gate");added_count+=1
		ck(not a.has(row.id) and (not b.has(row.id) or b[row.id].asset!=asset) and c.has(row.id),"New species never replaced an existing primary or appeared in rev1")
		var sample:Dictionary=modern.sample(row.lat,row.lon,180)
		ck(int(asset.substr(4)) in modern.habitat.supplemental_flora_eligible(sample,row.lat,2) and int(asset.substr(4)) not in prior.habitat.supplemental_flora_eligible(sample,row.lat,1),"Exact suitable revision-specific habitat")
		var relocated:=by_id(rows_at(modern,row.lat,row.lon))
		ck(relocated.has(row.id) and relocated[row.id].asset==asset and relocated[row.id].lat==row.lat and relocated[row.id].lon==row.lon,"Exact new source stable across rebase")
	ck(original_count>0 and added_count>0,"Real nonempty primary/additive comparison")
	var good:Dictionary=modern.sample(found["PLT-000150"].plant.lat,found["PLT-000150"].plant.lon,180)
	var lat:float=found["PLT-000150"].plant.lat
	for change in [{"water":"river"},{"salinity":"marine"},{"fictional_terrain":true},{"landform_id":8},{"landform_id":14},{"height":5000},{"moisture":.03},{"moisture":.99},{"climate":{"annual_temperature_c":-40}},{"climate":{"annual_temperature_c":45}}]:
		var bad:=good.duplicate(true);bad.merge(change,true)
		ck(not modern.habitat.supplemental_flora_eligible(bad,lat,2).any(func(n):return WOOD_IDS.has("PLT-%06d"%n)),"Prohibited new timber habitat rejected")
	var boreal:=good.duplicate(true);boreal.merge({"landform_id":7,"height":400.0,"moisture":.5,"climate":{"annual_temperature_c":9.0}},true)
	ck(modern.habitat.supplemental_flora_eligible(boreal,lat,2)==[158],"Boreal cedar only, no unrelated deciduous wood")
	# Actual atlas geography exclusion and bounded automatic ecological
	# admission must preserve every legacy primary prefix, not only rendering.
	for province in [8,14,32]:
		var excluded:Array=[]
		for index in range(modern.environment.provinces.size()):
			if int(modern.environment.provinces[index])!=province:continue
			var coord:Array=modern.center(Vector2i(index%World.WIDTH,index/World.WIDTH))
			if int(modern.sample(coord[0],coord[1],180).landform_id)==province:excluded=coord;break
		ck(not excluded.is_empty(),"Actual prohibited terrain exists")
		if not excluded.is_empty():ck(not rows_at(modern,excluded[0],excluded[1]).any(func(row):return WOOD_IDS.has(row.asset)),"Actual desert/ice/ocean rejects four new timber species")
	var old_eco=Ecology.new();var new_eco=Ecology.new()
	ck(old_eco.initialize(legacy,Plants.new(legacy.world_seed)) and new_eco.initialize(modern,Plants.new(modern.world_seed)),"Paired actual ecology owners")
	var origin:Array=found["PLT-000154"].anchor
	ck(old_eco.activate_region(origin[0],origin[1])==new_eco.activate_region(origin[0],origin[1]),"Identical real active region")
	var admitted:=0
	for k in old_eco.patches:
		var old_ids:Array=old_eco.patches[k].plant_ids;var new_ids:Array=new_eco.patches[k].plant_ids
		ck(new_ids.slice(0,old_ids.size())==old_ids and new_ids.size()<=new_eco.MAX_PLANT_SOURCES,"Exact primary admission prefix and bound")
		admitted+=old_ids.size()
	ck(admitted>0,"Nonempty actual primary ecology admission")
	old_eco=null;new_eco=null
	# Real published save before this feature, containing exact dandelion stock,
	# six elapsed days, a completed yard and pending production job.
	ck(FileAccess.get_sha256(PUBLISHED_FIXTURE)==PUBLISHED_SHA,"Exact published prior file bytes")
	var path1:="user://woodland_prior_rev1.json";remove_file(path1);remove_file(path1+".prev")
	ck(DirAccess.copy_absolute(ProjectSettings.globalize_path(PUBLISHED_FIXTURE),ProjectSettings.globalize_path(path1))==OK and metadata(path1,prior)==1,"Old startup metadata exact revision1")
	var s1=Session.new();ck(s1.configure(prior),"Prior revision owner")
	var old:Dictionary=s1.restore_file(path1)
	ck(not old.is_empty() and s1.production.available("dandelion_leaf")==10 and s1.production.available("oak_log")==220 and s1.construction.current_day()==6 and s1.production.job("BUILDJOB-00000001").status=="running","Actual progressed prior revision1 state restored")
	if old.is_empty():quit(1);return
	day_to(old.ecology,s1,7)
	ck(s1.production.available("green_firewood")==8 and s1.production.job("BUILDJOB-00000001").status=="completed" and s1.production.audit().valid,"Published pending recipe exactly once")
	ck(s1.save(old.ecology,path1,old.view) and metadata(path1,prior)==1 and FileAccess.get_sha256(path1+".prev")==PUBLISHED_SHA,"Prior keeps rev1 and exact predecessor bytes")
	var wrong=Session.new();ck(wrong.configure(modern),"Rev2 owner can independently configure")
	ck(wrong.restore_file(path1).is_empty() and wrong.save_status.current=="world_mismatch","No implicit prior→new migration")
	# No initial stock; all four new sources and every ingredient are actual.
	var e=Ecology.new();ck(e.initialize(modern,Plants.new(modern.world_seed)),"New revision owner")
	var s=Session.new();ck(s.configure(modern) and s.ensure_gathering(e) and s.production.inventory_snapshot().is_empty(),"Actual new ordinary manual workshop")
	for asset in WOOD_IDS:
		var row:Dictionary=found[asset].plant;var rid:String=WOOD_IDS[asset]
		ck(not s1.gathering.register_candidate(row,row.lat,row.lon,true),"Prior revision cannot materialize newly added exact species")
		var distant:Array[float]=modern.geodesic(row.lat,row.lon,500,0);ck(not s.gather_plant(e,row,"wood",distant[0],distant[1]).ok,"Actual remote collection denied")
		var forged:=row.duplicate(true);forged.asset="PLT-000001"
		ck(not s.gathering.register_candidate(forged,row.lat,row.lon,true),"Wrong asset at exact ID denied")
		var assessment:Dictionary=s.site_clearance.assess(row.lat,row.lon,2,2,0)
		ck(assessment.ok and assessment.obstructions.any(func(o):return o.id==row.id and o.can_attempt_fell),"Measured standing tree obstructs site, actual mapped felling possible")
		var receipt:Dictionary=s.gather_plant(e,row,"wood",row.lat,row.lon)
		ck(receipt.ok and receipt.resource_id==rid and receipt.units==240 and s.production.available(rid)==240,"Actual finite mature new timber "+rid)
		ck(not s.gather_plant(e,row,"wood",row.lat,row.lon).ok and s.production.available(rid)==240,"No duplicate felled tree harvest")
		assessment=s.site_clearance.assess(row.lat,row.lon,2,2,0)
		ck(assessment.ok and not assessment.obstructions.any(func(o):return o.id==row.id),"Actual felled source no longer obstructs")
		print("REV2_SOURCE ",row.id," ",asset," ",rid," ",receipt.get("units",0))
	# Existing yard needs actual detached branch + oak and loose river materials.
	var v=modern.render_snapshot();v.set_anchor(-0.79519478035817,-2.62951306029604);var oak:Dictionary={}
	for z in range(-1,2):
		for x in range(-1,2):
			for row in v.natural_instances(Vector2i(x,z),180):
				if row.asset=="PLT-000026" and oak.is_empty():oak=row
	ck(not oak.is_empty() and e.register_plant(oak,true),"Genuine retained legacy oak")
	if oak.is_empty():quit(1);return
	var branch:Dictionary=s.loose._branch_definition(oak.id,"oak_branch",e.plant_locations)
	ck(s.gather_loose(branch.id,oak.lat,oak.lon,0).ok and s.gather_plant(e,oak,"wood",oak.lat,oak.lon).ok,"Actual construction wood")
	harvest_rivers(modern,s)
	var yard:=vacant(modern,s,oak,"BLD-000133",0);ck(not yard.is_empty(),"Actual suitable clear site")
	if yard.is_empty():quit(1);return
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000133","lat":yard.lat,"lon":yard.lon,"accept_conditional":true},0)
	ck(placed.ok,"Real yard placed")
	if not placed.ok:quit(1);return
	var inst:String=placed.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":2},0).ok,"Finite crew")
	day_to(e,s,8);ck(s.construction.is_operational(inst),"Real yard elapsed construction")
	var completed:=0
	for asset in WOOD_IDS:
		var rid:String=WOOD_IDS[asset];var day:int=s.construction.current_day()
		var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":"split_"+rid,"workers":2},day)
		ck(job.ok and s.production.available(rid)==230 and s.production.available("green_firewood")==completed*8,"Existing recipe finite escrow from new timber")
		if not job.ok:quit(1);return
		var saved:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true));var restored:Dictionary=s.load_snapshot(saved)
		ck(not restored.is_empty(),"Revision2 pending construction/production save replay")
		if restored.is_empty():quit(1);return
		e=restored.ecology;day_to(e,s,day+1);completed+=1
		ck(s.production.job(job.job_id).status=="completed" and s.production.available(rid)==230 and s.production.available("green_firewood")==completed*8,"Existing conserved output completes once")
	ck(s.production.audit().valid and s.production.audit().recipe_stock_loss_units==8,"Conserved 32 fuel +8 abstract loss units")
	for receipt in s.production.snapshot().external:ck(str(receipt).begins_with("gather:") or str(receipt).begins_with("loose:"),"Real external source receipts only")
	var path2:="user://woodland_new_rev2.json";remove_file(path2);remove_file(path2+".prev")
	var view={"lat":yard.lat,"lon":yard.lon,"zoom":80.0}
	ck(s.save(e,path2,view) and metadata(path2,modern)==2,"Actual new committed revision2")
	var raw:Dictionary=Session._read_verified_payload(path2).data
	ck(raw.flora_revision==2 and raw.flora_contract==World.flora_contract(2) and raw.schema==5 and raw.ecology.version==2 and raw.ecology.flora_revision==2,"Exact revisioned metadata in both owners")
	ck(World.saved_flora_revision({"flora_revision":2.1,"flora_contract":World.flora_contract(2)},SEED_OLD)==-1 and World.saved_flora_revision({"flora_revision":2,"flora_contract":World.flora_contract(2)},World.SEED)==-1,"Nonintegral and forbidden reference metadata rejected")
	var bad2:=raw.duplicate(true);bad2.flora_revision=1;bad2.flora_contract=PUBLISHED_CONTRACT
	ck(s.load_snapshot(bad2).is_empty(),"Forged revision downgrade rejected")
	bad2=raw.duplicate(true);bad2.ecology.flora_revision=1;bad2.ecology.flora_contract=PUBLISHED_CONTRACT
	ck(s.load_snapshot(bad2).is_empty(),"Nested revision downgrade rejected")
	ck(s1.restore_file(path2).is_empty() and s1.save_status.current=="world_mismatch","Prior reader revision1 rejects rev2 state")
	var hash2:String=FileAccess.get_sha256(path2)
	day_to(e,s,s.construction.current_day()+1);ck(s.save(e,path2,view) and FileAccess.get_sha256(path2+".prev")==hash2,"Exact previous committed revision2")
	write_raw(path2,"corrupt-current")
	ck(metadata(path2,modern)==2 and s.restore_file(path2).is_empty() and s.save_status.previous_available,"Damaged current uses prior metadata only, explicit restore required")
	var recovered:Dictionary=s.restore_previous(path2)
	ck(not recovered.is_empty() and s.production.available("green_firewood")==32 and FileAccess.get_file_as_string(path2)=="corrupt-current","Actual explicit previous revision2 recovery")
	if recovered.is_empty():quit(1);return
	ck(s.save_recovered(recovered.ecology,path2,recovered.view) and metadata(path2,modern)==2,"Explicit safe recovery retains revision2")
	var descriptor:="user://woodland_geo_rev2.json";remove_file(descriptor)
	ck(modern.save_geography(descriptor)==OK,"Revision2 descriptor persisted")
	var reopened=World.new();ck(reopened.load_geography(descriptor) and reopened.flora_revision()==2 and reopened.atlas_hash()==modern.atlas_hash(),"Descriptor exact revision2 reopened")
	var second=World.new();var duplicate=World.new()
	ck(second.new_world(987654321,2) and duplicate.new_world(987654321,2),"Second seeded revision2 pair")
	var other:=find_woodlands(second);ck(not other.is_empty(),"Actual second seed new woodland")
	if not other.is_empty():
		var ll:Array=other.values()[0].anchor;ck(rows_at(second,ll[0],ll[1])==rows_at(duplicate,ll[0],ll[1]),"Second generated seed exact replay")
	print("WOODLAND_REV2_QA checks=",checks," failures=",failures," compared_primary=",original_count," supplemental=",added_count," contract=",World.flora_contract(2)," prior=",PUBLISHED_SHA," inventory=",s.production.inventory_snapshot())
	for owner in [s,s1,wrong]:owner.close_site_clearance()
	quit(1 if failures else 0)
