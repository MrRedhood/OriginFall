extends SceneTree
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const Catalog=preload("res://production_catalog.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const RecipeBook=preload("res://game/scripts/recipe_book_panel.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
const IDS=["oak_log","green_firewood","dry_firewood","bamboo_culm","common_reed_culm","common_reed_fiber","common_reed_thatch","willow_twig"]
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var data=Catalog.new();ck(data.valid,"canonical production catalog")
	var p=Profiles.new(data);var counts:Dictionary=p.counts();var rows:Array=p.reference_rows()
	ck(counts.counts.EST==8 and rows.size()==int(counts.primary_count)+int(counts.age_variant_count),"exact additive counts")
	var guide=RecipeBook.new();root.add_child(guide);guide.asset_catalog=p;guide.bind(data);await process_frame
	var panel=ProfilePanel.new();root.add_child(panel);await process_frame
	var v=Visuals.new();var distinct:Dictionary={}
	for i in IDS.size():
		var resource_id:String=IDS[i];var aid:="EST-%06d"%(i+1)
		var profile:Dictionary=p.inspect(aid)
		ck(profile.asset_id==aid and profile.resource_id==resource_id and profile.source_reference_id==resource_id,"exact resource mapping "+aid)
		ck(data.has_resource(resource_id) and profile.linked_resources.size()==1 and profile.linked_resources[0].ends_with("("+resource_id+")"),"only canonical exact resource link")
		ck(not data.recipes_using(resource_id).is_empty() or not data.recipes_for_output(resource_id).is_empty(),"exact existing recipe support")
		ck(panel.open_profile(profile) and panel.title_label.text==profile.name and panel.body.text.contains(PlayerText.clean(profile.description)) and panel.body.text.contains(PlayerText.clean(profile.find)),"actual profile panel")
		ck(panel.action_bar.get_child_count()==0,"no spawn or stock/grant action")
		var icon=v.resource_icon(resource_id) as AtlasTexture
		ck(icon!=null and icon.get_size()==Vector2(128,128) and v.resource_visual(resource_id).asset_id==aid,"exact resource icon")
		var asset=v.asset_icon(aid) as AtlasTexture
		ck(asset!=null and asset.region==icon.region,"consistent asset/resource identity")
		var img:Image=icon.atlas.get_image().get_region(Rect2i(icon.region))
		var nonempty:=false
		for y in range(0,img.get_height(),2):
			for x in range(0,img.get_width(),2):
				if img.get_pixel(x,y).a>.5:nonempty=true
		ck(nonempty,"actual icon pixels")
		distinct[str(img.get_data().hex_encode().sha256_text())]=true
		ck(guide.find_asset_reference(aid)==1 and guide.select_reference(aid) and guide.icon.visible and guide.detail.text.contains(PlayerText.clean(profile.description)),"actual asset guide")
		ck(guide.find_reference(resource_id)>0 and guide.select_reference(resource_id) and guide.icon.visible,"actual resource guide")
		profile.name="tampered copy";ck(p.definition(aid).name==panel.title_label.text,"copy-only profile")
		ck(p.cache_count()<=3 and v.order.size()<=2,"bounded caches")
	ck(distinct.size()==8,"eight distinct icon pixel hashes")
	ck(v.resource_icon("unknown-stock-id")==null,"no speculative alias")
	panel.queue_free();guide.queue_free();await process_frame
	print("EARLY_STOCK_PROFILES checks=",checks," failures=",failures," primary=",counts.primary_count," variants=",counts.age_variant_count)
	quit(1 if failures else 0)
