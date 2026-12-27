extends SceneTree
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
class FixtureWorld:
	extends RefCounted
	var world_seed:=763
	var radius:=892062058.076
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:
		return sqrt(pow(a-c,2)+pow(b-d,2))*radius
var checks:=0
var failed:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failed+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func timing(owner,scalar:bool,loops:int,expected:int)->int:
	var checksum:=0
	var started:=Time.get_ticks_usec()
	for i in loops:
		checksum+=owner.instance_count() if scalar else owner.list_instances().size()
	var elapsed:=Time.get_ticks_usec()-started
	ck(checksum==expected*loops,"identical scalar/record-array workload count")
	return elapsed
func run()->void:
	var w:=FixtureWorld.new()
	var cat=Catalog.new();ck(cat.valid,"actual validated production catalog")
	var prod=Production.new(cat)
	var c=Construction.new()
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	ck(c.configure(w,prod,data),"actual definitions accepted")
	ck(c.instance_count()==0 and c.instance_count(true)==0,"empty owner")
	var ids:Array[String]=[]
	for i in Construction.MAX_INSTANCES:
		var result:Dictionary=c.place("BLD-000001",float(i/32)*25.0/w.radius,float(i%32)*25.0/w.radius,0)
		ck(result.ok,"issued actual bounded blueprint %d"%i)
		if not result.ok:quit(1);return
		ids.append(result.instance.id)
	ck(c.instance_count()==1024 and c.instance_count(true)==1024,"actual max configured owner count")
	ck(not c.place("BLD-000001",0,.1,0).ok,"no cap bypass")
	for i in range(0,ids.size(),4):ck(c.cancel(ids[i]).ok,"valid cancellation")
	var expected:=768
	ck(c.instance_count()==expected and c.instance_count(true)==1024,"cancelled count semantics")
	ck(c.instance_count()==c.list_instances().size() and c.instance_count(true)==c.list_instances(true).size(),"legacy exact equality")
	ck(not c.cancel(ids[0]).ok and c.instance_count()==expected,"idempotent refused cancellation")
	var snap:=JSON.stringify(c.snapshot());var prod_snap:=JSON.stringify(prod.snapshot())
	var copy_prod=Production.new(cat);ck(copy_prod.restore(JSON.parse_string(prod_snap)),"paired stock snapshot restores")
	var restored=Construction.new();ck(restored.configure(w,copy_prod,data),"fresh restore owner")
	ck(restored.restore(JSON.parse_string(snap)),"construction snapshot accepted")
	ck(restored.instance_count()==expected and restored.instance_count(true)==1024,"restored scalar count matches")
	# Deliberate stress fixture uses 1024 real command-accepted planned records
	# and 256 cancellations; no fabricated active state, stock or world growth.
	# 120 consecutive display reads per sample (2s at 60fps) across 7 paired samples.
	var legacy:Array[int]=[];var scalar:Array[int]=[]
	for i in 7:
		if i%2==0:legacy.append(timing(c,false,120,expected));scalar.append(timing(c,true,120,expected))
		else:scalar.append(timing(c,true,120,expected));legacy.append(timing(c,false,120,expected))
	legacy.sort();scalar.sort()
	ck(JSON.stringify(c.snapshot())==snap and JSON.stringify(prod.snapshot())==prod_snap,"both read paths preserve exact construction and stock snapshots")
	ck(c.configure(w,prod,data) and c.instance_count()==0 and c.instance_count(true)==0,"reconfigure clears count")
	var result={"schema":1,"ok":failed==0,"checks":checks,"failed":failed,"fixture_records":1024,"active_records":expected,"display_reads_per_sample":120,"legacy_microseconds_median":legacy[3],"scalar_microseconds_median":scalar[3],"legacy_samples":legacy,"scalar_samples":scalar,"speedup":float(legacy[3])/maxi(scalar[3],1),"scope":"Linux headless synthetic maximum planned-record owner; actual commands and stock snapshots, not physical Android FPS"}
	print("INSTANCE_COUNT ",JSON.stringify(result));quit(1 if failed else 0)
