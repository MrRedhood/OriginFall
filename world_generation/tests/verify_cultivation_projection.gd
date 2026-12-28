extends SceneTree
const Preview=preload("res://planet_preview.gd")
const HazelProjection=preload("res://game/scripts/cultivation_projection.gd")
const World=preload("res://planet_world.gd")
const FILE:="Wild_Fruits_Flora_003.glb"
var failures:=0
var checks:=0
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(message)
func _initialize()->void:call_deferred("run")
func run()->void:
	var w:=World.new()
	ck(w.new_world(1234567,2),"Actual seeded world for projection")
	var lat:=-0.7559766823878956;var lon:=-2.604380671275087
	w.set_anchor(lat,lon)
	var preview:=Preview.new()
	var packed:=load("res://natural_assets/"+FILE) as PackedScene
	ck(packed!=null,"Actual imported Blender flora pack")
	if packed==null:preview.free();quit(1);return
	var imported:=packed.instantiate()
	var found:Dictionary={}
	preview._collect(imported,found)
	imported.free()
	preview.binds["PLT-000027"]=FILE
	preview.pack_cache[FILE]=found
	var mesh:Mesh=preview._cultivation_species_mesh()
	ck(mesh!=null and mesh.get_faces().size()>0,"Actual named hazel exterior mesh selected")
	if mesh==null:preview.free();quit(1);return
	var plot:=HazelProjection.new();root.add_child(plot)
	var row:Dictionary={"id":"PLOT-00001","lat":lat,"lon":lon,"state":"growing","planted_day":0,"days_remaining":730}
	plot.refresh(w,[row],0,preview._cultivation_species_mesh)
	ck(plot.visible_plots.size()==1,"Finite render-only plot selection")
	var node:Node3D=plot.visible_plots.get(row.id)
	var art:=node.get_node("SpeciesArt") as MeshInstance3D
	var label:=node.get_node("PlotLabel") as Label3D
	ck(art.mesh==null and label.text.contains("730"),"Seed marker before actual germination; no mature art")
	row.days_remaining=709
	plot.refresh(w,[row],21,preview._cultivation_species_mesh)
	ck(art.mesh==mesh and is_equal_approx(art.scale.x,.12),"Real species mesh at germination")
	row.days_remaining=365
	plot.refresh(w,[row],365,preview._cultivation_species_mesh)
	ck(art.scale.x>.12 and art.scale.x<1.0 and art.mesh==mesh,"Actual same species mesh grows with simulated calendar")
	row.days_remaining=0;row.state="ready"
	plot.refresh(w,[row],730,preview._cultivation_species_mesh)
	ck(art.mesh==mesh and is_equal_approx(art.scale.x,1.0) and label.text.contains("ready"),"Mature exterior at day 730")
	row.state="harvested"
	plot.refresh(w,[row],730,preview._cultivation_species_mesh)
	ck(plot.visible_plots.is_empty(),"Harvested trial no longer shown as active flora")
	print("CULTIVATION_PROJECTION_QA checks=",checks," failures=",failures," actual_triangles=",mesh.get_faces().size()/3)
	plot.queue_free();preview.free()
	await process_frame
	quit(1 if failures else 0)
