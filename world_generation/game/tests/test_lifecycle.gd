extends SceneTree
const Life = preload("res://game/scripts/animal_lifecycle.gd")
var tests: int = 0
func check(v: bool, label: String) -> void:
	if not v:
		printerr("FAIL: " + label)
		quit(1)
		assert(v)
	else:
		tests += 1
		print("PASS " + label)
func read_json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))
func model(catalog: Dictionary, id: String) -> Dictionary:
	for m in catalog["records"]:
		if m["id"] == id:
			return m
	return {}
func actor(id: String, key: String, sex: String, owner: String = "") -> Dictionary:
	return {"id": id, "species_key": key, "sex": sex, "alive": true, "owner": owner, "wellbeing": {"health": 100, "nutrition": 100, "hydration": 100}, "available_food": 100, "available_water": 100}
func _initialize() -> void:
	var catalog: Dictionary = read_json("res://game/data/animal_species.json")
	var traits: Dictionary = read_json("res://game/data/animal_lifecycle_profiles.json")
	var lc = Life.new()
	var cfg: Dictionary = lc.configure(catalog, traits)
	check(cfg["ok"] and cfg["species_count"] == traits["profiles"].size() and cfg["model_count"] == catalog["records"].size(), "configure all 144 species and 156 checked models")
	check(not traits["profiles"].has("human"), "no human reproduction map")
	var tp: Dictionary = traits["profiles"]
	check(tp["chicken"]["duration_days"] == 21 and tp["chicken"]["maturity_days"] >= 120 and tp["chicken"]["max_age_days"] >= 365 * 5, "real chicken incubation, maturation and age")
	check(tp["cattle"]["duration_days"] == 283 and tp["cattle"]["maturity_days"] >= 365 and tp["cattle"]["max_age_days"] >= 365 * 15, "real cattle gestation, maturation and age")
	check(tp["wild_1"]["duration_days"] >= 650 and tp["wild_2"]["duration_days"] >= 650 and tp["wild_2"]["maturity_days"] >= 365 * 8 and tp["wild_2"]["max_age_days"] >= 365 * 50, "real elephant life history")
	check(tp["wild_108"]["maturity_days"] >= 365 * 25 and tp["wild_108"]["duration_days"] == 60, "sea turtle maturity measured in decades")
	var all_real_scale: bool = true
	for key in tp:
		var tr: Dictionary = tp[key]
		all_real_scale = all_real_scale and not str(tr["timing_status"]).is_empty() and not str(tr["timing_note"]).is_empty() and tr["max_age_days"] > tr["maturity_days"] and "Compressed" not in str(tr["explanation"])
	check(all_real_scale, "all species explicitly classified, no compressed calendar")
	var hen_p: Dictionary = model(catalog, "PAN-000001")
	var rooster_p: Dictionary = model(catalog, "PAN-000002")
	# Deterministic forced fertility isolated test, no simulation defaults changed.
	var test_traits: Dictionary = traits.duplicate(true)
	test_traits["profiles"]["chicken"]["chance_per_mille"] = 1000
	var l = Life.new()
	check(l.configure(catalog, test_traits)["ok"], "test fixture config")
	var h: Dictionary = l.initialize(actor("hen001", "chicken", "female", "farmA"), hen_p, 100, "female")
	var r: Dictionary = l.initialize(actor("roo001", "chicken", "male", "farmA"), rooster_p, 100, "male")
	check(h["life_stage"] == "adult" and h["species_id"] == "PAN-000001" and h["model_id"] == "PAN-000001", "hen initial model and adult state")
	check(l.eligible_pair(h, r, hen_p, 101), "same-species managed pair eligible")
	var r2: Dictionary = r.duplicate(true)
	r2["owner"] = "farmB"
	check(not l.eligible_pair(h, r2, hen_p, 101), "different managed herds cannot breed")
	var r3: Dictionary = r.duplicate(true)
	r3["wellbeing"]["nutrition"] = 20
	check(not l.eligible_pair(h, r3, hen_p, 101), "nutrition gates pair")
	var x: Dictionary = l.daily_update(h, hen_p, 101, r)
	check(x["ok"] and x["actor"]["lifecycle"]["gestation"]["mode"] == "egg_incubation", "start egg-incubation proposal")
	var due: int = int(x["actor"]["lifecycle"]["gestation"]["due_day"])
	check(due == 122, "due day precisely scheduled")
	var pre: Dictionary = l.daily_update(x["actor"], hen_p, due-1, r)
	check(pre["birth_proposals"].is_empty() and pre["food_cost"] > 0, "no premature hatch; gestation feeding cost")
	var b: Dictionary = l.daily_update(pre["actor"], hen_p, due, r)
	check(b["birth_proposals"].size() == 1, "hatch proposal on due day")
	var event: Dictionary = b["birth_proposals"][0]
	check(event["offspring"].size() >= 1 and event["offspring"].size() <= 4, "bounded chicken clutch")
	check(event["offspring"][0]["model_id"] == "PAN-000003" and event["offspring"][0]["juvenile_visual_available"], "real chick visual mapping")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(b["actor"]))
	var retry: Dictionary = l.daily_update(saved, hen_p, due, r)
	check(retry["birth_proposals"][0]["event_id"] == event["event_id"] and retry["food_cost"] == 0, "saved pending proposal same ID, no repeated food charge")
	var ack: Dictionary = l.acknowledge_birth(retry["actor"], event["event_id"], 1, due)
	check(ack["lifecycle"]["pending_birth"].is_empty() and ack["lifecycle"]["last_ack_count"] == 1, "accepted birth atomically clears pending")
	check(l.daily_update(ack, hen_p, due, r)["birth_proposals"].is_empty(), "acknowledged birth never repeated")
	check(JSON.stringify(l.acknowledge_birth(ack, event["event_id"], 1, due)) == JSON.stringify(ack), "idempotent repeated acknowledgement")
	var child: Dictionary = event["offspring"][0].duplicate(true)
	child["id"] = "chick001"
	child["alive"] = true
	child["wellbeing"] = {"health": 100, "nutrition":100, "hydration":100}
	var cp: Dictionary = model(catalog, child["model_id"])
	child = l.initialize(child, cp, due, str(child["sex"]))
	check(child["life_stage"] == "juvenile" and child["model_id"] == "PAN-000003", "new chick lifecycle")
	check(not l.eligible_pair(child, r, cp, due), "juvenile cannot breed")
	var grown: Dictionary = l.daily_update(child, cp, due + int(test_traits["profiles"]["chicken"]["maturity_days"]))
	check(grown["actor"]["life_stage"] == "adult" and grown["actor"]["model_id"] in ["PAN-000001","PAN-000002"], "chick matures to correct adult model")
	# No genuine infant art for cattle: distinguish fallback from actual baby.
	var calf_profile: Dictionary = model(catalog, "PAN-000026")
	var calf: Dictionary = actor("calf", "cattle", "female", "farmA")
	calf["stage"] = "juvenile"
	calf["birth_day"] = 100
	calf = l.initialize(calf, calf_profile, 100, "female")
	check(calf["life_stage"] == "juvenile" and not calf["lifecycle"]["juvenile_visual_available"] and calf["lifecycle"]["juvenile_render_mode"] == "adult_fallback_not_baby_art" and calf["lifecycle"]["visual_scale"] < 1.0, "calf fallback honest, not fake baby art")
	var mule: Dictionary = l.initialize(actor("mule1","mule","female","farmA"),model(catalog,"PAN-000025"),100)
	var mule2: Dictionary = l.initialize(actor("mule2","mule","male","farmA"),model(catalog,"PAN-000025"),100)
	check(not l.eligible_pair(mule,mule2,model(catalog,"PAN-000025"),101), "mule sterile")
	var horse: Dictionary = l.initialize(actor("horse","horse","male","farmA"),model(catalog,"PAN-000023"),100)
	check(not l.eligible_pair(mule,horse,model(catalog,"PAN-000025"),101), "no cross-species pairing")
	var boar: Dictionary = l.offspring_model_selection("wild_29","female")
	check(boar["model_id"] == "PAN-000054" and boar["juvenile_visual_available"], "verified juvenile wild boar model")
	var overlay: Dictionary = Life.new().configure(catalog,test_traits,{"cattle":"FAKE-000001","chicken":"PAN-000003"})
	check(overlay["ok"] and "cattle" in overlay["overlay_rejected"], "unverified juvenile override rejected")
	var lonely: Dictionary = l.initialize(actor("hen002","chicken","female","farmA"),hen_p,100)
	check(l.daily_update(lonely,hen_p,120)["actor"]["lifecycle"]["gestation"].is_empty(), "no partner no breeding")
	var replay_day: int = due
	var again: Dictionary = l.daily_update(h,hen_p,replay_day,r)
	check(JSON.stringify(again["birth_proposals"]) == JSON.stringify(b["birth_proposals"]), "deterministic catch-up and day-by-day replay")
	var invalid: Dictionary = l.initialize(actor("human","human","female"),{"species_key":"human"},100)
	check(invalid.has("lifecycle_error"), "human key rejected")
	# Reproduction modes and real conditional outcomes across distinct taxa.
	var advanced_traits: Dictionary = traits.duplicate(true)
	for key in ["cattle", "wild_1", "wild_99", "river_fish_school", "goose"]:
		advanced_traits["profiles"][key]["chance_per_mille"] = 1000
	var l2 = Life.new()
	check(l2.configure(catalog, advanced_traits)["ok"], "fixture covers live birth, male brood and cohort")
	var cow_p: Dictionary = model(catalog, "PAN-000026")
	var cow: Dictionary = l2.initialize(actor("cow1","cattle","female","farm"),cow_p,100,"female")
	var bull: Dictionary = l2.initialize(actor("bull1","cattle","male","farm"),cow_p,100,"male")
	var cow_start: Dictionary = l2.daily_update(cow,cow_p,101,bull)
	var cow_due: int = int(cow_start["actor"]["lifecycle"]["gestation"]["due_day"])
	check(cow_start["actor"]["lifecycle"]["gestation"]["mode"] == "live_birth" and cow_due == 384, "larger mammal live birth and longer gestation")
	var cow_born: Dictionary = l2.daily_update(cow_start["actor"],cow_p,cow_due,bull)
	check(cow_born["birth_proposals"].size() == 1 and cow_born["birth_proposals"][0]["offspring"].size() == 1, "bounded cow birth exactly one calf")
	check(not cow_born["birth_proposals"][0]["offspring"][0]["juvenile_visual_available"], "cattle newborn fallback explicitly unverified")
	var ep: Dictionary = model(catalog, "FAU-000001")
	var ef: Dictionary = l2.initialize(actor("elephant_f","wild_1","female"),ep,100,"female")
	var em: Dictionary = l2.initialize(actor("elephant_m","wild_1","male"),ep,100,"male")
	ef["available_food"] = 1000
	ef["available_water"] = 1000
	var es: Dictionary = l2.daily_update(ef,ep,101,em)
	var ed: int = int(es["actor"]["lifecycle"]["gestation"]["due_day"])
	check(ed == 770, "elephant gestation spans 669 actual days")
	var epre: Dictionary = l2.daily_update(es["actor"],ep,ed-1,em)
	check(epre["birth_proposals"].is_empty(), "no elephant birth on day before multi-year due date")
	var eb: Dictionary = l2.daily_update(JSON.parse_string(JSON.stringify(epre["actor"])),ep,ed,em)
	check(eb["birth_proposals"].size() == 1 and eb["birth_proposals"][0]["offspring"].size() == 1, "elephant birth survives save replay on real due day")
	var abort: Dictionary = cow_start["actor"].duplicate(true)
	abort["wellbeing"]["nutrition"] = 10
	abort = l2.daily_update(abort,cow_p,104,bull)["actor"]
	check(abort["lifecycle"]["gestation"].is_empty() and abort["lifecycle"]["next_reproduction_day"] > 104, "sustained poor condition aborts reproduction with cooldown")
	var poor_cow: Dictionary = cow.duplicate(true)
	poor_cow["available_food"] = 0
	check(not l2.eligible_pair(poor_cow,bull,cow_p,101), "real caller-provided food availability gate")
	var seahorse_p: Dictionary = model(catalog,"FAU-000099")
	var sm: Dictionary = l2.initialize(actor("seahorse_m","wild_99","male"),seahorse_p,100)
	var sf: Dictionary = l2.initialize(actor("seahorse_f","wild_99","female"),seahorse_p,100)
	check(l2.eligible_pair(sm,sf,seahorse_p,101) and not l2.eligible_pair(sf,sm,seahorse_p,101), "male-brooding fish uses male carrier role")
	var brood: Dictionary = l2.daily_update(sm,seahorse_p,101,sf)
	check(brood["actor"]["lifecycle"]["gestation"]["mode"] == "male_brood", "male-brooding mode begins")
	var school_p: Dictionary = model(catalog,"PAN-000059")
	var school: Dictionary = l2.initialize(actor("school1","river_fish_school","female"),school_p,100)
	check(school["sex"] == "cohort" and school["represented_count"] >= 2, "school is bounded cohort representative")
	var school_start: Dictionary = l2.daily_update(school,school_p,101)
	var school_due: int = int(school_start["actor"]["lifecycle"]["gestation"]["due_day"])
	var school_spawn: Dictionary = l2.daily_update(school_start["actor"],school_p,school_due)
	check(school_spawn["birth_proposals"][0]["offspring"].size() == 1 and school_spawn["birth_proposals"][0]["offspring"][0]["represented_count"] <= 12, "one bounded cohort baby group, no uncontrolled per-egg spawning")
	var one_school: Dictionary = school.duplicate(true)
	one_school["lifecycle"]["represented_count"] = 1
	check(not l2.eligible_pair(one_school,{},school_p,101), "single cohort representative cannot clone")
	var goose_p: Dictionary = model(catalog,"PAN-000009")
	var male_goose: Dictionary = l2.initialize(actor("goose1","goose","male","farm"),goose_p,100,"male")
	check(male_goose["sex"] == "male" and not male_goose["lifecycle"]["adult_sex_visual_compatible"], "single female model does not erase biological male or mislabel art")
	var malformed: Dictionary = b["actor"].duplicate(true)
	malformed["lifecycle"]["pending_birth"]["offspring"][0]["species_key"] = "human"
	check(not l.daily_update(malformed,hen_p,due,r)["ok"], "malformed saved pending offspring rejected")
	var rejected: Dictionary = l.acknowledge_birth(b["actor"],event["event_id"],0,due)
	check(rejected["lifecycle"]["pending_birth"].is_empty() and rejected["lifecycle"]["last_ack_count"] == 0, "population admission can reject event with zero births")
	check(not l.daily_update(grown["actor"],cp,due)["ok"], "backward time rejected without mutating state")
	var aged: Dictionary = actor("aged","chicken","female")
	aged["age_days"] = int(test_traits["profiles"]["chicken"]["max_age_days"]) - 1
	aged = l.initialize(aged,hen_p,100)
	var old: Dictionary = l.daily_update(aged,hen_p,101)
	check(not old["death_proposal"].is_empty(), "old age death proposal only, no registry mutation")
	var old_again: Dictionary = l.daily_update(old["actor"],hen_p,101)
	check(old_again["death_proposal"]["event_id"] == old["death_proposal"]["event_id"], "old-age event idempotent until root handles")
	var stressed: Dictionary = child.duplicate(true)
	stressed["wellbeing"]["nutrition"] = 10
	var stressed_out: Dictionary = l.daily_update(stressed,cp,due+3)
	check(stressed_out["actor"]["lifecycle"]["juvenile_stress_days"] == 3 and stressed_out["events"].size() >= 1, "juvenile survival risk tracked without silent death")
	var count_ok: int = 0
	for rec in catalog["records"]:
		var a: Dictionary = l.initialize(actor("sample_" + str(rec["id"]),str(rec["species_key"]),"",str(rec.get("management",""))),rec,50)
		if l.daily_update(a,rec,51)["ok"]:
			count_ok += 1
	check(count_ok == catalog["records"].size(),"every checked model can initialize and update one day")
	check(l.validate_actor(ack) and not l.validate_actor(malformed), "public save validator accepts valid and rejects corrupt actor")
	print("ALL ", tests, " lifecycle checks passed")
	quit(0)
