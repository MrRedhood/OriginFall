extends RefCounted
## Explicit, local, bounded render-frame observation for a phone-only tester.
## Real monotonic wall-time, never changes simulation speed or graphics settings.
const DURATION_USEC:=15000000
const MAX_SAMPLES:=2400
const MAX_DURATION_USEC:=180000000
const MAX_EXTENDED_SAMPLES:=21600 # 180 seconds at 120 observations/s
var running:=false
var _started:=0
var _previous:=0
var _samples:=PackedFloat64Array()
var _start_view:Dictionary={}
var _duration_usec:=DURATION_USEC
var _sample_cap:=MAX_SAMPLES
var report:Dictionary={}
var status:="No frame sample recorded."

func begin(now:int,view:Dictionary,duration_usec:int=DURATION_USEC)->bool:
	if running or not bool(view.get("ready",false)) or duration_usec<DURATION_USEC or duration_usec>MAX_DURATION_USEC:return false
	_duration_usec=duration_usec
	_sample_cap=clampi(ceili(float(duration_usec)/1000000.0*120.0),MAX_SAMPLES,MAX_EXTENDED_SAMPLES)
	_samples.clear();report={};_started=now;_previous=now;_start_view=view.duplicate(true)
	status="Recording actual frame intervals for %d seconds. Continue using the world normally."%int(_duration_usec/1000000)
	running=true;return true

func sample(now:int)->bool:
	if not running:return false
	if now>_previous and _samples.size()<_sample_cap:
		_samples.append(float(now-_previous)/1000.0);_previous=now
	return now-_started>=_duration_usec or _samples.size()>=_sample_cap

func finish(now:int,end_view:Dictionary,platform:Dictionary)->bool:
	if not running or _samples.is_empty() or now<=_started or (now-_started<_duration_usec and _samples.size()<_sample_cap):return false
	var elapsed:=float(now-_started)/1000000.0
	var durations:=_samples.duplicate();durations.sort()
	report={"schema":1,"kind":"local_preview_frame_observation","duration_seconds":elapsed,"requested_duration_seconds":float(_duration_usec)/1000000.0,"frame_intervals":durations.size(),"observed_intervals_per_second":float(durations.size())/elapsed,"p50_interval_ms":_percentile(durations,.50),"p95_interval_ms":_percentile(durations,.95),"p99_interval_ms":_percentile(durations,.99),"max_interval_ms":durations[-1],"sample_cap_reached":durations.size()>=_sample_cap,"start_workload":_start_view.duplicate(true),"end_workload":end_view.duplicate(true),"environment":platform.duplicate(true),"interpretation":"Frame submission/process intervals, not GPU timing. Engine allocator bytes are not total app RSS/PSS. A single observation does not certify a phone or FPS target."}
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
