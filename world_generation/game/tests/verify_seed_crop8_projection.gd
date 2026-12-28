extends SceneTree
const Preview=preload("res://planet_preview.gd")
const Projector=preload("res://game/scripts/cultivation_projection.gd")
const World=preload("res://planet_world.gd")
const PACKS={"PLT-000042":["Wild_Herbs_Flora_005.glb","0757e40ead92f33737d400830bcafc69430c5eb02e7811018a412a8e74890e4d"],"PLT-000061":["Botanical_Herbs_Flora_006.glb","243a2ed9dbc5ea29feb5ab55ae76d7eb38f051c49d8a2f0bf71d6f5eeee5a8e3"]}
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
 var w=World.new();ck(w.new_world(1234567,World.FLORA_CURRENT),"Actual generated geometry")
 var lat:=-.75597666742407;var lon:=-2.60438068168555;w.set_anchor(lat,lon)
 var preview:=Preview.new()
 for asset in PACKS:
  var f:Array=PACKS[asset];var resource=load("res://natural_assets/"+str(f[0]))
  ck(resource is PackedScene and FileAccess.get_sha256("res://natural_assets/"+str(f[0]))==str(f[1]),"Exact existing herb source art")
  if not resource is PackedScene:preview.free();quit(1);return
  var packed=resource.instantiate();var found:Dictionary={};preview._collect(packed,found);packed.free()
  preview.pack_cache[f[0]]=found;preview.binds[asset]=f[0]
 var rows:Array=[]
 for i in range(2):
  var asset:String=["PLT-000042","PLT-000061"][i]
  var pos:Array=w.geodesic(lat,lon,8*i,0)
  var required:int=100
  rows.append({"id":"PLOT-%05d"%(i+1),"lat":pos[0],"lon":pos[1],"asset":asset,"name":["Nettle","Plantain herb"][i],"state":"growing","planted_day":105,"growth_days":0,"required_days":required,"germination_days":10,"days_remaining":required})
 var plot=Projector.new();root.add_child(plot)
 plot.refresh(w,rows,500,preview._cultivation_species_mesh)
 for row in rows:
  var node:Node3D=plot.visible_plots[row.id];var art:=node.get_node("SpeciesArt") as MeshInstance3D;var label:=node.get_node("PlotLabel") as Label3D
  ck(art.mesh==null and label.text.contains("suitable"),"Calendar alone never depicts germination")
  row.growth_days=10;row.days_remaining-=10
 plot.refresh(w,rows,600,preview._cultivation_species_mesh)
 for row in rows:
  var node:Node3D=plot.visible_plots[row.id];var art:=node.get_node("SpeciesArt") as MeshInstance3D
  var seed:Mesh=preview._cultivation_species_mesh(row.asset,"seedling")
  ck(seed!=null and seed.get_faces().size()>0 and art.mesh==seed and is_equal_approx(art.scale.x,.45),"Actual exact existing seedling art")
  row.growth_days=10+ceili((int(row.required_days)-10)*.55);row.days_remaining=row.required_days-row.growth_days
 plot.refresh(w,rows,700,preview._cultivation_species_mesh)
 for row in rows:
  var node:Node3D=plot.visible_plots[row.id];var art:=node.get_node("SpeciesArt") as MeshInstance3D
  ck(art.mesh==preview._cultivation_species_mesh(row.asset,"R1") and art.scale.x<1 and art.scale.x>0,"Actual species-specific gradual post-seedling art")
  row.growth_days=row.required_days;row.days_remaining=0;row.state="ready"
 plot.refresh(w,rows,1608,preview._cultivation_species_mesh)
 var mature_meshes:Array=[]
 for row in rows:
  var node:Node3D=plot.visible_plots[row.id];var art:=node.get_node("SpeciesArt") as MeshInstance3D;var label:=node.get_node("PlotLabel") as Label3D
  ck(art.mesh==preview._cultivation_species_mesh(row.asset,"R1") and is_equal_approx(art.scale.x,1.0) and label.text.contains("harvest ready"),"Exact mature exterior at real progress")
  mature_meshes.append(art.mesh);row.state="harvested"
 ck(mature_meshes.size()==2 and mature_meshes[0]!=mature_meshes[1],"Distinct original species art")
 plot.refresh(w,rows,1609,preview._cultivation_species_mesh)
 ck(plot.visible_plots.is_empty(),"Both finite harvested plots removed from active presentation")
 print("SEED_CROP8_PROJECTION checks=",checks," failures=",failures)
 plot.queue_free();preview.free();await process_frame;quit(1 if failures else 0)
