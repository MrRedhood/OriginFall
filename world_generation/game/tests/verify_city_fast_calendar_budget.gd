extends SceneTree
## Check the automatic fast-forward scheduler's work bounds and day gate.
## Ecological determinism under work-budget changes is also covered by the
## existing long-calendar, livestock and real city save/replay suites.
const Living=preload("res://game/scripts/living_world.gd")
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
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
	for speed in [0.0,1.0,2.0]:
		owner.calls.clear();owner.remaining=20;scene.game_speed=speed
		scene._advance_automatic_city_day(7,.016)
		ck(owner.calls==[[7,48]],"Normal or paused speed retains original one deterministic work slice")
	owner.calls.clear();owner.remaining=20;scene.game_speed=5.0
	scene._advance_automatic_city_day(7,.05)
	ck(owner.calls==[[7,48]],"Slow frame receives no extra calendar work")
	owner.calls.clear();owner.remaining=20;scene.game_speed=3.0
	scene._advance_automatic_city_day(7,.016)
	ck(owner.calls.size()>=1 and owner.calls.size()<=2 and owner.calls.all(func(row):return row==[7,48]),"Three-times speed stays within two same-day slices")
	owner.calls.clear();owner.remaining=20;scene.game_speed=120.0
	ck(scene.game_speed==5.0,"Historical developer rate clamps to supported five-times maximum")
	scene._advance_automatic_city_day(7,.016)
	ck(owner.calls.size()>=1 and owner.calls.size()<=3 and owner.calls.all(func(row):return row==[7,48]),"Fast speed bounded to 144 same-day work units")
	ck(Calendar.PLAYER_SPEEDS==[0.0,1.0,2.0,3.0,5.0],"Only player-supported time rates")
	for old_speed in [4.0,8.0,30.0,120.0]:
		scene.game_speed=old_speed
		ck(scene.game_speed==5.0,"Legacy request safely clamps to 5x "+str(old_speed))
	for rate in [1.0,2.0,3.0,5.0]:
		var due:=Calendar.day_seconds(7)
		ck(is_equal_approx(Calendar.live_credit(7,0.0,due/rate,rate),due),"Same civil day purchased at supported speed "+str(rate))
		ck(is_equal_approx(Calendar.live_credit(7,0.0,(due+.02)/rate,rate),due+.02),"Ordinary frame residual conserved "+str(rate))
	ck(Calendar.live_credit(7,1.25,180.0,0.0)==1.25,"Pause never accrues calendar credit")
	ck(Calendar.live_credit(7,0.0,3600.0,5.0)==2.0*Calendar.day_seconds(7),"Bounded live catch-up debt after a long frame")
	for day in range(365):
		var two_days:=Calendar.day_seconds(day)+Calendar.day_seconds(day+1)
		ck(is_equal_approx(Calendar.live_credit(day,0.0,3600.0,5.0),two_days),"Exact due and next-day debt at calendar day "+str(day))
	scene.game_speed=3.0
	scene._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	ck(scene.effective_speed()==0.0 and scene.game_speed==3.0,"Background suspends actual clock without replacing user speed")
	scene._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	ck(scene.effective_speed()==3.0 and scene._discard_resume_delta,"Resume discards only first untrusted wake delta")
	scene.game_speed=5.0
	owner.calls.clear();owner.remaining=1
	scene._advance_automatic_city_day(7,.016)
	ck(owner.calls==[[7,48]],"Completed target never advances another day in the same frame")
	owner.calls.clear();owner.remaining=20;owner.delay_usec=4000
	scene._advance_automatic_city_day(7,.016)
	ck(owner.calls==[[7,48]],"Already-expensive first slice prevents any extra work")
	scene.free()
	print("CITY_FAST_CALENDAR_BUDGET_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
