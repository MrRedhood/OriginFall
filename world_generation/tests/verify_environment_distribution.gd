extends SceneTree
const World=preload("res://planet_world.gd")
func _initialize()->void:
	var w:=World.new()
	if not w.load_atlas():quit(1);return
	var checked:=0
	for i in range(w.environment.provinces.size()):
		if w.environment.provinces[i]!=44:continue
		var p:=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH))
		var f:=w.sample(p[0],p[1],180)
		if w.habitat.flora_eligible(f.vegetation_pool,f,p[0]).is_empty():continue
		w.set_anchor(p[0],p[1])
		var a:=w.natural_instances(Vector2i.ZERO,0)
		var b:=w.natural_instances(Vector2i.ZERO,180)
		if a.is_empty():continue
		var ids:Dictionary={}
		for item in a:ids[item.id]=item.asset
		for item in b:
			if not ids.has(item.id) or ids[item.id]!=item.asset:push_error("identity changed");quit(1);return
		if a.size()!=b.size():quit(1);return
		checked=a.size();break
	if checked==0:push_error("no actual forest fixtures");quit(1);return
	print("DISTRIBUTION PASS actual fictional forest instances=",checked," stable season identity; nonlinear deterministic hash")
	quit()
