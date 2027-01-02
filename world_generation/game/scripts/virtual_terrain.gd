extends RefCounted
## Seeded continuous 2D terrain. No old spherical atlas/features are loaded.
## Noise is sampled in scalar world metres; detail, coarse tiles and the 2D
## overview share exactly the same height/water function.
const C = preload("res://game/scripts/virtual_world_coordinates.gd")
var seed: int
var side_length_m: int = C.SIDE_M
var continental := FastNoiseLite.new()
var relief := FastNoiseLite.new()
var hills := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var moisture := FastNoiseLite.new()
var climate_noise := FastNoiseLite.new()
var phase: float
var lake_centers: Array = []
var lake_index: Dictionary = {}

func configure(world_seed: int, side_m: int = C.SIDE_M) -> void:
	side_length_m=side_m
	seed = world_seed
	phase = float(posmod(seed, 1000003)) * TAU / 1000003.0
	_configure(continental, 180000.0, 17, 2)
	_configure(relief, 62000.0, 29, 3)
	_configure(hills, 7200.0, 43, 2)
	_configure(detail, 180.0, 71, 2)
	_configure(moisture, 81000.0, 101, 2)
	_configure(climate_noise, 160000.0, 137, 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed ^ 197331
	lake_centers.clear()
	lake_index.clear()
	for i in range(16 if side_length_m==C.PLAY_SIDE_M else 36 if side_length_m==C.LEGACY_SIDE_M else 81):
		var center_x := rng.randf_range(25000, side_length_m - 25000)
		var center_z := rng.randf_range(25000, side_length_m - 25000)
		var rx := rng.randf_range(1100.0, 7800.0)
		var rz := rng.randf_range(700.0, 5600.0)
		var surface := maxf(12.0, _continental_height(center_x, center_z) - 25.0)
		var id := lake_centers.size()
		lake_centers.append({"x": center_x, "z": center_z, "rx": rx, "rz": rz, "surface": surface})
		var min_x := floori((center_x - rx - 3000.0) / C.REGION_M)
		var max_x := floori((center_x + rx + 3000.0) / C.REGION_M)
		var min_z := floori((center_z - rz - 3000.0) / C.REGION_M)
		var max_z := floori((center_z + rz + 3000.0) / C.REGION_M)
		for z in range(min_z, max_z + 1):
			for x in range(min_x, max_x + 1):
				var key := Vector2i(x,z)
				if not lake_index.has(key):
					lake_index[key] = []
				lake_index[key].append(id)

func _configure(noise: FastNoiseLite, wavelength: float, salt: int, octaves: int) -> void:
	noise.seed = int(posmod(seed ^ (salt * 15485863), 2147483647))
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0 / wavelength
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = octaves
	noise.fractal_gain = 0.48

func _continental_height(x: float, z: float) -> float:
	var edge := minf(minf(x, side_length_m - x), minf(z, side_length_m - z))
	var interior := smoothstep(0.0, 125000.0/3.0 if side_length_m==C.PLAY_SIDE_M else 125000.0, edge)
	return -180.0 + interior * 480.0 + continental.get_noise_2d(x, z) * 580.0 + relief.get_noise_2d(x, z) * 250.0

# Pure caller-owned per-row geometry; no shared mutable cache across terrain threads.
# Scanline sampling of the overview computes the five sin-based channel positions
# once per row, rather than for every pixel. The normal point sampler stays exact.
func channel_row(z:float)->PackedFloat64Array:
	var row:=PackedFloat64Array()
	var channels:=3 if side_length_m==C.LEGACY_SIDE_M else 5
	for i in range(channels):
		var channel_center := 170000.0 + 330000.0 * i if side_length_m==C.LEGACY_SIDE_M else (i+0.5)*float(side_length_m)/channels
		var bank := channel_center + sin(z * 0.000047 + phase + i) * 14500.0 + sin(z * 0.00011 + phase * 0.7 + i * 2.0) * 2500.0
		var width := 30.0 + 22.0 * (0.5 + 0.5 * sin(z * 0.000032 + i + phase))
		row.append(bank);row.append(width)
	return row

func sample(x: float, z: float, scanline:PackedFloat64Array=PackedFloat64Array()) -> Dictionary:
	# The exact outer edge is a valid geometric boundary vertex. It cannot be
	# selected as an authoritative position (Coordinates.inside is half-open).
	var in_area := is_finite(x) and is_finite(z) and x >= 0.0 and z >= 0.0 and x <= side_length_m and z <= side_length_m
	if not in_area:
		return {"height": -30.0, "water": "outside world", "water_height": 0.0, "ocean": 0, "biome": 0, "temp": 0.0, "moisture": 0.0, "freshwater_distance_m": INF, "lake_distance_m": INF, "coast_distance_m": INF, "flags": 0, "forest_id": 0}
	var h := _continental_height(x, z)
	var terrain_noise := hills.get_noise_2d(x, z)
	var fine := detail.get_noise_2d(x, z)
	# Preserve navigable valley floor, irregular mountains and small ground relief.
	var high := maxf(0.0, relief.get_noise_2d(x, z) + 0.20)
	if side_length_m==C.PLAY_SIDE_M:
		# New V3 uses a smoother rolling settlement valley, while mountains
		# retain the full regional relief term. Never alter historical terrain.
		h += high * high * 2300.0 + terrain_noise * (16.0 + high * 120.0) + fine * 1.9
	else:
		h += high * high * 2300.0 + terrain_noise * (24.0 + high * 140.0) + fine * 3.0
	var temp := clampf(29.0 - 36.0 * (1.0 - z / side_length_m) + climate_noise.get_noise_2d(x, z) * 14.0 - maxf(h,0.0) * 0.004, -24.0, 40.0)
	var wet := clampf(0.48 + moisture.get_noise_2d(x, z) * 0.68, 0.04, 0.96)
	var water := "none"
	var surface := 0.0
	var river_distance := INF
	var lake_distance := INF
	var coast_distance := INF
	# Three continuous large drainage channels, with deterministic meanders.
	# Local rivers are gameplay-scaled, not copies of legacy planet counts.
	var channels:=3 if side_length_m==C.LEGACY_SIDE_M else 5
	for i in range(channels):
		var bank:float
		var width:float
		if scanline.size()==channels*2:
			bank=scanline[i*2];width=scanline[i*2+1]
		else:
			var channel_center := 170000.0 + 330000.0 * i if side_length_m==C.LEGACY_SIDE_M else (i+0.5)*float(side_length_m)/channels
			bank = channel_center + sin(z * 0.000047 + phase + i) * 14500.0 + sin(z * 0.00011 + phase * 0.7 + i * 2.0) * 2500.0
			width = 30.0 + 22.0 * (0.5 + 0.5 * sin(z * 0.000032 + i + phase))
		var d := absf(x - bank)
		river_distance = minf(river_distance, maxf(0.0, d - width))
		if d < 1600.0:
			var river_surface := 3.0 + 210.0 * (1.0 - z / side_length_m)
			var bed := river_surface + maxf(0.0, d - width) * 0.018 - maxf(0.0, 1.0 - d / width) * 7.0 - (0.75 if d <= width else 0.0)
			h = lerpf(bed, h, smoothstep(width, 1600.0, d))
			wet = maxf(wet, 0.63 * (1.0 - smoothstep(width, 1600.0, d)))
			if d < width:
				water = "river"
				surface = river_surface
	var key := Vector2i(floori(x / C.REGION_M), floori(z / C.REGION_M))
	for idx in lake_index.get(key, []):
		var lake: Dictionary = lake_centers[idx]
		var dx: float = (x - lake.x) / lake.rx
		var dz: float = (z - lake.z) / lake.rz
		var r := sqrt(dx * dx + dz * dz)
		var dist := maxf(0.0, r - 1.0) * minf(lake.rx, lake.rz)
		lake_distance = minf(lake_distance, dist)
		if r < 1.0:
			surface = lake.surface
			h = surface - 0.35 - (1.0 - r) * 38.0
			water = "freshwater lake"
		elif dist < 1800.0 and water == "none":
			h = lerpf(float(lake.surface) + dist * 0.018, h, smoothstep(0.0, 1800.0, dist))
	var ocean := 0
	if water == "none" and h < 0.0:
		water = "ocean"
		ocean = 1
		surface = 0.0
	if absf(h) < 25.0:
		coast_distance = absf(h) * 70.0
	var b := 4
	if ocean != 0: b = 0
	elif water == "freshwater lake": b = 14
	elif side_length_m != C.LEGACY_SIDE_M and high > .19 and wet < .48 and h > 250.0 and relief.get_noise_2d(x+24900.0,z-41500.0) > .13: b = 10
	elif h > 2200.0: b = 8 if temp < 1.0 else 9
	elif h > 1200.0: b = 9
	elif water == "river" or minf(river_distance,lake_distance) < 170.0: b = 11
	elif h < 2.0 and water == "none": b = 12
	elif temp < -12.0: b = 8
	elif temp < -2.0: b = 7
	elif wet < 0.25 and temp > 7.0: b = 6
	elif temp > 22.0 and wet > 0.62: b = 1
	elif temp > 20.0 and wet < 0.48: b = 5
	elif temp < 8.0 and wet > 0.36: b = 3
	elif wet > 0.44: b = 2
	elif high > 0.37 and wet < .36: b = 13
	return {"height": h, "water": water, "water_height": surface, "ocean": ocean, "biome": b, "temp": temp, "moisture": wet, "freshwater_distance_m": minf(river_distance,lake_distance), "lake_distance_m": lake_distance, "coast_distance_m": coast_distance, "flags": 0, "forest_id": 0}
