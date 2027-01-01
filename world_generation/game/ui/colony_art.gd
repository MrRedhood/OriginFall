extends RefCounted
## One offline isometric render per authored R0 exterior. The procedural
## footpath uses a symbol. The dirt road uses its indexed exterior.
const LEGACY_UI_DIR="res://game/ui/"
const SHEET_PATH=LEGACY_UI_DIR+"buildings.webp"
const V1_INDEX="res://game/data/v1_build_card_index.json"
const V1_ROSTER="res://game/data/v1_core_manifest.json"
const IDS=["BLD-000001", "BLD-000002", "BLD-000003", "BLD-000004", "BLD-000005", "BLD-000008", "BLD-000010", "BLD-000011", "BLD-000012", "BLD-000013", "BLD-000014", "BLD-000015", "BLD-000016", "BLD-000017", "BLD-000019", "BLD-000021", "BLD-000023", "BLD-000024", "BLD-000025", "BLD-000027", "BLD-000031", "BLD-000032", "BLD-000034", "BLD-000037", "BLD-000040", "BLD-000064", "BLD-000075", "BLD-000076", "BLD-000077", "BLD-000078", "BLD-000085", "BLD-000094", "BLD-000095", "BLD-000100", "BLD-000103", "BLD-000104", "BLD-000106", "BLD-000112", "BLD-000114", "BLD-000116", "BLD-000117", "BLD-000118", "BLD-000119", "BLD-000120", "BLD-000121", "BLD-000130", "BLD-000132", "BLD-000133", "BLD-000139", "BLD-000158", "BLD-000159", "BLD-000162", "BLD-000195", "BLD-000196", "BLD-000197", "BLD-000221", "BLD-000223", "BLD-000225", "BLD-000234", "BLD-000235", "BLD-000241", "BLD-000262", "BLD-000282", "BLD-000298", "BLD-000299", "BLD-000311", "BLD-000313", "BLD-000314", "BLD-000315", "BLD-000317", "BLD-000318", "BLD-000319", "BLD-000331", "BLD-000341", "BLD-000405", "BLD-000411", "BLD-000413", "BLD-000414", "BLD-000421", "BLD-000423", "BLD-000424", "BLD-000631", "BLD-000661", "BLD-000662", "BLD-000928", "BLD-000929", "BLD-910001", "BLD-910002", "BLD-910003", "BLD-910004", "BLD-910005", "BLD-910006", "BLD-910007", "BLD-910008", "BLD-910009", "BLD-910010", "BLD-910011", "BLD-910012", "BLD-910013", "BLD-910014", "BLD-910015", "PBL-000014", "PBL-000018", "PBL-000020", "PBL-000023", "PBL-000024", "PBL-000029", "PBL-000030", "PBL-000033", "PBL-000135", "PBL-000151", "PBL-000155", "PBL-000157","PBL-000039","PBL-000040","PBL-000045"]
const SURVEY_MESH={"PBL-000039":preload("res://game/ui/survey_39.tres"),"PBL-000040":preload("res://game/ui/survey_40.tres"),"PBL-000045":preload("res://game/ui/survey_45.tres")}
const RANGES={"PBL-000039":200,"PBL-000040":200,"PBL-000045":140,"BLD-910003":180,"BLD-000032":70,"BLD-000034":60,"BLD-000037":120,"BLD-000661":150,"BLD-000662":150,"BLD-910001":200,"BLD-910015":200}
const INK=Color("#133e43")
const PAPER=Color("#fff7de")
const SEA=Color("#23615e")
const GOLD=Color("#f8c56d")
const ICONS={
	"Finance":"M12 2a10 10 0 1 0 0 20 10 10 0 1 0 0-20 M12 4a8 8 0 1 0 0 16 8 8 0 1 0 0-16 M9 7h6v2h-4v2h3l2 2v3l-2 2H9v-2h5v-2h-3l-2-2z",
	"District":"M2 2h9v9H2z M13 2h9v9h-9z M2 13h9v9H2z M14 14h7v7h-7z M16 15v2h-2v2h2v2h2v-2h2v-2h-2v-2z",
	"All":"M3 3h7v7H3z M14 3h7v7h-7z M3 14h7v7H3z M14 14h7v7h-7z",
	"Homes":"M2 11L12 3l10 8-2 2-1-1v9h-5v-7h-4v7H5v-9l-1 1z",
	"Food":"M11 22V12Q3 12 3 5Q10 5 11 10V7Q8 4 12 1Q16 4 13 7V10Q14 5 21 5Q21 12 13 12V15Q15 11 21 12Q20 19 13 18V22z M10 18Q4 19 3 12Q10 12 10 18",
	"Stores":"M2 6L12 2l10 4-10 4z M3 8l8 4v10l-8-4z M21 8l-8 4v10l8-4z",
	"Craft":"M3 18L14 7l3 3L6 21H3z M7 5L11 1l8 4 4 5-4 4-5-5-3-4z",
	"Water":"M12 1Q3 12 4 15A8 8 0 0 0 20 15Q21 12 12 1M7 14Q7 19 12 19V17Q9 17 9 14Z",
	"Services":"M8 3h8v5h5v8h-5v5H8v-5H3V8h5z",
	"Roads":"M6 3h5v5h2V3h5l4 18H2z M11 11v4h2v-4z M11 18v3h2v-3z",
	"Research":"M1 8L12 2l11 6v2H1z M4 11h3v7H4z M10 11h4v7h-4z M17 11h3v7h-3z M2 19h20v3H2z",
	"Gather":"M2 10h20l-3 11H5z M4 9l5-7h2L7 9z M17 9l-4-7h2l5 7z M8 13v5h2v-5z M14 13v5h2v-5z",
	"Guide":"M2 4Q8 3 11 6v15Q8 18 2 19z M22 4Q16 3 13 6v15Q16 18 22 19z",
	"Path":"M2 20l4-7 6 3-4 6z M9 12l3-6 6 2-3 6z M15 5l2-4 5 1-2 5z",
	"Buildings":"M2 10l10-8 10 8v12H2z M6 12v7h4v-7z M14 12v7h4v-7z",
	"Plants":"M12 1l9 10h-5l6 8h-8v4h-4v-4H2l6-8H3z",
	"Animals":"M2 12a4 4 0 1 0 8 0 4 4 0 1 0-8 0 M8 5a3 3 0 1 0 6 0 3 3 0 1 0-6 0 M15 5a3 3 0 1 0 6 0 3 3 0 1 0-6 0 M15 13a4 4 0 1 0 8 0 4 4 0 1 0-8 0 M4 21q1-8 8-8t8 8q-2 4-8 1-6 3-8-1z",
	"People":"M9 2a4 4 0 1 0 8 0 4 4 0 1 0-8 0 M8 9h9l4 10H3z M7 20h4v3H7z M14 20h4v3h-4z",
	"Materials":"M2 7l10-6 10 6-10 6z M2 9l9 5v9l-9-6z M22 9l-9 5v9l9-6z",
	"Tools":"M2 20l10-10-2-4 4-4 4 4-4 4 3 3L7 23z M17 3l4 4-2 2-4-4z",
	"Transport":"M2 6h14v10H2z M16 9h4l3 4v3h-7z M4 18a3 3 0 1 0 6 0 3 3 0 1 0-6 0 M16 18a3 3 0 1 0 6 0 3 3 0 1 0-6 0",
	"Clothes":"M2 7l6-5q4 5 8 0l6 5-4 6-3-2v12H9V11l-3 2z",
	"Utilities":"M13 1L4 14h7l-1 9 10-14h-7z",
	"Landscape":"M1 22L8 7l5 9 4-7 6 13z M15 3a3 3 0 1 0 6 0 3 3 0 1 0-6 0"
}
static var _icons:Dictionary={}
static func icon(key:String,color:Color=INK)->Texture2D:
	var cache_key:=key+color.to_html()
	if not _icons.has(cache_key):
		var image:=Image.new()
		var svg:="<svg xmlns='http://www.w3.org/2000/svg' width='48' height='48' viewBox='0 0 24 24'><path fill='#%s' fill-rule='evenodd' d='%s'/></svg>"%[color.to_html(false),ICONS.get(key,ICONS.All)]
		if image.load_svg_from_string(svg)==OK:_icons[cache_key]=ImageTexture.create_from_image(image)
	return _icons.get(cache_key)

const SHEET_COUNT:=32
const CELLS_PER_PAGE:=64
const INDEX="res://game/data/"+"exterior_previews.json"

static func exterior(cell:int)->Texture2D:
	if cell<0 or cell>=SHEET_COUNT*CELLS_PER_PAGE:return null
	var path:="res://game/ui/exteriors_%02d.webp"%(cell/CELLS_PER_PAGE)
	if not ResourceLoader.exists(path,"Texture2D"):return null
	var sheet:=ResourceLoader.load(path,"Texture2D") as Texture2D
	if sheet==null:return null
	var region:=AtlasTexture.new()
	region.atlas=sheet
	region.region=Rect2(cell%8*128,(cell%64)/8*128,128,128)
	region.filter_clip=true
	return region

static func legacy_gallery_available()->bool:
	if not FileAccess.file_exists(INDEX):return false
	for i in SHEET_COUNT:
		if not ResourceLoader.exists("res://game/ui/exteriors_%02d.webp"%i,"Texture2D"):return false
	return true

static var _v1_checked:=false
static var _v1_index:Dictionary={}

# This index contains only active cards and at most four 1024px atlas pages.
# No texture is preloaded: visible strip tiles own their AtlasTexture refs.
static func v1_index()->Dictionary:
	if _v1_checked:return _v1_index
	_v1_checked=true
	if not FileAccess.file_exists(V1_INDEX) or not FileAccess.file_exists(V1_ROSTER):return {}
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string(V1_INDEX))
	if not doc is Dictionary or doc.get("schema")!=1 or doc.get("roster_sha256")!=FileAccess.get_sha256(V1_ROSTER) or doc.get("cell_size")!=128 or not doc.get("pages") is Array or doc.pages.is_empty() or doc.pages.size()>4 or not doc.get("cards") is Dictionary or doc.cards.is_empty() or doc.cards.size()>256:return {}
	for i in doc.pages.size():
		var p:Variant=doc.pages[i]
		if not p is Dictionary or p.get("path")!="game/ui/v1_build_cards_%02d.webp"%i or not p.get("size") is Array or p.size.size()!=2 or p.size[0]!=1024 or p.size[1]!=1024 or not ResourceLoader.exists("res://"+p.path,"Texture2D"):return {}
	var cells:Dictionary={}
	for id in doc.cards:
		var row:Variant=doc.cards[id]
		if not id is String or not row is Dictionary:return {}
		if row.get("kind")=="procedural_symbol":
			if id!="BLD-920001":return {}
			continue
		if row.get("kind")!="authored_render" and not (id=="BLD-000038" and row.get("kind")=="procedural_reference_render"):return {}
		var page:Variant=row.get("page")
		var cell:Variant=row.get("cell")
		if not (page is int or page is float) or not (cell is int or cell is float) or not is_finite(float(page)) or not is_finite(float(cell)) or float(page)!=floorf(float(page)) or float(cell)!=floorf(float(cell)) or page<0 or page>=doc.pages.size() or cell<0 or cell>=64:return {}
		var key:=Vector2i(int(page),int(cell))
		if cells.has(key):return {}
		cells[key]=true
	_v1_index=doc
	return _v1_index

const LivestockPlots=preload("res://game/scripts/livestock_plot_catalog.gd")
const SafetyBuildings=preload("res://game/scripts/city_safety_buildings.gd")
const ExtraHousing=preload("res://game/scripts/city_housing_expansion.gd")
const CivicVariants=preload("res://game/scripts/city_civic_variant_catalog.gd")
const SpecialStorage=preload("res://game/scripts/city_specialized_storage.gd")
const HaulCatalog=preload("res://game/scripts/city_haul_catalog.gd")
const RecipeVariants=preload("res://game/scripts/city_recipe_variants.gd")
const RawWaterCatalog=preload("res://game/scripts/city_raw_water_catalog.gd")
const OilExtras=preload("res://game/scripts/city_oil_fixture_extras.gd")
const SolarLight=preload("res://game/scripts/city_solar_streetlight_catalog.gd")
const Lights=preload("res://game/scripts/city_outdoor_lighting_catalog.gd")
const HygieneCatalog=preload("res://game/scripts/city_hygiene_catalog.gd")
const PracticalSchool=preload("res://game/scripts/city_practical_school_catalog.gd")
const SurfaceCatalog=preload("res://game/scripts/city_surface_worksite_catalog.gd")
const MetalWorks=preload("res://game/scripts/city_commissioned_metal_stock.gd")
const Census=preload("res://game/scripts/city_census_office.gd")
const Grain=preload("res://game/scripts/city_grain_elevator.gd")
const Segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
const Glass=preload("res://game/scripts/city_glass_workshop.gd")
const WoodTool=preload("res://game/scripts/city_wood_tool_workshop.gd")
const WoodTub=preload("res://game/scripts/city_wood_tub_workshop.gd")
const Cobbler=preload("res://game/scripts/city_cobbler_workshop.gd")
const Reserve=preload("res://game/scripts/city_manual_reserve_depot.gd")
const SeedBank=preload("res://game/scripts/city_seed_bank.gd")
const StarterMarket=preload("res://game/scripts/city_starter_market.gd")
const MarketStockOwner=preload("res://game/scripts/local_basket_storage.gd")
const MarketRationOwner=preload("res://game/scripts/city_starter_distribution.gd")
const MarketCargoOwner=preload("res://game/scripts/city_local_haul.gd")
const SnackCatalog=preload("res://game/scripts/city_snack_market_catalog.gd")
const MasonryCatalog=preload("res://game/scripts/city_masonry_workshop_catalog.gd")
const PavedRoads=preload("res://game/scripts/city_paved_road_variants.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ExteriorArt=preload("res://game/scripts/city_exterior_art.gd")
const PortableCatalog=preload("res://game/scripts/city_portable_shelter_catalog.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const StorageBuildings=preload("res://game/scripts/city_storage_catalog.gd")
const TrainingBuildings=preload("res://game/scripts/city_training_buildings.gd")
## The real starter market supports local owned-stock access, local
## custody transport, and finite communal ration release near the camp.
## These are separate eligibility distances, not household service coverage.
static func market_preview_spec(id:String)->Dictionary:
	if not StarterMarket.has(id):return {}
	return {"manual_reach":MarketStockOwner.REACH_M,"cargo_reach":MarketCargoOwner.REACH,"camp_reach":MarketRationOwner.REACH_M}

# Large browse-only generated textures are already bounded per provider.
# After an unusually broad catalog browse and 20 seconds back in gameplay,
# keep only a warm recent subset. Small icon caches and actual loaded meshes
# are unaffected. A reopened card regenerates from the same exact ID.
const BROWSE_CACHE_TRIM_THRESHOLD:=72
static func browse_cache_counts()->Dictionary:
	return {"houses":ExtraHousing.picture_cache_count(),"industry":Industry.picture_cache_count(),"civic":CivicVariants.picture_cache_count(),"recipes":RecipeVariants.picture_cache_count()}
static func trim_cold_browse_cache()->int:
	var before:int=0
	for count in browse_cache_counts().values():before+=int(count)
	if before<=BROWSE_CACHE_TRIM_THRESHOLD:return 0
	ExtraHousing.trim_pictures(8);Industry.trim_pictures(12);CivicVariants.trim_pictures(8);RecipeVariants.trim_pictures(8)
	var after:int=0
	for count in browse_cache_counts().values():after+=int(count)
	return before-after

static var _plot_cards:Dictionary={}
static func plot_picture(id:String)->Texture2D:
	if not LivestockPlots.is_plot(id):return null
	if not _plot_cards.has(id):
		var shelter:="" if not LivestockPlots.has_shelter(id) else "<path fill='#b48756' d='M51 62l28-13 18 10v27l-46 9z'/><path fill='#6b4836' d='M43 64l27-26 35 18-8 8-28-12-18 18z'/><path fill='#584631' d='M73 75l12-3v17l-12 3z'/>"
		var svg:="<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128' viewBox='0 0 128 128'><rect width='128' height='128' rx='12' fill='#ece7d2'/><path fill='#87a96e' stroke='#557248' stroke-width='2' d='M10 62l60-27 49 31-62 35z'/><path fill='none' stroke='#d8c28c' stroke-width='1.5' d='M22 68l62-28M34 75l62-28M46 82l62-28M57 90l61-29M26 55l48 31M40 48l46 31M54 42l46 30'/><g stroke='#705138' stroke-width='3' fill='none'><path d='M10 62v-13l60-27 49 31v13M10 49l47 38 62-34M10 62l47 38 62-34M57 87v13M23 59v13M36 70v13M49 81v13M72 79v13M87 70v13M102 61v13'/></g>"+shelter+"</svg>"
		var abbr:String={LivestockPlots.STORAGE_YARD:"Y","PBL-000093":"T","PBL-000098":"O","PBL-000099":"P","PBL-000104":"G","PBL-000201":"C","PBL-000204":"D","PBL-000115":"W","PBL-000114":"R","PBL-000113":"S","PBL-000208":"C","PBL-000209":"F","PBL-000119":"O"}.get(id,"")
		svg=svg.replace("</svg>","<circle cx='106' cy='22' r='13' fill='#28554a'/><text x='106' y='28' text-anchor='middle' font-size='17' fill='white'>"+abbr+"</text></svg>")
		var image:=Image.new()
		if image.load_svg_from_string(svg)==OK:_plot_cards[id]=ImageTexture.create_from_image(image)
	return _plot_cards.get(id,null)
static func safety_picture(id:String)->Texture2D:
	if not SafetyBuildings.has(id):return null
	if not _plot_cards.has(id):
		var building:String="<path d='M48 82V40h32v42M43 37h42v7H43zM48 82h32v10H48zM47 12h34v8H47zM50 20v17M78 20v17' fill='#96734b' stroke='#503d2c' stroke-width='3'/>" if id==SafetyBuildings.WATCH else "<path fill='#cec5af' stroke='#61685e' stroke-width='3' d='M15 87V43h98v44z'/><path fill='#365d5c' d='M11 37h106v9H11zM54 58h20v29H54zM28 56h17v16H28zM83 56h17v16H83z'/><path fill='#b8a361' d='M57 46h14v9l-7 5-7-5z'/>"
		var image:=Image.new()
		var svg:="<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128' viewBox='0 0 128 128'><rect width='128' height='128' rx='12' fill='#ece7d2'/><ellipse cx='64' cy='92' rx='53' ry='15' fill='#a6aa92'/>"+building+"</svg>"
		if image.load_svg_from_string(svg)==OK:_plot_cards[id]=ImageTexture.create_from_image(image)
	return _plot_cards.get(id,null)
static func storage_picture(id:String)->Texture2D:
	if not StorageBuildings.has(id):return null
	if not _plot_cards.has(id):
		var image:=Image.new()
		var svg:="<svg xmlns='http://www.w3.org/2000/svg' width='128' height='128' viewBox='0 0 128 128'><rect width='128' height='128' rx='12' fill='#ece7d2'/><ellipse cx='64' cy='96' rx='55' ry='14' fill='#a6aa92'/><path d='M13 66L31 38L111 38L115 64L115 99H13Z' fill='#956f48' stroke='#644631' stroke-width='2'/><path d='M8 62L27 32L112 32L121 59Z' fill='#8d4c37'/><path d='M12 99H116V104H12Z' fill='#b9a38a'/><path d='M24 70H43V97H24Z M53 70H72V97H53Z M82 70H101V97H82Z' fill='#644631'/><path d='M22 67H45 M51 67H74 M80 67H103' stroke='#b9a38a' stroke-width='3'/><rect x='15' y='92' width='10' height='10' fill='#b18456'/><rect x='103' y='90' width='12' height='12' fill='#b18456'/></svg>"
		if image.load_svg_from_string(svg)==OK:_plot_cards[id]=ImageTexture.create_from_image(image)
	return _plot_cards.get(id,null)
## Current V2 gallery already indexes original storage art. Prefer that
## exact existing render for authored stores, with legacy fallback only if
## its source atlas was not staged. No extra page or pack is allocated.
static func _authored_storage_preview(id:String)->Texture2D:
	var cell:=Exteriors.cell(id)
	if cell<0 or not (StorageBuildings.has(id) or CivicVariants.is_storage(id) or SpecialStorage.has(id)):return null
	return exterior(cell)

## Exact developer-only renders of the admitted original R0s.
## Dynamic path is deliberately absent from V1 staging/roster.
static func developer_authored_picture(id:String)->Texture2D:
	if not Census.enabled():return null
	var visual:=Census.VISUAL if id==Census.ID or id==Census.VISUAL else Grain.VISUAL if Grain.enabled() and id in [Grain.ID,Grain.VISUAL] else Reserve.VISUAL if Reserve.enabled() and id in [Reserve.ID,Reserve.VISUAL] else Segmented.VISUAL if Segmented.enabled() and id in [Segmented.ID,Segmented.VISUAL] else RawWaterCatalog.TIMBER_ID if id==RawWaterCatalog.TIMBER_ID and RawWaterCatalog.timber_tier() else ""
	if visual.is_empty():return null
	var path:=LEGACY_UI_DIR+"developer_card_%s.webp"%visual
	if not ResourceLoader.exists(path,"Texture2D"):return null
	var texture:=ResourceLoader.load(path,"Texture2D") as Texture2D
	return texture if texture!=null and texture.get_size()==Vector2(128,128) else null

static func v1_picture(id:String)->Texture2D:
	if PavedRoads.has(id):return v1_picture(PavedRoads.visual(id))
	if Glass.has(id):return exterior(Exteriors.cell(Glass.VISUAL)) if Glass.enabled() else null
	if Cobbler.has(id):return exterior(Exteriors.cell(Cobbler.VISUAL)) if Cobbler.enabled() else null
	if WoodTub.has(id):return exterior(Exteriors.cell(WoodTub.VISUAL)) if WoodTub.enabled() else null
	if WoodTool.has(id):return exterior(Exteriors.cell(WoodTool.VISUAL)) if WoodTool.enabled() else null
	if SeedBank.has(id):return exterior(Exteriors.cell(SeedBank.VISUAL)) if SeedBank.enabled() else null
	var exact:=developer_authored_picture(id)
	if exact!=null:return exact
	if Census.has(id):return v1_picture(Census.VISUAL)
	if Grain.has(id):return icon("Stores")
	if Reserve.has(id):return exterior(Exteriors.cell(Reserve.VISUAL)) if Reserve.enabled() else null
	if Segmented.has(id):return icon("Water") if Segmented.enabled() else null
	if MetalWorks.has(id):return v1_picture(MetalWorks.visual_id(id))
	if StarterMarket.has(id):return v1_picture(StarterMarket.VISUAL)
	var storage_art:=_authored_storage_preview(id)
	if storage_art!=null:return storage_art
	if SafetyBuildings.has(id):return safety_picture(id)
	if TrainingBuildings.has(id):return TrainingBuildings.picture(id)
	if StorageBuildings.has(id):return storage_picture(id)
	if Industry.has(id):return Industry.picture(id)
	if ExtraHousing.has(id):return ExtraHousing.picture(id)
	if CivicVariants.has(id):return CivicVariants.picture(id)
	if SpecialStorage.has(id):return SpecialStorage.picture(id)
	if HaulCatalog.has(id):return HaulCatalog.picture(id)
	if RecipeVariants.has(id):return RecipeVariants.picture(id)
	if RawWaterCatalog.has(id):return RawWaterCatalog.picture(id)
	if id==RawWaterCatalog.TIMBER_ID and RawWaterCatalog.timber_tier():return icon("Water")
	if SolarLight.has(id):return SolarLight.picture()
	if OilExtras.has(id):return OilExtras.picture(id)
	if Exteriors.has(id):
		var render:=exterior(Exteriors.cell(id))
		return render if render!=null else ExteriorArt.icon(id)
	if PortableCatalog.has(id):return PortableCatalog.picture(id)
	if MasonryCatalog.has(id):return MasonryCatalog.picture(id)
	if SnackCatalog.has(id):return SnackCatalog.picture(id)
	if SurfaceCatalog.has(id):return SurfaceCatalog.picture(id)
	if PracticalSchool.has(id):return PracticalSchool.picture(id)
	if HygieneCatalog.has(id):return HygieneCatalog.picture(id)
	if Lights.has(id):return Lights.picture(id)
	if LivestockPlots.is_plot(id):return plot_picture(id)
	var doc:=v1_index()
	if not doc.get("cards",{}).has(id):return null
	var card:Dictionary=doc.cards[id]
	if card.kind=="procedural_symbol":return icon("Path")
	var page:=int(card.page);var cell:=int(card.cell)
	var sheet:=ResourceLoader.load("res://"+doc.pages[page].path,"Texture2D") as Texture2D
	if sheet==null or sheet.get_size()!=Vector2(1024,1024):return null
	var region:=AtlasTexture.new()
	region.atlas=sheet;region.region=Rect2(cell%8*128,(cell/8)*128,128,128);region.filter_clip=true
	return region

static func picture(id:String)->Texture2D:
	if Glass.has(id):return exterior(Exteriors.cell(Glass.VISUAL)) if Glass.enabled() else null
	if Cobbler.has(id):return exterior(Exteriors.cell(Cobbler.VISUAL)) if Cobbler.enabled() else null
	if WoodTub.has(id):return exterior(Exteriors.cell(WoodTub.VISUAL)) if WoodTub.enabled() else null
	if WoodTool.has(id):return exterior(Exteriors.cell(WoodTool.VISUAL)) if WoodTool.enabled() else null
	if SeedBank.has(id):return exterior(Exteriors.cell(SeedBank.VISUAL)) if SeedBank.enabled() else null
	var exact:=developer_authored_picture(id)
	if exact!=null:return exact
	if Census.has(id):return picture(Census.VISUAL)
	if Grain.has(id):return icon("Stores")
	if Reserve.has(id):return exterior(Exteriors.cell(Reserve.VISUAL)) if Reserve.enabled() else null
	if Segmented.has(id):return icon("Water") if Segmented.enabled() else null
	if MetalWorks.has(id):return picture(MetalWorks.visual_id(id))
	if StarterMarket.has(id):return picture(StarterMarket.VISUAL)
	var storage_art:=_authored_storage_preview(id)
	if storage_art!=null:return storage_art
	if SafetyBuildings.has(id):return safety_picture(id)
	if TrainingBuildings.has(id):return TrainingBuildings.picture(id)
	if StorageBuildings.has(id):return storage_picture(id)
	if Industry.has(id):return Industry.picture(id)
	if ExtraHousing.has(id):return ExtraHousing.picture(id)
	if CivicVariants.has(id):return CivicVariants.picture(id)
	if SpecialStorage.has(id):return SpecialStorage.picture(id)
	if HaulCatalog.has(id):return HaulCatalog.picture(id)
	if RecipeVariants.has(id):return RecipeVariants.picture(id)
	if RawWaterCatalog.has(id):return RawWaterCatalog.picture(id)
	if id==RawWaterCatalog.TIMBER_ID and RawWaterCatalog.timber_tier():return icon("Water")
	if SolarLight.has(id):return SolarLight.picture()
	if OilExtras.has(id):return OilExtras.picture(id)
	if Exteriors.has(id):
		var render:=exterior(Exteriors.cell(id))
		return render if render!=null else ExteriorArt.icon(id)
	if PortableCatalog.has(id):return PortableCatalog.picture(id)
	if MasonryCatalog.has(id):return MasonryCatalog.picture(id)
	if SnackCatalog.has(id):return SnackCatalog.picture(id)
	if SurfaceCatalog.has(id):return SurfaceCatalog.picture(id)
	if PracticalSchool.has(id):return PracticalSchool.picture(id)
	if HygieneCatalog.has(id):return HygieneCatalog.picture(id)
	if Lights.has(id):return Lights.picture(id)
	if LivestockPlots.is_plot(id):return plot_picture(id)
	if PavedRoads.has(id):return picture(PavedRoads.visual(id))
	if id=="BLD-920001":return icon("Path")
	if id=="BLD-000038":
		return exterior(0) if ResourceLoader.exists(LEGACY_UI_DIR+"exteriors_00.webp","Texture2D") else v1_picture(id)
	var i:=IDS.find(id)
	if i<0 or not ResourceLoader.exists(SHEET_PATH,"Texture2D"):return v1_picture(id)
	var sheet:=ResourceLoader.load(SHEET_PATH,"Texture2D") as Texture2D
	if sheet==null:return v1_picture(id)
	var t:=AtlasTexture.new()
	t.atlas=sheet;t.region=Rect2(i%10*160,i/10*120,160,120);t.filter_clip=true
	return t

static func category(d:Dictionary)->String:
	if preload("res://game/scripts/city_orchard_module_aliases.gd").matches(d):return "Food"
	if preload("res://game/scripts/city_forage_worksite_aliases.gd").matches(d):return "Food"
	if LivestockPlots.PenAliases.matches(d):return "Food"
	if StorageBuildings.LiquidReservoir.has(str(d.get("id",""))):return "Water"
	if StorageBuildings.MineralHaul.has(str(d.get("id",""))):return "Roads"
	if StorageBuildings.aux_has(str(d.get("id",""))):return "Stores"
	if str(d.get("id",""))==ExtraHousing.AUX_HOUSE:return "Homes"
	if d.has("gallery_group"):return d.gallery_group
	if HaulCatalog.has(str(d.id)):return "Roads"
	if PortableCatalog.has(str(d.id)):return "Homes"
	if MasonryCatalog.has(str(d.id)):return "Craft"
	if SnackCatalog.has(str(d.id)):return "Food"
	if SurfaceCatalog.has(str(d.id)):return "Craft"
	if PracticalSchool.has(str(d.id)):return "Research"
	if HygieneCatalog.has(str(d.id)):return "Craft" if HygieneCatalog.kind(str(d.id))=="supply" else "Services"
	if Lights.has(str(d.id)):return "Services"
	if CivicVariants.has(str(d.id)) and CivicVariants.kind(str(d.id)) in ["school","institute"]:return "Research"
	if d.id=="BLD-910003":return "Services"
	if d.id=="BLD-000031" and str(d.name).begins_with("Starter School"):return "Research"
	if d.id in ["BLD-000661","BLD-000662"]:return "Water"
	if d.id.begins_with("BLD-910") or d.id in ["BLD-000928","BLD-000929"]:return "Research"
	match d.role:
		"shelter":return "Homes"
		"storage":return "Stores"
		"livestock","farm":return "Food"
		"sanitation","civic","safety":return "Services"
		"training":return "Research"
		"water":return "Water"
		"path","road":return "Roads"
	for word in ["pasture","farm","orchard","livestock","animal pen","barn","crop","fish","smok","grain","oil","bread","ferment","starch","sugar","spice","jam","pasta","dairy","coffee","cocoa","food","butter","cheese","grinding mill","baking","gathering"]:
		if d.name.to_lower().contains(word):return "Food"
	return "Craft"
