extends SceneTree
const Profiles=preload("res://game/scripts/preview_quality_profiles.gd")
const GraphicsPanel=preload("res://game/scripts/preview_quality_panel.gd")
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
var checks:=0
var failed:=0
var events:Array[Dictionary]=[]
func expect(condition:bool,why:String)->void:
	checks+=1
	if not condition:
		failed+=1;push_error(why)

func _initialize()->void:
	call_deferred("_test")

func _test()->void:
	var previous_fps:=Engine.max_fps
	var previous_time:=Engine.time_scale
	var camera:=Camera3D.new()
	var viewport:=SubViewport.new();viewport.size=Vector2i(960,600);root.add_child(viewport)
	viewport.add_child(camera)
	var presenter:=Presenter.new();viewport.add_child(presenter)
	var default:=Profiles.default_preferences()
	expect(Profiles.is_valid(default),"validated default")
	for raw in [null,[],{},{"schema":1,"profile":"balanced","fps_cap":0},{"schema":1,"profile":"unknown","fps_cap":60},{"schema":1,"profile":"high","fps_cap":35.5},{"schema":1,"profile":"high","fps_cap":INF},{"schema":1,"profile":"high","fps_cap":"60"},{"schema":2,"profile":"low","fps_cap":35}]:
		expect(not Profiles.is_valid(raw),"invalid preferences rejected")
		expect(Profiles.normalize(raw)==default,"invalid settings use documented default")
	var i:=0
	for id in Profiles.PROFILE_ORDER:
		for cap in Profiles.FPS_CAPS:
			i+=1
			var p:Dictionary={"schema":1,"profile":id,"fps_cap":cap}
			var desired=Profiles.describe(id)
			var applied=Profiles.apply_preferences(p,viewport,camera,presenter)
			expect(applied.ok and applied.viewport_applied and applied.camera_applied and applied.animal_applied,"actual presentation properties applied")
			expect(Engine.max_fps==cap and is_equal_approx(camera.far,desired.camera_far) and presenter.max_near==desired.animal_near,"actual fps/camera/animal cap")
			expect(is_equal_approx(viewport.scaling_3d_scale,desired.scale),"actual 3D scale")
			expect(Engine.time_scale==previous_time,"simulation clock unchanged")
	var old_fps:=Engine.max_fps
	expect(not Profiles.apply_preferences({},viewport,camera,presenter).ok and Engine.max_fps==old_fps,"malformed settings have no effects")
	var panel:=GraphicsPanel.new();root.add_child(panel)
	await process_frame
	panel.set_preferences(default)
	panel.preferences_changed.connect(func(p:Dictionary):events.append(p))
	expect(panel.find_child("GraphicsProfile",true,false) is OptionButton,"real selectable graphics UI")
	expect(panel.find_child("FrameRateCap",true,false) is OptionButton,"real frame-cap UI")
	panel.profile_choice.item_selected.emit(0)
	panel.fps_choice.item_selected.emit(0)
	expect(events.size()==2 and events[1]=={"schema":1,"profile":"low","fps_cap":35},"actual UI signals valid preferences")
	events[1].fps_cap=999
	expect(panel.preferences().fps_cap==35,"UI snapshot cannot mutate panel")
	expect(Engine.max_fps==old_fps,"temporary UI choice does not change live engine before Save")
	panel.set_preferences({"schema":1.0,"profile":"high","fps_cap":90.0})
	expect(panel.profile_choice.selected==2 and panel.fps_choice.selected==3,"restored persisted choice")
	var roundtrip=JSON.parse_string(JSON.stringify(panel.preferences()))
	expect(Profiles.normalize(roundtrip)=={"schema":1,"profile":"high","fps_cap":90},"JSON preference migration")
	panel.queue_free();viewport.queue_free();await process_frame
	Engine.max_fps=previous_fps
	print("QUALITY_TESTS ",checks-failed,"/",checks," ",i," real profile/cap combinations; state clock unchanged; actual GPU/FPS unverified")
	quit(1 if failed else 0)
