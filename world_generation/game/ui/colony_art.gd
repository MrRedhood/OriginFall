extends RefCounted
## One offline isometric render per authored R0 exterior. The procedural
## footpath uses a symbol. The dirt road uses its indexed exterior.
const SHEET=preload("res://game/ui/buildings.webp")
const IDS=["BLD-000001", "BLD-000002", "BLD-000003", "BLD-000004", "BLD-000005", "BLD-000008", "BLD-000010", "BLD-000011", "BLD-000012", "BLD-000013", "BLD-000014", "BLD-000015", "BLD-000016", "BLD-000017", "BLD-000019", "BLD-000021", "BLD-000023", "BLD-000024", "BLD-000025", "BLD-000027", "BLD-000031", "BLD-000032", "BLD-000034", "BLD-000037", "BLD-000040", "BLD-000064", "BLD-000075", "BLD-000076", "BLD-000077", "BLD-000078", "BLD-000085", "BLD-000094", "BLD-000095", "BLD-000100", "BLD-000103", "BLD-000104", "BLD-000106", "BLD-000112", "BLD-000114", "BLD-000116", "BLD-000117", "BLD-000118", "BLD-000119", "BLD-000120", "BLD-000121", "BLD-000130", "BLD-000132", "BLD-000133", "BLD-000139", "BLD-000158", "BLD-000159", "BLD-000162", "BLD-000195", "BLD-000196", "BLD-000197", "BLD-000221", "BLD-000223", "BLD-000225", "BLD-000234", "BLD-000235", "BLD-000241", "BLD-000262", "BLD-000282", "BLD-000298", "BLD-000299", "BLD-000311", "BLD-000313", "BLD-000314", "BLD-000315", "BLD-000317", "BLD-000318", "BLD-000319", "BLD-000331", "BLD-000341", "BLD-000405", "BLD-000411", "BLD-000413", "BLD-000414", "BLD-000421", "BLD-000423", "BLD-000424", "BLD-000631", "BLD-000661", "BLD-000662", "BLD-000928", "BLD-000929", "BLD-910001", "BLD-910002", "BLD-910003", "BLD-910004", "BLD-910005", "BLD-910006", "BLD-910007", "BLD-910008", "BLD-910009", "BLD-910010", "BLD-910011", "BLD-910012", "BLD-910013", "BLD-910014", "BLD-910015", "PBL-000014", "PBL-000018", "PBL-000020", "PBL-000023", "PBL-000024", "PBL-000029", "PBL-000030", "PBL-000033", "PBL-000135", "PBL-000151", "PBL-000155", "PBL-000157","PBL-000039","PBL-000040","PBL-000045"]
const SURVEY_MESH={"PBL-000039":preload("res://game/ui/survey_39.tres"),"PBL-000040":preload("res://game/ui/survey_40.tres"),"PBL-000045":preload("res://game/ui/survey_45.tres")}
const RANGES={"PBL-000039":200,"PBL-000040":200,"PBL-000045":140,"BLD-910003":180,"BLD-000032":70,"BLD-000034":60,"BLD-000037":120,"BLD-000661":150,"BLD-000662":150,"BLD-910001":200,"BLD-910015":200}
const INK=Color("#133e43")
const PAPER=Color("#fff7de")
const SEA=Color("#23615e")
const GOLD=Color("#f8c56d")
const ICONS={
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
	"Path":"M2 20l4-7 6 3-4 6z M9 12l3-6 6 2-3 6z M15 5l2-4 5 1-2 5z"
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
const INDEX="res://game/data/exterior_previews.json"

static func exterior(cell:int)->Texture2D:
	if cell<0 or cell>=SHEET_COUNT*CELLS_PER_PAGE:return null
	var sheet:=load("res://game/ui/exteriors_%02d.webp"%(cell/CELLS_PER_PAGE)) as Texture2D
	if sheet==null:return null
	var region:=AtlasTexture.new()
	region.atlas=sheet
	region.region=Rect2(cell%8*128,(cell%64)/8*128,128,128)
	region.filter_clip=true
	return region

static func picture(id:String)->Texture2D:
	if id=="BLD-920001":return icon("Path")
	if id=="BLD-000038":return exterior(0)
	var i:=IDS.find(id)
	if i<0:return null
	var t:=AtlasTexture.new()
	t.atlas=SHEET;t.region=Rect2(i%10*160,i/10*120,160,120);t.filter_clip=true
	return t

static func category(d:Dictionary)->String:
	if d.has("gallery_group"):return d.gallery_group
	if d.id=="BLD-910003":return "Services"
	if d.id in ["BLD-000661","BLD-000662"]:return "Water"
	if d.id.begins_with("BLD-910") or d.id in ["BLD-000928","BLD-000929"]:return "Research"
	match d.role:
		"shelter":return "Homes"
		"storage":return "Stores"
		"sanitation","civic":return "Services"
		"water":return "Water"
		"path","road":return "Roads"
	for word in ["fish","smok","grain","oil","bread","ferment","starch","sugar","spice","jam","pasta","dairy","coffee","cocoa","food","butter","cheese","grinding mill","baking","gathering"]:
		if d.name.to_lower().contains(word):return "Food"
	return "Craft"
