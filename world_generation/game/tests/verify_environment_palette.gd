extends SceneTree
const World=preload("res://planet_world.gd")
const EnvironmentScript=preload("res://planet_environment.gd")
var failures:=0
var checks:=0
func expect(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)

func reference_image(env)->Image:
	# Exact pre-optimization algorithm, test only.
	var pixels:=PackedByteArray();pixels.resize(EnvironmentScript.WIDTH*EnvironmentScript.HEIGHT*3)
	for y in range(EnvironmentScript.HEIGHT):
		for x in range(EnvironmentScript.WIDTH):
			var id:int=env.provinces[y*EnvironmentScript.WIDTH+x]
			var color:=Color(env.profiles.get(id,env.profiles[1]).color)
			var i:=((EnvironmentScript.HEIGHT-1-y)*EnvironmentScript.WIDTH+x)*3
			pixels[i]=roundi(color.r*255);pixels[i+1]=roundi(color.g*255);pixels[i+2]=roundi(color.b*255)
	return Image.create_from_data(EnvironmentScript.WIDTH,EnvironmentScript.HEIGHT,false,Image.FORMAT_RGB8,pixels)

func sha(bytes:PackedByteArray)->String:
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(bytes);return h.finish().hex_encode()

func _initialize()->void:
	call_deferred("_test")

func _test()->void:
	var world=World.new()
	expect(world.load_atlas(),"actual reference atlas loaded")
	if failures>0:quit(1);return
	var env=world.environment
	var before=world.environment_hash()
	var old_times:Array[int]=[]
	var new_times:Array[int]=[]
	var digest:=""
	for i in range(5):
		var start:int=Time.get_ticks_usec()
		var original:=reference_image(env)
		old_times.append(Time.get_ticks_usec()-start)
		start=Time.get_ticks_usec()
		var optimized:Image=env.image()
		new_times.append(Time.get_ticks_usec()-start)
		expect(original.get_data()==optimized.get_data(),"exact per-pixel image equality")
		expect(optimized.get_size()==Vector2i(1000,500) and optimized.get_format()==Image.FORMAT_RGB8,"exact image metadata")
		digest=sha(optimized.get_data())
	expect(world.environment_hash()==before,"no authoritative environment mutation")
	var fallback=EnvironmentScript.new()
	fallback.profiles=env.profiles.duplicate(true)
	fallback.provinces=env.provinces.duplicate()
	fallback.provinces[0]=255
	fallback.provinces[fallback.provinces.size()-1]=254
	expect(reference_image(fallback).get_data()==fallback.image().get_data(),"unknown province fallback and orientation exact")
	old_times.sort();new_times.sort()
	print("ENVIRONMENT_PALETTE_TESTS ",checks-failures,"/",checks," old_median_us=",old_times[2]," new_median_us=",new_times[2]," bytes_sha256=",digest," samples=",old_times," optimized=",new_times)
	quit(1 if failures else 0)
