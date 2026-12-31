extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Menu=preload("res://game/ui/build_catalog.gd")
const Census=preload("res://game/scripts/city_census_office.gd")
const Market=preload("res://game/scripts/city_starter_market.gd")
const Metals=preload("res://game/scripts/city_commissioned_metal_stock.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
const Training=preload("res://game/scripts/city_training_buildings.gd")
const Grain=preload("res://game/scripts/city_grain_elevator.gd")
const Reserve=preload("res://game/scripts/city_manual_reserve_depot.gd")
const SeedBank=preload("res://game/scripts/city_seed_bank.gd")
const Glass=preload("res://game/scripts/city_glass_workshop.gd")
const WoodTool=preload("res://game/scripts/city_wood_tool_workshop.gd")
const WoodTub=preload("res://game/scripts/city_wood_tub_workshop.gd")
const Cobbler=preload("res://game/scripts/city_cobbler_workshop.gd")
const Segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
const RawWater=preload("res://game/scripts/city_raw_water_catalog.gd")
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,txt:String)->void:
	if not ok:fails+=1;printerr("FAIL "+txt)
func _source(id:String)->String:
	return Census.VISUAL if Census.has(id) else Grain.VISUAL if Grain.has(id) else Reserve.VISUAL if Reserve.has(id) else Cobbler.VISUAL if Cobbler.has(id) else WoodTub.VISUAL if WoodTub.has(id) else WoodTool.VISUAL if WoodTool.has(id) else SeedBank.VISUAL if SeedBank.has(id) else Glass.VISUAL if Glass.has(id) else Segmented.VISUAL if Segmented.has(id) else Market.VISUAL if Market.has(id) else Metals.visual_id(id) if Metals.has(id) else id
func describe(pic:Texture2D,d:Dictionary,gallery:Dictionary,v1:Dictionary)->Dictionary:
	var id:String=_source(d.id)
	if pic==null:
		check(false,"missing card "+d.id)
		return {"kind":"missing","source_id":id}
	if not pic.resource_path.is_empty() and pic.resource_path.get_file().begins_with("developer_card_"):
		check(d.id in [Census.ID,RawWater.TIMBER_ID,Grain.ID,Reserve.ID,Segmented.ID] and pic.resource_path=="res://game/ui/developer_card_%s.webp"%id and Art.developer_authored_picture(d.id)==pic and pic.get_size()==Vector2(128,128),"exact developer card "+d.id)
		return {"kind":"authored_developer","source_id":id,"path":pic.resource_path}
	if pic is AtlasTexture:
		var path:String=pic.atlas.resource_path
		var cell:int=-1
		if path==Art.SHEET_PATH:
			cell=roundi(pic.region.position.x/160.0)+10*roundi(pic.region.position.y/120.0)
			check(cell>=0 and cell<Art.IDS.size() and Art.IDS[cell]==id,"legacy contact sheet identity "+d.id)
			return {"kind":"authored_base","source_id":id,"path":path,"cell":cell}
		if path.contains("/exteriors_"):
			var page:int=int(path.get_file().trim_prefix("exteriors_").trim_suffix(".webp"))
			cell=page*64+roundi(pic.region.position.x/128.0)+8*roundi(pic.region.position.y/128.0)
			check(gallery.get(id,-1)==cell,"gallery exact cell "+d.id+" "+str(cell))
			return {"kind":"procedural_road_reference" if id=="BLD-000038" else "authored_gallery","source_id":id,"path":path,"cell":cell}
		if path.contains("/v1_build_cards_"):
			var page:int=int(path.get_file().trim_prefix("v1_build_cards_").trim_suffix(".webp"))
			cell=roundi(pic.region.position.x/128.0)+8*roundi(pic.region.position.y/128.0)
			var card:Dictionary=v1.get(id,{})
			check(card.get("page",-1)==page and card.get("cell",-1)==cell,"compact index exact "+d.id)
			return {"kind":"procedural_road_reference" if id=="BLD-000038" else "authored_v1","source_id":id,"path":path,"cell":cell}
		check(false,"Unrecognized atlas "+d.id+" "+path)
	if id=="BLD-920001" and pic==Art.icon("Path"):return {"kind":"path_symbol","source_id":id}
	for category in Art.ICONS:
		if pic==Art.icon(category):return {"kind":"generic_icon","source_id":id,"category":category}
	return {"kind":"schematic","source_id":id}
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var compact:bool="--compact" in args
	var output:="";var index:=args.find("--output")
	if index>=0 and index+1<args.size():output=args[index+1]
	if output.is_empty() or not output.is_absolute_path():
		printerr("Usage: -- [--compact] --output /absolute/card-report.json");quit(2);return
	ProjectSettings.set_setting("application/config/v1_content_tier","v1" if compact else "legacy")
	var w:=World.new();check(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION),"actual V2 world")
	var s:=Session.new();check(s.configure(w),"actual session")
	if not s.ready:quit(1);return
	var point:Array=[]
	for z in range(50000,1450000,50000):
		for x in range(50000,1450000,50000):
			var p:Array=w.from_global_meters(float(x),float(z))
			if Camp.site(w,p[0],p[1]).is_empty():point=p;break
		if not point.is_empty():break
	check(not point.is_empty() and s.found_camp(point[0],point[1]),"ordinary starter settlement")
	if s.camp==null:quit(1);return
	var c:Dictionary=s.context(point[0],point[1]);var all:Array=[];var unlocked:Array=[]
	var gallery:Dictionary={}
	if FileAccess.file_exists(Art.INDEX):
		var g:Variant=JSON.parse_string(FileAccess.get_file_as_string(Art.INDEX))
		for i in g.size():gallery[g[i][0]]=i
	var v1:Dictionary=Art.v1_index().get("cards",{})
	var source:=Source.new();check(source.configure(w,s.construction),"actual bound visual authority")
	var actual_visuals:Dictionary={}
	for entry in source.visual_catalog().definitions:actual_visuals[entry.id]=entry
	var counts:Dictionary={};var starter_counts:Dictionary={}
	var menu:=Menu.new();menu._v1_mode=compact
	for d in s.construction.definitions():
		if Classifier.building(d,s.catalog,s.construction).status!=Classifier.PLAYABLE:continue
		var age:String=Camp.required(d,s.construction.ERA_ORDER,true)
		var ready:bool=not c.research_gates.has(d.id) and s.construction.ERA_ORDER.find(c.era)>=s.construction.ERA_ORDER.find(age) and d.techs.all(func(t):return t in c.techs)
		var pic:Texture2D=menu._picture(d)
		var row:Dictionary=describe(pic,d,gallery,v1)
		row.id=d.id;row.name=d.name;row.visual=actual_visuals.get(d.id,{});row.group=Art.category(d);row.ready=ready;row.gallery_cell=gallery.get(row.source_id,-1);row.compact_exact=v1.has(row.source_id)
		row["direct_fallback"]=(Art.v1_picture(d.id) if compact else Art.picture(d.id))==null
		counts[row.kind]=int(counts.get(row.kind,0))+1;all.append(row)
		check(row.kind!="generic_icon","operational plan must have specific visual or explicit path symbol "+d.id)
		if ready:starter_counts[row.kind]=int(starter_counts.get(row.kind,0))+1;unlocked.append(row)
		if Training.has(d.id) and not compact:check(row.kind=="schematic" and pic==Training.picture(d.id) and row.visual.get("procedural_training",false) and row.visual.get("pack_file")=="","actual matching compact workshop schematic "+d.id)
		if Training.has(d.id) and compact:check(row.kind=="schematic" and pic==Training.picture(d.id),"matching compact workshop schematic "+d.id)
	menu.free()
	print("CARD_IDENTITY_QA all=",all.size()," starter=",unlocked.size()," counts=",counts," starter_counts=",starter_counts," failures=",fails)
	var fp:=FileAccess.open(output,FileAccess.WRITE)
	if fp==null:printerr("Cannot write audit output");quit(2);return
	fp.store_string(JSON.stringify({"all":all,"starter":unlocked,"counts":counts,"starter_counts":starter_counts,"failures":fails,"compact":compact},"",true,true)+"\n");fp.close()
	quit(int(fails>0))
