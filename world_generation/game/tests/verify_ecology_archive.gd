extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Archive=preload("res://game/scripts/ecology_archive.gd")
const Session=preload("res://game/scripts/independent_session.gd")
var errors:=0
var tested:=0
func ck(v:bool,m:String)->void:
	tested+=1
	if not v:errors+=1;push_error(m)
func _initialize()->void:call_deferred("run")
func canonical(e:RefCounted,x:Variant)->String:return JSON.stringify(e._canonical(x),"",true,true)
func first_difference(a:Variant,b:Variant,path:String="root")->String:
	if a is Dictionary and b is Dictionary:
		if a.size()!=b.size():return path+" dict size "+str(a.size())+" vs "+str(b.size())
		for key in a:
			if not b.has(key):return path+" missing "+str(key)
			var d:=first_difference(a[key],b[key],path+"/"+str(key))
			if not d.is_empty():return d
		return ""
	if a is Array and b is Array:
		if a.size()!=b.size():return path+" array size"
		for i in range(a.size()):
			var d:=first_difference(a[i],b[i],path+"/"+str(i))
			if not d.is_empty():return d
		return ""
	if JSON.stringify(a,"",true,true)!=JSON.stringify(b,"",true,true):return path+" "+JSON.stringify(a,"",true,true)+" vs "+JSON.stringify(b,"",true,true)
	return ""
func resident_complete(e:RefCounted)->Dictionary:
	var out:Dictionary=e.entities.duplicate(true)
	for id in e.archive.actors:out[id]=e.entity_record(id)
	return out
func advance(e:RefCounted,to:int,budget:int)->void:
	var guard:=0
	while e.tick<to:
		e.advance_to(to,budget);guard+=1
		if guard>10000:ck(false,"advance guard");return
func consume_carcass(e:RefCounted,victim:String,consumer:String)->bool:
	var v:Dictionary=e.entities[victim];var a:Dictionary=e.entities[consumer]
	var guard:=0
	while v.carcass_remaining>0 and guard<20000:
		if not e._feed(a,e.profiles[a.species_id],[{"id":victim,"distance":0.0}]):return false
		guard+=1
	return v.carcass_remaining==0 and v.carcass_created==v.carcass_consumed
func leave_patch(e:RefCounted,id:String,original:String)->bool:
	for i in range(8):
		var a:Dictionary=e.entities[id]
		if a.tile!=original:return true
		var pt:Array=e.world.geodesic(a.lat,a.lon,95,0)
		if not e._move_daily(a,e.profiles[a.species_id],pt[0],pt[1]):return false
	return e.entities[id].tile!=original
func find_land(w:RefCounted,e:RefCounted)->Array:
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i]!=4:continue
		var pos:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		if w.sample(pos[0],pos[1],180).water!="none":continue
		if e.native_candidates(pos[0],pos[1]).is_empty():continue
		return pos
	return []
func run()->void:
	var w=World.new();print("ARCHIVE_QA actual reference atlas")
	if not w.load_atlas():quit(1);return
	# Synthetic capacity/stress worlds are explicitly isolated from player world.
	var e=Ecology.new();ck(e.initialize(w,null,null,false),"Real seeded fauna registry")
	var origin:=find_land(w,e);ck(not origin.is_empty(),"Actual habitat")
	if origin.is_empty():quit(1);return
	var source_t:Vector2i=e.tile(origin[0],origin[1])
	var selected:=false
	# Use a real native cohort with manageable fixture carcass sizes.
	for z in range(-3,4):
		for x in range(-3,4):
			var t:=source_t+Vector2i(x,z)
			var plan:Array=e._planned_native_cohort(t,e.key(t))
			var mass:=0.0
			for a in plan:mass+=float(e.profiles[a.species_id].mass)
			if plan.size()>=2 and mass<1000:
				source_t=t;selected=true;break
		if selected:break
	ck(selected,"Real cohort selected")
	if not selected:quit(1);return
	var source_key:String=e.key(source_t)
	ck(e._ensure_patch(source_t,true),"Actual seeded cohort materialized")
	var source_ids:Array=e.entities.keys();source_ids.sort()
	ck(source_ids.size()>=2,"Actual native identities")
	# Preserve a legacy no-archive snapshot exactly across restore.
	var legacy:Dictionary=e.snapshot()
	ck(not legacy.has("archive"),"Empty cold state keeps legacy archive representation")
	legacy.erase("precision")
	var control=Ecology.new();control.initialize(w,null,null,false)
	ck(control.restore(legacy) and control.state_hash()==e.state_hash(),"Exact legacy restore")
	# Kill only in a controlled synthetic carcass fixture, and consume every
	# carcass through the actual finite feeding function. No direct stock edit.
	var first:String=source_ids[0]
	e._kill(e.entities[first],"QA controlled fixture")
	e.active.clear()
	var before:Dictionary=e.compact_inactive(64)
	ck(before.archived==0 and e.entities.has(first),"Carcass with stock never archived")
	for id in source_ids:
		var victim:Dictionary=e.entities[id]
		if victim.alive:e._kill(victim,"QA controlled fixture")
		var model:="PAN-000053" if victim.species_key!=e.profiles["PAN-000053"].species_key else "PAN-000049"
		var admitted:Array=e.admit_managed("qa:consumer:"+id,model,victim.lat,victim.lon,1,0)
		ck(admitted.size()==1,"Explicit fixture consumer admission")
		if admitted.is_empty():quit(1);return
		ck(consume_carcass(e,id,admitted[0]),"Actual complete carcass consumption "+id)
		ck(leave_patch(e,admitted[0],source_key),"Live consumer moves outside source patch")
	var saved_records:Dictionary={}
	var raw_bytes:=0
	for id in source_ids:
		saved_records[id]=e.entities[id].duplicate(true)
		raw_bytes+=canonical(e,saved_records[id]).to_utf8_buffer().size()
	# Under actual 4096 resident cap, the next native cohort must be deferred
	# completely, not half-filled and permanently marked generated.
	var fill_geo:Array=e.tile_geo(source_t+Vector2i(10,10))
	var admitted_count:=0
	while e.entities.size()<Ecology.MAX_ENTITIES:
		var qty:=mini(20,Ecology.MAX_ENTITIES-e.entities.size())
		var group:Array=e.admit_managed("qa:capacity:"+str(admitted_count),"PAN-000053",fill_geo[0],fill_geo[1],qty,0)
		if group.size()!=qty:ck(false,"Full resident capacity fixture");quit(1);return
		admitted_count+=qty
	ck(e.entities.size()==Ecology.MAX_ENTITIES,"Actual resident cap reached")
	var target_t:=source_t+Vector2i(20,20)
	var target_plan:Array=[]
	for x in range(20,80):
		var tt:=source_t+Vector2i(x,20)
		var key_id:String=e.key(tt)
		var pp:Array=e._planned_native_cohort(tt,key_id)
		if not e.patches.has(key_id) and not pp.is_empty() and pp.size()<=source_ids.size():
			target_t=tt;target_plan=pp;break
	ck(not target_plan.is_empty(),"Actual other deferred seeded cohort")
	if target_plan.is_empty():quit(1);return
	var target_key:String=e.key(target_t)
	var rejection_count:int=e.capacity_rejections
	ck(not e._ensure_patch(target_t,true) and not e.patches[target_key].generated and e.entities.size()==Ecology.MAX_ENTITIES and e.capacity_rejections==rejection_count+1,"Whole baseline admission denied, no permanent skip")
	for a in target_plan:ck(not e.owns_entity(a.id),"No partial target animal admission")
	# One bounded cold pass reclaims real slots. The exact entire terminal
	# records remain accessible with no active animal or carcass frozen.
	var total_archived:=0;var total_retired:=0
	for i in range(16):
		var result:Dictionary=e.compact_inactive(Archive.MAX_WORK)
		ck(int(result.work)<=Archive.MAX_WORK and int(result.patch_checks)<=8,"Bounded archive work")
		total_archived+=int(result.archived);total_retired+=int(result.retired)
		if not e.patches.has(source_key):break
	ck(total_archived==source_ids.size() and e.entities.size()==Ecology.MAX_ENTITIES-source_ids.size(),"Actual terminal records reclaimed")
	ck(e.archive.dead_individuals==e.event_counts.deaths and e.archive.packed_bytes<raw_bytes,"Death ledger and measured compressed footprint")
	for id in saved_records:
		ck(not e.entities.has(id) and e.owns_entity(id) and canonical(e,e.entity_record(id))==canonical(e,saved_records[id]),"Exact stable archived identity")
	ck(e.archive.patches.has(source_key) and bool(e.archive.patches[source_key][2]) and not e.patches.has(source_key),"Materialized empty patch cold journal")
	ck(e._ensure_patch(target_t,true) and e.patches[target_key].generated,"Deferred exact cohort retries after reclaimed resident slots")
	for a in target_plan:ck(e.entities.has(a.id),"Each deferred stable animal admitted once")
	var target_count:int=e.entities.size()
	ck(e._ensure_patch(target_t,true) and e.entities.size()==target_count,"Target revisit no births")
	ck(e._ensure_patch(source_t,true) and e.patches[source_key].generated and not e.archive.patches.has(source_key) and e.entities.size()==target_count,"Retired materialized patch rehydrates without respawn")
	for id in source_ids:ck(not e.entities.has(id),"Original terminal animal stays archived")
	# Re-retire the now empty patch and preserve complete archive in a
	# checksummed snapshot. Old resident cap remains explicit.
	for i in range(8):
		e.compact_inactive(64)
		if e.archive.patches.has(source_key):break
	ck(e.archive.patches.has(source_key),"Cold patch can retire again after exact rehydrate")
	var snapshot:Dictionary=e.snapshot()
	var f=Ecology.new();f.initialize(w,null,null,false)
	var restore_ok:bool=f.restore(JSON.parse_string(JSON.stringify(snapshot,"",true,true)))
	if not restore_ok or f.state_hash()!=e.state_hash():print("FULL_RESTORE_DEBUG ok=",restore_ok," diff=",first_difference(e._canonical(snapshot),f._canonical(f.snapshot())) if restore_ok else "restore rejected")
	ck(restore_ok and f.state_hash()==e.state_hash(),"Full cold archive exact save/load")
	var original_hash:String=f.state_hash()
	var bad:Dictionary=snapshot.duplicate(true);bad.archive.actors[first].sha256="0".repeat(64)
	ck(not f.restore(bad) and f.state_hash()==original_hash,"Archive checksum corruption rejected atomically")
	bad=snapshot.duplicate(true);bad.entities[first]=saved_records[first]
	ck(not f.restore(bad),"Overlapping resident and archived actor ID rejected")
	bad=snapshot.duplicate(true);bad.patches[source_key]=e.archive.unpack_patch(source_key)
	ck(not f.restore(bad),"Overlapping resident and retired patch rejected")
	bad=snapshot.duplicate(true);bad.archive.actors[first].raw_bytes=Archive.MAX_RAW_RECORD+1
	ck(not f.restore(bad),"Bounded archive raw decode")
	bad=snapshot.duplicate(true);bad.archive.dead_individuals+=1
	ck(not f.restore(bad),"Forged archived death ledger rejected")
	bad=snapshot.duplicate(true);bad.events.deaths-=1
	ck(not f.restore(bad),"Global represented death conservation")
	bad=snapshot.duplicate(true);bad.archive.patches[source_key][2]=false
	ck(not f.restore(bad),"Forged virgin-patch marker cannot respawn old W IDs")
	bad=snapshot.duplicate(true)
	var resident_id:String=bad.entities.keys()[0]
	bad.precision.actors[resident_id]["/lat"]="0000000000000000"
	ck(not f.restore(bad) and f.state_hash()==original_hash,"Forged exact coordinate companion rejected")
	bad=snapshot.duplicate(true);bad.precision.actors.erase(resident_id)
	ck(not f.restore(bad),"Incomplete precision companion rejected")
	# An otherwise correctly compressed live record is not eligible cold data.
	var forged_actor:Dictionary=saved_records[first].duplicate(true)
	forged_actor.alive=true;forged_actor.health=1000;forged_actor.action="idle"
	var forged_archive=Archive.new();ck(forged_archive.pack_actor(first,e._canonical(forged_actor)),"Corrupt fixture encoded with valid checksum")
	bad=snapshot.duplicate(true)
	bad.archive.packed_bytes=int(bad.archive.packed_bytes)-bad.archive.actors[first].payload.length()+forged_archive.actors[first].payload.length()
	bad.archive.actors[first]=forged_archive.actors[first]
	ck(not f.restore(bad),"Living actor cannot be forged into cold archive")
	# Forged extra terminal W ID at an actual unselected seeded slot, with
	# correct compression/checksums and matched global count, is still invalid.
	var unused:=""
	for slot in range(8):
		var proposed:="W:%s:%s:%d"%[w.world_seed,source_key,slot]
		if proposed not in source_ids:unused=proposed;break
	ck(not unused.is_empty(),"Unselected real seeded slot")
	if not unused.is_empty():
		var forged_extra:Dictionary=saved_records[first].duplicate(true);forged_extra.id=unused
		var writer=Archive.new();ck(writer.pack_actor(unused,e._canonical(forged_extra)),"Forge fixture compressed correctly")
		bad=snapshot.duplicate(true)
		bad.archive.actors[unused]=writer.actors[unused]
		bad.archive.packed_bytes=int(bad.archive.packed_bytes)+writer.packed_bytes
		bad.archive.dead_individuals=int(bad.archive.dead_individuals)+int(forged_extra.represented_count)
		bad.events.deaths=int(bad.events.deaths)+int(forged_extra.represented_count)
		ck(not f.restore(bad),"Extra nonexistent seeded W identity rejected")
	# Actual 512 resident patch cap, empty untouched land only. A water
	# reservoir is deliberately retained even when there is no actor nearby.
	var tiles=Ecology.new();tiles.initialize(w,null,null,true)
	var ocean:Vector2i=tiles.tile(0.0,0.0)
	var ocean_found:=false
	for i in range(0, w.environment.provinces.size(), 29):
		var geo:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		if w.sample(geo[0],geo[1],180).water=="ocean":
			ocean=tiles.tile(geo[0],geo[1]);ocean_found=true;break
	ck(ocean_found and tiles._ensure_patch(ocean,false),"Actual water stock fixture")
	var ocean_key:String=tiles.key(ocean)
	var first_empty:=""
	var first_row:Dictionary={}
	for i in range(Ecology.MAX_PATCHES-1):
		var t:Vector2i=source_t+Vector2i(100+i,100)
		ck(tiles._ensure_patch(t,false),"Empty land patch admission")
		if i==0:first_empty=tiles.key(t);first_row=tiles.patches[first_empty].duplicate(true)
	ck(tiles.patches.size()==Ecology.MAX_PATCHES,"Actual resident patch cap reached")
	var deferred_tile:Vector2i=source_t+Vector2i(100+Ecology.MAX_PATCHES,100)
	ck(not tiles._ensure_patch(deferred_tile,false),"Patch capacity defers new untouched source")
	var water_before:Dictionary=tiles.patches[ocean_key].duplicate(true)
	var retired_fixture:Dictionary=tiles.compact_inactive(Archive.MAX_WORK)
	ck(retired_fixture.retired>0 and retired_fixture.retired<=8 and retired_fixture.work<=Archive.MAX_WORK,"Bounded empty patch capacity reclaimed")
	ck(tiles.patches.has(ocean_key) and tiles.patches[ocean_key]==water_before,"Water stock retained, no bogus frozen regeneration")
	ck(tiles._ensure_patch(deferred_tile,false),"New patch fits reclaimed capacity")
	var reclaimed_id:String=tiles.archive.patches.keys()[0]
	var reclaimed_row:Dictionary=tiles.archive.unpack_patch(reclaimed_id)
	ck(tiles._ensure_patch(Vector2i(reclaimed_row.row,reclaimed_row.col),false) and tiles.patches[reclaimed_id]==reclaimed_row and not tiles.archive.patches.has(reclaimed_id),"Untouched patch exact rehydration")
	# Small isolated actual living control: archived empty terminal records
	# do not affect the remaining live individual's precise completed updates.
	var small=Ecology.new();small.initialize(w,null,null,true)
	var a_id:String=small.create_test_actor("FAU-000015",origin[0],origin[1],"female")
	var b_id:String=small.create_test_actor("PAN-000053",origin[0],origin[1],"female")
	ck(not a_id.is_empty() and not b_id.is_empty(),"Synthetic live/dead parity fixture")
	small._kill(small.entities[a_id],"QA parity fixture")
	ck(consume_carcass(small,a_id,b_id),"Actual parity carcass depletion")
	var s2=Ecology.new();s2.initialize(w,null,null,true)
	ck(s2.restore(small.snapshot()),"Uncompacted control restore")
	var compacted:Dictionary=small.compact_inactive(1)
	ck(int(compacted.work)<=1,"One unit maintenance budget")
	for i in range(4):small.compact_inactive(8)
	ck(small.archive.actors.has(a_id),"Parity terminal archived")
	advance(small,8,1);advance(s2,8,100)
	ck(canonical(small,resident_complete(small))==canonical(s2,resident_complete(s2)) and small.event_counts==s2.event_counts,"Live simulation exact same completed state; cold terminal equivalent")
	# Exact partial accelerated-day fraction and pending queue survive JSON.
	var extra:String=small.create_test_actor("FAU-000015",origin[0],origin[1],"female")
	ck(not extra.is_empty(),"Second live actor for pending day")
	var q:Dictionary=small.advance_days(1,1)
	ck(small.fast_day!=0 and q.busy and small.compact_inactive(32).blocked,"Pending daily queue prevents archive mutation")
	var pending_save:Dictionary=JSON.parse_string(JSON.stringify(small.snapshot(),"",true,true))
	var day_peer=Ecology.new();day_peer.initialize(w,null,null,true)
	ck(day_peer.restore(pending_save) and day_peer.fast_fraction==small.fast_fraction and day_peer.state_hash()==small.state_hash(),"Exact pending fraction and archive replay")
	while int(small.tick)/Ecology.DAY_TICKS<1:small.advance_days(1,1)
	while int(day_peer.tick)/Ecology.DAY_TICKS<1:day_peer.advance_days(1,64)
	ck(small.state_hash()==day_peer.state_hash(),"Completed daily archive parity across budgets")
	# Combined world persistence with actual plant stock and archive present.
	var eco=Ecology.new();eco.initialize(w,Plants.new(w.world_seed),null,false)
	ck(eco._ensure_patch(source_t,true),"Actual plant-bearing world seeded")
	var one:String=eco.entities.keys()[0];var victim:Dictionary=eco.entities[one]
	eco._kill(victim,"QA combined archive fixture")
	var model:="PAN-000053" if victim.species_key!=eco.profiles["PAN-000053"].species_key else "PAN-000049"
	var consumer:Array=eco.admit_managed("qa:combined",model,victim.lat,victim.lon,1,0)
	ck(not consumer.is_empty() and consume_carcass(eco,one,consumer[0]),"Combined actual finite carcass")
	var plants_before:Dictionary=eco.plants.snapshot()
	eco.compact_inactive(64)
	ck(eco.archive.actors.has(one) and eco.plants.snapshot()==plants_before and eco.patches.has(source_key),"No plant stock or plant-bearing patch altered by actor archive")
	var session=Session.new();ck(session.configure(w) and session.ensure_gathering(eco),"Combined authority")
	var path="user://qa_ecology_archive_session.json"
	for suffix in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	ck(session.save(eco,path),"Combined journal atomic save: "+str(session.save_status))
	var loaded:Dictionary=session.restore_file(path)
	if loaded.is_empty() or loaded.ecology.state_hash()!=eco.state_hash():print("COMBINED_RESTORE_DEBUG status=",session.save_status," diff=",first_difference(eco._canonical(eco.snapshot()),loaded.ecology._canonical(loaded.ecology.snapshot())) if not loaded.is_empty() else "restore rejected")
	ck(not loaded.is_empty() and loaded.ecology.state_hash()==eco.state_hash() and canonical(eco,loaded.ecology.entity_record(one))==canonical(eco,eco.entity_record(one)),"Combined persisted archive exact")
	for suffix in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("ARCHIVE_QA tested=",tested," failures=",errors," native_cold=",total_archived," retired=",total_retired," raw_bytes=",raw_bytes," packed_ascii_bytes=",e.archive.packed_bytes," deferred_cohort=",target_plan.size()," resident=",e.entities.size()," archived=",e.archive.actors.size()," actual_plants=",eco.plant_locations.size()," empty_patch_slots_reclaimed=",retired_fixture.retired," archive_actor_json_bytes=",JSON.stringify(e.archive.actors,"",true,true).to_utf8_buffer().size()," precision_json_bytes=",JSON.stringify(snapshot.precision,"",true,true).to_utf8_buffer().size())
	quit(1 if errors else 0)
