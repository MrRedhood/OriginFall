extends SceneTree
const Catalog=preload("res://production_catalog.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
var checks:=0
var failures:=0
func ck(c:bool,msg:String)->void:
	checks+=1
	if not c:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func run()->void:
	var c:=Catalog.new();ck(c.valid,"Actual canonical catalog")
	var p:=Profiles.new(c);var v:=Visuals.new()
	var ids={"PRS-000201":["nettle_seed","PLT-000042"],"PRS-000202":["plantain_herb_seed","PLT-000061"]}
	var packs:Dictionary={}
	var panel:=ProfilePanel.new(v);root.add_child(panel);await process_frame
	for aid in ids:
		var rid:String=ids[aid][0];var plant:String=ids[aid][1]
		var profile:=p.inspect(aid)
		ck(not profile.is_empty() and profile.resource_id==rid and profile.source_plant_id==plant,"Exact independent seed stock profile and source "+aid)
		ck(c.has_resource(rid) and c.resource(rid).era=="Stone Age","Existing canonical exact resource, no synthetic row")
		ck(profile.linked_resources.size()==1 and profile.linked_resources[0].ends_with("("+rid+")"),"One exact linked existing resource")
		ck(profile.get("visual_alias_resources",[]).is_empty() and profile.recipes.is_empty(),"No unrelated stock alias or invented recipe")
		var text=ProfilePanel.profile_text(profile)
		ck(not text.contains(aid) and profile.asset_id==aid and text.contains(PlayerText.clean(profile.description)) and text.contains(PlayerText.clean(profile.find)) and text.contains(PlayerText.clean(profile.acquire)) and not text.contains(plant) and profile.source_plant_id==plant,"Actual readable player-visible description, source/acquisition and internal identities")
		ck(panel.open_profile(profile) and panel.title_label.text==profile.name and panel.body.text==text,"Actual profile panel title/body, not only static text")
		ck(panel.icon.texture!=null and panel.icon.texture.get_size()==Vector2(128,128) and panel.action_bar.get_child_count()==0,"Exact checked icon in actual profile panel; no artificial gather action")
		panel.close_profile()
		var resource_icon:Texture2D=v.resource_icon(rid);var asset_icon:Texture2D=v.asset_icon(aid)
		ck(resource_icon!=null and resource_icon.get_size()==Vector2(128,128),"Exact resource icon")
		ck(asset_icon!=null and asset_icon.get_size()==Vector2(128,128),"Exact stock asset icon")
		var binding:=v.resource_visual(rid)
		var asset_row:Dictionary=v.index.assets.get(aid,{})
		var rect:Array=binding.get("rect",[])
		ck(binding.get("asset_id","")==aid and rect.size()==4 and float(rect[0])==0.0 and float(rect[1])==0.0 and float(rect[2])==128.0 and float(rect[3])==128.0 and asset_row==binding,"Verified exact shared asset/resource icon binding")
		ck(not packs.has(binding.pack),"Two distinct icons, never cross-bound")
		packs[binding.pack]=true
		var rows=p.reference_rows()
		ck(rows.any(func(r): return r is Array and r.size()==4 and str(r[0])==aid),"Actual discoverable asset profile lookup")
	ck(v.order.size()<=2 and p.cache_count()<=3,"Existing icon/profile lazy caches bounded")
	panel.queue_free();await process_frame
	print("BOTANICAL_SEED_STOCK_PROFILES_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
