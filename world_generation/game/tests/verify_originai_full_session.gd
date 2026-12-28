extends SceneTree
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const PATH="user://qa_district_chronology_full_native.json"
var checks:=0
var failures:=0
func ck(v:bool,msg:String)->void:
	checks+=1
	if not v:failures+=1;push_error(msg)
func _initialize()->void: call_deferred("run")
func advance(s: Object,e: Object,target:int,budget:int)->bool:
	var loops:=0
	while int(e.tick)/Ecology.DAY_TICKS<target and loops<20000:
		e.advance_days(target,budget)
		loops+=1
	while not s.synchronized(target) and loops<40000:
		var result:Dictionary=s.advance(target,budget)
		if not result.ok:
			push_error(str(result));return false
		loops+=1
	return s.synchronized(target) and int(e.tick)/Ecology.DAY_TICKS==target
func run():
	var w=World.new()
	ck(w.load_atlas(),"actual reference atlas")
	var base=Session.new()
	ck(base.configure(w),"actual independent session catalog")
	var e=Ecology.new()
	ck(e.initialize(w,Plants.new(w.world_seed),null,false) and base.ensure_gathering(e),"actual local nonfixture ecology")
	if failures>0:quit(1);return
	ck(advance(base,e,1,32),"actual calendar day1 before district")
	ck(base.start_district([0.0,0.0],1,8,{"farms":0,"wells":0,"workshops":0,"trees":0},{"food":0,"water":0,"timber":0,"tools":0}),"actual late district start via actual native protocol")
	if failures>0:quit(1);return
	var day1=base.snapshot(e)
	ck(day1.district.calendar.owner_start==1 and day1.district.calendar.native_day=="0","actual start anchor")
	ck(advance(base,e,2,1),"actual budgeted calendar day2")
	var day2=base.snapshot(e)
	ck(day2.district.calendar.owner_day==2 and day2.district.calendar.native_day=="1","actual attached day receipt")
	ck(base.save(e,PATH),"actual file save, envelope checksum and stage revalidation")
	var peer=Session.new()
	ck(peer.configure(w),"fresh independent session")
	var loaded=peer.restore_file(PATH)
	ck(not loaded.is_empty() and peer.synchronized(2),"actual whole-session file restore")
	if loaded.is_empty():quit(1);return
	ck(not peer.district.tick().ok,"attached direct tick denied after actual reload")
	ck(peer.district.checkpoint()==day2.district,"exact checkpoint after complete restore")
	var stale:Dictionary=day2.duplicate(true)
	stale.district=day1.district.duplicate(true)
	var before: Object=peer.construction
	ck(peer.load_snapshot(stale).is_empty() and peer.construction==before,"same-seed stale district owner blocked before swapping valid session")
	var malformed:Dictionary=day2.duplicate(true)
	malformed.district.calendar.native_day="2"
	ck(peer.load_snapshot(malformed).is_empty() and peer.construction==before,"bad district day rejects actual whole session")
	var legacy:Dictionary=day2.duplicate(true)
	legacy.district.version=2;legacy.district.erase("calendar")
	ck(peer.load_snapshot(legacy).is_empty(),"unprovable late-start legacy rejected as whole session")
	ck(advance(base,e,3,11) and advance(peer,loaded.ecology,3,64),"whole-session replay different budget")
	ck(base.district.checkpoint()==peer.district.checkpoint() and base.production.snapshot()==peer.production.snapshot(),"attached calendar and inventory deterministic replay")
	var directory=DirAccess.open("user://")
	for name in directory.get_files():
		if name.begins_with("qa_district_chronology_full_native"):directory.remove(name)
	print("FULL_SESSION_DISTRICT_NATIVE checks=",checks," failures=",failures)
	quit(1 if failures else 0)

