extends SceneTree
## Default builds test disabled behavior; an explicitly isolated pack stage
## also exercises the real selector with the exact compiled catalog IDs.
const Catalog=preload("res://production_catalog.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Pack=preload("res://game/scripts/optional_content_profiles.gd")
var checks:=0
var failures:=0

func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)

func _initialize()->void:call_deferred("run")

func synthetic(known:Dictionary,base_hash:String,tier:String,asset:String)->void:
	var row:={"id":"test.biome","version":"1.0.0","kind":"biome","scope":"reference_only","title":"Reference","description":"Existing assets","asset_ids":[asset],"dependencies":[],"manifest_sha256":"a".repeat(64)}
	var doc:={"schema":1,"source_commit":"a".repeat(40),"content_tier":tier,"catalog_sha256":base_hash,"groups":[row]}
	ck(Pack.validate(doc,known,base_hash,tier).ok,"Valid reference-only runtime metadata")
	var bad:Dictionary=doc.duplicate(true);bad.groups[0]["script"]="res://evil.gd"
	ck(not Pack.validate(bad,known,base_hash,tier).ok,"Executable-looking field rejected")
	bad=doc.duplicate(true);bad.groups[0].asset_ids.append(asset)
	ck(not Pack.validate(bad,known,base_hash,tier).ok,"Duplicate member rejected")
	bad=doc.duplicate(true);bad.groups[0].asset_ids=["UNKNOWN"]
	ck(not Pack.validate(bad,known,base_hash,tier).ok,"Unknown asset rejected")
	bad=doc.duplicate(true);bad.groups[0].dependencies=[{"id":"test.missing","version":"1.0.0"}]
	ck(not Pack.validate(bad,known,base_hash,tier).ok,"Missing dependency rejected")
	bad=doc.duplicate(true);bad.groups.append(row)
	ck(not Pack.validate(bad,known,base_hash,tier).ok,"Duplicate pack rejected")
	bad=doc.duplicate(true);bad.groups[0].kind="originai";bad.groups[0].originai_abi=19
	ck(not Pack.validate(bad,known,base_hash,tier).ok,"Unsupported native ABI metadata rejected")
	bad.groups[0].originai_abi=20
	ck(Pack.validate(bad,known,base_hash,tier).ok,"Known ABI metadata accepted as reference only")
	bad=doc.duplicate(true);bad.groups[0].title="bad\u202e"
	ck(not Pack.validate(bad,known,base_hash,tier).ok,"Unsafe display control rejected")
	ck(not Pack.validate(doc,known,"b".repeat(64),tier).ok,"Catalog compatibility enforced")
	ck(not Pack.validate(doc,known,base_hash,"v1" if tier=="legacy" else "legacy").ok,"Tier compatibility enforced")

func run()->void:
	var catalog=Catalog.new()
	var profiles=Profiles.new(catalog)
	var before_native:=ClassDB.class_exists("OriginAICanonicalWorld")
	var guide:=Guide.new();root.add_child(guide);guide.asset_catalog=profiles;guide.bind(catalog)
	ck(guide._all_assets.is_empty() and not guide.optional_pack_filter.visible,"Hidden guide does not load optional index")
	var original:Array=profiles.reference_rows()
	var known:Dictionary={}
	for row in original:known[row[0]]=true
	var tier:=str(ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
	var base_hash:=FileAccess.get_sha256(Pack.BASE_INDEX)
	ck(not original.is_empty() and known.size()==original.size(),"Actual canonical asset index")
	if original.is_empty():quit(1);return
	synthetic(known,base_hash,tier,original[0][0])
	var initial:Dictionary=Pack.load_checked(known)
	var enabled_expected:bool="--optional-enabled" in OS.get_cmdline_user_args()
	ck(initial.ok and bool(initial.get("enabled",false))==enabled_expected,"Expected disabled or explicitly opted-in stage")
	guide.open_asset_browser()
	ck(guide._all_assets.size()==original.size() and guide._filtered.size()==original.size(),"All collections preserve the exact core catalog")
	ck(guide.optional_pack_filter.visible==enabled_expected,"Optional selector exists only when enabled")
	ck(guide.optional_pack_filter.item_count==initial.get("groups",[]).size()+1,"Selector contains precisely approved groups plus All")
	if enabled_expected:
		ck(initial.groups.size()>0,"Actual compiled groups")
		for group in initial.groups:
			# The previous direct jump leaves a text search. Reopen All before
			# selecting each collection; pack filters intentionally intersect search.
			guide.open_asset_browser()
			var index:=-1
			for i in guide.optional_pack_filter.item_count:
				if guide.optional_pack_filter.get_item_metadata(i)==group.id:index=i;break
			ck(index>0,"Exact pack ID is selectable")
			if index<=0:continue
			guide.optional_pack_filter.select(index);guide.optional_pack_filter.item_selected.emit(index)
			var actual:Dictionary={}
			for row in guide._filtered:actual[row.id]=true
			ck(actual==group.members and guide._filtered.size()==group.members.size(),"Exact selected pack members: "+str(group.id)+" actual="+str(actual.keys())+" expected="+str(group.members.keys()))
			var member:String=group.members.keys()[0]
			guide.search.text=member;guide.timer.stop();guide._filter()
			ck(guide._filtered.size()==1 and guide._filtered[0].id==member,"Pack collection intersects exact ID search")
			var outside:=""
			for id in known:
				if not group.members.has(id):outside=id;break
			ck(not outside.is_empty() and guide.open_asset_reference(outside) and guide.selected_id==outside and guide.optional_pack_filter.selected==0,"Direct asset inspection leaves optional filter and cannot be blocked")
		guide.open_asset_browser()
		ck(guide.optional_pack_filter.selected==0 and guide._filtered.size()==original.size(),"All restores full core reference index")
	var digest:Variant=ProjectSettings.get_setting(Pack.DIGEST_SETTING,"")
	ProjectSettings.set_setting(Pack.DIGEST_SETTING,"f".repeat(64))
	ck(not Pack.load_checked(known).ok,"Tampered/missing index digest fails closed")
	ProjectSettings.set_setting(Pack.DIGEST_SETTING,digest)
	guide.bind(catalog);guide.open_asset_browser()
	ck(guide._filtered.size()==original.size() and profiles.reference_rows()==original,"Rebind preserves all original canonical assets")
	ck(ClassDB.class_exists("OriginAICanonicalWorld")==before_native,"No native extension activation by reference packs")
	ck(profiles.cache_count()<=3,"Existing rich profile memory cap unchanged")
	print("OPTIONAL_CONTENT_PROFILE_QA checks=",checks," failures=",failures," enabled=",enabled_expected," groups=",initial.get("groups",[]).size()," canonical_assets=",original.size())
	guide.queue_free();await process_frame;quit(1 if failures else 0)
