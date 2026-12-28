extends RefCounted
## Presentation scheduler only. OriginAI's last_state is the sole time authority.
## At most one native work slice per process frame, one newly queued day at a time.
## Wall time is a capped scheduling credit, never simulated elapsed time.

const SPEED_RATES := [0.25, 1.0, 4.0, 12.0] # target real seconds -> requests for complete native days
const SPEED_LABELS := ["1 day / 4 s", "1 day / s", "4 days / s", "12 days / s"]
const DEFAULT_BUDGET := 32
const MAX_BUDGET := 32
const MAX_FRAME_CREDIT_SECONDS := 0.25

var _session: RefCounted
var _automatic := false
var _manual := false
var _credit := 0.0
var _speed_index := 1
var _budget := DEFAULT_BUDGET
var _last_step_frame := -1
var _last_tick_frame := -1
var _last_error := ""
var _last_work := 0
var _call_count := 0

func bind(session: RefCounted) -> void:
	# Rebinding never changes the native clock or recreates pending work.
	_session = session
	pause()
	_last_error = ""
	_last_work = 0
	_call_count = 0

func _state() -> Dictionary:
	if _session == null:
		return {}
	return _session.last_state

func is_active() -> bool:
	return not _state().is_empty()

func pending() -> bool:
	return int(_state().get("pending_days", 0)) > 0

func is_advancing() -> bool:
	return _automatic or _manual

func is_automatic() -> bool:
	return _automatic

func speed_index() -> int:
	return _speed_index

func set_speed(index: int) -> bool:
	if index < 0 or index >= SPEED_RATES.size():
		return false
	_speed_index = index
	_credit = 0.0 # do not accumulate a catch-up queue when selecting a new speed
	return true

func set_work_budget(value: int) -> bool:
	if value < 1 or value > MAX_BUDGET:
		return false
	_budget = value
	return true

func pause() -> void:
	# Pausing halts native slices, including an unfinished day; it never cancels it.
	_automatic = false
	_manual = false
	_credit = 0.0

func _can_continue() -> bool:
	var state := _state()
	return not state.is_empty() and (not state.get("game_over", false) or int(state.get("pending_days", 0)) > 0)

func _recover_explicitly() -> bool:
	if _last_error.is_empty():
		return true
	# A failed native command might still have changed its native state. Before
	# ever retrying work, re-read authority; do not infer a completed day.
	var refreshed: Dictionary = _session.refresh_state()
	if not refreshed.get("ok", false):
		_last_error = str(refreshed.get("reason", "Native state unavailable"))
		return false
	_last_error = ""
	return _can_continue()

func resume() -> bool:
	if not _can_continue() or not _recover_explicitly():
		return false
	_manual = false
	_automatic = true
	_credit = 0.0
	return true

func snapshot() -> Dictionary:
	var state := _state()
	var mode := "inactive"
	if not state.is_empty():
		if not _last_error.is_empty():
			mode = "blocked"
		elif state.get("game_over", false) and not pending():
			mode = "ended"
		elif _automatic:
			mode = "running"
		elif _manual:
			mode = "single_day"
		else:
			mode = "paused"
	return {
		"mode": mode,
		"completed_day": int(state.get("day", 0)),
		"pending_days": int(state.get("pending_days", 0)),
		"game_over": bool(state.get("game_over", false)),
		"speed_index": _speed_index,
		"target_days_per_second": SPEED_RATES[_speed_index],
		"work_budget": _budget,
		"last_work": _last_work,
		"calls": _call_count,
		"error": _last_error
	}

func _frame_id(frame_id: int) -> int:
	return Engine.get_process_frames() if frame_id < 0 else frame_id

func _idle() -> Dictionary:
	return {"ok": true, "performed": false, "completed": false}

func _fail(reason: String) -> Dictionary:
	pause()
	_last_error = reason
	return {"ok": false, "performed": true, "completed": false, "reason": reason}

static func _whole_between(value: Variant, lo: int, hi: int) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) and float(value) == floorf(float(value)) and float(value) >= lo and float(value) <= hi

func _invoke(days: int, budget: int, frame_id: int) -> Dictionary:
	if frame_id <= _last_step_frame:
		return {"ok": false, "performed": false, "completed": false, "reason": "Native slice already serviced this frame"}
	var before: Dictionary = _state()
	if not _whole_between(before.get("day"), 0, 4294967295) or not _whole_between(before.get("pending_days"), 0, 1):
		return _fail("Invalid authoritative native clock")
	var previous_day := int(before.day)
	var previous_pending := int(before.pending_days)
	if (days == 1 and previous_pending != 0) or (days == 0 and previous_pending != 1):
		return _fail("Invalid native pending-day transition")
	_last_step_frame = frame_id
	_call_count += 1
	var result: Dictionary = _session.step(days, budget)
	if not result.get("ok", false):
		return _fail("Native step stopped: " + str(result))
	var state := _state()
	if not _whole_between(state.get("day"), 0, 4294967295) or not _whole_between(state.get("pending_days"), 0, 1) or not _whole_between(result.get("day"), 0, 4294967295) or not _whole_between(result.get("pending_days"), 0, 1) or not _whole_between(result.get("work"), 0, budget):
		return _fail("Malformed native clock/work receipt; time paused")
	var day := int(state.day)
	var pending_count := int(state.pending_days)
	var work := int(result.work)
	var completed := day == previous_day + 1 and pending_count == 0
	var continuing := day == previous_day and pending_count == 1
	if (not completed and not continuing) or int(result.get("day", -1)) != day or int(result.get("pending_days", -1)) != pending_count or work < 0 or work > budget or (continuing and work == 0):
		return _fail("Native clock/work receipt mismatch; time paused")
	_last_work = work
	if completed:
		_manual = false
		_credit = 0.0
		if state.get("game_over", false):
			pause()
	var response := result.duplicate(true)
	response["performed"] = true
	response["completed"] = completed
	return response

func single_day(budget: int = DEFAULT_BUDGET, frame_id: int = -1) -> Dictionary:
	# The existing +1 day button receives its immediate native receipt. If a
	# paused/restored day is already pending, finish exactly that day instead.
	if not _can_continue():
		return {"ok": false, "performed": false, "completed": false, "reason": "No advancing native world"}
	if _automatic or _manual:
		return {"ok": false, "performed": false, "completed": false, "reason": "Pause current advancement first"}
	if budget < 1 or budget > MAX_BUDGET:
		return {"ok": false, "performed": false, "completed": false, "reason": "Work budget must be 1–32"}
	if not _recover_explicitly():
		return {"ok": false, "performed": false, "completed": false, "reason": _last_error}
	var frame := _frame_id(frame_id)
	if frame <= _last_step_frame:
		return {"ok": false, "performed": false, "completed": false, "reason": "Native slice already serviced this frame"}
	_manual = true
	_credit = 0.0
	return _invoke(0 if pending() else 1, budget, frame)

func tick(delta: float, frame_id: int = -1) -> Dictionary:
	if not _can_continue():
		pause()
		return _idle()
	if not _last_error.is_empty() or not is_advancing() or not is_finite(delta) or delta < 0.0:
		return _idle()
	var frame := _frame_id(frame_id)
	if frame <= _last_tick_frame or frame <= _last_step_frame:
		return _idle()
	_last_tick_frame = frame
	if pending():
		# A slow native day never accrues extra queued days or wall-time debt.
		_credit = 0.0
		return _invoke(0, _budget, frame)
	if _manual:
		# No duplicate day can be queued if the already requested day completed
		# between observations (for example, a test/native diagnostic request).
		_manual = false
		return _idle()
	_credit = minf(1.0, _credit + minf(delta, MAX_FRAME_CREDIT_SECONDS) * SPEED_RATES[_speed_index])
	if _credit < 1.0 - 1e-7:
		return _idle()
	_credit = 0.0
	return _invoke(1, _budget, frame)
