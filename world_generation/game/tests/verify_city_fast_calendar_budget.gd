extends SceneTree
## Check the automatic fast-forward scheduler's work bounds and day gate.
## Ecological determinism under work-budget changes is also covered by the
## existing long-calendar, livestock and real city save/replay suites.
const Living=preload("res://game/scripts/living_world.gd")
class ProbeEcology extends RefCounted:
	var calls:Array=[]
	var remaining:=20
	var delay_usec:=0
	func advance_days(day:int,budget:int)->Dictionary:
		calls.append([day,budget])
		if delay_usec>0:OS.delay_usec(delay_usec)
		remaining=maxi(0,remaining-1)
		return {"remaining":remaining,"busy":remaining>0}
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func run()->void:
	var scene=Living.new()
	var owner:=ProbeEcology.new()
	scene.ecology=owner
	for speed in [0.0,1.0,5.0]:
		owner.calls.clear();owner.remaining=20;scene.game_speed=speed
		scene._advance_automatic_city_day(7,.016)
		ck(owner.calls==[[7,48]],"Normal or paused speed retains original one deterministic work slice")
	owner.calls.clear();owner.remaining=20;scene.game_speed=120.0
	scene._advance_automatic_city_day(7,.05)
	ck(owner.calls==[[7,48]],"Slow frame receives no extra calendar work")
	owner.calls.clear();owner.remaining=20;scene.game_speed=8.0
	scene._advance_automatic_city_day(7,.016)
	ck(owner.calls.size()>=1 and owner.calls.size()<=2 and owner.calls.all(func(row):return row==[7,48]),"Eight-times speed stays within two same-day slices")
	owner.calls.clear();owner.remaining=20;scene.game_speed=120.0
	scene._advance_automatic_city_day(7,.016)
	ck(owner.calls.size()>=1 and owner.calls.size()<=4 and owner.calls.all(func(row):return row==[7,48]),"Fast speed is bounded to 192 same-day work units")
	owner.calls.clear();owner.remaining=1
	scene._advance_automatic_city_day(7,.016)
	ck(owner.calls==[[7,48]],"Completed target never advances another day in the same frame")
	owner.calls.clear();owner.remaining=20;owner.delay_usec=4000
	scene._advance_automatic_city_day(7,.016)
	ck(owner.calls==[[7,48]],"Already-expensive first slice prevents any extra work")
	scene.free()
	print("CITY_FAST_CALENDAR_BUDGET_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
