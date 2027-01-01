extends "res://game/tests/verify_mineral_outcrop_workers.gd"
## Actual exact ore stock, no existing raw mineral alias. Each source is
## only a previously empty cell with actual earlier geology witness.
const ORE_SITES:={"malachite_ore":[43811949,87567607],"chalcopyrite_ore":[43811953,87567609],"azurite_ore":[43811955,87567606],"bornite_ore":[43811957,87567606],"cassiterite_ore":[43811954,87579027],"gypsum_ore":[43808680,87559669],"kaolinite_ore":[43811490,87564484],"goethite_ore":[43782432,87568419],"hematite_ore":[43782433,87568420],"magnetite_ore":[43786176,87587359],"chalcocite_ore":[43811930,87567607]}
func site_indices(resource:String)->Array:return ORE_SITES[resource]
func selected_resources()->Array:return ORE_SITES.keys()
func result_marker()->String:return "ORE_WEATHERING_WORKERS_QA"
func run():
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 var args:=OS.get_cmdline_user_args()
 var resources:Array=selected_resources()
 var selector:=args.find("--cohort")
 if selector>=0 and selector+1<args.size():
  var cohort:=int(args[selector+1]);resources=resources.slice(cohort*4,mini(resources.size(),cohort*4+4))
 var output:Dictionary={}
 for resource in resources:output[resource]=test_site(resource)
 check(resources.size()>0 and output.values().all(func(x):return int(x)>0),"Actual finite named ore stock for every tested exact source")
 print(result_marker()," checks=",checks," failures=",failures," output=",output," compact=","--compact" in args)
 quit(int(failures>0))
