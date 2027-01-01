extends RefCounted
## Exact existing paid tailor exterior and current manual linen garment
## recipes. This extends only the physical station binding, never a recipe,
## wardrobe authority, equipment assignment, clothing sales or free stock.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ID:="PBL-000088"
const PACK:="Priority_Retail_004.glb"
const GATE:="family_1_industry"
const TECH:="fiber.weave"
const STATION:="BLD-000421"
const ROLES:={"complete":"R1","near":"R0","far":"R2","construction":"R2","damaged":"R1"}
const TRIANGLES:={"R0":212,"R1":116,"R2":80}
const RECIPES:=["prepare_apparel_linen_shirt","prepare_apparel_early_woven_loincloth","prepare_apparel_breathable_summer_outfit"]
# Recipe station/input/output/loss and timing match the actual catalog rows.
const SPECS:={
	"prepare_apparel_linen_shirt":[6,2,"apparel_linen_shirt",7,6,5],
	"prepare_apparel_early_woven_loincloth":[4,1,"apparel_early_woven_loincloth",4,4,3],
	"prepare_apparel_breathable_summer_outfit":[6,2,"apparel_breathable_summer_outfit",7,6,5]
}
const NOTES:="Manual linen tailoring: choose one of three existing recipes (linen shirt, woven loincloth or breathable summer outfit). Consume the exact owned cloth and yarn, assign willing craftsmen and wait for actual work. No automatic clothing supply, garment repair, sale or free comfort effect at this workshop."
static func has(id:String)->bool:return id==ID
static func matches(d:Dictionary)->bool:
	return d.get("id")==ID and d.get("role")=="exterior" and d.get("era")=="Neolithic" and d.get("exterior_style")=="hall" and d.get("site_rule")=="drained" and float(d.get("site_width_m",0))==10.0 and float(d.get("site_depth_m",0))==8.0 and Exteriors.matches(d)
static func _amounts(raw:Variant,expected:Dictionary)->bool:
	if not raw is Dictionary or raw.size()!=expected.size():return false
	for id in expected:
		var value:Variant=raw.get(id)
		if typeof(value) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(float(value)) or float(value)!=float(expected[id]):return false
	return true
static func accepts(recipe:Dictionary)->bool:
	var id:=str(recipe.get("id",""))
	if not SPECS.has(id) or recipe.get("workstation")!=STATION or recipe.get("era")!="Neolithic" or recipe.get("tech")!=TECH:return false
	var r:Array=SPECS[id]
	return _amounts(recipe.get("inputs"),{"linen_cloth":r[0],"flax_yarn":r[1]}) and _amounts(recipe.get("outputs"),{str(r[2]):1}) and recipe.get("loss_units")==r[3] and recipe.get("min_hours")==r[4] and recipe.get("labor_hours")==r[5] and recipe.get("max_workers")==2
