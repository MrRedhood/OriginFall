extends RefCounted
## Original small vector pictograms. Generated at most seven times per view,
## no system font/glyph fallback, text layout, external art or HTTP dependency.
const ICON_SIZE:=48
const PATHS:={
	"hot":"<circle cx='24' cy='24' r='8' fill='#ffd17b'/><path d='M24 8v5m0 22v5M8 24h5m22 0h5M13 13l4 4m14 14 4 4m0-22-4 4M17 31l-4 4' stroke='#ffd17b' stroke-width='3.2' stroke-linecap='round'/>",
	"cold":"<g stroke='#bcecff' fill='none' stroke-width='2.8' stroke-linecap='round' stroke-linejoin='round'><path d='M24 9v30M11 16l26 16m0-16L11 32M18 13l6 5 6-5m-12 22 6-5 6 5M11 23l7-2-1-7m14 20-1-7 7-2M37 23l-7-2 1-7M17 34l1-7-7-2'/></g>",
	"mixed":"<path d='M24 8v32' stroke='#e8edf4' stroke-width='2'/><circle cx='15' cy='24' r='5' fill='#ffd17b'/><path d='M15 13v3m0 16v3M5 24h3m22-10v20m-6-16 12 12m0-12L24 30' stroke='#bcecff' stroke-width='2.2' stroke-linecap='round'/>",
	"thirst":"<path d='M24 8C20 16 13 22 13 29a11 11 0 0 0 22 0C35 22 28 16 24 8Z' fill='#75dcff'/><path d='M18 26c-2 5 0 8 4 9' fill='none' stroke='#e0faff' stroke-width='2.4' stroke-linecap='round'/>",
	"hunger":"<path d='M10 26c0-7 5-12 14-12s14 5 14 12v4c0 3-3 5-6 5H16c-3 0-6-2-6-5Z' fill='#ffdf8a'/><path d='M17 19l3 5m3-7 3 6m3-4 3 5' stroke='#80643b' stroke-width='2.2' stroke-linecap='round'/>",
	"illness":"<rect x='20' y='10' width='8' height='28' rx='2' fill='#f3b8d9'/><rect x='10' y='20' width='28' height='8' rx='2' fill='#f3b8d9'/>",
	"injury":"<g transform='rotate(-42 24 24)'><rect x='9' y='16' width='30' height='16' rx='5' fill='#ffc2a4'/><rect x='19' y='17' width='10' height='14' rx='2' fill='#fff0d9'/><path d='M13 21h3m-3 6h3m16-6h3m-3 6h3' stroke='#8e5149' stroke-width='1.8' stroke-linecap='round'/></g>",
}
var _cache:Dictionary={}
func texture(status:String)->Texture2D:
	if not PATHS.has(status):return null
	if _cache.has(status):return _cache[status]
	var svg:="<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 48 48' width='48' height='48'><circle cx='24' cy='24' r='22' fill='#18252b' fill-opacity='.94' stroke='#e6eae0' stroke-width='1.3'/>"+str(PATHS[status])+"</svg>"
	var image:=Image.new()
	if image.load_svg_from_string(svg)!=OK:return null
	var result:=ImageTexture.create_from_image(image)
	_cache[status]=result
	return result
