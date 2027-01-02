extends SceneTree
const Piles=preload("res://game/scripts/starter_supply_piles.gd")
const Special=preload("res://game/scripts/city_specialized_storage.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func faces(mesh:Mesh)->int:
	return mesh.surface_get_array_len(0)/3 if mesh!=null and mesh.get_surface_count()==1 else -1
func run()->void:
	for row in [["oak_plank",100,"plank"],["oak_log",40,"log"],["dry_firewood",100,"firewood"],["oak_branch",60,"bundle"],["silver_sheet",100,"sheet"],["cork_sheet_stock",100,"sheet"],["glass_pane",100,"sheet"],["oak_veneer",100,"plank"],["steel_rebar",100,"ingot"],["fired_brick",100,"brick"],["copper_ingot",100,"ingot"],["clay_brick",100,"brick"],["cobble",40,"rock"],["large_stone",14,"rock"],["river_sand",50,"bag"],["rainwater",50,"barrel"],["unknown_future_stock",100,"crate"]]:
		var style:Dictionary=Piles.style(row[0])
		ck(style.capacity==row[1] and style.kind==row[2],"Correct packing material policy "+row[0])
		var last:=-1
		var amounts:=[1,roundi(float(style.capacity)/3)+1,floori(2.0*style.capacity/3.0)+1,int(style.capacity)]
		for stage in range(1,5):
			var group:=[{"resource":row[0],"units":amounts[stage-1]}]
			var slots:=Piles.layout(group)
			var mesh:=Piles.mesh(group,6,6)
			var triangles:=faces(mesh)
			ck(slots.size()==1 and int(slots[0].stage)==stage,"Actual tier "+str(stage)+" "+row[0])
			ck(triangles>last and triangles<=Piles.MAX_TRIANGLES_PER_PALLET and mesh.get_aabb().size.x<=6 and mesh.get_aabb().size.z<=6,"Increasing bounded one-surface geometry "+row[0])
			last=triangles
	ck(Piles.fill_stage(33,100)==1 and Piles.fill_stage(34,100)==2 and Piles.fill_stage(66,100)==2 and Piles.fill_stage(67,100)==3 and Piles.fill_stage(99,100)==3 and Piles.fill_stage(100,100)==4,"Reference 100-unit thresholds exact")
	ck(Piles.fill_stage(17,50)==1 and Piles.fill_stage(18,50)==2 and Piles.fill_stage(33,50)==2 and Piles.fill_stage(34,50)==3 and Piles.fill_stage(49,50)==3 and Piles.fill_stage(50,50)==4,"Reference 50-unit thresholds exact")
	ck(Piles.layout([{"resource":"oak_log","units":0}]).is_empty() and Piles.layout([{"resource":"oak_log","units":1.2}]).is_empty() and Piles.layout([{"resource":"oak_log","units":1},{"resource":"oak_log","units":2}]).is_empty(),"Malformed quantities and duplicate identities rejected")
	var groups:=[{"resource":"oak_log","units":81},{"resource":"cobble","units":6}]
	var slots:=Piles.layout(groups)
	ck(slots.size()==4 and slots[0].resource=="cobble" and slots[1].resource=="oak_log" and slots[1].units==40 and slots[2].units==40 and slots[3].units==1,"Separate exact same-resource pallets and remainder")
	ck(Piles.signature([{"resource":"oak_log","units":8}])==Piles.signature([{"resource":"oak_log","units":9}]) and Piles.signature([{"resource":"oak_log","units":13}])!=Piles.signature([{"resource":"oak_log","units":14}]),"Reuse unchanged level; invalidate threshold")
	var many:Array=[]
	for i in Piles.MAX_GROUPS:many.append({"resource":"material_%02d_log"%i,"units":1000})
	slots=Piles.layout(many)
	ck(slots.size()==Piles.MAX_GROUPS and slots.map(func(r):return r.resource).size()==64,"At least one separate visual group per actual held identity")
	var seen:Dictionary={}
	for row in slots:seen[row.resource]=true
	ck(seen.size()==Piles.MAX_GROUPS and Piles.layout(many,63).is_empty(),"No hidden mixed identities when budget is insufficient")
	var dense:=Piles.mesh_for_layout(slots,50,50)
	ck(faces(dense)<=Piles.MAX_TRIANGLES and dense.get_aabb().size.x<=50.0 and dense.get_aabb().size.z<=50.0,"Dense yard within strict geometry and footprint cap")
	var profile:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/production_catalog.json"))
	var resources:Dictionary=profile.resources if profile is Dictionary and profile.get("resources") is Dictionary else {}
	ck(not resources.is_empty(),"Canonical resource catalog")
	for id in resources:
		var rule:=Piles.style(id)
		ck(rule.capacity>0 and rule.kind in ["crate","barrel","sheet","ingot","brick","plank","firewood","log","bundle","bag","rock"] and Piles.fill_stage(rule.capacity,rule.capacity)==4,"Valid exact resource "+id)
	var h:Array=[]
	for point in Plots.perimeter_points(4,4):h.append(point.x*.1)
	ck(is_equal_approx(Piles._ground(1.0,1.0,4,4,h,.055),.155) and is_equal_approx(Piles._ground(-1.0,-1.0,4,4,h,.055),-.045),"Exact surveyed sloping pad grounds real stacks")
	ck(Special.is_open_stockpile("BLD-001731") and not Special.is_open_stockpile("BLD-001034") and not Special.is_open_stockpile("BLD-000023"),"Only explicitly open stockpile shelter, not closed stores")
	print("OPEN_YARD_PALLET_MESH_QA checks=",checks," failures=",failures," dense_triangles=",faces(dense)," max_triangles=",Piles.MAX_TRIANGLES)
	quit(1 if failures else 0)
