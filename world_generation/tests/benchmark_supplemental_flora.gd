extends SceneTree
const World=preload("res://planet_world.gd")
const SEED=1234567
func _initialize()->void:call_deferred("run")
func percentile(times:Array[float],fraction:float)->float:
	var sorted:Array[float]=times.duplicate();sorted.sort()
	return sorted[clampi(ceili(sorted.size()*fraction)-1,0,sorted.size()-1)]
func run()->void:
	var old=World.new();var added=World.new()
	if not old.new_world(SEED,World.FLORA_LEGACY) or not added.new_world(SEED,World.FLORA_SUPPLEMENTAL):quit(1);return
	var old_times:Array[float]=[];var new_times:Array[float]=[]
	var old_count:=0;var new_count:=0;var additions:=0;var max_rows:=0
	for ll in [[-0.79519478035817,-2.62951306029604],[-0.77820188370256,-2.60438036614609]]:
		var a=old.render_snapshot();var b=added.render_snapshot();a.set_anchor(ll[0],ll[1]);b.set_anchor(ll[0],ll[1])
		a.natural_instances(Vector2i.ZERO,180);b.natural_instances(Vector2i.ZERO,180)
		for iteration in range(3):
			for z in range(-2,3):
				for x in range(-2,3):
					var c:=Vector2i(x,z)
					var ar:Array[Dictionary];var br:Array[Dictionary];var t:int
					if iteration%2==0:
						t=Time.get_ticks_usec();ar=a.natural_instances(c,180);old_times.append((Time.get_ticks_usec()-t)/1000.0)
						t=Time.get_ticks_usec();br=b.natural_instances(c,180);new_times.append((Time.get_ticks_usec()-t)/1000.0)
					else:
						t=Time.get_ticks_usec();br=b.natural_instances(c,180);new_times.append((Time.get_ticks_usec()-t)/1000.0)
						t=Time.get_ticks_usec();ar=a.natural_instances(c,180);old_times.append((Time.get_ticks_usec()-t)/1000.0)
					old_count+=ar.size();new_count+=br.size();max_rows=maxi(max_rows,br.size())
					additions+=br.filter(func(row):return bool(row.get("supplemental",false))).size()
	var result={"seed":SEED,"chunk_iterations_each":old_times.size(),"old_rows":old_count,"new_rows":new_count,"supplementals":additions,"actual_max_new_rows_per_chunk":max_rows,"old_p50_ms":percentile(old_times,.5),"new_p50_ms":percentile(new_times,.5),"old_p95_ms":percentile(old_times,.95),"new_p95_ms":percentile(new_times,.95),"old_mean_ms":old_times.reduce(func(s,v):return s+v,0.0)/old_times.size(),"new_mean_ms":new_times.reduce(func(s,v):return s+v,0.0)/new_times.size(),"environment":"Linux Godot headless, same physical geography; not render FPS/Android hardware","flora_contract":World.flora_contract(1)}
	print("SUPPLEMENTAL_FLORA_BENCH ",JSON.stringify(result,"",true,true))
	quit(0 if new_count-old_count==additions else 1)
