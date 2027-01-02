extends RefCounted
## Finite non-wrapping 500 km player world; both historic 1,500 and 1,000 km descriptors retain their exact ownership.
## SIDE_M/CONTRACT remain the historical V2 defaults for explicit recovery fixtures.
## Public storage tuples use absolute integer chunk indices; only local render
## transforms are Vector3/float32. Compatibility angle pairs are an adapter for
## the independent construction/ecology save codecs, not spherical geography.
const PLAY_SIDE_M: int = 500000
const PLAY_REGION_COUNT: int = 50
const PLAY_CONTRACT: String = "originfall.virtual_square.v3"
const SIDE_M: int = 1500000
const LEGACY_SIDE_M: int = 1000000
const REGION_M: int = 10000
const REGION_COUNT: int = 150
const CHUNK_M: int = 128
const COMPAT_RADIUS: float = 892062058.0763855
const HALF_M: float = 750000.0
const MAX_CHUNK: int = 11718
const CONTRACT: String = "originfall.virtual_square.v2"
const LEGACY_CONTRACT: String = "originfall.virtual_square.v1"

static func supported_side(side_m: int) -> bool:
	return side_m in [PLAY_SIDE_M,SIDE_M,LEGACY_SIDE_M]

static func contract_for(side_m: int) -> String:
	return PLAY_CONTRACT if side_m==PLAY_SIDE_M else CONTRACT if side_m==SIDE_M else LEGACY_CONTRACT if side_m==LEGACY_SIDE_M else ""

static func supported_contract(value: String) -> bool:
	return value in [PLAY_CONTRACT,CONTRACT,LEGACY_CONTRACT]

static func inside(x: float, z: float, side_m: int = SIDE_M) -> bool:
	return supported_side(side_m) and is_finite(x) and is_finite(z) and x >= 0.0 and z >= 0.0 and x < side_m and z < side_m

static func from_meters(x: float, z: float, side_m: int = SIDE_M) -> Dictionary:
	if not inside(x, z, side_m):
		return {}
	var gx: int = floori(x / CHUNK_M)
	var gz: int = floori(z / CHUNK_M)
	var rx: int = floori(x / REGION_M)
	var rz: int = floori(z / REGION_M)
	return {"region_id": rz * (side_m / REGION_M) + rx, "chunk_x": gx, "chunk_z": gz, "local_x": x - gx * CHUNK_M, "local_z": z - gz * CHUNK_M}

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value)) and value >= low and value <= high

static func to_meters(value: Dictionary, side_m: int = SIDE_M) -> Array[float]:
	if not supported_side(side_m):return []
	var count: int = side_m / REGION_M
	var max_chunk: int = (side_m - 1) / CHUNK_M
	if value.size() != 5 or not _whole(value.get("region_id"), 0, count * count - 1):
		return []
	if not _whole(value.get("chunk_x"), 0, max_chunk) or not _whole(value.get("chunk_z"), 0, max_chunk):
		return []
	for key in ["local_x", "local_z"]:
		var offset: Variant = value.get(key)
		if not (offset is float or offset is int) or not is_finite(float(offset)) or offset < 0 or offset >= CHUNK_M:
			return []
	var x: float = int(value.chunk_x) * CHUNK_M + float(value.local_x)
	var z: float = int(value.chunk_z) * CHUNK_M + float(value.local_z)
	var canonical := from_meters(x, z, side_m)
	if canonical.is_empty() or int(canonical.region_id) != int(value.region_id):
		return []
	return [x, z]

static func to_geo(x: float, z: float, side_m: int = SIDE_M) -> Array[float]:
	var half := float(side_m) * 0.5
	return [(half - z) / COMPAT_RADIUS, (x - half) / COMPAT_RADIUS]

# Angle compatibility codecs and JSON round-trips can differ by a few
# nanometres, which must not silently change exact integer region/chunk
# ownership after saving. Use the existing sub-micrometre outer-boundary
# tolerance only at mathematical grid edges; do not quantize regular
# positions or accept a neighboring region in the save validator.
const ADAPTER_BOUNDARY_EPS_M:float=1e-7
static func _canonical_adapter_axis(value:float,side_m:int)->float:
	if not is_finite(value):return value
	var region_edge:float=roundf(value/REGION_M)*REGION_M
	if region_edge>=0.0 and region_edge<=side_m and absf(value-region_edge)<ADAPTER_BOUNDARY_EPS_M:return region_edge
	var chunk_edge:float=roundf(value/CHUNK_M)*CHUNK_M
	if chunk_edge>=0.0 and chunk_edge<=side_m and absf(value-chunk_edge)<ADAPTER_BOUNDARY_EPS_M:return chunk_edge
	return value

static func from_geo(lat: float, lon: float, side_m: int = SIDE_M) -> Array[float]:
	var half := float(side_m) * 0.5
	var x:=half+lon*COMPAT_RADIUS
	var z:=half-lat*COMPAT_RADIUS
	# The side lengths are integer REGION_M multiples, so the same exact
	# rule also preserves the previous exclusive outer-boundary behavior.
	return [_canonical_adapter_axis(x,side_m),_canonical_adapter_axis(z,side_m)]

static func bound_meters(x: float, z: float, side_m: int = SIDE_M) -> Array[float]:
	# Upper world boundary is exclusive. The 1 cm margin tolerates float32
	# touch coordinates while still allowing camera travel near the edge.
	return [clampf(x, 0.0, side_m - 0.01), clampf(z, 0.0, side_m - 0.01)]

static func anchor_chunk(x: float, z: float, side_m: int = SIDE_M) -> Vector2i:
	var safe := bound_meters(x, z, side_m)
	return Vector2i(floori(safe[0] / CHUNK_M), floori(safe[1] / CHUNK_M))

static func local_from_global(x: float, z: float, origin_chunk: Vector2i) -> Vector2:
	return Vector2(x - origin_chunk.x * CHUNK_M, z - origin_chunk.y * CHUNK_M)

static func region(x: float, z: float, side_m: int = SIDE_M) -> Vector2i:
	var safe := bound_meters(x, z, side_m)
	return Vector2i(floori(safe[0] / REGION_M), floori(safe[1] / REGION_M))
