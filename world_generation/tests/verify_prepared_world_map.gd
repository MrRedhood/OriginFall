extends SceneTree
const Preview=preload("res://planet_preview.gd")
const World=preload("res://planet_world.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func run()->void:
	var scene:=Preview.new()
	# Same generation-worker path as initial reference and normal new world.
	for seed in [World.SEED,1234567]:
		var worker:=Thread.new()
		ck(worker.start(scene._prepare_initial_world.bind(seed,false))==OK,"World/map worker starts "+str(seed))
		var result:Variant=worker.wait_to_finish()
		ck(result is Dictionary and result.get("world") is World and result.get("map_image") is Image,"Detached CPU map and world returned")
		if not result is Dictionary:continue
		var w:World=result.world
		var image:Image=result.map_image
		ck(w.world_seed==seed and image.get_width()==World.WIDTH and image.get_height()==World.HEIGHT and image.get_format()==Image.FORMAT_RGB8,"Exact seed and RGB atlas dimensions")
		var before_atlas:=w.atlas_hash();var before_env:=w.environment_hash()
		var expected:=w.environment_map_image()
		ck(image.get_data()==expected.get_data(),"Worker image bit-identical to old foreground map generation")
		ck(w.atlas_hash()==before_atlas and w.environment_hash()==before_env,"Map preparation read-only with exact geography")
		ck(w.flora_revision()==(World.FLORA_LEGACY if seed==World.SEED else World.FLORA_CURRENT),"Same flora revision routing")
	scene.free()
	print("PREPARED_WORLD_MAP checks=",checks," failures=",failures)
	quit(1 if failures else 0)
