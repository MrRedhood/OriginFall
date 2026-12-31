extends RefCounted
## Pure deterministic animal lifecycle proposals. Registry, inventory, death
## and birth admission/atomic persistence belong to the caller.
const SCHEMA_VERSION := 1
const MAX_DAYS_PER_UPDATE := 3650
const MAX_LITTER := 6
const VALID_MODES := ["live_birth", "egg_incubation", "male_brood", "cohort_reproduction", "sterile"]
var _traits: Dictionary = {}
var _models: Dictionary = {}
var _juvenile_overlay: Dictionary = {}
var _ready: bool = false

func configure(species_catalog: Dictionary, traits_data: Dictionary, juvenile_overlay: Dictionary = {}) -> Dictionary:
	_ready = false
	_traits = {}
	_models = {}
	_juvenile_overlay = {}
	var incoming: Variant = traits_data.get("profiles", {})
	if not incoming is Dictionary or int(traits_data.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "invalid_lifecycle_profiles"}
	var records: Variant = species_catalog.get("records", [])
	if not records is Array:
		return {"ok": false, "error": "invalid_model_catalog"}
	for record in records:
		if not record is Dictionary:
			return {"ok": false, "error": "invalid_model_record"}
		var model_id: String = str(record.get("id", ""))
		var key: String = str(record.get("species_key", ""))
		if model_id.is_empty() or _models.has(model_id) or not incoming.has(key):
			return {"ok": false, "error": "unmapped_or_duplicate_model", "model_id": model_id}
		_models[model_id] = record.duplicate(true)
	for raw_key in incoming:
		var key: String = str(raw_key)
		var p: Variant = incoming[raw_key]
		if not p is Dictionary or key.to_lower().contains("human") or key.to_lower().contains("sapiens"):
			return {"ok": false, "error": "invalid_animal_species", "species_key": key}
		if not _valid_traits(key, p):
			return {"ok": false, "error": "invalid_traits", "species_key": key}
		_traits[key] = p.duplicate(true)
	var overlay_errors: Array[String] = []
	for raw_key in juvenile_overlay:
		var key: String = str(raw_key)
		var v: Variant = juvenile_overlay[raw_key]
		var model_id: String = str(v.get("model_id", "")) if v is Dictionary else str(v)
		if _traits.has(key) and _valid_model(key, model_id, true):
			_juvenile_overlay[key] = model_id
		else:
			overlay_errors.append(key)
	_ready = true
	return {"ok": true, "species_count": _traits.size(), "model_count": _models.size(), "overlay_rejected": overlay_errors}

func _valid_traits(key: String, p: Dictionary) -> bool:
	if str(p.get("species_key", "")) != key or str(p.get("mode", "")) not in VALID_MODES:
		return false
	var maturity: int = int(p.get("maturity_days", 0))
	var life: int = int(p.get("max_age_days", 0))
	var duration: int = int(p.get("duration_days", -1))
	var low: int = int(p.get("litter_min", -1))
	var high: int = int(p.get("litter_max", -1))
	var chance: int = int(p.get("chance_per_mille", -1))
	if maturity < 1 or life <= maturity or duration < 0 or int(p.get("recovery_days", -1)) < 0:
		return false
	if low < 0 or high < low or high > MAX_LITTER or chance < 0 or chance > 1000:
		return false
	# Sterility is explicit, not inferred from an absent partner.
	if str(p["mode"]) == "sterile":
		if high != 0 or duration != 0 or chance != 0:
			return false
	elif duration < 1 or low < 1:
		return false
	if bool(p.get("cohort", false)) != (str(p["mode"]) == "cohort_reproduction"):
		return false
	if str(p.get("carrier_sex", "")) not in ["female", "male", "cohort", "none"]:
		return false
	if not p.get("adult_models", []) is Array or p.get("adult_models", []).is_empty():
		return false
	for a in p["adult_models"]:
		if not a is Dictionary or not _valid_model(key, str(a.get("id", "")), false):
			return false
	for m in p.get("juvenile_models", []):
		if not _valid_model(key, str(m), true):
			return false
	for f in ["extra_daily_food", "extra_daily_water", "birth_food_per_child", "birth_water_per_child", "juvenile_food_ratio"]:
		var v: float = float(p.get(f, -1))
		if not is_finite(v) or v < 0.0:
			return false
	return true

func _valid_model(key: String, model_id: String, juvenile: bool) -> bool:
	if not _models.has(model_id):
		return false
	var m: Dictionary = _models[model_id]
	return str(m.get("species_key", "")) == key and ("juvenile" in str(m.get("model_stage", ""))) == juvenile

func _actor_id(actor: Dictionary) -> String:
	return str(actor.get("id", actor.get("actor_id", "")))

func _life(actor: Dictionary) -> Dictionary:
	var v: Variant = actor.get("lifecycle", {})
	return v if v is Dictionary else {}

func _hash_text(value: String) -> int:
	# Defined modular integer recurrence, independent of runtime hash salts/frame count.
	var h: int = 7919
	for n in value.to_utf8_buffer():
		h = (h * 131 + int(n) + 1) % 2147483647
	return h

func _seed(id: String, key: String, index: int) -> int:
	return _hash_text(id + "|" + key + "|" + str(index))

func _sex_from_model(key: String, model_id: String) -> String:
	if not _models.has(model_id):
		return ""
	var stage: String = str(_models[model_id].get("model_stage", ""))
	var female_available: bool = false
	var male_available: bool = false
	for a in _traits[key]["adult_models"]:
		female_available = female_available or str(a["sex"]) == "female"
		male_available = male_available or str(a["sex"]) == "male"
	# A single sex-specific visual does not remove the other biological sex.
	if not (female_available and male_available):
		return ""
	return "female" if "female" in stage else ("male" if "male" in stage else "")

func _adult_model(key: String, sex: String, prefer: String = "") -> Dictionary:
	var options: Array = _traits[key]["adult_models"]
	for a in options:
		if str(a["id"]) == prefer and str(a["sex"]) in [sex, "any"]:
			return {"id": prefer, "compatible": true}
	for a in options:
		if str(a["sex"]) == sex:
			return {"id": str(a["id"]), "compatible": true}
	for a in options:
		if str(a["sex"]) == "any":
			return {"id": str(a["id"]), "compatible": true}
	return {"id": str(options[0]["id"]), "compatible": false}

func offspring_model_selection(species_key: String, sex: String) -> Dictionary:
	if not _ready or not _traits.has(species_key):
		return {}
	var p: Dictionary = _traits[species_key]
	var adult: Dictionary = _adult_model(species_key, sex)
	var juvenile_id: String = str(_juvenile_overlay.get(species_key, ""))
	if juvenile_id.is_empty() and not p["juvenile_models"].is_empty():
		juvenile_id = str(p["juvenile_models"][0])
	var genuine: bool = not juvenile_id.is_empty()
	return {"model_id": juvenile_id if genuine else str(adult["id"]), "adult_model_id": str(adult["id"]), "juvenile_visual_available": genuine,
			"juvenile_render_mode": "verified_juvenile" if genuine else "adult_fallback_not_baby_art", "adult_sex_visual_compatible": bool(adult["compatible"])}

func initialize(actor: Dictionary, profile: Dictionary, current_day: int, sex_hint: String = "") -> Dictionary:
	# Idempotent on an already initialized actor (including a loaded gestation).
	var out: Dictionary = actor.duplicate(true)
	var existing: Dictionary = _life(actor)
	if not existing.is_empty():
		if not _valid_state(out, existing):
			out["lifecycle_error"] = "invalid_saved_lifecycle"
		return out
	var key: String = str(profile.get("species_key", actor.get("species_key", "")))
	var id: String = _actor_id(actor)
	if not _ready or not _traits.has(key) or id.is_empty() or current_day < 0 or str(actor.get("species_key", key)) != key:
		out["lifecycle_error"] = "unsupported_species_missing_id_or_day"
		return out
	var p: Dictionary = _traits[key]
	var requested_model: String = str(actor.get("model_id", profile.get("id", "")))
	# Root can initialize a new baby using child-spec stage/birth_day, even if
	# rendering currently falls back to an adult model.
	var stage: String = str(actor.get("life_stage", actor.get("stage", profile.get("model_stage", "adult"))))
	var is_juvenile: bool = "juvenile" in stage or stage == "baby"
	var sex: String = sex_hint if sex_hint in ["male", "female"] else str(actor.get("sex", ""))
	if bool(p.get("cohort", false)):
		sex = "cohort"
	elif sex not in ["female", "male"]:
		sex = _sex_from_model(key, requested_model)
		if sex.is_empty():
			sex = "female" if (_seed(id, key, 0) % 2 == 0) else "male"
	var maturity: int = int(p["maturity_days"])
	var age: int = int(actor.get("age_days", 0 if is_juvenile else maturity + _seed(id, key, 1) % maxi(1, floori(float(maturity) / 3.0))))
	var birth_day: int = int(actor.get("birth_day", current_day - maxi(0, age)))
	if birth_day > current_day:
		birth_day = current_day
	age = current_day - birth_day
	var is_old: bool = age >= int(float(p["max_age_days"]) * 0.82)
	var chosen: Dictionary = _adult_model(key, sex, requested_model)
	var baby: Dictionary = offspring_model_selection(key, sex)
	is_juvenile = age < maturity
	var lifecycle_stage: String = "juvenile" if is_juvenile else ("elder" if is_old else "adult")
	var model_id: String = str(baby["model_id"]) if is_juvenile else str(chosen["id"])
	var management: String = str(actor.get("management", profile.get("management", "wild")))
	if management == "variant":
		management = "wild"
	var represented: int = clampi(int(actor.get("represented_count", p["cohort_initial_count"])), 1, 12) if bool(p["cohort"]) else 1
	out["species_key"] = key
	out["sex"] = sex
	out["model_id"] = model_id
	out["stage"] = lifecycle_stage
	out["life_stage"] = lifecycle_stage
	var canonical: String = str(actor.get("species_id", ""))
	out["species_id"] = canonical if _valid_model(key, canonical, false) else str(chosen["id"])
	out["birth_day"] = birth_day
	out["age_days"] = age
	out["represented_count"] = represented
	out["management"] = management
	out["lifecycle"] = {
		"schema_version": SCHEMA_VERSION, "species_key": key, "birth_day": birth_day, "age_days": age,
		"last_updated_day": current_day, "maturity_days": maturity, "max_age_days": int(p["max_age_days"]), "stage": lifecycle_stage, "sex": sex,
		"mode": str(p["mode"]), "management": management, "represented_count": represented,
		"model_id": model_id, "adult_model_id": str(chosen["id"]), "juvenile_visual_available": bool(baby["juvenile_visual_available"]),
		"juvenile_render_mode": str(baby["juvenile_render_mode"]) if is_juvenile else "adult",
		"adult_sex_visual_compatible": bool(chosen["compatible"]), "visual_scale": _visual_scale(age, maturity, is_juvenile, bool(baby["juvenile_visual_available"])),
		"fertile": str(p["mode"]) != "sterile" and not is_juvenile and not is_old,
		"next_reproduction_day": current_day + (0 if not is_juvenile else maxi(0, maturity - age)),
		"gestation": {}, "pending_birth": {}, "birth_serial": 0, "last_ack_event_id": "", "last_ack_count": 0,
		"juvenile_stress_days": 0
	}
	out.erase("lifecycle_error")
	return out

func validate_actor(actor: Dictionary) -> bool:
	# Public save-load boundary. Root should reject invalid state instead of
	# resetting it or inventing replacement births.
	var l: Dictionary = _life(actor)
	if not _valid_state(actor, l):
		return false
	for k in ["model_id", "sex", "age_days", "birth_day", "represented_count", "management"]:
		if actor.has(k) and str(actor[k]) != str(l[k]):
			return false
	if actor.has("life_stage") and str(actor["life_stage"]) != str(l["stage"]):
		return false
	if actor.has("species_id") and not _valid_model(str(l["species_key"]), str(actor["species_id"]), false):
		return false
	return true

func _valid_state(actor: Dictionary, l: Dictionary) -> bool:
	var key: String = str(l.get("species_key", ""))
	if not _ready or not _traits.has(key) or int(l.get("schema_version", 0)) != SCHEMA_VERSION or _actor_id(actor).is_empty():
		return false
	if str(actor.get("species_key", key)) != key:
		return false
	var p: Dictionary = _traits[key]
	for k in ["birth_day", "age_days", "last_updated_day", "maturity_days", "max_age_days", "next_reproduction_day", "birth_serial", "represented_count", "juvenile_stress_days"]:
		if not l.has(k) or not (l[k] is int or l[k] is float) or not is_finite(float(l[k])) or float(l[k]) != float(int(l[k])):
			return false
	var age: int = int(l["age_days"])
	var birth_day: int = int(l["birth_day"])
	var last: int = int(l["last_updated_day"])
	var serial: int = int(l["birth_serial"])
	if last < 0 or age < 0 or last - birth_day != age or serial < 0 or serial > 1000000000 or int(l["next_reproduction_day"]) < 0 or int(l["juvenile_stress_days"]) < 0:
		return false
	if int(l["maturity_days"]) != int(p["maturity_days"]) or int(l["max_age_days"]) != int(p["max_age_days"]) or str(l.get("mode", "")) != str(p["mode"]):
		return false
	var expected_stage: String = "juvenile" if age < int(p["maturity_days"]) else ("elder" if age >= int(float(p["max_age_days"]) * 0.82) else "adult")
	if str(l.get("stage", "")) != expected_stage:
		return false
	var sex: String = str(l.get("sex", ""))
	if bool(p["cohort"]):
		if sex != "cohort" or int(l["represented_count"]) < 1 or int(l["represented_count"]) > 12:
			return false
	elif sex not in ["female", "male"] or int(l["represented_count"]) != 1:
		return false
	if not _valid_model(key, str(l.get("adult_model_id", "")), false):
		return false
	var current_model: String = str(l.get("model_id", ""))
	if expected_stage == "juvenile":
		if not _valid_model(key, current_model, bool(l.get("juvenile_visual_available", false))):
			return false
	elif not _valid_model(key, current_model, false):
		return false
	var gestation: Variant = l.get("gestation", null)
	var pending: Variant = l.get("pending_birth", null)
	if not gestation is Dictionary or not pending is Dictionary or (not gestation.is_empty() and not pending.is_empty()):
		return false
	if (expected_stage == "juvenile" or str(p["mode"]) == "sterile") and (not gestation.is_empty() or not pending.is_empty()):
		return false
	if not gestation.is_empty():
		var begin: int = int(gestation.get("start_day", -1))
		var due: int = int(gestation.get("due_day", -1))
		var count: int = int(gestation.get("count", -1))
		if begin < 0 or begin > last or due != begin + int(p["duration_days"]) or count < int(p["litter_min"]) or count > int(p["litter_max"]) or str(gestation.get("mode", "")) != str(p["mode"]) or int(gestation.get("stress_days", -1)) not in [0, 1, 2]:
			return false
	if not pending.is_empty():
		var due: int = int(pending.get("due_day", -1))
		var proposed: int = int(pending.get("proposed_day", -1))
		var children: Variant = pending.get("offspring", [])
		var expected_id: String = "animal_birth:" + _actor_id(actor) + ":" + str(serial) + ":" + str(due)
		if due < 0 or proposed < due or proposed > last or str(pending.get("event_id", "")) != expected_id or str(pending.get("parent_id", "")) != _actor_id(actor) or str(pending.get("species_key", "")) != key or str(pending.get("mode", "")) != str(p["mode"]) or not children is Array or children.size() < int(p["litter_min"]) or children.size() > int(p["litter_max"]):
			return false
		if not is_equal_approx(float(pending.get("birth_food_cost", -1)), float(p["birth_food_per_child"]) * children.size()) or not is_equal_approx(float(pending.get("birth_water_cost", -1)), float(p["birth_water_per_child"]) * children.size()):
			return false
		for i in range(children.size()):
			var child: Variant = children[i]
			if not child is Dictionary or int(child.get("child_index", -1)) != i or str(child.get("species_key", "")) != key or str(child.get("parent_id", "")) != _actor_id(actor) or int(child.get("birth_day", -1)) != proposed or str(child.get("life_stage", "")) != "juvenile":
				return false
			if not _valid_model(key, str(child.get("adult_model_id", "")), false) or not _valid_model(key, str(child.get("model_id", "")), bool(child.get("juvenile_visual_available", false))):
				return false
			if not bool(p["cohort"]) and (str(child.get("sex", "")) not in ["male", "female"] or int(child.get("represented_count", 0)) != 1):
				return false
			if bool(p["cohort"]) and (str(child.get("sex", "")) != "cohort" or int(child.get("represented_count", 0)) < 2 or int(child.get("represented_count", 0)) > 12):
				return false
	return true

func _visual_scale(age: int, maturity: int, juvenile: bool, genuine: bool) -> float:
	if not juvenile:
		return 1.0
	# Existing juvenile art already has a size; fallback is explicitly scaled
	# adult art, not an authored baby. Root decides camera rendering.
	return 1.0 if genuine else clampf(0.40 + 0.60 * float(age) / float(maxi(1, maturity)), 0.40, 1.0)

func _condition(actor: Dictionary, field: String, fallback: float = 100.0) -> float:
	var w: Variant = actor.get("wellbeing", {})
	var value: Variant = w.get(field, actor.get(field, fallback)) if w is Dictionary else actor.get(field, fallback)
	return clampf(float(value), 0.0, 100.0)

func _alive(actor: Dictionary) -> bool:
	return bool(actor.get("alive", actor.get("is_alive", true))) and not bool(actor.get("dead", false)) and _condition(actor, "health") > 0.0

func _ready_wellbeing(actor: Dictionary, p: Dictionary) -> bool:
	return _alive(actor) and bool(actor.get("breeding_allowed", true)) and _condition(actor, "health") >= float(p["health_min"]) and _condition(actor, "nutrition") >= float(p["wellbeing_min"]) and _condition(actor, "hydration") >= float(p["wellbeing_min"]) and float(actor.get("available_food", INF)) >= float(p["extra_daily_food"]) and float(actor.get("available_water", INF)) >= float(p["extra_daily_water"])

func _adult_fertile(l: Dictionary, p: Dictionary, day: int) -> bool:
	var age: int = day - int(l.get("birth_day", day))
	return age >= int(p["maturity_days"]) and age < int(float(p["max_age_days"]) * 0.82) and not l.is_empty() and int(l.get("schema_version", 0)) == SCHEMA_VERSION

func eligible_pair(actor: Dictionary, partner: Dictionary, profile: Dictionary, day: int) -> bool:
	# A managed herd's soft target applies at conception only. Keeping
	# this separate from wellbeing preserves an ongoing gestation.
	if not bool(actor.get("conception_allowed", true)) or not bool(partner.get("conception_allowed", true)):
		return false
	var l: Dictionary = _life(actor)
	var key: String = str(l.get("species_key", ""))
	if not _ready or not _traits.has(key) or str(profile.get("species_key", key)) != key or _actor_id(actor).is_empty():
		return false
	var p: Dictionary = _traits[key]
	if str(p["mode"]) == "sterile" or not _adult_fertile(l, p, day) or day < int(l.get("next_reproduction_day", day)) or not l.get("gestation", {}).is_empty() or not l.get("pending_birth", {}).is_empty() or not _ready_wellbeing(actor, p):
		return false
	if bool(p["cohort"]):
		return int(l.get("represented_count", 1)) >= 2
	if partner.is_empty() or _actor_id(partner).is_empty() or _actor_id(partner) == _actor_id(actor):
		return false
	var other: Dictionary = _life(partner)
	if str(other.get("species_key", "")) != key or not _adult_fertile(other, p, day) or not _ready_wellbeing(partner, p):
		return false
	if str(l.get("sex", "")) != str(p["carrier_sex"]) or str(other.get("sex", "")) not in ["female", "male"] or str(other.get("sex", "")) == str(l.get("sex", "")):
		return false
	var management: String = str(l.get("management", "wild"))
	if (management == "managed") != (str(other.get("management", "wild")) == "managed"):
		return false
	# The caller selects local candidates. If it gives herd or cell identity,
	# reject conflicting known identities; do not infer proximity otherwise.
	for key_name in ["herd_id", "owner", "cell_key"]:
		var a: String = str(actor.get(key_name, ""))
		var b: String = str(partner.get(key_name, ""))
		if not a.is_empty() and not b.is_empty() and a != b:
			return false
	return true

func _make_proposal(actor: Dictionary, l: Dictionary, p: Dictionary, day: int) -> Dictionary:
	var parent_id: String = _actor_id(actor)
	var g: Dictionary = l["gestation"]
	var serial: int = int(l["birth_serial"])
	var count: int = clampi(int(g["count"]), 1, MAX_LITTER)
	var due_day: int = int(g["due_day"])
	var event_id: String = "animal_birth:" + parent_id + ":" + str(serial) + ":" + str(due_day)
	var children: Array[Dictionary] = []
	for i in range(count):
		var sex: String = "cohort" if bool(p["cohort"]) else ("female" if _seed(event_id, str(l["species_key"]), i) % 2 == 0 else "male")
		var model: Dictionary = offspring_model_selection(str(l["species_key"]), sex)
		var represented: int = 1
		if bool(p["cohort"]):
			represented = clampi(2 + _seed(event_id, "cohort", i) % 5, 2, int(p["representative_offspring_count_max"]))
		children.append({"species_key": str(l["species_key"]), "sex": sex, "birth_day": day,
			"stage": "juvenile", "life_stage": "juvenile", "age_days": 0, "model_id": str(model["model_id"]), "adult_model_id": str(model["adult_model_id"]), "species_id": str(model["adult_model_id"]),
			"juvenile_visual_available": bool(model["juvenile_visual_available"]), "juvenile_render_mode": str(model["juvenile_render_mode"]),
			"management": str(l["management"]), "owner": str(actor.get("owner", "")), "represented_count": represented, "child_index": i, "parent_id": parent_id,
			"partner_id": str(g["partner_id"])})
	return {"event_id": event_id, "parent_id": parent_id, "partner_id": str(g["partner_id"]), "species_key": str(l["species_key"]), "mode": str(p["mode"]),
		"due_day": due_day, "proposed_day": day, "offspring": children, "birth_food_cost": float(p["birth_food_per_child"]) * count,
		"birth_water_cost": float(p["birth_water_per_child"]) * count}

func _synchronize_actor(out: Dictionary, l: Dictionary) -> void:
	for k in ["sex", "model_id", "stage", "birth_day", "age_days", "represented_count", "management"]:
		out[k] = l[k]
	out["life_stage"] = l["stage"]
	out["lifecycle"] = l

func daily_update(actor: Dictionary, profile: Dictionary, day: int, partner: Dictionary = {}) -> Dictionary:
	var out: Dictionary = actor.duplicate(true)
	var l: Dictionary = _life(out)
	var events: Array[Dictionary] = []
	var births: Array[Dictionary] = []
	var food: float = 0.0
	var water: float = 0.0
	var death: Dictionary = {}
	var key: String = str(l.get("species_key", ""))
	if not _valid_state(out, l) or str(profile.get("species_key", key)) != key or day < 0:
		return {"ok": false, "error": "initialize_valid_actor_first", "actor": out, "birth_proposals": births, "events": events, "extra_food_cost": food, "extra_water_cost": water, "food_cost": food, "death_proposal": death}
	var p: Dictionary = _traits[key]
	var last: int = int(l["last_updated_day"])
	if day < last:
		return {"ok": false, "error": "day_before_saved_lifecycle", "actor": out, "birth_proposals": births, "events": events, "extra_food_cost": food, "extra_water_cost": water, "food_cost": food, "death_proposal": death}
	var limit_day: int = mini(day, last + MAX_DAYS_PER_UPDATE)
	if not _alive(out):
		return {"ok": true, "actor": out, "birth_proposals": births, "events": events, "extra_food_cost": food, "extra_water_cost": water, "food_cost": food, "death_proposal": death, "processed_through_day": last, "needs_catchup": false}
	for tick in range(last + 1, limit_day + 1):
		l["last_updated_day"] = tick
		l["age_days"] = maxi(0, tick - int(l["birth_day"]))
		var age: int = int(l["age_days"])
		var maturity: int = int(p["maturity_days"])
		var elder: bool = age >= int(float(p["max_age_days"]) * 0.82)
		if str(l["stage"]) == "juvenile" and age >= maturity:
			l["stage"] = "adult"
			l["model_id"] = str(l["adult_model_id"])
			l["juvenile_render_mode"] = "adult"
			l["visual_scale"] = 1.0
			events.append({"type": "matured", "actor_id": _actor_id(out), "day": tick, "model_id": str(l["model_id"])})
		if elder and str(l["stage"]) == "adult":
			l["stage"] = "elder"
			events.append({"type": "elder", "actor_id": _actor_id(out), "day": tick})
		l["fertile"] = str(p["mode"]) != "sterile" and _adult_fertile(l, p, tick)
		if str(l["stage"]) == "juvenile":
			l["visual_scale"] = _visual_scale(age, maturity, true, bool(l["juvenile_visual_available"]))
			var stress: bool = minf(_condition(out, "nutrition"), minf(_condition(out, "hydration"), _condition(out, "health"))) < float(p["offspring_survival_min"])
			l["juvenile_stress_days"] = int(l["juvenile_stress_days"]) + 1 if stress else 0
			if int(l["juvenile_stress_days"]) >= 3:
				events.append({"type": "juvenile_survival_risk", "actor_id": _actor_id(out), "day": tick, "stress_days": int(l["juvenile_stress_days"])})
		if age >= int(p["max_age_days"]):
			death = {"event_id": "animal_old_age:" + _actor_id(out) + ":" + str(int(l["birth_day"]) + int(p["max_age_days"])), "actor_id": _actor_id(out), "day": tick, "reason": "old_age"}
			break
		if not l["pending_birth"].is_empty():
			# Same stable proposal until atomic caller acknowledgement.
			continue
		if not l["gestation"].is_empty():
			var g: Dictionary = l["gestation"]
			var good: bool = _ready_wellbeing(out, p) and food + float(p["extra_daily_food"]) <= float(out.get("available_food", INF)) and water + float(p["extra_daily_water"]) <= float(out.get("available_water", INF))
			if good:
				food += float(p["extra_daily_food"])
				water += float(p["extra_daily_water"])
				g["stress_days"] = 0
			else:
				g["stress_days"] = int(g.get("stress_days", 0)) + 1
			if int(g["stress_days"]) >= 3:
				l["gestation"] = {}
				l["next_reproduction_day"] = tick + int(p["recovery_days"])
				events.append({"type": "reproduction_aborted_due_to_condition", "actor_id": _actor_id(out), "day": tick})
			elif tick >= int(g["due_day"]) and good:
				l["pending_birth"] = _make_proposal(out, l, p, tick)
				l["gestation"] = {}
			else:
				l["gestation"] = g
			continue
		_synchronize_actor(out, l)
		if eligible_pair(out, partner, profile, tick) and food + float(p["extra_daily_food"]) <= float(out.get("available_food", INF)) and water + float(p["extra_daily_water"]) <= float(out.get("available_water", INF)):
			var roll: int = _seed(_actor_id(out), key + ":" + _actor_id(partner), tick) % 1000
			if roll < int(p["chance_per_mille"]):
				l["birth_serial"] = int(l["birth_serial"]) + 1
				var lo: int = int(p["litter_min"])
				var hi: int = int(p["litter_max"])
				var count: int = lo + _seed(_actor_id(out), "litter:" + key, int(l["birth_serial"])) % maxi(1, hi - lo + 1)
				l["gestation"] = {"start_day": tick, "due_day": tick + int(p["duration_days"]), "partner_id": "" if bool(p["cohort"]) else _actor_id(partner), "count": count, "stress_days": 0, "mode": str(p["mode"])}
				events.append({"type": "reproduction_started", "actor_id": _actor_id(out), "day": tick, "due_day": int(l["gestation"]["due_day"]), "mode": str(p["mode"])})
	_synchronize_actor(out, l)
	if int(l["age_days"]) >= int(p["max_age_days"]) and death.is_empty():
		death = {"event_id": "animal_old_age:" + _actor_id(out) + ":" + str(int(l["birth_day"]) + int(p["max_age_days"])), "actor_id": _actor_id(out), "day": int(l["last_updated_day"]), "reason": "old_age"}
	if not l["pending_birth"].is_empty() and death.is_empty():
		births.append(l["pending_birth"].duplicate(true))
	return {"ok": true, "actor": out, "birth_proposals": births, "events": events, "extra_food_cost": food, "extra_water_cost": water, "food_cost": food,
		"juvenile_food_ratio": float(p["juvenile_food_ratio"]) if str(l["stage"]) == "juvenile" else 1.0,
		"death_proposal": death, "processed_through_day": int(l["last_updated_day"]), "needs_catchup": int(l["last_updated_day"]) < day and death.is_empty()}

func acknowledge_birth(actor: Dictionary, event_id: String, accepted_count: int, day: int) -> Dictionary:
	# Caller applies this result only in the same authoritative transaction as
	# child admission, environmental/food ledger and event-id commit.
	var out: Dictionary = actor.duplicate(true)
	var l: Dictionary = _life(out)
	var key: String = str(l.get("species_key", ""))
	if not _valid_state(out, l):
		return out
	if str(l.get("last_ack_event_id", "")) == event_id:
		return out
	var pending: Dictionary = l.get("pending_birth", {})
	if pending.is_empty() or str(pending.get("event_id", "")) != event_id or day < int(pending.get("proposed_day", day)) or accepted_count < 0 or accepted_count > pending.get("offspring", []).size():
		return out
	l["last_ack_event_id"] = event_id
	l["last_ack_count"] = accepted_count
	l["pending_birth"] = {}
	l["next_reproduction_day"] = maxi(day, int(l["last_updated_day"])) + int(_traits[key]["recovery_days"])
	_synchronize_actor(out, l)
	return out
