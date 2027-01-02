extends "res://game/tests/verify_city_blueprint_planning.gd"
const Live=preload("res://game/scripts/living_world.gd")
const Clock=preload("res://game/scripts/settlement_calendar.gd")
const AnimalView=preload("res://game/scripts/animal_animation_presenter.gd")
const Residents=preload("res://game/scripts/settler_view.gd")
class HeadlessClock extends Live:
	func _present(_delta:float)->void:pass # skips only optional art, all owners real
func run()->void:
	var w:=FlatWorld.new();check(w.configure_virtual(20270102,500000),"Actual planar world")
	var s:=Session.new();check(s.configure(w),"Actual connected city session")
	var l:=HeadlessClock.new();root.add_child(l);l.set_process(false)
	check(l._reset(w) and s.ensure_gathering(l.ecology),"Actual living ecology owner and connected gathering")
	var camp:Array=w.from_global_meters(w.side_length_m/2,w.side_length_m/2)
	check(s.found_camp(camp[0],camp[1]),"Actual thirty citizen start")
	l.ready_for_life=true
	l.calendar_gate=func(day:int):return s.synchronized(day)
	var before_food:int=s.survival.ration_reserve_view().food
	var before_water:int=s.survival.ration_reserve_view().water
	for rate in [1.0,2.0,3.0,5.0]:
		var day:int=l.ecology.tick/21600
		var previous_environment:=l.environment_seconds
		var due:=Clock.day_seconds(day)
		l.city_calendar_credit=0.0;l.game_speed=rate
		l._process((due+.001)/rate)
		check(is_equal_approx(l.environment_seconds-previous_environment,due+.001),"Same environment-time passage for rate "+str(rate))
		l.game_speed=0.0
		for step in 240:
			l._process(0.0)
			var actual_day:int=l.ecology.tick/21600
			s.advance(actual_day,48)
			if actual_day==day+1 and s.synchronized(actual_day):break
		check(l.ecology.tick/21600==day+1 and s.synchronized(day+1) and s.survival.last_day==day+1 and s.construction.current_day()==day+1,"Real shared day boundary at rate "+str(rate))
		check(s.survival.ration_reserve_view().food==before_food-(day+1)*30 and s.survival.ration_reserve_view().water==before_water-(day+1)*30,"One finite ration per resident on completed day "+str(day+1))
	var before_skip:int=l.ecology.tick
	var environment_before:=l.environment_seconds
	l._process(180.0)
	check(l.ecology.tick==before_skip and l.environment_seconds==environment_before,"Paused time and actual ecology frozen")
	l.city_calendar_credit=0.0;l.game_speed=5.0
	l._notification(Node.NOTIFICATION_APPLICATION_PAUSED);l._process(180.0)
	check(l.ecology.tick==before_skip and l.city_calendar_credit==0.0,"Hidden application cannot bank or buy time")
	l._notification(Node.NOTIFICATION_APPLICATION_RESUMED);l._process(180.0)
	check(l.ecology.tick==before_skip and l.city_calendar_credit==0.0,"Resume does not accept wall-clock gap")
	l.restore_city_calendar_credit(2160.0)
	check(l.city_calendar_credit<=Clock.day_seconds(4),"Legacy high-speed backlog conservatively bounded on restore")
	l.game_speed=0.0
	check(s.production.audit().valid and s.survival.living_count()==30,"Finite actual owner receipts remain valid")
	var av:=AnimalView.new()
	var player:=AnimationPlayer.new()
	var st:Dictionary={"animation":player,"resolved":"walk"}
	for rate in [1.0,2.0,3.0,5.0]:
		av._apply_visual_clock(st,{"visual_speed":rate,"visual_in_motion":true,"visual_paused":false})
		check(player.speed_scale==rate and st.playback_speed==rate,"Real AnimationPlayer wildlife clip speed "+str(rate))
	av._apply_visual_clock(st,{"visual_speed":5.0,"visual_in_motion":true,"visual_paused":true})
	check(player.speed_scale==0.0,"Paused wildlife clip")
	player.free();av.free()
	var view:=Residents.new()
	var actor:=Node3D.new();var motion:=AnimationPlayer.new();motion.name="CitizenMotion";actor.add_child(motion);view.add_child(actor)
	view.actors[0]=actor
	for rate in [2.0,3.0,5.0,0.0]:
		view.set_simulation_speed(rate)
		check(motion.speed_scale==rate,"Actual citizen AnimationPlayer rate "+str(rate))
	view.free()
	print("ORIGINFALL_CONNECTED_SPEED_QA checks=",checks," failures=",failures)
	l.free()
	quit(1 if failures else 0)
