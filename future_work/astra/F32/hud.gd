extends SceneTree
# Isolated input fixture. All coordinates are test viewport pixels.
const PEOPLE := {17: "Asha", 42: "Nikhil"}
var target := 17
var following := -1
var distance_m := 40
var actions := 0
var failures := 0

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

func scenario() -> void:
	for safe in [Rect2i(12,28,216,260),Rect2i(24,18,270,210),Rect2i(16,52,328,540),Rect2i(64,8,504,256),Rect2i(4,22,152,220)]:
		var view := SubViewport.new()
		view.size = safe.end + Vector2i(12,24)
		root.add_child(view)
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
		view.queue_free()
	print("HUD safe_areas=5 controls=20 clicks=",actions," failures=",failures)
	quit(int(failures>0))
