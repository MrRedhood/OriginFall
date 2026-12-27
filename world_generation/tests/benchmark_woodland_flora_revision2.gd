extends SceneTree
const World=preload("res://planet_world.gd")
const SEED=1234567
const ANCHORS=[[45429334,21792889],[44190214,21330888],[43242795,19989449],[34937845,121102983]]
func _initialize()->void:call_deferred("run")
func percentile(samples:Array[float],fraction:float)->float:
	var sorted:Array[float]=samples.duplicate();sorted.sort()
	return sorted[clampi(ceili(sorted.size()*fraction)-1,0,sorted.size()-1)]
func point(w,row:int,col:int)->Array[float]:
	var step:float=16.0/w.RADIUS_M;var center:float=-PI/2+(row+.5)*step;var columns:=maxi(1,roundi(TAU*w.RADIUS_M*cos(center)/16.0))
	return [-PI/2+(row+.15+.7*w.plant_noise(row,col,0,31))*step,(col+.15+.7*w.plant_noise(row,col,0,32))*TAU/columns-PI]
func run()->void:
	var a=World.new();var b=World.new()
	if not a.new_world(SEED,1) or not b.new_world(SEED,2):quit(1);return
	var times_a:Array[float]=[];var times_b:Array[float]=[];var rows_a:=0;var rows_b:=0;var max_a:=0;var max_b:=0;var new_woods:=0
	for coord in ANCHORS:
		var ll:=point(a,coord[0],coord[1]);var va=a.render_snapshot();var vb=b.render_snapshot();va.set_anchor(ll[0],ll[1]);vb.set_anchor(ll[0],ll[1])
		va.natural_instances(Vector2i.ZERO,180);vb.natural_instances(Vector2i.ZERO,180)
		for iteration in range(3):
			for z in range(-1,2):
				for x in range(-1,2):
					var ca:=Vector2i(x,z);var ar:Array[Dictionary];var br:Array[Dictionary];var t:int
					if iteration%2==0:
						t=Time.get_ticks_usec();ar=va.natural_instances(ca,180);times_a.append((Time.get_ticks_usec()-t)/1000.0)
						t=Time.get_ticks_usec();br=vb.natural_instances(ca,180);times_b.append((Time.get_ticks_usec()-t)/1000.0)
					else:
						t=Time.get_ticks_usec();br=vb.natural_instances(ca,180);times_b.append((Time.get_ticks_usec()-t)/1000.0)
						t=Time.get_ticks_usec();ar=va.natural_instances(ca,180);times_a.append((Time.get_ticks_usec()-t)/1000.0)
					rows_a+=ar.size();rows_b+=br.size();max_a=maxi(max_a,ar.size());max_b=maxi(max_b,br.size())
					new_woods+=br.filter(func(row):return row.asset in ["PLT-000150","PLT-000151","PLT-000154","PLT-000158"]).size()
	var result={"seed":SEED,"iterations_each":times_a.size(),"rev1_count":rows_a,"rev2_count":rows_b,"rev1_max_chunk":max_a,"rev2_max_chunk":max_b,"new_wood_rows":new_woods,"rev1_p50_ms":percentile(times_a,.5),"rev1_p95_ms":percentile(times_a,.95),"rev2_p50_ms":percentile(times_b,.5),"rev2_p95_ms":percentile(times_b,.95),"environment":"Linux Godot headless generation, concurrent host workload; not actual Android FPS","rev1_contract":World.flora_contract(1),"rev2_contract":World.flora_contract(2)}
	print("WOODLAND_REV2_BENCH ",JSON.stringify(result,"",true,true))
	quit(0 if new_woods>0 else 1)
