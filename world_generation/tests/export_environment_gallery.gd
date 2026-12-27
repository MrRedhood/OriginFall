extends SceneTree
const World=preload("res://planet_world.gd")
func _initialize()->void:
	var w:=World.new()
	if not w.load_atlas():quit(1);return
	var output={"seed":w.world_seed,"profiles":[],"landmasses":w.environment.landmasses,"province_counts":w.environment.counts,"atlas_sha256":w.atlas_hash(),"environment_sha256":w.environment_hash()}
	var wanted:=[8,20,16,14,42,43,44,47,54]
	for id in wanted:
		var best:=-INF
		var selected:Array[float]=[]
		var examined:=0
		# Uniformly sample eligible provinces across the whole planet.
		var candidates:=PackedInt32Array()
		for i in range(w.environment.provinces.size()):
			if w.environment.provinces[i]==id:candidates.append(i)
		var stride:=maxi(1,candidates.size()/75)
		for k in range(0,candidates.size(),stride):
			var i:=candidates[k]
			var p:=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
			for shift in [Vector2(0,0),Vector2(1550,2700),Vector2(-2100,1800),Vector2(8000,-8300)]:
				var geo:=w.geodesic(p[0],p[1],shift.x,shift.y)
				var f:=w.sample(geo[0],geo[1],180)
				if f.landform_id!=id or f.water!="none":continue
				var annual:float=f.climate.annual_temperature_c
				if id in [8,20,16,43,47,54] and annual<5:continue
				if id in [42,44] and annual<8:continue
				var low:float=f.height;var high:float=f.height
				for off in [Vector2(-150,-150),Vector2(150,150),Vector2(150,-150),Vector2(-150,150)]:
					var near:=w.geodesic(geo[0],geo[1],off.x,off.y)
					var nf:=w.sample(near[0],near[1],180)
					low=minf(low,nf.height);high=maxf(high,nf.height)
				var target:float={8:24.0,20:110.0,16:30.0,14:18.0,42:20.0,43:25.0,44:16.0,47:30.0,54:30.0}.get(id,20.0)
				var score:float=-absf((high-low)-target)
				if score>best:best=score;selected=geo
			examined+=1
			if examined>=80:break
		if selected.is_empty():push_error("no actual "+str(id)+" site");quit(1);return
		w.set_anchor(selected[0],selected[1])
		var f0:=w.sample(selected[0],selected[1],180)
		var arr=[]
		var side:=33
		for z in range(side):
			for x in range(side):
				var xx:float=(x-16)*8;var zz:float=(z-16)*8
				var f:=w.local_sample(xx,zz,180);var color:Color=f.surface_color
				arr.append([xx,zz,f.height-w.anchor_height,f.landform_id,f.water,f.water_height-w.anchor_height,color.r,color.g,color.b])
		var natural:Array=[]
		for cz in range(-1,1):
			for cx in range(-1,1):
				for a in w.natural_instances(Vector2i(cx,cz),180):
					var pos:Vector3=a.position
					natural.append({"asset":a.asset,"id":a.id,"position":[pos.x+cx*128,pos.z+cz*128,pos.y],"scale":a.scale,"rotation":a.rotation})
		output.profiles.append({"id":id,"name":f0.landform,"fictional":f0.fictional_terrain,"lat":selected[0],"lon":selected[1],"temperature":f0.temp,"selection_score":best,"side":side,"points":arr,"natural":natural})
		print("EXPORTED ",f0.landform," points=",arr.size()," flora/props=",natural.size()," selection score=",best)
	var file:=FileAccess.open("res://data/environment_gallery_samples.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(output));file.close()
	w.environment_map_image().save_png("res://data/planet_environment_atlas.png")
	print("LANDMASSES ",w.environment.landmasses.size()," area ",w.environment.landmasses)
	quit()
