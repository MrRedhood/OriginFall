extends SceneTree
const Art=preload("res://game/ui/colony_art.gd")
const Census=preload("res://game/scripts/city_census_office.gd")
const Water=preload("res://game/scripts/city_raw_water_catalog.gd")
const Grain=preload("res://game/scripts/city_grain_elevator.gd")
const Reserve=preload("res://game/scripts/city_manual_reserve_depot.gd")
const Segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
var checks:=0
var failures:=0
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+msg)
func _initialize()->void:
	var key:="application/config/v1_content_tier"
	var old:Variant=ProjectSettings.get_setting(key,"legacy")
	ProjectSettings.set_setting(key,"legacy")
	for id in [Census.ID,Census.VISUAL,Water.TIMBER_ID,Grain.ID,Grain.VISUAL,Reserve.ID,Reserve.VISUAL,Segmented.ID,Segmented.VISUAL]:
		var v:=Art.developer_authored_picture(id)
		check(v!=null,"actual exact render "+id)
		if v==null:continue
		check(v.get_size()==Vector2(128,128),"actual imported card dimensions "+id)
		check(v.resource_path.ends_with("developer_card_%s.webp"%(Census.VISUAL if id==Census.ID else Grain.VISUAL if id==Grain.ID else Reserve.VISUAL if id==Reserve.ID else Segmented.VISUAL if id==Segmented.ID else id)),"exact visual identity "+id)
		check(Art.picture(id)==v and Art.v1_picture(id)==v,"regular and virtual developer picture routes "+id)
	check(Art.developer_authored_picture("BLD-000001")==null,"unrelated art untouched")
	ProjectSettings.set_setting(key,"v1")
	for id in [Census.ID,Census.VISUAL,Water.TIMBER_ID,Grain.ID,Grain.VISUAL,Reserve.ID,Reserve.VISUAL,Segmented.ID,Segmented.VISUAL]:
		check(Art.developer_authored_picture(id)==null,"V1 cannot select developer-only render "+id)
	ProjectSettings.set_setting(key,old)
	print("DEVELOPER_EXACT_CARDS_QA checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)
