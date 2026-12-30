extends SceneTree
const Policy=preload("res://game/scripts/v1_fauna_lod_policy.gd")
var checks:=0
var failures:=0
func ck(v:bool,why:String)->void:
	checks+=1
	if not v:failures+=1;printerr("FAIL ",why)
func _initialize()->void:
	for zoom in [35.0,110.0,260.0,550.0,16000.0]:
		for d in [0.0,45.0,229.0,230.0,460.0,2000.0]:
			ck(Policy.choose(false,zoom,d,"mid")==("near" if d<230.0 else "far"),"legacy unchanged")
	ck(Policy.choose(true,35.0,20.0)=="near","close zoom+radius")
	ck(Policy.choose(true,35.0,100.0)=="mid","close zoom middle radius")
	ck(Policy.choose(true,260.0,20.0)=="mid","normal city view R1")
	ck(Policy.choose(true,700.0,20.0)=="far","wide view R2")
	ck(Policy.choose(true,35.0,500.0)=="far","distant actor R2")
	ck(Policy.choose(true,130.0,80.0,"near")=="near","near hysteresis")
	ck(Policy.choose(true,146.0,80.0,"near")=="mid","exit near")
	ck(Policy.choose(true,35.0,92.0,"near")=="mid","exit near radius")
	ck(Policy.choose(true,130.0,80.0,"mid")=="mid","near not reentered prematurely")
	ck(Policy.choose(true,500.0,420.0,"mid")=="mid","mid hysteresis")
	ck(Policy.choose(true,551.0,420.0,"mid")=="far","exit mid zoom")
	ck(Policy.choose(true,500.0,461.0,"mid")=="far","exit mid distance")
	ck(Policy.choose(true,500.0,420.0,"far")=="far","mid not reentered prematurely")
	ck(Policy.choose(true,440.0,370.0,"far")=="mid","reenter middle")
	ck(Policy.choose(true,0.0,100.0)=="far","invalid zoom")
	ck(Policy.choose(true,35.0,-1.0)=="far","invalid distance")
	ck(Policy.choose(true,NAN,5.0)=="far","invalid NaN zoom")
	ck(Policy.choose(true,35.0,NAN)=="far","invalid NaN distance")
	ck(Policy.choose(true,35.0,20.0,"",true)=="near","V2 animated low detail close")
	ck(Policy.choose(true,260.0,20.0,"",true)=="far","V2 backs out to far earlier")
	ck(Policy.choose(true,100.0,220.0,"",true)=="far","V2 distant animal uses R2")
	print("V1_FAUNA_LOD_POLICY_QA checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)
