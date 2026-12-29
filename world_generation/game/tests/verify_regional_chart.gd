extends SceneTree
const Chart=preload("res://game/scripts/native_regional_map.gd")
class Source:
	extends RefCounted
	var world_key:="same-world"
	var last_state:={"day":7,"pending_days":0}
	var calls:Array[Vector2i]=[]
	func chunk(x:int,y:int)->Dictionary:
		calls.append(Vector2i(x,y))
		return {"ok":true,"world_key":world_key,"day":7,"x":x,"y":y,"terrain":1}

var failures:=0
var checks:=0
func check(good:bool,label:String)->void:
	checks+=1
	if not good:
		failures+=1
		printerr("FAIL ",label)

func _initialize()->void:call_deferred("run")
func run()->void:
	var parent:=Control.new()
	root.add_child(parent)
	parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var chart:=Chart.new()
	chart.configure(parent)
	var source:=Source.new()
	for radius in [1,2,1]:
		var mask:Dictionary={}
		for y in range(-radius,radius+1):
			for x in range(-radius,radius+1):mask[Vector2i(x,y)]=true
		source.calls.clear()
		chart.set_source_limit(mask)
		check(chart.open_map(source.world_key,Vector2i(80,80),{}),"Open mapped area")
		await process_frame
		check(chart.centre==Vector2i(radius,radius),"Centre reaches last approved chunk")
		for i in mask.size():check(chart.service(source)==1,"Single chunk service")
		check(source.calls.size()==mask.size() and chart.checked.size()==mask.size(),"Exact approved count")
		for c in source.calls:check(mask.has(c),"No queries outside mask")
		check(("9.6 × 9.6 km mapped • 9/9" if radius==1 else "16.0 × 16.0 km mapped • 25/25") in chart._status.text,"Approved scale and denominator")
		check(not chart.tap_tile(Vector2i(radius+1,radius)),"Border cannot focus")
		var residents:={"1":{"native_cell":Vector2i(2,1)},"2":{"native_cell":Vector2i(2,1)}}
		var sites:={"1":{"native_cell":Vector2i(2,1)}}
		chart.markers(residents,sites,7)
		var batch:Array=chart._markers
		check(batch.size()==2,"Co-located citizens grouped separately from site")
		for i in 100:
			chart.markers(residents,sites,7)
			chart.service(source)
		check(is_same(batch,chart._markers) and source.calls.size()==mask.size(),"Idle frames reuse markers without additional queries")
		residents["1"].native_cell=Vector2i(3,1)
		chart.markers(residents,sites,7)
		check(chart._markers.size()==3,"In-place movement on same day")
		source.last_state.pending_days=1
		chart.service(source)
		check("paused" in chart._status.text,"Waiting status")
		source.last_state.pending_days=0
		chart.service(source)
		check("paused" not in chart._status.text,"Clear waiting status on settled map")
		chart.close_map()
	chart.set_source_limit({})
	chart.open_map("planar",Vector2i.ZERO,{})
	check(chart.checked.is_empty() and chart._markers.is_empty() and chart.pan_chunks(Vector2i(6,0)),"Planar world independent")
	parent.queue_free()
	print("REGIONAL_CHART_QA checks=",checks," failures=",failures)
	quit(int(failures>0))
