extends SceneTree
const C=preload("res://game/scripts/virtual_world_coordinates.gd")
const V=preload("res://game/scripts/virtual_world.gd")
const H=preload("res://game/scripts/virtual_horizon.gd")
var checks:=0
var failures:=0

func check(condition: bool,label: String)->void:
	checks+=1
	if not condition:
		failures+=1;printerr("FAIL: "+label)

func _initialize()->void:
	call_deferred("run")

func wait_until(condition:Callable,ms:int=20000)->bool:
	var deadline:=Time.get_ticks_msec()+ms
	while not condition.call() and Time.get_ticks_msec()<deadline:
		await process_frame
	return condition.call()

func run()->void:
	for x in [0.0,0.125,127.999,128.0,9999.0,10000.0,749999.95,999936.0,999999.99,1499904.0,1499999.99]:
		for z in [0.0,127.95,128.0,9999.0,10000.0,999999.75,1499999.75]:
			var tuple:=C.from_meters(x,z)
			var values:=C.to_meters(tuple)
			check(not tuple.is_empty() and values.size()==2 and absf(values[0]-x)<1e-7 and absf(values[1]-z)<1e-7,"exact coordinate tuple")
			var expected:=floori(z/C.REGION_M)*C.REGION_COUNT+floori(x/C.REGION_M)
			check(int(tuple.region_id)==expected,"region from macro position")
			var p:=C.to_geo(x,z)
			var scalar:=C.from_geo(p[0],p[1])
			check(absf(scalar[0]-x)<1e-6 and absf(scalar[1]-z)<1e-6,"linear compatibility pair")
	for p in [[-0.01,10],[1500000,2],[8,-1],[2,1500000],[INF,0],[NAN,12]]:
		check(C.from_meters(p[0],p[1]).is_empty(),"outside position invalid")
	var invalid:=C.from_meters(1499999.0,1499999.0)
	invalid.local_x=126.0
	check(C.to_meters(invalid).is_empty(),"partial last chunk cannot leave bounds")
	invalid=C.from_meters(128.0,128.0)
	invalid.region_id=22499
	check(C.to_meters(invalid).is_empty(),"inconsistent region rejected")
	var a=V.new()
	var b=V.new()
	var c=V.new()
	var configured:bool=a.configure_virtual(20261229) and b.configure_virtual(20261229) and c.configure_virtual(-20261229)
	check(configured,"seeded virtual terrain builds")
	if not configured:
		quit(1);return
	check(a.atlas.size()<128 and a.atlas_hash()==b.atlas_hash() and a.atlas_hash()!=c.atlas_hash(),"new mode uses compact contract, not old planet")
	check(a.environment_hash()==b.environment_hash() and a.environment_hash()!=c.environment_hash(),"environment seed/profile identity")
	var reference=V.new()
	check(reference.configure_virtual(V.SEED) and reference.flora_revision()==V.FLORA_CURRENT,"same numerical reference seed uses full new-world flora revision")
	var data:Dictionary={"flora_revision":V.FLORA_CURRENT,"flora_contract":V.flora_contract(V.FLORA_CURRENT),"atlas":reference.atlas_hash()}
	check(V.saved_flora_revision(data,V.SEED)==V.FLORA_CURRENT,"virtual reference seed metadata")
	data.atlas="old sphere"
	check(V.saved_flora_revision(data,V.SEED)==-1,"legacy reference seed remains protected")
	var biomes:Dictionary={}
	var differences:=0
	var waters:=0
	for z in range(25):
		for x in range(25):
			var geo:=C.to_geo(30000.0+x*60000.0,30000.0+z*60000.0)
			var qa:Dictionary=a.sample(geo[0],geo[1],172)
			var qb:Dictionary=b.sample(geo[0],geo[1],172)
			var qc:Dictionary=c.sample(geo[0],geo[1],172)
			check(qa==qb,"sample repeatability")
			biomes[qa.biome]=true
			if qa.height!=qc.height:differences+=1
			if qa.water!="none":waters+=1
	check(differences>600 and biomes.size()>=5 and waters>0 and waters<625,"terrain diversity and seed sensitivity")
	var region_biomes:Dictionary={}
	for rz in range(C.REGION_COUNT):
		for rx in range(C.REGION_COUNT):
			var rxm:float=(rx+.5)*C.REGION_M
			var rzm:float=(rz+.5)*C.REGION_M
			var cell_tuple:=C.from_meters(rxm,rzm)
			check(cell_tuple.region_id==rz*C.REGION_COUNT+rx and C.to_meters(cell_tuple)==[rxm,rzm],"all 22,500 regions addressable")
			var tile:Dictionary=a.terrain.sample(rxm,rzm)
			check(tile.water!="outside world" and is_finite(float(tile.height)),"real terrain available in every region")
			region_biomes[tile.biome]=true
	check(region_biomes.size()==15,"all fifteen biome classes present across this expanded world seed")
	for region_id in [0,149,150,10000,22499]:
		var regional:Dictionary=a.region_summary(region_id,20)
		check(regional==b.region_summary(region_id,20) and regional.sample_count==5 and regional.region_id==region_id,"deterministic no-mesh regional climate query")
		check(regional!=a.region_summary(region_id,210),"regional seasonal equation evolves with game date")
	check(a.region_summary(22500,20).is_empty(),"out of domain summary refused")
	var old:=V.new()
	check(old.configure_virtual(20261229,C.LEGACY_SIDE_M) and old.virtual_contract()==C.LEGACY_CONTRACT and old.side_length_m==1000000,"old virtual map stays exactly its own contract")
	check(old.atlas_hash()==V.atlas_identity(20261229,C.LEGACY_SIDE_M) and old.atlas_hash()!=a.atlas_hash(),"old save hash separated from new world")
	var old_coord:=C.from_meters(999999.0,999999.0,C.LEGACY_SIDE_M)
	check(old_coord.region_id==9999 and C.to_meters(old_coord,C.LEGACY_SIDE_M)==[999999.0,999999.0] and C.to_meters(old_coord).is_empty(),"old stride validated independently")
	var old_geo:=old.from_global_meters(999980.0,999980.0)
	old.set_anchor(old_geo[0],old_geo[1])
	var old_edge:Dictionary=old.prepare_chunk_data(Vector2i.ZERO,180,true,true)
	check(old_edge.ground_vertices.size()==81 and old_edge.ground_indices.size()==384,"old 64m terminal chunk untouched")
	var edge:=C.to_geo(-2.0,500000.0)
	check(not a.valid_location(edge[0],edge[1]) and a.sample(edge[0],edge[1]).water=="outside world","no world wrap")
	check(a.assess_site(edge[0],edge[1],18.0).result=="prohibited","no building beyond edge")
	var p1:=C.to_geo(500000.0,500000.0)
	a.set_anchor(p1[0],p1[1])
	var origin:Vector2i=a.origin_chunk
	var q:=C.to_geo((origin.x+1)*128.0,(origin.y+1)*128.0)
	var before:=a.prepare_chunk_data(Vector2i.ONE,180,true,true)
	var original_geo:=C.to_geo((origin.x+3)*128.0,(origin.y+3)*128.0)
	a.set_anchor(original_geo[0],original_geo[1])
	var shift:Vector2i=a.origin_chunk-origin
	var after:=a.prepare_chunk_data(Vector2i.ONE-shift,180,true,true)
	check(before.ground_vertices==after.ground_vertices and before.ground_indices==after.ground_indices,"height geometry identical on origin shift")
	check(before.natural==after.natural,"plant source and local mesh geometry identical on origin shift")
	var local:Array=a.local_xy(q[0],q[1])
	var exact:=C.from_geo(q[0],q[1])
	check(absf(local[0]-(exact[0]-a.origin_chunk.x*128))<1e-6 and absf(local[1]-(exact[1]-a.origin_chunk.y*128))<1e-6,"local transform precision")
	var last:=C.to_geo(1499980.0,1499980.0)
	a.set_anchor(last[0],last[1])
	var partial:Dictionary=a.prepare_chunk_data(Vector2i.ZERO,180,true,true)
	check(partial.get("partial_edge",false) and partial.ground_vertices.size()==169 and partial.ground_indices.size()==864,"last 96m corner exact geometry")
	for vertex in partial.ground_vertices:check(vertex.x<=96.0 and vertex.z<=96.0,"edge vertices clipped")
	a.set_anchor(original_geo[0],original_geo[1])
	var same=a.render_snapshot()
	check(same.atlas_hash()==a.atlas_hash() and same.sample(q[0],q[1],20)==a.sample(q[0],q[1],20),"thread-safe immutable seed snapshot")
	var map:=a.environment_map_image()
	check(map.get_size()==Vector2i(256,256) and map.get_data().size()==196608,"bounded square overview bytes")
	var horizon:=H.new()
	root.add_child(horizon)
	horizon.configure(a,12)
	var began:=Time.get_ticks_msec()
	horizon.update_window(500000.0,500000.0,a.origin_chunk)
	check(horizon.requested.size()==36,"12km exact sector count")
	check(await wait_until(func():return horizon.resident.size()==36,45000),"coarse 12km window fully resident")
	var first_metrics:Dictionary=horizon.metrics()
	var old_node:Node3D=horizon.resident.get(Vector2i(250,250))
	check(is_instance_valid(old_node),"center coarse member")
	var neighbor:MeshInstance3D=horizon.resident.get(Vector2i(251,250))
	if is_instance_valid(old_node) and is_instance_valid(neighbor):
		var left:Array=old_node.mesh.surface_get_arrays(0)
		var right:Array=neighbor.mesh.surface_get_arrays(0)
		for j in range(H.GRID+1):
			check(left[Mesh.ARRAY_VERTEX][j*(H.GRID+1)+H.GRID].y==right[Mesh.ARRAY_VERTEX][j*(H.GRID+1)].y,"coarse shared edge exact")
	var old_instance:int=old_node.get_instance_id() if is_instance_valid(old_node) else 0
	var new_origin:Vector2i=a.origin_chunk+Vector2i(4,5)
	horizon.update_window(500640.0,500640.0,new_origin)
	check(horizon.resident.get(Vector2i(250,250)).get_instance_id()==old_instance,"rebase retained resident mesh node")
	horizon.set_window_km(8);horizon.update_window(500640.0,500640.0,new_origin)
	check(horizon.requested.size()==16 and horizon.resident.size()<=16,"8km strict eviction")
	horizon.set_window_km(40);horizon.update_window(1.0,1499999.9,Vector2i(0,C.MAX_CHUNK))
	check(horizon.requested.size()==36 and horizon.resident.size()<=36 and horizon.render_window_km==12,"hard 12km ceiling")
	var bounds:Array=horizon.metrics().coarse_bounds_m
	check(bounds[0]==0 and bounds[3]==C.SIDE_M and bounds[2]-bounds[0]==12000 and bounds[3]-bounds[1]==12000,"bounded corner window")
	check(await wait_until(func():return horizon.resident.size()==36,45000),"corner 12km fully resident")
	check(horizon.metrics().coarse_triangles==36*H.TRIANGLES_PER_SECTOR,"coarse actual triangles")
	check(horizon.resident.size()<=H.MAX_SECTORS and horizon.pending.is_empty(),"bounded sector residency")
	var result:Dictionary={"biomes":biomes.size(),"whole_map_region_biomes":region_biomes.keys(),"region_count":22500,"water_samples":waters,"seed_height_differences":differences,"overview_bytes":map.get_data().size(),"first_window":first_metrics,"final_window":horizon.metrics(),"elapsed_ms":Time.get_ticks_msec()-began}
	print("VIRTUAL_WORLD_QA checks=",checks," failures=",failures," metrics=",JSON.stringify(result))
	horizon.queue_free()
	await process_frame
	quit(0 if failures==0 else 1)
