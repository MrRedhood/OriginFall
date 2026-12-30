extends SceneTree
const Visuals=preload("res://game/scripts/city_crop_visuals.gd")
const Farm=preload("res://game/scripts/city_crop_farms.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
var checks:=0
var failures:=0
class MockCropOwner:
	var valid:=true
	var active:Dictionary={}
	var rows:Dictionary={}
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",label)
func _triangles(mesh:ArrayMesh)->int:
	if mesh==null:return 0
	var count:=0
	for i in mesh.get_surface_count():
		var data:=mesh.surface_get_arrays(i)
		count+=data[Mesh.ARRAY_INDEX].size()/3 if data[Mesh.ARRAY_INDEX]!=null else data[Mesh.ARRAY_VERTEX].size()/3
	return count
func run()->void:
	var owner:=MockCropOwner.new()
	var profile:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/plant_ecology_profiles.json"))
	var max_tris:=0
	for id in Farm.CROPS:
		var asset:String=Farm.CROP_ASSETS[id]
		var form:String=profile[asset].form
		ck(Visuals.PROFILE_FORM[asset][0]==form and int(Visuals.PROFILE_FORM[asset][1])==int(profile[asset].germination_days),"Exact existing profile "+asset)
		for size in [Vector2i(1,1),Vector2i(10,20),Vector2i(200,200)]:
			var w:int=size.x;var d:int=size.y
			var heights:Array=[];heights.resize(Plots.perimeter_points(w,d).size());heights.fill(0.0)
			var base:=Plots.mesh("PBL-000115",w,d,heights)
			ck(base!=null and base.get_surface_count()==1,"Base plot mesh")
			var row:Dictionary={"crop":id,"asset":asset,"form":form,"phase":"mature","stage":10,"cover":10}
			ck(Visuals.valid_state(row),"Exact crop rendering contract")
			var grown:=Visuals.decorate(base,w,d,heights,row)
			var overlay:=Visuals.overlay(w,d,heights,row)
			var tris:=_triangles(overlay)
			max_tris=maxi(max_tris,tris)
			ck(grown!=null and grown.get_surface_count()==2 and base.get_surface_count()==1,"Overlay merged without mutating existing plot mesh")
			ck(tris>=8 and tris<=Visuals.MAX_CLUSTERS*10,"Bounded representative geometry")
			var box:=overlay.get_aabb()
			ck(box.position.x>=-w*.5-.001 and box.end.x<=w*.5+.001 and box.position.z>=-d*.5-.001 and box.end.z<=d*.5+.001 and box.position.y>=0.0,"No crop geometry outside actual bounds")
			row.cover=5;row.phase="harvesting"
			var partial:=Visuals.overlay(w,d,heights,row)
			ck(_triangles(partial)<=tris,"Harvest work clears visual canopy")
			row.cover=0
			ck(Visuals.decorate(base,w,d,heights,row)==base,"Completed harvest returns bare plot")
	owner.active["FARM"]="CYCLE"
	owner.rows["CYCLE"]={"crop":"bread_wheat","area":100,"sown_day":-1,"growth_days":0,"mature_day":-1,"harvest_order_day":-1,"harvest_work":0,"harvest_day":-1,"expired_day":-1}
	var r:Dictionary=owner.rows.CYCLE
	var state:=Visuals.from_owner(owner,"FARM")
	ck(state.phase=="sowing" and state.stage==0 and state.cover==0,"No planted visual before actual sowing")
	r.sown_day=4;r.growth_days=6
	state=Visuals.from_owner(owner,"FARM")
	ck(state.phase=="germinating" and state.stage==0,"No sprout before actual profile germination")
	r.growth_days=15
	var early:=Visuals.from_owner(owner,"FARM")
	ck(early.phase=="growing" and early.stage<10,"Actual growth promotes visual stage")
	r.growth_days=105;r.mature_day=109
	var late:=Visuals.from_owner(owner,"FARM")
	ck(late.phase=="mature" and late.stage==10 and Visuals.overlay(10,10,[],late).get_aabb().size.y>Visuals.overlay(10,10,[],early).get_aabb().size.y,"Actual growth stage increases height")
	r.harvest_order_day=110;r.harvest_work=60
	state=Visuals.from_owner(owner,"FARM")
	ck(state.phase=="harvesting" and state.cover==4,"Actual harvest clears 60% canopy")
	r.harvest_day=111
	ck(Visuals.from_owner(owner,"FARM").is_empty(),"Completed authority row removes visual")
	state=late.duplicate(true);state.asset="PLT-000075"
	ck(not Visuals.valid_state(state),"Wrong species/asset visual spoof rejected")
	state=late.duplicate(true);state.stage=11
	ck(not Visuals.valid_state(state),"Invalid stage rejected")
	state=late.duplicate(true);state.cover=9
	ck(not Visuals.valid_state(state),"Inconsistent mature canopy rejected")
	print("CROP_VISUAL_QA checks=",checks," failures=",failures," max_overlay_triangles=",max_tris)
	quit(1 if failures else 0)
