extends RefCounted
## Exact historical architecture variants with the same finite merchant
## authority. No new market wallet, foreign boat, automatic income or cargo.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const GATE:="family_1_industry"
const BARTER:="BLD-006921"
const EXCHANGE:="BLD-006941"
const BULK_MIN:=5
const COMMODITIES:=["cobble","oak_log","river_gravel","common_reed_fiber","alluvial_clay","oak_branch","willow_twig","river_pebble","common_reed_culm","common_reed_thatch","green_firewood","dry_firewood","fired_brick","roof_tile","cut_limestone_block","lime_mortar"]
const RIVERS:={
 "BLD-001441":"Braided River River Trading House",
 "BLD-001442":"Meandering River River Trading House",
 "BLD-001443":"Tropical Delta River Trading House",
 "BLD-001444":"Temperate Delta River Trading House",
 "BLD-001445":"Seasonal Floodplain River Trading House",
 "BLD-001446":"High Sediment River River Trading House",
 "BLD-001447":"Cold River River Trading House",
 "BLD-001448":"Reed-Fringed Bank River Trading House",
 "BLD-001449":"Urban Canal River Trading House",
 "BLD-001450":"Mountain River River Trading House"
}
const MAX_SHORE_M:=96
const SHORE_STEP_M:=8
static func has(id:String)->bool:return id in [BARTER,EXCHANGE] or RIVERS.has(id)
static func riverside(id:String)->bool:return RIVERS.has(id)
static func ids()->Array:return [BARTER,EXCHANGE]+RIVERS.keys()
static func accepts_good(id:String,resource:String)->bool:return id!=EXCHANGE or resource in COMMODITIES
static func accepts_order(id:String,resource:String,units:int)->bool:return accepts_good(id,resource) and (id!=EXCHANGE or units>=BULK_MIN)
static func matches(d:Dictionary)->bool:
 var id:=str(d.get("id",""))
 return has(id) and d.get("name")==("Open-air barter square" if id==BARTER else "Commodity exchange hall" if id==EXCHANGE else RIVERS[id]) and d.get("role")=="exterior" and d.get("era")=="Neolithic" and d.get("site_rule")=="drained" and d.get("exterior_style")=="hall" and float(d.get("site_width_m",0))==10.0 and float(d.get("site_depth_m",0))==8.0 and Exteriors.matches(d)
static func notes(id:String)->String:
 if id==EXCHANGE:return "Physical bulk commodity counter: 5–24 owned units per order, 16 exact construction/fuel/industrial goods. Use actual earned OriginCoin and shared finite merchant quotes. No stocks, securities, future contracts, special price bonus, free stock or income."
 if id==BARTER:return "Actual shared finite merchant exchange. Before OriginCoin research, trade distinct owned ordinary goods at the exact published barter values; afterward, explicit sales and purchases use earned OriginCoin. No taxes, new merchant balance, automatic stock or income."
 if riverside(id):return "River-bank trading house. Place on dry terrain with a measured walkable approach to river water within 96 m. Complete the original paid Neolithic Industry blueprint and research OriginCoin; use the same finite external merchant as other trade sites. No boat arrival, river cargo, automatic trade, or additional merchant stock is simulated. The named river design is an architectural variant, not a distinct river generation rule."
 return ""
## Exact deterministic surface geography. Test eight bounded walking rays
## in local meters. To reach a real river tile, all intermediate samples must
## be dry and have finite elevations, with no steep path or other water
## crossed. This is a bank approach, not a navigable waterway/ship path.
## Fixed day zero samples establish geography independent of weather and
## guarantee old receipts can be revalidated without granting any cargo.
static func shore_access(world,lat:float,lon:float)->bool:
 if world==null or not world.has_method("valid_location") or not world.valid_location(lat,lon) or not world.has_method("sample") or not world.has_method("geodesic"):return false
 var origin:Dictionary=world.sample(lat,lon,0)
 if origin.get("water")!="none" or not is_finite(float(origin.get("height",INF))):return false
 var fresh:float=float(origin.get("freshwater_distance_m",0.0))
 if is_finite(fresh) and fresh>MAX_SHORE_M+SHORE_STEP_M:return false
 for ray in 8:
  var angle:float=TAU*ray/8
  var prior:float=float(origin.height)
  for distance in range(SHORE_STEP_M,MAX_SHORE_M+1,SHORE_STEP_M):
   var p:Array=world.geodesic(lat,lon,distance*cos(angle),distance*sin(angle))
   if p.size()!=2 or not world.valid_location(p[0],p[1]):break
   var s:Dictionary=world.sample(p[0],p[1],0)
   if s.get("water")=="river":return true
   var height:float=float(s.get("height",INF))
   if s.get("water")!="none" or not is_finite(height) or absf(height-prior)>4.8:break
   prior=height
 return false
static func historical_admitted(owner,world,site:Dictionary)->bool:
 var id:=str(site.get("definition_id",""))
 if not has(id):return true
 return owner!=null and owner.tile_placement_enabled() and matches(owner.definition(id)) and "research."+GATE in site.get("accepted_techs",[]) and (not riverside(id) or shore_access(world,float(site.lat),float(site.lon)))
static func admitted(owner,world,site:Dictionary)->bool:
 var id:=str(site.get("definition_id",""))
 return not has(id) or (historical_admitted(owner,world,site) and owner.research_family(id)==GATE)
