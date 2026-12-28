extends SceneTree
const Constructor=preload("res://game/scripts/building_construction.gd")
const Workforce=preload("res://game/scripts/originai_workforce.gd")
const Planet=preload("res://planet_world.gd")
class NativeSession extends RefCounted:
	var day:=0
	var seed: String
	var wrong_report:=false
	var failed_after_tick:=false
	var last_request: Dictionary
	func request(text: String) -> String:
		var p: Dictionary=JSON.parse_string(text)
		last_request=p
		match p.op:
			"start":
				seed=p.seed;day=0
				return JSON.stringify({"ok":true})
			"view":
				return JSON.stringify({"ok":true,"seed":seed,"day":str(day),"rows":[],"posts":[],"magic":{"research":0}})
			"catalog":
				return JSON.stringify({"ok":true,"roles":[]})
			"tick":
				day+=1
				if failed_after_tick:
					return JSON.stringify({"ok":false})
				return JSON.stringify({"ok":true,"day":str(day+int(wrong_report)),"magic":{"research":0}})
			"save":
				return JSON.stringify({"ok":true,"hex":JSON.stringify({"day":day,"seed":seed})})
			"load":
				var data: Dictionary=JSON.parse_string(p.hex)
				seed=data.seed;day=int(data.day)
				return JSON.stringify({"ok":true})
		return JSON.stringify({"ok":false})
class TestWorkforce extends Workforce:
	func _new_session() -> Object:
		return NativeSession.new()
var checks:=0
var failures:=0
func check(ok: bool, label: String):
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
func owner_at(planet: Object, day: int):
	var owner=Constructor.new()
	owner._world=planet
	owner._world_seed=planet.world_seed
	owner._defs={"fixture":{}}
	owner._day=day
	owner._stock=RefCounted.new()
	return owner
func session_at(owner: Object, planet: Object):
	var session=TestWorkforce.new()
	assert(session.start(owner,planet,[0.0,0.0],1,1,{},{}))
	return session
func _initialize():
	var planet=Planet.new()
	var owner=owner_at(planet,12)
	var district=session_at(owner,planet)
	check(owner.follow_calendar(district),"attach on nonzero day")
	check(not district.tick().ok and district._session.day==0,"attached manual tick rejected")
	check(not district.tick_calendar(owner,13).ok and district._session.day==0,"no owner dispatch outside actual pending calendar step")
	check(owner.advance_budget(13,1).ok and owner.current_day()==13 and district._session.day==1,"actual owner one daily native tick")
	check(owner.advance_budget(13,1).ok and district._session.day==1,"repeat target no duplicate tick")
	var save=district.checkpoint()
	check(save.version==3 and save.calendar.owner_start==12 and save.calendar.native_start=="0" and save.calendar.owner_day==13 and save.calendar.native_day=="1","explicit late start anchors")
	# Use the actual independent-session serialized shape and envelope/checksum
	# convention. The construction owner itself restores from parsed JSON.
	var payload:=JSON.stringify({"schema":4,"world_seed":str(planet.world_seed),"preview_mode":"independent_manual_workshop","construction":owner.snapshot(),"district":save},"",true,true)
	var encoded:=JSON.stringify({"sha256":payload.sha256_text(),"payload":payload})
	var envelope: Dictionary=JSON.parse_string(encoded)
	check(envelope.payload.sha256_text()==envelope.sha256,"session-format checksum roundtrip")
	var decoded: Dictionary=JSON.parse_string(envelope.payload)
	check(decoded.district.version is float and decoded.district.calendar.owner_day is float and decoded.district.calendar.native_day is String,"actual JSON numeric/string shape")
	var restored_owner=owner_at(planet,0)
	check(restored_owner.restore(decoded.construction) and restored_owner.current_day()==13,"actual construction restore from session-form JSON")
	var restored=TestWorkforce.new()
	check(restored.restore(restored_owner,planet,decoded.district,true),"same-day version3 JSON restore")
	for invalid_version in [true,false,"3",0,4,3.5,null,[],{},NAN,INF]:
		var invalid:Dictionary=save.duplicate(true)
		invalid.version=invalid_version
		check(not TestWorkforce.new().restore(owner_at(planet,13),planet,invalid,true),"malformed version rejected: "+str(invalid_version))
	var absent_version:Dictionary=save.duplicate(true)
	absent_version.erase("version")
	check(not TestWorkforce.new().restore(owner_at(planet,13),planet,absent_version,true),"absent version")
	var downgrade:Dictionary=save.duplicate(true)
	downgrade.version=2
	check(not TestWorkforce.new().restore(owner_at(planet,13),planet,downgrade,true),"v3 anchor cannot be silently ignored")
	var missing_calendar:Dictionary=save.duplicate(true)
	missing_calendar.erase("calendar")
	check(not TestWorkforce.new().restore(owner_at(planet,13),planet,missing_calendar,true),"v3 requires anchor")
	for invalid_day in [true,false,"13",-1,40000001,13.5,null,[],NAN,INF]:
		for field in ["owner_day","owner_start"]:
			var invalid:Dictionary=save.duplicate(true)
			invalid.calendar[field]=invalid_day
			check(not TestWorkforce.new().restore(owner_at(planet,13),planet,invalid,true),"malformed "+field+": "+str(invalid_day))
	for invalid_day in [0,1.0,true,false,"+1","01","1.0","1e0","-1","10000000000001","",null,[]]:
		for field in ["native_day","native_start"]:
			var invalid:Dictionary=save.duplicate(true)
			invalid.calendar[field]=invalid_day
			check(not TestWorkforce.new().restore(owner_at(planet,13),planet,invalid,true),"malformed "+field+": "+str(invalid_day))
	check(restored_owner.follow_calendar(restored),"attach restored pair")
	check(restored_owner.advance_budget(15,2).ok and restored_owner.current_day()==15 and restored._session.day==3,"resume deterministic offset")
	check(owner.advance_budget(15,2).ok and district.checkpoint()==restored.checkpoint(),"split/replay checkpoint equality")
	var future=owner_at(planet,15)
	check(not TestWorkforce.new().restore(future,planet,save,true),"reject stale same-seed native save")
	var wrong_day=save.duplicate(true)
	wrong_day.calendar.native_day="2"
	check(not TestWorkforce.new().restore(restored_owner,planet,wrong_day,true),"reject falsified native day")
	var wrong_offset=save.duplicate(true)
	wrong_offset.calendar.owner_start=11
	check(not TestWorkforce.new().restore(owner_at(planet,13),planet,wrong_offset,true),"reject invalid offset")
	var wrong_field=save.duplicate(true)
	wrong_field.calendar.native_start="00"
	check(not TestWorkforce.new().restore(owner_at(planet,13),planet,wrong_field,true),"reject noncanonical day")
	var legacy=save.duplicate(true)
	legacy.version=2;legacy.erase("calendar")
	check(not TestWorkforce.new().restore(owner_at(planet,13),planet,legacy,true),"legacy late-start offset cannot be proven")
	var legacy_owner=owner_at(planet,1)
	var legacy_attached=TestWorkforce.new()
	check(legacy_attached.restore(legacy_owner,planet,legacy,true),"zero offset v2 legacy accepted")
	check(legacy_owner.follow_calendar(legacy_attached) and legacy_owner.advance_budget(2,1).ok and legacy_attached._session.day==2,"legacy continues")
	var legacy_v1=legacy.duplicate(true);legacy_v1.version=1
	check(TestWorkforce.new().restore(owner_at(planet,1),planet,JSON.parse_string(JSON.stringify(legacy_v1)),true),"legacy v1 zero offset parsed-float version accepted")
	check(TestWorkforce.new().restore(owner_at(planet,1),planet,JSON.parse_string(JSON.stringify(legacy)),true),"legacy v2 zero offset parsed-float version accepted")
	var manual=TestWorkforce.new()
	check(manual.restore(owner_at(planet,13),planet,legacy),"standalone legacy late starts preserved")
	check(manual.tick().ok and manual.checkpoint().version==2,"manual ticks unchanged")
	var second_owner=owner_at(planet,15)
	check(not second_owner.follow_calendar(district),"cross-owner attach rejected even same day")
	check(not district.tick_calendar(second_owner,16).ok,"cross-owner tick rejected")
	check(not owner.follow_calendar(session_at(owner,planet)),"can't silently replace attached authority")
	# Simulate a native transaction that moved the day before returning error.
	district._session.failed_after_tick=true
	check(not owner.advance_budget(16,1).ok and owner.current_day()==15 and district._session.day==4,"unexpected failure not committed locally")
	district._session.failed_after_tick=false
	check(not owner.advance_budget(16,1).ok and district._session.day==4,"retry cannot double-advance")
	check(district.checkpoint().is_empty(),"mismatched checkpoint refused")
	# Synchronous API malformed success likewise fails closed before retry.
	var odd_owner=owner_at(planet,1)
	var odd=session_at(odd_owner,planet)
	check(odd_owner.follow_calendar(odd),"new attachment")
	odd._session.wrong_report=true
	check(not odd_owner.advance_budget(2,1).ok and odd_owner.current_day()==1,"unexpected response day rejected")
	odd._session.wrong_report=false
	check(not odd_owner.advance_budget(2,1).ok and odd._session.day==1,"malformed success cannot replay")
	# An expired weak ref is not permission to skip a required district day.
	var abandoned_owner=owner_at(planet,0)
	var abandoned=session_at(abandoned_owner,planet)
	check(abandoned_owner.follow_calendar(abandoned),"new district")
	abandoned=null
	check(not abandoned_owner.advance_budget(1,1).ok and abandoned_owner.current_day()==0,"missing attached district blocks progression")
	var revised_owner=owner_at(planet,0)
	var revised=session_at(revised_owner,planet)
	check(revised_owner.follow_calendar(revised),"revision fixture")
	revised_owner._view_binding_revision+=1
	check(not revised_owner.advance_budget(1,1).ok and revised.checkpoint().is_empty(),"stale same-object owner revision cannot tick or save")
	print("DISTRICT_CALENDAR_FIX ",checks," assertions, failures=",failures)
	quit(1 if failures else 0)

