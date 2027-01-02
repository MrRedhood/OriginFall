extends SceneTree
const PlayerText=preload("res://game/scripts/player_readable_text.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const Catalog=preload("res://production_catalog.gd")
const IDS=["HUT-000032", "HUT-000034", "HUT-000035", "HUT-000046", "HUT-000053", "HUT-000072", "HUT-000078", "HUT-000135", "HUT-000137", "HUT-000140", "FOD-000117", "FOD-000119", "FOD-000120", "FOD-000121", "FOD-000122", "BLD-002486", "BLD-003176", "BLD-002591", "BLD-006216", "BLD-003026", "BLD-003031", "BLD-003066", "BLD-003096", "BLD-003796", "BLD-003831", "BLD-003946", "BLD-006756", "BLD-003896", "BLD-006116", "BLD-003761", "BLD-003971"]
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var catalog=Catalog.new();ck(catalog.valid,"Exact production catalog")
	var p=Profiles.new(catalog);var counts:Dictionary=p.counts();var rows:Array=p.reference_rows()
	ck(rows.size()==int(counts.primary_count)+int(counts.age_variant_count),"Exact profile registry lookup")
	var seen:Dictionary={}
	for row in rows:
		if row[0] in IDS:seen[row[0]]=true
	ck(seen.size()==31,"All 31 exact separately identifiable reference rows")
	var panel=ProfilePanel.new();root.add_child(panel);await process_frame
	for id in IDS:
		var profile:Dictionary=p.inspect(id)
		ck(profile.get("asset_id")==id and profile.get("source_reference_id")==id,"Exact stable source ID "+id)
		ck(not profile.has("resource_id") and profile.linked_resources.is_empty() and profile.recipes.is_empty(),"Art not stock or recipe "+id)
		ck(panel.open_profile(profile) and panel.title_label.text==profile.name and panel.body.text.contains(PlayerText.clean(profile.description)) and panel.body.text.contains(PlayerText.clean(profile.find)),"Actual reusable detail view "+id)
		ck(panel.icon.visible and panel.icon.texture is AtlasTexture and panel.icon.texture.get_width()>0,"Actual asset icon "+id)
		var tex:AtlasTexture=panel.icon.texture;var img:Image=tex.atlas.get_image().get_region(Rect2i(tex.region));var alpha:=false
		for y in range(0,img.get_height(),4):
			for x in range(0,img.get_width(),4):
				if img.get_pixel(x,y).a>.5:alpha=true
		ck(alpha and panel.action_bar.get_child_count()==0,"Actual icon pixels, no unverified action "+id)
		profile.name="tamper";ck(p.definition(id).name==panel.title_label.text,"Copy-only definition "+id)
	ck(p.cache_count()<=3 and panel.visuals.order.size()<=2,"Bounded rich metadata and icons")
	panel.queue_free();await process_frame
	print("NEW_CIVILIAN_ART_PROFILES checks=",checks," failures=",failures," primary=",counts.primary_count," variants=",counts.age_variant_count," reference_rows=",rows.size())
	quit(1 if failures else 0)
