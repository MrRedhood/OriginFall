extends RefCounted
## Small metadata/settings only. World JSON is validated by the actual world restore implementation.
const SAVE_PREFIX := "originfall_world_"
const SAVE_SUFFIX := ".json"
const META_SUFFIX := ".menu.json"
const MAX_METADATA_BYTES := 4096
const MAX_SETTINGS_BYTES := 4096
const MAX_SCAN_ENTRIES := 4096
const MAX_WORLDS := 256
var base_dir: String = "user://"

func _init(directory: String = "user://") -> void:
	base_dir = directory

func save_path(seed: int) -> String:
	return base_dir.path_join(SAVE_PREFIX + str(seed) + SAVE_SUFFIX)

func meta_path(seed: int) -> String:
	return base_dir.path_join(SAVE_PREFIX + str(seed) + META_SUFFIX)

func _read_small_json(path: String, limit: int) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	if f.get_length() <= 0 or f.get_length() > limit:
		f.close()
		return {}
	var parser := JSON.new()
	var err := parser.parse(f.get_as_text())
	f.close()
	return parser.data if err == OK and parser.data is Dictionary else {}

func _atomic_json(path: String, value: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(value))
	f.flush()
	var err := f.get_error()
	f.close()
	if err != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	var result := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))
	if result != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	return result == OK

func canonical_seed(value: String) -> bool:
	return value.length() <= 20 and value.is_valid_int() and str(value.to_int()) == value

func _valid_whole(value: Variant, upper: int) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and float(value) >= 0.0 and float(value) <= float(upper) and floor(float(value)) == float(value)

func _valid_metadata(seed: int, raw: Dictionary) -> bool:
	return raw.size() == 4 and raw.get("schema") == 1 and raw.get("seed") is String and raw.seed == str(seed) and _valid_whole(raw.get("day"), 1000000000) and _valid_whole(raw.get("updated_unix"), 10000000000000)

func save_metadata(seed: int, game_day: int) -> bool:
	# Caller must have committed the real world file before this.
	if seed == 0 or not FileAccess.file_exists(save_path(seed)) or game_day < 0 or game_day > 1000000000:
		return false
	var file := FileAccess.open(save_path(seed), FileAccess.READ)
	if file == null or file.get_length() == 0:
		return false
	file.close()
	return _atomic_json(meta_path(seed), {"schema": 1, "seed": str(seed), "day": game_day, "updated_unix": int(Time.get_unix_time_from_system())})

func list_worlds() -> Dictionary:
	var result: Array[Dictionary] = []
	var dir := DirAccess.open(base_dir)
	var scanned := 0
	var truncated := false
	if dir == null:
		return {"worlds": result, "truncated": false}
	dir.list_dir_begin()
	var filename := dir.get_next()
	while filename != "":
		scanned += 1
		if scanned > MAX_SCAN_ENTRIES:
			truncated = true
			break
		if not dir.current_is_dir() and filename.begins_with(SAVE_PREFIX) and filename.ends_with(SAVE_SUFFIX):
			var seed_text := filename.trim_prefix(SAVE_PREFIX).trim_suffix(SAVE_SUFFIX)
			if canonical_seed(seed_text) and seed_text != "0":
				var seed := seed_text.to_int()
				var file := FileAccess.open(save_path(seed), FileAccess.READ)
				# A file stat + mode check only; never deserialize world files in the menu.
				if file != null and file.get_length() > 0:
					var record: Dictionary = {"seed": seed, "metadata_valid": false, "day": -1, "updated_unix": int(FileAccess.get_modified_time(save_path(seed))), "file_bytes": file.get_length()}
					file.close()
					var meta := _read_small_json(meta_path(seed), MAX_METADATA_BYTES)
					if _valid_metadata(seed, meta):
						record.metadata_valid = true
						record.day = int(meta.day)
						record.updated_unix = int(meta.updated_unix)
					result.append(record)
		filename = dir.get_next()
	dir.list_dir_end()
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.updated_unix > b.updated_unix if a.updated_unix != b.updated_unix else a.seed < b.seed)
	if result.size() > MAX_WORLDS:
		result.resize(MAX_WORLDS)
		truncated = true
	return {"worlds": result, "truncated": truncated}

func default_settings() -> Dictionary:
	return {"schema": 1, "master_volume": 0.75, "menu_scale": 1.0}

func _valid_settings(raw: Dictionary) -> bool:
	if raw.size() != 3 or raw.get("schema") != 1:
		return false
	var volume: Variant = raw.get("master_volume")
	var scale: Variant = raw.get("menu_scale")
	return (volume is int or volume is float) and is_finite(float(volume)) and volume >= 0.0 and volume <= 1.0 and (scale is int or scale is float) and float(scale) in [1.0, 1.25, 1.5]

func read_settings() -> Dictionary:
	var raw := _read_small_json(base_dir.path_join("originfall_menu_settings.json"), MAX_SETTINGS_BYTES)
	return raw if _valid_settings(raw) else default_settings()

func write_settings(settings: Dictionary) -> bool:
	return _valid_settings(settings) and _atomic_json(base_dir.path_join("originfall_menu_settings.json"), settings)

func apply_audio(settings: Dictionary) -> void:
	var master := AudioServer.get_bus_index("Master")
	if master < 0:
		return
	var volume := clampf(float(settings.get("master_volume", 0.75)), 0.0, 1.0)
	AudioServer.set_bus_mute(master, volume == 0.0)
	AudioServer.set_bus_volume_db(master, linear_to_db(maxf(volume, 0.0001)))
