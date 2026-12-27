extends SceneTree
const World=preload("res://planet_world.gd")
var errors:=0
func ck(v:bool,msg:String)->void:
	if not v:push_error(msg);errors+=1
func _initialize()->void:
	var t:=Time.get_ticks_msec()
	var w:=World.new()
	ck(w.load_atlas(),"default atlas and named feature generation")
	if w.atlas.is_empty():quit(1);return
	var count:=[0,0,0,0]
	for i in range(0,w.atlas.size(),8):count[w.atlas[i]]+=1
	ck(count==[375000,25000,35000,65000],"exact areas")
	ck(w.features.mountains.size()==325,"mountain count")
	ck(w.features.lakes.size()==884,"lake count")
	ck(w.features.rivers.size()==653,"river count")
	ck(w.features.forests.size()==5683,"forest count")
	ck(w.features.deposits.size()==7894 and w.features.caves.size()==3452 and w.features.rocks.size()==5942,"geology counts")
	ck(w.features.forests[0].area_km2==10000000000,"largest forest area")
	var peak:Dictionary=w.features.mountains[0]
	var p:=w.sample(peak.lat,peak.lon)
	ck(absf(p.height-230000)<0.01,"summit exact 230km")
	ck(absf(w.distance_m(0,0,0,1)-World.RADIUS_M)<0.001,"true meter distance")
	w.set_anchor(0.25,0.9)
	var a:=w.build_chunk(Vector2i.ZERO);var b:=w.build_chunk(Vector2i(1,0))
	ck(a.get_surface_count()==1 and b.get_surface_count()==1,"terrain chunks")
	var names:Dictionary={}
	for rows in [w.features.oceans,w.features.mountains,w.features.rivers,w.features.lakes,w.features.forests,w.features.deposits,w.features.caves,w.features.rocks]:
		for row in rows:
			ck(not names.has(row.name),"duplicate geographic name");names[row.name]=true
	ck(names.size()==24836,"all geographic names")
	var fresh:=0
	for lake in w.features.lakes:
		if lake.freshwater:fresh+=1
		var p_l:=w.sample(lake.lat,lake.lon)
		ck(p_l.water in ["freshwater lake","saline lake"],"lake center is water")
	ck(fresh==342,"freshwater count")
	for r in w.features.rivers:
		ck(w.atlas[r.mouth_cell*8]>0 and r.path.size()>=4,"river flows to ocean")
	var habitat=w.habitat
	var desert:={"water":"none","ocean":0,"temp":31,"height":200.0,"moisture":0.1,"biome":6}
	var desert_ids:Array=habitat.eligible(desert,{"flags":0})
	ck(21 in desert_ids and not 9 in desert_ids and not 81 in desert_ids,"desert rules")
	var marine:={"water":"ocean","ocean":1,"temp":16,"height":-2.0,"moisture":0.5,"biome":0}
	var marine_ids:Array=habitat.eligible(marine,{"flags":0})
	ck(81 in marine_ids and not 21 in marine_ids and not 95 in marine_ids,"marine salinity rules")
	var fresh_sample:={"water":"freshwater lake","ocean":0,"temp":15,"height":150.0,"moisture":0.7,"biome":14}
	var fresh_ids:Array=habitat.eligible(fresh_sample,{"flags":2})
	ck(95 in fresh_ids and not 81 in fresh_ids,"fresh water rules")
	var saved:=digest(w.atlas)
	print("DEFAULT atlas=",saved," feature counts ",w.features.mountains.size(),"/",w.features.rivers.size(),"/",w.features.lakes.size(),"/",w.features.forests.size()," ms=",Time.get_ticks_msec()-t)
	var t2:=Time.get_ticks_msec()
	ck(w.new_world(1234567),"fresh seed full generation")
	var h:=digest(w.atlas)
	ck(h!=saved,"different geographic atlas")
	var count2:=[0,0,0,0]
	for i in range(0,w.atlas.size(),8):count2[w.atlas[i]]+=1
	ck(count2==count,"new seed exact ocean areas")
	ck(w.features.mountains.size()==325 and w.features.lakes.size()==884 and w.features.rivers.size()==653 and w.features.forests.size()==5683 and w.features.deposits.size()==7894 and w.features.caves.size()==3452 and w.features.rocks.size()==5942,"new seed feature counts")
	print("NEW atlas=",h," ms=",Time.get_ticks_msec()-t2)
	var t3:=Time.get_ticks_msec()
	ck(w.new_world(1234567) and digest(w.atlas)==h,"same seed reproducibility")
	print("REPLAY ms=",Time.get_ticks_msec()-t3)
	var t4:=Time.get_ticks_msec()
	ck(w.new_world(987654321),"second fresh world seed")
	ck(digest(w.atlas)!=h,"second seed different output")
	print("SECOND atlas=",digest(w.atlas)," ms=",Time.get_ticks_msec()-t4)
	print("FAILURES=",errors)
	quit(1 if errors else 0)
func digest(bytes:PackedByteArray)->String:
	var ctx:=HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256);ctx.update(bytes)
	return ctx.finish().hex_encode()
