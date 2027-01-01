extends RefCounted
## Small metadata/settings only. World JSON is validated by the actual world restore implementation.
const QualityProfiles = preload("res://game/scripts/preview_quality_profiles.gd")
const SETTINGS_SCHEMA := 3
const DEFAULT_MUSIC_VOLUME := 0.55
const DEFAULT_SFX_VOLUME := 0.65
const SAVE_PREFIX := "originfall_world_"
const SAVE_SUFFIX := ".json"
const PREVIOUS_SUFFIX := ".json.prev"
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

func previous_save_path(seed: int) -> String:
	return base_dir.path_join(SAVE_PREFIX + str(seed) + PREVIOUS_SUFFIX)

func save_exists(seed: int) -> bool:
	# Even an empty, corrupt or unreadable generation protects its seed from
	# accidental Start New overwrite; only restore authority can inspect contents.
	return FileAccess.file_exists(save_path(seed)) or FileAccess.file_exists(previous_save_path(seed)) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(save_path(seed))) or DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(previous_save_path(seed)))

func _generation_stat(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var size := f.get_length()
	f.close()
	if size <= 0:
		return {}
	return {"bytes": size, "updated_unix": int(FileAccess.get_modified_time(path))}

func has_load_candidate(seed: int) -> bool:
	return seed != 0 and (not _generation_stat(save_path(seed)).is_empty() or not _generation_stat(previous_save_path(seed)).is_empty())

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
	var seen: Dictionary = {}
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
		if not dir.current_is_dir() and filename.begins_with(SAVE_PREFIX):
			var suffix := PREVIOUS_SUFFIX if filename.ends_with(PREVIOUS_SUFFIX) else SAVE_SUFFIX if filename.ends_with(SAVE_SUFFIX) else ""
			if not suffix.is_empty():
				var seed_text := filename.trim_prefix(SAVE_PREFIX).trim_suffix(suffix)
				if canonical_seed(seed_text) and seed_text != "0":
					var seed := seed_text.to_int()
					if not seen.has(seed):
						seen[seed] = true
						var current := _generation_stat(save_path(seed))
						var previous := _generation_stat(previous_save_path(seed))
						if not current.is_empty() or not previous.is_empty():
							# Stat only: a nonempty generation may still be corrupt.
							# When current is absent, its sidecar cannot identify the previous day.
							var selected := current if not current.is_empty() else previous
							var record: Dictionary = {"seed": seed, "current_available": not current.is_empty(), "previous_available": not previous.is_empty(), "metadata_valid": false, "day": -1, "updated_unix": selected.updated_unix, "file_bytes": selected.bytes}
							if record.current_available:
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
	return {"schema": SETTINGS_SCHEMA, "master_volume": 0.75, "master_muted": false, "music_volume": DEFAULT_MUSIC_VOLUME, "music_muted": false, "sfx_volume": DEFAULT_SFX_VOLUME, "sfx_muted": false, "menu_scale": 1.0, "graphics": QualityProfiles.default_preferences()}

func _valid_audio_accessibility(raw: Dictionary) -> bool:
	var volume: Variant = raw.get("master_volume")
	var scale: Variant = raw.get("menu_scale")
	return (volume is int or volume is float) and is_finite(float(volume)) and volume >= 0.0 and volume <= 1.0 and (scale is int or scale is float) and float(scale) in [1.0, 1.25, 1.5]

func _valid_legacy_settings(raw: Dictionary) -> bool:
	return raw.size() == 3 and raw.get("schema") == 1 and _valid_audio_accessibility(raw)

func _valid_v2_settings(raw: Dictionary) -> bool:
	return raw.size() == 4 and raw.get("schema") == 2 and _valid_audio_accessibility(raw) and QualityProfiles.is_valid(raw.get("graphics"))

func _unit_volume(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= 0.0 and float(value) <= 1.0

func _valid_settings(raw: Dictionary) -> bool:
	return raw.size() == 9 and raw.get("schema") == SETTINGS_SCHEMA and _valid_audio_accessibility(raw) and QualityProfiles.is_valid(raw.get("graphics")) and _unit_volume(raw.get("music_volume")) and _unit_volume(raw.get("sfx_volume")) and raw.get("master_muted") is bool and raw.get("music_muted") is bool and raw.get("sfx_muted") is bool

func _upgrade_legacy(raw: Dictionary) -> Dictionary:
	return {"schema": SETTINGS_SCHEMA, "master_volume": float(raw.master_volume), "master_muted": false, "music_volume": DEFAULT_MUSIC_VOLUME, "music_muted": false, "sfx_volume": DEFAULT_SFX_VOLUME, "sfx_muted": false, "menu_scale": float(raw.menu_scale), "graphics": QualityProfiles.normalize(raw.graphics) if _valid_v2_settings(raw) else QualityProfiles.default_preferences()}

func _canonical_settings(raw: Dictionary) -> Dictionary:
	return {"schema": SETTINGS_SCHEMA, "master_volume": float(raw.master_volume), "master_muted": raw.master_muted, "music_volume": float(raw.music_volume), "music_muted": raw.music_muted, "sfx_volume": float(raw.sfx_volume), "sfx_muted": raw.sfx_muted, "menu_scale": float(raw.menu_scale), "graphics": QualityProfiles.normalize(raw.graphics)}

func read_settings() -> Dictionary:
	var path := base_dir.path_join("originfall_menu_settings.json")
	var raw := _read_small_json(path, MAX_SETTINGS_BYTES)
	if _valid_settings(raw):
		return _canonical_settings(raw)
	if _valid_legacy_settings(raw) or _valid_v2_settings(raw):
		# If storage is temporarily unavailable, retain the legacy preferences
		# in memory and retry persistence next time instead of losing valid values.
		var upgraded := _upgrade_legacy(raw)
		_atomic_json(path, upgraded)
		return upgraded
	return default_settings()

func write_settings(settings: Dictionary) -> bool:
	# Maintain the old caller contract while never writing a new schema-1 file.
	var canonical := _upgrade_legacy(settings) if _valid_legacy_settings(settings) or _valid_v2_settings(settings) else settings
	return _valid_settings(canonical) and _atomic_json(base_dir.path_join("originfall_menu_settings.json"), _canonical_settings(canonical))

func graphics_preferences(settings: Dictionary) -> Dictionary:
	return QualityProfiles.normalize(settings.get("graphics"))

func apply_graphics(settings: Dictionary, viewport: Viewport) -> Dictionary:
	return QualityProfiles.apply_preferences(graphics_preferences(settings), viewport)

func apply_audio(settings: Dictionary) -> void:
	var master := AudioServer.get_bus_index("Master")
	if master < 0:
		return
	var volume := clampf(float(settings.get("master_volume", 0.75)), 0.0, 1.0)
	AudioServer.set_bus_mute(master, bool(settings.get("master_muted",false)) or volume == 0.0)
	AudioServer.set_bus_volume_db(master, linear_to_db(maxf(volume, 0.0001)))
	_apply_channel(&"OriginFallMusic",settings.get("music_volume",DEFAULT_MUSIC_VOLUME),bool(settings.get("music_muted",false)),DEFAULT_MUSIC_VOLUME)
	_apply_channel(&"OriginFallSFX",settings.get("sfx_volume",DEFAULT_SFX_VOLUME),bool(settings.get("sfx_muted",false)),DEFAULT_SFX_VOLUME)

static func ensure_audio_bus(name: StringName) -> int:
	var index := AudioServer.get_bus_index(name)
	if index >= 0:
		return index
	AudioServer.add_bus()
	index = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, name)
	AudioServer.set_bus_send(index, &"Master")
	return index

static func _apply_channel(name: StringName, raw: Variant, muted: bool, fallback: float) -> void:
	var index := ensure_audio_bus(name)
	var volume := clampf(float(raw), 0.0, 1.0) if (raw is float or raw is int) and is_finite(float(raw)) else fallback
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(index, muted or volume == 0.0)
