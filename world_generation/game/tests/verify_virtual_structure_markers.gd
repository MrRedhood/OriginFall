extends SceneTree
const World := preload("res://game/scripts/virtual_world.gd")
const Construction := preload("res://game/scripts/building_construction.gd")
const Production := preload("res://production_engine.gd")
const Markers := preload("res://game/scripts/virtual_structure_markers.gd")
var checks := 0
var failures := 0
func ck(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", message)
func _initialize() -> void:
	call_deferred("_run")
func land_site(world, owner, x: float, z: float) -> Array:
	for offset in range(0,2000,64):
		for direction in [Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)]:
			var point: Array = world.from_global_meters(x+direction.x*offset,z+direction.y*offset)
			var result: Dictionary = owner.assess("BLD-000001",point[0],point[1],0,["stone_tools"])
			if result.ok:return point
	return []
func _run() -> void:
	var world := World.new()
	ck(world.configure_virtual(20261229), "actual seeded virtual world")
	var production := Production.new()
	var construction := Construction.new()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	ck(construction.configure(world,production,data), "actual construction authority")
	var origin: Array = land_site(world,construction,500000,500000)
	ck(not origin.is_empty(), "dry local starting site")
	if origin.is_empty():
		quit(1);return
	var at: Array = world.global_meters(origin[0],origin[1])
	world.set_anchor(origin[0],origin[1])
	var ids:Array=[]
	for dx in [0.0,2000.0,4000.0,7000.0,12000.0]:
		var point: Array = land_site(world,construction,float(at[0])+dx,float(at[1]))
		ck(not point.is_empty(),"real nearby build site")
		if point.is_empty():continue
		var placed: Dictionary=construction.place("BLD-000001",point[0],point[1],0,["stone_tools"],true)
		ck(placed.ok,"actual planned structure")
		if placed.ok:ids.append(placed.instance.id)
	ck(ids.size()==5,"all actual planned buildings")
	if ids.size()!=5:quit(1);return
	var snapshot: Dictionary=construction.snapshot()
	var stock:Dictionary=production.snapshot()
	var r: Array=construction.building_overview_nearest(origin[0],origin[1],12000,256)
	var expected:Array=construction.building_view_rows()
	var dist_rows:Array=[]
	for row in expected:
		var d:float=world.distance_m(origin[0],origin[1],row.lat,row.lon)
		if d<=12000.0:dist_rows.append([d,row.id])
	dist_rows.sort_custom(func(a,b):return a[0]<b[0] if a[0]!=b[0] else str(a[1])<str(b[1]))
	ck(r.size()==dist_rows.size(),"indexed broad range equals actual exhaustive reference")
	for i in r.size():ck(r[i].id==dist_rows[i][1] and absf(float(r[i].distance_m)-dist_rows[i][0])<.001,"exact nearest overview row")
	ck(construction.building_overview_nearest(origin[0],origin[1],15001,256).is_empty(),"hard overview radius rejected")
	ck(construction.building_overview_nearest(origin[0],origin[1],12000,257).is_empty(),"hard marker cap rejected")
	var marker := Markers.new()
	root.add_child(marker)
	ck(marker.bind(world,construction),"marker binds authoritative virtual mode")
	for window in [8,12,40]:
		ck(marker.refresh(origin[0],origin[1],window,1000,true),"refresh actual virtual marker window")
		var count := 0
		for row in expected:
			var p: Array=world.local_xy(row.lat,row.lon)
			var center: Array=world.local_xy(origin[0],origin[1])
			if world.distance_m(origin[0],origin[1],row.lat,row.lon)>420.0 and absf(p[0]-center[0])<=mini(window,12)*500 and absf(p[1]-center[1])<=mini(window,12)*500:count+=1
		ck(marker.metrics().markers==count and marker.metrics().triangles==count*2,"exact clipped marker count "+str(window))
	var aligned: Array=[at[0]-2000.0,at[1]-4000.0,at[0]+10000.0,at[1]+8000.0]
	ck(marker.refresh(origin[0],origin[1],12,1000,true,aligned),"aligned actual 12km bounds")
	var exact:=0
	for row in expected:
		var p: Array=world.global_meters(row.lat,row.lon)
		if world.distance_m(origin[0],origin[1],row.lat,row.lon)>420.0 and p[0]>=aligned[0] and p[0]<aligned[2] and p[1]>=aligned[1] and p[1]<aligned[3]:exact+=1
	ck(marker.metrics().markers==exact,"exact aligned hard-window clip")
	ck(not marker.refresh(origin[0],origin[1],12,1000,true,[0,0,1000000,1000000]),"oversized bounds rejected")
	ck(marker.refresh(origin[0],origin[1],12,100,true) and marker.metrics().markers==0,"near-only view removes coarse markers")
	var prior_stock:=production.snapshot()
	var shift:Array=world.geodesic(origin[0],origin[1],5000,0)
	world.set_anchor(shift[0],shift[1])
	ck(marker.refresh(origin[0],origin[1],12,1000,true),"rebase markers")
	ck(construction.snapshot()==snapshot and production.snapshot()==stock and prior_stock==stock,"camera changes preserve actual construction and stock bytes")
	marker.queue_free()
	print("VIRTUAL_STRUCTURE_MARKERS_QA checks=%d failures=%d" % [checks,failures])
	quit(1 if failures else 0)
