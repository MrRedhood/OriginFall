extends SceneTree
const Session = preload("res://game/scripts/originai_canonical_session.gd")
const Clock = preload("res://game/scripts/native_time_controller.gd")
const SEED := "20261227"
var checks := 0
var failures := 0

# Test-only deliberately malformed receipt; never a simulation mode.
class FaultReceipt extends RefCounted:
	var last_state: Dictionary = {"day":0,"pending_days":0,"game_over":false}
	var calls := 0
	func step(_days:int,budget:int)->Dictionary:
		calls += 1
		last_state.pending_days=1
		return {"ok":true,"day":0,"pending_days":1,"work":budget+1}
	func refresh_state()->Dictionary:
		return {"ok":true}

func ck(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func cleanup(path: String) -> void:
	var d := DirAccess.open(path)
	if d != null:
		for entry in d.get_files():
			d.remove(entry)

func native_finish(s: RefCounted, target: int, budget: int) -> bool:
	var guard := 0
	while int(s.last_state.day) < target and guard < 10000:
		var r: Dictionary = s.step(0 if int(s.last_state.pending_days) > 0 else 1, budget)
		if not r.ok:
			return false
		guard += 1
	return int(s.last_state.day) == target and int(s.last_state.pending_days) == 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	ck(Session.available(), "Actual native canonical extension")
	if failures:
		quit(1)
		return
	var s := Session.new()
	ck(s.start(SEED).ok, "Actual canonical five founders")
	var clock := Clock.new()
	clock.bind(s)
	var initial_hash: String = s.last_state.hash
	ck(clock.snapshot().mode == "paused" and clock.snapshot().completed_day == 0 and not clock.pending(), "Initially paused, no synthetic clock")
	for frame in range(1, 9):
		ck(not clock.tick(10000.0, frame).performed, "Paused ignores elapsed wall time")
	ck(s.last_state.hash == initial_hash, "Paused wall time leaves authoritative hash unchanged")
	ck(not clock.set_speed(-1) and not clock.set_speed(4) and clock.speed_index() == 1, "Reject invalid target rates")
	ck(not clock.set_work_budget(0) and not clock.set_work_budget(33), "Reject unbounded work")
	ck(not clock.single_day(33, 9).ok and s.last_state.hash == initial_hash, "Manual call rejects excessive budget")
	var partial: Dictionary = clock.single_day(1, 10)
	ck(partial.ok and partial.performed and not partial.completed and partial.pending_days == 1 and partial.day == 0 and partial.work == 1, "One actual native work item begins one incomplete day")
	ck(clock.snapshot().mode == "single_day" and clock.pending(), "Manual pending status")
	var pending_hash: String = s.last_state.hash
	ck(not clock.tick(0.25, 10).performed and not clock.single_day(1, 10).ok and s.last_state.hash == pending_hash, "At most one native work slice in a process frame")
	clock.pause()
	for frame in range(11, 17):
		ck(not clock.tick(0.25, frame).performed, "Pause freezes actual pending day")
	ck(clock.snapshot().mode == "paused" and clock.pending() and s.last_state.hash == pending_hash, "Pause does not cancel or mutate pending authority")
	var dir := ProjectSettings.globalize_path("user://native_time_controller_partial")
	cleanup(dir)
	var save: Dictionary = s.save_checkpoint(dir)
	ck(save.ok and save.day == 0 and save.pending_days == 1 and save.hash == pending_hash, "Actual paused pending two-generation checkpoint")
	var restored := Session.new()
	ck(restored.load_checkpoint(dir).ok and restored.last_state.hash == pending_hash and restored.world_key != s.world_key, "Exact restored pending authority, new session identity")
	var replay_clock := Clock.new()
	replay_clock.bind(restored)
	ck(replay_clock.pending() and replay_clock.snapshot().mode == "paused", "Restored pending day stays paused")
	ck(not replay_clock.tick(3600.0, 1).performed and restored.last_state.hash == pending_hash, "No auto-catchup after restore")
	ck(replay_clock.set_work_budget(1), "Lower bounded budget for deterministic continuation")
	var continuation: Dictionary = replay_clock.single_day(1, 18)
	ck(continuation.ok and int(continuation.pending_days) in [0,1] and int(continuation.day) in [0,1], "Finish day resumes pending work instead of requeueing")
	var frame := 19
	while replay_clock.pending() and frame < 300:
		var r: Dictionary = replay_clock.tick(0.16, frame)
		ck(r.ok and r.performed and r.work <= 1 and int(r.day) in [0,1], "Every resumed native slice respects one-work-item limit")
		frame += 1
	ck(restored.last_state.day == 1 and restored.last_state.pending_days == 0 and replay_clock.snapshot().mode == "paused", "Manual finish completes exactly one restored day and stops")
	ck(not replay_clock.tick(10.0, frame).performed and restored.last_state.day == 1, "Single day never starts another day")
	var original_continuation: Dictionary = clock.single_day(32, 30)
	ck(original_continuation.ok, "Original pending day resumed with different budget")
	var original_frame := 31
	while clock.pending() and original_frame < 400:
		var r: Dictionary = clock.tick(0.25, original_frame)
		ck(r.ok and r.performed and r.work <= 32, "Original bounded continuation")
		original_frame += 1
	ck(s.last_state.day == 1 and s.last_state.pending_days == 0 and s.last_state.hash == restored.last_state.hash, "Native pending save/replay deterministic across budgets")
	cleanup(dir)
	# Real slow cadence: no day until 4 seconds of capped frame credit.
	ck(clock.set_speed(0) and clock.resume(), "Explicit play at slow rate")
	original_frame += 1
	var before_slow: String = s.last_state.hash
	for _i in range(15):
		ck(not clock.tick(0.25, original_frame).performed, "Slow target never advances early")
		ck(not clock.tick(0.25, original_frame).performed, "Repeated process frame does not add duplicate credit")
		original_frame += 1
	ck(s.last_state.hash == before_slow, "No authority mutation before slow cadence")
	var slow_step: Dictionary = clock.tick(0.25, original_frame)
	ck(slow_step.ok and slow_step.performed and int(slow_step.day) in [1,2], "Slow target queues exactly one real day after four seconds")
	original_frame += 1
	while clock.pending() and original_frame < 500:
		ck(clock.tick(0.25, original_frame).ok, "Drain actual slow day")
		original_frame += 1
	clock.pause()
	ck(s.last_state.day == 2 and not clock.pending(), "Slow target completed contiguous day two")
	# Large elapsed time and fast cadence never create a multi-day queue.
	ck(clock.set_speed(3) and clock.resume(), "Explicit fast rate")
	original_frame += 1
	var fast_result: Dictionary = clock.tick(1e8, original_frame)
	ck(fast_result.ok and fast_result.performed and int(fast_result.day) in [2,3] and int(fast_result.pending_days) in [0,1], "Large real delta capped to one native day request")
	var fast_hash: String = s.last_state.hash
	ck(not clock.tick(1e8, original_frame).performed and s.last_state.hash == fast_hash, "Duplicate frame cannot schedule extra work")
	original_frame += 1
	while clock.pending():
		var r: Dictionary = clock.tick(0.0, original_frame)
		ck(r.ok and r.performed and r.work <= 32 and int(r.day) in [2,3], "Pending work progresses without wall-time debt")
		original_frame += 1
	clock.pause()
	ck(s.last_state.day == 3, "No skipped completed calendar days")
	# High-speed continuous replay, different per-call budget, compared to direct native sequential authority.
	ck(clock.set_work_budget(4) and clock.set_speed(2) and clock.resume(), "Mid speed with narrow work budget")
	var previous_day := 3
	var native_calls: int = int(clock.snapshot().calls)
	var limited_work := 0
	while int(s.last_state.day) < 12 and original_frame < 3000:
		original_frame += 1
		var r: Dictionary = clock.tick(0.25, original_frame)
		if r.performed:
			ck(r.ok and r.work <= 4 and int(r.pending_days) in [0,1], "Every automatic step bounded")
			limited_work += int(r.work)
			var current_day := int(s.last_state.day)
			ck(current_day == previous_day or current_day == previous_day + 1, "Completed native calendar contiguous")
			previous_day = current_day
		ck(clock.snapshot().calls - native_calls <= 1, "At most one native call per frame")
		native_calls = clock.snapshot().calls
	clock.pause()
	ck(s.last_state.day == 12 and s.last_state.pending_days == 0, "Automatic target reached exactly twelve completed days")
	ck(native_finish(restored, 12, 512), "Independent native replay to same completed day")
	ck(restored.last_state.hash == s.last_state.hash, "Automatic time equals direct native sequential replay, deterministic irrespective of cadence/work")
	var final_hash: String = s.last_state.hash
	ck(clock.resume(), "Explicit running state for invalid-delta tests")
	ck(not clock.tick(NAN, original_frame + 1).performed and not clock.tick(-1.0, original_frame + 2).performed and s.last_state.hash == final_hash, "Invalid wall deltas never mutate authority while running")
	clock.pause()
	var forged := FaultReceipt.new()
	var fail_clock := Clock.new()
	fail_clock.bind(forged)
	var rejected: Dictionary = fail_clock.single_day(1, 1)
	ck(not rejected.ok and fail_clock.snapshot().mode=="blocked" and fail_clock.pending(), "Test-only malformed native receipt stops scheduling without fabricating completed day")
	for n in range(2, 5):
		ck(not fail_clock.tick(10.0,n).performed and forged.calls==1, "Blocked scheduler never retries without explicit command")
	print("NATIVE_TIME_CONTROLLER checks=", checks, " failures=", failures, " completed_day=", int(s.last_state.day), " pending=", int(s.last_state.pending_days), " replay_hash=", final_hash, " narrow_budget_work=", limited_work)
	quit(1 if failures else 0)
