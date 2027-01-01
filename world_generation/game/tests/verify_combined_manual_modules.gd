extends SceneTree
const M=preload("res://game/scripts/city_manual_workshop_variants.gd")
const C=preload("res://production_catalog.gd")
var checks:=0
var failures:=0
func ck(ok:bool,what:String):
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",what)
func _initialize():call_deferred("run")
func run():
 var c=C.new()
 ck(c.valid and c.compatibility_errors.is_empty(),"Exact current catalog with both additive cohorts")
 var seen:Dictionary={}
 var groups:=[M.EarlyCraft.ROWS,M.ROWS,M.IndustrialVariants.ROWS,M.FoodVariants.ROWS,M.Metallurgy.ALIASES,M.FoodProcessing.ROWS,M.TextileRecovery.ROWS,M.TextileVariants.ROWS,M.FeedVariants.ROWS,M.MasonryMetal.ROWS,M.WoodVariants.ROWS,M.AdvancedMasonry.ROWS]
 for group in groups:
  for id in group:
   ck(not seen.has(id),"No duplicate/shadowed distinct role "+id)
   seen[id]=true
   var row:Array=group[id]
   var expected:Array=row[8].duplicate()+M.WoodVariants.EXTRA_RECIPES.get(id,[])+M.AdvancedMasonry.EXTRA_RECIPES.get(id,[])+M.OreConcentrate.EXTRA_RECIPES.get(id,[])
   ck(M.has(id) and M.recipe_ids(id)==expected and M.station(id)==row[6] and M.gate(id)==row[5] and M.notes(id).begins_with(row[9]),"Exact role, method list, source station, historical gate and guide "+id)
   for rid in expected:
    var recipe:Dictionary=c.recipe(rid)
    ck(not recipe.is_empty() and M.accepts(id,recipe),"Exact actual canonical recipe accepted "+id+"/"+rid)
    if not recipe.is_empty():
     var bad:=recipe.duplicate(true)
     var input_id:String=bad.inputs.keys()[0];bad.inputs[input_id]+=1
     ck(not M.accepts(id,bad),"Modified stock contract denied "+id+"/"+rid)
 ck(M.ids().size()==seen.size() and M.ids().all(func(id):return seen.has(id)),"All 12 owner groups preserve exact distinct identities")
 ck(M.FoodVariants.ROWS.keys().all(func(id):return M.recipe_ids(id)==M.FoodVariants.ROWS[id][8]),"All current food selected/compost/orchard/jute exact recipe rows unchanged")
 print("COMBINED_MANUAL_MODULES_QA checks=",checks," failures=",failures," sites=",seen.size()," food_sites=",M.FoodVariants.ROWS.size()," wood_sites=",M.WoodVariants.ROWS.size()," advanced_masonry_sites=",M.AdvancedMasonry.ROWS.size())
 quit(int(failures>0))
