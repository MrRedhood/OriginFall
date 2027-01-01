extends SceneTree
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const World=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Ledger=preload("res://game/scripts/virtual_region_state.gd")
const PATH="user://qa_coordinate_exact_boundary.json"
var checks:=0
var failures:=0
func check(ok:bool,description:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+description)
func _initialize()->void:call_deferred("run")
func normalized(value:Variant)->Variant:return JSON.parse_string(JSON.stringify(value,"",true,true))
func from_saved_geo(x:float,z:float,side:int)->Array:
	var point:Array=normalized(Coordinates.to_geo(x,z,side))
	return Coordinates.from_geo(point[0],point[1],side)
func edge_sweep()->void:
	for side in [Coordinates.SIDE_M,Coordinates.LEGACY_SIDE_M]:
		var bad_region:=0;var bad_chunk:=0;var bad_neighborhood:=0
		var sample:float=float(side)*0.57+0.1234
		for edge in range(Coordinates.REGION_M,side,Coordinates.REGION_M):
			var a:=from_saved_geo(float(edge),sample,side);var b:=from_saved_geo(sample,float(edge),side)
			if a[0]!=edge or b[1]!=edge or Coordinates.region(a[0],a[1],side).x!=edge/Coordinates.REGION_M or Coordinates.region(b[0],b[1],side).y!=edge/Coordinates.REGION_M:bad_region+=1
			for offset in [-0.00001,0.00001]:
				a=from_saved_geo(float(edge)+offset,sample,side);b=from_saved_geo(sample,float(edge)+offset,side)
				if Coordinates.region(a[0],a[1],side).x!=floori((float(edge)+offset)/Coordinates.REGION_M) or Coordinates.region(b[0],b[1],side).y!=floori((float(edge)+offset)/Coordinates.REGION_M) or a[0]==edge or b[1]==edge:bad_neighborhood+=1
		for edge in range(Coordinates.CHUNK_M,side,Coordinates.CHUNK_M):
			var a:=from_saved_geo(float(edge),sample,side);var b:=from_saved_geo(sample,float(edge),side)
			if a[0]!=edge or b[1]!=edge or Coordinates.anchor_chunk(a[0],a[1],side).x!=edge/Coordinates.CHUNK_M or Coordinates.anchor_chunk(b[0],b[1],side).y!=edge/Coordinates.CHUNK_M:bad_chunk+=1
			for offset in [-0.00001,0.00001]:
				a=from_saved_geo(float(edge)+offset,sample,side);b=from_saved_geo(sample,float(edge)+offset,side)
				if Coordinates.anchor_chunk(a[0],a[1],side).x!=floori((float(edge)+offset)/Coordinates.CHUNK_M) or Coordinates.anchor_chunk(b[0],b[1],side).y!=floori((float(edge)+offset)/Coordinates.CHUNK_M) or a[0]==edge or b[1]==edge:bad_neighborhood+=1
		check(bad_region==0,"Every exact region edge serialized both axes, side %d; failures %d"%[side,bad_region])
		check(bad_chunk==0,"Every exact chunk edge serialized both axes, side %d; failures %d"%[side,bad_chunk])
		check(bad_neighborhood==0,"Genuine ±10 micrometre neighboring positions never relabeled; side %d; failures %d"%[side,bad_neighborhood])
		var origin:=from_saved_geo(0.0,0.0,side);var upper:=from_saved_geo(float(side),float(side),side)
		check(origin==[0.0,0.0] and upper==[float(side),float(side)] and not Coordinates.inside(upper[0],upper[1],side),"Existing exclusive world bounds unchanged")
		var tuple:=Coordinates.from_meters(10000.0,20000.0,side);tuple.region_id-=1
		check(Coordinates.to_meters(tuple,side).is_empty(),"Forged integer region tuple still rejected")
func ledger_for(w,region:Vector2i)->Dictionary:
	var ledger:=Ledger.new()
	ledger.configure(w.world_seed,int(w.side_length_m)/Coordinates.REGION_M)
	if not ledger.register_region(region,30) or not ledger.claim_active(region):return {}
	return ledger.snapshot()
func run()->void:
	edge_sweep()
	var w:=World.new()
	check(w.configure_virtual(20261230,Coordinates.SIDE_M,0,9,"mild"),"Actual mild world reproduces metallurgy camp")
	var s:=Session.new();var e:=Ecology.new()
	if not s.configure(w) or not e.initialize(w,Plants.new(w.world_seed)) or not s.ensure_gathering(e):check(false,"Actual session setup");quit(1);return
	var camp:Array=w.from_global_meters(630000.0,1020000.0)
	if not s.found_camp(camp[0],camp[1]):check(false,"Actual camp placed on exact boundary");quit(1);return
	var initial_meters:Array=w.global_meters(s.camp.point[0],s.camp.point[1])
	var initial_region:=Coordinates.region(initial_meters[0],initial_meters[1])
	check(initial_region==Vector2i(63,102),"Original camp starts in authoritative 63:102")
	var after_geo:Array=normalized(s.camp.point)
	var after_meters:Array=w.global_meters(after_geo[0],after_geo[1])
	check(after_meters==[630000.0,1020000.0] and Coordinates.region(after_meters[0],after_meters[1])==initial_region,"Exact serialized camp meter coordinate remains same registered region")
	# Player camera deliberately differs from camp. It is not an authority for
	# choosing or repairing the settlement's coarse regional ownership.
	var camera:Array=w.from_global_meters(640128.0,1030128.0)
	var camera_xy:Array=w.global_meters(camera[0],camera[1])
	var view:Dictionary={"lat":camera[0],"lon":camera[1],"zoom":100.0,"virtual_position":Coordinates.from_meters(camera_xy[0],camera_xy[1]),"virtual_region_state":ledger_for(w,initial_region),"render_window_km":12}
	var data:Dictionary=s.snapshot(e);data.view=view
	data=normalized(data)
	var peer:=Session.new();check(peer.configure(w),"Real candidate reader")
	var loaded:Dictionary=peer.load_snapshot(data)
	check(not loaded.is_empty() and peer.living_population()==30,"Normalized exact-boundary camp loads and retains all residents with remote camera")
	var wrote:bool=s.save(e,PATH,view)
	check(wrote,"Ordinary checked save writer accepts exact-boundary real camp "+str(s.save_status))
	if wrote:
		var disk:Dictionary=peer.restore_file(PATH)
		check(not disk.is_empty() and peer.living_population()==30,"Ordinary saved file opens exact-boundary ownership")
		if not disk.is_empty():
			var forged:Dictionary=data.duplicate(true)
			forged.view.virtual_region_state=ledger_for(w,Vector2i(63,101))
			var before:Dictionary=normalized(peer.snapshot(disk.ecology))
			check(peer.load_snapshot(forged).is_empty() and normalized(peer.snapshot(disk.ecology))==before,"Wrong neighbor region with same population is rejected atomically")
			var reread:Array=w.global_meters(peer.camp.point[0],peer.camp.point[1])
			check(reread==[630000.0,1020000.0],"Loaded canonical camp remains exact meters")
	s.close_site_clearance();peer.close_site_clearance()
	print("COORDINATE_SAVE_BOUNDARIES_QA checks=",checks," failures=",failures," camp_before=",initial_meters," camp_after_serial=",after_meters," region=",initial_region)
	quit(int(failures>0))
