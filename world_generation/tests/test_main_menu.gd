extends SceneTree
const Menu = preload("res://game/ui/main_menu.tscn")
const Storage = preload("res://game/ui/menu_storage.gd")
const Profiles = preload("res://game/scripts/preview_quality_profiles.gd")
var issues: Array[String] = []
var received: Array = []
var exit_count := 0
func check(condition: bool, message: String) -> void:
	if not condition:
		issues.append(message)

func write_small(path: String, value: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		issues.append("fixture write failed")
		return
	f.store_string(value)
	f.close()

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var base := "user://menu_test_" + str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	var storage := Storage.new(base)
	check(storage.canonical_seed("0"), "zero")
	check(storage.canonical_seed("-9223372036854775808"), "minimum signed integer")
	check(storage.canonical_seed("9223372036854775807"), "maximum signed integer")
	for malformed in ["", "+1", "001", "-0", "1e3", " 1", "9223372036854775808", "-9223372036854775809", "../../99"]:
		check(not storage.canonical_seed(malformed), "accepts malformed seed: " + malformed)
	check(not storage.save_metadata(100, 5), "metadata may not precede actual save")
	# Real valid filename, deliberately non-JSON world content. Listing never parses the body.
	var f := FileAccess.open(storage.save_path(17), FileAccess.WRITE)
	f.seek(8 * 1024 * 1024)
	f.store_8(1)
	f.close()
	check(storage.save_metadata(17, 29), "metadata save failed")
	check(storage.save_metadata(17, 30), "metadata atomic replacement failed")
	write_small(storage.save_path(-22), "{}")
	write_small(storage.save_path(999), "")
	write_small(storage.save_path(0), "{}")
	check(not storage.save_metadata(0, 5), "developer seed zero cannot create metadata")
	write_small(base.path_join("originfall_world_001.json"), "{}")
	write_small(base.path_join("originfall_world_9223372036854775808.json"), "{}")
	write_small(storage.meta_path(-22), '{"schema":1,"seed":"17","day":999,"updated_unix":0}')
	write_small(storage.meta_path(444), '{"schema":1,"seed":"444","day":1,"updated_unix":0}')
	# Current + previous must be one world; current metadata is only associated
	# with current generation, and neither body is parsed by the listing.
	write_small(storage.previous_save_path(17),"previous generation is not JSON")
	var prev := FileAccess.open(storage.previous_save_path(-44),FileAccess.WRITE)
	prev.seek(9*1024*1024)
	prev.store_8(1)
	prev.close()
	write_small(storage.meta_path(-44),'{"schema":1,"seed":"-44","day":888,"updated_unix":0}')
	check(not storage.save_metadata(-44,5),"previous-only file cannot receive current metadata")
	write_small(storage.save_path(-55),"")
	write_small(storage.previous_save_path(-55),"nonempty previous")
	write_small(storage.save_path(-66),"corrupt but nonempty current")
	write_small(storage.previous_save_path(-66),"nonempty previous")
	write_small(storage.previous_save_path(-77),"")
	write_small(storage.previous_save_path(0),"nonempty invalid developer seed")
	write_small(base.path_join("originfall_world_001.json.prev"),"malformed")
	write_small(base.path_join("originfall_world_9223372036854775808.json.prev"),"out of range")
	write_small(base.path_join("originfall_world_112.json.prev.prev"),"not canonical generation")
	write_small(base.path_join("originfall_world_113.json.prev.tmp"),"not canonical generation")
	var found := storage.list_worlds().worlds as Array
	check(found.size() == 5, "listing deduplicates current/previous, ignores empty-only, orphan and malformed generations")
	var by_seed := {}
	for entry in found:
		by_seed[entry.seed] = entry
	check(by_seed.has(17) and by_seed[17].metadata_valid and by_seed[17].day == 30 and by_seed[17].file_bytes == 8*1024*1024+1, "valid bounded metadata and stat expected")
	check(by_seed.has(-22) and not by_seed[-22].metadata_valid, "invalid mismatched metadata not trusted")
	check(by_seed[17].current_available and by_seed[17].previous_available and by_seed[17].day==30 and by_seed[17].file_bytes==8*1024*1024+1,"both generations one row; current metadata and stat retained")
	check(by_seed.has(-44) and not by_seed[-44].current_available and by_seed[-44].previous_available and not by_seed[-44].metadata_valid and by_seed[-44].day==-1 and by_seed[-44].file_bytes==9*1024*1024+1,"previous-only large non-JSON body listed by stat without trusting stale current metadata")
	check(by_seed.has(-55) and not by_seed[-55].current_available and by_seed[-55].previous_available,"empty current falls back to previous availability, not auto recovery")
	check(by_seed.has(-66) and by_seed[-66].current_available and by_seed[-66].previous_available and not by_seed[-66].metadata_valid,"corrupt nonempty bodies are candidates only; actual load checks")
	check(not by_seed.has(-77) and storage.save_exists(-77) and not storage.has_load_candidate(-77),"empty previous protected from overwrite but not load-listed")
	check(not storage.has_load_candidate(0) and not storage.save_exists(112) and not storage.save_exists(113),"developer seed and malformed extra generations unavailable")
	check(storage.has_load_candidate(-44) and storage.has_load_candidate(-55) and storage.has_load_candidate(17),"nonempty current or previous enables exact load request")
	check(storage.default_settings() == storage.read_settings(), "default preferences")
	check(not storage.write_settings({"schema":1,"master_volume":2.0,"menu_scale":1.0}), "invalid preference rejected")
	write_small(base.path_join("originfall_menu_settings.json"), '{"schema":1,"master_volume":0.45,"menu_scale":1.25}')
	var migrated := storage.read_settings()
	check(migrated.schema==3 and migrated.master_volume==0.45 and migrated.menu_scale==1.25 and migrated.graphics==Profiles.default_preferences(),"legacy valid settings migrate, audio/text retained")
	check(storage._read_small_json(base.path_join("originfall_menu_settings.json"),4096).schema==3,"valid legacy file atomically migrated on read")
	check(storage.write_settings({"schema":1,"master_volume":0.45,"menu_scale":1.25}),"legacy caller writes only current schema")
	write_small(base.path_join("originfall_menu_settings.json"),'{"schema":2,"master_volume":0.45,"menu_scale":1.25,"graphics":{"schema":1,"profile":"balanced","fps_cap":60}}')
	var v2:=storage.read_settings()
	check(v2.schema==3 and v2.music_volume==0.55 and v2.sfx_volume==0.65 and not v2.master_muted and not v2.music_muted and not v2.sfx_muted and v2.graphics==Profiles.default_preferences(),"Schema2 migrated with exact prior graphics/audio and safe independent default channels")
	var bad_audio:=v2.duplicate(true);bad_audio.music_volume=1.1
	check(not storage.write_settings(bad_audio),"Invalid music volume rejected")
	bad_audio=v2.duplicate(true);bad_audio.sfx_muted="yes"
	check(not storage.write_settings(bad_audio),"Invalid mute type rejected")
	var invalid_graphics := migrated.duplicate(true)
	invalid_graphics.graphics.fps_cap=59
	check(not storage.write_settings(invalid_graphics) and storage.read_settings().graphics.fps_cap==60,"invalid graphics rejected without damaging settings")
	var menu := Menu.instantiate()
	menu.storage = storage
	root.add_child(menu)
	await process_frame
	var master := AudioServer.get_bus_index("Master")
	check(absf(AudioServer.get_bus_volume_db(master) - linear_to_db(0.45)) < 0.001, "actual master bus applied")
	check(menu.theme.default_font_size == roundi(18*1.25), "real menu text baseline applied")
	check(Engine.max_fps==60 and is_equal_approx(root.scaling_3d_scale,0.85),"default graphics applied to Engine and viewport")
	var time_scale_before := Engine.time_scale
	menu.start_requested.connect(func(seed: int, restore: bool): received.append([seed,restore]))
	menu.exit_requested.connect(func(): exit_count += 1)
	var buttons := menu.find_children("*","Button",true,false)
	check(buttons.size()==4 and menu.find_child("ContinueButton",true,false).text=="Continue" and menu.find_child("PlayButton",true,false).text=="New Game" and menu.find_child("SettingsButton",true,false).text=="Settings" and menu.find_child("LanguageButton",true,false)==null,"home has three primary actions and separate exit, no language control")
	var latest:int=int(storage.list_worlds().worlds[0].seed)
	menu.find_child("ContinueButton",true,false).pressed.emit()
	check(received==[[latest,true]],"Continue resumes exact most recent real nonempty save")
	received.clear()
	menu.find_child("PlayButton", true, false).pressed.emit()
	check(menu.page == menu.Page.PLAY, "Play navigates")
	var line := menu.find_child("WorldSeed",true,false) as LineEdit
	var start := menu.find_child("StartNewButton",true,false) as Button
	line.text="17";line.text_changed.emit(line.text);start.pressed.emit()
	check(received.is_empty(),"existing seed cannot start new")
	for seed_text in ["-44","-55","-66","-77"]:
		line.text=seed_text;line.text_changed.emit(line.text);start.pressed.emit()
	check(received.is_empty(),"previous-only, empty/corrupt current with prior, and empty prior cannot be overwritten")
	var load_buttons:=menu.find_children("LoadSeed_17","Button",true,false)
	check(load_buttons.size()==1,"current + previous produces exactly one load button")
	var recovery_labels:=0
	for label in menu.body.find_children("*","Label",true,false):
		if label.text=="Previous generation available — recovery checked on load":recovery_labels+=1
	check(recovery_labels==4,"explicit recovery availability label on both/previous-only rows")
	check(menu.find_child("LoadSeed_-77",true,false)==null,"empty previous has no load button")
	line.text="0";line.text_changed.emit(line.text)
	check(start.disabled,"developer seed zero disabled")
	line.text="bad";line.text_changed.emit(line.text)
	check(start.disabled,"invalid seed disables Start New")
	line.text="-173";line.text_changed.emit(line.text);start.pressed.emit()
	check(received == [[-173,false]],"new exact seed request")
	menu.find_child("LoadSeed_17",true,false).pressed.emit()
	check(received == [[-173,false],[17,true]],"load exact seed request")
	menu.find_child("LoadSeed_-44",true,false).pressed.emit()
	menu.find_child("LoadSeed_-55",true,false).pressed.emit()
	check(received==[[-173,false],[17,true],[-44,true],[-55,true]],"previous-only and empty-current seeds invoke exact restore request; menu never chooses recovery")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(storage.previous_save_path(-44)))
	menu.find_child("LoadSeed_-44",true,false).pressed.emit()
	check(received.size()==4,"removed previous generation cannot launch from stale list")
	menu.find_child("BackButton",true,false).pressed.emit()
	menu.find_child("SettingsButton",true,false).pressed.emit()
	check(menu.page == menu.Page.SETTINGS, "Settings navigates")
	var slider := menu.find_child("MasterVolume",true,false) as HSlider
	slider.value = 0
	var music:=menu.find_child("MusicVolume",true,false) as HSlider
	var sfx:=menu.find_child("SfxVolume",true,false) as HSlider
	var music_toggle:=menu.find_child("MusicMute",true,false) as CheckButton
	var sfx_toggle:=menu.find_child("SfxMute",true,false) as CheckButton
	var master_toggle:=menu.find_child("MasterMute",true,false) as CheckButton
	check(music!=null and sfx!=null and music_toggle!=null and sfx_toggle!=null and master_toggle!=null,"Actual three volume and three mute preferences")
	music.value=.35;sfx.value=.8;music_toggle.button_pressed=true;sfx_toggle.button_pressed=false
	var music_bus:=AudioServer.get_bus_index("OriginFallMusic")
	var sfx_bus:=AudioServer.get_bus_index("OriginFallSFX")
	check(not AudioServer.is_bus_mute(music_bus) and is_equal_approx(AudioServer.get_bus_volume_db(music_bus),linear_to_db(.55)),"Unsaved preferences do not change music bus")
	var scale := menu.find_child("MenuScale",true,false) as OptionButton
	scale.item_selected.emit(2)
	var profile := menu.find_child("GraphicsProfile",true,false) as OptionButton
	var fps := menu.find_child("FrameRateCap",true,false) as OptionButton
	check(profile!=null and fps!=null and profile.item_count==3 and fps.item_count==5,"real shared graphics controls rendered")
	profile.item_selected.emit(0);fps.item_selected.emit(1)
	check(Engine.max_fps==60 and is_equal_approx(root.scaling_3d_scale,0.85),"unsaved choice does not modify renderer")
	# Save failure must not apply pending choices.
	var original_base := storage.base_dir
	storage.base_dir = base.path_join("missing-parent")
	menu.find_child("SavePreferencesButton",true,false).pressed.emit()
	check(Engine.max_fps==60 and is_equal_approx(root.scaling_3d_scale,0.85) and not AudioServer.is_bus_mute(master),"failed preference save does not alter renderer or audio")
	storage.base_dir=original_base
	menu.find_child("SavePreferencesButton",true,false).pressed.emit()
	check(AudioServer.is_bus_mute(master),"master bus mute actually applied")
	check(AudioServer.is_bus_mute(music_bus) and not AudioServer.is_bus_mute(sfx_bus) and is_equal_approx(AudioServer.get_bus_volume_db(music_bus),linear_to_db(.35)) and is_equal_approx(AudioServer.get_bus_volume_db(sfx_bus),linear_to_db(.8)),"Actual independent music/SFX buses applied")
	check(storage.read_settings().music_muted and not storage.read_settings().sfx_muted and storage.read_settings().music_volume==.35 and storage.read_settings().sfx_volume==.8,"Independent audio settings persisted")
	check(menu.theme.default_font_size == 27,"menu font scale applied")
	check(storage.read_settings().master_volume == 0.0 and storage.read_settings().menu_scale == 1.5, "preferences persisted")
	check(storage.read_settings().schema==3 and storage.read_settings().graphics=={"schema":1,"profile":"low","fps_cap":45},"graphics preferences persisted")
	check(Engine.max_fps==45 and is_equal_approx(root.scaling_3d_scale,0.7) and is_equal_approx(Engine.time_scale,time_scale_before),"actual cap and viewport scale applied, time unchanged")
	# Android Back from Settings discards uncommitted changes, and Home confirms exit.
	(menu.find_child("GraphicsProfile",true,false) as OptionButton).item_selected.emit(2)
	menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(menu.page==menu.Page.HOME and storage.read_settings().graphics.profile=="low" and Engine.max_fps==45,"Android Back on settings discards pending graphics")
	menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(is_instance_valid(menu.exit_dialog) and exit_count==0,"Android Back on Home asks confirmation")
	menu.exit_dialog.hide()
	menu.show_settings()
	menu.find_child("BackButton",true,false).pressed.emit()
	menu.find_child("ExitButton",true,false).pressed.emit()
	check(exit_count == 0 and is_instance_valid(menu.exit_dialog), "Exit requires confirmation")
	menu.exit_dialog.confirmed.emit()
	check(exit_count == 1, "Confirmed Exit emits once")
	# Restart menu and test persistent preferences and corrupt recovery.
	menu.queue_free()
	await process_frame
	var restart := Menu.instantiate()
	restart.storage=storage
	root.add_child(restart)
	await process_frame
	check(restart.theme.default_font_size == 27 and AudioServer.is_bus_mute(master), "settings survive a new menu instance")
	check(Engine.max_fps==45 and is_equal_approx(root.scaling_3d_scale,0.7),"actual graphics settings survive a new menu instance")
	write_small(base.path_join("originfall_menu_settings.json"), "invalid")
	check(storage.read_settings() == storage.default_settings(), "corrupt preferences restore defaults")
	restart.queue_free()
	if issues.is_empty():
		print("PASS menu: three primary actions plus exit, saved-world current/previous dedup and signed seed, no huge body reads, recovery overwrite guard and exact restore signals, live audio/graphics settings and migration, Android Back and confirmed Exit")
		quit(0)
	else:
		for error in issues:push_error(error)
		quit(1)
