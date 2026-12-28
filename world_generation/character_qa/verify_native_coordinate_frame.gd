extends SceneTree
const Planet=preload("res://planet_world.gd")
const Frame=preload("res://game/scripts/originai_local_coordinate_frame.gd")
const Adapter=preload("res://game/scripts/originai_citizen_page_adapter.gd")
var checks:=0
var failures:=0
var max_error:=0.0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		push_error(why)
func _initialize()->void:
	var start:=Time.get_ticks_msec()
	var planet:=Planet.new()
	ck(Frame.describe(planet,"native","1",Vector2i.ZERO,0.0,0.0).is_empty(),"uninitialized geography rejected")
	ck(planet.new_world(42891),"real procedural geography")
	if planet.atlas.is_empty():
		quit(1);return
	print("ATLAS ",planet.atlas_hash()," ENV ",planet.environment_hash()," seed ",planet.world_seed," ms ",Time.get_ticks_msec()-start)
	var rng:=RandomNumberGenerator.new()
	rng.seed=58122
	var f:=Frame.new()
	var locations:Array=[[0.0,0.0],[0.6,PI-0.00002],[-0.8,-PI+0.00002],[deg_to_rad(89.9999),0.8],[deg_to_rad(-89.9999),-0.8],[1.3,2.0],[-1.3,-2.0]]
	for location in locations:
		var origin:=Vector2i(-321000,412000)
		var desc:=Frame.describe(planet,"native-alpha","18446744073709551615",origin,location[0],location[1])
		ck(not desc.is_empty(),"frame descriptor")
		if desc.is_empty():continue
		ck(f.bind(planet,desc,"native-alpha","18446744073709551615"),"binding against real geography")
		if not f.is_bound():continue
		var fingerprint:=f.fingerprint()
		var copy:=Frame.new()
		ck(copy.bind(planet,JSON.parse_string(JSON.stringify(desc)),"native-alpha","18446744073709551615"),"serialized binding")
		ck(copy.fingerprint()==fingerprint,"same descriptor fingerprint after JSON")
		var anchor:=f.project(origin.x,origin.y)
		ck(anchor.ok,"anchor valid")
		var positions:Array[Vector2i]=[Vector2i.ZERO,Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0),Vector2i(0,-1),Vector2i(1280,0),Vector2i(-1280,0),Vector2i(0,1280),Vector2i(0,-1280)]
		for n in range(150):
			var a:=rng.randf_range(-PI,PI)
			var radius:=rng.randf_range(0.0,1279.0)
			positions.append(Vector2i(roundi(radius*cos(a)),roundi(radius*sin(a))))
		for offset in positions:
			var input:=origin+offset
			var p:=f.project(input.x,input.y)
			ck(p.ok,"valid radial projection")
			if not p.ok:continue
			var real:=planet.geodesic(anchor.latitude_radians,anchor.longitude_radians,float(offset.x)*100.0,-float(offset.y)*100.0)
			ck(absf(p.latitude_radians-real[0])<=1e-14 and absf(p.longitude_radians-real[1])<=1e-14,"exact Planet.geodesic result")
			var expected:=sqrt(float(offset.x)*offset.x+float(offset.y)*offset.y)*100.0
			var actual:=planet.distance_m(anchor.latitude_radians,anchor.longitude_radians,p.latitude_radians,p.longitude_radians)
			max_error=maxf(max_error,absf(expected-actual))
			ck(absf(expected-actual)<0.1,"anchor distance in real metres")
			var back:=f.cell_at_center(p.latitude_radians,p.longitude_radians)
			ck(back.ok and back.native_cell==input,"exact original native integer cell recovered")
		ck(not f.project(origin.x+1281,origin.y).ok,"frame radius not global")
		ck(not f.project(origin.x+1280,origin.y+1280).ok,"diagonal radial overflow")
		ck(not f.project(-20000001,0).ok,"native negative bound")
		ck(not f.project(20000000,0).ok,"native positive bound")
		ck(not f.project(origin.x+0.5,origin.y).ok,"fractional cell rejected")
		var off:=planet.geodesic(anchor.latitude_radians,anchor.longitude_radians,13.0,0.0)
		ck(not f.cell_at_center(off[0],off[1]).ok,"off-center inverse rejected")
		var mutated:=f.descriptor();mutated.origin_x=1
		ck(f.descriptor().origin_x==origin.x,"copy, not mutable binding")
		var old:=f.project(origin.x+10,origin.y+10)
		planet.anchor_lat+=0.01;planet.anchor_lon+=0.02
		ck(old==f.project(origin.x+10,origin.y+10),"camera rebase doesn't shift native frame")
	ck(Frame.describe(planet,"native","18446744073709551616",Vector2i.ZERO,0,0).is_empty(),"overflow seed rejected")
	ck(Frame.describe(planet,"native","01",Vector2i.ZERO,0,0).is_empty(),"noncanonical seed rejected")
	ck(Frame.describe(planet,"native","1",Vector2i.ZERO,PI/2,0).is_empty(),"ambiguous polar anchor rejected")
	ck(Frame.describe(planet,"native","1",Vector2i.ZERO,0.0,PI).is_empty(),"noncanonical longitude rejected")
	var d:=Frame.describe(planet,"native","1",Vector2i(19999999,-20000000),0.0,0.0,10)
	ck(f.bind(planet,d,"native","1"),"edge frame valid")
	ck(f.project(19999999,-20000000).ok,"exact native edge")
	ck(not f.project(20000000,-20000000).ok,"no native wrap")
	for field in ["atlas_sha256","environment_sha256","planet_seed","flora_contract","flora_revision","generator_revision","environment_revision","schema","native_seed_u64","origin_x","radius_cells"]:
		var bad:=d.duplicate(true)
		bad[field]="forged"
		ck(not f.bind(planet,bad,"native","1") and not f.is_bound(),"forged binding rejected "+field)
	ck(not f.bind(planet,d,"other-world","1"),"wrong native identity")
	ck(not f.bind(planet,d,"native","2"),"wrong native seed")
	ck(f.bind(planet,d,"native","1"),"valid restored after rejected bind")
	var mutated_seed:=planet.world_seed
	planet.world_seed+=1
	ck(not f.bind(planet,d,"native","1"),"same atlas wrong world seed rejected")
	planet.world_seed=mutated_seed
	var fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://verification/citizens/native_view_fixture.json"))
	for scene in fixture.scenes:
		var decoded:=Adapter.decode(scene)
		ck(decoded.ok,"actual existing native view fixture decoded")
		var binding:=Frame.describe(planet,decoded.world_key,"123456",Vector2i.ZERO,0.1,0.2,1280)
		ck(f.bind(planet,binding,decoded.world_key,"123456"),"fixture-bound local frame")
		var page:=f.project_page(decoded)
		ck(page.ok and page.rows.size()==decoded.rows.size() and page.unsupported.size()==decoded.unsupported.size(),"native citizen fixture view projected, identity/count intact")
		if not page.ok:continue
		for i in page.rows.size():
			var entry:Dictionary=page.rows[i]
			ck(entry.entity_id==decoded.rows[i].entity_id and entry.display_name==decoded.rows[i].display_name,"exact native identity and name retained")
			var back:=f.cell_at_center(entry.geo_latitude_radians,entry.geo_longitude_radians)
			ck(back.ok and back.native_cell==decoded.rows[i].native_cell,"native fixture centre recovered")
		var outside:=decoded.duplicate(true)
		outside.rows[0].native_cell=Vector2i(1500,0)
		var partial:=f.project_page(outside)
		ck(partial.ok and partial.rows.size()==decoded.rows.size()-1 and partial.unsupported.size()==decoded.unsupported.size()+1,"outside frame identity explicitly unbound")
		var duplicate:=decoded.duplicate(true)
		duplicate.rows.append(decoded.rows[0])
		ck(not f.project_page(duplicate).ok,"duplicate rows rejected atomically")
		var wrong:=decoded.duplicate(true)
		wrong.world_key="wrong"
		ck(not f.project_page(wrong).ok,"wrong page world rejected")
	print("NATIVE COORDINATE FRAME checks=",checks," failures=",failures," max_anchor_distance_error_m=",max_error," elapsed_ms=",Time.get_ticks_msec()-start)
	quit(1 if failures else 0)
