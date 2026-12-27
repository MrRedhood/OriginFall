extends SceneTree
const Visuals=preload("res://game/scripts/resource_visuals.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Profile=preload("res://game/scripts/asset_profile_panel.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Catalog=preload("res://production_catalog.gd")
const PACK:="active_construction_profiles_001.png"
var checks:=0
var failures:=0
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(message)
func _initialize()->void:call_deferred("run")
func same_region(tex:Texture2D,rect:Array)->bool:
	return tex is AtlasTexture and tex.get_size()==Vector2(96,96) and tex.region==Rect2(float(rect[0]),float(rect[1]),float(rect[2]),float(rect[3])) and tex.atlas.get_size()==Vector2(960,960)
func run()->void:
	var defs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var v:=Visuals.new();var cat:=Catalog.new();var profiles:=Profiles.new(cat)
	var panel:=Profile.new();root.add_child(panel)
	var guide:=Guide.new();root.add_child(guide);guide.asset_catalog=profiles;guide.bind(cat)
	ck(cat.valid and defs.records.size()==95,"actual canonical catalogs")
	ck(v.index.packs.has(PACK),"new single atlas")
	var png_path:="res://game/resource_icons/"+PACK
	var png_sha:=FileAccess.get_sha256(png_path)
	ck(png_sha==v.index.packs[PACK].sha256,"actual atlas binary checksum")
	var initial:AtlasTexture=v.asset_icon(str(defs.records[0].id)) as AtlasTexture
	var pixels:Image=initial.atlas.get_image() if initial!=null else null
	ck(pixels!=null and pixels.get_size()==Vector2i(960,960),"actual imported atlas pixel dimensions")
	if pixels==null:quit(1);return
	pixels.convert(Image.FORMAT_RGBA8)
	var qa_path:=OS.get_environment("CONSTRUCTION_ICON_QA")
	if qa_path.is_empty():qa_path=ProjectSettings.globalize_path("res://").path_join("../assets/qa/active_construction_profiles_001_manifest.json")
	var qa=JSON.parse_string(FileAccess.get_file_as_string(qa_path))
	ck(qa is Dictionary and qa.get("new_icon_count")==95 and qa.get("atlas_sha256")==png_sha,"exact source/evidence manifest")
	if not qa is Dictionary:quit(1);return
	var expected:Dictionary={}
	for r in qa.records:expected[r.id]=r
	var seen:Dictionary={};var actual:=0
	for d in defs.records:
		var id:String=d.id
		var row:Dictionary=v.index.assets.get(id,{})
		ck(row.get("asset_id")==id and row.get("pack")==PACK,"exact active icon binding "+id)
		if row.is_empty():continue
		var region:Array=row.rect
		var t:=v.asset_icon(id)
		ck(same_region(t,region),"actual imported texture region "+id)
		var p:Dictionary=profiles.inspect(id)
		ck(not p.is_empty() and p.asset_id==id and panel.open_profile(p),"actual selected building profile "+id)
		ck(panel.icon.visible and same_region(panel.icon.texture,region),"tap profile uses exact atlas tile "+id)
		ck(guide.open_asset_reference(id) and guide.selected_id==id and guide.icon.visible and same_region(guide.icon.texture,region),"actual world guide uses same canonical appearance "+id)
		var raw:=pixels.get_region(Rect2i(int(region[0]),int(region[1]),96,96))
		var data:=raw.get_data()
		# Godot import fixes antialiased transparent RGB borders; exact alpha
		# coverage and all fully opaque RGB must match the exported tile.
		for i in range(0,data.size(),4):
			if data[i+3]<255:data[i]=0;data[i+1]=0;data[i+2]=0
		var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(data)
		var digest:=h.finish().hex_encode()
		ck(expected.has(id) and expected[id].rect==region and expected[id].coverage_and_opaque_rgba_sha256==digest,"actual imported alpha/opaque RGB matches source evidence "+id)
		ck(not seen.has(digest),"distinct real pixel tile "+id)
		seen[digest]=true
		actual+=1
	ck(actual==95 and seen.size()==95 and v.order.size()==1,"one loaded atlas serves all 95")
	ck(panel.visuals.order.size()==1 and guide.visuals.order.size()==1,"profile and guide bounded lazy atlas cache")
	# Existing late BLD icon is not replaced; resource and unknown lookup still safe.
	var late:=v.asset_icon("BLD-002486")
	ck(late!=null and late.get_size()==Vector2(160,160) and v.index.assets["BLD-002486"].pack!="active_construction_profiles_001.png","existing late building icon untouched")
	var aluminum:=v.resource_icon("aluminum_ingot")
	ck(aluminum!=null and aluminum.get_size()==Vector2(128,128) and v.order.size()<=2,"existing material-specific resource icon and cache cap")
	ck(v.asset_icon("BLD-999999")==null and v.resource_icon("unknown")==null,"unknown ID no generic fallback")
	print("ACTIVE CONSTRUCTION ICONS checks=",checks," failures=",failures," mapped=",actual," unique=",seen.size()," lazy_cache=",v.order.size())
	panel.queue_free();guide.queue_free();await process_frame;quit(1 if failures else 0)
