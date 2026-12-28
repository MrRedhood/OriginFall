extends SceneTree
const Planet=preload("res://planet_world.gd")
const Frame=preload("res://game/scripts/originai_local_coordinate_frame.gd")
const WATER=["none","river","freshwater lake","saline lake","ocean"]
func classify(code:int)->String:
	var water:=code/16;var biome:=code%16
	if water==1:return "Rivers"
	if water==2 and biome==14:return "Lakes"
	if water!=0:return "Unmapped"
	match biome:
		1,2,3:return "Forest"
		4:return "Plains"
		6:return "Desert"
		9:return "Mountains"
		11:return "Wetlands"
		12:return "Coast"
	return "Unmapped"
func encode(s:Dictionary)->int:
	var w:=WATER.find(s.water);var b:=int(s.biome)
	if w<0 or b<0 or b>14:return -1
	return w*16+b
func sample_contract(planet:Planet,lat:float,lon:float,chunks:Array,seed:String)->Dictionary:
	var frame:=Frame.new()
	var desc:=Frame.describe(planet,"immutable-local-terrain-source-v1",seed,Vector2i.ZERO,lat,lon,128)
	if not frame.bind(planet,desc,"immutable-local-terrain-source-v1",seed):return {}
	var rows:Array=[]
	for c in chunks:
		var samples:Array[int]=[];var class_name_value:=""
		for y in 32:
			for x in 32:
				var point:=frame.project(c.x*32+x,c.y*32+y)
				if not point.ok:return {}
				var sample:=planet.sample(point.latitude_radians,point.longitude_radians,0)
				var code:=encode(sample)
				if code<0:return {}
				var cc:=classify(code)
				if class_name_value.is_empty():class_name_value=cc
				elif class_name_value!=cc:class_name_value="Unmapped"
				samples.append(code)
		rows.append({"x":c.x,"y":c.y,"samples":samples,"classification":class_name_value})
	# Rust requires lexicographic x then y; no duplicate or inferred chunks.
	rows.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return a.x<b.x if a.x!=b.x else a.y<b.y)
	return {"schema":1,"native_seed_u64":seed,"planet_seed":desc.planet_seed,"atlas_sha256":desc.atlas_sha256,"environment_sha256":desc.environment_sha256,"generator_revision":desc.generator_revision,"environment_revision":desc.environment_revision,"flora_revision":desc.flora_revision,"flora_contract":desc.flora_contract,"latitude_prad":desc.latitude_prad,"longitude_prad":desc.longitude_prad,"radius_cells":128,"sample_day":0,"chunks":rows}
func _initialize()->void:
	var planet:=Planet.new()
	if not planet.new_world(42891):push_error("real generated planet unavailable");quit(1);return
	var seed:="20261227"
	var anchor:Array=[]
	for y in range(120,380,17):
		for x in range(0,1000,37):
			var f:=planet.field(Vector2i(x,y))
			if f.ocean!=0 or f.biome!=2:continue
			var c:=planet.center(Vector2i(x,y));var p:=planet.geodesic(c[0],c[1],30000.0,30000.0)
			var s:=planet.sample(p[0],p[1],0)
			if s.water=="none" and s.biome==2:anchor=p;break
		if not anchor.is_empty():break
	if anchor.is_empty():push_error("no exact dry forest anchor");quit(1);return
	var chunks:Array=[]
	for x in range(-1,2):
		for y in range(-1,2):chunks.append(Vector2i(x,y))
	var contract:=sample_contract(planet,anchor[0],anchor[1],chunks,seed)
	if contract.is_empty():push_error("actual sample failure");quit(1);return
	var path:=OS.get_environment("ORIGINFALL_LOCAL_TERRAIN_RECEIPT")
	var f:=FileAccess.open(path,FileAccess.WRITE)
	if f==null:push_error("receipt path unavailable");quit(1);return
	f.store_string(JSON.stringify(contract));f.close()
	print("ACTUAL_SPHERICAL_SAMPLE_OK seed=",planet.world_seed," atlas=",planet.atlas_hash()," env=",planet.environment_hash()," anchor=",anchor," classes=",contract.chunks.map(func(r):return r.classification)," count=",contract.chunks.size()*1024)
	# Exact genuine ocean cannot be treated like a freshwater native lake.
	var ocean:Array=[]
	for y in range(120,380,17):
		for x in range(0,1000,37):
			if planet.field(Vector2i(x,y)).ocean>0:ocean=planet.center(Vector2i(x,y));break
		if not ocean.is_empty():break
	var wet:=sample_contract(planet,ocean[0],ocean[1],[Vector2i.ZERO],seed)
	var wf:=FileAccess.open(path+".ocean",FileAccess.WRITE);wf.store_string(JSON.stringify(wet));wf.close()
	print("ACTUAL_OCEAN_SAMPLE class=",wet.chunks[0].classification," count=",wet.chunks[0].samples.size())
	# Find an actual freshwater shoreline. Exact native-centre coverage, not
	# random wet labels: dry origin, mixed boundary, homogeneous lake interior.
	var shoreline:Dictionary={}
	for lake in planet.features.lakes.slice(0,16):
		if not lake.freshwater or lake.radius_m<9000:continue
		var lo:=0.0;var hi:float=lake.radius_m*2
		for i in 28:
			var mid:=(lo+hi)*0.5;var p:=planet.geodesic(lake.lat,lake.lon,mid,0.0)
			if planet.features.lake_edge(planet,p[0],p[1],lake)<1.0:lo=mid
			else:hi=mid
		var p:=planet.geodesic(lake.lat,lake.lon,hi+650.0,0.0)
		var base:=planet.sample(p[0],p[1],0)
		if base.water!="none" or classify(encode(base))=="Unmapped":continue
		var candidate:=sample_contract(planet,p[0],p[1],[Vector2i(-2,0),Vector2i(-1,0),Vector2i.ZERO],seed)
		if candidate.is_empty():continue
		var classes:Array=candidate.chunks.map(func(r):return r.classification)
		if classes[0]=="Lakes" and classes[1]=="Unmapped" and classes[2] not in ["Unmapped","Lakes","Rivers"]:
			shoreline=candidate;break
	if not shoreline.is_empty():
		var sf:=FileAccess.open(path+".shoreline",FileAccess.WRITE);sf.store_string(JSON.stringify(shoreline));sf.close()
		print("ACTUAL_SHORELINE_SAMPLE classes=",shoreline.chunks.map(func(r):return r.classification)," count=",shoreline.chunks.size()*1024)
	else:print("ACTUAL_SHORELINE_SAMPLE unavailable in bounded first sixteen lakes")
	quit(0)
