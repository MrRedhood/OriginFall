extends RefCounted
## Narrow activation of an already paid generic yard. Preserve the exact
## historical exterior definition and reservation; manual grain cleaning
## uses the existing named recipes and real labor. Straw belongs exclusively
## to the actual farm harvest owner, never to this service.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ID:="PBL-000111"
const STATION:="BLD-000301"
const GATE:="family_1_industry"
const RECIPES:=["city_clean_bread_wheat","city_clean_durum_wheat","city_clean_einkorn_wheat","city_clean_emmer_wheat"]
const PACK:="Priority_Husbandry_005.glb"
const PACK_REPOSITORY_PATH:="assets/runtime/buildings/priority/Priority_Husbandry_005.glb"
const PACK_SHA256:="01e0fe08c1899e5c4a85e346846761d8fbf48aae4fcbdcd597a7c76c23c262ee"
const PACK_BYTES:=1667264
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R1"}
const GEOMETRY:={"R0":[352,"4d8a474f3866b951390fb3efb6761cead059ae63a561c1c92de26efe8bc0fb0b"],"R1":[144,"be6c96d8acaf7745fb83a06b391df59dcaafdbde44cae362d94e5472f40154e6"],"R2":[84,"65d7151a23c1a1cfd482868d49a7009fb782b733e258d6bbc0faad5fce5803c9"]}
const MEASURED_BOUNDS_M:=Vector3(9.05,3.435,7.85)
const SOURCE:="assets/qa/priority_husbandry_005_geometry.json"

static func matches(definition:Dictionary)->bool:
	return definition.get("id")==ID and definition.get("role")=="exterior" and definition.get("era")=="Neolithic" and definition.get("exterior_style")=="yard" and float(definition.get("site_width_m",0))==13.0 and float(definition.get("site_depth_m",0))==11.0 and Exteriors.matches(definition)

static func accepts_recipe(recipe:Dictionary)->bool:
	var rid:=str(recipe.get("id",""))
	if rid not in RECIPES or recipe.get("workstation")!=STATION or recipe.get("era")!="Neolithic" or recipe.get("tech")!="food.mill":return false
	var raw:=rid.trim_prefix("city_clean_")
	var inputs:Dictionary=recipe.get("inputs",{});var outputs:Dictionary=recipe.get("outputs",{})
	return inputs.size()==1 and inputs.get(raw,0)==10 and outputs.size()==2 and outputs.get(raw+"_grain",0)==8 and outputs.get(raw+"_bran",0)==1 and recipe.get("loss_units",0)==1 and recipe.get("min_hours",0)==4 and recipe.get("labor_hours",0)==5 and recipe.get("max_workers",0)==2
