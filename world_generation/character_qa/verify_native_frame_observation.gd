extends SceneTree
## Pure timestamp-input unit tests only; measurements here are synthetic,
## not performance evidence. The Android smoke separately observes real frames.
const Observation=preload("res://game/scripts/native_frame_observation.gd")
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(msg)
func _initialize()->void:
	var o:=Observation.new()
	var result:Dictionary={}
	for i in range(541):
		var r:=o.sample("hashA:1",i*16667)
		if not r.is_empty():result=r
	ck(not result.is_empty() and result.sample_count>=479 and result.sample_count<=481,"Warmup and exact bounded eight-second sample")
	ck(absf(result.process_frames_per_second-59.9988)<0.01 and absf(result.p95_interval_ms-16.667)<0.01,"Quantile and average are calculated from actual supplied intervals")
	ck(o.sample("hashA:1",10_000_000).is_empty(),"Completed sample emitted once per stable key")
	ck(o.sample("hashB:1",11_000_000).is_empty(),"Changed state resets")
	ck(o.sample("",11_100_000).is_empty(),"Invalid/absent observation resets")
	ck(o.sample("hashC:1",200).is_empty(),"New key restarts")
	ck(o.sample("hashC:1",100).is_empty(),"Backward timestamp resets")
	var fast:=Observation.new();var report:Dictionary={}
	for i in range(9001):
		var r:=fast.sample("cap",i*1000)
		if not r.is_empty():report=r
	ck(report.sample_cap_reached and report.sample_count==1024,"Bounded memory even on very high cadence")
	ck(Observation._percentile([1.0,2.0,3.0,4.0,5.0],0.95)==5.0,"Nearest-rank p95")
	print("NATIVE_FRAME_OBSERVATION_UNIT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
