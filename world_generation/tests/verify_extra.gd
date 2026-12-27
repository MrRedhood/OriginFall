extends SceneTree
const World=preload("res://planet_world.gd")
var errors:=0
func ck(b:bool,message:String)->void:
	if not b:errors+=1;push_error(message)
func _initialize()->void:
	var w:=World.new()
	ck(w.load_atlas(),"reference world")
	var counts:=PackedInt32Array();counts.resize(5684)
	for f in w.features.forest_ids:counts[f]+=1
	ck(counts[1]==500,"biggest forest")
	for i in range(1,5684):ck(counts[i]>0 and counts[i]<=500,"forest region occupied, cap")
	var code=World.new()
	ck(w.save_geography("user://reference_geography.json",true)==OK and code.load_geography("user://reference_geography.json"),"reference seed persistence")
	ck(code.atlas_hash()==w.atlas_hash(),"reference hash")
	var source:Dictionary=w.features.caves[0]
	w.set_anchor(source.lat,source.lon)
	var near:=w.natural_instances(Vector2i.ZERO)
	var matches:=0
	for item in near:
		if item.id==source.id:matches+=1
	ck(matches==1,"local cave entrance uses unique feature identity")
	var seed:=987654321
	ck(w.new_world(seed),"merged-ocean candidate")
	var touching:=0
	var counts2:=[0,0,0,0]
	for y in range(World.HEIGHT):
		for x in range(World.WIDTH):
			var i:=(y*World.WIDTH+x)*8;var a:int=w.atlas[i];counts2[a]+=1
			if a==0:continue
			var east:int=w.atlas[(y*World.WIDTH+posmod(x+1,World.WIDTH))*8]
			if east>0 and east!=a:touching+=1
			if y<World.HEIGHT-1:
				var north:int=w.atlas[i+World.WIDTH*8]
				if north>0 and north!=a:touching+=1
	ck(counts2==[375000,25000,35000,65000],"merged basins preserve exact labels and areas")
	ck(touching>0,"merged ocean labels share physical boundary")
	print("MERGED basin boundary contacts=",touching)
	ck(w.save_geography("user://generated_geography.json")==OK and code.load_geography("user://generated_geography.json"),"generated seed persistence")
	ck(code.atlas_hash()==w.atlas_hash(),"generated atlas hash reproduced")
	print("EXTRA FAILURES=",errors)
	quit(1 if errors else 0)
