extends SceneTree
const Catalog=preload("res://production_catalog.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
var checks:=0
var failures:=0
func ck(v:bool,k:String)->void:
 if not v:
  push_error(k);failures+=1;quit(1);assert(v,k)
 checks+=1
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://ration/camp_fruit_nut_ration_manifest.json"))
 var catalog=Catalog.new()
 # The artifact manifest records the source digest used for this QA.
 # Later unrelated catalog expansions must not invalidate a verified art
 # binding; assert exact ration transaction contents below instead.
 ck(catalog.valid and not catalog.digest.is_empty(),"real canonical recipe catalog")
 var resource_id:String=manifest.resource_id;var aid:String=manifest.id
 ck(catalog.has_resource(resource_id) and catalog.resource_name(resource_id)==manifest.name,"actual resource identity")
 var recipes=catalog.recipes_for_output(resource_id)
 ck(recipes.size()==9,"exact nine real in-game ration alternatives")
 var expected=manifest.canonical_recipe_ids.duplicate()
 var regional={"camp_ration_walnut":"walnut","camp_ration_hickory_nut":"hickory_nut","camp_ration_pecan":"pecan"}
 var hut={"forage_hut_pack_hazelnut":"hazelnut","forage_hut_pack_walnut":"walnut","forage_hut_pack_brazil_nut":"brazil_nut","forage_hut_pack_macadamia_nut":"macadamia_nut"}
 expected.append_array(regional.keys());expected.append_array(hut.keys());expected.sort()
 var actual:Array=[]
 for r:Dictionary in recipes:
  actual.append(r.id)
  ck(r.outputs.size()==1 and r.outputs.has(resource_id) and int(r.outputs[resource_id])==(8 if hut.has(r.id) else 4) and r.era=="Stone Age" and r.workstation==("BLD-000130" if hut.has(r.id) else "BLD-000031") and r.tech=="food.hearth","exact actual game transaction requirements for assigned station")
  if r.id=="camp_prepare_dried_fruit_nut_ration":
   ck(r.inputs.size()==2 and int(r.inputs.get("camp_dried_wild_forage",0))==3 and int(r.inputs.get("hazelnut",0))==2 and int(r.loss_units)==1 and int(r.min_hours)==4 and int(r.labor_hours)==4 and int(r.max_workers)==1,"exact dried game-stock transaction")
  elif r.id=="camp_prepare_fresh_fruit_nut_ration":
   ck(r.inputs.size()==3 and int(r.inputs.get("blackberry",0))==4 and int(r.inputs.get("hazelnut",0))==2 and int(r.inputs.get("dry_firewood",0))==1 and int(r.loss_units)==3 and int(r.min_hours)==6 and int(r.labor_hours)==6 and int(r.max_workers)==1,"exact fresh game-stock transaction")
  elif regional.has(r.id):
   ck(r.inputs.size()==2 and int(r.inputs.get("camp_dried_wild_forage",0))==3 and int(r.inputs.get(regional[r.id],0))==2 and int(r.loss_units)==1 and int(r.min_hours)==4 and int(r.labor_hours)==4 and int(r.max_workers)==1,"exact regional finite ration transaction "+r.id)
  elif hut.has(r.id):
   ck(r.inputs.size()==2 and int(r.inputs.get("camp_dried_wild_forage",0))==6 and int(r.inputs.get(hut[r.id],0))==3 and int(r.loss_units)==1 and int(r.min_hours)==6 and int(r.labor_hours)==6 and int(r.max_workers)==1,"exact forest hut finite packing transaction "+r.id)
  else:ck(false,"unexpected ration recipe")
 actual.sort();ck(actual==expected,"exact nine recipe IDs")
 var profiles=Profiles.new(catalog);var v:Dictionary=profiles.inspect(aid)
 ck(v.resource_id==resource_id and v.name==manifest.name and v.linked_resources.size()==1 and v.linked_resources[0].ends_with("("+resource_id+")"),"exact primary profile, no aliases")
 ck(v.get("visual_alias_resources",[]).is_empty() and v.recipes.size()==9 and v.staged_recipe_links.size()==9 and v.find.contains("BLD-000130"),"one ration profile and nine exact routes at two real stations")
 for r in recipes:ck(v.recipes.any(func(line):return str(line).contains(r.name)),"real recipe presentation")
 var txt= ProfilePanel.profile_text(v);ck(txt.contains(PlayerText.clean(v.description)) and txt.contains(PlayerText.clean(v.use)) and txt.contains(PlayerText.clean(v.acquire)) and not txt.contains(aid) and v.asset_id==aid,"player tap profile fields with exact primary identity internal")
 var seen:=false
 for row in profiles.reference_rows():
  if row[0]==aid:seen=row[1]==manifest.name
 ck(seen and profiles.cache_count()<=3,"actual search catalog and bounded profile cache")
 var visuals=Visuals.new();var binding=visuals.resource_visual(resource_id)
 ck(binding.asset_id==aid and binding.rect==manifest.icon.rect and binding.pack==manifest.icon.pack,"exact canonical icon binding")
 ck(visuals.resource_visual("camp_dried_wild_forage").asset_id=="PFS-000072" and visuals.resource_visual("dried_fruit").asset_id=="PFS-000072" and visuals.resource_visual("hazelnut").asset_id=="PFS-000029","preserve exact independent intermediate/raw visual IDs")
 var res_icon:=visuals.resource_icon(resource_id) as AtlasTexture
 var asset_icon:=visuals.asset_icon(aid) as AtlasTexture
 ck(res_icon!=null and asset_icon!=null and res_icon.region==asset_icon.region and res_icon.atlas==asset_icon.atlas,"actual asset/resource icon atlas")
 var image:=res_icon.atlas.get_image()
 ck(image!=null and image.get_used_rect().has_area() and int(image.get_width())==128 and int(image.get_height())==128,"actual rendered icon pixels")
 ck(res_icon.get_size()==Vector2(128,128) and asset_icon.get_size()==Vector2(128,128),"canonical 128-pixel resource and asset icon")
 ck(visuals.order.size()<=2,"bounded actual icon cache")
 var scene:=load("res://ration/Camp_Fruit_Nut_Ration.glb").instantiate() as Node3D
 ck(scene!=null,"actual imported pack")
 root.add_child(scene)
 for tier in ["R0","R1","R2"]:
  var o=scene.find_child(manifest.lods[tier].mesh,true,false) as MeshInstance3D
  ck(o!=null and o.get_parent()==scene and o.position.length()<.0001,"independent local "+tier)
  var mesh:=o.mesh as ArrayMesh
  ck(mesh!=null and mesh.get_surface_count()==1,tier+" one material surface")
  var arr:=mesh.surface_get_arrays(0)
  ck(arr[Mesh.ARRAY_INDEX].size()/3==int(manifest.lods[tier].triangles),tier+" exact triangle budget")
  ck(arr[Mesh.ARRAY_VERTEX].size()>0 and arr[Mesh.ARRAY_TANGENT].size()==4*arr[Mesh.ARRAY_VERTEX].size(),tier+" actual normal tangents")
  ck(absf(mesh.get_aabb().position.y)<.0001,tier+" local ground")
  var mat=mesh.surface_get_material(0) as StandardMaterial3D
  ck(mat!=null and mat.normal_enabled and mat.albedo_texture!=null and mat.normal_texture!=null and mat.roughness_texture!=null and is_zero_approx(mat.metallic),tier+" actual PBR material")
  var duplicate=o.duplicate() as MeshInstance3D
  ck(duplicate!=null and duplicate.mesh==mesh,tier+" independently placeable extracted mesh")
  duplicate.free()
 scene.queue_free()
 print("RATION_GODOT_PASS " if failures==0 else "RATION_GODOT_FAIL ",checks," checks; exact resource profile, icon, nine real recipes, 3 independent model tiers")
 quit(1 if failures else 0)
