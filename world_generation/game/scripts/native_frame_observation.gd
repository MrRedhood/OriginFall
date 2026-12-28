extends RefCounted
## Bounded passive process-frame cadence sampler. It never consults or writes
## simulation authority, and is not a physical display-present measurement.
const WARMUP_US:=1_000_000
const WINDOW_US:=8_000_000
const MAX_SAMPLES:=1024
var _key:=""
var _begin:=0
var _last:=0
var _samples:Array[float]=[]
var _done:=false
func reset()->void:
	_key="";_begin=0;_last=0;_samples.clear();_done=false
func sample(key:String,ticks_us:int)->Dictionary:
	if key.is_empty() or ticks_us<0:
		reset();return {}
	if key!=_key or ticks_us<_last:
		reset();_key=key;_begin=ticks_us;_last=ticks_us;return {}
	if _done:return {}
	var prior:=_last;_last=ticks_us
	if ticks_us-_begin<WARMUP_US:return {}
	if prior-_begin>=WARMUP_US and ticks_us>prior and _samples.size()<MAX_SAMPLES:
		_samples.append(float(ticks_us-prior)/1000.0)
	var elapsed:=ticks_us-_begin-WARMUP_US
	if elapsed<WINDOW_US or _samples.is_empty():return {}
	_done=true
	var sorted:=_samples.duplicate();sorted.sort()
	var total:=0.0
	for ms in sorted:total+=ms
	return {"sample_count":sorted.size(),"window_ms":float(elapsed)/1000.0,"mean_interval_ms":total/sorted.size(),
		"process_frames_per_second":1000.0*sorted.size()/total,
		"p50_interval_ms":_percentile(sorted,0.5),"p95_interval_ms":_percentile(sorted,0.95),
		"p99_interval_ms":_percentile(sorted,0.99),"sample_cap_reached":sorted.size()==MAX_SAMPLES,
		"scope":"Observed Godot process-frame intervals; not physical screen present timing"}
static func _percentile(sorted:Array,p:float)->float:
	return float(sorted[clampi(ceili(float(sorted.size())*p)-1,0,sorted.size()-1)])
