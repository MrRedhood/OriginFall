extends RefCounted
## A new virtual-world-only asset policy. This is not a second ecology/catalog
## authority: the existing lifecycle data selects all actual behavior and
## life-stage models. Legacy/planet saves continue to use the entire registry.
const PATH := "res://game/data/v1_core_manifest.json"
const CONTRACT := "originfall.virtual_square.v1"
const MAX_CATALOG_BYTES := 1024 * 1024
const MAX_MODELS := 256
const MAX_MODEL_ID_LENGTH := 24
const BINDINGS_PATH := "res://game/data/animal_animation_bindings.json"

static func applies(world) -> bool:
	return world != null and world.has_method("virtual_contract") and world.virtual_contract() in [CONTRACT, "originfall.virtual_square.v2"]

static func _failed(reason: String) -> Dictionary:
	return {"ok":false, "reason":reason}

static func _count(value: Variant, expected: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==float(expected)

static func read_fauna(profiles: Dictionary, juvenile_bindings: Dictionary, lifecycle_data: Dictionary) -> Dictionary:
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null or file.get_length() <= 0 or file.get_length() > MAX_CATALOG_BYTES:
		return _failed("V1 core roster missing or too large")
	var raw: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	var bindings_file := FileAccess.open(BINDINGS_PATH, FileAccess.READ)
	if bindings_file == null or bindings_file.get_length() <= 0 or bindings_file.get_length() > MAX_CATALOG_BYTES:
		return _failed("Canonical fauna bindings unavailable")
	var bindings: Variant = JSON.parse_string(bindings_file.get_as_text())
	bindings_file.close()
	if not bindings is Dictionary or bindings.get("schema") != 1 or not bindings.get("animals") is Dictionary:
		return _failed("Invalid canonical fauna bindings")
	return configure_fauna(raw, profiles, juvenile_bindings, lifecycle_data, bindings.animals)

static func configure_fauna(raw: Variant, profiles: Dictionary, juvenile_bindings: Dictionary, lifecycle_data: Dictionary, canonical_bindings: Dictionary) -> Dictionary:
	if not raw is Dictionary or raw.get("schema") != 1 or raw.get("kind") != "v1_core_manifest" or not raw.get("animals") is Array:
		return _failed("Invalid V1 core roster")
	if raw.animals.is_empty() or raw.animals.size() > MAX_MODELS or not lifecycle_data.get("profiles") is Dictionary:
		return _failed("Invalid fauna model count or lifecycle catalog")
	var spawn_ids := {}
	var allowed_models := {}
	var declared_dependencies := {}
	var allowed_species := {}
	var juvenile_dependency_count:=0
	var primary_dependency_count:=0
	for row in raw.animals:
		if not row is Dictionary or not row.get("id") is String:
			return _failed("Invalid V1 fauna entry")
		var id: String = row.id
		if id.is_empty() or id.length() > MAX_MODEL_ID_LENGTH or allowed_models.has(id) or row.get("species_id") != id or not row.get("repository_path") is String:
			return _failed("Invalid or duplicate V1 fauna model identity")
		var state: String = str(row.get("state", ""))
		var expected_path: String = ""
		if state == "required_juvenile":
			var juvenile: Variant = juvenile_bindings.get(id)
			if not juvenile is Dictionary or not profiles.has(juvenile.get("adult_species_id")) or id != "JUV-" + str(juvenile.adult_species_id):
				return _failed("Missing V1 juvenile model binding")
			expected_path = str(juvenile.get("source_repository_path",juvenile.get("repository_path", "")))
			declared_dependencies[id] = true;juvenile_dependency_count+=1
		elif state in ["active", "required_lifecycle_model"]:
			if not profiles.has(id):
				return _failed("Unknown V1 fauna model")
			var binding: Variant = canonical_bindings.get(id)
			if not binding is Dictionary or binding.get("species_id") != id:
				return _failed("Missing canonical fauna binding")
			expected_path = str(binding.get("source_repository_path",binding.get("repository_path","")))
			if not expected_path.begins_with("assets/runtime/fauna/") or not expected_path.ends_with(".glb") or expected_path.contains("..") or expected_path.contains("\\"):
				return _failed("Invalid V1 model source path")
			if state == "active":
				spawn_ids[id] = true
				allowed_species[str(profiles[id].species_key)] = true
			else:
				declared_dependencies[id] = true;primary_dependency_count+=1
		else:
			return _failed("Unsupported V1 fauna state")
		if expected_path.is_empty() or row.repository_path != expected_path:
			return _failed("V1 fauna source disagrees with canonical binding")
		allowed_models[id] = true
	if spawn_ids.is_empty() or not raw.get("counts") is Dictionary or not _count(raw.counts.get("animal_primaries"),spawn_ids.size()) or not _count(raw.counts.get("animal_lifecycle_primary_dependencies"),primary_dependency_count) or not _count(raw.counts.get("juvenile_dependencies"),juvenile_dependency_count):
		return _failed("Core fauna count mismatch")
	# Verify closure using the actual same lifecycle data the ecology owner
	# already loads. Derived dependent representations never create species.
	var required := {}
	for key in allowed_species:
		var traits: Variant = lifecycle_data.profiles.get(key)
		if not traits is Dictionary or not traits.get("adult_models") is Array or not traits.get("juvenile_models") is Array:
			return _failed("Selected fauna has no valid lifecycle profile")
		for adult in traits.adult_models:
			if not adult is Dictionary or not adult.get("id") is String:return _failed("Invalid lifecycle adult model")
			required[adult.id] = true
		for juvenile_id in traits.juvenile_models:
			if not juvenile_id is String:return _failed("Invalid lifecycle juvenile model")
			required[juvenile_id] = true
		for juvenile_id in juvenile_bindings:
			var binding: Variant = juvenile_bindings[juvenile_id]
			if not binding is Dictionary:return _failed("Invalid juvenile binding")
			var adult_id: String = str(binding.get("adult_species_id", ""))
			if profiles.has(adult_id) and str(profiles[adult_id].species_key) == key:
				required[str(juvenile_id)] = true
	for id in spawn_ids:
		required[id] = true
	if required.size() != allowed_models.size():
		return _failed("V1 model dependency count does not match lifecycle closure")
	for id in required:
		if not allowed_models.has(id):
			return _failed("Missing V1 lifecycle model: " + str(id))
	for id in declared_dependencies:
		if spawn_ids.has(id):
			return _failed("Ambiguous V1 model role")
	var spawn_order: Array = spawn_ids.keys()
	var model_order: Array = allowed_models.keys()
	spawn_order.sort()
	model_order.sort()
	# Geometry, texture and pack byte optimization does not change the replay
	# cohort policy. A deliberate roster expansion requires an explicit save
	# policy migration rather than silently revising previously admitted cohorts.
	var digest := JSON.stringify([CONTRACT, "fauna-v1", spawn_order, model_order]).sha256_text()
	return {"ok":true, "digest":digest, "spawn_ids":spawn_ids, "allowed_models":allowed_models, "species":allowed_species}
