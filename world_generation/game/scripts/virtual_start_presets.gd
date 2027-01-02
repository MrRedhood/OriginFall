extends RefCounted
## Three optional, verified seed-and-climate starts. They are site suggestions,
## not a second terrain owner, a bonus inventory, or a special campaign.
const Camp=preload("res://game/scripts/settler_camp.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
# Exact fixed seed, metric camp centre selected from the real seeded terrain.
# The V2 coordinates remain exact for historical world fixtures; V3 has
# its own separately measured, camp-approved actual riverbank coordinates.
const ROWS={
	"mild":{"seed":20270101,"x":625000,"z":405040},
	"temperate":{"seed":20270102,"x":55060,"z":1304980},
	"harsh":{"seed":20270103,"x":585060,"z":615160}
}
const PLAY_ROWS={
	"mild":{"seed":20270101,"x":42808,"z":350000},
	"temperate":{"seed":20270102,"x":62168,"z":280000},
	"harsh":{"seed":20270103,"x":35821,"z":210000}
}
static func seed_for(climate:String)->int:
	return int(ROWS.get(climate,{}).get("seed",0))

static func point(world)->Array:
	if world==null or not world.has_method("climate_scenario") or world.side_length_m not in [Coordinates.SIDE_M,Coordinates.PLAY_SIDE_M]:return []
	var row:Dictionary=(PLAY_ROWS if world.side_length_m==Coordinates.PLAY_SIDE_M else ROWS).get(world.climate_scenario(),{})
	if row.is_empty() or world.world_seed!=int(row.seed):return []
	var p:Array=world.from_global_meters(float(row.x),float(row.z))
	if p.size()!=2 or not world.valid_location(p[0],p[1]) or not Camp.site(world,p[0],p[1]).is_empty():return []
	var source:Dictionary=world.sample(p[0],p[1],0)
	var fresh:float=float(source.get("freshwater_distance_m",INF))
	if source.get("water")!="none" or not is_finite(fresh) or fresh>150.0:return []
	return p
