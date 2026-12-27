extends SceneTree
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
class MetricFixture extends "res://planet_world.gd":
	var distance_calls:=0
	func assess_site(_lat:float,_lon:float,_footprint_m:float,_day:int=0)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int=0)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:
		distance_calls+=1
		return super.distance_m(a,b,c,d)
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var w=MetricFixture.new();var catalog=Catalog.new();var p=Production.new(catalog);var c=Construction.new()
	var defs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	ck(c.configure(w,p,defs),"Actual construction owner with authoritative metric sphere")
	var ids:Array[String]=[]
	# Real accepted plans separated by roughly 100km, spread in multiple
	# spherical regions. No fabricated record or granted stock.
	for i in range(1022):
		var lat:=(-.5+float(i/32)*.03);var lon:=(-.5+float(i%32)*.03)
		var placed:Dictionary=c.place("BLD-000001",lat,lon,0)
		ck(placed.ok,"Real accepted plan "+str(i))
		if not placed.ok:quit(1);return
		ids.append(str(placed.instance.id))
	var seam:Dictionary=c.place("BLD-000001",0.0,PI-0.5/w.RADIUS_M,0)
	var pole:Dictionary=c.place("BLD-000001",PI/2-10.0/w.RADIUS_M,0.0,0)
	ck(seam.ok and pole.ok and c.instance_count()==1024,"Real dateline/polar plans at cap")
	var s:Dictionary=c.assess("BLD-000001",0.0,-PI+0.5/w.RADIUS_M,0)
	var n:Dictionary=c.assess("BLD-000001",PI/2-10.0/w.RADIUS_M,.015,0)
	ck(s.blockers.any(func(x):return str(x).contains(seam.instance.id)),"Wrapped date line overlap detected")
	ck(n.blockers.any(func(x):return str(x).contains(pole.instance.id)),"Polar overlap detected from actual sphere")
	var before:String=JSON.stringify(c.snapshot());var pbefore:String=JSON.stringify(p.snapshot())
	var prior_calls:=0;var actual_calls:=0;var prior_usec:=0;var actual_usec:=0
	# Compare actual previous all-record broad phase and current proposals
	# across both nearby and distant proposals; exact same circle formula.
	for i in range(96):
		var lat:float=-.5+float(i/32)*.03
		var lon:float=-.5+float(i%32)*.03+(0.1/w.RADIUS_M if i%2==0 else .015)
		w.distance_calls=0;var start:=Time.get_ticks_usec();var expected:=""
		for id in c._records:
			var row:Dictionary=c._records[id]
			if w.distance_m(lat,lon,row.lat,row.lon)<c._radius(c._defs["BLD-000001"])+c._radius(c._defs[row.definition_id])+1:
				expected=id;break
		prior_usec+=Time.get_ticks_usec()-start;prior_calls+=w.distance_calls
		w.distance_calls=0;start=Time.get_ticks_usec();var quote:Dictionary=c.assess("BLD-000001",lat,lon,0)
		actual_usec+=Time.get_ticks_usec()-start;actual_calls+=w.distance_calls
		var got:=""
		for blocker in quote.blockers:
			if str(blocker).begins_with("overlaps "):got=str(blocker).trim_prefix("overlaps ")
		ck(got==expected,"Exact prior-vs-indexed overlap decision "+str(i))
	ck(JSON.stringify(c.snapshot())==before and JSON.stringify(p.snapshot())==pbefore,"Read-only queries preserve authority")
	var restored=Construction.new();var p2=Production.new(catalog);ck(p2.restore(JSON.parse_string(pbefore)) and restored.configure(w,p2,defs),"Actual paired owner for restore")
	w.distance_calls=0;ck(restored.restore(JSON.parse_string(before)),"Actual indexed full save restore")
	var restore_calls:int=w.distance_calls
	ck(restored.instance_count()==1024 and JSON.stringify(restored.snapshot())==before,"Exact restore and population")
	ck(restored.assess("BLD-000001",0.0,-PI+0.5/w.RADIUS_M,0).blockers.any(func(x):return str(x).contains(seam.instance.id)),"Derived indexes rebuilt at wrap")
	ck(restored.cancel(seam.instance.id).ok and not restored.assess("BLD-000001",0.0,-PI+0.5/w.RADIUS_M,0).blockers.any(func(x):return str(x).begins_with("overlaps ")),"Cancellation removes actual index entry")
	# Forge only two real valid plan positions into same coordinates in an
	# otherwise legitimate snapshot: restore must fail without publishing it.
	var forged:Dictionary=JSON.parse_string(before)
	var k0:String=ids[0];var k1:String=ids[1]
	var first:Dictionary={};var second:Dictionary={}
	for record in forged.buildings:
		if record.id==k0:first=record
		if record.id==k1:second=record
	ck(not first.is_empty() and not second.is_empty(),"Exact recorded IDs selected for corruption test")
	second.lat=first.lat;second.lon=first.lon
	var pre:String=JSON.stringify(restored.snapshot())
	ck(not restored.restore(forged) and JSON.stringify(restored.snapshot())==pre,"Overlapping corrupted save rejected; live owner unchanged")
	# Two genuine disjoint plans can both block a proposal between them.
	# A reordered otherwise valid save must retain the legacy first-match
	# order, rather than choose an arbitrary neighbor cell or sorted label.
	var tiny_p=Production.new(catalog);var tiny=Construction.new();ck(tiny.configure(w,tiny_p,defs),"Independent insertion-order fixture")
	var r:float=tiny._radius(tiny._defs["BLD-000001"])
	var span:float=(2*r+1)*1.5/w.RADIUS_M
	var a:Dictionary=tiny.place("BLD-000001",0,0,0);var b:Dictionary=tiny.place("BLD-000001",0,span,0)
	ck(a.ok and b.ok,"Two disjoint actual plans")
	var middle:Dictionary=tiny.assess("BLD-000001",0,span/2,0)
	ck(middle.blockers.has("overlaps "+a.instance.id),"Legacy first inserted quote blocker")
	var reorder:Dictionary=tiny.snapshot();reorder.buildings.reverse()
	ck(tiny.restore(reorder),"Valid reordered save accepted")
	ck(tiny.assess("BLD-000001",0,span/2,0).blockers.has("overlaps "+b.instance.id),"Indexed query preserves restored insertion order")
	ck(actual_calls<prior_calls/20 and restore_calls<1024,"Spatial broadphase reduces exact distance calls on dispersed world")
	print("CONSTRUCTION_SPATIAL checks=",checks," failures=",failures," old_calls=",prior_calls," indexed_calls=",actual_calls," old_us=",prior_usec," indexed_us=",actual_usec," restore_calls=",restore_calls," naive_restore_pairs=",1024*1023/2)
	quit(1 if failures else 0)
