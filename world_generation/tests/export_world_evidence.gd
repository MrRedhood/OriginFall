extends SceneTree
const World=preload("res://planet_world.gd")
func _initialize()->void:
	var w:=World.new()
	if not w.load_atlas():quit(1);return
	var f=w.features
	var file:=FileAccess.open("res://data/reference_features.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"schema":1,"seed":w.world_seed,"oceans":f.oceans,"seasons":f.seasons,"mountains":f.mountains,"rivers":f.rivers,"lakes":f.lakes,"forests":f.forests,"metal_deposits":f.deposits,"caves":f.caves,"rock_formations":f.rocks}));file.close()
	# Select actual river/temperate forest crossing. Terrain samples from the production world query.
	var selected:=-1
	for river in f.rivers:
		for i in river.path:
			if w.atlas[i*8+1]==2:
				selected=i;break
		if selected>=0:break
	if selected<0:
		push_error("No reference woodland/river intersection");quit(1);return
	var p:=w.center(Vector2i(selected%World.WIDTH,selected/World.WIDTH))
	w.set_anchor(p[0],p[1])
	var points:Array=[]
	var plants:Array=[]
	var side:=65
	for z in range(side):
		for x in range(side):
			var xx:float=(x-32)*8;var zz:float=(z-32)*8
			var s:=w.local_sample(xx,zz,180)
			points.append([xx,zz,s.height-w.anchor_height,s.biome,s.water,s.water_height-w.anchor_height])
	for cz in range(-2,2):
		for cx in range(-2,2):
			for item in w.natural_instances(Vector2i(cx,cz),180):
				var pos:Vector3=item.position
				plants.append({"asset":item.asset,"id":item.id,"position":[pos.x+cx*128,pos.z+cz*128,pos.y],"scale":item.scale,"rotation":item.rotation})
	file=FileAccess.open("res://data/woodland_preview_samples.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"lat":p[0],"lon":p[1],"side":side,"points":points,"plants":plants}));file.close()
	print("Exported named geography and actual sampled regional terrain",points.size(),"points ",plants.size(),"natural instances")
	quit()
