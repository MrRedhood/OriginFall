extends SceneTree
# Isolated input fixture. All coordinates are test viewport pixels.
const PEOPLE := {17: "Asha", 42: "Nikhil"}
var target := 17
var following := -1
var distance_m := 40
var actions := 0
var failures := 0
var touches := 0
var captured := -1

func touch_input(event: InputEvent, button: Button) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			if captured == -1:
				captured = event.index
		elif captured == event.index:
			captured = -1
			if not event.canceled and Rect2(Vector2.ZERO,button.size).has_point(event.position):
				touches += 1
				tap(button.text)
		button.accept_event()

func finger(view: SubViewport, point: Vector2, down: bool, id: int = 0, cancel: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = id
	event.position = point
	event.pressed = down
	event.canceled = cancel
	view.push_input(event,true)


func tap(which: String) -> void:
	actions += 1
	match which:
		"Next":
			target = 42 if target == 17 else 17
			following = -1
		"Follow": following = target
		"Near": distance_m = maxi(5, distance_m - 5)
		"Far": distance_m = mini(100, distance_m + 5)

func expect(ok: bool, why: String) -> void:
	if not ok:
		printerr(why)
		failures += 1

func _initialize() -> void:
	call_deferred("scenario")

func follow_step(camera: Camera3D, citizens: Dictionary) -> void:
	if not citizens.has(following):
		following = -1
		return
	var focus: Vector3 = citizens[following].global_position
	camera.global_position = focus + Vector3(0,0.6,0.8)*distance_m
	camera.look_at(focus,Vector3.UP)
	expect(is_equal_approx(camera.global_position.distance_to(focus),float(distance_m)), "camera range")
	expect((-camera.global_basis.z).dot(camera.global_position.direction_to(focus))>0.9999, "camera direction")

func scenario() -> void:
	for safe in [Rect2i(12,28,216,260),Rect2i(24,18,270,210),Rect2i(16,52,328,540),Rect2i(64,8,504,256),Rect2i(4,22,152,220)]:
		var view := SubViewport.new()
		view.size = safe.end + Vector2i(12,24)
		root.add_child(view)
		var camera := Camera3D.new()
		view.add_child(camera)
		var citizens := {}
		for uid in PEOPLE:
			var person := Node3D.new()
			view.add_child(person)
			person.position = Vector3(uid,0,2)
			citizens[uid] = person
		var label := Label.new()
		view.add_child(label)
		label.position = safe.position
		label.size = Vector2(safe.size.x,36)
		label.add_theme_font_size_override("font_size",14)
		var buttons: Dictionary = {}
		var columns := mini(4, floori((safe.size.x + 4)/52.0))
		var names := ["Next","Follow","Near","Far"]
		for i in names.size():
			var button := Button.new()
			view.add_child(button)
			button.add_theme_font_size_override("font_size",10)
			button.text = names[i]
			button.tooltip_text = ["Select next citizen","Follow named citizen","Zoom in to 5 metres","Zoom out"][i]
			button.size = Vector2(48,48)
			button.position = Vector2(safe.position.x + 52*(i%columns),safe.end.y - 48 - 52*floori(float(i)/columns))
			button.pressed.connect(tap.bind(names[i]))
			button.gui_input.connect(touch_input.bind(button))
			buttons[names[i]] = button
		await process_frame
		target = 17
		following = -1
		distance_m = 40
		for button in buttons.values():
			var bounds: Rect2 = button.get_rect()
			expect(Rect2(safe).encloses(bounds) and bounds.size.x>=48 and bounds.size.y>=48, "touch bounds "+button.text)
			expect(not label.get_rect().intersects(bounds), "HUD collision")
			for other in buttons.values():
				if other != button: expect(not other.get_rect().intersects(bounds), "overlap")
		for action in ["Next","Follow","Near","Near","Near","Near","Near","Near","Near","Near"]:
			var before := actions
			for pressed in [true,false]:
				var event := InputEventMouseButton.new()
				event.button_index = MOUSE_BUTTON_LEFT
				event.position = buttons[action].get_rect().get_center()
				event.pressed = pressed
				view.push_input(event,true)
			expect(actions==before+1, "single press "+action)
		label.text = "%s · %d m" % [PEOPLE[target],distance_m]
		await process_frame
		expect(following==42 and label.text=="Nikhil · 5 m" and Rect2(safe).encloses(label.get_rect()), "named follow and zoom")
		follow_step(camera,citizens)
		var previous := camera.global_position
		citizens[42].position += Vector3(2,0,1)
		follow_step(camera,citizens)
		expect(camera.global_position.is_equal_approx(previous + Vector3(2,0,1)), "named movement")
		var before_touch := actions
		var far: Vector2 = buttons["Far"].get_rect().get_center()
		var near: Vector2 = buttons["Near"].get_rect().get_center()
		finger(view,far,true)
		finger(view,far,false,0,true)
		finger(view,near,true)
		finger(view,far,false)
		finger(view,Vector2.ZERO,true)
		finger(view,Vector2.ZERO,false)
		expect(actions==before_touch and captured==-1, "cancel, release outside or unsafe tap")
		finger(view,far,true)
		finger(view,near,true,1)
		finger(view,near,false,1)
		finger(view,far,false)
		expect(distance_m==10 and actions==before_touch+1, "secondary finger must not activate")
		follow_step(camera,citizens)
		for name in ["Next","Follow","Near"]:
			var center: Vector2 = buttons[name].get_rect().get_center()
			finger(view,center,true)
			finger(view,center,false)
			if name == "Next":
				expect(following == -1, "switch releases previous follow")
		expect(actions==before_touch+4 and distance_m==5 and following==17, "touch follow and zoom")
		follow_step(camera,citizens)
		expect(is_equal_approx(camera.global_position.x,17.0), "retarget camera")
		previous = camera.global_position
		citizens.erase(17)
		follow_step(camera,citizens)
		expect(following == -1 and camera.global_position == previous, "lost citizen releases camera")
		view.queue_free()
	print("HUD safe_areas=5 controls=20 clicks=",actions-touches," touches=",touches," failures=",failures)
	quit(int(failures>0))
