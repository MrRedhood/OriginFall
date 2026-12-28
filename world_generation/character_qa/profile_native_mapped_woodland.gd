extends SceneTree
## Host-only measured fixed-work planner slices. Not device FPS.
const Relief=preload("res://game/scripts/native_geographic_relief.gd")
const Generated=preload("res://game/scripts/originai_generated_geographic_binding.gd")
const Layout=preload("res://game/scripts/native_mapped_woodland_layout.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var result:=Relief.enrich(Generated.generate.bind("-72931",Generated.Cancellation.new()))
	var relief:=Relief.new()
	if not result.ok or not relief.bind(result,result.digest):quit(1);return
	var chunks:Dictionary={}
	for r in result.receipt.chunks:chunks[Vector2i(int(r.x),int(r.y))]=2 if r.classification=="Forest" else 1
	result.clear()
	for profile in ["low","balanced","high"]:
		for band in [0,1,4]:
			var begin_us:=Time.get_ticks_usec()
			var job:=Layout.begin(chunks,Vector2i.ZERO,profile,band,3,relief)
			var setup_us:=Time.get_ticks_usec()-begin_us
			var result_plan:Dictionary={}
			var points:Array[int]=[]
			while result_plan.is_empty():
				var now:=Time.get_ticks_usec()
				result_plan=Layout.pump(job,int(Layout.QUALITY[profile].work))
				points.append(Time.get_ticks_usec()-now)
			points.sort()
			print("WOODLAND_HOST_SLICE profile=",profile," band=",band," setup_us=",setup_us," samples=",points.size()," p50_us=",points[floori(float(points.size()-1)*0.50)]," p95_us=",points[floori(float(points.size()-1)*0.95)]," max_us=",points[-1]," work_peak=",result_plan.work_peak," instances=",result_plan.instances," triangles=",result_plan.triangles)
			if result_plan.work_peak>Layout.QUALITY[profile].work:quit(1);return
	quit(0)
