extends SceneTree
const Menu = preload("res://game/ui/main_menu.tscn")
const Storage = preload("res://game/ui/menu_storage.gd")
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
	var found := storage.list_worlds().worlds as Array
	check(found.size() == 2, "listing ignores empty, orphan, malformed names")
	var by_seed := {}
	for entry in found:
		by_seed[entry.seed] = entry
	check(by_seed.has(17) and by_seed[17].metadata_valid and by_seed[17].day == 30 and by_seed[17].file_bytes == 8*1024*1024+1, "valid bounded metadata and stat expected")
	check(by_seed.has(-22) and not by_seed[-22].metadata_valid, "invalid mismatched metadata not trusted")
	check(storage.default_settings() == storage.read_settings(), "default preferences")
	check(not storage.write_settings({"schema":1,"master_volume":2.0,"menu_scale":1.0}), "invalid preference rejected")
	check(storage.write_settings({"schema":1,"master_volume":0.45,"menu_scale":1.25}), "write preferences")
	var menu := Menu.instantiate()
	menu.storage = storage
	root.add_child(menu)
	await process_frame
	var master := AudioServer.get_bus_index("Master")
	check(absf(AudioServer.get_bus_volume_db(master) - linear_to_db(0.45)) < 0.001, "actual master bus applied")
	check(menu.theme.default_font_size == roundi(18*1.25), "real menu text baseline applied")
	menu.start_requested.connect(func(seed: int, restore: bool): received.append([seed,restore]))
	menu.exit_requested.connect(func(): exit_count += 1)
	var buttons := menu.find_children("*","Button",true,false)
	check(buttons.size() == 3 and buttons[0].text == "Play" and buttons[1].text == "Settings" and buttons[2].text == "Exit","home has exactly Play, Settings, Exit")
	menu.find_child("PlayButton", true, false).pressed.emit()
	check(menu.page == menu.Page.PLAY, "Play navigates")
	var line := menu.find_child("WorldSeed",true,false) as LineEdit
	var start := menu.find_child("StartNewButton",true,false) as Button
	line.text="17";line.text_changed.emit(line.text);start.pressed.emit()
	check(received.is_empty(),"existing seed cannot start new")
	line.text="0";line.text_changed.emit(line.text)
	check(start.disabled,"developer seed zero disabled")
	line.text="bad";line.text_changed.emit(line.text)
	check(start.disabled,"invalid seed disables Start New")
	line.text="-173";line.text_changed.emit(line.text);start.pressed.emit()
	check(received == [[-173,false]],"new exact seed request")
	menu.find_child("LoadSeed_17",true,false).pressed.emit()
	check(received == [[-173,false],[17,true]],"load exact seed request")
	menu.find_child("BackButton",true,false).pressed.emit()
	menu.find_child("SettingsButton",true,false).pressed.emit()
	check(menu.page == menu.Page.SETTINGS, "Settings navigates")
	var slider := menu.find_child("MasterVolume",true,false) as HSlider
	slider.value = 0
	var scale := menu.find_child("MenuScale",true,false) as OptionButton
	scale.item_selected.emit(2)
	menu.find_child("SavePreferencesButton",true,false).pressed.emit()
	check(AudioServer.is_bus_mute(master),"master bus mute actually applied")
	check(menu.theme.default_font_size == 27,"menu font scale applied")
	check(storage.read_settings().master_volume == 0.0 and storage.read_settings().menu_scale == 1.5, "preferences persisted")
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
	write_small(base.path_join("originfall_menu_settings.json"), "invalid")
	check(storage.read_settings() == storage.default_settings(), "corrupt preferences restore defaults")
	restart.queue_free()
	if issues.is_empty():
		print("PASS menu: exact 3 actions, saved-world metadata and signed seed, no huge body reads, overwrite guard, Start New and Load signals, live settings and persistence, Exit")
		quit(0)
	else:
		for error in issues:push_error(error)
		quit(1)
