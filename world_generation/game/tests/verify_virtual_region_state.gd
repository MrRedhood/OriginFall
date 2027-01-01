extends SceneTree
const Ledger := preload("res://game/scripts/virtual_region_state.gd")
const Overlay := preload("res://game/scripts/virtual_benchmark_overlay.gd")
var checks := 0
var failures := 0
const A := Vector2i(0, 0)
const B := Vector2i(149, 149)
const C := Vector2i(50, 50)
func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)
func setup() -> RefCounted:
	var l := Ledger.new()
	l.configure(9223372036854775807)
	ck(l.register_region(A, 10, [750, 1000, 1250, 500]), "region A")
	ck(l.register_region(B, 5), "region B")
	ck(l.register_stock(A, "oak_log", 30, 500, 8, 2, 1, 1), "A finite stock")
	ck(l.register_stock(B, "oak_log", 1, 0, 0, 1), "B finite stock")
	ck(l.register_route("route_01", A, B, "oak_log", 10, 10, 100), "explicit route")
	return l
func total(l: RefCounted) -> int:
	var s: Dictionary = l.snapshot()
	var amount := 0
	for region in s.regions.values():
		for stock in region.stocks.values():
			for field in ["available", "reserve", "treasury", "consumed"]:
				amount += int(stock[field])
	for route in s.routes.values():
		amount += int(route.lost)
	return amount
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var empty := Ledger.new()
	empty.configure(-9223372036854775807)
	ck(empty.advance_to(365), "empty world advance")
	ck(empty.metrics().population == 0 and empty.snapshot().regions.is_empty(), "empty regions stay empty")
	ck(not empty.register_region(Vector2i(150, 0)), "upper edge rejected")
	ck(not empty.register_region(Vector2i(-1, 0)), "negative coordinate rejected")
	ck(empty.metrics().addressable_regions==22500 and empty.snapshot().regions.size()==0, "all 22,500 regions addressable without allocation")
	var legacy := Ledger.new()
	legacy.configure(42,100)
	ck(legacy.register_region(Vector2i(99,99),3) and not legacy.register_region(Vector2i(100,0)), "legacy region domain remains separate")
	var old_save:Dictionary=legacy.snapshot()
	var old_restored:=Ledger.new()
	ck(old_save.schema==1 and not old_save.has("region_count") and old_restored.restore(old_save) and old_restored.region_count==100 and old_restored.snapshot()==old_save, "legacy ledger exact restore")
	var l := setup()
	ck(total(l) == 531, "finite initial total")
	ck(not l.register_region(A, 999), "duplicate region no phantom population")
	ck(not l.register_stock(A, "oak_log", 999, 0), "duplicate stock denied")
	ck(not l.register_stock(C, "oak_log", 1, 0), "nonexistent region denied")
	ck(not l.register_stock(A, "stone", -1, 0), "negative stock rejected")
	ck(not l.register_route("bad", A, A, "oak_log", 1), "self route rejected")
	var day0: Dictionary = l.snapshot()
	ck(not l.advance_to(367) and l.snapshot() == day0, "overbudget rejection has no partial effect")
	ck(l.advance_to(1), "one day")
	var sa: Dictionary = l.region_snapshot(A).stocks.oak_log
	var sb: Dictionary = l.region_snapshot(B).stocks.oak_log
	ck(sa.reserve == 494 and sa.consumed == 1 and sa.available == 25, "season carry, finite supply, demand and route")
	ck(sb.available == 9 and sb.consumed == 1, "route delivers only net stock")
	ck(total(l) == 531, "day 1 conservation incl tax and decay loss")
	ck(l.advance_to(360), "remaining year")
	ck(total(l) == 531, "year conservation")
	ck(l.metrics().population == 15 and l.metrics().regions == 2, "unchanged explicit population")
	ck(l.region_snapshot(A).stocks.oak_log.reserve == 0, "finite reserve exhausted")
	ck(l.region_snapshot(A).stocks.oak_log.shortfall > 0, "shortages are accounted")
	ck(l.region_snapshot(A).stocks.oak_log.treasury > 0, "tax transfer not newly created")
	var ref: Dictionary = l.snapshot()
	var stepped := setup()
	for i in range(1, 361):
		ck(stepped.advance_to(i), "single day " + str(i))
		ck(total(stepped) == 531, "daily conservation " + str(i))
	ck(stepped.snapshot() == ref, "batch and stepped identical")
	var budgeted := setup()
	for _iteration in range(200):
		var progress: Dictionary = budgeted.advance_budgeted(360, 11)
		ck(progress.ok and progress.work_used <= 11, "bounded budget")
		if not progress.pending:
			break
	ck(budgeted.snapshot() == ref, "small work budgets identical")
	var partial := setup()
	var first: Dictionary = partial.advance_budgeted(360, 1)
	ck(first.ok and first.pending and first.work_used == 1 and partial.day == 0, "partial-day work advances without skipping")
	ck(partial.region_snapshot(A).is_empty() and not partial.claim_active(A) and not partial.register_stock(A, "stone", 1, 0), "incomplete-day stock cannot be observed/mutated")
	var partial_save: Dictionary = JSON.parse_string(JSON.stringify(partial.snapshot()))
	var resumed := Ledger.new()
	ck(resumed.restore(partial_save) and resumed.snapshot() == partial.snapshot(), "persist and resume exact partial cursor")
	for i in 2000:
		var p: Dictionary = resumed.advance_budgeted(360, 1)
		ck(p.ok and p.work_used <= 1, "one-unit bounded resume")
		if not p.pending:
			break
	ck(resumed.snapshot() == ref, "one-unit resumed state exact")
	partial_save.pending.region_cursor = 2
	ck(not resumed.restore(partial_save), "invalid partial cursor rejected")
	var cloned := Ledger.new()
	ck(cloned.restore(JSON.parse_string(JSON.stringify(ref))), "JSON round-trip restore")
	ck(cloned.snapshot() == ref and cloned.seed == 9223372036854775807, "exact seed and integer stock restoration")
	var prior: Dictionary = cloned.snapshot()
	var bad := prior.duplicate(true)
	bad.regions["0:0"].stocks.oak_log.available = -1
	ck(not cloned.restore(bad) and cloned.snapshot() == prior, "corrupt stock rejected atomically")
	bad = prior.duplicate(true)
	bad.routes.route_01.dst = "150:150"
	ck(not cloned.restore(bad) and cloned.snapshot() == prior, "invalid route rejected atomically")
	bad = prior.duplicate(true)
	bad.regions["0:0"].last_sim_day = 359
	ck(not cloned.restore(bad) and cloned.snapshot() == prior, "stale region day rejected atomically")
	var migration:=setup()
	ck(migration.claim_active(A) and migration.reconcile_active_citizens(A,10,1,2,8) and migration.region_snapshot(A).population==17,"Arrivals add to births and deaths exactly once")
	ck(migration.reconcile_active_citizens(A,10,1,2,8) and migration.region_snapshot(A).population==17,"Repeated active sync keeps arrivals stable")
	ck(not migration.reconcile_active_citizens(A,10,1,2,-1) and not migration.reconcile_active_citizens(B,5,0,0,8),"Reject negative arrivals or inactive region")
	var active := setup()
	ck(active.claim_active(A) and not active.claim_active(A), "exclusive active ownership")
	ck(active.apply_active_delta(A, "oak_log", 5, 4), "active finite transfer")
	var active_before: Dictionary = active.region_snapshot(A).stocks
	ck(active.advance_to(2) and active.region_snapshot(A).stocks == active_before, "coarse ledger cannot change active stock")
	ck(active.release_active(A) and active.advance_to(3), "coarse rehydration")
	ck(active.region_snapshot(A).stocks != active_before, "off-window rate resumes")
	ck(total(active) == 531, "active transitions conserve stock")
	ck(not active.apply_active_delta(A, "oak_log", 1, 0), "active write while coarse rejected")
	var pan := setup()
	pan.set_active_bounds(Vector2i(0, 0), Vector2i(2, 2))
	ck(pan.advance_to(360) and pan.snapshot() == ref, "camera pan cannot change authority")
	# Labeled diagnostic view fixture; live cap enforcement is covered by
	# verify_livestock_economy using actual production receipts.
	var ledger := {"owners":{"production_receipts":{"remaining":100,"status":"warning"}}, "warnings":["production_receipts"], "last_reasons":{"livestock":"Fixture owner refusal"}}
	var overlay := Overlay.new()
	overlay.bind(func(): return {"render_window_km": 12, "loaded_chunks": 9, "active_triangles": 1000, "background_tick_usec": 32, "ledger_capacity":ledger})
	root.add_child(overlay)
	overlay.set_open(true)
	var report: Dictionary = overlay.report()
	ck(report.active_window_km == 12 and report.loaded_chunks == 9 and report.active_triangles == 1000, "overlay uses actual provider")
	ck(report.background_tick_usec == 32 and not report.physical_device_verified, "tick and no hardware claim")
	ck(report.world_metrics.ledger_capacity == ledger, "copyable benchmark preserves exact capacity diagnostics")
	ck("Ledger warning: 100 left" in overlay._label.text and "production receipts" in overlay._label.text, "visible benchmark warning identifies owner and remaining capacity")
	if DisplayServer.get_name() == "headless":
		ck(report.fps == null and report.draw_calls == null, "headless FPS explicitly unavailable")
	# Comparison history math: deliberately synthetic completed measurements,
	# not physical FPS samples. Distinct settings/durations must not overwrite.
	var measure:Dictionary={"start_workload":{"world_seed":"seed-1","render_window_km":12,
		"game_speed":1,"quality":"low","fps_cap":30,"auto_quality":false},"requested_duration_seconds":15,"sample_id":"one"}
	var first_key:=Overlay.history_key(measure)
	overlay._store_sample(measure)
	var peer:Dictionary=measure.duplicate(true);peer.start_workload.quality="high";peer.sample_id="two"
	overlay._store_sample(peer)
	ck(Overlay.history_key(peer)!=first_key and overlay.report().soak_samples.size()==2,"Same window and speed compare distinct graphics profiles")
	peer=measure.duplicate(true);peer.start_workload.fps_cap=60;peer.sample_id="three"
	overlay._store_sample(peer)
	peer=measure.duplicate(true);peer.start_workload.auto_quality=true;peer.sample_id="four"
	overlay._store_sample(peer)
	peer=measure.duplicate(true);peer.requested_duration_seconds=60;peer.sample_id="five"
	overlay._store_sample(peer)
	peer=measure.duplicate(true);peer.start_workload.world_seed="seed-2";peer.sample_id="six"
	overlay._store_sample(peer)
	ck(overlay.report().soak_samples.size()==6,"Frame cap, auto quality, requested duration and world seed retained separately")
	peer=measure.duplicate(true);peer.sample_id="one-repeat";overlay._store_sample(peer)
	ck(overlay.report().soak_samples.size()==6 and overlay.report().soak_samples[-1].sample_id=="one-repeat","Repeat exact workload replaces old sample and retains newest order")
	peer.start_workload.quality="mutated"
	ck(overlay.report().soak_samples[-1].start_workload.quality=="low","Caller cannot mutate preserved sample")
	for i in range(20):
		peer=measure.duplicate(true);peer.start_workload.world_seed="seed-"+str(i+10);peer.sample_id=str(i);overlay._store_sample(peer)
	ck(overlay.report().soak_samples.size()==Overlay.MAX_HISTORY and overlay.report().soak_samples[0].sample_id=="8" and overlay.report().soak_samples[-1].sample_id=="19","History evicts oldest exact workload at fixed capacity")
	ck(overlay._copy_button.text=="Copy report (12)","Copy control shows number of retained reports")
	overlay.set_interaction_enabled(false)
	ck(not overlay.visible and not overlay.is_processing(), "modal overlay hidden and sampling suspended")
	overlay.set_open(true)
	ck(not overlay.is_processing(), "modal cannot reopen higher overlay")
	overlay.set_interaction_enabled(true)
	overlay.set_open(true)
	ck(overlay.visible and overlay.is_processing(), "free-world overlay can reopen")
	overlay.set_open(false)
	ck(not overlay.is_processing(), "hidden overlay suspends polling")
	overlay.queue_free()
	print("VIRTUAL_REGION_STATE_QA checks=%d failures=%d" % [checks, failures])
	quit(1 if failures else 0)
