extends RefCounted
## Authoritative scalar metres over a finite, non-wrapping 1,000 km square.
## Public storage tuples use absolute integer chunk indices; only local render
## transforms are Vector3/float32. Compatibility angle pairs are an adapter for
## the independent construction/ecology save codecs, not spherical geography.
const SIDE_M: int = 1000000
const REGION_M: int = 10000
const REGION_COUNT: int = 100
const CHUNK_M: int = 128
const COMPAT_RADIUS: float = 892062058.0763855
const HALF_M: float = 500000.0
const MAX_CHUNK: int = 7812
const CONTRACT: String = "originfall.virtual_square.v1"

static func inside(x: float, z: float) -> bool:
	return is_finite(x) and is_finite(z) and x >= 0.0 and z >= 0.0 and x < SIDE_M and z < SIDE_M

static func from_meters(x: float, z: float) -> Dictionary:
	if not inside(x, z):
		return {}
	var gx: int = floori(x / CHUNK_M)
	var gz: int = floori(z / CHUNK_M)
	var rx: int = floori(x / REGION_M)
	var rz: int = floori(z / REGION_M)
	return {"region_id": rz * REGION_COUNT + rx, "chunk_x": gx, "chunk_z": gz, "local_x": x - gx * CHUNK_M, "local_z": z - gz * CHUNK_M}

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value)) and value >= low and value <= high

static func to_meters(value: Dictionary) -> Array[float]:
	if value.size() != 5 or not _whole(value.get("region_id"), 0, REGION_COUNT * REGION_COUNT - 1):
		return []
	if not _whole(value.get("chunk_x"), 0, MAX_CHUNK) or not _whole(value.get("chunk_z"), 0, MAX_CHUNK):
		return []
	for key in ["local_x", "local_z"]:
		var offset: Variant = value.get(key)
		if not (offset is float or offset is int) or not is_finite(float(offset)) or offset < 0 or offset >= CHUNK_M:
			return []
	var x: float = int(value.chunk_x) * CHUNK_M + float(value.local_x)
	var z: float = int(value.chunk_z) * CHUNK_M + float(value.local_z)
	var canonical := from_meters(x, z)
	if canonical.is_empty() or int(canonical.region_id) != int(value.region_id):
		return []
	return [x, z]

static func to_geo(x: float, z: float) -> Array[float]:
	return [(HALF_M - z) / COMPAT_RADIUS, (x - HALF_M) / COMPAT_RADIUS]

static func from_geo(lat: float, lon: float) -> Array[float]:
	var x:=HALF_M+lon*COMPAT_RADIUS
	var z:=HALF_M-lat*COMPAT_RADIUS
	# Correct double-rounding only at exact outer boundary projections.
	if absf(x)<1e-7:x=0.0
	if absf(z)<1e-7:z=0.0
	if absf(x-SIDE_M)<1e-7:x=SIDE_M
	if absf(z-SIDE_M)<1e-7:z=SIDE_M
	return [x,z]

static func bound_meters(x: float, z: float) -> Array[float]:
	# Upper world boundary is exclusive. The 1 cm margin tolerates float32
	# touch coordinates while still allowing camera travel near the edge.
	return [clampf(x, 0.0, SIDE_M - 0.01), clampf(z, 0.0, SIDE_M - 0.01)]

static func anchor_chunk(x: float, z: float) -> Vector2i:
	var safe := bound_meters(x, z)
	return Vector2i(floori(safe[0] / CHUNK_M), floori(safe[1] / CHUNK_M))

static func local_from_global(x: float, z: float, origin_chunk: Vector2i) -> Vector2:
	return Vector2(x - origin_chunk.x * CHUNK_M, z - origin_chunk.y * CHUNK_M)

static func region(x: float, z: float) -> Vector2i:
	var safe := bound_meters(x, z)
	return Vector2i(floori(safe[0] / REGION_M), floori(safe[1] / REGION_M))
