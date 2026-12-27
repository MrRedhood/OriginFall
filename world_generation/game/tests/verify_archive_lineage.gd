extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Archive=preload("res://game/scripts/ecology_archive.gd")
var failures:=0
var checks:=0
func ck(v:bool,m:String)->void:
	checks+=1
	if not v:failures+=1;push_error(m)
func _initialize()->void:call_deferred("run")
func consume(e:RefCounted,victim:String,consumer:String)->bool:
	var b:Dictionary=e.entities[victim];var a:Dictionary=e.entities[consumer]
	e._kill(b,"QA lineage fixture")
	var guard:=0
	while b.carcass_remaining>0 and guard<20000:
		if not e._feed(a,e.profiles[a.species_id],[{"id":victim,"distance":0.0}]):return false
		guard+=1
	return b.carcass_remaining==0 and b.carcass_created==b.carcass_consumed
func canon(e:RefCounted,v:Variant)->String:return JSON.stringify(e._canonical(v),"",true,true)
func run()->void:
	var w=World.new()
	if not w.load_atlas():quit(1);return
	var e=Ecology.new();e.initialize(w,null,null,true)
	var pos:Array=[]
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i]!=4:continue
		pos=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		if w.sample(pos[0],pos[1],180).water=="none":break
		pos=[]
	ck(not pos.is_empty(),"Real suitable land")
	if pos.is_empty():quit(1);return
	var managed:Array=e.admit_managed("qa:registered-herd","PAN-000026",pos[0],pos[1],1,0)
	var consumer:String=e.create_test_actor("PAN-000053",pos[0],pos[1],"female")
	ck(managed.size()==1 and not consumer.is_empty(),"Explicit synthetic managed source")
	if managed.is_empty() or consumer.is_empty():quit(1);return
	# Explicit controlled fixture shares ownership; actual carcass consumption
	# is still performed only by the normal finite resource function.
	e.entities[consumer].owner="qa:registered-herd"
	ck(consume(e,managed[0],consumer),"Actual managed carcass exhausted")
	var managed_record:Dictionary=e.entities[managed[0]].duplicate(true)
	e.compact_inactive(32)
	ck(e.archive.actors.has(managed[0]) and canon(e,e.entity_record(managed[0]))==canon(e,managed_record),"Exact M terminal archive")
	# Existing controlled-lifecycle fixture: genuine gestation and birth
	# proposal, not a synthetic invented B record. Keep parent identities.
	var sire:String=e.create_test_actor("PAN-000026",pos[0],pos[1],"male")
	var dam:String=e.create_test_actor("PAN-000026",pos[0],pos[1],"female")
	for id in [sire,dam]:
		e.entities[id].owner="qa:lineage"
	var day:=0
	for d in range(1,2001):
		for id in [sire,dam]:
			e.entities[id].hunger=0;e.entities[id].thirst=0;e.entities[id].fatigue=0;e.entities[id].health=1000
		e._lifecycle_update(e.entities[sire],e.profiles[e.entities[sire].species_id],d)
		e._lifecycle_update(e.entities[dam],e.profiles[e.entities[dam].species_id],d)
		if e.event_counts.births>0:day=d;break
	ck(day>=283 and e.birth_events.size()==1,"Actual birth receipt and elapsed gestation")
	var child:=""
	for id in e.entities:
		if id.begins_with("B:") and e.entities[id].mother_id==dam:child=id;break
	ck(not child.is_empty() and e.entities[child].father_id==sire,"Exact B genealogy")
	if child.is_empty():quit(1);return
	e.entities[consumer].owner="qa:lineage"
	ck(consume(e,child,consumer),"Actual B carcass exhausted")
	var child_record:Dictionary=e.entities[child].duplicate(true)
	e.compact_inactive(32)
	ck(e.archive.actors.has(child) and canon(e,e.entity_record(child))==canon(e,child_record),"Exact B terminal archive")
	var s:Dictionary=e.snapshot()
	var peer=Ecology.new();peer.initialize(w,null,null,true)
	ck(peer.restore(JSON.parse_string(JSON.stringify(s,"",true,true))) and peer.state_hash()==e.state_hash(),"Actual M+B lineage archive persisted")
	var before:String=peer.state_hash()
	var bad:Dictionary=s.duplicate(true)
	var record:Dictionary=managed_record.duplicate(true);record.owner="qa:unknown"
	var fake=Archive.new();fake.pack_actor(managed[0],e._canonical(record))
	bad.archive.packed_bytes=int(bad.archive.packed_bytes)-bad.archive.actors[managed[0]].payload.length()+fake.actors[managed[0]].payload.length()
	bad.archive.actors[managed[0]]=fake.actors[managed[0]]
	ck(not peer.restore(bad) and peer.state_hash()==before,"Managed archived actor without admission owner rejected")
	bad=s.duplicate(true);bad.birth_events.clear()
	ck(not peer.restore(bad),"Missing genuine archived B birth receipt rejected")
	print("ARCHIVE_LINEAGE checks=",checks," failures=",failures," birth_day=",day," archive_records=",e.archive.actors.size())
	quit(1 if failures else 0)
