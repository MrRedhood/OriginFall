extends RefCounted
## Explicit, local, bounded render-frame observation for a phone-only tester.
## Real monotonic wall-time, never changes simulation speed or graphics settings.
const DURATION_USEC:=15000000
const MAX_SAMPLES:=2400
var running:=false
var _started:=0
var _previous:=0
var _samples:=PackedFloat64Array()
var _start_view:Dictionary={}
var report:Dictionary={}
var status:="No frame sample recorded."

func begin(now:int,view:Dictionary)->bool:
	if running or not bool(view.get("ready",false)):return false
	_samples.clear();report={};_started=now;_previous=now;_start_view=view.duplicate(true)
	status="Recording actual frame intervals for 15 seconds. Continue using the world normally."
	running=true;return true

func sample(now:int)->bool:
	if not running:return false
	if now>_previous:
		_samples.append(float(now-_previous)/1000.0);_previous=now
	return now-_started>=DURATION_USEC or _samples.size()>=MAX_SAMPLES

func finish(now:int,end_view:Dictionary,platform:Dictionary)->bool:
	if not running or _samples.is_empty() or now<=_started or (now-_started<DURATION_USEC and _samples.size()<MAX_SAMPLES):return false
	var elapsed:=float(now-_started)/1000000.0
	var durations:=_samples.duplicate();durations.sort()
	report={"schema":1,"kind":"local_preview_frame_observation","duration_seconds":elapsed,"frame_intervals":durations.size(),"observed_intervals_per_second":float(durations.size())/elapsed,"p50_interval_ms":_percentile(durations,.50),"p95_interval_ms":_percentile(durations,.95),"p99_interval_ms":_percentile(durations,.99),"max_interval_ms":durations[-1],"sample_cap_reached":durations.size()>=MAX_SAMPLES,"start_workload":_start_view.duplicate(true),"end_workload":end_view.duplicate(true),"environment":platform.duplicate(true),"interpretation":"Frame submission/process intervals, not GPU timing. Engine allocator bytes are not total app RSS/PSS. A single observation does not certify a phone or FPS target."}
	running=false;_samples.clear();_start_view={}
	status="Local observation complete. Copy the report to share voluntarily."
	return true

func interrupt()->void:
	if not running:return
	running=false;_samples.clear();_start_view={};report={};status="Observation interrupted by app focus/pause. Start again when ready."

static func _percentile(sorted:PackedFloat64Array,p:float)->float:
	return sorted[clampi(ceili(float(sorted.size())*p)-1,0,sorted.size()-1)]

static func platform_observation()->Dictionary:
	var result:Dictionary={"os":OS.get_name(),"display_backend":DisplayServer.get_name(),"renderer":RenderingServer.get_current_rendering_method(),"engine":str(Engine.get_version_info().get("string","")),"engine_memory_bytes":OS.get_static_memory_usage(),"engine_memory_peak_bytes":OS.get_static_memory_peak_usage()}
	if OS.has_method("get_version"):result["os_version"]=str(OS.call("get_version"))
	if OS.has_method("get_model_name"):result["device_model"]=str(OS.call("get_model_name"))
	# Never label a device physical automatically: Android emulators also
	# report OS Android. Headless observations are explicitly not display FPS.
	result["physical_device_verified"]=false
	return result

func readable()->String:
	if report.is_empty():return status
	return "%s\n%.1f observed intervals/s • %d samples • %.1f seconds\np50 %.2f ms • p95 %.2f ms • p99 %.2f ms\n%s"%[status,report.observed_intervals_per_second,report.frame_intervals,report.duration_seconds,report.p50_interval_ms,report.p95_interval_ms,report.p99_interval_ms,report.interpretation]
