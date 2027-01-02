extends RefCounted
## Original screen pictograms, a bounded shared texture cache. One sprite (two
## triangles) draws both icon and fill; no fonts, numeric glyphs or ProgressBar
## world-space viewport. The 36-pixel fill approximates the exact owner fraction.
const WIDTH:=112
const HEIGHT:=40
const FILL_PIXELS:=64
const STEPS:=16
const PHASES:={
	"collect":"<path d='M12 14 20 9 28 14 28 25 20 30 12 25Z' fill='none' stroke='#fff2cf' stroke-width='3' stroke-linejoin='round'/><path d='m12 14 8 5 8-5m-8 5v11' stroke='#fff2cf' fill='none' stroke-width='2.4'/>",
	"build":"<g transform='rotate(-35 20 20)'><rect x='18' y='13' width='4' height='19' rx='2' fill='#fff2cf'/><rect x='12' y='9' width='16' height='8' rx='2' fill='#fff2cf'/></g>",
	"repair":"<path d='M11 27 24 14l-1-4 5 1 4 5-2 5-5 1-11 11-4 0Z' fill='#fff2cf'/>",
	"damage":"<path d='m20 8 14 24H6Z' fill='#ff9f91'/><path d='M20 15v8m0 4v1' stroke='#3e2929' stroke-width='3' stroke-linecap='round'/>",
}
var _cache:Dictionary={}

func texture(phase:String,progress_bp:int)->Texture2D:
	if not PHASES.has(phase):return null
	var level:=clampi(roundi(float(progress_bp)*STEPS/10000.0),0,STEPS)
	var key:Vector2i=Vector2i(PHASES.keys().find(phase),level)
	if _cache.has(key):return _cache[key]
	var fill:=float(level)*FILL_PIXELS/STEPS
	var tint:="#ffc579" if phase=="collect" else "#8de1b7" if phase=="build" or phase=="repair" else "#ffa08f"
	var svg:="<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 112 40' width='112' height='40'><rect x='1' y='2' width='110' height='36' rx='17' fill='#1e3033' fill-opacity='.95' stroke='#e9edda' stroke-width='1.7'/>"+str(PHASES[phase])+"<rect x='38' y='13' width='64' height='14' rx='5' fill='#324648' stroke='#a2b2a3' stroke-width='1'/><rect x='38' y='13' width='%0.2f' height='14' rx='4' fill='%s'/></svg>"%[fill,tint]
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var result:=ImageTexture.create_from_image(image)
	_cache[key]=result
	return result
