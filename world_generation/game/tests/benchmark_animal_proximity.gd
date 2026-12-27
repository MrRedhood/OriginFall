extends SceneTree
const W=preload("res://planet_world.gd")
const E=preload("res://game/scripts/animal_ecology.gd")
func previous_keys(e:E,lat:float,lon:float)->Array:
	var keys:Dictionary={}
	for z in range(-1,2):
		for x in range(-1,2):
			var p:Array=e.world.geodesic(lat,lon,x*E.TILE_M,z*E.TILE_M)
			keys[e._tile_key(p[0],p[1])]=true
	return keys.keys()
func _initialize()->void:
	var w:=W.new()
	var e:=E.new()
	e.world=w # only pure coordinate/tile functions below; no simulated state
	var r:=RandomNumberGenerator.new();r.seed=20261228
	var inputs:Array=[]
	for i in range(10000):
		var lat:=r.randf_range(-PI/2,PI/2)
		if i%10==0:lat=(PI/2-r.randf_range(0.0,20000.0)/W.RADIUS_M)*(1.0 if i%2==0 else -1.0)
		inputs.append([lat,r.randf_range(-PI,PI)])
	for radius in [55.0,180.0,450.0,650.0]:
		var old_times:Array=[];var new_times:Array=[]
		var old_count:=0;var new_count:=0;var max_count:=0
		for repeat in range(3):
			var start:=Time.get_ticks_usec()
			old_count=0
			for item in inputs:old_count+=previous_keys(e,item[0],item[1]).size()
			old_times.append(float(Time.get_ticks_usec()-start)/inputs.size())
			start=Time.get_ticks_usec()
			new_count=0;max_count=0
			for item in inputs:
				var result:=e._nearby_tile_keys(item[0],item[1],radius)
				new_count+=result.size();max_count=maxi(max_count,result.size())
			new_times.append(float(Time.get_ticks_usec()-start)/inputs.size())
		old_times.sort();new_times.sort()
		print("TILE COVER radius=",radius," samples=",inputs.size()," repeats=3 previous_median_us=",old_times[1]," new_median_us=",new_times[1]," old_mean_keys=",float(old_count)/inputs.size()," new_mean_keys=",float(new_count)/inputs.size()," new_max_keys=",max_count)
	quit()
