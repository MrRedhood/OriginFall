extends SceneTree
## Synthetic, non-canonical, single-world sparse regional equation workload.
const Ledger := preload("res://game/scripts/virtual_region_state.gd")
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var results: Array = []
	for n in [100, 1000, 10000]:
		var ledger := Ledger.new()
		ledger.configure(42981)
		var start := Time.get_ticks_usec()
		for idx in n:
			@warning_ignore("integer_division")
			var region := Vector2i(idx % 100, idx / 100)
			if not ledger.register_region(region, 5) or not ledger.register_stock(region, "oak_log", 20, 365, 1, 1):
				printerr("fixture registration failed")
				quit(1)
				return
		var init_usec := Time.get_ticks_usec() - start
		start = Time.get_ticks_usec()
		var calls := 0
		var largest_call := 0
		var durations := PackedInt64Array()
		while ledger.day < 365:
			var before := Time.get_ticks_usec()
			var result: Dictionary = ledger.advance_budgeted(365, 128)
			var elapsed := Time.get_ticks_usec() - before
			largest_call = maxi(largest_call, elapsed)
			durations.append(elapsed)
			calls += 1
			if not result.ok or result.work_used <= 0 or result.work_used > 128:
				printerr("budget progress failed")
				quit(1)
				return
		var simulate_usec := Time.get_ticks_usec() - start
		durations.sort()
		start = Time.get_ticks_usec()
		var serialized := JSON.stringify(ledger.snapshot())
		var save_usec := Time.get_ticks_usec() - start
		var state_hash := serialized.sha256_text()
		start = Time.get_ticks_usec()
		var restored := Ledger.new()
		if not restored.restore(JSON.parse_string(serialized)) or JSON.stringify(restored.snapshot()).sha256_text() != state_hash:
			printerr("restore/determinism failed")
			quit(1)
			return
		var load_usec := Time.get_ticks_usec() - start
		var total: int = 0
		for region in restored.snapshot().regions.values():
			var stock: Dictionary = region.stocks.oak_log
			total += int(stock.available) + int(stock.reserve) + int(stock.consumed) + int(stock.treasury)
		if total != n * 385 or restored.metrics().population != n * 5:
			printerr("conservation failed")
			quit(1)
			return
		results.append({"regions": n, "population": n * 5, "days": 365, "resource_records": n, "init_usec": init_usec, "simulate_usec": simulate_usec, "max_call_usec": largest_call, "p50_call_usec": durations[ceili(durations.size()*0.50)-1], "p95_call_usec": durations[ceili(durations.size()*0.95)-1], "p99_call_usec": durations[ceili(durations.size()*0.99)-1], "calls": calls, "work_budget": 128, "snapshot_bytes": serialized.to_utf8_buffer().size(), "serialize_usec": save_usec, "restore_usec": load_usec, "engine_static_peak_bytes": OS.get_static_memory_peak_usage(), "hash": state_hash})
		print("VIRTUAL_REGION_BENCHMARK ", JSON.stringify(results[-1]))
	print("VIRTUAL_REGION_BENCHMARK_QA scenarios=%d failures=0" % results.size())
	quit()
