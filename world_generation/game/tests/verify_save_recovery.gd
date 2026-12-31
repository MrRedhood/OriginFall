extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const LegacyLoose=preload("res://tests/fixtures/loose_schema1_fixture.gd")
const Catalog=preload("res://production_catalog.gd")
const OLD="res://tests/fixtures/production_catalog_364.json"
const BASE="user://qa_save_recovery_unique"
var errors:=0
var tested:=0
func ck(value:bool,label:String)->void:
	tested+=1
	if not value:errors+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func write_text(path:String,body:String)->void:
	var f=FileAccess.open(path,FileAccess.WRITE)
	if f==null:ck(false,"Fixture write "+path);return
	f.store_string(body);f.flush();f.close()
func write_payload(path:String,data:Dictionary)->void:
	var payload=JSON.stringify(data,"",true,true)
	write_text(path,JSON.stringify({"sha256":payload.sha256_text(),"payload":payload}))
# Raw JSON formatting, checksum and exact escaped-byte compatibility,
# including quote, backslash, Unicode and control sequences at chunk edges.
func stream_writer_checks()->void:
	var value:Dictionary={"text":"x".repeat(Session.SAVE_ENVELOPE_CHUNK_CHARS-4)+"\"\\éघर🌍\n\t\r"+("\"\\ñ世界🙂\n").repeat(4000),"nested":[{"quote":"\"","tab":"\t"}],"empty":""}
	var payload:=JSON.stringify(value,"",true,true)
	var expected:=JSON.stringify({"sha256":payload.sha256_text(),"payload":payload})
	var meta:=Session._save_payload_meta(payload)
	ck(meta.code=="ok" and meta.bytes==payload.to_utf8_buffer().size() and meta.sha256==payload.sha256_text(),"Chunked raw checksum and UTF-8 byte count exactly match historic calculation")
	ck(Session._save_payload_meta(payload,meta.bytes-1).code=="payload_limit","Exact raw limit rejection")
	var path:=BASE+".stream.json"
	var f:=FileAccess.open(path,FileAccess.WRITE)
	if f==null:ck(false,"Actual stream fixture could open");return
	var code:=Session._write_payload_envelope(f,payload,meta.sha256,expected.to_utf8_buffer().size())
	f.flush();var err:=f.get_error();f.close()
	ck(code=="ok" and err==OK and FileAccess.get_file_as_string(path)==expected,"Chunked writer produces byte-identical historic envelope")
	var read:=Session._read_verified_payload(path)
	ck(read.code=="payload" and read.data==value,"Unchanged envelope reader validates every escaped and Unicode value")
	f=FileAccess.open(path,FileAccess.WRITE)
	code=Session._write_payload_envelope(f,payload,meta.sha256,expected.to_utf8_buffer().size()-1)
	f.close()
	ck(code=="payload_limit" and Session._read_verified_payload(path).code!="payload","One byte short encoded cap leaves only rejected partial output")

func cleanup()->void:
	var dir=DirAccess.open("user://")
	for name in dir.get_files():
		if name.begins_with("qa_save_recovery_unique"):dir.remove(name)
	for name in dir.get_directories():
		if name.begins_with("qa_save_recovery_unique"):dir.remove(name)
func run()->void:
	cleanup()
	stream_writer_checks()
	var w=World.new()
	print("SAVE_QA loading actual reference atlas")
	if not w.load_atlas():quit(1);return
	var old=Session.new()
	ck(old.configure(w,Catalog.new(OLD)),"Old 364 catalog session configured")
	var e=Ecology.new()
	var p=Plants.new(w.world_seed)
	ck(e.initialize(w,p,null,false) and old.ensure_gathering(e),"Actual nonsynthetic ecology")
	if not old.ready or old.gathering==null:quit(1);return
	var tree:Dictionary={}
	var tries:=0
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i] not in [6,42,44]:continue
		var pos:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var sample:Dictionary=w.sample(pos[0],pos[1],180)
		if sample.water!="none":continue
		var eligible:Array=w.habitat.flora_eligible(sample.get("vegetation_pool",[]),sample,pos[0])
		var suitable:=false
		for idx in eligible:
			var asset:="PLT-%06d"%int(idx)
			var lanes:Dictionary=old.gathering.bindings.get(asset,{}).get("lanes",{})
			if lanes.has("wood"):suitable=true;break
		if not suitable:continue
		var view=w.render_snapshot();view.set_anchor(pos[0],pos[1])
		for z in range(-1,1):
			for x in range(-1,1):
				for item in view.natural_instances(Vector2i(x,z),180):
					var lanes:Dictionary=old.gathering.bindings.get(item.asset,{}).get("lanes",{})
					if tree.is_empty() and lanes.has("wood") and old.catalog.era_allows("Stone Age",old.catalog.resource(lanes.wood).era):tree=item
		tries+=1
		if not tree.is_empty() or tries>=80:break
	ck(not tree.is_empty(),"Real mapped generated tree")
	if tree.is_empty():quit(1);return
	# Activate real neighboring fauna too, to exercise biological records.
	e.activate_region(tree.lat,tree.lon)
	ck(e.entities.size()>0,"Actual fauna records")
	var harvested:Dictionary=old.gather_plant(e,tree,"wood",tree.lat,tree.lon)
	ck(harvested.ok and old.gather_serial==1,"Actual source transfer")
	var path=BASE+".json"
	var view={"lat":tree.lat,"lon":tree.lon,"zoom":150.0}
	ck(old.save(e,path,view),"Initial actual old-generation save "+str(old.save_status))
	if not FileAccess.file_exists(path):quit(1);return
	var same:Dictionary=old.snapshot(e);same["view"]=view
	var raw_payload:=JSON.stringify(same,"",true,true)
	ck(FileAccess.get_file_as_string(path)==JSON.stringify({"sha256":raw_payload.sha256_text(),"payload":raw_payload}),"Actual old-catalog owner save bytes match historical envelope exactly")
	# Exact preceding combined schema, with actual 364 catalog and real
	# gathered source/stock; previous app had no local water authority.
	var old_schema:Dictionary=old.snapshot(e);old_schema.schema=Session.LEGACY_SCHEMA;old_schema.erase("water_service");old_schema["view"]=view
	old_schema.loose=LegacyLoose.new(e,old.production).snapshot()
	old_schema.construction.schema_version=2
	for row in old_schema.construction.buildings:row.erase("orientation_deg")
	write_payload(path,old_schema)
	var hash1=FileAccess.get_sha256(path)
	var first_stock=old.production.inventory_snapshot()
	var current=Session.new()
	ck(current.configure(w),"Expanded session configured")
	var loaded:Dictionary=current.restore_file(path)
	ck(not loaded.is_empty() and loaded.get("restore_generation")=="current" and current.production.inventory_snapshot()==first_stock and current.production.audit().valid,"Old catalog migration within one-world save")
	if loaded.is_empty():print(current.save_status);quit(1);return
	e=loaded.ecology
	# Obtain loose stone from an actual seeded geological source, not a grant.
	var stone:Dictionary={}
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i] not in [3,9,12,16,19,20]:continue
		var pt:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var ix:Array=current.loose._site_indices(pt[0],pt[1])
		var d:Dictionary=current.loose._site_definition(ix[0],ix[1])
		if d.get("kind","")=="stone":stone=d;break
	ck(not stone.is_empty(),"Actual loose stone source")
	if stone.is_empty():quit(1);return
	var loose:Dictionary=current.gather_loose(stone.id,stone.lat,stone.lon,0)
	ck(loose.ok and current.loose_serial==1,"Actual finite loose receipt")
	var second_stock=current.production.inventory_snapshot()
	# Stale files left by interrupted writes are never loaded.
	write_text(path+".tmp","stale corrupt staging")
	write_text(path+".prev.tmp","stale corrupt backup staging")
	ck(current.save(e,path,view),"Second atomic generation: "+str(current.save_status))
	var hash2=FileAccess.get_sha256(path)
	ck(hash1!=hash2 and FileAccess.get_sha256(path+".prev")==hash1,"Prior current retained exactly")
	# Deterministic insufficient encoded-space probe on the disposable stage.
	# Neither committed file is opened or changed by the streaming writer.
	var limited:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	var limited_code:=Session._write_payload_envelope(limited,raw_payload,raw_payload.sha256_text(),100)
	limited.close()
	ck(limited_code=="payload_limit" and Session._read_verified_payload(path+".tmp").code!="payload" and FileAccess.get_sha256(path)==hash2 and FileAccess.get_sha256(path+".prev")==hash1,"Partial bounded-space stage never changes either committed generation")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".tmp"))
	# Force an actual stage open failure without ever touching committed bytes.
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(path+".tmp"))
	ck(not current.save(e,path,view) and FileAccess.get_sha256(path)==hash2 and FileAccess.get_sha256(path+".prev")==hash1,"Interrupted/failed staged write preserves both generations")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".tmp"))
	# A valid-looking but uncommitted staging file is never a selected generation.
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(path+".tmp"))
	var previous_ref=current.production
	write_text(path,"{\"payload\":")
	var corrupt_hash=FileAccess.get_sha256(path)
	ck(current.restore_file(path).is_empty() and current.production==previous_ref and current.save_status.previous_available,"Truncated current: explicit previous available, no owner swap")
	ck(not current.save(e,path,view) and FileAccess.get_sha256(path)==corrupt_hash and FileAccess.get_sha256(path+".prev")==hash1,"Refuse normal overwrite of corrupt current")
	ck(not current.save_recovered(e,path,view),"Explicit restore required")
	var fallback:Dictionary=current.restore_previous(path)
	ck(not fallback.is_empty() and fallback.restore_generation=="previous" and current.production.inventory_snapshot()==first_stock,"Explicit previous (not temp) restored")
	if fallback.is_empty():print(current.save_status);quit(1);return
	e=fallback.ecology
	ck(current.save_recovered(e,path,view),"Explicit recover and quarantine: "+str(current.save_status))
	ck(FileAccess.get_sha256(path+".corrupt."+corrupt_hash)==corrupt_hash and FileAccess.get_sha256(path+".prev")==hash1,"Corrupt bytes and previous both preserved")
	var again:Dictionary=current.restore_file(path)
	ck(not again.is_empty() and again.restore_generation=="current" and current.production.inventory_snapshot()==first_stock and current.production.audit().valid,"Recovered current exact, no duplicate stock")
	if again.is_empty():quit(1);return
	e=again.ecology
	var good:Dictionary=current.snapshot(e)
	var before=current.production
	# Correctly checksummed but semantically invalid snapshots.
	var bad:Dictionary=good.duplicate(true);bad.gather_serial+=1
	ck(current.load_snapshot(bad).is_empty() and current.production==before,"Manual receipt gap rejected atomically")
	bad=good.duplicate(true);bad.production.external["invented"]={"resource":"oak_log","quantity":3,"hour":0};bad.production.inventory["oak_log"]=int(bad.production.inventory.get("oak_log",0))+3
	ck(current.load_snapshot(bad).is_empty(),"Internally conserved but unowned stock rejected")
	bad=good.duplicate(true);bad.production.reservations["unknown:escrow"]={"status":"released","requirements":{"oak_log":1},"hour":0}
	ck(current.load_snapshot(bad).is_empty(),"Unknown released escrow rejected")
	bad=good.duplicate(true);bad.production.clock=1
	ck(current.load_snapshot(bad).is_empty(),"Cross-owner future production clock rejected")
	bad=good.duplicate(true);bad.ecology.plants.clock=1
	ck(current.load_snapshot(bad).is_empty(),"Future plant day rejected")
	bad=good.duplicate(true)
	var source_state:Dictionary=bad.ecology.plants.plants[tree.id]
	var profile:Dictionary=e.plants.profiles[tree.asset]
	source_state.stage="mature";source_state.growth=profile.growth_ticks;source_state.last_size=profile.growth_ticks;source_state.wood=profile.wood_capacity
	ck(current.load_snapshot(bad).is_empty(),"Known-source wood receipt cannot leave same generation harvestable")
	bad=good.duplicate(true);bad.ecology.events="malformed"
	ck(current.load_snapshot(bad).is_empty(),"Malformed nested owner shape rejected")
	# File parsing/checksum and identity checks use dedicated QA filenames.
	var other=BASE+".other.json"
	write_text(other,JSON.stringify({"payload":JSON.stringify(good),"sha256":"bad"}))
	ck(current.restore_file(other).is_empty() and current.save_status.current=="checksum_mismatch","Checksum-corrupt file rejected")
	write_text(other,"[".repeat(70)+"]".repeat(70))
	ck(current.restore_file(other).is_empty() and current.save_status.current=="malformed_envelope","Excessive nesting rejected before JSON decode")
	bad=good.duplicate(true);bad.world_seed="999";write_payload(other,bad)
	ck(current.restore_file(other).is_empty() and current.save_status.current=="world_mismatch","Other world seed rejected")
	ck(not current.save(e,other),"Unrelated world protected")
	bad=good.duplicate(true);bad.atlas="different";write_payload(other,bad)
	ck(current.restore_file(other).is_empty() and current.save_status.current=="world_mismatch","Other atlas hash rejected")
	bad=good.duplicate(true);bad.schema=2;write_payload(other,bad)
	ck(current.restore_file(other).is_empty() and current.save_status.current=="unsupported_schema","Older unsupported combined schema explicitly rejected")
	# Explicit fallback for missing, empty, foreign or oversized current files.
	var edge=BASE+".edge.json"
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(edge+".prev"))
	ck(current.restore_file(edge).is_empty() and current.save_status.current=="missing" and current.save_status.previous_available,"Missing current does not reset previous")
	ck(not current.save(e,edge),"Missing current with existing backup protected")
	var recovered:Dictionary=current.restore_previous(edge)
	ck(not recovered.is_empty() and current.save_recovered(recovered.ecology,edge),"Explicit missing-current recover")
	ck(current.restore_previous(edge).is_empty() and current.save_status.code=="current_valid","Valid current does not silently roll back")
	write_text(edge,"")
	recovered=current.restore_previous(edge)
	ck(not recovered.is_empty() and current.save_status.can_save_recovered,"Zero-byte interrupted current recoverable")
	ck(current.save_recovered(recovered.ecology,edge) and FileAccess.file_exists(edge+".corrupt."+"".sha256_text()),"Zero-byte corrupt file quarantined")
	write_text(edge,"broken current")
	recovered=current.restore_previous(edge)
	ck(not recovered.is_empty(),"Explicit fallback before external valid replacement")
	DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(edge))
	var replacement_hash=FileAccess.get_sha256(edge)
	ck(not current.save(recovered.ecology,edge) and not current.save_recovered(recovered.ecology,edge) and FileAccess.get_sha256(edge)==replacement_hash,"Changed current cannot be overwritten by stale recovery")
	current.restore_file(edge)
	var oversize=FileAccess.open(edge,FileAccess.WRITE);oversize.seek(Session.MAX_ENVELOPE+1);oversize.store_8(0);oversize.close()
	ck(current.restore_file(edge).is_empty() and current.save_status.current=="invalid_file_size" and current.save_status.previous_available,"Oversized sparse current rejected without decoding")
	recovered=current.restore_previous(edge)
	ck(not recovered.is_empty() and not current.save_status.can_save_recovered and not current.save_recovered(recovered.ecology,edge),"Oversized current preserved for explicit handling")
	bad=good.duplicate(true);bad.environment="foreign";write_payload(edge,bad)
	recovered=current.restore_previous(edge)
	ck(not recovered.is_empty() and not current.save_status.can_save_recovered and not current.save_recovered(recovered.ecology,edge),"Foreign world current not replaceable by recovery")
	var original:Dictionary=current.restore_file(path)
	ck(not original.is_empty(),"Original primary still loads after recovery scenarios")
	if original.is_empty():quit(1);return
	e=original.ecology
	# Continue actual completed game day and checkpoint an unfinished workshop.
	var guard:=0
	while int(e.tick)/Ecology.DAY_TICKS<1 and guard<10000:
		e.advance_days(1,48);guard+=1
	ck(int(e.tick)/Ecology.DAY_TICKS==1,"Real day completed")
	var q:Dictionary=current.advance(1,1)
	ck(q.ok and not current.synchronized(1),"Actual partial workshop calendar")
	var partial=BASE+".partial.json"
	ck(current.save(e,partial),"Partial owner checkpoint: "+str(current.save_status))
	var peer=Session.new();ck(peer.configure(w),"Peer session")
	var pending:Dictionary=peer.restore_file(partial)
	ck(not pending.is_empty(),"Partial save restored")
	guard=0
	while not current.synchronized(1) and guard<10000:current.advance(1,1);guard+=1
	guard=0
	while not pending.is_empty() and not peer.synchronized(1) and guard<10000:peer.advance(1,64);guard+=1
	ck(not pending.is_empty() and peer.synchronized(1) and current.synchronized(1) and peer.production.snapshot()==current.production.snapshot() and peer.loose.snapshot()==current.loose.snapshot(),"Budgeted exact resumed owner clocks")
	# Fixture credit is not a transferable user authorization.
	var fixture=Session.new(true);ck(fixture.configure(w) and fixture.ensure_gathering(pending.ecology if not pending.is_empty() else e),"QA fixture session")
	# Use an actual pristine ecology with synchronized clocks for this fixture.
	var clean_e=Ecology.new();clean_e.initialize(w,Plants.new(w.world_seed),null,false)
	fixture=Session.new(true);fixture.configure(w);fixture.ensure_gathering(clean_e)
	ck(fixture.production.credit_external("oak_log",10,"fixture:explicit"),"QA only explicit fixture")
	var fixture_path=BASE+".fixture.json"
	ck(fixture.save(clean_e,fixture_path),"QA fixture save allowed")
	ck(current.restore_file(fixture_path).is_empty() and current.save_status.current=="invalid_components","Actual session refuses QA fixture save")
	print("SAVE_RECOVERY_QA tested=",tested," errors=",errors," actual_tree=",tree.id," actual_units=",harvested.get("units",0)," loose=",loose.get("units",0)," first_sha=",hash1," second_sha=",hash2)
	cleanup();quit(1 if errors else 0)
